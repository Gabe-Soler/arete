import SwiftUI

struct TodayView: View {
    @Environment(AreteStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var contentRevealed: Bool = true
    @State private var macrosExpanded = false

    private var todayEntries: [PlannedMealEntry] {
        store.plannedEntries(weekKey: store.todayWeekKey, weekdayIndex: store.todayWeekdayIndex)
    }

    private var eatenMacros: MacroTotals {
        store.macroTotals(for: todayEntries, completedOnly: true)
    }

    private var plannedMacros: MacroTotals {
        store.macroTotals(for: todayEntries, completedOnly: false)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    masthead
                        .areteReveal(isVisible: contentRevealed, delay: 0.0, reduceMotion: reduceMotion)

                    glanceStrip
                        .areteReveal(isVisible: contentRevealed, delay: 0.06, reduceMotion: reduceMotion)

                    VStack(alignment: .leading, spacing: 24) {
                        nutritionCard
                            .areteReveal(isVisible: contentRevealed, delay: 0.12, reduceMotion: reduceMotion)

                        workoutCard
                            .areteReveal(isVisible: contentRevealed, delay: 0.18, reduceMotion: reduceMotion)

                        todayMealsSection
                            .areteReveal(isVisible: contentRevealed, delay: 0.24, reduceMotion: reduceMotion)
                    }
                    .frame(maxWidth: 680)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 16)
                }
                .padding(.top, 4)
                .padding(.bottom, 32)
            }
            .background(AreteColor.canvas)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        store.showingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .tint(AreteColor.ink)
                    .accessibilityLabel("Settings")
                }
            }
        }
    }

    // MARK: - Masthead

    private var masthead: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image("AreteMark")
                .resizable()
                .scaledToFit()
                .frame(width: 64, height: 64)
                .foregroundStyle(AreteColor.ink)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text("Arete")
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(AreteColor.ink)

                Text(AreteCalendar.longDate(.now))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AreteColor.soft)
            }
        }
        .frame(maxWidth: 680, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
    }

    // MARK: - Horizontal Glance Strip

    private var glanceStrip: some View {
        let remainingCal = max(0, store.state.goals.calories - eatenMacros.calories)
        let remainingPro = max(0, store.state.goals.protein - eatenMacros.protein)
        let todayTemplate = store.todayWorkoutTemplate
        let weekGroceries = store.groupedGroceries(for: store.todayWeekKey).values.flatMap { $0 }
        let itemsToBuy = weekGroceries.filter { !$0.isChecked }.count

        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                glanceTile(
                    label: "Calories",
                    value: AreteFormat.integer(eatenMacros.calories),
                    detail: "\(AreteFormat.integer(remainingCal)) left"
                )
                glanceTile(
                    label: "Protein",
                    value: "\(eatenMacros.protein) g",
                    detail: "\(remainingPro) g left"
                )
                glanceTile(
                    label: "Training",
                    value: todayTemplate?.shortName ?? "Rest",
                    detail: store.didCompleteTodayWorkout
                        ? "Completed"
                        : "\(store.completedWorkoutsThisWeek)/4 this wk"
                )
                glanceTile(
                    label: "Groceries",
                    value: "\(itemsToBuy)",
                    detail: itemsToBuy == 1 ? "item left" : "items left"
                )
            }
            .padding(.horizontal, 16)
        }
    }

    private func glanceTile(label: String, value: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(AreteColor.soft)
                .lineLimit(1)
            Text(value)
                .font(.headline.weight(.semibold).monospacedDigit())
                .foregroundStyle(AreteColor.ink)
                .contentTransition(.numericText())
                .lineLimit(1)
            Text(detail)
                .font(.footnote.monospacedDigit())
                .foregroundStyle(AreteColor.soft)
                .lineLimit(1)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(minWidth: 114, alignment: .leading)
        .background(AreteColor.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    // MARK: - Nutrition Card (Calories & Protein primary, Carbs & Fat expandable)

    private var nutritionCard: some View {
        let goals = store.state.goals
        return FlatCard(padding: 18) {
            VStack(alignment: .leading, spacing: 14) {
                Button {
                    withAnimation(reduceMotion ? nil : .snappy(duration: 0.22)) {
                        macrosExpanded.toggle()
                    }
                } label: {
                    HStack(alignment: .firstTextBaseline) {
                        Text("Nutrition")
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(AreteColor.ink)
                        Spacer()
                        HStack(spacing: 4) {
                            Text(macrosExpanded ? "Less" : "Carbs & Fat")
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(AreteColor.soft)
                            Image(systemName: macrosExpanded ? "chevron.up" : "chevron.down")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(AreteColor.faint)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .sensoryFeedback(.selection, trigger: macrosExpanded)

                MacroProgressBar(
                    label: "Calories",
                    current: eatenMacros.calories,
                    target: goals.calories,
                    unit: "kcal",
                    tint: AreteColor.ink
                )

                MacroProgressBar(
                    label: "Protein",
                    current: eatenMacros.protein,
                    target: goals.protein,
                    unit: "g",
                    tint: AreteColor.up
                )

                if macrosExpanded {
                    HairlineDivider()
                        .padding(.vertical, 2)

                    MacroProgressBar(
                        label: "Carbs",
                        current: eatenMacros.carbs,
                        target: goals.carbs,
                        unit: "g",
                        tint: AreteColor.accent
                    )

                    MacroProgressBar(
                        label: "Fat",
                        current: eatenMacros.fat,
                        target: goals.fat,
                        unit: "g",
                        tint: AreteColor.amber
                    )
                }

                if plannedMacros.calories > 0 {
                    HStack {
                        Text("Planned today")
                            .font(.footnote)
                            .foregroundStyle(AreteColor.soft)
                        Spacer()
                        Text("\(AreteFormat.integer(plannedMacros.calories)) kcal · \(plannedMacros.protein) g protein")
                            .font(.footnote.monospacedDigit())
                            .foregroundStyle(AreteColor.soft)
                    }
                    .padding(.top, 2)
                }
            }
        }
    }

    // MARK: - Today's Lift Card

    private var workoutCard: some View {
        FlatCard(padding: 18) {
            if let template = store.todayWorkoutTemplate {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(template.name)
                                .font(.title3.weight(.bold))
                                .foregroundStyle(AreteColor.ink)
                            if let window = store.todayCalendarWindow {
                                Text(window.formattedRange)
                                    .font(.subheadline.monospacedDigit())
                                    .foregroundStyle(AreteColor.soft)
                            } else {
                                Text("\(template.exercises.count) exercises")
                                    .font(.subheadline)
                                    .foregroundStyle(AreteColor.soft)
                            }
                        }
                        Spacer()
                        if store.didCompleteTodayWorkout {
                            Label("Done", systemImage: "checkmark.circle.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AreteColor.up)
                        }
                    }

                    Button {
                        store.startWorkout(from: template)
                    } label: {
                        Text(store.didCompleteTodayWorkout ? "Log Another Session" : "Start Workout")
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(AreteColor.card)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(AreteColor.ink, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            } else {
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Rest Day")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(AreteColor.ink)
                        Text("Next up: Monday · Back & Biceps")
                            .font(.subheadline)
                            .foregroundStyle(AreteColor.soft)
                    }
                    Spacer()
                    Button("Train") {
                        store.selectedTab = .train
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AreteColor.ink)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(AreteColor.surface, in: Capsule())
                }
            }
        }
    }

    // MARK: - Today's Planned Meals

    private var todayMealsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(
                title: "Today’s Meals",
                actionTitle: "Plan",
                action: { store.selectedTab = .meals }
            )

            if todayEntries.isEmpty {
                FlatCard {
                    ContentUnavailableView {
                        Label("No Meals Planned", systemImage: "fork.knife")
                            .font(.subheadline.weight(.medium))
                    } actions: {
                        Button("Open Meal Planner") {
                            store.selectedTab = .meals
                        }
                    }
                }
            } else {
                FlatCard(padding: 16) {
                    VStack(spacing: 0) {
                        ForEach(Array(todayEntries.enumerated()), id: \.element.id) { idx, entry in
                            if let meal = store.meal(for: entry.mealID) {
                                Button {
                                    withAnimation(reduceMotion ? nil : .snappy(duration: 0.18)) {
                                        store.togglePlannedMealCompletion(entry.id)
                                    }
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: entry.isCompleted ? "checkmark.circle.fill" : "circle")
                                            .font(.title3)
                                            .foregroundStyle(entry.isCompleted ? AreteColor.up : AreteColor.faint)

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(meal.name)
                                                .font(.body.weight(.medium))
                                                .foregroundStyle(entry.isCompleted ? AreteColor.soft : AreteColor.ink)
                                                .strikethrough(entry.isCompleted, color: AreteColor.soft)
                                                .multilineTextAlignment(.leading)
                                            Text("\(entry.slot.rawValue) · \(meal.calories) kcal · \(meal.protein)g P")
                                                .font(.footnote.monospacedDigit())
                                                .foregroundStyle(AreteColor.soft)
                                        }
                                        Spacer(minLength: 4)
                                    }
                                    .padding(.vertical, 10)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .sensoryFeedback(.selection, trigger: entry.isCompleted)

                                if idx < todayEntries.count - 1 {
                                    HairlineDivider()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
