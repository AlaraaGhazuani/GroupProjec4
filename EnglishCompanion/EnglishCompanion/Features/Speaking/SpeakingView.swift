import SwiftUI

/// تدريب النطق: تسجيل الصوت ← تحويله إلى نص ← ملاحظات على النطق.
struct SpeakingView: View {

    var prompts: [String] = []
    var titleAr: String = "تدريب النطق"

    @Environment(AppEnvironment.self) private var env
    @State private var model: SpeakingViewModel?

    var body: some View {
        Group {
            if let model {
                content(model)
            } else {
                ProgressView().tint(AppColor.primary)
            }
        }
        .background(AppColor.background.ignoresSafeArea())
        .navigationTitle(titleAr)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            guard model == nil else { return }
            model = SpeakingViewModel(prompts: prompts, store: env.store, ai: env.ai)
        }
        .onDisappear {
            if env.speechRecognizer.isRecording {
                env.speechRecognizer.cancel()
            }
        }
    }

    private func content(_ model: SpeakingViewModel) -> some View {
        ScrollView {
            VStack(spacing: AppSpacing.md) {
                if model.hasPrompts {
                    promptPicker(model)
                } else {
                    AppCard(background: AppColor.primary.opacity(0.08)) {
                        VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                            Text("تحدث بحرية")
                                .font(AppFont.heading)
                                .foregroundStyle(AppColor.text)
                            Text("قل أي جملة بالإنجليزية، وسنعرض لك ما سمعناه والنسخة الصحيحة وملاحظات على نطقك.")
                                .font(AppFont.caption)
                                .foregroundStyle(AppColor.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }

                recorderCard(model)

                if let error = model.error {
                    ErrorStateView(error: error, onDismiss: { model.clearError() })
                }

                if let feedback = model.feedback, model.phase == .result {
                    resultCard(feedback, model: model)
                }
            }
            .padding(.horizontal, AppSpacing.screen)
            .padding(.bottom, AppSpacing.xl)
        }
    }

    private func promptPicker(_ model: SpeakingViewModel) -> some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                SectionHeader(title: "اختر الجملة")
                ForEach(Array(model.prompts.enumerated()), id: \.offset) { item in
                    Button {
                        model.selectPrompt(item.offset)
                    } label: {
                        HStack(alignment: .top, spacing: AppSpacing.xs) {
                            Image(systemName: model.selectedPromptIndex == item.offset
                                  ? "largecircle.fill.circle" : "circle")
                                .foregroundStyle(model.selectedPromptIndex == item.offset
                                                 ? AppColor.primary : AppColor.textSecondary)
                            Text(item.element)
                                .font(AppFont.englishBody)
                                .foregroundStyle(AppColor.text)
                                .environment(\.layoutDirection, .leftToRight)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                            SpeakButton(text: item.element, id: "sp-\(item.offset)", compact: true)
                        }
                        .padding(.vertical, 2)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func recorderCard(_ model: SpeakingViewModel) -> some View {
        AppCard {
            VStack(spacing: AppSpacing.md) {
                if let target = model.targetSentence {
                    VStack(spacing: AppSpacing.xs) {
                        Text("انطق هذه الجملة")
                            .font(AppFont.caption)
                            .foregroundStyle(AppColor.textSecondary)
                        Text(target)
                            .font(AppFont.english)
                            .foregroundStyle(AppColor.text)
                            .environment(\.layoutDirection, .leftToRight)
                            .multilineTextAlignment(.center)
                        HStack(spacing: AppSpacing.xs) {
                            SpeakButton(text: target, id: "target-normal", compact: true)
                            SpeakButton(text: target, id: "target-slow", slow: true, compact: true)
                        }
                    }
                }

                if env.speechRecognizer.isRecording {
                    WaveformView(level: env.speechRecognizer.audioLevel, tint: AppColor.error)
                    Text(env.speechRecognizer.transcript.isEmpty
                         ? "استمع إليك الآن…"
                         : env.speechRecognizer.transcript)
                        .font(AppFont.englishBody)
                        .foregroundStyle(AppColor.text)
                        .environment(\.layoutDirection, .leftToRight)
                        .multilineTextAlignment(.center)
                }

                if model.phase == .processing {
                    HStack(spacing: AppSpacing.xs) {
                        ProgressView().tint(AppColor.primary)
                        Text("جارٍ التحليل…")
                            .font(AppFont.caption)
                            .foregroundStyle(AppColor.textSecondary)
                    }
                }

                MicrophoneButton(
                    isRecording: env.speechRecognizer.isRecording,
                    isDisabled: model.phase == .processing,
                    level: env.speechRecognizer.audioLevel
                ) {
                    Task { await toggle(model) }
                }

                Text(env.speechRecognizer.isRecording
                     ? "اضغط لإيقاف التسجيل"
                     : "اضغط ثم انطق الجملة بوضوح")
                    .font(AppFont.caption)
                    .foregroundStyle(AppColor.textSecondary)

                if case .failed(let error) = env.speechRecognizer.state {
                    ErrorStateView(error: error, onDismiss: { env.speechRecognizer.clearError() })
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func resultCard(_ feedback: AIPronunciationFeedback, model: SpeakingViewModel) -> some View {
        VStack(spacing: AppSpacing.md) {
            AppCard {
                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                    HStack {
                        SectionHeader(title: "النتيجة")
                        Spacer()
                        Text("\(feedback.score)%")
                            .font(AppFont.title)
                            .foregroundStyle(scoreColor(feedback.score))
                            .environment(\.layoutDirection, .leftToRight)
                    }
                    AppProgressBar(value: Double(feedback.score) / 100)

                    labelledText("What you said", feedback.whatYouSaid, tint: AppColor.textSecondary)
                    labelledText("Correct version", feedback.correctVersion, tint: AppColor.success, speak: true)

                    if !feedback.feedbackAr.isEmpty {
                        Text(feedback.feedbackAr)
                            .font(AppFont.callout)
                            .foregroundStyle(AppColor.text)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            if !feedback.mistakes.isEmpty {
                AppCard(background: AppColor.warning.opacity(0.10)) {
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        SectionHeader(title: "كلمات تحتاج انتباهًا")
                        ForEach(feedback.mistakes) { mistake in
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: AppSpacing.xs) {
                                    Text(mistake.word)
                                        .font(AppFont.englishBody)
                                        .foregroundStyle(AppColor.text)
                                        .environment(\.layoutDirection, .leftToRight)
                                    SpeakButton(text: mistake.word, id: "m-\(mistake.id)", slow: true, compact: true)
                                    Spacer(minLength: 0)
                                }
                                Text(mistake.issueAr)
                                    .font(AppFont.caption)
                                    .foregroundStyle(AppColor.textSecondary)
                                Text(mistake.hintAr)
                                    .font(AppFont.caption)
                                    .foregroundStyle(AppColor.primary)
                            }
                        }
                    }
                }
            }

            SecondaryButton(title: "حاول مرة أخرى", systemImage: "arrow.clockwise") {
                model.reset()
            }
        }
    }

    private func labelledText(_ label: String, _ value: String, tint: Color, speak: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(AppFont.caption)
                .foregroundStyle(AppColor.textSecondary)
                .environment(\.layoutDirection, .leftToRight)
            HStack(alignment: .top, spacing: AppSpacing.xs) {
                Text(value.isEmpty ? "—" : value)
                    .font(AppFont.englishBody)
                    .foregroundStyle(tint)
                    .environment(\.layoutDirection, .leftToRight)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if speak && !value.isEmpty {
                    SpeakButton(text: value, id: "correct-\(value)", compact: true)
                }
            }
        }
    }

    private func scoreColor(_ score: Int) -> Color {
        switch score {
        case 80...: return AppColor.success
        case 55..<80: return AppColor.warning
        default: return AppColor.error
        }
    }

    private func toggle(_ model: SpeakingViewModel) async {
        if env.speechRecognizer.isRecording {
            let transcript = env.speechRecognizer.stopRecording()
            env.speechRecognizer.markIdle()
            await model.analyze(spoken: transcript)
        } else {
            env.speechSynthesizer.stop()
            model.markRecording()
            await env.speechRecognizer.startRecording()
        }
    }
}
