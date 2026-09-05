import SwiftUI

/// بطاقة سؤال واحدة تُستخدم في الدروس والاختبارات واختبار تحديد المستوى.
///
/// تدير حالتها بنفسها: اختيار الإجابة ← تحقق ← عرض التصحيح ← التالي.
/// على الشاشة الأم استخدام `.id(question.id)` حتى تُعاد التهيئة مع كل سؤال.
struct QuestionCardView: View {

    let question: QuizQuestion
    var index: Int
    var total: Int
    /// هل نُظهر التصحيح والشرح بعد الإجابة؟ (يُعطَّل في اختبار تحديد المستوى)
    var showsFeedback: Bool = true
    var nextTitle: String = "التالي"
    let onCompleted: (QuizAnswer) -> Void

    @Environment(AppEnvironment.self) private var env

    @State private var selectedIndex: Int?
    @State private var textAnswer: String = ""
    @State private var arranged: [String] = []
    @State private var remaining: [String] = []
    @State private var evaluated: QuizAnswer?
    @FocusState private var isTextFieldFocused: Bool

    private var shuffledOptionIndices: [Int] {
        QuizEngine.stableShuffledIndices(count: question.options.count, seed: question.id)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            header

            AppCard {
                VStack(alignment: .leading, spacing: AppSpacing.md) {
                    Text(question.promptAr)
                        .font(AppFont.callout)
                        .foregroundStyle(AppColor.textSecondary)

                    promptContent
                    answerArea
                }
            }

            if let evaluated, showsFeedback {
                feedbackCard(for: evaluated)
            }

            actionButton
        }
        .onAppear(perform: prepare)
    }

    // MARK: الأجزاء

    private var header: some View {
        HStack {
            Text("سؤال \(index + 1) من \(total)")
                .font(AppFont.captionEmphasis)
                .foregroundStyle(AppColor.textSecondary)
            Spacer()
            TagChip(text: question.skill.arabicName, tint: AppColor.skill(question.skill))
            TagChip(text: question.level.rawValue, tint: AppColor.primary)
        }
    }

    @ViewBuilder
    private var promptContent: some View {
        switch question.type {
        case .listening:
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                HStack(spacing: AppSpacing.sm) {
                    SpeakButton(text: question.audioText ?? "", id: "q-\(question.id)")
                    Text("اضغط للاستماع — يمكنك التكرار.")
                        .font(AppFont.caption)
                        .foregroundStyle(AppColor.textSecondary)
                    Spacer(minLength: 0)
                }
                Button {
                    env.speechSynthesizer.speak(question.audioText ?? "", id: "q-slow-\(question.id)", slow: true)
                } label: {
                    Label("استماع بطيء", systemImage: "tortoise.fill")
                        .font(AppFont.caption)
                        .foregroundStyle(AppColor.primary)
                }
                .buttonStyle(.plain)
                if evaluated != nil, let audio = question.audioText {
                    Text(audio)
                        .font(AppFont.englishBody)
                        .foregroundStyle(AppColor.textSecondary)
                        .environment(\.layoutDirection, .leftToRight)
                }
            }

        case .arrangeWords:
            EmptyView()

        default:
            if !question.promptEn.isEmpty {
                HStack(alignment: .top, spacing: AppSpacing.xs) {
                    Text(question.promptEn)
                        .font(AppFont.english)
                        .foregroundStyle(AppColor.text)
                        .environment(\.layoutDirection, .leftToRight)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    SpeakButton(text: question.promptEn, id: "q-\(question.id)", compact: true)
                }
            }
        }
    }

    @ViewBuilder
    private var answerArea: some View {
        switch question.type {
        case .multipleChoice, .trueFalse, .listening:
            VStack(spacing: AppSpacing.xs) {
                ForEach(shuffledOptionIndices, id: \.self) { optionIndex in
                    optionRow(optionIndex)
                }
            }

        case .fillInBlank:
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                TextField("اكتب الإجابة بالإنجليزية", text: $textAnswer)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(AppFont.englishBody)
                    .environment(\.layoutDirection, .leftToRight)
                    .padding(AppSpacing.sm)
                    .background(
                        RoundedRectangle(cornerRadius: AppRadius.sm, style: .continuous)
                            .fill(AppColor.surfaceMuted)
                    )
                    .focused($isTextFieldFocused)
                    .disabled(evaluated != nil)
                    .submitLabel(.done)
            }

        case .arrangeWords:
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                // منطقة الجملة المبنية
                FlowLayout(spacing: AppSpacing.xs) {
                    ForEach(Array(arranged.enumerated()), id: \.offset) { item in
                        wordChip(item.element, filled: true) {
                            guard evaluated == nil else { return }
                            arranged.remove(at: item.offset)
                            remaining.append(item.element)
                        }
                    }
                }
                .frame(minHeight: 46)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(AppSpacing.xs)
                .background(
                    RoundedRectangle(cornerRadius: AppRadius.sm, style: .continuous)
                        .fill(AppColor.surfaceMuted.opacity(0.7))
                )
                .environment(\.layoutDirection, .leftToRight)

                Divider().overlay(AppColor.separator)

                FlowLayout(spacing: AppSpacing.xs) {
                    ForEach(Array(remaining.enumerated()), id: \.offset) { item in
                        wordChip(item.element, filled: false) {
                            guard evaluated == nil else { return }
                            remaining.remove(at: item.offset)
                            arranged.append(item.element)
                        }
                    }
                }
                .environment(\.layoutDirection, .leftToRight)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func optionRow(_ optionIndex: Int) -> some View {
        let isSelected = selectedIndex == optionIndex
        let isCorrectOption = question.correctIndex == optionIndex
        let answered = evaluated != nil

        var borderColor = AppColor.border
        var background = AppColor.surfaceMuted.opacity(0.5)
        if answered && showsFeedback {
            if isCorrectOption {
                borderColor = AppColor.success
                background = AppColor.success.opacity(0.12)
            } else if isSelected {
                borderColor = AppColor.error
                background = AppColor.error.opacity(0.12)
            }
        } else if isSelected {
            borderColor = AppColor.primary
            background = AppColor.primary.opacity(0.10)
        }

        let optionText = question.options.indices.contains(optionIndex) ? question.options[optionIndex] : ""
        let isArabicOption = question.type == .trueFalse

        return Button {
            guard evaluated == nil else { return }
            Haptics.light()
            selectedIndex = optionIndex
        } label: {
            HStack(spacing: AppSpacing.sm) {
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(isSelected ? AppColor.primary : AppColor.textSecondary)
                Text(optionText)
                    .font(isArabicOption ? AppFont.body : AppFont.englishBody)
                    .foregroundStyle(AppColor.text)
                    .multilineTextAlignment(.leading)
                    .environment(\.layoutDirection, isArabicOption ? .rightToLeft : .leftToRight)
                Spacer(minLength: 0)
                if answered && showsFeedback && isCorrectOption {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(AppColor.success)
                }
            }
            .padding(AppSpacing.sm)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.sm, style: .continuous)
                    .fill(background)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.sm, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: 1.2)
            )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    private func wordChip(_ text: String, filled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text)
                .font(AppFont.englishBody)
                .foregroundStyle(filled ? .white : AppColor.text)
                .padding(.horizontal, AppSpacing.sm)
                .padding(.vertical, AppSpacing.xs)
                .background(
                    Capsule().fill(filled ? AppColor.primary : AppColor.surface)
                )
                .overlay(
                    Capsule().strokeBorder(filled ? Color.clear : AppColor.border, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    private func feedbackCard(for answer: QuizAnswer) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            HStack(spacing: AppSpacing.xs) {
                Image(systemName: answer.isCorrect ? "checkmark.seal.fill" : "xmark.octagon.fill")
                    .foregroundStyle(answer.isCorrect ? AppColor.success : AppColor.error)
                Text(answer.isCorrect ? "إجابة صحيحة" : "إجابة غير صحيحة")
                    .font(AppFont.bodyEmphasis)
                    .foregroundStyle(AppColor.text)
                Spacer(minLength: 0)
            }

            if !answer.isCorrect, let correct = correctAnswerText {
                HStack(alignment: .top, spacing: AppSpacing.xs) {
                    Text("الصواب:")
                        .font(AppFont.caption)
                        .foregroundStyle(AppColor.textSecondary)
                    Text(correct)
                        .font(AppFont.englishBody)
                        .foregroundStyle(AppColor.text)
                        .environment(\.layoutDirection, .leftToRight)
                    SpeakButton(text: correct, compact: true)
                }
            }

            if let explanation = question.explanationAr, !explanation.isEmpty {
                Text(explanation)
                    .font(AppFont.caption)
                    .foregroundStyle(AppColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(AppSpacing.sm)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous)
                .fill((answer.isCorrect ? AppColor.success : AppColor.error).opacity(0.10))
        )
    }

    private var correctAnswerText: String? {
        switch question.type {
        case .multipleChoice, .trueFalse, .listening:
            guard let index = question.correctIndex, question.options.indices.contains(index) else { return nil }
            return question.options[index]
        case .fillInBlank:
            return question.acceptedAnswers.first
        case .arrangeWords:
            return question.correctSentence
        }
    }

    @ViewBuilder
    private var actionButton: some View {
        if evaluated == nil {
            PrimaryButton(
                title: showsFeedback ? "تحقق" : "التالي",
                isEnabled: canSubmit
            ) {
                submit()
            }
        } else {
            PrimaryButton(title: nextTitle, systemImage: "arrow.left") {
                if let evaluated { onCompleted(evaluated) }
            }
        }
    }

    private var canSubmit: Bool {
        switch question.type {
        case .multipleChoice, .trueFalse, .listening:
            return selectedIndex != nil
        case .fillInBlank:
            return !textAnswer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .arrangeWords:
            return remaining.isEmpty && !arranged.isEmpty
        }
    }

    // MARK: المنطق

    private func prepare() {
        guard question.type == .arrangeWords, arranged.isEmpty, remaining.isEmpty else { return }
        remaining = question.scrambledWords
    }

    private func submit() {
        isTextFieldFocused = false
        let response: QuizResponse
        switch question.type {
        case .multipleChoice, .trueFalse, .listening:
            response = selectedIndex.map { QuizResponse.option($0) } ?? .skipped
        case .fillInBlank:
            response = .text(textAnswer)
        case .arrangeWords:
            response = .ordered(arranged)
        }

        let answer = QuizEngine.evaluate(question: question, response: response)
        if answer.isCorrect { Haptics.success() } else { Haptics.warning() }

        if showsFeedback {
            withAnimation(.easeInOut(duration: AppDuration.quick)) {
                evaluated = answer
            }
        } else {
            onCompleted(answer)
        }
    }
}

/// تخطيط بسيط يلفّ العناصر إلى أسطر جديدة (لبطاقات الكلمات).
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var lineHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += lineHeight + spacing
                lineHeight = 0
            }
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
        return CGSize(width: maxWidth == .infinity ? x : maxWidth, height: y + lineHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var lineHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += lineHeight + spacing
                lineHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
    }
}
