import SwiftUI

struct ActiveWorkoutSheet: View {
    @Environment(AreteStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State var draft: ActiveWorkoutDraft
    @State private var restRemaining: Int = 0
    @State private var restTotal: Int = 90
    @State private var restTask: Task<Void, Never>?
    @State private var confirmDiscard = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if restRemaining > 0 {
                        restBanner
                    }

                    ForEach($draft.exercises) { $exercise in
                        FlatCard(padding: 16) {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack(alignment: .firstTextBaseline) {
                                    Text(exercise.name)
                                        .font(.headline.weight(.semibold))
                                        .foregroundStyle(AreteColor.ink)
                                    Spacer()
                                    Text("\(exercise.restSeconds)s rest")
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(AreteColor.soft)
                                }

                                HStack {
                                    Text("Set").frame(width: 34, alignment: .leading)
                                    Text(store.state.weightUnit.uppercased()).frame(maxWidth: .infinity)
                                    Text("Reps").frame(maxWidth: .infinity)
                                    Text("").frame(width: 36)
                                }
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(AreteColor.soft)

                                ForEach(Array(exercise.sets.indices), id: \.self) { idx in
                                    setRow(
                                        index: idx,
                                        set: $exercise.sets[idx],
                                        restSeconds: exercise.restSeconds
                                    )
                                }

                                Button {
                                    let last = exercise.sets.last
                                    exercise.sets.append(
                                        LoggedSet(weight: last?.weight ?? 0, reps: last?.reps ?? 10, isCompleted: false)
                                    )
                                } label: {
                                    Label("Add Set", systemImage: "plus")
                                        .font(.footnote.weight(.semibold))
                                        .foregroundStyle(AreteColor.soft)
                                        .padding(.top, 4)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 32)
            }
            .background(AreteColor.canvas)
            .navigationTitle(draft.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Discard") {
                        confirmDiscard = true
                    }
                    .foregroundStyle(AreteColor.down)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Finish") {
                        restTask?.cancel()
                        store.finishActiveWorkout(draft)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .confirmationDialog("Discard this workout?", isPresented: $confirmDiscard, titleVisibility: .visible) {
                Button("Discard Workout", role: .destructive) {
                    restTask?.cancel()
                    store.activeWorkout = nil
                    dismiss()
                }
                Button("Keep Lifting", role: .cancel) {}
            }
            .onDisappear {
                restTask?.cancel()
            }
        }
    }

    private func setRow(index: Int, set: Binding<LoggedSet>, restSeconds: Int) -> some View {
        HStack(spacing: 10) {
            Text("\(index + 1)")
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(AreteColor.soft)
                .frame(width: 34, alignment: .leading)

            TextField("0", value: set.weight, format: .number)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.center)
                .font(.body.weight(.medium).monospacedDigit())
                .padding(.vertical, 8)
                .background(AreteColor.surface, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .frame(maxWidth: .infinity)

            TextField("0", value: set.reps, format: .number)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.center)
                .font(.body.weight(.medium).monospacedDigit())
                .padding(.vertical, 8)
                .background(AreteColor.surface, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .frame(maxWidth: .infinity)

            Button {
                set.wrappedValue.isCompleted.toggle()
                if set.wrappedValue.isCompleted {
                    startRestTimer(seconds: restSeconds)
                }
            } label: {
                Image(systemName: set.wrappedValue.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(set.wrappedValue.isCompleted ? AreteColor.up : AreteColor.faint)
                    .frame(width: 36, height: 36)
            }
            .buttonStyle(.plain)
            .sensoryFeedback(.success, trigger: set.wrappedValue.isCompleted)
        }
    }

    private var restBanner: some View {
        FlatCard(padding: 14) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Rest Timer")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AreteColor.soft)
                    Text(formatTimer(restRemaining))
                        .font(.title2.weight(.bold).monospacedDigit())
                        .foregroundStyle(AreteColor.ink)
                        .contentTransition(.numericText())
                }
                Spacer()
                Button("+15s") {
                    restRemaining += 15
                    restTotal = max(restTotal, restRemaining)
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(AreteColor.ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(AreteColor.surface, in: Capsule())

                Button("Skip") {
                    restTask?.cancel()
                    restRemaining = 0
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(AreteColor.soft)
            }
        }
    }

    private func startRestTimer(seconds: Int) {
        restTask?.cancel()
        restTotal = max(30, seconds)
        restRemaining = restTotal
        restTask = Task { @MainActor in
            while restRemaining > 0 && !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                if !Task.isCancelled && restRemaining > 0 {
                    restRemaining -= 1
                }
            }
        }
    }

    private func formatTimer(_ totalSeconds: Int) -> String {
        let mins = totalSeconds / 60
        let secs = totalSeconds % 60
        return String(format: "%d:%02d", mins, secs)
    }
}
