//
//  AppSettingsView.swift
//  Catchup
//
//  Created by Nick Jitjang on 11/19/25.
//

import SwiftUI

struct AppSettingsView: View {
    @EnvironmentObject var session: SessionController
    @StateObject private var vm = AppSettingsController()

    var body: some View {
        Form {
            Section("Notifications") {
                Toggle("Enable Push Notifications", isOn: $vm.pushEnabled)
                    .onChange(of: vm.pushEnabled) { newValue in
                        // Immediately reflect in scheduled local notifs (no need to wait for save)
                        LocalPushCoordinator.shared.ensureDailySchedules(
                            pushEnabled: newValue,
                            inAppNotification: vm.inAppNotification
                        )
                    }

                Toggle("In-App Notifications", isOn: $vm.inAppNotification)
                    .onChange(of: vm.inAppNotification) { newValue in
                        LocalPushCoordinator.shared.ensureDailySchedules(
                            pushEnabled: vm.pushEnabled,
                            inAppNotification: newValue
                        )
                    }

                // (Optional) Show today’s cancel button for testing UX
                Button("I answered today → Cancel tonight’s reminder") {
                    LocalPushCoordinator.shared.cancelTonightsStreakReminder()
                }
                .buttonStyle(.bordered)
            }

            Section("Timezone") {
                HStack {
                    Text("Device Timezone")
                    Spacer()
                    Text(vm.timezone).foregroundStyle(.secondary)
                }
            }

            if let err = vm.errorMessage {
                Section { Text(err).foregroundColor(.red) }
            }

            Section {
                Button {
                    Task { await vm.saveAndApply() }
                } label: {
                    if vm.isSaving { ProgressView() }
                    else { Text("Save Settings").frame(maxWidth: .infinity) }
                }
                .disabled(vm.isSaving)
            }
            
            Section("Debug Notifications") {
                Button("Test notification in 5 seconds") {
                    let trig = timeIntervalTrigger(seconds: 5)
                    let n = LocalNotification(
                        id: "test-\(UUID().uuidString)",
                        title: "Test Notification",
                        body: "If you see this, local notifications are working ✅",
                        userInfo: ["deeplink": "/debug"],
                        trigger: trig
                    )
                    NotificationService.shared.schedule(n)
                }
            }
        }
        .navigationTitle("App Settings")
        .onAppear {
            vm.load(from: session.user)   // instant load from session cache
        }
    }
}
