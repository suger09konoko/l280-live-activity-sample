// Status Live Activity UI (L-322, layout B decided 2026-12-12).
// What to show is decided by StatusLiveDisplay.make (ActivityAttributes.swift);
// this file only draws it. SF Symbols and text only, no image assets.

import ActivityKit
import WidgetKit
import SwiftUI

@main
struct StatusLiveWidgets: WidgetBundle {
    var body: some Widget {
        StatusWorkWidget()
    }
}

struct StatusWorkView: View {
    let display: StatusLiveDisplay

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let notice = display.notice {
                Label(notice, systemImage: "pause.circle")
                    .font(.system(size: StatusLiveStyle.detailSize, weight: .semibold))
                    .foregroundColor(.orange)
            }
            VStack(alignment: .leading, spacing: 4) {
                if let headline = display.headline {
                    Text(headline)
                        .font(.system(size: StatusLiveStyle.headlineSize, weight: .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                if let line = display.detailLine {
                    Text(line)
                        .font(.system(size: StatusLiveStyle.detailSize))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                if let placeholder = display.placeholder {
                    Text(placeholder)
                        .font(.system(size: StatusLiveStyle.detailSize))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                if let latest = display.latest {
                    Text(latest)
                        .font(.system(size: StatusLiveStyle.latestSize))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
            .opacity(display.dimmed ? StatusLiveStyle.staleOpacity : 1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct StatusWorkWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: StatusWorkAttributes.self) { context in
            // Lock screen / banner.
            StatusWorkView(display: StatusLiveDisplay.make(context.state, isStale: context.isStale))
                .padding(12)
        } dynamicIsland: { context in
            let display = StatusLiveDisplay.make(context.state, isStale: context.isStale)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.bottom) {
                    StatusWorkView(display: display)
                }
            } compactLeading: {
                Image(systemName: "tray.full")
                    .opacity(display.dimmed ? StatusLiveStyle.staleOpacity : 1)
            } compactTrailing: {
                // 判断待ち only; nothing when it is 0.
                if context.state.waiting > 0 {
                    Text("\(context.state.waiting)")
                        .monospacedDigit()
                        .opacity(display.dimmed ? StatusLiveStyle.staleOpacity : 1)
                }
            } minimal: {
                if context.state.waiting > 0 {
                    Text("\(context.state.waiting)")
                        .monospacedDigit()
                        .opacity(display.dimmed ? StatusLiveStyle.staleOpacity : 1)
                } else {
                    Image(systemName: "tray.full")
                        .opacity(display.dimmed ? StatusLiveStyle.staleOpacity : 1)
                }
            }
            .keylineTint(.accentColor)
        }
    }
}
