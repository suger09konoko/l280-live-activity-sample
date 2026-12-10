// Shared by LiveBridgeKit (app side) and StatusLiveWidget (extension side).
// The definition must stay identical in both targets — same arrangement as
// the upstream sample (1998code/iOS16-Live-Activities, MIT), which compiles
// this file into both the app and the widget extension.
// Trimmed for the L-280 merge test: only the delivery activity remains
// (PizzaAdAttributes from upstream is dropped).

import ActivityKit

struct PizzaDeliveryAttributes: ActivityAttributes {
    public typealias PizzaDeliveryStatus = ContentState

    public struct ContentState: Codable, Hashable {
        var driverName: String
        var estimatedDeliveryTime: ClosedRange<Date>
        /// End-state trigger method marker kept from upstream. The widget
        /// treats the activity as delivered when stale or past the range end.
        var method: String = "stale"

        // Explicit conformance: synthesized == / hash did not take effect
        // in the GitHub Actions build (Run #3, xcodebuild exit 65), so both
        // are written out. hash combines the range bounds directly instead
        // of relying on ClosedRange's own Hashable conformance.
        public static func == (lhs: ContentState, rhs: ContentState) -> Bool {
            lhs.driverName == rhs.driverName
                && lhs.estimatedDeliveryTime == rhs.estimatedDeliveryTime
                && lhs.method == rhs.method
        }

        public func hash(into hasher: inout Hasher) {
            hasher.combine(driverName)
            hasher.combine(estimatedDeliveryTime.lowerBound)
            hasher.combine(estimatedDeliveryTime.upperBound)
            hasher.combine(method)
        }
    }

    var numberOfPizzas: Int
    var totalAmount: String
}
