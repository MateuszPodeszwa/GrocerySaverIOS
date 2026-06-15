import SwiftUI
import AuthenticationServices

/// Sign-in gate offering **Sign in with Apple only**. Shown after onboarding,
/// once, for users without a valid Apple credential. Keeps account creation
/// private (no email/password) and meets Apple's social-login requirement.
struct SignInView: View {
    @Environment(ThemeManager.self) private var themeManager
    @Environment(AppEnvironment.self) private var env

    private var theme: AppTheme { themeManager.theme }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: "0C7C41"), Color(hex: "063B20")], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()
                AppMark(size: 96, radius: 24)
                Text("Grocery Saver")
                    .font(.system(size: 34, weight: .heavy)).tracking(-0.7).foregroundStyle(.white)
                    .padding(.top, 26)
                Text("Sign in to sync your savings and contribute to your community's prices.")
                    .font(.system(size: 16)).foregroundStyle(.white.opacity(0.82))
                    .multilineTextAlignment(.center).padding(.top, 10).padding(.horizontal, 36)
                Spacer()

                SignInWithAppleButton(.signIn) { request in
                    env.auth.configureRequest(request)
                } onCompletion: { result in
                    env.auth.handle(result)
                }
                .signInWithAppleButtonStyle(.white)
                .frame(height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .padding(.horizontal, 28)

                if let error = env.auth.lastError {
                    Text(error).font(.system(size: 12.5)).foregroundStyle(.white.opacity(0.8))
                        .multilineTextAlignment(.center).padding(.top, 10).padding(.horizontal, 28)
                }

                Text("We only use your Apple ID to secure your account. Your name and email are never shared with other users.")
                    .font(.system(size: 11.5)).foregroundStyle(.white.opacity(0.6))
                    .multilineTextAlignment(.center)
                    .padding(.top, 16).padding(.horizontal, 32).padding(.bottom, 44)
            }
        }
        .preferredColorScheme(.dark)
    }
}
