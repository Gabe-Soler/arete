import EventKit
import Foundation

struct ScheduledWorkoutWindow: Equatable, Sendable {
    let title: String
    let start: Date
    let end: Date

    var formattedRange: String {
        AreteCalendar.shortTimeRange(start: start, end: end)
    }
}

@MainActor
final class CalendarService {
    static let shared = CalendarService()
    private let eventStore = EKEventStore()

    private let workoutKeywords = [
        "workout", "gym", "lift", "train", "back", "chest", "legs", "shoulder", "arm", "arete", "push", "pull",
    ]

    private init() {}

    var hasAccess: Bool {
        EKEventStore.authorizationStatus(for: .event) == .fullAccess
    }

    func requestAccess() async -> Bool {
        do {
            return try await eventStore.requestFullAccessToEvents()
        } catch {
            return false
        }
    }

    func findWorkoutWindow(on date: Date = .now) -> ScheduledWorkoutWindow? {
        guard hasAccess else { return nil }
        let cal = Calendar.current
        let start = cal.startOfDay(for: date)
        guard let end = cal.date(byAdding: .day, value: 1, to: start) else { return nil }

        let predicate = eventStore.predicateForEvents(withStart: start, end: end, calendars: nil)
        let events = eventStore.events(matching: predicate)
            .filter { !$0.isAllDay }
            .sorted { $0.startDate < $1.startDate }

        guard let match = events.first(where: { event in
            let title = (event.title ?? "").lowercased()
            return workoutKeywords.contains { title.contains($0) }
        }) else {
            return nil
        }

        return ScheduledWorkoutWindow(
            title: match.title ?? "Workout",
            start: match.startDate,
            end: match.endDate
        )
    }
}
