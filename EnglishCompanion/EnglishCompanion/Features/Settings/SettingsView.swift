import SwiftUI

/// الإعدادات العامة للتطبيق.
struct SettingsView: View {

    @Environment(AppEnvironment.self) private var env
    @State private var showResetConfirm = false
    @State private var name: String = ""

    var body: some View {
        Form {
            Section("الحساب") {
                HStack {
                    Text("الاسم")
                    Spacer()
                    TextField("اسمك", text: $name)
                        .multilineTextAlignment(.trailing)
                        .foregroundStyle(AppColor.textSecondary)
                        .onSubmit(saveName)
                }
                LabeledContent("المستوى", value: env.store.profile.level.displayTitle)
                LabeledContent("نقاط الخبرة", value: "\(env.store.profile.totalXP)")
            }

            Section("اللغة") {
                LabeledContent("لغة الواجهة", value: "العربية")
                LabeledContent("لغة التعلّم", value: "English (US)")
                Text("واجهة التطبيق عربية بالكامل من اليمين إلى اليسار، والمحتوى التعليمي بالإنجليزية.")
                    .font(AppFont.caption)
                    .foregroundStyle(AppColor.textSecondary)
            }

            Section("المظهر") {
                Picker("الوضع", selection: Binding(
                    get: { env.store.settings.theme },
                    set: { newValue in
                        env.store.updateSettings { $0.theme = newValue }
                    }
                )) {
                    ForEach(ThemePreference.allCases) { theme in
                        Text(theme.titleAr).tag(theme)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section("هدف التعلّم اليومي") {
                Picker("الدقائق يوميًا", selection: Binding(
                    get: { env.store.settings.dailyGoalMinutes },
                    set: { newValue in
                        env.store.updateSettings { $0.dailyGoalMinutes = newValue }
                    }
                )) {
                    ForEach([5, 10, 15, 20, 30, 45, 60], id: \.self) { minutes in
                        Text("\(minutes) دقيقة").tag(minutes)
                    }
                }
            }

            NotificationSettingsSection()

            Section("الصوت واللمس") {
                Toggle("نطق الكلمات تلقائيًا", isOn: Binding(
                    get: { env.store.settings.autoPlayPronunciation },
                    set: { value in env.store.updateSettings { $0.autoPlayPronunciation = value } }
                ))
                Toggle("المؤثرات اللمسية", isOn: Binding(
                    get: { env.store.settings.hapticsEnabled },
                    set: { value in
                        env.store.updateSettings { $0.hapticsEnabled = value }
                        Haptics.isEnabled = value
                    }
                ))
            }

            Section("الذكاء الاصطناعي") {
                NavigationLink {
                    AISettingsView()
                } label: {
                    HStack {
                        Label("إعدادات الذكاء الاصطناعي", systemImage: "cpu")
                        Spacer()
                        Text(env.ai.isDemoMode ? "تجريبي" : env.ai.providerKind.rawValue)
                            .font(AppFont.caption)
                            .foregroundStyle(env.ai.isDemoMode ? AppColor.warning : AppColor.success)
                    }
                }
            }

            Section("الاشتراك") {
                NavigationLink {
                    PaywallView()
                } label: {
                    Label("النسخة المميزة", systemImage: "sparkles")
                }
            }

            Section("عن التطبيق") {
                NavigationLink {
                    AboutView()
                } label: {
                    Label("عن رفيق الإنجليزي", systemImage: "info.circle")
                }
                NavigationLink {
                    PrivacyView()
                } label: {
                    Label("الخصوصية", systemImage: "hand.raised")
                }
                NavigationLink {
                    TermsView()
                } label: {
                    Label("شروط الاستخدام", systemImage: "doc.text")
                }
                LabeledContent("الإصدار", value: "\(AppConfiguration.appVersion) (\(AppConfiguration.buildNumber))")
            }

            Section {
                Button(role: .destructive) {
                    showResetConfirm = true
                } label: {
                    Label("إعادة تعيين كل التقدّم", systemImage: "trash")
                }
            } footer: {
                Text("سيُحذف تقدّمك ونقاطك وكلماتك ومحادثاتك من هذا الجهاز نهائيًا.")
            }
        }
        .navigationTitle("الإعدادات")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { name = env.store.profile.displayName }
        .onDisappear(perform: saveName)
        .confirmationDialog(
            "هل تريد حذف كل تقدّمك؟",
            isPresented: $showResetConfirm,
            titleVisibility: .visible
        ) {
            Button("نعم، احذف كل شيء", role: .destructive) {
                env.store.resetAllProgress()
            }
            Button("إلغاء", role: .cancel) {}
        } message: {
            Text("لا يمكن التراجع عن هذا الإجراء.")
        }
    }

    private func saveName() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed != env.store.profile.displayName else { return }
        env.store.completeOnboarding(name: trimmed)
    }
}

/// قسم الإشعارات — لا يطلب الإذن إلا بعد شرح الفائدة.
struct NotificationSettingsSection: View {

    @Environment(AppEnvironment.self) private var env
    @State private var reminderDate = Date()

    var body: some View {
        Section {
            Toggle("تذكير يومي", isOn: Binding(
                get: { env.store.settings.notificationsEnabled },
                set: { value in Task { await toggle(value) } }
            ))

            if env.store.settings.notificationsEnabled {
                DatePicker(
                    "وقت التذكير",
                    selection: $reminderDate,
                    displayedComponents: .hourAndMinute
                )
                .onChange(of: reminderDate) {
                    Task { await updateTime() }
                }
            }

            if env.notifications.authorizationStatus == .denied {
                Text("الإشعارات موقوفة من إعدادات النظام. افتح الإعدادات ← رفيق الإنجليزي ← الإشعارات لتفعيلها.")
                    .font(AppFont.caption)
                    .foregroundStyle(AppColor.warning)
            }
        } header: {
            Text("الإشعارات")
        } footer: {
            Text("تذكير واحد في اليوم يساعدك على الحفاظ على سلسلتك. لن نطلب الإذن إلا عند تفعيلك للتذكير.")
        }
        .onAppear {
            var components = DateComponents()
            components.hour = env.store.settings.reminderHour
            components.minute = env.store.settings.reminderMinute
            reminderDate = DateTools.calendar.date(from: components) ?? Date()
        }
    }

    private func toggle(_ value: Bool) async {
        if value {
            let granted = env.notifications.isAuthorized
                ? true
                : await env.notifications.requestAuthorization()
            guard granted else {
                env.store.updateSettings { $0.notificationsEnabled = false }
                return
            }
            env.store.updateSettings { $0.notificationsEnabled = true }
            await updateTime()
        } else {
            env.store.updateSettings { $0.notificationsEnabled = false }
            await env.notifications.cancelDailyReminder()
        }
    }

    private func updateTime() async {
        let components = DateTools.calendar.dateComponents([.hour, .minute], from: reminderDate)
        let hour = components.hour ?? 20
        let minute = components.minute ?? 0
        env.store.updateSettings {
            $0.reminderHour = hour
            $0.reminderMinute = minute
        }
        await env.notifications.scheduleDailyReminder(
            hour: hour,
            minute: minute,
            streak: env.store.profile.currentStreak
        )
    }
}
