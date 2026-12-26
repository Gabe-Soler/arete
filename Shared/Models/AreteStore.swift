import Foundation
import Observation
import WidgetKit

enum AreteTab: String, Hashable, CaseIterable, Sendable {
    case today
    case train
    case meals
    case shop

    var title: String {
        switch self {
        case .today: "Today"
        case .train: "Train"
        case .meals: "Meals"
        case .shop: "Shop"
        }
    }

    var systemImage: String {
        switch self {
        case .today: "sun.max.fill"
        case .train: "dumbbell.fill"
        case .meals: "fork.knife"
        case .shop: "basket.fill"
        }
    }
}

struct MacroTotals: Equatable, Sendable {
    var calories: Int = 0
    var protein: Int = 0
    var carbs: Int = 0
    var fat: Int = 0
}

@MainActor
@Observable
final class AreteStore {
    var state: AreteState {
        didSet { save() }
    }

    var selectedTab: AreteTab = .today
    var activeWeekStart: Date = AreteCalendar.startOfWeek()
    var showingSettings = false
    var activeWorkout: ActiveWorkoutDraft?
    var todayCalendarWindow: ScheduledWorkoutWindow?

    private static var storageURL: URL? {
        guard let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        let dir = appSupport.appendingPathComponent("Arete", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("arete-state.json")
    }

    init() {
        if let url = Self.storageURL,
           let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode(AreteState.self, from: data) {
            self.state = decoded
        } else {
            self.state = StarterLibrary.defaultState()
        }
    }

    private func save() {
        guard let url = Self.storageURL,
              let data = try? JSONEncoder().encode(state) else { return }
        try? data.write(to: url, options: .atomic)
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: - Calendar Sync

    func refreshCalendarWindow() {
        guard state.calendarSyncEnabled else {
            todayCalendarWindow = nil
            return
        }
        todayCalendarWindow = CalendarService.shared.findWorkoutWindow(on: .now)
    }

    func setCalendarSync(enabled: Bool) async {
        if enabled {
            let granted = await CalendarService.shared.requestAccess()
            state.calendarSyncEnabled = granted
            refreshCalendarWindow()
        } else {
            state.calendarSyncEnabled = false
            todayCalendarWindow = nil
        }
    }

    // MARK: - Week & Meal Queries

    var activeWeekKey: String {
        AreteCalendar.weekKey(for: activeWeekStart)
    }

    var todayWeekKey: String {
        AreteCalendar.weekKey(for: .now)
    }

    var todayWeekdayIndex: Int {
        AreteCalendar.weekdayIndex(for: .now)
    }

    func meal(for id: UUID) -> Meal? {
        state.meals.first { $0.id == id }
    }

    func plannedEntries(weekKey: String, weekdayIndex: Int) -> [PlannedMealEntry] {
        let order = Dictionary(uniqueKeysWithValues: MealSlot.allCases.enumerated().map { ($1, $0) })
        return state.plannedMeals
            .filter { $0.weekKey == weekKey && $0.weekdayIndex == weekdayIndex }
            .sorted { (order[$0.slot] ?? 9) < (order[$1.slot] ?? 9) }
    }

    func plannedEntries(weekKey: String) -> [PlannedMealEntry] {
        state.plannedMeals.filter { $0.weekKey == weekKey }
    }

    func macroTotals(for entries: [PlannedMealEntry], completedOnly: Bool = false) -> MacroTotals {
        entries.reduce(into: MacroTotals()) { acc, entry in
            if completedOnly && !entry.isCompleted { return }
            guard let meal = meal(for: entry.mealID) else { return }
            acc.calories += meal.calories
            acc.protein += meal.protein
            acc.carbs += meal.carbs
            acc.fat += meal.fat
        }
    }

    func togglePlannedMealCompletion(_ entryID: UUID) {
        guard let idx = state.plannedMeals.firstIndex(where: { $0.id == entryID }) else { return }
        state.plannedMeals[idx].isCompleted.toggle()
    }

    func addPlannedMeal(weekKey: String, weekdayIndex: Int, slot: MealSlot, mealID: UUID) {
        state.plannedMeals.append(
            PlannedMealEntry(weekKey: weekKey, weekdayIndex: weekdayIndex, slot: slot, mealID: mealID)
        )
    }

    func removePlannedMeal(_ entryID: UUID) {
        state.plannedMeals.removeAll { $0.id == entryID }
    }

    func copyPreviousWeekIntoActive() {
        guard let prevStart = AreteCalendar.mondayFirst.date(byAdding: .day, value: -7, to: activeWeekStart) else { return }
        let prevKey = AreteCalendar.weekKey(for: prevStart)
        let prevEntries = plannedEntries(weekKey: prevKey)
        guard !prevEntries.isEmpty else { return }

        state.plannedMeals.removeAll { $0.weekKey == activeWeekKey }
        for entry in prevEntries {
            state.plannedMeals.append(
                PlannedMealEntry(
                    weekKey: activeWeekKey,
                    weekdayIndex: entry.weekdayIndex,
                    slot: entry.slot,
                    mealID: entry.mealID,
                    isCompleted: false
                )
            )
        }
    }

    func fillActiveWeekWithStarterRotation() {
        state.plannedMeals.removeAll { $0.weekKey == activeWeekKey }
        let rotation = StarterLibrary.starterWeekPlan(weekKey: activeWeekKey, meals: state.meals)
        state.plannedMeals.append(contentsOf: rotation)
    }

    func shiftActiveWeek(by weeks: Int) {
        if let next = AreteCalendar.mondayFirst.date(byAdding: .day, value: weeks * 7, to: activeWeekStart) {
            activeWeekStart = next
        }
    }

    // MARK: - Meal Library CRUD

    func saveMeal(_ meal: Meal) {
        if let idx = state.meals.firstIndex(where: { $0.id == meal.id }) {
            state.meals[idx] = meal
        } else {
            state.meals.insert(meal, at: 0)
        }
    }

    func deleteMeal(_ mealID: UUID) {
        state.meals.removeAll { $0.id == mealID }
        state.plannedMeals.removeAll { $0.mealID == mealID }
    }

    // MARK: - Groceries

    func groupedGroceries(for weekKey: String) -> [GroceryAisle: [AggregatedGroceryItem]] {
        let entries = plannedEntries(weekKey: weekKey)
        let checked = state.checkedGroceryKeysByWeek[weekKey] ?? []
        return GroceryAggregator.aggregate(plannedMeals: entries, mealLibrary: state.meals, checkedKeys: checked)
    }

    func toggleGrocery(key: String, weekKey: String) {
        var set = state.checkedGroceryKeysByWeek[weekKey] ?? []
        if set.contains(key) {
            set.remove(key)
        } else {
            set.insert(key)
        }
        state.checkedGroceryKeysByWeek[weekKey] = set
    }

    func resetGroceryChecks(for weekKey: String) {
        state.checkedGroceryKeysByWeek[weekKey] = []
        for idx in state.extraGroceries.indices {
            state.extraGroceries[idx].isChecked = false
        }
    }

    func addExtraGrocery(name: String, quantityText: String, aisle: GroceryAisle) {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        state.extraGroceries.append(ExtraGroceryItem(name: clean, quantityText: quantityText, aisle: aisle))
    }

    func toggleExtraGrocery(_ id: UUID) {
        guard let idx = state.extraGroceries.firstIndex(where: { $0.id == id }) else { return }
        state.extraGroceries[idx].isChecked.toggle()
    }

    func deleteExtraGrocery(_ id: UUID) {
        state.extraGroceries.removeAll { $0.id == id }
    }

    // MARK: - Workouts

    func templateForWeekday(_ weekdayIndex: Int) -> WorkoutTemplate? {
        state.workoutTemplates.first { $0.weekdayIndex == weekdayIndex }
    }

    var todayWorkoutTemplate: WorkoutTemplate? {
        templateForWeekday(todayWeekdayIndex)
    }

    var completedWorkoutsThisWeek: Int {
        let start = AreteCalendar.startOfWeek(for: .now)
        guard let end = AreteCalendar.mondayFirst.date(byAdding: .day, value: 7, to: start) else { return 0 }
        return state.workoutSessions.filter { $0.date >= start && $0.date < end }.count
    }

    var didCompleteTodayWorkout: Bool {
        let cal = Calendar.current
        return state.workoutSessions.contains { cal.isDateInToday($0.date) }
    }

    func lastLoggedSets(for exerciseName: String) -> [LoggedSet]? {
        let normalized = exerciseName.lowercased()
        let sorted = state.workoutSessions.sorted { $0.date > $1.date }
        for session in sorted {
            if let match = session.exercises.first(where: { $0.name.lowercased() == normalized }) {
                let done = match.sets.filter(\.isCompleted)
                if !done.isEmpty { return done }
            }
        }
        return nil
    }

    func startWorkout(from template: WorkoutTemplate) {
        let exercises: [LoggedExercise] = template.exercises.map { ex in
            let previous = lastLoggedSets(for: ex.name)
            let defaultReps = Int(ex.targetReps.components(separatedBy: CharacterSet.decimalDigits.inverted).first(where: { !$0.isEmpty }) ?? "10") ?? 10
            let sets: [LoggedSet] = (0..<ex.targetSets).map { idx in
                if let prev = previous, idx < prev.count {
                    return LoggedSet(weight: prev[idx].weight, reps: prev[idx].reps, isCompleted: false)
                }
                let fallbackWeight = previous?.last?.weight ?? ex.defaultWeight
                let fallbackReps = previous?.last?.reps ?? defaultReps
                return LoggedSet(weight: fallbackWeight, reps: fallbackReps, isCompleted: false)
            }
            return LoggedExercise(name: ex.name, restSeconds: ex.restSeconds, sets: sets)
        }

        activeWorkout = ActiveWorkoutDraft(
            templateID: template.id,
            name: template.name,
            startedAt: .now,
            exercises: exercises
        )
    }

    func finishActiveWorkout(_ draft: ActiveWorkoutDraft) {
        let duration = max(60, Int(Date().timeIntervalSince(draft.startedAt)))
        let session = WorkoutSession(
            templateID: draft.templateID,
            name: draft.name,
            date: .now,
            durationSeconds: duration,
            exercises: draft.exercises
        )
        state.workoutSessions.insert(session, at: 0)

        // Update template default weights with today's top working weight
        if let tIdx = state.workoutTemplates.firstIndex(where: { $0.id == draft.templateID }) {
            for ex in draft.exercises where ex.topWeight > 0 {
                if let eIdx = state.workoutTemplates[tIdx].exercises.firstIndex(where: { $0.name == ex.name }) {
                    state.workoutTemplates[tIdx].exercises[eIdx].defaultWeight = ex.topWeight
                }
            }
        }
        activeWorkout = nil
    }

    func saveWorkoutTemplate(_ template: WorkoutTemplate) {
        if let idx = state.workoutTemplates.firstIndex(where: { $0.id == template.id }) {
            state.workoutTemplates[idx] = template
        } else {
            state.workoutTemplates.append(template)
        }
    }

    func progressionSeries(for exerciseName: String) -> [(date: Date, topWeight: Double)] {
        let normalized = exerciseName.lowercased()
        return state.workoutSessions
            .compactMap { session -> (Date, Double)? in
                guard let ex = session.exercises.first(where: { $0.name.lowercased() == normalized }),
                      ex.topWeight > 0 else { return nil }
                return (session.date, ex.topWeight)
            }
            .sorted { $0.0 < $1.0 }
    }

    var trackedExerciseNames: [String] {
        var seen = Set<String>()
        var names: [String] = []
        for session in state.workoutSessions.sorted(by: { $0.date > $1.date }) {
            for ex in session.exercises where ex.topWeight > 0 && !seen.contains(ex.name) {
                seen.insert(ex.name)
                names.append(ex.name)
            }
        }
        return names
    }

    func handleDeepLink(_ url: URL) {
        guard url.scheme?.lowercased() == "arete",
              let host = url.host?.lowercased(),
              let tab = AreteTab(rawValue: host) else { return }
        selectedTab = tab
    }
}

struct ActiveWorkoutDraft: Identifiable, Equatable, Sendable {
    var id = UUID()
    var templateID: UUID
    var name: String
    var startedAt: Date
    var exercises: [LoggedExercise]
}
