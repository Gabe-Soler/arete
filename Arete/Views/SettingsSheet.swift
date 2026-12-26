import SwiftUI

struct SettingsSheet: View {
    @Environment(AreteStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var store = store

        NavigationStack {
            Form {
                Section {
                    goalRow("Calories", value: $store.state.goals.calories, unit: "kcal")
                    goalRow("Protein", value: $store.state.goals.protein, unit: "g")
                    goalRow("Carbs", value: $store.state.goals.carbs, unit: "g")
                    goalRow("Fat", value: $store.state.goals.fat, unit: "g")
                } header: {
                    Text("Daily Targets")
                } footer: {
                    Text("Defaults set for maintenance (5'11\", 165 lb, moderate activity).")
                }

                Section {
                    Picker("Weight Unit", selection: $store.state.weightUnit) {
                        Text("Pounds (lb)").tag("lb")
                        Text("Kilograms (kg)").tag("kg")
                    }

                    Toggle(
                        "Show Calendar Workout Time",
                        isOn: Binding(
                            get: { store.state.calendarSyncEnabled },
                            set: { enabled in
                                Task { await store.setCalendarSync(enabled: enabled) }
                            }
                        )
                    )
                } header: {
                    Text("Training")
                } footer: {
                    Text("Reads today’s workout event from Apple Calendar to display your gym window on Today.")
                }

                Section {
                    HStack(spacing: 14) {
                        Image("AreteMark")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 44, height: 44)
                            .foregroundStyle(AreteColor.ink)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Arete")
                                .font(.headline)
                                .foregroundStyle(AreteColor.ink)
                            Text("Version 1.0 · On-Device")
                                .font(.footnote)
                                .foregroundStyle(AreteColor.soft)
                        }
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("About")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func goalRow(_ label: String, value: Binding<Int>, unit: String) -> some View {
        HStack {
            Text(label)
            Spacer()
            TextField("0", value: value, format: .number)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .font(.body.monospacedDigit())
                .frame(width: 78)
            Text(unit)
                .font(.footnote)
                .foregroundStyle(AreteColor.soft)
                .frame(width: 34, alignment: .leading)
        }
    }
}
