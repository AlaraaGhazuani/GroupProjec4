import Foundation
import Network

/// يراقب توفر الإنترنت لعرض حالة «غير متصل» بوضوح.
@MainActor
@Observable
final class NetworkMonitor {

    nonisolated(unsafe) private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "ec.network.monitor")

    private(set) var isConnected = true
    private(set) var isExpensive = false

    init() {
        monitor.pathUpdateHandler = { [weak self] path in
            let connected = path.status == .satisfied
            let expensive = path.isExpensive
            Task { @MainActor [weak self] in
                self?.isConnected = connected
                self?.isExpensive = expensive
            }
        }
        monitor.start(queue: queue)
    }

    deinit {
        monitor.cancel()
    }
}
