import Foundation

// MARK: - Logs

struct ExportLogsServiceRequest: Codable {
    let resourceLogs: [ResourceLogs]?
}

struct ResourceLogs: Codable {
    let resource: OTLPResource?
    let scopeLogs: [ScopeLogs]?
}

struct ScopeLogs: Codable {
    let logRecords: [LogRecord]?
}

struct LogRecord: Codable {
    let timeUnixNano: String?
    let observedTimeUnixNano: String?
    let body: AnyValue?
    let attributes: [KeyValue]?

    var timestamp: Date {
        guard let nanoStr = timeUnixNano ?? observedTimeUnixNano,
              let nanos = UInt64(nanoStr) else { return .now }
        return Date(timeIntervalSince1970: TimeInterval(nanos) / 1_000_000_000)
    }

    func attribute(named key: String) -> String? {
        attributes?.first { $0.key == key }?.value.stringValue
    }
}

// MARK: - Metrics

struct ExportMetricsServiceRequest: Codable {
    let resourceMetrics: [ResourceMetrics]?
}

struct ResourceMetrics: Codable {
    let resource: OTLPResource?
    let scopeMetrics: [ScopeMetrics]?
}

struct ScopeMetrics: Codable {
    let metrics: [Metric]?
}

struct Metric: Codable {
    let name: String?
    let description: String?
    let unit: String?
    let sum: MetricSum?
}

struct MetricSum: Codable {
    let dataPoints: [DataPoint]?
}

struct DataPoint: Codable {
    let attributes: [KeyValue]?
    let asInt: String?
    let asDouble: Double?
    let timeUnixNano: String?
}

// MARK: - Common

struct OTLPResource: Codable {
    let attributes: [KeyValue]?

    func attribute(named key: String) -> String? {
        attributes?.first { $0.key == key }?.value.stringValue
    }
}

struct KeyValue: Codable {
    let key: String
    let value: AnyValue
}

struct AnyValue: Codable {
    let stringValue: String?
    let intValue: String?
    let doubleValue: Double?
    let boolValue: Bool?
    let arrayValue: ArrayValue?
    let kvlistValue: KVListValue?

    var displayString: String {
        if let stringValue { return stringValue }
        if let intValue { return intValue }
        if let doubleValue { return String(doubleValue) }
        if let boolValue { return String(boolValue) }
        return ""
    }
}

struct ArrayValue: Codable {
    let values: [AnyValue]?
}

struct KVListValue: Codable {
    let values: [KeyValue]?
}
