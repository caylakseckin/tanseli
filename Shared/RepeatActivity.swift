import ActivityKit
import Foundation

struct RepeatActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable { var start: Date; var end: Date }
    var title: String
    var atLabel: String
    var button: String
    var ready: String
}
