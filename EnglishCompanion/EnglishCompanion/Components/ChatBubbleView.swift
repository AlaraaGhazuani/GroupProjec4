import SwiftUI
import UIKit

/// فقاعة رسالة في شاشة المحادثة.
struct ChatBubbleView: View {
    let role: ChatRole
    let text: String
    var corrections: [AICorrection] = []
    var isFromSpeech: Bool = false
    var onCopy: (() -> Void)?
    var onRetry: (() -> Void)?

    @Environment(AppEnvironment.self) private var env

    private var isUser: Bool { role == .user }

    var body: some View {
        VStack(alignment: isUser ? .trailing : .leading, spacing: AppSpacing.xs) {
            HStack(alignment: .bottom, spacing: AppSpacing.xs) {
                if isUser { Spacer(minLength: 40) }

                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                    Text(text)
                        .font(AppFont.englishBody)
                        .foregroundStyle(isUser ? .white : AppColor.text)
                        .environment(\.layoutDirection, .leftToRight)
                        .multilineTextAlignment(.leading)
                        .textSelection(.enabled)

                    if isFromSpeech {
                        Label("من الميكروفون", systemImage: "mic.fill")
                            .font(AppFont.caption)
                            .foregroundStyle(isUser ? .white.opacity(0.8) : AppColor.textSecondary)
                    }
                }
                .padding(.horizontal, AppSpacing.sm + 2)
                .padding(.vertical, AppSpacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: AppRadius.lg, style: .continuous)
                        .fill(isUser ? AnyShapeStyle(AppColor.brandGradient) : AnyShapeStyle(AppColor.surface))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.lg, style: .continuous)
                        .strokeBorder(isUser ? Color.clear : AppColor.border.opacity(0.7), lineWidth: 0.8)
                )

                if !isUser { Spacer(minLength: 40) }
            }

            if !isUser {
                HStack(spacing: AppSpacing.xs) {
                    SpeakButton(text: text, compact: true)

                    Button {
                        UIPasteboard.general.string = text
                        Haptics.light()
                        onCopy?()
                    } label: {
                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(AppColor.textSecondary)
                            .frame(width: 34, height: 34)
                            .background(Circle().fill(AppColor.surfaceMuted))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("نسخ النص")

                    if let onRetry {
                        Button(action: onRetry) {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(AppColor.textSecondary)
                                .frame(width: 34, height: 34)
                                .background(Circle().fill(AppColor.surfaceMuted))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("إعادة توليد الرد")
                    }
                    Spacer(minLength: 0)
                }
            }

            if !corrections.isEmpty {
                CorrectionsCard(corrections: corrections)
            }
        }
        .frame(maxWidth: .infinity, alignment: isUser ? .trailing : .leading)
    }
}

/// بطاقة تصحيح الأخطاء: الخطأ ثم الصواب ثم السبب بالعربية.
struct CorrectionsCard: View {
    let corrections: [AICorrection]

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            ForEach(corrections) { correction in
                VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                    HStack(alignment: .top, spacing: AppSpacing.xs) {
                        Text("❌")
                        Text(correction.original)
                            .font(AppFont.englishBody)
                            .strikethrough(true, color: AppColor.error.opacity(0.6))
                            .foregroundStyle(AppColor.textSecondary)
                            .environment(\.layoutDirection, .leftToRight)
                    }
                    HStack(alignment: .top, spacing: AppSpacing.xs) {
                        Text("✅")
                        Text(correction.corrected)
                            .font(AppFont.englishBody)
                            .foregroundStyle(AppColor.text)
                            .environment(\.layoutDirection, .leftToRight)
                        SpeakButton(text: correction.corrected, compact: true)
                    }
                    if !correction.explanationAr.isEmpty {
                        Text("السبب: \(correction.explanationAr)")
                            .font(AppFont.caption)
                            .foregroundStyle(AppColor.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                if correction.id != corrections.last?.id {
                    Divider().overlay(AppColor.separator)
                }
            }
        }
        .padding(AppSpacing.sm)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous)
                .fill(AppColor.warning.opacity(0.10))
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous)
                .strokeBorder(AppColor.warning.opacity(0.30), lineWidth: 1)
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel("تصحيح الأخطاء")
    }
}
