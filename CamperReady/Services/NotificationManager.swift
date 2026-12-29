import Foundation
import SwiftData
import UserNotifications

@MainActor
final class NotificationManager {
    static let shared = NotificationManager()
    private var revision = 0
    private let requestPrefix = "camperready."

    private init() {}

    func notificationStatus() async -> UNAuthorizationStatus {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        return settings.authorizationStatus
    }

    func requestAuthorization() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    func rescheduleAllIfAuthorized(context: ModelContext) async {
        let status = await notificationStatus()
        guard status == .authorized || status == .provisional || status == .ephemeral else { return }
        await rescheduleAll(context: context)
    }

    func rescheduleAll(context: ModelContext) async {
        guard let documents = try? context.fetch(FetchDescriptor<DocumentRecord>()) else { return }
        guard let maintenance = try? context.fetch(FetchDescriptor<MaintenanceEntry>()) else { return }
        guard let checklists = try? context.fetch(FetchDescriptor<ChecklistRun>()) else { return }
        guard let checklistItems = try? context.fetch(FetchDescriptor<ChecklistItemRecord>()) else { return }
        guard let trips = try? context.fetch(FetchDescriptor<Trip>()) else { return }
        guard let costs = try? context.fetch(FetchDescriptor<CostEntry>()) else { return }
        guard let vehicles = try? context.fetch(FetchDescriptor<VehicleProfile>()) else { return }
        var plans: [ReminderPlan] = []
        for vehicle in vehicles {
            let entries = maintenance.filter { $0.vehicleID == vehicle.id }
            let expenses = costs.filter { $0.vehicleID == vehicle.id }
            let vehiclePlans = ReminderPlanner.plans(
                documents: documents.filter { $0.vehicleID == vehicle.id },
                maintenance: entries,
                checklists: checklists.filter { $0.vehicleID == vehicle.id },
                checklistItems: checklistItems,
                trips: trips.filter { $0.vehicleID == vehicle.id },
                currentOdometerKm: AppDataLocator.currentOdometerKm(maintenance: entries, costs: expenses)
            )
            plans += vehiclePlans.map { plan in
                ReminderPlan(identifier: plan.identifier, title: vehicle.name + " · " + plan.title,
                             body: plan.body, fireDate: plan.fireDate)
            }
        }
        await reschedule(plans: plans.sorted { $0.fireDate < $1.fireDate })
    }

    private func reschedule(plans: [ReminderPlan]) async {
        revision += 1
        let currentRevision = revision
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
            .filter { $0.identifier.hasPrefix(requestPrefix) }
            .map(\.identifier)
        guard currentRevision == revision, !Task.isCancelled else { return }
        center.removePendingNotificationRequests(withIdentifiers: pending)

        for plan in plans.prefix(60) {
            guard currentRevision == revision else { return }
            guard plan.fireDate > .now else { continue }
            let content = UNMutableNotificationContent()
            content.title = plan.title
            content.body = plan.body
            content.sound = .default

            let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: plan.fireDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let request = UNNotificationRequest(
                identifier: "\(requestPrefix)\(plan.identifier)",
                content: content,
                trigger: trigger
            )
            try? await center.add(request)
        }
    }
}
