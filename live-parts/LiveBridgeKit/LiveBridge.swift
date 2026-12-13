// Live Activity start / update / end for the Status shell.
// The shell (raw Objective-C runtime, no Swift) loads this framework at
// runtime with NSBundle and calls these class methods by name through
// objc_getClass("LiveBridge").
//   {"action":"start"|"update","json":"<contract v1>"} -> startWithJSON: / updateWithJSON:
//   {"action":"start"|"update"} (no payload)            -> start / update
//   {"action":"end"}                                     -> end
// L-322: the activity now carries the Status work summary (StatusWorkAttributes).
// Local updates only; no push (pushType: nil).

import Foundation
import ActivityKit

@objc(LiveBridge)
public final class LiveBridge: NSObject {

    // Called on the main thread by the shell's message handler.
    private static var gate = StatusSeqGate()
    private static var lastSnapshot = StatusWorkSnapshot.noData

    private static func content(_ s: StatusWorkSnapshot) -> ActivityContent<StatusWorkAttributes.ContentState> {
        ActivityContent(
            state: s,
            staleDate: Date().addingTimeInterval(StatusLiveStyle.staleAfterSeconds),
            relevanceScore: s.waiting > 0 ? 100 : 0)
    }

    // MARK: with payload

    @objc(startWithJSON:) public static func start(json: String) {
        guard let s = StatusWorkSnapshot.parse(json: json) else { return }
        gate.reset()
        _ = gate.accept(s.seq)
        begin(s)
    }

    @objc(updateWithJSON:) public static func update(json: String) {
        guard let s = StatusWorkSnapshot.parse(json: json) else { return }
        guard gate.accept(s.seq) else { return }
        push(s)
    }

    // MARK: without payload (older web side)

    @objc public static func start() {
        gate.reset()
        begin(lastSnapshot)
    }

    @objc public static func update() {
        push(lastSnapshot)
    }

    @objc public static func end() {
        Task {
            for activity in Activity<StatusWorkAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            await LiveBridge.endLegacy()
        }
    }

    // MARK: internals

    private static func begin(_ s: StatusWorkSnapshot) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        lastSnapshot = s
        let c = content(s)
        Task {
            // Activities of the earlier test type cannot show any more: remove them.
            await LiveBridge.endLegacy()
            let running = Activity<StatusWorkAttributes>.activities
            if running.isEmpty {
                do {
                    _ = try Activity.request(attributes: StatusWorkAttributes(), content: c, pushType: nil)
                } catch {
                    // The shell has no error UI; the web side resends on its next tick.
                }
            } else {
                // One activity at a time: a second start refreshes the existing one.
                for activity in running { await activity.update(c) }
            }
        }
    }

    private static func push(_ s: StatusWorkSnapshot) {
        lastSnapshot = s
        let c = content(s)
        Task {
            for activity in Activity<StatusWorkAttributes>.activities {
                await activity.update(c)
            }
        }
    }

    private static func endLegacy() async {
        for activity in Activity<PizzaDeliveryAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}

// MARK: - Legacy type (L-280 test), kept only so leftover activities can be ended.
// Same name and Codable shape as before; the widget no longer draws it.

struct PizzaDeliveryAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var driverName: String
        var estimatedDeliveryStart: Date
        var estimatedDeliveryEnd: Date
        var method: String?
    }
    var numberOfPizzas: Int
    var totalAmount: String
}
