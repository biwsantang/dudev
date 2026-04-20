import Foundation
import Hummingbird
import NIOCore
import NIOPosix

actor OTLPServer {
    private let port: Int
    private let onLogsReceived: @Sendable ([LogRecord], OTLPResource?) -> Void
    private let onMetricsReceived: @Sendable ([Metric], OTLPResource?) -> Void

    private(set) var isRunning = false

    init(
        port: Int = 4318,
        onLogsReceived: @escaping @Sendable ([LogRecord], OTLPResource?) -> Void,
        onMetricsReceived: @escaping @Sendable ([Metric], OTLPResource?) -> Void = { _, _ in }
    ) {
        self.port = port
        self.onLogsReceived = onLogsReceived
        self.onMetricsReceived = onMetricsReceived
    }

    func start() async throws {
        let logsHandler = onLogsReceived
        let metricsHandler = onMetricsReceived

        let router = Router()

        router.post("v1/logs") { request, context -> HTTPResponse.Status in
            do {
                let body = try await request.decode(as: ExportLogsServiceRequest.self, context: context)
                let resourceLogs = body.resourceLogs ?? []
                for rl in resourceLogs {
                    let resource = rl.resource
                    let records = rl.scopeLogs?.flatMap { $0.logRecords ?? [] } ?? []
                    if !records.isEmpty {
                        logsHandler(records, resource)
                    }
                }
            } catch {
                // Silently ignore malformed requests
            }
            return .ok
        }

        router.post("v1/metrics") { request, context -> HTTPResponse.Status in
            do {
                let body = try await request.decode(as: ExportMetricsServiceRequest.self, context: context)
                let resourceMetrics = body.resourceMetrics ?? []
                for rm in resourceMetrics {
                    let resource = rm.resource
                    let metrics = rm.scopeMetrics?.flatMap { $0.metrics ?? [] } ?? []
                    if !metrics.isEmpty {
                        metricsHandler(metrics, resource)
                    }
                }
            } catch {
                // Silently ignore malformed requests
            }
            return .ok
        }

        let app = Application(
            router: router,
            configuration: .init(address: .hostname("127.0.0.1", port: port))
        )

        isRunning = true

        // Use run() directly which doesn't install signal handlers
        // that would conflict with SwiftUI's lifecycle
        try await app.run()
    }
}
