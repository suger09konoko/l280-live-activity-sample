// L-280 merge test: minimal Live Activity start / update / end for the
// Status shell. The shell (raw Objective-C runtime, no Swift) loads this
// framework at runtime with NSBundle and calls these class methods by name
// through objc_getClass("LiveBridge"), so the class is exposed to
// Objective-C with a fixed name and the methods take no arguments.
// Commands arrive from the shell's `stlive` message handler:
//   {"action":"start"} / {"action":"update"} / {"action":"end"}

import Foundation
import ActivityKit

@objc(LiveBridge)
public final class LiveBridge: NSObject {

    @objc public static func start() {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        // One test activity at a time: a second start is a no-op.
        guard Activity<PizzaDeliveryAttributes>.activities.isEmpty else { return }
        let attributes = PizzaDeliveryAttributes(numberOfPizzas: 1, totalAmount: "Test")
        let now = Date()
        let range = now ... now.addingTimeInterval(600)
        let state = PizzaDeliveryAttributes.ContentState(
            driverName: "Status",
            estimatedDeliveryTime: range,
            method: "stale"
        )
        let content = ActivityContent(state: state, staleDate: range.upperBound)
        do {
            _ = try Activity.request(attributes: attributes, content: content, pushType: nil)
        } catch {
            // Test bridge: failures stay silent, the shell has no error UI.
        }
    }

    @objc public static func update() {
        Task {
            let now = Date()
            let range = now ... now.addingTimeInterval(300)
            let state = PizzaDeliveryAttributes.ContentState(
                driverName: "Status Updated",
                estimatedDeliveryTime: range,
                method: "stale"
            )
            let content = ActivityContent(state: state, staleDate: range.upperBound)
            for activity in Activity<PizzaDeliveryAttributes>.activities {
                await activity.update(content)
            }
        }
    }

    @objc public static func end() {
        Task {
            let now = Date()
            let range = now ... now.addingTimeInterval(60)
            let state = PizzaDeliveryAttributes.ContentState(
                driverName: "Status Done",
                estimatedDeliveryTime: range,
                method: "stale"
            )
            let content = ActivityContent(state: state, staleDate: nil)
            for activity in Activity<PizzaDeliveryAttributes>.activities {
                await activity.end(content, dismissalPolicy: .immediate)
            }
        }
    }
}
