import SwiftUI

/// الزر الرئيسي بتدرّج العلامة.
struct PrimaryButton: View {
    let title: String
    var systemImage: String?
    var isLoading: Bool = false
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.light()
            action()
        } label: {
            HStack(spacing: AppSpacing.xs) {
                if isLoading {
                    ProgressView()
                        .tint(.white)
                } else if let systemImage {
                    Image(systemName: systemImage)
                }
                Text(title)
                    .font(AppFont.bodyEmphasis)
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 52)
            .foregroundStyle(.white)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous)
                    .fill(AppColor.brandGradient)
                    .opacity(isEnabled && !isLoading ? 1 : 0.45)
            )
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled || isLoading)
        .accessibilityLabel(title)
    }
}

/// زر ثانوي بحدود خفيفة.
struct SecondaryButton: View {
    let title: String
    var systemImage: String?
    var tint: Color = AppColor.primary
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.light()
            action()
        } label: {
            HStack(spacing: AppSpacing.xs) {
                if let systemImage {
                    Image(systemName: systemImage)
                }
                Text(title)
                    .font(AppFont.bodyEmphasis)
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 50)
            .foregroundStyle(tint)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous)
                    .fill(tint.opacity(0.10))
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous)
                    .strokeBorder(tint.opacity(0.25), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

/// زر نطق كلمة أو جملة إنجليزية.
struct SpeakButton: View {
    let text: String
    var id: String?
    var slow: Bool = false
    var compact: Bool = false

    @Environment(AppEnvironment.self) private var env

    private var isSpeakingThis: Bool {
        env.speechSynthesizer.isSpeaking && env.speechSynthesizer.currentUtteranceID == (id ?? text)
    }

    var body: some View {
        Button {
            Haptics.light()
            if isSpeakingThis {
                env.speechSynthesizer.stop()
            } else {
                env.speechSynthesizer.speak(text, id: id ?? text, slow: slow)
            }
        } label: {
            Image(systemName: isSpeakingThis ? "speaker.wave.2.fill" : "speaker.wave.2")
                .font(.system(size: compact ? 14 : 17, weight: .semibold))
                .foregroundStyle(AppColor.primary)
                .frame(width: compact ? 34 : 44, height: compact ? 34 : 44)
                .background(
                    Circle().fill(AppColor.primary.opacity(0.12))
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isSpeakingThis ? "إيقاف النطق" : "استمع إلى النطق")
    }
}
