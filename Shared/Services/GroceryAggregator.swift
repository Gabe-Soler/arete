import Foundation

struct AggregatedGroceryItem: Identifiable, Equatable, Sendable {
    let key: String
    let name: String
    let totalQuantity: Double
    let unit: IngredientUnit
    let aisle: GroceryAisle
    let mealCount: Int
    var isChecked: Bool

    var id: String { key }

    var formattedQuantity: String {
        switch unit {
        case .grams:
            if totalQuantity >= 1000 {
                let kg = totalQuantity / 1000.0
                return kg.truncatingRemainder(dividingBy: 1) == 0
                    ? "\(Int(kg)) kg"
                    : String(format: "%.2g kg", kg)
            }
            return "\(Int(totalQuantity.rounded())) g"
        case .ml:
            if totalQuantity >= 1000 {
                let liters = totalQuantity / 1000.0
                return liters.truncatingRemainder(dividingBy: 1) == 0
                    ? "\(Int(liters)) L"
                    : String(format: "%.2g L", liters)
            }
            return "\(Int(totalQuantity.rounded())) ml"
        case .count:
            let rounded = totalQuantity.rounded()
            if abs(totalQuantity - rounded) < 0.05 {
                return "\(Int(rounded))"
            }
            return String(format: "%.1f", totalQuantity)
        case .tbsp:
            let rounded = totalQuantity.rounded()
            return abs(totalQuantity - rounded) < 0.05
                ? "\(Int(rounded)) tbsp"
                : String(format: "%.1f tbsp", totalQuantity)
        case .scoop:
            let count = Int(totalQuantity.rounded())
            return count == 1 ? "1 scoop" : "\(count) scoops"
        }
    }
}

enum GroceryAggregator {
    static func aggregate(
        plannedMeals: [PlannedMealEntry],
        mealLibrary: [Meal],
        checkedKeys: Set<String>
    ) -> [GroceryAisle: [AggregatedGroceryItem]] {
        let mealByID = Dictionary(uniqueKeysWithValues: mealLibrary.map { ($0.id, $0) })

        struct Bucket {
            var displayName: String
            var quantity: Double
            var unit: IngredientUnit
            var aisle: GroceryAisle
            var mealCount: Int
        }

        var buckets: [String: Bucket] = [:]

        for entry in plannedMeals {
            guard let meal = mealByID[entry.mealID] else { continue }
            for ing in meal.ingredients {
                let normalized = ing.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                guard !normalized.isEmpty else { continue }
                let key = "\(normalized)|\(ing.unit.rawValue)|\(ing.aisle.rawValue)"

                if var existing = buckets[key] {
                    existing.quantity += ing.quantity
                    existing.mealCount += 1
                    buckets[key] = existing
                } else {
                    buckets[key] = Bucket(
                        displayName: ing.name.trimmingCharacters(in: .whitespacesAndNewlines),
                        quantity: ing.quantity,
                        unit: ing.unit,
                        aisle: ing.aisle,
                        mealCount: 1
                    )
                }
            }
        }

        var grouped: [GroceryAisle: [AggregatedGroceryItem]] = [:]
        for (key, bucket) in buckets {
            let item = AggregatedGroceryItem(
                key: key,
                name: bucket.displayName,
                totalQuantity: bucket.quantity,
                unit: bucket.unit,
                aisle: bucket.aisle,
                mealCount: bucket.mealCount,
                isChecked: checkedKeys.contains(key)
            )
            grouped[bucket.aisle, default: []].append(item)
        }

        for aisle in grouped.keys {
            grouped[aisle]?.sort {
                if $0.isChecked != $1.isChecked { return !$0.isChecked }
                return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
        }

        return grouped
    }
}
