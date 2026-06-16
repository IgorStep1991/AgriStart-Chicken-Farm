import SwiftUI
import SwiftData

struct DashboardView: View {
    @Binding var selectedTab: AppTab
    @Query private var entries: [FinanceEntry]
    @Query private var documents: [FarmDocument]
    @Query private var profiles: [FarmProfile]
    @State private var addKind: FinanceKind?
    @State private var showingDocument = false

    private var monthEntries: [FinanceEntry] {
        entries.filter { Calendar.current.isDate($0.date, equalTo: .now, toGranularity: .month) }
    }

    private var income: Double {
        monthEntries.filter { $0.kind == .income }.reduce(0) { $0 + $1.amount }
    }

    private var expenses: Double {
        monthEntries.filter { $0.kind == .expense }.reduce(0) { $0 + $1.amount }
    }

    private var reserve: Double {
        monthEntries.reduce(0) { $0 + $1.taxReserveAmount }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Good morning,").font(.subheadline).foregroundStyle(AppTheme.muted)
                    Text(profiles.first?.farmName.nonEmpty ?? "Your Chicken Farm")
                        .font(.title.bold())
                }

                HStack {
                    Text("☀️").font(.title)
                    VStack(alignment: .leading) {
                        Text("Sunny, 24°C").fontWeight(.semibold)
                        Text("Farm snapshot").font(.caption).foregroundStyle(AppTheme.muted)
                    }
                    Spacer()
                    Text("💨 12 km/h\n☁️ 18%")
                        .font(.caption)
                        .foregroundStyle(AppTheme.muted)
                        .multilineTextAlignment(.trailing)
                }
                .appCard()

                if entries.isEmpty {
                    EmptyStateView(
                        emoji: "🐔",
                        title: "Welcome to your farm dashboard",
                        message: "Add income and expenses to unlock profit insights and tax reserve tracking.",
                        actionTitle: "Add First Income",
                        action: { addKind = .income }
                    )
                } else {
                    HStack(spacing: 12) {
                        MetricCard(title: "Monthly Income", amount: income, color: AppTheme.green)
                        MetricCard(title: "Monthly Expenses", amount: expenses, color: AppTheme.pink)
                    }
                    HStack {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Net Profit This Month").foregroundStyle(AppTheme.muted)
                            Text((income - expenses).usd).font(.largeTitle.bold())
                            Text("After expenses").font(.caption).foregroundStyle(AppTheme.green)
                        }
                        Spacer()
                        Image(systemName: "chart.line.uptrend.xyaxis")
                            .font(.title)
                            .foregroundStyle(AppTheme.green)
                            .frame(width: 62, height: 62)
                            .background(AppTheme.green.opacity(0.14))
                            .clipShape(Circle())
                    }
                    .padding(18)
                    .background(Color(red: 0.08, green: 0.20, blue: 0.05))
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    VStack(alignment: .leading, spacing: 12) {
                        Label("Tax Reserve Savings", systemImage: "banknote")
                            .foregroundStyle(AppTheme.gold)
                            .font(.headline)
                        Text(reserve.usd).font(.title.bold())
                        Text("Confirmed from saved income entries")
                            .font(.caption)
                            .foregroundStyle(AppTheme.muted)
                    }
                    .appCard()
                }

                AlertsCard(documents: documents)

                VStack(alignment: .leading, spacing: 8) {
                    SectionLabel(text: "Daily Recommendation")
                    Text(recommendation)
                        .lineSpacing(4)
                }
                .padding(16)
                .background(Color.purple.opacity(0.13))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay { RoundedRectangle(cornerRadius: 16).stroke(Color.purple.opacity(0.45)) }

                SectionLabel(text: "Quick Actions")
                HStack(spacing: 10) {
                    QuickAction(title: "Add Income", emoji: "📈", color: AppTheme.green) { addKind = .income }
                    QuickAction(title: "Add Expense", emoji: "📉", color: AppTheme.pink) { addKind = .expense }
                    QuickAction(title: "Add Document", emoji: "📄", color: AppTheme.gold) { showingDocument = true }
                }
            }
            .padding()
        }
        .navigationBarHidden(true)
        .sheet(item: $addKind) { kind in
            if kind == .income { AddIncomeView() } else { AddExpenseView() }
        }
        .sheet(isPresented: $showingDocument) { AddDocumentView() }
        .appScreen()
    }

    private var recommendation: String {
        guard !entries.isEmpty else {
            return "Record every farm transaction. A complete history makes decisions easier at the end of the month."
        }
        if expenses > income {
            return "Expenses are currently higher than income this month. Review the largest category before making another major purchase."
        }
        if reserve == 0, income > 0 {
            return "You have recorded income but no confirmed tax reserve. Consider saving a portion of the next payment."
        }
        return "Keep personal and farm finances separate, and review your records at least once a week."
    }
}

struct MetricCard: View {
    let title: String
    let amount: Double
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.caption).foregroundStyle(AppTheme.muted)
            Text(amount.usd).font(.title2.bold()).minimumScaleFactor(0.7)
            Text(amount == 0 ? "No entries yet" : "This month")
                .font(.caption2)
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
    }
}

struct AlertsCard: View {
    let documents: [FarmDocument]

    private var alerts: [FarmDocument] {
        documents.filter { $0.status != .active }.prefix(3).map { $0 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Alerts", systemImage: "bolt.fill").font(.headline)
            if alerts.isEmpty {
                Text("No urgent document alerts.")
                    .foregroundStyle(AppTheme.muted)
            } else {
                ForEach(alerts) { document in
                    Label(
                        "\(document.name) is \(document.status.rawValue.lowercased()).",
                        systemImage: document.status == .expired ? "exclamationmark.triangle" : "clock"
                    )
                    .font(.subheadline)
                    .foregroundStyle(document.status == .expired ? AppTheme.pink : AppTheme.gold)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.04))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .appCard()
    }
}

struct QuickAction: View {
    let title: String
    let emoji: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 10) {
                Text(emoji).font(.title)
                Text(title)
                    .font(.caption.bold())
                    .multilineTextAlignment(.center)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 100)
            .background(color.opacity(0.14))
            .clipShape(RoundedRectangle(cornerRadius: 15))
            .overlay { RoundedRectangle(cornerRadius: 15).stroke(color.opacity(0.25)) }
        }
        .buttonStyle(.plain)
    }
}

struct SchoolView: View {
    @Query private var progressItems: [SchoolProgress]
    @Environment(\.modelContext) private var modelContext
    @State private var expandedID: String? = SchoolArticle.all.first?.id

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                TipOfDayCard()

                ForEach(["Finance & Planning", "Taxes & Law"], id: \.self) { section in
                    VStack(alignment: .leading, spacing: 12) {
                        Text(section).font(.headline)
                        ForEach(SchoolArticle.all.filter { $0.section == section }) { article in
                            SchoolArticleCard(
                                article: article,
                                expanded: expandedID == article.id,
                                progress: progress(for: article.id),
                                onToggle: {
                                    withAnimation { expandedID = expandedID == article.id ? nil : article.id }
                                },
                                onFavorite: { toggleFavorite(article.id) },
                                onChecklist: { toggleChecklist(article.id, index: $0) }
                            )
                        }
                    }
                }
            }
            .padding()
        }
        .navigationTitle("Farmer School")
        .appScreen()
    }

    private func progress(for id: String) -> SchoolProgress? {
        progressItems.first { $0.articleID == id }
    }

    private func progressItem(for id: String) -> SchoolProgress {
        if let existing = progress(for: id) { return existing }
        let item = SchoolProgress(articleID: id)
        modelContext.insert(item)
        return item
    }

    private func toggleFavorite(_ id: String) {
        let item = progressItem(for: id)
        item.isFavorite.toggle()
    }

    private func toggleChecklist(_ id: String, index: Int) {
        let item = progressItem(for: id)
        if let current = item.completedItems.firstIndex(of: index) {
            item.completedItems.remove(at: current)
        } else {
            item.completedItems.append(index)
        }
    }
}

struct TipOfDayCard: View {
    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            ResilientAssetImage(name: "school_tip_illustration", mode: .contain)
                .frame(width: 72, height: 86)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            VStack(alignment: .leading, spacing: 8) {
                Label("CLUCK'S TIP OF THE DAY", systemImage: "lightbulb")
                    .font(.caption.bold())
                    .foregroundStyle(AppTheme.gold)
                Text("Always separate your personal and farm finances. Open a dedicated farm bank account — it makes tax time 10x easier!")
                    .font(.subheadline)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .background(Color.green.opacity(0.13))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay { RoundedRectangle(cornerRadius: 16).stroke(Color.green.opacity(0.3)) }
    }
}

struct SchoolArticleCard: View {
    let article: SchoolArticle
    let expanded: Bool
    let progress: SchoolProgress?
    let onToggle: () -> Void
    let onFavorite: () -> Void
    let onChecklist: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Button(action: onToggle) {
                    Text(article.title)
                        .font(.subheadline.bold())
                        .multilineTextAlignment(.leading)
                        .foregroundStyle(.white)
                }
                Spacer()
                Button(action: onFavorite) {
                    Image(systemName: progress?.isFavorite == true ? "heart.fill" : "heart")
                        .foregroundStyle(progress?.isFavorite == true ? AppTheme.pink : AppTheme.muted)
                }
                Button(action: onToggle) {
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .foregroundStyle(AppTheme.muted)
                }
            }
            if expanded {
                Text(article.body)
                    .foregroundStyle(AppTheme.muted)
                    .lineSpacing(4)
                SectionLabel(text: "Checklist")
                    .foregroundStyle(AppTheme.gold)
                ForEach(article.checklist.indices, id: \.self) { index in
                    Button { onChecklist(index) } label: {
                        HStack(alignment: .top) {
                            Image(systemName: progress?.completedItems.contains(index) == true ? "checkmark.square.fill" : "square")
                                .foregroundStyle(progress?.completedItems.contains(index) == true ? AppTheme.green : AppTheme.muted)
                            Text(article.checklist[index])
                                .strikethrough(progress?.completedItems.contains(index) == true)
                                .foregroundStyle(progress?.completedItems.contains(index) == true ? AppTheme.green : .white)
                                .multilineTextAlignment(.leading)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .appCard()
    }
}

struct ProfileView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [FarmProfile]
    @Query private var entries: [FinanceEntry]
    @State private var farmName = ""
    @State private var yearEstablished = ""
    @State private var location = ""
    @State private var reservePercentage = 20.0
    @State private var saveMessage: String?
    @FocusState private var focused: Bool

    private var currentIncome: Double {
        entries.filter { $0.kind == .income }.reduce(0) { $0 + $1.amount }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("🐔")
                    .font(.system(size: 42))
                    .frame(width: 82, height: 82)
                    .background(AppTheme.gold)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .shadow(color: AppTheme.gold.opacity(0.28), radius: 15)
                Text(farmName.nonEmpty ?? "Your Chicken Farm")
                    .font(.title3.bold())
                Text(location.nonEmpty ?? "Add your farm location")
                    .foregroundStyle(AppTheme.muted)

                VStack(spacing: 14) {
                    SectionLabel(text: "Farm Information")
                    FormField(icon: "building.2", placeholder: "Farm name", text: $farmName)
                    FormField(icon: "calendar", placeholder: "Year established", text: $yearEstablished, keyboard: .numberPad)
                    FormField(icon: "mappin", placeholder: "Location", text: $location)
                }

                VStack(alignment: .leading, spacing: 14) {
                    SectionLabel(text: "Tax Reserve Preference")
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Recommended Reserve").fontWeight(.semibold)
                            Text("Applied when you confirm an income reserve")
                                .font(.caption)
                                .foregroundStyle(AppTheme.muted)
                        }
                        Spacer()
                        Text("\(reservePercentage.formatted(.number.precision(.fractionLength(0))))%")
                            .font(.title2.bold())
                            .foregroundStyle(.black)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(AppTheme.gold)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    Slider(value: $reservePercentage, in: 5...40, step: 1).tint(AppTheme.gold)
                    HStack {
                        Text("5%")
                        Spacer()
                        Text("Recommended: 20%").foregroundStyle(AppTheme.gold)
                        Spacer()
                        Text("40%")
                    }
                    .font(.caption)
                    .foregroundStyle(AppTheme.muted)
                    Text("At current total income, \(reservePercentage.formatted(.number.precision(.fractionLength(0))))% equals \((currentIncome * reservePercentage / 100).usd).")
                        .font(.caption)
                        .foregroundStyle(AppTheme.muted)
                }
                .appCard()

                if let saveMessage {
                    Label(saveMessage, systemImage: "checkmark.circle.fill")
                        .foregroundStyle(AppTheme.green)
                }

                Button("Save Farm Settings", action: save)
                    .buttonStyle(PrimaryButtonStyle())

                HStack {
                    VStack(alignment: .leading) {
                        Text("AgriStart: Chicken Farm").fontWeight(.semibold)
                        Text("Version 1.0.0").font(.caption).foregroundStyle(AppTheme.muted)
                    }
                    Spacer()
                    Text("🐔")
                }
                .appCard()
            }
            .padding()
        }
        .navigationTitle("Profile")
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    focused = false
                    dismissKeyboard()
                }
            }
        }
        .onAppear(perform: load)
        .appScreen()
    }

    private func load() {
        guard let profile = profiles.first else { return }
        farmName = profile.farmName
        yearEstablished = profile.yearEstablished
        location = profile.location
        reservePercentage = profile.taxReservePercentage
    }

    private func save() {
        let profile: FarmProfile
        if let existing = profiles.first {
            profile = existing
        } else {
            profile = FarmProfile()
            modelContext.insert(profile)
        }
        profile.farmName = farmName.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.yearEstablished = yearEstablished.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.location = location.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.taxReservePercentage = reservePercentage
        saveMessage = "Farm settings saved."
    }
}

private extension String {
    var nonEmpty: String? { isEmpty ? nil : self }
}

extension FinanceKind: Identifiable {
    var id: String { rawValue }
}
