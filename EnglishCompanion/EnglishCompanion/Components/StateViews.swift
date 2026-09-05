import SwiftUI

/// حالة فارغة دائمًا مع دعوة لاتخاذ إجراء.
struct EmptyStateView: View {
    let systemImage: String
    let title: String
    let message: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: AppSpacing.md) {
            Image(systemName: systemImage)
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(AppColor.primary.opacity(0.7))

            Text(title)
                .font(AppFont.heading)
                .foregroundStyle(AppColor.text)
                .multilineTextAlignment(.center)

            Text(message)
                .font(AppFont.callout)
                .foregroundStyle(AppColor.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            if let actionTitle, let action {
                PrimaryButton(title: actionTitle, action: action)
                    .padding(.top, AppSpacing.xs)
                    .frame(maxWidth: 280)
            }
        }
        .padding(AppSpacing.lg)
        .frame(maxWidth: .infinity)
    }
}

/// عرض خطأ مع سبب واضح واقتراح عملي.
struct ErrorStateView: View {
    let error: AppError
    var retryTitle: String = "أعد المحاولة"
    var onRetry: (() -> Void)?
    var onDismiss: (() -> Void)?

    var body: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                HStack(spacing: AppSpacing.xs) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(AppColor.error)
                    Text(error.errorDescription ?? "حدث خطأ")
                        .font(AppFont.bodyEmphasis)
                        .foregroundStyle(AppColor.text)
                }

                Text(error.recoveryHintAr)
                    .font(AppFont.caption)
                    .foregroundStyle(AppColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: AppSpacing.xs) {
                    if let onRetry, error.isRetryable {
                        SecondaryButton(title: retryTitle, systemImage: "arrow.clockwise", action: onRetry)
                    }
                    if let onDismiss {
                        SecondaryButton(title: "إخفاء", tint: AppColor.textSecondary, action: onDismiss)
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
    }
}

/// شريط «أنت غير متصل بالإنترنت» يظهر أعلى الشاشة.
struct OfflineBanner: View {
    @Environment(AppEnvironment.self) private var env

    var body: some View {
        Group {
            if !env.network.isConnected {
                HStack(spacing: AppSpacing.xs) {
                    Image(systemName: "wifi.slash")
                    Text("لا يوجد اتصال — يمكنك متابعة المراجعة والدروس المحفوظة.")
                        .font(AppFont.caption)
                        .lineLimit(2)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, AppSpacing.md)
                .padding(.vertical, AppSpacing.xs)
                .background(Capsule().fill(AppColor.warning))
                .padding(.top, AppSpacing.xs)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.easeInOut, value: env.network.isConnected)
    }
}

/// مؤشر كتابة (ثلاث نقاط متحركة) لرسائل المعلّم الذكي.
struct TypingIndicator: View {
    @State private var phase = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let timer = Timer.publish(every: 0.35, on: .main, in: .common).autoconnect()

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .fill(AppColor.textSecondary.opacity(phase == index && !reduceMotion ? 0.9 : 0.35))
                    .frame(width: 7, height: 7)
                    .scaleEffect(phase == index && !reduceMotion ? 1.25 : 1)
            }
        }
        .padding(.horizontal, AppSpacing.sm)
        .padding(.vertical, AppSpacing.xs + 2)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous)
                .fill(AppColor.surfaceMuted)
        )
        .onReceive(timer) { _ in
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 0.25)) {
                phase = (phase + 1) % 3
            }
        }
        .accessibilityLabel("رفيقك يكتب الآن")
    }
}

/// إشعار داخلي يظهر عند فتح إنجاز جديد.
struct AchievementToast: View {
    @Environment(AppEnvironment.self) private var env

    var body: some View {
        Group {
            if let kind = env.store.pendingAchievements.first {
                HStack(spacing: AppSpacing.sm) {
                    Image(systemName: kind.systemImage)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(AppColor.warning)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("إنجاز جديد!")
                            .font(AppFont.captionEmphasis)
                            .foregroundStyle(AppColor.textSecondary)
                        Text(kind.titleAr)
                            .font(AppFont.bodyEmphasis)
                            .foregroundStyle(AppColor.text)
                    }
                    Spacer(minLength: 0)
                }
                .padding(AppSpacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous)
                        .fill(AppColor.surface)
                        .shadow(color: AppColor.shadow.opacity(0.18), radius: 14, y: 6)
                )
                .padding(.horizontal, AppSpacing.screen)
                .padding(.top, AppSpacing.xs)
                .transition(.move(edge: .top).combined(with: .opacity))
                .task(id: kind) {
                    Haptics.success()
                    try? await Task.sleep(nanoseconds: 2_600_000_000)
                    if !env.store.pendingAchievements.isEmpty {
                        env.store.pendingAchievements.removeFirst()
                    }
                }
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: env.store.pendingAchievements)
    }
}
