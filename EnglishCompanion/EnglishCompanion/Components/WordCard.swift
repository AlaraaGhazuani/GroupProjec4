import SwiftUI

/// بطاقة كلمة: الكلمة الإنجليزية، النطق، المعنى، والمثال.
struct WordCard: View {
    let word: VocabularyWord
    var isSaved: Bool = false
    var showsExample: Bool = true
    var onToggleSave: (() -> Void)?
    var onTap: (() -> Void)?

    var body: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(word.en)
                            .font(AppFont.english)
                            .foregroundStyle(AppColor.text)
                            .environment(\.layoutDirection, .leftToRight)
                        Text(word.phonetic)
                            .font(AppFont.mono)
                            .foregroundStyle(AppColor.textSecondary)
                            .environment(\.layoutDirection, .leftToRight)
                    }
                    Spacer(minLength: AppSpacing.xs)
                    SpeakButton(text: word.en, id: "word-\(word.id)", compact: true)
                    if let onToggleSave {
                        Button(action: onToggleSave) {
                            Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(isSaved ? AppColor.primary : AppColor.textSecondary)
                                .frame(width: 34, height: 34)
                                .background(Circle().fill(AppColor.surfaceMuted))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(isSaved ? "إزالة من المراجعة" : "أضف للمراجعة")
                    }
                }

                Text(word.ar)
                    .font(AppFont.bodyEmphasis)
                    .foregroundStyle(AppColor.primary)

                if showsExample {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(word.example)
                            .font(AppFont.englishBody)
                            .foregroundStyle(AppColor.text)
                            .environment(\.layoutDirection, .leftToRight)
                        Text(word.exampleAr)
                            .font(AppFont.caption)
                            .foregroundStyle(AppColor.textSecondary)
                    }
                }

                HStack(spacing: AppSpacing.xs) {
                    TagChip(text: word.partOfSpeechAr, tint: AppColor.info)
                    TagChip(text: word.category, tint: AppColor.secondary)
                    TagChip(text: word.difficultyAr, tint: AppColor.warning)
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { onTap?() }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(word.en)، \(word.ar)")
    }
}

/// شريحة وسم صغيرة.
struct TagChip: View {
    let text: String
    var tint: Color = AppColor.primary

    var body: some View {
        Text(text)
            .font(AppFont.caption)
            .foregroundStyle(tint)
            .padding(.horizontal, AppSpacing.xs)
            .padding(.vertical, 3)
            .background(Capsule().fill(tint.opacity(0.12)))
            .lineLimit(1)
    }
}
