import SwiftUI

/// إعدادات مزوّد الذكاء الاصطناعي. المفتاح يُحفظ في Keychain فقط.
struct AISettingsView: View {

    @Environment(AppEnvironment.self) private var env

    @State private var provider: AIProviderKind = .demo
    @State private var baseURL: String = ""
    @State private var model: String = ""
    @State private var apiKey: String = ""
    @State private var hasStoredKey = false
    @State private var savedMessage: String?

    var body: some View {
        Form {
            Section {
                Picker("المزوّد", selection: $provider) {
                    ForEach(AIProviderKind.allCases) { kind in
                        Text(kind.titleAr).tag(kind)
                    }
                }
                .onChange(of: provider) {
                    if baseURL.isEmpty || !provider.suggestedBaseURL.isEmpty {
                        baseURL = provider.suggestedBaseURL
                    }
                    if model.isEmpty || !provider.suggestedModel.isEmpty {
                        model = provider.suggestedModel
                    }
                }
            } header: {
                Text("المزوّد")
            } footer: {
                Text("يمكنك استخدام OpenAI أو Anthropic أو Gemini أو أي خادم متوافق مع مسار /v1/chat/completions.")
            }

            if provider.requiresAPIKey {
                Section {
                    TextField("https://api.openai.com", text: $baseURL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                        .environment(\.layoutDirection, .leftToRight)

                    TextField("اسم النموذج", text: $model)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .environment(\.layoutDirection, .leftToRight)

                    SecureField(hasStoredKey ? "مفتاح محفوظ — اكتب مفتاحًا جديدًا لتغييره" : "API Key", text: $apiKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .environment(\.layoutDirection, .leftToRight)
                } header: {
                    Text("الاتصال")
                } footer: {
                    Text("يُحفظ المفتاح في Keychain على جهازك فقط. لا يُرسل إلى أي خادم غير المزوّد الذي اخترته، ولا يظهر في السجلات، ولا يُخزَّن داخل الكود.")
                }
            }

            Section {
                Button {
                    save()
                } label: {
                    Label("حفظ الإعدادات", systemImage: "checkmark.circle")
                }

                if hasStoredKey {
                    Button(role: .destructive) {
                        KeychainStore.delete(.aiAPIKey)
                        apiKey = ""
                        hasStoredKey = false
                        env.store.updateSettings { $0.hasStoredAPIKey = false }
                        env.rebuildAIService()
                        savedMessage = "تم حذف المفتاح."
                    } label: {
                        Label("احذف المفتاح المحفوظ", systemImage: "trash")
                    }
                }
            }

            Section("الحالة الحالية") {
                LabeledContent("الوضع", value: env.ai.isDemoMode ? "تجريبي (بدون إنترنت)" : "متصل")
                LabeledContent("المزوّد", value: env.ai.providerKind.titleAr)
                if let savedMessage {
                    Text(savedMessage)
                        .font(AppFont.caption)
                        .foregroundStyle(AppColor.success)
                }
            }

            Section {
                Text("""
                الوضع التجريبي يعمل بالكامل داخل الجهاز بمحرّك قواعد محدود، وليس ذكاءً اصطناعيًا. \
                يصحّح أخطاءً شائعة فقط ويعطي ردودًا قصيرة من قوالب. \
                لتفعيل المحادثة الحقيقية وتحليل النطق المتقدم، أضف مفتاح مزوّد.
                """)
                .font(AppFont.caption)
                .foregroundStyle(AppColor.textSecondary)
            } header: {
                Text("ما الفرق؟")
            }
        }
        .navigationTitle("إعدادات الذكاء الاصطناعي")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: load)
    }

    private func load() {
        provider = env.store.settings.aiProvider
        baseURL = env.store.settings.aiBaseURL.isEmpty
            ? provider.suggestedBaseURL
            : env.store.settings.aiBaseURL
        model = env.store.settings.aiModel.isEmpty
            ? provider.suggestedModel
            : env.store.settings.aiModel
        hasStoredKey = KeychainStore.exists(.aiAPIKey)
    }

    private func save() {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedKey.isEmpty {
            KeychainStore.set(trimmedKey, for: .aiAPIKey)
            apiKey = ""
            hasStoredKey = true
        }
        env.store.updateSettings {
            $0.aiProvider = provider
            $0.aiBaseURL = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
            $0.aiModel = model.trimmingCharacters(in: .whitespacesAndNewlines)
            $0.hasStoredAPIKey = hasStoredKey
        }
        env.rebuildAIService()
        savedMessage = env.ai.isDemoMode
            ? "حُفظت الإعدادات، لكن التطبيق ما زال في الوضع التجريبي. تأكد من المفتاح واسم النموذج والعنوان."
            : "تم الحفظ. المحادثة الآن متصلة بالمزوّد."
        Haptics.success()
    }
}
