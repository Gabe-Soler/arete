import SwiftUI

struct MealEditorSheet: View {
    @Environment(AreteStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State var meal: Meal
    let isNew: Bool
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Meal") {
                    TextField("Meal name", text: $meal.name)
                    Picker("Default Slot", selection: $meal.defaultSlot) {
                        ForEach(MealSlot.allCases) { slot in
                            Text(slot.rawValue).tag(slot)
                        }
                    }
                }

                Section("Nutrition") {
                    macroRow("Calories", value: $meal.calories, unit: "kcal")
                    macroRow("Protein", value: $meal.protein, unit: "g")
                    macroRow("Carbs", value: $meal.carbs, unit: "g")
                    macroRow("Fat", value: $meal.fat, unit: "g")
                }

                Section("Ingredients") {
                    ForEach($meal.ingredients) { $ing in
                        VStack(alignment: .leading, spacing: 8) {
                            TextField("Ingredient (e.g. Chicken breast)", text: $ing.name)
                                .font(.body.weight(.medium))
                            HStack(spacing: 10) {
                                TextField("Qty", value: $ing.quantity, format: .number)
                                    .keyboardType(.decimalPad)
                                    .font(.subheadline.monospacedDigit())
                                    .frame(width: 68)
                                Picker("", selection: $ing.unit) {
                                    ForEach(IngredientUnit.allCases) { unit in
                                        Text(unit.displayName).tag(unit)
                                    }
                                }
                                .labelsHidden()
                                Spacer()
                                Picker("", selection: $ing.aisle) {
                                    ForEach(GroceryAisle.allCases) { aisle in
                                        Text(aisle.rawValue).tag(aisle)
                                    }
                                }
                                .labelsHidden()
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .onDelete { offsets in
                        meal.ingredients.remove(atOffsets: offsets)
                    }

                    Button {
                        meal.ingredients.append(
                            MealIngredient(name: "", quantity: 100, unit: .grams, aisle: .produce)
                        )
                    } label: {
                        Label("Add Ingredient", systemImage: "plus")
                    }
                }

                if !isNew {
                    Section {
                        Button("Delete Meal", role: .destructive) {
                            confirmDelete = true
                        }
                    }
                }
            }
            .navigationTitle(isNew ? "New Meal" : "Edit Meal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        meal.name = meal.name.trimmingCharacters(in: .whitespacesAndNewlines)
                        meal.ingredients.removeAll { $0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                        guard !meal.name.isEmpty else { return }
                        store.saveMeal(meal)
                        dismiss()
                    }
                    .disabled(meal.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .confirmationDialog("Delete this meal?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete Meal", role: .destructive) {
                    store.deleteMeal(meal.id)
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    private func macroRow(_ label: String, value: Binding<Int>, unit: String) -> some View {
        HStack {
            Text(label)
            Spacer()
            TextField("0", value: value, format: .number)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .font(.body.monospacedDigit())
                .frame(width: 72)
            Text(unit)
                .font(.footnote)
                .foregroundStyle(AreteColor.soft)
                .frame(width: 32, alignment: .leading)
        }
    }
}
