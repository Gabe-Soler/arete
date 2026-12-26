import Foundation

enum StarterLibrary {
    static func defaultState(referenceDate: Date = .now) -> AreteState {
        let meals = starterMeals()
        let weekKey = AreteCalendar.weekKey(for: referenceDate)
        let planned = starterWeekPlan(weekKey: weekKey, meals: meals)
        let templates = starterSplit()
        let sessions = starterSessions(templates: templates, referenceDate: referenceDate)

        return AreteState(
            goals: NutritionGoals(calories: 2750, protein: 165, carbs: 355, fat: 75),
            meals: meals,
            plannedMeals: planned,
            checkedGroceryKeysByWeek: [:],
            extraGroceries: [],
            workoutTemplates: templates,
            workoutSessions: sessions,
            weightUnit: "lb",
            calendarSyncEnabled: false
        )
    }

    // MARK: - Gabe's 8 Core Meals + 2 Simple Breakfast/Post-Gym Staples

    static func starterMeals() -> [Meal] {
        // Reusable core ingredients (consistent names guarantee clean weekly aggregation!)
        let chicken = MealIngredient(name: "Chicken breast", quantity: 220, unit: .grams, aisle: .meatFish)
        let turkey = MealIngredient(name: "Lean ground turkey", quantity: 220, unit: .grams, aisle: .meatFish)
        let sweetPotato = MealIngredient(name: "Sweet potato", quantity: 250, unit: .grams, aisle: .produce)
        let potato = MealIngredient(name: "Russet potato", quantity: 260, unit: .grams, aisle: .produce)
        let broccoli = MealIngredient(name: "Broccoli", quantity: 150, unit: .grams, aisle: .produce)
        let peppers = MealIngredient(name: "Bell peppers", quantity: 1, unit: .count, aisle: .produce)
        let oliveOil = MealIngredient(name: "Olive oil", quantity: 1, unit: .tbsp, aisle: .pantry)

        return [
            // 1–4: Chicken & Ground Turkey × Sweet Potato × Broccoli / Peppers
            Meal(
                name: "Chicken, Sweet Potato & Broccoli",
                defaultSlot: .lunch,
                calories: 640,
                protein: 54,
                carbs: 62,
                fat: 18,
                ingredients: [chicken, sweetPotato, broccoli, oliveOil]
            ),
            Meal(
                name: "Ground Turkey, Sweet Potato & Broccoli",
                defaultSlot: .dinner,
                calories: 690,
                protein: 50,
                carbs: 62,
                fat: 25,
                ingredients: [turkey, sweetPotato, broccoli, oliveOil]
            ),
            Meal(
                name: "Chicken, Sweet Potato & Peppers",
                defaultSlot: .lunch,
                calories: 625,
                protein: 51,
                carbs: 60,
                fat: 18,
                ingredients: [chicken, sweetPotato, peppers, oliveOil]
            ),
            Meal(
                name: "Ground Turkey, Sweet Potato & Peppers",
                defaultSlot: .dinner,
                calories: 675,
                protein: 47,
                carbs: 60,
                fat: 25,
                ingredients: [turkey, sweetPotato, peppers, oliveOil]
            ),

            // 5–8: Chicken & Ground Turkey × Potato × Broccoli / Peppers
            Meal(
                name: "Chicken, Potato & Broccoli",
                defaultSlot: .lunch,
                calories: 620,
                protein: 55,
                carbs: 57,
                fat: 18,
                ingredients: [chicken, potato, broccoli, oliveOil]
            ),
            Meal(
                name: "Ground Turkey, Potato & Broccoli",
                defaultSlot: .dinner,
                calories: 670,
                protein: 51,
                carbs: 57,
                fat: 25,
                ingredients: [turkey, potato, broccoli, oliveOil]
            ),
            Meal(
                name: "Chicken, Potato & Peppers",
                defaultSlot: .lunch,
                calories: 605,
                protein: 52,
                carbs: 55,
                fat: 18,
                ingredients: [chicken, potato, peppers, oliveOil]
            ),
            Meal(
                name: "Ground Turkey, Potato & Peppers",
                defaultSlot: .dinner,
                calories: 655,
                protein: 48,
                carbs: 55,
                fat: 25,
                ingredients: [turkey, potato, peppers, oliveOil]
            ),

            // 9–10: Simple Breakfast & Post-Gym Staples
            Meal(
                name: "Overnight Protein Oats",
                defaultSlot: .breakfast,
                calories: 540,
                protein: 44,
                carbs: 64,
                fat: 11,
                ingredients: [
                    MealIngredient(name: "Rolled oats", quantity: 80, unit: .grams, aisle: .pantry),
                    MealIngredient(name: "Whey protein", quantity: 1, unit: .scoop, aisle: .pantry),
                    MealIngredient(name: "Milk", quantity: 250, unit: .ml, aisle: .dairyEggs),
                    MealIngredient(name: "Blueberries", quantity: 75, unit: .grams, aisle: .produce),
                ]
            ),
            Meal(
                name: "Greek Yogurt & Banana Bowl",
                defaultSlot: .snack,
                calories: 390,
                protein: 34,
                carbs: 48,
                fat: 6,
                ingredients: [
                    MealIngredient(name: "Greek yogurt (0%)", quantity: 250, unit: .grams, aisle: .dairyEggs),
                    MealIngredient(name: "Banana", quantity: 1, unit: .count, aisle: .produce),
                    MealIngredient(name: "Honey", quantity: 1, unit: .tbsp, aisle: .pantry),
                ]
            ),
        ]
    }

    static func starterWeekPlan(weekKey: String, meals: [Meal]) -> [PlannedMealEntry] {
        guard meals.count >= 10 else { return [] }
        let oats = meals[8].id
        let yogurt = meals[9].id
        let lunches = [meals[0].id, meals[2].id, meals[4].id, meals[6].id]
        let dinners = [meals[1].id, meals[3].id, meals[5].id, meals[7].id]

        var plan: [PlannedMealEntry] = []
        for day in 0..<7 {
            plan.append(PlannedMealEntry(weekKey: weekKey, weekdayIndex: day, slot: .breakfast, mealID: oats))
            plan.append(PlannedMealEntry(weekKey: weekKey, weekdayIndex: day, slot: .lunch, mealID: lunches[day % lunches.count]))
            plan.append(PlannedMealEntry(weekKey: weekKey, weekdayIndex: day, slot: .dinner, mealID: dinners[day % dinners.count]))
            if day < 4 {
                // Post-gym bowl on Mon–Thu training days
                plan.append(PlannedMealEntry(weekKey: weekKey, weekdayIndex: day, slot: .snack, mealID: yogurt))
            }
        }
        return plan
    }

    // MARK: - Gabe's Mon–Thu Split (Fri–Sun Rest)

    static func starterSplit() -> [WorkoutTemplate] {
        [
            WorkoutTemplate(
                name: "Back & Biceps",
                shortName: "Back & Bi",
                weekdayIndex: 0, // Monday
                exercises: [
                    ExerciseTemplate(name: "Pull-Ups / Lat Pulldown", targetSets: 4, targetReps: "8–10", defaultWeight: 140, restSeconds: 120),
                    ExerciseTemplate(name: "Barbell Bent-Over Row", targetSets: 4, targetReps: "8–10", defaultWeight: 155, restSeconds: 120),
                    ExerciseTemplate(name: "Seated Cable Row", targetSets: 3, targetReps: "10–12", defaultWeight: 130, restSeconds: 90),
                    ExerciseTemplate(name: "Incline Dumbbell Curl", targetSets: 3, targetReps: "10–12", defaultWeight: 30, restSeconds: 75),
                    ExerciseTemplate(name: "Hammer Curl", targetSets: 3, targetReps: "10–12", defaultWeight: 35, restSeconds: 75),
                ]
            ),
            WorkoutTemplate(
                name: "Chest & Triceps",
                shortName: "Chest & Tri",
                weekdayIndex: 1, // Tuesday
                exercises: [
                    ExerciseTemplate(name: "Barbell Bench Press", targetSets: 4, targetReps: "6–8", defaultWeight: 185, restSeconds: 120),
                    ExerciseTemplate(name: "Incline Dumbbell Press", targetSets: 3, targetReps: "8–10", defaultWeight: 65, restSeconds: 90),
                    ExerciseTemplate(name: "Cable Chest Fly", targetSets: 3, targetReps: "12–15", defaultWeight: 30, restSeconds: 75),
                    ExerciseTemplate(name: "Overhead Rope Extension", targetSets: 3, targetReps: "10–12", defaultWeight: 55, restSeconds: 75),
                    ExerciseTemplate(name: "Tricep Cable Pushdown", targetSets: 3, targetReps: "10–12", defaultWeight: 65, restSeconds: 75),
                ]
            ),
            WorkoutTemplate(
                name: "Shoulders & Arms",
                shortName: "Shoulders & Arms",
                weekdayIndex: 2, // Wednesday
                exercises: [
                    ExerciseTemplate(name: "Seated Dumbbell Overhead Press", targetSets: 4, targetReps: "8–10", defaultWeight: 55, restSeconds: 120),
                    ExerciseTemplate(name: "Lateral Raises", targetSets: 4, targetReps: "12–15", defaultWeight: 20, restSeconds: 60),
                    ExerciseTemplate(name: "Rear Delt Cable Fly", targetSets: 3, targetReps: "12–15", defaultWeight: 20, restSeconds: 60),
                    ExerciseTemplate(name: "EZ-Bar Curl", targetSets: 3, targetReps: "10–12", defaultWeight: 70, restSeconds: 75),
                    ExerciseTemplate(name: "Skullcrushers", targetSets: 3, targetReps: "10–12", defaultWeight: 65, restSeconds: 75),
                ]
            ),
            WorkoutTemplate(
                name: "Legs & Abs",
                shortName: "Legs & Abs",
                weekdayIndex: 3, // Thursday
                exercises: [
                    ExerciseTemplate(name: "Barbell Back Squat", targetSets: 4, targetReps: "6–8", defaultWeight: 225, restSeconds: 150),
                    ExerciseTemplate(name: "Romanian Deadlift", targetSets: 3, targetReps: "8–10", defaultWeight: 185, restSeconds: 120),
                    ExerciseTemplate(name: "Bulgarian Split Squat", targetSets: 3, targetReps: "10 / leg", defaultWeight: 40, restSeconds: 90),
                    ExerciseTemplate(name: "Seated Leg Curl", targetSets: 3, targetReps: "12–15", defaultWeight: 110, restSeconds: 75),
                    ExerciseTemplate(name: "Hanging Leg Raises", targetSets: 3, targetReps: "12–15", defaultWeight: 0, restSeconds: 60),
                ]
            ),
        ]
    }

    static func starterSessions(templates: [WorkoutTemplate], referenceDate: Date) -> [WorkoutSession] {
        guard templates.count >= 2 else { return [] }
        let cal = AreteCalendar.mondayFirst
        let backBi = templates[0]
        let chestTri = templates[1]

        let twoWeeksAgo = cal.date(byAdding: .day, value: -14, to: referenceDate) ?? referenceDate
        let lastWeek = cal.date(byAdding: .day, value: -7, to: referenceDate) ?? referenceDate

        return [
            WorkoutSession(
                templateID: chestTri.id,
                name: chestTri.name,
                date: twoWeeksAgo,
                durationSeconds: 3120,
                exercises: [
                    LoggedExercise(
                        name: "Barbell Bench Press",
                        sets: [
                            LoggedSet(weight: 175, reps: 8, isCompleted: true),
                            LoggedSet(weight: 180, reps: 7, isCompleted: true),
                            LoggedSet(weight: 180, reps: 6, isCompleted: true),
                        ]
                    ),
                ]
            ),
            WorkoutSession(
                templateID: chestTri.id,
                name: chestTri.name,
                date: lastWeek,
                durationSeconds: 3240,
                exercises: [
                    LoggedExercise(
                        name: "Barbell Bench Press",
                        sets: [
                            LoggedSet(weight: 185, reps: 8, isCompleted: true),
                            LoggedSet(weight: 185, reps: 7, isCompleted: true),
                            LoggedSet(weight: 185, reps: 7, isCompleted: true),
                        ]
                    ),
                ]
            ),
            WorkoutSession(
                templateID: backBi.id,
                name: backBi.name,
                date: cal.date(byAdding: .day, value: -8, to: referenceDate) ?? referenceDate,
                durationSeconds: 3300,
                exercises: [
                    LoggedExercise(
                        name: "Barbell Bent-Over Row",
                        sets: [
                            LoggedSet(weight: 155, reps: 9, isCompleted: true),
                            LoggedSet(weight: 155, reps: 8, isCompleted: true),
                            LoggedSet(weight: 155, reps: 8, isCompleted: true),
                        ]
                    ),
                ]
            ),
        ]
    }
}
