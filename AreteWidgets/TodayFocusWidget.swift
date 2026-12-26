import SwiftUI
import WidgetKit

struct AreteWidgetEntry: TimelineEntry {
    let date: Date
    let dayName: String
    let workoutTitle: String
    let isRestDay: Bool
    let targetCalories: Int
    let targetProtein: Int
    let sampleMeals: [String]
}

struct AreteTimelineProvider: TimelineProvider, Sendable {
    func placeholder(in context: Context) -> AreteWidgetEntry {
        makeEntry(for: .now)
    }

    func getSnapshot(in context: Context, completion: @escaping (AreteWidgetEntry) -> Void) {
        completion(makeEntry(for: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<AreteWidgetEntry>) -> Void) {
        let now = Date()
        let entry = makeEntry(for: now)
        let tomorrow = Calendar.current.startOfDay(for: Calendar.current.date(byAdding: .day, value: 1, to: now) ?? now.addingTimeInterval(3600))
        completion(Timeline(entries: [entry], policy: .after(tomorrow)))
    }

    private func makeEntry(for date: Date) -> AreteWidgetEntry {
        let dayIdx = AreteCalendar.weekdayIndex(for: date)
        let split = StarterLibrary.starterSplit()
        let template = split.first { $0.weekdayIndex == dayIdx }
        let defaults = StarterLibrary.defaultState(referenceDate: date)
        let todayEntries = defaults.plannedMeals.filter { $0.weekdayIndex == dayIdx }
        let mealNames = todayEntries.compactMap { entry in
            defaults.meals.first { $0.id == entry.mealID }?.name
        }

        return AreteWidgetEntry(
            date: date,
            dayName: AreteCalendar.fullDayName(for: dayIdx),
            workoutTitle: template?.name ?? "Rest Day",
            isRestDay: template == nil,
            targetCalories: defaults.goals.calories,
            targetProtein: defaults.goals.protein,
            sampleMeals: Array(mealNames.prefix(3))
        )
    }
}

struct AreteDailyWidget: Widget {
    let kind = "AreteDailyWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: AreteTimelineProvider()) { entry in
            AreteDailyWidgetView(entry: entry)
        }
        .configurationDisplayName("Arete Daily")
        .description("Today’s lift split and daily calorie and protein targets.")
        .supportedFamilies([.systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

struct AreteDailyWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: AreteWidgetEntry

    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                Text("\(entry.workoutTitle) · \(entry.targetProtein)g P")
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 2) {
                    Text("ARETE")
                        .font(.caption2.monospaced().weight(.bold))
                        .foregroundStyle(.secondary)
                    Text(entry.workoutTitle)
                        .font(.headline.weight(.semibold))
                        .lineLimit(1)
                    Text("\(AreteFormat.integer(entry.targetCalories)) kcal · \(entry.targetProtein)g P")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            default:
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("ARETE")
                            .font(.caption2.monospaced().weight(.bold))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(entry.dayName)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.workoutTitle)
                                .font(.title3.weight(.bold))
                                .foregroundStyle(.primary)
                            Text(entry.isRestDay ? "Recovery · Mon Back & Bi" : "Scheduled lift")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("\(AreteFormat.integer(entry.targetCalories)) kcal")
                                .font(.subheadline.weight(.semibold).monospacedDigit())
                                .foregroundStyle(.primary)
                            Text("\(entry.targetProtein)g protein")
                                .font(.caption.weight(.medium).monospacedDigit())
                                .foregroundStyle(AreteColor.up)
                                .widgetAccentable()
                        }
                    }

                    Spacer(minLength: 0)

                    Rectangle()
                        .fill(AreteColor.hairline)
                        .frame(height: 0.5)

                    if let first = entry.sampleMeals.first {
                        Text(first)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
            }
        }
        .widgetURL(URL(string: "arete://today"))
        .containerBackground(.background, for: .widget)
    }
}
