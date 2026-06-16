import SwiftUI
import SwiftData
import PhotosUI
import UserNotifications
import UIKit

enum DocumentFileStore {
    static func save(_ image: UIImage) throws -> String {
        guard let data = image.jpegData(compressionQuality: 0.86) else {
            throw CocoaError(.fileWriteUnknown)
        }
        let directory = try documentsDirectory()
        let filename = "\(UUID().uuidString).jpg"
        let url = directory.appendingPathComponent(filename)
        try data.write(to: url, options: [.atomic, .completeFileProtection])
        return filename
    }

    static func load(_ filename: String?) -> UIImage? {
        guard let filename,
              let directory = try? documentsDirectory(),
              let data = try? Data(contentsOf: directory.appendingPathComponent(filename))
        else { return nil }
        return UIImage(data: data)
    }

    static func delete(_ filename: String?) {
        guard let filename, let directory = try? documentsDirectory() else { return }
        try? FileManager.default.removeItem(at: directory.appendingPathComponent(filename))
    }

    private static func documentsDirectory() throws -> URL {
        let root = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let directory = root.appendingPathComponent("FarmDocuments", isDirectory: true)
        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.complete]
        )
        return directory
    }
}

enum DocumentNotifications {
    static func schedule(for document: FarmDocument) async {
        guard let expiration = document.expirationDate else { return }
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        guard granted else { return }

        for daysBefore in [7, 1] {
            guard let notificationDate = Calendar.current.date(byAdding: .day, value: -daysBefore, to: expiration),
                  notificationDate > .now
            else { continue }
            let content = UNMutableNotificationContent()
            content.title = "Document Expiring Soon"
            content.body = "\(document.name) expires in \(daysBefore) \(daysBefore == 1 ? "day" : "days")."
            content.sound = .default
            let components = Calendar.current.dateComponents([.year, .month, .day, .hour], from: notificationDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            try? await center.add(UNNotificationRequest(
                identifier: "\(document.id.uuidString)-\(daysBefore)",
                content: content,
                trigger: trigger
            ))
        }
    }

    static func cancel(for document: FarmDocument) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: ["\(document.id.uuidString)-7", "\(document.id.uuidString)-1"]
        )
    }
}

struct DocumentsView: View {
    @Query(sort: \FarmDocument.createdAt, order: .reverse) private var documents: [FarmDocument]
    @Environment(\.modelContext) private var modelContext
    @State private var filter: DocumentStatus?
    @State private var showingAdd = false
    @State private var selectedDocument: FarmDocument?
    @State private var pendingDeletion: FarmDocument?

    private var filtered: [FarmDocument] {
        guard let filter else { return documents }
        return documents.filter { $0.status == filter }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ScreenHeader(
                    title: "Farmer Safe",
                    subtitle: "\(documents.count) \(documents.count == 1 ? "document" : "documents") stored",
                    addAccessibilityLabel: "Add document",
                    addAction: { showingAdd = true }
                )

                if documents.isEmpty {
                    EmptyStateView(
                        emoji: "📁",
                        title: "Your Farmer Safe is empty",
                        message: "Add licenses, contracts, certificates, and tax records to keep important dates in one place.",
                        actionTitle: "Upload Document",
                        action: { showingAdd = true }
                    )
                } else {
                    HStack(spacing: 10) {
                        StatusSummary(emoji: "✅", count: count(.active), title: "Active", color: AppTheme.green)
                        StatusSummary(emoji: "🕒", count: count(.expiring), title: "Expiring", color: AppTheme.gold)
                        StatusSummary(emoji: "⚠️", count: count(.expired), title: "Expired", color: AppTheme.pink)
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            FilterPill(title: "All", selected: filter == nil) { filter = nil }
                            ForEach(DocumentStatus.allCases, id: \.self) { status in
                                FilterPill(title: status.rawValue, selected: filter == status) { filter = status }
                            }
                        }
                    }
                    if filtered.isEmpty {
                        EmptyStateView(
                            emoji: "🔎",
                            title: "No matching documents",
                            message: "Choose another filter or add a new document.",
                            actionTitle: nil,
                            action: nil
                        )
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(filtered) { document in
                                Button { selectedDocument = document } label: {
                                    DocumentRow(document: document)
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button("Delete", role: .destructive) { pendingDeletion = document }
                                }
                            }
                        }
                    }
                }
                Button { showingAdd = true } label: {
                    Label("Upload Document", systemImage: "plus")
                }
                .buttonStyle(PrimaryButtonStyle())
            }
            .padding()
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showingAdd) { AddDocumentView() }
        .sheet(item: $selectedDocument) { DocumentDetailView(document: $0) }
        .confirmationDialog(
            "Delete this document?",
            isPresented: Binding(
                get: { pendingDeletion != nil },
                set: { if !$0 { pendingDeletion = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let document = pendingDeletion {
                    DocumentNotifications.cancel(for: document)
                    DocumentFileStore.delete(document.imageFilename)
                    modelContext.delete(document)
                }
                pendingDeletion = nil
            }
            Button("Cancel", role: .cancel) { pendingDeletion = nil }
        } message: {
            Text("The saved photo and record will be removed permanently.")
        }
        .appScreen()
    }

    private func count(_ status: DocumentStatus) -> Int {
        documents.filter { $0.status == status }.count
    }
}

struct StatusSummary: View {
    let emoji: String
    let count: Int
    let title: String
    let color: Color

    var body: some View {
        VStack(spacing: 7) {
            Text(emoji)
            Text("\(count)").font(.title2.bold())
            Text(title).font(.caption).foregroundStyle(AppTheme.muted)
        }
        .frame(maxWidth: .infinity, minHeight: 88)
        .background(color.opacity(0.09))
        .clipShape(RoundedRectangle(cornerRadius: 15))
        .overlay { RoundedRectangle(cornerRadius: 15).stroke(color.opacity(0.25)) }
    }
}

struct FilterPill: View {
    let title: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(title, action: action)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(selected ? .black : AppTheme.muted)
            .padding(.horizontal, 18)
            .padding(.vertical, 9)
            .background(selected ? AppTheme.gold : AppTheme.surfaceRaised)
            .clipShape(Capsule())
    }
}

struct DocumentRow: View {
    let document: FarmDocument

    var body: some View {
        HStack(spacing: 12) {
            Text(document.type.emoji)
                .font(.title2)
                .frame(width: 48, height: 48)
                .background(statusColor.opacity(0.12))
                .clipShape(Circle())
            VStack(alignment: .leading, spacing: 5) {
                Text(document.name).fontWeight(.semibold)
                HStack {
                    Text(document.type.rawValue)
                    Text(document.status.rawValue).foregroundStyle(statusColor)
                }
                .font(.caption)
                if let expirationDate = document.expirationDate {
                    Text("Expires: \(expirationDate.formatted(date: .abbreviated, time: .omitted))")
                        .font(.caption)
                        .foregroundStyle(AppTheme.muted)
                }
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(AppTheme.muted)
        }
        .appCard(padding: 14)
    }

    private var statusColor: Color {
        switch document.status {
        case .active: AppTheme.green
        case .expiring: AppTheme.gold
        case .expired: AppTheme.pink
        }
    }
}

struct AddDocumentView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var name = ""
    @State private var type: FarmDocumentType = .license
    @State private var hasExpiration = true
    @State private var expirationDate = Calendar.current.date(byAdding: .month, value: 1, to: .now) ?? .now
    @State private var notes = ""
    @State private var selectedImage: UIImage?
    @State private var photoItem: PhotosPickerItem?
    @State private var showingCamera = false
    @State private var errorMessage: String?
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    DocumentImagePicker(
                        selectedImage: $selectedImage,
                        photoItem: $photoItem,
                        showingCamera: $showingCamera
                    )
                    SectionLabel(text: "Document Name")
                    FormField(icon: "tag", placeholder: "e.g. Poultry operation license", text: $name)
                    SectionLabel(text: "Document Type")
                    LazyVGrid(columns: [.init(.flexible()), .init(.flexible())], spacing: 10) {
                        ForEach(FarmDocumentType.allCases) { item in
                            EmojiChoice(value: item, selection: $type, emoji: item.emoji, title: item.rawValue)
                        }
                    }
                    Toggle("Document has an expiration date", isOn: $hasExpiration)
                        .tint(AppTheme.gold)
                        .appCard(padding: 14)
                    if hasExpiration {
                        DatePicker("Expiration Date", selection: $expirationDate, displayedComponents: .date)
                            .appCard(padding: 14)
                    }
                    SectionLabel(text: "Notes (Optional)")
                    FormField(icon: "doc.text", placeholder: "e.g. Renewal in progress", text: $notes)
                    if let errorMessage { ErrorBanner(message: errorMessage) }
                    Button("Save Document", action: save)
                        .buttonStyle(PrimaryButtonStyle())
                }
                .padding()
            }
            .navigationTitle("Add Document")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        focused = false
                        dismissKeyboard()
                    }
                }
            }
            .onChange(of: photoItem) { _, item in
                Task {
                    guard let data = try? await item?.loadTransferable(type: Data.self),
                          let image = UIImage(data: data)
                    else { return }
                    selectedImage = image
                }
            }
            .sheet(isPresented: $showingCamera) {
                CameraPicker(image: $selectedImage).ignoresSafeArea()
            }
            .appScreen()
        }
    }

    private func save() {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Enter a document name."
            return
        }
        guard let selectedImage else {
            errorMessage = "Take a photo or choose one from your photo library."
            return
        }
        do {
            let document = FarmDocument(
                name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                type: type,
                expirationDate: hasExpiration ? expirationDate : nil,
                notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
                imageFilename: try DocumentFileStore.save(selectedImage)
            )
            modelContext.insert(document)
            Task { await DocumentNotifications.schedule(for: document) }
            dismiss()
        } catch {
            errorMessage = "The photo could not be saved. Check available storage and try again."
        }
    }
}

struct DocumentImagePicker: View {
    @Binding var selectedImage: UIImage?
    @Binding var photoItem: PhotosPickerItem?
    @Binding var showingCamera: Bool

    var body: some View {
        VStack(spacing: 12) {
            if let selectedImage {
                Image(uiImage: selectedImage)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 190)
                    .frame(maxWidth: .infinity)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "camera").font(.title)
                    Text("Take or Upload Photo").fontWeight(.semibold)
                    Text("JPG or PNG").font(.caption).foregroundStyle(AppTheme.muted)
                }
                .frame(maxWidth: .infinity, minHeight: 150)
                .background(AppTheme.surfaceRaised)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay {
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(AppTheme.gold.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [5]))
                }
            }
            HStack {
                Button { showingCamera = true } label: {
                    Label("Camera", systemImage: "camera")
                }
                .disabled(!UIImagePickerController.isSourceTypeAvailable(.camera))
                Spacer()
                PhotosPicker(selection: $photoItem, matching: .images) {
                    Label("Photo Library", systemImage: "photo.on.rectangle")
                }
            }
            .buttonStyle(.bordered)
        }
    }
}

struct CameraPicker: UIViewControllerRepresentable {
    @Environment(\.dismiss) private var dismiss
    @Binding var image: UIImage?

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let controller = UIImagePickerController()
        controller.sourceType = .camera
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: CameraPicker
        init(parent: CameraPicker) { self.parent = parent }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            parent.image = info[.originalImage] as? UIImage
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

struct DocumentDetailView: View {
    @Environment(\.dismiss) private var dismiss
    let document: FarmDocument

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if let image = DocumentFileStore.load(document.imageFilename) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: .infinity)
                            .background(Color.black.opacity(0.2))
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                    } else {
                        ErrorBanner(message: "The saved photo is unavailable.")
                    }
                    LabeledContent("Type", value: "\(document.type.emoji) \(document.type.rawValue)")
                    LabeledContent("Status", value: document.status.rawValue)
                    if let expirationDate = document.expirationDate {
                        LabeledContent("Expiration", value: expirationDate.formatted(date: .long, time: .omitted))
                    }
                    if !document.notes.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionLabel(text: "Notes")
                            Text(document.notes)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle(document.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .appScreen()
        }
    }
}
