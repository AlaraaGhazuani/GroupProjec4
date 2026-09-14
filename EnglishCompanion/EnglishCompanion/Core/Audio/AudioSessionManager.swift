import AVFoundation
import Foundation

/// إدارة جلسة الصوت المشتركة بين التسجيل ونطق النصوص.
enum AudioSessionManager {

    /// يهيّئ الجلسة للتسجيل من الميكروفون.
    static func activateForRecording() throws {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(
                .playAndRecord,
                mode: .measurement,
                options: [.duckOthers, .defaultToSpeaker, .allowBluetooth]
            )
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            throw AppError.audioEngineFailure(error.localizedDescription)
        }
    }

    /// يهيّئ الجلسة لنطق النصوص فقط.
    static func activateForPlayback() throws {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try session.setActive(true, options: [])
        } catch {
            throw AppError.audioEngineFailure(error.localizedDescription)
        }
    }

    /// يوقف الجلسة ويعيد الصوت للتطبيقات الأخرى.
    static func deactivate() {
        try? AVAudioSession.sharedInstance().setActive(
            false,
            options: .notifyOthersOnDeactivation
        )
    }
}
