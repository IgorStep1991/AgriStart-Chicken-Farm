import SwiftUI

enum AppTheme {
    static let background = Color(red: 0.025, green: 0.045, blue: 0.16)
    static let surface = Color(red: 0.07, green: 0.10, blue: 0.28)
    static let surfaceRaised = Color(red: 0.10, green: 0.14, blue: 0.38)
    static let gold = Color(red: 1.0, green: 0.73, blue: 0.08)
    static let green = Color(red: 0.17, green: 0.88, blue: 0.49)
    static let pink = Color(red: 0.96, green: 0.16, blue: 0.37)
    static let muted = Color(red: 0.56, green: 0.61, blue: 0.79)
    static let border = Color.white.opacity(0.10)
}

struct AppScreenBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(AppTheme.background.ignoresSafeArea())
            .foregroundStyle(.white)
    }
}

extension View {
    func appScreen() -> some View {
        modifier(AppScreenBackground())
    }

    func appCard(padding: CGFloat = 16) -> some View {
        self
            .padding(padding)
            .background(AppTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(AppTheme.border)
            }
    }
}
