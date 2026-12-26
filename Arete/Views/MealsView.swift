import SwiftUI

struct MealsView: View {
    private enum Mode: String, CaseIterable {
        case week = "Week"
        case library = "Library"
    }

    @Environment(AreteStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var mode: Mode = .week
    @State private var selectedWeekday: Int = AreteCalendar.weekdayIndex(for: .now)
    @State private var dayMacrosExpanded = false
    @State private var expandedLibraryMealID: UUID?
    @State private var showingAddPlannedSheet = false
    @State private var editingMeal: Meal?
    @State private var creatingNewMeal = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Picker("Meals view", selection: $mode) {
                        ForEach(Mode.allCases, id: \.self) { m in
                            Text(m.rawValue).tag(m)
                        }
                    }
                    .pickerStyle(.segmented)

                    switch mode {
                    case .week:
                        weekPlannerSection
                    case .library:
                        mealLibrarySection
                    }
                }
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .background(AreteColor.canvas)
            .navigationTitle("Meals")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if mode == .week {
                        Menu {
                            Button {
                                store.copyPreviousWeekIntoActive()
                            } label: {
                                Label("Copy Previous Week", systemImage: "doc.on.doc")
                            }
                            Button {
                                store.fillActiveWeekWithStarterRotation()
                            } label: {
                                Label("Fill Starter Rotation", systemImage: "arrow.triangle.2.circlepath")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                        }
                        .tint(AreteColor.ink)
                        .accessibilityLabel("Week options")
                    } else {
                        Button {
                            creatingNewMeal = true
                        } label: {
                            Image(systemName: "plus")
                        }
                        .tint(AreteColor.ink)
                        .accessibilityLabel("New meal")
                    }

                    Button {
                        store.showingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .tint(AreteColor.ink)
                    .accessibilityLabel("Settings")
                }
            }
            .sheet(isPresented: $showingAddPlannedSheet) {
                PickMealSheet(weekKey: store.activeWeekKey, weekdayIndex: selectedWeekday)
            }
            .sheet(item: $editingMeal) { meal in
                MealEditorSheet(meal: meal, isNew: false)
            }
            .sheet(isPresented: $creatingNewMeal) {
                MealEditorSheet(
                    meal: Meal(
                        name: "",
                        defaultSlot: .lunch,
                        calories: 600,
                        protein: 50,
                        carbs: 60,
                        fat: 18,
                        ingredients: [
                            MealIngredient(name: "Chicken breast", quantity: 200, unit: .grams, aisle: .meatFish),
                        ]
                    ),
                    isNew: true
                )
            }
        }
    }

    // MARK: - Weekly Planner

    private var weekPlannerSection: some View {
        let entries = store.plannedEntries(weekKey: store.activeWeekKey, weekdayIndex: selectedWeekday)
        let totals = store.macroTotals(for: entries)
        let goals = store.state.goals

        return VStack(alignment: .leading, spacing: 18) {
            // Week switcher
            HStack {
                Button {
                    store.shiftActiveWeek(by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AreteColor.ink)
                        .frame(width: 36, height: 36)
                        .background(AreteColor.card, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Previous week")

                Spacer()

                Text(AreteCalendar.shortWeekRange(from: store.activeWeekStart))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AreteColor.ink)

                Spacer()

                Button {
                    store.shiftActiveWeek(by: 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AreteColor.ink)
                        .frame(width: 36, height: 36)
                        .background(AreteColor.card, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Next week")
            }

            // Mon–Sun selector strip
            HStack(spacing: 6) {
                ForEach(0..<7, id: \.self) { day in
                    let isSelected = day == selectedWeekday
                    let hasMeals = !store.plannedEntries(weekKey: store.activeWeekKey, weekdayIndex: day).isEmpty
                    let date = AreteCalendar.date(for: day, inWeekStarting: store.activeWeekStart)
                    let dayNum = AreteCalendar.mondayFirst.component(.day, from: date)

                    Button {
                        withAnimation(reduceMotion ? nil : .snappy(duration: 0.18)) {
                            selectedWeekday = day
                        }
                    } label: {
                        VStack(spacing: 4) {
                            Text(AreteCalendar.dayLabel(for: day))
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(isSelected ? AreteColor.card.opacity(0.8) : AreteColor.soft)
                            Text("\(dayNum)")
                                .font(.subheadline.weight(.semibold).monospacedDigit())
                                .foregroundStyle(isSelected ? AreteColor.card : AreteColor.ink)
                            Circle()
                                .fill(hasMeals ? (isSelected ? AreteColor.card : AreteColor.ink) : Color.clear)
                                .frame(width: 4, height: 4)
                        }
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity)
                        .background(
                            isSelected ? AreteColor.ink : AreteColor.card,
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .sensoryFeedback(.selection, trigger: selectedWeekday)

            // Selected Day Macro Summary (Calories & Protein primary, Carbs & Fat expandable)
            FlatCard(padding: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    Button {
                        withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                            dayMacrosExpanded.toggle()
                        }
                    } label: {
                        HStack(alignment: .firstTextBaseline) {
                            Text(AreteCalendar.fullDayName(for: selectedWeekday))
                                .font(.headline.weight(.semibold))
                                .foregroundStyle(AreteColor.ink)
                            Spacer()
                            HStack(spacing: 4) {
                                Text(dayMacrosExpanded ? "Less" : "Carbs & Fat")
                                    .font(.footnote.weight(.medium))
                                    .foregroundStyle(AreteColor.soft)
                                Image(systemName: dayMacrosExpanded ? "chevron.up" : "chevron.down")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(AreteColor.faint)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    HStack(spacing: 20) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Calories")
                                .font(.caption)
                                .foregroundStyle(AreteColor.soft)
                            Text("\(AreteFormat.integer(totals.calories)) / \(AreteFormat.integer(goals.calories))")
                                .font(.headline.weight(.semibold).monospacedDigit())
                                .foregroundStyle(AreteColor.ink)
                                .contentTransition(.numericText())
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Protein")
                                .font(.caption)
                                .foregroundStyle(AreteColor.soft)
                            Text("\(totals.protein) / \(goals.protein) g")
                                .font(.headline.weight(.semibold).monospacedDigit())
                                .foregroundStyle(AreteColor.up)
                                .contentTransition(.numericText())
                        }
                        Spacer()
                    }

                    if dayMacrosExpanded {
                        HairlineDivider()
                        HStack(spacing: 20) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Carbs")
                                    .font(.caption)
                                    .foregroundStyle(AreteColor.soft)
                                Text("\(totals.carbs) / \(goals.carbs) g")
                                    .font(.subheadline.weight(.semibold).monospacedDigit())
                                    .foregroundStyle(AreteColor.ink)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Fat")
                                    .font(.caption)
                                    .foregroundStyle(AreteColor.soft)
                                Text("\(totals.fat) / \(goals.fat) g")
                                    .font(.subheadline.weight(.semibold).monospacedDigit())
                                    .foregroundStyle(AreteColor.ink)
                            }
                            Spacer()
                        }
                    }
                }
            }

            // Day's Meals Card
            FlatCard(padding: 16) {
                VStack(spacing: 0) {
                    if entries.isEmpty {
                        ContentUnavailableView {
                            Label("No Meals Planned", systemImage: "fork.knife")
                                .font(.subheadline.weight(.medium))
                        }
                        .padding(.vertical, 8)
                    } else {
                        ForEach(Array(entries.enumerated()), id: \.element.id) { idx, entry in
                            if let meal = store.meal(for: entry.mealID) {
                                HStack(spacing: 12) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(meal.name)
                                            .font(.body.weight(.medium))
                                            .foregroundStyle(AreteColor.ink)
                                        Text("\(entry.slot.rawValue) · \(meal.calories) kcal · \(meal.protein)g P")
                                            .font(.footnote.monospacedDigit())
                                            .foregroundStyle(AreteColor.soft)
                                    }
                                    Spacer(minLength: 8)
                                    Button {
                                        withAnimation(reduceMotion ? nil : .snappy(duration: 0.18)) {
                                            store.removePlannedMeal(entry.id)
                                        }
                                    } label: {
                                        Image(systemName: "minus.circle")
                                            .font(.body)
                                            .foregroundStyle(AreteColor.soft)
                                            .frame(width: 36, height: 36)
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Remove \(meal.name)")
                                }
                                .padding(.vertical, 8)

                                if idx < entries.count - 1 {
                                    HairlineDivider()
                                }
                            }
                        }
                    }

                    Button {
                        showingAddPlannedSheet = true
                    } label: {
                        Label("Add Meal", systemImage: "plus")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AreteColor.card)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(AreteColor.ink, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .padding(.top, entries.isEmpty ? 4 : 12)
                }
            }

            // Quick jump to Shop tab with live item count
            let weekItems = store.groupedGroceries(for: store.activeWeekKey).values.flatMap { $0 }.count
            Button {
                store.selectedTab = .shop
            } label: {
                FlatCard(padding: 16) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Weekly Grocery List")
                                .font(.headline.weight(.semibold))
                                .foregroundStyle(AreteColor.ink)
                            Text("\(weekItems) ingredients aggregated for \(AreteCalendar.shortWeekRange(from: store.activeWeekStart))")
                                .font(.footnote)
                                .foregroundStyle(AreteColor.soft)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AreteColor.faint)
                    }
                }
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Reusable Meal Library

    private var mealLibrarySection: some View {
        VStack(spacing: 12) {
            ForEach(store.state.meals) { meal in
                let isExpanded = expandedLibraryMealID == meal.id
                FlatCard(padding: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        Button {
                            withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                                expandedLibraryMealID = isExpanded ? nil : meal.id
                            }
                        } label: {
                            HStack(alignment: .top, spacing: 10) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(meal.name)
                                        .font(.headline.weight(.semibold))
                                        .foregroundStyle(AreteColor.ink)
                                        .multilineTextAlignment(.leading)
                                    Text("\(meal.calories) kcal · \(meal.protein)g protein")
                                        .font(.subheadline.monospacedDigit())
                                        .foregroundStyle(AreteColor.soft)
                                }
                                Spacer(minLength: 8)
                                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(AreteColor.faint)
                                    .padding(.top, 4)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if isExpanded {
                            HairlineDivider()

                            HStack(spacing: 18) {
                                Text("Carbs \(meal.carbs)g")
                                Text("Fat \(meal.fat)g")
                                Spacer()
                                Button("Edit") {
                                    editingMeal = meal
                                }
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(AreteColor.accent)
                            }
                            .font(.footnote.monospacedDigit())
                            .foregroundStyle(AreteColor.soft)

                            VStack(spacing: 6) {
                                ForEach(meal.ingredients) { ing in
                                    HStack {
                                        Text(ing.name)
                                            .font(.subheadline)
                                            .foregroundStyle(AreteColor.bodyInk)
                                        Spacer()
                                        Text("\(AreteFormat.weight(ing.quantity)) \(ing.unit.displayName)")
                                            .font(.footnote.monospacedDigit())
                                            .foregroundStyle(AreteColor.soft)
                                    }
                                }
                            }
                            .padding(.top, 2)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Pick Meal Sheet (2-Tap Weekly Assignment)

private struct PickMealSheet: View {
    @Environment(AreteStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let weekKey: String
    let weekdayIndex: Int
    @State private var slot: MealSlot = .lunch

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Picker("Meal slot", selection: $slot) {
                        ForEach(MealSlot.allCases) { s in
                            Text(s.rawValue).tag(s)
                        }
                    }
                    .pickerStyle(.segmented)

                    FlatCard(padding: 16) {
                        VStack(spacing: 0) {
                            ForEach(Array(store.state.meals.enumerated()), id: \.element.id) { idx, meal in
                                Button {
                                    store.addPlannedMeal(
                                        weekKey: weekKey,
                                        weekdayIndex: weekdayIndex,
                                        slot: slot,
                                        mealID: meal.id
                                    )
                                    dismiss()
                                } label: {
                                    HStack(spacing: 12) {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(meal.name)
                                                .font(.body.weight(.medium))
                                                .foregroundStyle(AreteColor.ink)
                                                .multilineTextAlignment(.leading)
                                            Text("\(meal.calories) kcal · \(meal.protein)g P")
                                                .font(.footnote.monospacedDigit())
                                                .foregroundStyle(AreteColor.soft)
                                        }
                                        Spacer()
                                        Image(systemName: "plus.circle.fill")
                                            .font(.title3)
                                            .foregroundStyle(AreteColor.ink)
                                    }
                                    .padding(.vertical, 10)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                if idx < store.state.meals.count - 1 {
                                    HairlineDivider()
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(AreteColor.canvas)
            .navigationTitle("Add to \(AreteCalendar.fullDayName(for: weekdayIndex))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
