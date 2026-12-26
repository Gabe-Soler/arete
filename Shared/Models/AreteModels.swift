import Foundation

// MARK: - Nutrition & Meal Planning Models

enum MealSlot: String, Codable, CaseIterable, Identifiable, Sendable {
    case breakfast = "Breakfast"
    case lunch = "Lunch"
    case dinner = "Dinner"
    case snack = "Post-Gym"

    var id: String { rawValue }
}

enum IngredientUnit: String, Codable, CaseIterable, Identifiable, Sendable {
    case grams = "g"
    case ml = "ml"
    case count = "whole"
    case tbsp = "tbsp"
    case scoop = "scoop"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .grams: "g"
        case .ml: "ml"
        case .count: "pcs"
        case .tbsp: "tbsp"
        case .scoop: "scoop"
        }
    }
}

enum GroceryAisle: String, Codable, CaseIterable, Identifiable, Sendable {
    case meatFish = "Meat & Fish"
    case produce = "Produce"
    case dairyEggs = "Dairy & Eggs"
    case pantry = "Grains & Pantry"
    case other = "Other"

    var id: String { rawValue }
}

struct MealIngredient: Codable, Identifiable, Equatable, Sendable {
    var id: UUID = UUID()
    var name: String
    var quantity: Double
    var unit: IngredientUnit
    var aisle: GroceryAisle
}

struct Meal: Codable, Identifiable, Equatable, Sendable {
    var id: UUID = UUID()
    var name: String
    var defaultSlot: MealSlot
    var calories: Int
    var protein: Int
    var carbs: Int
    var fat: Int
    var ingredients: [MealIngredient]
}

struct PlannedMealEntry: Codable, Identifiable, Equatable, Sendable {
    var id: UUID = UUID()
    var weekKey: String          // Monday ISO date e.g. "2026-12-21"
    var weekdayIndex: Int        // 0 = Mon ... 6 = Sun
    var slot: MealSlot
    var mealID: UUID
    var isCompleted: Bool = false
}

struct ExtraGroceryItem: Codable, Identifiable, Equatable, Sendable {
    var id: UUID = UUID()
    var name: String
    var quantityText: String
    var aisle: GroceryAisle
    var isChecked: Bool = false
}

struct NutritionGoals: Codable, Equatable, Sendable {
    var calories: Int = 2750
    var protein: Int = 165
    var carbs: Int = 355
    var fat: Int = 75
}

// MARK: - Workout Models

struct ExerciseTemplate: Codable, Identifiable, Equatable, Sendable {
    var id: UUID = UUID()
    var name: String
    var targetSets: Int
    var targetReps: String       // e.g. "8-10"
    var defaultWeight: Double    // lbs
    var restSeconds: Int = 90
}

struct WorkoutTemplate: Codable, Identifiable, Equatable, Sendable {
    var id: UUID = UUID()
    var name: String             // e.g. "Back & Biceps"
    var shortName: String        // e.g. "Back & Bi"
    var weekdayIndex: Int        // 0 = Mon, 1 = Tue, 2 = Wed, 3 = Thu
    var exercises: [ExerciseTemplate]
}

struct LoggedSet: Codable, Identifiable, Equatable, Sendable {
    var id: UUID = UUID()
    var weight: Double
    var reps: Int
    var isCompleted: Bool = false
}

struct LoggedExercise: Codable, Identifiable, Equatable, Sendable {
    var id: UUID = UUID()
    var name: String
    var restSeconds: Int = 90
    var sets: [LoggedSet]

    var topWeight: Double {
        sets.filter(\.isCompleted).map(\.weight).max() ?? 0
    }

    var estimatedOneRM: Double {
        sets.filter(\.isCompleted).map { set in
            set.weight * (1.0 + Double(set.reps) / 30.0)
        }.max() ?? 0
    }
}

struct WorkoutSession: Codable, Identifiable, Equatable, Sendable {
    var id: UUID = UUID()
    var templateID: UUID
    var name: String
    var date: Date
    var durationSeconds: Int
    var exercises: [LoggedExercise]

    var completedSetCount: Int {
        exercises.reduce(0) { $0 + $1.sets.filter(\.isCompleted).count }
    }
}

// MARK: - Persisted Root State

struct AreteState: Codable, Equatable, Sendable {
    var goals: NutritionGoals
    var meals: [Meal]
    var plannedMeals: [PlannedMealEntry]
    var checkedGroceryKeysByWeek: [String: Set<String>]
    var extraGroceries: [ExtraGroceryItem]
    var workoutTemplates: [WorkoutTemplate]
    var workoutSessions: [WorkoutSession]
    var weightUnit: String = "lb"
    var calendarSyncEnabled: Bool = false
}
