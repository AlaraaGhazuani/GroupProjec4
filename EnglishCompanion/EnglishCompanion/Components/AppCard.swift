import SwiftUI

/// بطاقة ناعمة موحّدة لكل التطبيق.
struct AppCard<Content: View>: View {
    var padding: CGFloat = AppSpacing.md
    var background: Color = AppColor.surface
    @ViewBuilder var content: Content

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.lg, style: .continuous)
                    .fill(background)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.lg, style: .continuous)
                    .strokeBorder(AppColor.border.opacity(0.6), lineWidth: 0.8)
            )
            .shadow(
                color: AppColor.shadow.opacity(AppShadow.cardOpacity),
                radius: AppShadow.cardRadius,
                y: AppShadow.cardY
            )
    }
}

/// عنوان قسم مع إجراء اختياري على الجهة المقابلة.
struct SectionHeader: View {
    let title: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(AppFont.heading)
                .foregroundStyle(AppColor.text)
            Spacer()
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(AppFont.captionEmphasis)
                    .foregroundStyle(AppColor.primary)
            }
        }
        .accessibilityAddTraits(.isHeader)
    }
}
