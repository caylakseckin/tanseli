import ActivityKit
import SwiftUI
import WidgetKit

private let pink = Color(red: 0xC9/255, green: 0x8B/255, blue: 0xA6/255)
private let night = Color(red: 0x1C/255, green: 0x16/255, blue: 0x1A/255)

@main
struct TanseliWidgets: WidgetBundle { var body: some Widget { RepeatActivityWidget() } }

struct RepeatActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RepeatActivityAttributes.self) { c in
            VStack(spacing: 10) {
                HStack {
                    Label(c.attributes.title, systemImage: "arrow.clockwise").foregroundStyle(.white)
                    Spacer()
                    Text(c.attributes.atLabel).foregroundStyle(.white.opacity(0.65))
                }.font(.subheadline)
                if c.isStale { Text(c.attributes.ready).font(.title2.weight(.semibold)).foregroundStyle(.white) } else {
                    timer(c.state).font(.system(size: 40, weight: .semibold)).multilineTextAlignment(.center).foregroundStyle(.white)
                    ProgressView(timerInterval: c.state.start...c.state.end, countsDown: false) { EmptyView() } currentValueLabel: { EmptyView() }.tint(pink)
                }
                Link(destination: URL(string: "tanseli://add")!) {
                    Text(c.attributes.button).font(.callout.weight(.semibold)).foregroundStyle(night)
                        .frame(maxWidth: .infinity, minHeight: 44).background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(pink))
                }
            }
            .padding(16).activityBackgroundTint(night).activitySystemActionForegroundColor(.white)
        } dynamicIsland: { c in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { Text(c.attributes.title).font(.subheadline).padding(.leading, 6) }
                DynamicIslandExpandedRegion(.trailing) { timer(c.state).font(.title2.weight(.semibold)).multilineTextAlignment(.trailing).frame(width: 90) }
                DynamicIslandExpandedRegion(.bottom) {
                    Link(destination: URL(string: "tanseli://add")!) {
                        Text(c.attributes.button).font(.callout.weight(.semibold)).foregroundStyle(night)
                            .frame(maxWidth: .infinity, minHeight: 40).background(Capsule().fill(pink))
                    }
                }
            } compactLeading: { Image(systemName: "timer").foregroundStyle(pink) } compactTrailing: {
                timer(c.state).multilineTextAlignment(.trailing).frame(width: 46).foregroundStyle(pink)
            } minimal: { Image(systemName: "timer").foregroundStyle(pink) }
                .widgetURL(URL(string: "tanseli://add"))
        }
    }
    private func timer(_ s: RepeatActivityAttributes.ContentState) -> some View {
        Text(timerInterval: s.start...s.end, countsDown: true).monospacedDigit()
    }
}
