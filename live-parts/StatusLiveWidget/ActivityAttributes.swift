// Shared by LiveBridgeKit (app side) and StatusLiveWidget (extension side).
// The definition must stay identical in both targets — same arrangement as
// the upstream sample (1998code/iOS16-Live-Activities, MIT), which compiles
// this file into both the app and the widget extension.
// Trimmed for the L-280 merge test: only the delivery activity remains
// (PizzaAdAttributes from upstream is dropped).

import Foundation
import ActivityKit

struct PizzaDeliveryAttributes: ActivityAttributes {
    public typealias PizzaDeliveryStatus = ContentState

    public struct ContentState: Codable, Hashable {
        var driverName: String
        var estimatedDeliveryTime: ClosedRange<Date>
        /// End-state trigger method marker kept from upstream. The widget
        /// treats the activity as delivered when stale or past the range end.
        var method: String = "stale"

        // Hand-written Codable / Hashable / Equatable: in the GitHub Actions
        // build, the synthesized conformances failed one after another
        // (Run #3: Equatable synthesis, Run #4: Decodable synthesis, both
        // pointing at the ClosedRange<Date> member). The implementations
        // below therefore never rely on ClosedRange's own conditional
        // conformances: the range is encoded as its two bounds, compared
        // bound by bound, and hashed by its bounds. The exact reason the
        // conditional conformances are unavailable in that build is still
        // under investigation; no redefinition of Date / ClosedRange exists
        // anywhere in these sources (grep-checked 2026-12-10).
        private enum CodingKeys: String, CodingKey {
            case driverName
            case estimatedDeliveryStart
            case estimatedDeliveryEnd
            case method
        }

        public init(
            driverName: String,
            estimatedDeliveryTime: ClosedRange<Date>,
            method: String = "stale"
        ) {
            self.driverName = driverName
            self.estimatedDeliveryTime = estimatedDeliveryTime
            self.method = method
        }

        public init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            driverName = try container.decode(String.self, forKey: .driverName)
            let start = try container.decode(Date.self, forKey: .estimatedDeliveryStart)
            let end = try container.decode(Date.self, forKey: .estimatedDeliveryEnd)
            guard start <= end else {
                throw DecodingError.dataCorruptedError(
                    forKey: .estimatedDeliveryEnd,
                    in: container,
                    debugDescription: "estimatedDeliveryEnd is earlier than estimatedDeliveryStart"
                )
            }
            estimatedDeliveryTime = start ... end
            method = try container.decodeIfPresent(String.self, forKey: .method) ?? "stale"
        }

        public func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(driverName, forKey: .driverName)
            try container.encode(estimatedDeliveryTime.lowerBound, forKey: .estimatedDeliveryStart)
            try container.encode(estimatedDeliveryTime.upperBound, forKey: .estimatedDeliveryEnd)
            try container.encode(method, forKey: .method)
        }

        public static func == (lhs: ContentState, rhs: ContentState) -> Bool {
            lhs.driverName == rhs.driverName
                && lhs.estimatedDeliveryTime.lowerBound == rhs.estimatedDeliveryTime.lowerBound
                && lhs.estimatedDeliveryTime.upperBound == rhs.estimatedDeliveryTime.upperBound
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
