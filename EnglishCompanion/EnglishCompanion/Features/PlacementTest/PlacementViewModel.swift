import Foundation

/// حالة اختبار تحديد المستوى.
@MainActor
@Observable
final class PlacementViewModel {

    private var engine: PlacementEngine
    private(set) var currentQuestion: QuizQuestion?
    private(set) var result: PlacementResult?
    private(set) var startedAt = Date()

    let totalQuestions: Int

    init(bank: [QuizQuestion], totalQuestions: Int = 25) {
        let engine = PlacementEngine(bank: bank, totalQuestions: totalQuestions)
        self.engine = engine
        self.totalQuestions = engine.totalQuestions
    }

    var answeredCount: Int { engine.answers.count }

    var progress: Double { engine.progress }

    var isFinished: Bool { result != nil }

    var hasQuestions: Bool { !engine.bank.isEmpty }

    func start() {
        startedAt = Date()
        currentQuestion = engine.nextQuestion()
    }

    func submit(_ answer: QuizAnswer) {
        engine.record(answer)
        if engine.isFinished {
            result = engine.result()
            currentQuestion = nil
        } else {
            currentQuestion = engine.nextQuestion()
            if currentQuestion == nil {
                result = engine.result()
            }
        }
    }

    var elapsedSeconds: Int {
        Int(Date().timeIntervalSince(startedAt))
    }
}
