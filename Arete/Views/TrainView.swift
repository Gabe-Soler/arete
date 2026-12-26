import Charts
import SwiftUI

struct TrainView: View {
    @Environment(AreteStore.self) private var store
    @State private var selectedExercise: String = ""
    @State private var editingTemplate: WorkoutTemplate?

    private var trackedExercises: [String] { store.trackedExerciseNames }

    private var activeExercise: String {
        if trackedExercises.contains(selectedExercise) { return selectedExercise }
        return trackedExercises.first ?? ""
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    weeklySplitSection
                    progressionSection
                    recentSessionsSection
                }
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .background(AreteColor.canvas)
            .navigationTitle("Train")
            .navigationBarTitleDisplayMode(.large)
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
            .sheet(item: $editingTemplate) { template in
                TemplateEditorSheet(template: template)
            }
        }
    }

    // MARK: - Mon–Thu Split + Fri–Sun Rest

    private var weeklySplitSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: "Weekly Split", detail: "Mon–Thu · Fri–Sun rest")

            VStack(spacing: 12) {
                ForEach(store.state.workoutTemplates.sorted(by: { $0.weekdayIndex < $1.weekdayIndex })) { template in
                    let isToday = template.weekdayIndex == store.todayWeekdayIndex
                    FlatCard(padding: 16) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(alignment: .firstTextBaseline) {
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(AreteCalendar.fullDayName(for: template.weekdayIndex))
                                            .font(.footnote.weight(.semibold))
                                            .foregroundStyle(isToday ? AreteColor.up : AreteColor.soft)
                                        if isToday {
                                            Circle()
                                                .fill(AreteColor.up)
                                                .frame(width: 6, height: 6)
                                        }
                                    }
                                    Text(template.name)
                                        .font(.headline.weight(.bold))
                                        .foregroundStyle(AreteColor.ink)
                                }
                                Spacer()
                                Button {
                                    editingTemplate = template
                                } label: {
                                    Text("Edit")
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(AreteColor.soft)
                                }
                                .buttonStyle(.plain)
                            }

                            VStack(spacing: 0) {
                                ForEach(Array(template.exercises.enumerated()), id: \.element.id) { idx, ex in
                                    HStack {
                                        Text(ex.name)
                                            .font(.subheadline)
                                            .foregroundStyle(AreteColor.bodyInk)
                                            .lineLimit(1)
                                        Spacer(minLength: 8)
                                        Text("\(ex.targetSets) × \(ex.targetReps)")
                                            .font(.footnote.monospacedDigit())
                                            .foregroundStyle(AreteColor.soft)
                                    }
                                    .padding(.vertical, 6)
                                    if idx < template.exercises.count - 1 {
                                        HairlineDivider()
                                    }
                                }
                            }

                            Button {
                                store.startWorkout(from: template)
                            } label: {
                                Text("Start \(template.shortName)")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(AreteColor.card)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .background(AreteColor.ink, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Lift Progression Chart

    @ViewBuilder
    private var progressionSection: some View {
        if !trackedExercises.isEmpty {
            let series = store.progressionSeries(for: activeExercise)
            VStack(alignment: .leading, spacing: 10) {
                SectionTitle(title: "Progression", detail: store.state.weightUnit)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(trackedExercises, id: \.self) { name in
                            let selected = name == activeExercise
                            Button {
                                selectedExercise = name
                            } label: {
                                Text(name)
                                    .font(.footnote.weight(selected ? .semibold : .medium))
                                    .foregroundStyle(selected ? AreteColor.card : AreteColor.ink)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(selected ? AreteColor.ink : AreteColor.card, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .sensoryFeedback(.selection, trigger: activeExercise)

                FlatCard(padding: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(activeExercise)
                                .font(.headline.weight(.semibold))
                                .foregroundStyle(AreteColor.ink)
                            Spacer()
                            if let latest = series.last?.topWeight {
                                Text("\(AreteFormat.weight(latest)) \(store.state.weightUnit)")
                                    .font(.headline.weight(.bold).monospacedDigit())
                                    .foregroundStyle(AreteColor.ink)
                                    .contentTransition(.numericText())
                            }
                        }

                        if series.count >= 2 {
                            let weights = series.map(\.topWeight)
                            let lo = max(0, (weights.min() ?? 0) - 10)
                            let hi = (weights.max() ?? 100) + 10

                            Chart {
                                ForEach(Array(series.enumerated()), id: \.offset) { _, pt in
                                    AreaMark(
                                        x: .value("Date", pt.date),
                                        yStart: .value("Base", lo),
                                        yEnd: .value("Weight", pt.topWeight)
                                    )
                                    .foregroundStyle(
                                        LinearGradient(
                                            colors: [AreteColor.accent.opacity(0.16), AreteColor.accent.opacity(0.0)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .interpolationMethod(.catmullRom)

                                    LineMark(
                                        x: .value("Date", pt.date),
                                        y: .value("Weight", pt.topWeight)
                                    )
                                    .foregroundStyle(AreteColor.accent)
                                    .lineStyle(StrokeStyle(lineWidth: 2.25, lineCap: .round))
                                    .interpolationMethod(.catmullRom)

                                    PointMark(
                                        x: .value("Date", pt.date),
                                        y: .value("Weight", pt.topWeight)
                                    )
                                    .foregroundStyle(AreteColor.accent)
                                    .symbolSize(42)
                                }
                            }
                            .chartYScale(domain: lo...hi)
                            .chartYAxis {
                                AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) {
                                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                                        .foregroundStyle(AreteColor.hairline)
                                    AxisValueLabel()
                                        .font(.caption2.monospacedDigit())
                                        .foregroundStyle(AreteColor.soft)
                                }
                            }
                            .chartXAxis {
                                AxisMarks(values: .automatic(desiredCount: 4)) {
                                    AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                                        .font(.caption2)
                                        .foregroundStyle(AreteColor.soft)
                                }
                            }
                            .frame(height: 155)
                        } else {
                            Text("Complete a second session of \(activeExercise) to chart progression.")
                                .font(.footnote)
                                .foregroundStyle(AreteColor.soft)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Recent Sessions

    @ViewBuilder
    private var recentSessionsSection: some View {
        if !store.state.workoutSessions.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                SectionTitle(title: "Recent Sessions")
                FlatCard(padding: 16) {
                    VStack(spacing: 0) {
                        let recent = Array(store.state.workoutSessions.prefix(5))
                        ForEach(Array(recent.enumerated()), id: \.element.id) { idx, session in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(session.name)
                                        .font(.body.weight(.medium))
                                        .foregroundStyle(AreteColor.ink)
                                    Text(session.date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))
                                        .font(.footnote)
                                        .foregroundStyle(AreteColor.soft)
                                }
                                Spacer()
                                Text("\(session.completedSetCount) sets · \(max(1, session.durationSeconds / 60))m")
                                    .font(.footnote.monospacedDigit())
                                    .foregroundStyle(AreteColor.soft)
                            }
                            .padding(.vertical, 10)

                            if idx < recent.count - 1 {
                                HairlineDivider()
                            }
                        }
                    }
                }
            }
        }
    }
}

private struct TemplateEditorSheet: View {
    @Environment(AreteStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State var template: WorkoutTemplate

    var body: some View {
        NavigationStack {
            Form {
                Section("Workout") {
                    TextField("Name", text: $template.name)
                    TextField("Short label", text: $template.shortName)
                }

                Section("Exercises") {
                    ForEach($template.exercises) { $ex in
                        VStack(alignment: .leading, spacing: 8) {
                            TextField("Exercise name", text: $ex.name)
                                .font(.body.weight(.medium))
                            HStack(spacing: 12) {
                                Stepper("Sets: \(ex.targetSets)", value: $ex.targetSets, in: 1...8)
                                    .font(.footnote)
                            }
                            HStack(spacing: 12) {
                                TextField("Reps (e.g. 8-10)", text: $ex.targetReps)
                                    .font(.footnote)
                                Divider()
                                TextField("Weight", value: $ex.defaultWeight, format: .number)
                                    .keyboardType(.decimalPad)
                                    .font(.footnote.monospacedDigit())
                                Text(store.state.weightUnit)
                                    .font(.footnote)
                                    .foregroundStyle(AreteColor.soft)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .onDelete { offsets in
                        template.exercises.remove(atOffsets: offsets)
                    }

                    Button {
                        template.exercises.append(
                            ExerciseTemplate(name: "", targetSets: 3, targetReps: "8–10", defaultWeight: 0, restSeconds: 90)
                        )
                    } label: {
                        Label("Add Exercise", systemImage: "plus")
                    }
                }
            }
            .navigationTitle("Edit Split")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        template.exercises.removeAll { $0.name.trimmingCharacters(in: .whitespaces).isEmpty }
                        store.saveWorkoutTemplate(template)
                        dismiss()
                    }
                }
            }
        }
    }
}
