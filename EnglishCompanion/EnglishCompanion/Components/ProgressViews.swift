import SwiftUI

/// شريط تقدّم أفقي ناعم.
struct AppProgressBar: View {
    var value: Double
    var height: CGFloat = 10
    var tint: LinearGradient = AppColor.brandGradient

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(AppColor.surfaceMuted)
                Capsule()
                    .fill(tint)
                    .frame(width: max(0, min(1, value)) * geometry.size.width)
            }
        }
        .frame(height: height)
        .accessibilityElement()
        .accessibilityLabel("التقدّم")
        .accessibilityValue("\(Int((max(0, min(1, value)) * 100).rounded())) بالمئة")
    }
}

/// حلقة تقدّم دائرية مع نص في المنتصف.
struct ProgressRing: View {
    var value: Double
    var size: CGFloat = 76
    var lineWidth: CGFloat = 9
    var label: String

    var body: some View {
        ZStack {
            Circle()
                .stroke(AppColor.surfaceMuted, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.001, min(1, value)))
                .stroke(
                    AppColor.brandGradient,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
            Text(label)
                .font(AppFont.captionEmphasis)
                .foregroundStyle(AppColor.text)
                .environment(\.layoutDirection, .leftToRight)
        }
        .frame(width: size, height: size)
        .accessibilityElement()
        .accessibilityLabel("نسبة الإنجاز")
        .accessibilityValue(label)
    }
}

/// شريحة إحصائية صغيرة (رمز + قيمة + وصف).
struct StatChip: View {
    let systemImage: String
    let value: String
    let caption: String
    var tint: Color = AppColor.primary

    var body: some View {
        VStack(spacing: AppSpacing.xxs) {
            Image(systemName: systemImage)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(tint)
            Text(value)
                .font(AppFont.bodyEmphasis)
                .foregroundStyle(AppColor.text)
            Text(caption)
                .font(AppFont.caption)
                .foregroundStyle(AppColor.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous)
                .fill(AppColor.surfaceMuted.opacity(0.6))
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(caption): \(value)")
    }
}

/// شارة المستوى (A1 … C2).
struct LevelBadge: View {
    let level: CEFRLevel
    var showsName: Bool = true

    var body: some View {
        HStack(spacing: AppSpacing.xxs) {
            Text(level.rawValue)
                .font(.system(.subheadline, design: .rounded, weight: .bold))
                .environment(\.layoutDirection, .leftToRight)
            if showsName {
                Text(level.arabicName)
                    .font(AppFont.caption)
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, AppSpacing.sm)
        .padding(.vertical, 6)
        .background(Capsule().fill(AppColor.brandGradient))
        .accessibilityLabel("المستوى \(level.rawValue)، \(level.arabicName)")
    }
}
