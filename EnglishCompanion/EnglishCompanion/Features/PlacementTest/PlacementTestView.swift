import SwiftUI

/// شاشة أسئلة اختبار تحديد المستوى.
struct PlacementTestView: View {

    @Environment(AppEnvironment.self) private var env
    @State private var model: PlacementViewModel?

    var body: some View {
        Group {
            if let model {
                content(model)
            } else {
                ProgressView().tint(AppColor.primary)
            }
        }
        .background(AppColor.background.ignoresSafeArea())
        .navigationTitle("تحديد المستوى")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .onAppear {
            guard model == nil else { return }
            let created = PlacementViewModel(bank: env.curriculum.placementBank)
            created.start()
            model = created
        }
    }

    @ViewBuilder
    private func content(_ model: PlacementViewModel) -> some View {
        if !model.hasQuestions {
            EmptyStateView(
                systemImage: "exclamationmark.triangle",
                title: "تعذّر تحميل أسئلة الاختبار",
                message: "المحتوى التعليمي غير متوفر. أعد تثبيت التطبيق للحصول على أحدث نسخة.",
                actionTitle: "ابدأ من المستوى A1"
            ) {
                env.store.applyPlacement(
                    PlacementResult(level: .a1, correctCount: 0, totalCount: 0,
                                    skillAccuracy: [:], levelAccuracy: [:])
                )
            }
        } else if let result = model.result {
            PlacementResultView(result: result, seconds: model.elapsedSeconds)
        } else if let question = model.currentQuestion {
            ScrollView {
                VStack(spacing: AppSpacing.md) {
                    VStack(spacing: AppSpacing.xs) {
                        AppProgressBar(value: model.progress)
                        HStack {
                            Text("\(model.answeredCount) من \(model.totalQuestions)")
                                .font(AppFont.caption)
                                .foregroundStyle(AppColor.textSecondary)
                            Spacer()
                            Text("لا تقلق من الخطأ — الاختبار يتكيّف معك.")
                                .font(AppFont.caption)
                                .foregroundStyle(AppColor.textSecondary)
                        }
                    }
                    .padding(.top, AppSpacing.xs)

                    QuestionCardView(
                        question: question,
                        index: model.answeredCount,
                        total: model.totalQuestions,
                        showsFeedback: false,
                        nextTitle: "التالي"
                    ) { answer in
                        withAnimation(.easeInOut(duration: AppDuration.quick)) {
                            model.submit(answer)
                        }
                    }
                    .id(question.id)
                }
                .padding(.horizontal, AppSpacing.screen)
                .padding(.bottom, AppSpacing.xl)
            }
            .scrollDismissesKeyboard(.interactively)
        } else {
            ProgressView().tint(AppColor.primary)
        }
    }
}
