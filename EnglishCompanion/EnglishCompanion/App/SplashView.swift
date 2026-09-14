import SwiftUI

/// شاشة البداية: شعار التطبيق واسمه ثم انتقال ناعم.
struct SplashView: View {
    @State private var appeared = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            AppColor.background.ignoresSafeArea()

            VStack(spacing: AppSpacing.lg) {
                AppLogoMark(size: 108)
                    .scaleEffect(appeared || reduceMotion ? 1 : 0.85)
                    .opacity(appeared || reduceMotion ? 1 : 0)

                VStack(spacing: AppSpacing.xs) {
                    Text("رفيق الإنجليزي")
                        .font(AppFont.display)
                        .foregroundStyle(AppColor.text)

                    Text("تعلّم الإنجليزية بطريقتك.")
                        .font(AppFont.callout)
                        .foregroundStyle(AppColor.textSecondary)
                }
                .opacity(appeared || reduceMotion ? 1 : 0)
                .offset(y: appeared || reduceMotion ? 0 : 12)
            }
            .padding(AppSpacing.xl)
        }
        .onAppear {
            guard !reduceMotion else { appeared = true; return }
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                appeared = true
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("رفيق الإنجليزي، تعلّم الإنجليزية بطريقتك")
    }
}

/// شعار التطبيق: حرف E داخل فقاعة حوار.
struct AppLogoMark: View {
    var size: CGFloat = 88

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(AppColor.brandGradient)
                .frame(width: size, height: size)
                .shadow(color: AppColor.primary.opacity(0.35), radius: size * 0.18, y: size * 0.08)

            Image(systemName: "text.bubble.fill")
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundStyle(.white.opacity(0.22))

            Text("E")
                .font(.system(size: size * 0.46, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .environment(\.layoutDirection, .leftToRight)
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    SplashView()
}
