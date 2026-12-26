# Arete

Native iOS strength training, weekly meal planning, and auto-aggregated grocery list app built with `/gabe-ios` (SwiftUI, Swift Charts, EventKit, WidgetKit, 100% on-device).

## Features
- **Today:** Daily calorie & protein targets (with expandable carbs & fat), scheduled midday workout card (with optional Apple Calendar workout time sync), and checkable daily meals.
- **Train:** Pre-configured Mon–Thu split (**Mon:** Back & Biceps, **Tue:** Chest & Triceps, **Wed:** Shoulders & Arms, **Thu:** Legs & Abs, **Fri–Sun:** Rest), live workout logger with previous-session weight pre-fill, rest timer, and lift progression charts.
- **Meals:** 60-second Mon–Sun weekly planner + reusable meal library pre-loaded with Chicken / Ground Turkey × Sweet Potato / Potato × Broccoli / Peppers staples.
- **Shop:** Automatically aggregates ingredient totals across the planned week (e.g., `g → kg`), grouped by grocery aisle, plus custom extra items.

## Run in Xcode
1. Open `Arete.xcodeproj` in Xcode.
2. Select your **Personal Team** under **Signing & Capabilities** for both **Arete** and **AreteWidgets**.
3. Press **Cmd + R** to run on Simulator or your iPhone.
