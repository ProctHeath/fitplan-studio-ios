## Goal
- Rewrite FitPlan Studio (Flutter fitness app) as a native SwiftUI iOS app with Apple liquid glass design

## Constraints & Preferences
- Full SwiftUI rewrite, no Flutter code for iOS
- French-language UI, dark theme with neon accents + liquid glass material (`ultraThinMaterial`)
- Flutter original project at `~/Downloads/fitplan_studio_2` (unused for iOS)
- iOS 18+, iPhone 15 Pro

## Progress
### Done
- Xcode project created manually with 22+ Swift source files
- All models + DataStore (UserDefaults persistence)
- DemoData, ExerciseAdvice, FrenchFoods migrated from Flutter
- DesignSystem: `ultraThinMaterial` glass cards, `AnimatedOrbs` (~15fps), neon colors, custom components
- All screens implemented matching Flutter layout with liquid glass:
  - **HomeView** — header with streak badge, hero stats (3 columns + net), weekly progress + chart (7 bars), quick actions row, recent sessions
  - **ProgramsView** — recommended card, gradient header per program, info chips, progress bar, exercise suggestions
  - **WorkoutDetailView** — gradient header 200px, progress circle + bar, exercise card with checkbox/timer, glass finish button, suggestions
  - **NutritionView** — calorie ring + circle progress, macros (P/G/L), horizontal suggestion cards, expandable meal cards (déj/dîner/collation)
  - **StatsView** — global grid 2×2, weekly/monthly tabs, bar + mini line chart, summary, session history
  - **OnboardingView** — 6-step wizard (glass steps)
  - **SettingsView** — profile, weekly goal slider, reset/clear (glass buttons)
- **TimerStartView** — Flutter replica: set indicators, ring 220×220, info boxes, rest mode (orange countdown + progress bar), finished state (green checkmark)
- **Performance** — orbs at ~15fps via Timer + .drawingGroup(), .compositingGroup() on glass, LazyVStack everywhere
- **Builds & runs** on iPhone 15 Pro simulator
- **App icon** — Default variant from Icon Composer, all sizes in Assets.xcassets/AppIcon.appiconset. Dark variant also generated but not yet configured for appearance switching.
- **Fixed:** Added `PBXResourcesBuildPhase` to `project.pbxproj` — asset catalog (actool) was never being compiled, causing no icon to appear.
- **Fixed:** Moved project from `~/Documents/` to `~/software/` to avoid iCloud/FileProvider xattr codesign issues.
- **Generated:** Cutout PNGs from ChatGPT icon elements → `~/Desktop/icon_elements_cutout/`

### In Progress
- (none)

### Known Issues
- App icon `appearances` key for light/dark mode not supported by Xcode 26.5 actool — `"unassigned children"` warning. Dark icon files exist but need correct format.

## Key Decisions
- `.ultraThinMaterial` for all cards instead of Flutter-style solid gradient cards
- Buttons use glass background + gradient text/icons instead of solid gradient fills
- Program uses computed `program` lookup from `dataStore` by `programId` to reflect live state
- Project bundle: `fitplan.studio.ios` (may need unique ID for device install)
- Source icons from `~/Documents/fir-tplan logo/FitPlanStudio Exports/` (Default=light, Dark=dark)

## Critical Context
- Project path: `~/software/fitplan_studio_ios`
- Xcode config: Debug, iOS 26.0, iPhone 15 Pro simulator (UDID: FD4FEB7F-6964-4D43-9543-FC014421F795)
- No external dependencies — pure SwiftUI
- Signing: manual via Apple ID for device install
- Image gen script: `~/software/generate_icon.py`

## Relevant Files
- `~/software/fitplan_studio_ios/FitPlanStudio.xcodeproj/project.pbxproj`
- `FitPlanStudio/DesignSystem.swift` — theme, orbs, glass modifier, buttons
- `FitPlanStudio/Components.swift` — MiniChip, InfoChip, HeaderChip, ScreenHeader, NeonProgressBar
- `FitPlanStudio/DataStore.swift` — all persistence and business logic
- `FitPlanStudio/HomeView.swift` — accueil with all cards
- `FitPlanStudio/ProgramsView.swift` — program list + cards
- `FitPlanStudio/WorkoutDetailView.swift` — workout detail + timer + exercise cards
- `FitPlanStudio/NutritionView.swift` — meals + macros + calorie ring
- `FitPlanStudio/StatsView.swift` — charts + stats grid
- `FitPlanStudio/OnboardingView.swift` — 6-step wizard
- `FitPlanStudio/SettingsView.swift` — settings
- `FitPlanStudio/Models/*.swift` — 8 model files
- `FitPlanStudio/Data/*.swift` — DemoData, ExerciseAdvice, FrenchFoods
- `FitPlanStudio/Assets.xcassets/AppIcon.appiconset/` — app icon (all sizes from Icon Composer)
