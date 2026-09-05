import SwiftUI

/// موجة صوتية بسيطة تتحرك مع مستوى الميكروفون.
struct WaveformView: View {
    /// مستوى الصوت من 0 إلى 1.
    var level: Double
    var barCount: Int = 21
    var tint: Color = AppColor.primary

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(alignment: .center, spacing: 4) {
            ForEach(0..<barCount, id: \.self) { index in
                Capsule()
                    .fill(tint.opacity(0.85))
                    .frame(width: 4, height: height(for: index))
            }
        }
        .frame(height: 64)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: level)
        .accessibilityLabel("مستوى الصوت")
        .accessibilityValue("\(Int((level * 100).rounded())) بالمئة")
    }

    /// ارتفاع كل عمود: منحنى ناعم في الوسط يتأثر بمستوى الصوت.
    private func height(for index: Int) -> CGFloat {
        let center = Double(barCount - 1) / 2
        let distance = abs(Double(index) - center) / max(center, 1)
        let shape = 1 - (distance * distance)
        let amplitude = max(0.06, min(1, level))
        let value = 8 + shape * amplitude * 52
        return CGFloat(max(6, value))
    }
}

/// دائرة الميكروفون الكبيرة مع نبضة أثناء التسجيل.
struct MicrophoneButton: View {
    var isRecording: Bool
    var isDisabled: Bool = false
    var level: Double = 0
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button {
            Haptics.medium()
            action()
        } label: {
            ZStack {
                if isRecording && !reduceMotion {
                    Circle()
                        .fill(AppColor.error.opacity(0.18))
                        .frame(width: 108 + CGFloat(level * 26), height: 108 + CGFloat(level * 26))
                }
                Circle()
                    .fill(isRecording ? AppColor.error : AppColor.primary)
                    .frame(width: 88, height: 88)
                    .shadow(
                        color: (isRecording ? AppColor.error : AppColor.primary).opacity(0.35),
                        radius: 16, y: 8
                    )
                Image(systemName: isRecording ? "stop.fill" : "mic.fill")
                    .font(.system(size: 32, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .opacity(isDisabled ? 0.5 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: level)
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .accessibilityLabel(isRecording ? "إيقاف التسجيل" : "ابدأ التسجيل")
        .accessibilityHint(isRecording ? "اضغط لإنهاء التسجيل وتحليل نطقك" : "اضغط ثم تحدث بالإنجليزية")
    }
}
