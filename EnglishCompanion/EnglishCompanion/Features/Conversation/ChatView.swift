import SwiftUI

/// شاشة المحادثة: رسائل، إدخال نصي، وميكروفون.
struct ChatView: View {

    let mode: ConversationMode
    let scenario: RolePlayScenario?

    @Environment(AppEnvironment.self) private var env
    @Environment(\.dismiss) private var dismiss

    @State private var model: ChatViewModel?
    @State private var showReport = false
    @FocusState private var inputFocused: Bool

    var body: some View {
        Group {
            if let model {
                chatBody(model)
            } else {
                ProgressView().tint(AppColor.primary)
            }
        }
        .background(AppColor.background.ignoresSafeArea())
        .navigationTitle(scenario?.titleAr ?? mode.titleAr)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("إنهاء وتقييم") {
                    Task {
                        await model?.finish()
                        showReport = true
                    }
                }
                .font(AppFont.captionEmphasis)
                .disabled((model?.userMessageCount ?? 0) == 0 || model?.isEvaluating == true)
            }
        }
        .onAppear {
            guard model == nil else { return }
            let created = ChatViewModel(
                mode: mode,
                scenario: scenario,
                store: env.store,
                ai: env.ai
            )
            created.start()
            model = created
        }
        .navigationDestination(isPresented: $showReport) {
            if let model, let conversation = model.conversation {
                ConversationReportView(
                    conversation: conversation,
                    evaluation: model.evaluation,
                    error: model.error
                )
            }
        }
    }

    private func chatBody(_ model: ChatViewModel) -> some View {
        VStack(spacing: 0) {
            if model.isDemoMode {
                demoBar
            }

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: AppSpacing.md) {
                        if let scenario {
                            scenarioCard(scenario)
                        }

                        ForEach(model.messages) { message in
                            ChatBubbleView(
                                role: message.role,
                                text: message.text,
                                corrections: decodeCorrections(message),
                                isFromSpeech: message.isFromSpeech,
                                onRetry: message.role == .assistant && message.id == model.messages.last?.id
                                    ? { Task { await model.retryLastReply() } }
                                    : nil
                            )
                            .id(message.id)
                        }

                        if model.isSending {
                            HStack {
                                TypingIndicator()
                                Spacer()
                            }
                            .id("typing")
                        }

                        if let error = model.error {
                            ErrorStateView(
                                error: error,
                                onRetry: { Task { await model.retryLastReply() } },
                                onDismiss: { model.clearError() }
                            )
                            .id("error")
                        }
                    }
                    .padding(.horizontal, AppSpacing.screen)
                    .padding(.vertical, AppSpacing.md)
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: model.messages.count) {
                    scrollToBottom(proxy, model: model)
                }
                .onChange(of: model.isSending) {
                    scrollToBottom(proxy, model: model)
                }
            }

            inputBar(model)
        }
    }

    private var demoBar: some View {
        HStack(spacing: AppSpacing.xs) {
            Image(systemName: "exclamationmark.circle.fill")
            Text("الوضع التجريبي — ردود محدودة داخل الجهاز، بدون ذكاء اصطناعي حقيقي.")
                .font(AppFont.caption)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .foregroundStyle(AppColor.warning)
        .padding(.horizontal, AppSpacing.screen)
        .padding(.vertical, AppSpacing.xs)
        .background(AppColor.warning.opacity(0.12))
    }

    private func scenarioCard(_ scenario: RolePlayScenario) -> some View {
        AppCard(background: AppColor.secondary.opacity(0.10)) {
            VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                Label(scenario.titleAr, systemImage: scenario.systemImage)
                    .font(AppFont.bodyEmphasis)
                    .foregroundStyle(AppColor.text)
                Text(scenario.situationEn)
                    .font(AppFont.caption)
                    .foregroundStyle(AppColor.textSecondary)
                    .environment(\.layoutDirection, .leftToRight)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func inputBar(_ model: ChatViewModel) -> some View {
        VStack(spacing: AppSpacing.xs) {
            if env.speechRecognizer.isRecording {
                VStack(spacing: AppSpacing.xs) {
                    WaveformView(level: env.speechRecognizer.audioLevel)
                    Text(env.speechRecognizer.transcript.isEmpty
                         ? "تحدث الآن بالإنجليزية…"
                         : env.speechRecognizer.transcript)
                        .font(AppFont.englishBody)
                        .foregroundStyle(AppColor.text)
                        .environment(\.layoutDirection, .leftToRight)
                        .multilineTextAlignment(.center)
                        .lineLimit(3)
                }
                .padding(.horizontal, AppSpacing.screen)
            }

            if case .failed(let error) = env.speechRecognizer.state {
                ErrorStateView(error: error, onDismiss: { env.speechRecognizer.clearError() })
                    .padding(.horizontal, AppSpacing.screen)
            }

            HStack(spacing: AppSpacing.xs) {
                Button {
                    Task { await toggleRecording(model) }
                } label: {
                    Image(systemName: env.speechRecognizer.isRecording ? "stop.circle.fill" : "mic.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(env.speechRecognizer.isRecording ? AppColor.error : AppColor.primary)
                        .frame(width: 44, height: 44)
                        .background(
                            Circle().fill((env.speechRecognizer.isRecording ? AppColor.error : AppColor.primary).opacity(0.12))
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(env.speechRecognizer.isRecording ? "إيقاف التسجيل" : "التحدث بالميكروفون")

                TextField("اكتب رسالتك بالإنجليزية…", text: Binding(
                    get: { model.inputText },
                    set: { model.inputText = $0 }
                ), axis: .vertical)
                    .font(AppFont.englishBody)
                    .environment(\.layoutDirection, .leftToRight)
                    .textInputAutocapitalization(.sentences)
                    .lineLimit(1...4)
                    .padding(.horizontal, AppSpacing.sm)
                    .padding(.vertical, AppSpacing.xs + 2)
                    .background(
                        RoundedRectangle(cornerRadius: AppRadius.lg, style: .continuous)
                            .fill(AppColor.surfaceMuted)
                    )
                    .focused($inputFocused)

                Button {
                    let text = model.inputText
                    inputFocused = false
                    Task { await model.send(text) }
                } label: {
                    Image(systemName: "paperplane.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(
                            Circle().fill(model.canSend ? AnyShapeStyle(AppColor.brandGradient)
                                                        : AnyShapeStyle(AppColor.border))
                        )
                }
                .buttonStyle(.plain)
                .disabled(!model.canSend)
                .accessibilityLabel("إرسال")
            }
            .padding(.horizontal, AppSpacing.screen)
            .padding(.vertical, AppSpacing.xs)
        }
        .background(AppColor.surface.ignoresSafeArea(edges: .bottom))
    }

    private func toggleRecording(_ model: ChatViewModel) async {
        if env.speechRecognizer.isRecording {
            let transcript = env.speechRecognizer.stopRecording()
            env.speechRecognizer.markIdle()
            if !transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                await model.send(transcript, isFromSpeech: true)
            }
        } else {
            env.speechSynthesizer.stop()
            await env.speechRecognizer.startRecording()
        }
    }

    private func decodeCorrections(_ message: ConversationMessageRecord) -> [AICorrection] {
        guard let data = message.correctionsData else { return [] }
        return (try? JSONDecoder().decode([AICorrection].self, from: data)) ?? []
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy, model: ChatViewModel) {
        withAnimation(.easeOut(duration: AppDuration.quick)) {
            if model.isSending {
                proxy.scrollTo("typing", anchor: .bottom)
            } else if let last = model.messages.last {
                proxy.scrollTo(last.id, anchor: .bottom)
            }
        }
    }
}
