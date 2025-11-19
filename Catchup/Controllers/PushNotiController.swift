//
//  PushNotiController.swift
//  Catchup
//
//  Created by Nick Jitjang on 11/19/25.
//

import Foundation

@MainActor
final class LocalPushCoordinator {
    static let shared = LocalPushCoordinator()
    private init() {}

    /// (Idempotent) ensure the two daily notifications exist, or clear them if disabled
    func ensureDailySchedules(pushEnabled: Bool, inAppNotification: Bool) {
        guard pushEnabled && inAppNotification else {
            NotificationService.shared.cancelAll()
            return
        }
        let n1 = LocalNotification(
            id: AppNotifID.newQuestion(),
            title: "New Question",
            body: "Today’s question is live. Share your thoughts!",
            userInfo: ["deeplink": "/question/today"],
            trigger: dailyTrigger(hour: 9, minute: 0)
        )
        let n2 = LocalNotification(
            id: AppNotifID.streakReminder(),
            title: "Don’t lose your streak",
            body: "Answer before midnight to keep it going!",
            userInfo: ["deeplink": "/streak"],
            trigger: dailyTrigger(hour: 21, minute: 0)
        )
        NotificationService.shared.schedule(n1)
        NotificationService.shared.schedule(n2)
    }

    /// Call after the user answers today's question
    func cancelTonightsStreakReminder() {
        NotificationService.shared.cancel(ids: [AppNotifID.streakReminder()])
    }
}
