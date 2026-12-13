// Shared by LiveBridgeKit (app side) and StatusLiveWidget (extension side).
// The definition must stay identical in both targets (the widget decodes what
// the app encodes). Keep the two copies byte-identical.
//
// L-322: Status work summary on the lock screen (decided 2026-12-12, layout B).
//   - big:    判断待ち N件               (hidden when 0)
//   - small:  動作中 N ・ 止まり N        (each hidden when 0)
//   - bottom: 最新：<latest item name>   (one line)
//   - stale:  whole view dimmed + 「更新が止まっています」
// 「止まり」= blocked items that are already judged (contract field `stopped`).
//
// Everything above the ActivityKit section is plain Foundation so the layout
// rules can be compiled and checked off-device (checks/DisplayCheck.swift).

import Foundation
#if canImport(ActivityKit) && !STATUS_DISPLAY_CHECK
import ActivityKit
#endif

/// One update from the web side (L-308 contract v1, fields used by the view).
public struct StatusWorkSnapshot: Codable, Hashable, Sendable {
    public var seq: Int
    /// Seconds since 1970 when the web side built the payload.
    public var at: Double
    /// live | empty | stale | offline
    public var state: String
    public var waiting: Int
    public var running: Int
    public var stopped: Int
    public var latest: String?

    public init(seq: Int, at: Double, state: String,
                waiting: Int, running: Int, stopped: Int, latest: String?) {
        self.seq = seq
        self.at = at
        self.state = state
        self.waiting = waiting
        self.running = running
        self.stopped = stopped
        self.latest = latest
    }

    /// Used when the shell calls the no-argument start/update (no payload).
    public static let noData = StatusWorkSnapshot(
        seq: -1, at: 0, state: "offline", waiting: 0, running: 0, stopped: 0, latest: nil)

    /// Parses the contract JSON. Returns nil for anything malformed
    /// (the bridge then ignores the call instead of crashing).
    public static func parse(json: String) -> StatusWorkSnapshot? {
        guard let data = json.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data),
              let d = obj as? [String: Any] else { return nil }
        guard let v = intValue(d["v"]), v == 1 else { return nil }
        guard let state = d["state"] as? String,
              ["live", "empty", "stale", "offline"].contains(state) else { return nil }
        guard let seq = intValue(d["seq"]),
              let waiting = intValue(d["waiting"]),
              let running = intValue(d["running"]),
              let stopped = intValue(d["stopped"]) else { return nil }
        var at: Double = 0
        if let s = d["at"] as? String, let date = parseISO(s) { at = date.timeIntervalSince1970 }
        let latest = (d["latest"] as? String).flatMap { $0.isEmpty ? nil : $0 }
        return StatusWorkSnapshot(seq: seq, at: at, state: state,
                                  waiting: max(0, waiting), running: max(0, running),
                                  stopped: max(0, stopped), latest: latest)
    }

    private static func intValue(_ any: Any?) -> Int? {
        if let n = any as? NSNumber {
            let d = n.doubleValue
            guard d.isFinite, d == d.rounded() else { return nil }
            return n.intValue
        }
        return nil
    }

    private static func parseISO(_ s: String) -> Date? {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = f.date(from: s) { return d }
        f.formatOptions = [.withInternetDateTime]
        return f.date(from: s)
    }
}

/// Drops updates older than the last one applied in this app process
/// (seq restarts from the web side's own counter when the app restarts,
/// so the gate is reset on start).
public struct StatusSeqGate {
    public private(set) var lastSeq: Int = Int.min
    public init() {}
    public mutating func reset() { lastSeq = Int.min }
    /// true = apply this snapshot.
    public mutating func accept(_ seq: Int) -> Bool {
        guard seq > lastSeq else { return false }
        lastSeq = seq
        return true
    }
}

/// Sizes and fade used by the lock-screen view.
public enum StatusLiveStyle {
    public static let headlineSize: Double = 30   // 判断待ち（大）
    public static let detailSize: Double = 13     // 動作中・止まり（小）
    public static let latestSize: Double = 12     // 最新（最下段）
    public static let staleOpacity: Double = 0.4  // 更新が止まった時の薄さ
    /// Live Activity is shown as stale this long after the last update.
    public static let staleAfterSeconds: Double = 600
}

/// What the lock screen shows, decided from one snapshot. Pure: no UI types.
public struct StatusLiveDisplay: Equatable {
    /// Big line. nil when 判断待ち is 0.
    public var headline: String?
    /// Small line parts, zero counts left out.
    public var details: [String]
    /// Bottom line. nil when there is no running item name.
    public var latest: String?
    /// Shown only when nothing else is (all counts 0).
    public var placeholder: String?
    public var dimmed: Bool
    public var notice: String?

    public static let staleNotice = "更新が止まっています"
    public static let emptyText = "対応中の項目はありません"

    public var detailLine: String? { details.isEmpty ? nil : details.joined(separator: " ・ ") }

    /// isStale: iOS marked the activity stale (staleDate passed without update).
    public static func make(_ s: StatusWorkSnapshot, isStale: Bool) -> StatusLiveDisplay {
        let stale = isStale || s.state == "stale" || s.state == "offline"
        let headline = s.waiting > 0 ? "判断待ち \(s.waiting)件" : nil
        var details: [String] = []
        if s.running > 0 { details.append("動作中 \(s.running)") }
        if s.stopped > 0 { details.append("止まり \(s.stopped)") }
        var latest: String? = nil
        if s.running > 0, let name = s.latest, !name.isEmpty { latest = "最新：\(name)" }
        let nothing = headline == nil && details.isEmpty && latest == nil
        return StatusLiveDisplay(
            headline: headline,
            details: details,
            latest: latest,
            placeholder: nothing ? emptyText : nil,
            dimmed: stale,
            notice: stale ? staleNotice : nil)
    }
}

#if canImport(ActivityKit) && !STATUS_DISPLAY_CHECK
struct StatusWorkAttributes: ActivityAttributes {
    // Codable synthesized from Int/Double/String members only (no ClosedRange).
    public typealias ContentState = StatusWorkSnapshot
}
#endif
