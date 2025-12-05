//
//  AppSettingsView.swift
//  Catchup
//
//  Created by Nick Jitjang on 11/19/25.
//

import SwiftUI

struct AppSettingsView: View {
    @EnvironmentObject var session: SessionController
    @State private var pending: [UNNotificationRequest] = []
    @State private var delivered: [UNNotification] = []


    var body: some View {
        
        List {
                    Section("Pending (\(pending.count))") {
                        ForEach(pending, id: \.identifier) { req in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(req.content.title)
                                    .font(.headline)
                                Text(req.identifier)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)

                                if let trig = req.trigger as? UNCalendarNotificationTrigger {
                                    Text("Calendar trigger: \(trig.dateComponents)")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                } else if let trig = req.trigger as? UNTimeIntervalNotificationTrigger {
                                    Text("Timer: \(trig.timeInterval)s, repeats=\(trig.repeats)")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }

                    Section("Delivered (\(delivered.count))") {
                        ForEach(delivered, id: \.request.identifier) { notif in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(notif.request.content.title)
                                    .font(.headline)
                                Text(notif.request.identifier)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .navigationTitle("Notif Debug")
                .onAppear {
                    reload()
                }
                .refreshable {
                    reload()
                }
            }

            private func reload() {
                let center = UNUserNotificationCenter.current()
                center.getPendingNotificationRequests { pendingReqs in
                    DispatchQueue.main.async {
                        self.pending = pendingReqs
                    }
                }
                center.getDeliveredNotifications { deliveredNotifs in
                    DispatchQueue.main.async {
                        self.delivered = deliveredNotifs
                    }
                }
            }
        }
