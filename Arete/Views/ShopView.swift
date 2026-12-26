import SwiftUI

struct ShopView: View {
    @Environment(AreteStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var showingAddExtra = false

    private var grouped: [GroceryAisle: [AggregatedGroceryItem]] {
        store.groupedGroceries(for: store.activeWeekKey)
    }

    private var allPlannedItems: [AggregatedGroceryItem] {
        grouped.values.flatMap { $0 }
    }

    private var totalCount: Int {
        allPlannedItems.count + store.state.extraGroceries.count
    }

    private var checkedCount: Int {
        allPlannedItems.filter(\.isChecked).count + store.state.extraGroceries.filter(\.isChecked).count
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    weekHeader

                    if totalCount == 0 {
                        FlatCard {
                            ContentUnavailableView {
                                Label("No Groceries Yet", systemImage: "basket")
                                    .font(.subheadline.weight(.medium))
                            } description: {
                                Text("Add meals in the Meals tab to generate your weekly list.")
                            } actions: {
                                Button("Plan Week") {
                                    store.selectedTab = .meals
                                }
                            }
                        }
                    } else {
                        progressSummaryCard

                        ForEach(GroceryAisle.allCases) { aisle in
                            let planned = grouped[aisle] ?? []
                            let extras = store.state.extraGroceries.filter { $0.aisle == aisle }
                            if !planned.isEmpty || !extras.isEmpty {
                                aisleSection(aisle: aisle, planned: planned, extras: extras)
                            }
                        }
                    }
                }
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .background(AreteColor.canvas)
            .navigationTitle("Shop")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        showingAddExtra = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .tint(AreteColor.ink)
                    .accessibilityLabel("Add extra item")

                    Menu {
                        Button {
                            store.resetGroceryChecks(for: store.activeWeekKey)
                        } label: {
                            Label("Uncheck All", systemImage: "arrow.counterclockwise")
                        }
                        Button {
                            store.showingSettings = true
                        } label: {
                            Label("Settings", systemImage: "gearshape")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                    .tint(AreteColor.ink)
                    .accessibilityLabel("Shop options")
                }
            }
            .sheet(isPresented: $showingAddExtra) {
                AddExtraGrocerySheet()
            }
        }
    }

    private var weekHeader: some View {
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
        }
    }

    private var progressSummaryCard: some View {
        let ratio = totalCount > 0 ? Double(checkedCount) / Double(totalCount) : 0
        return FlatCard(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text("\(totalCount - checkedCount) to buy")
                        .font(.headline.weight(.bold).monospacedDigit())
                        .foregroundStyle(AreteColor.ink)
                        .contentTransition(.numericText())
                    Spacer()
                    Text("\(checkedCount) / \(totalCount) checked")
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(AreteColor.soft)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(AreteColor.surface)
                        Capsule()
                            .fill(AreteColor.up)
                            .frame(width: max(ratio > 0 ? 8 : 0, geo.size.width * ratio))
                    }
                }
                .frame(height: 6)
            }
        }
    }

    private func aisleSection(
        aisle: GroceryAisle,
        planned: [AggregatedGroceryItem],
        extras: [ExtraGroceryItem]
    ) -> some View {
        let remaining = planned.filter { !$0.isChecked }.count + extras.filter { !$0.isChecked }.count
        return VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: aisle.rawValue, detail: remaining > 0 ? "\(remaining) left" : "Done")

            FlatCard(padding: 16) {
                VStack(spacing: 0) {
                    ForEach(Array(planned.enumerated()), id: \.element.id) { idx, item in
                        Button {
                            withAnimation(reduceMotion ? nil : .snappy(duration: 0.18)) {
                                store.toggleGrocery(key: item.key, weekKey: store.activeWeekKey)
                            }
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: item.isChecked ? "checkmark.circle.fill" : "circle")
                                    .font(.title3)
                                    .foregroundStyle(item.isChecked ? AreteColor.up : AreteColor.faint)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.name)
                                        .font(.body.weight(.medium))
                                        .foregroundStyle(item.isChecked ? AreteColor.soft : AreteColor.ink)
                                        .strikethrough(item.isChecked, color: AreteColor.soft)
                                    Text(item.mealCount == 1 ? "1 meal" : "\(item.mealCount) meals")
                                        .font(.caption)
                                        .foregroundStyle(AreteColor.soft)
                                }

                                Spacer(minLength: 8)

                                Text(item.formattedQuantity)
                                    .font(.subheadline.weight(.semibold).monospacedDigit())
                                    .foregroundStyle(item.isChecked ? AreteColor.soft : AreteColor.ink)
                            }
                            .padding(.vertical, 10)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .sensoryFeedback(.selection, trigger: item.isChecked)

                        if idx < planned.count - 1 || !extras.isEmpty {
                            HairlineDivider()
                        }
                    }

                    ForEach(Array(extras.enumerated()), id: \.element.id) { idx, extra in
                        HStack(spacing: 12) {
                            Button {
                                withAnimation(reduceMotion ? nil : .snappy(duration: 0.18)) {
                                    store.toggleExtraGrocery(extra.id)
                                }
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: extra.isChecked ? "checkmark.circle.fill" : "circle")
                                        .font(.title3)
                                        .foregroundStyle(extra.isChecked ? AreteColor.up : AreteColor.faint)

                                    Text(extra.name)
                                        .font(.body.weight(.medium))
                                        .foregroundStyle(extra.isChecked ? AreteColor.soft : AreteColor.ink)
                                        .strikethrough(extra.isChecked, color: AreteColor.soft)

                                    Spacer(minLength: 8)

                                    if !extra.quantityText.isEmpty {
                                        Text(extra.quantityText)
                                            .font(.subheadline.weight(.semibold).monospacedDigit())
                                            .foregroundStyle(extra.isChecked ? AreteColor.soft : AreteColor.ink)
                                    }
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                store.deleteExtraGrocery(extra.id)
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(AreteColor.faint)
                                    .frame(width: 28, height: 28)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Delete \(extra.name)")
                        }
                        .padding(.vertical, 10)

                        if idx < extras.count - 1 {
                            HairlineDivider()
                        }
                    }
                }
            }
        }
    }
}

private struct AddExtraGrocerySheet: View {
    @Environment(AreteStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var quantityText = ""
    @State private var aisle: GroceryAisle = .other

    var body: some View {
        NavigationStack {
            Form {
                Section("Item") {
                    TextField("Name (e.g. Coffee, Paper towels)", text: $name)
                    TextField("Quantity (optional)", text: $quantityText)
                    Picker("Aisle", selection: $aisle) {
                        ForEach(GroceryAisle.allCases) { a in
                            Text(a.rawValue).tag(a)
                        }
                    }
                }
            }
            .navigationTitle("Add Grocery Item")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        store.addExtraGrocery(name: name, quantityText: quantityText, aisle: aisle)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
