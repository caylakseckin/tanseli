import UIKit
import UserNotifications

enum Reminders {
    static let category = "reading"

    @discardableResult
    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func registerActions() {
        let c = UNNotificationCategory(identifier: category, actions: [
            UNNotificationAction(identifier: "add", title: T("Ölçüm ekle", "Add reading"), options: .foreground),
            UNNotificationAction(identifier: "snooze", title: T("30 dk sonra", "In 30 min")),
            UNNotificationAction(identifier: "skip", title: T("Bugün geç", "Skip today"))
        ], intentIdentifiers: [])
        UNUserNotificationCenter.current().setNotificationCategories([c])
    }

    static func schedule(_ plan: [ReminderPlanner.Planned], timer: RepeatTimer?) {
        registerActions()
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        for p in plan {
            let content = UNMutableNotificationContent()
            content.title = "Tanseli"
            content.body = T("\(p.part.title) ölçümünün zamanı.", "Time for your \(p.part.title.lowercased()) reading.")
            content.sound = .default
            content.categoryIdentifier = category
            content.threadIdentifier = p.key
            content.userInfo = ["key": p.key, "sent": p.sent]
            let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: p.date)
            center.add(UNNotificationRequest(identifier: p.id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
        }
        if let timer, timer.end > .now {
            let content = UNMutableNotificationContent()
            content.title = "Tanseli"
            content.body = T("Tekrar ölçümünün zamanı.", "Time for your repeat reading.")
            content.sound = .default
            center.add(UNNotificationRequest(identifier: "timer", content: content,
                trigger: UNTimeIntervalNotificationTrigger(timeInterval: timer.end.timeIntervalSinceNow, repeats: false)))
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }

    @MainActor
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let info = response.notification.request.content.userInfo
        let model = AppModel.shared
        switch response.actionIdentifier {
        case "snooze": if let key = info["key"] as? String { model.snooze(key, sent: info["sent"] as? Int ?? 1) }
        case "skip": if let key = info["key"] as? String { model.skip(key) }
        case UNNotificationDismissActionIdentifier: break
        default: model.startAdd()
        }
    }
}
