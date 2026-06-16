import SwiftUI
import UIKit

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.black)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 56)
            .background(AppTheme.gold.opacity(configuration.isPressed ? 0.75 : 1))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: AppTheme.gold.opacity(0.22), radius: 12, y: 5)
    }
}

struct EmptyStateView: View {
    let emoji: String
    let title: String
    let message: String
    let actionTitle: String?
    let action: (() -> Void)?

    var body: some View {
        VStack(spacing: 14) {
            Text(emoji).font(.system(size: 52))
            Text(title).font(.title3.bold()).multilineTextAlignment(.center)
            Text(message)
                .foregroundStyle(AppTheme.muted)
                .multilineTextAlignment(.center)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.top, 8)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .appCard()
        .accessibilityElement(children: .combine)
    }
}

enum AssetScalingMode {
    case cover
    case contain
    case fill
}

struct ResilientAssetImage: View {
    let name: String
    let mode: AssetScalingMode

    var body: some View {
        GeometryReader { proxy in
            if let image = UIImage(named: name), image.size.width > 1 {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(
                        contentMode: mode == .cover ? .fill : mode == .contain ? .fit : .fill
                    )
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .clipped()
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "photo")
                        .font(.largeTitle)
                    Text(name)
                        .font(.caption.monospaced())
                        .multilineTextAlignment(.center)
                        .lineLimit(3)
                        .minimumScaleFactor(0.65)
                        .padding(.horizontal, 8)
                }
                .foregroundStyle(AppTheme.muted)
                .frame(width: proxy.size.width, height: proxy.size.height)
                .background(Color.white.opacity(0.04))
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(AppTheme.muted.opacity(0.6), style: StrokeStyle(lineWidth: 1, dash: [5]))
                }
            }
        }
        .accessibilityLabel("Image: \(name)")
    }
}

struct EmojiChoice<Value: Hashable>: View {
    let value: Value
    @Binding var selection: Value
    let emoji: String
    let title: String

    var body: some View {
        Button {
            selection = value
        } label: {
            VStack(spacing: 8) {
                Text(emoji).font(.title2)
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(selection == value ? AppTheme.gold : AppTheme.muted)
            .frame(maxWidth: .infinity, minHeight: 76)
            .background(selection == value ? AppTheme.gold.opacity(0.12) : AppTheme.surfaceRaised)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay {
                RoundedRectangle(cornerRadius: 14)
                    .stroke(selection == value ? AppTheme.gold : .clear, lineWidth: 1.5)
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selection == value ? .isSelected : [])
    }
}

struct SectionLabel: View {
    let text: String
    var body: some View {
        Text(text.uppercased())
            .font(.caption.weight(.semibold))
            .foregroundStyle(AppTheme.muted)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct FormField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default

    var body: some View {
        HStack {
            Image(systemName: icon).foregroundStyle(AppTheme.muted)
            TextField(placeholder, text: $text)
                .keyboardType(keyboard)
                .textInputAutocapitalization(.sentences)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 48)
        .background(AppTheme.surfaceRaised)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct ErrorBanner: View {
    let message: String
    var body: some View {
        Label(message, systemImage: "exclamationmark.triangle.fill")
            .font(.subheadline)
            .foregroundStyle(.white)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.pink.opacity(0.28))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .accessibilityLabel("Error. \(message)")
    }
}

struct AddCircleButton: View {
    let accessibilityLabel: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "plus")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(.black)
                .frame(width: 52, height: 52)
                .background(AppTheme.gold, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
    }
}

struct ScreenHeader: View {
    let title: String
    var subtitle: String?
    var addAccessibilityLabel: String?
    var addAction: (() -> Void)?

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.largeTitle.bold())
                if let subtitle {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.muted)
                }
            }
            Spacer()
            if let addAccessibilityLabel, let addAction {
                AddCircleButton(accessibilityLabel: addAccessibilityLabel, action: addAction)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

extension View {
    func dismissKeyboard() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
    }
}
