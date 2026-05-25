# ScheduleAI — Frontend

Flutter Web frontend for **ScheduleAI**, a production scheduling system built for food manufacturing environments. Communicates with a FastAPI backend that uses Google OR-Tools CP-SAT for constraint-based scheduling.

---

## Tech Stack

| Layer | Technology |
|---|---|
| Framework | Flutter 3.x (Web target) |
| Language | Dart 3.x |
| HTTP | `package:http` |
| State | `setState` / `StatefulWidget` |
| Renderer | CanvasKit (default) |

---

## Features

### Planning Screen
- Create and manage production plans with date ranges and solve time limits
- Three views: **By Product**, **By Machine**, **Gantt chart**
- Gantt chart with hover tooltips showing full step details (product, order, allergen, position, lock status)
- Step filtering by type (Mix, Bake, Fry, Pack) and allergen group (A, B, None)
- Lock count badge showing active locks per plan

### Locking System (four modes)
| Lock type | Day | Machine | Time | Persists on replan |
|---|---|---|---|---|
| Step lock | Fixed | Fixed | Fixed | Yes |
| Product lock | Fixed | Fixed | Fixed | Yes |
| Date range lock | Fixed | Fixed | Fixed | Yes |
| Soft lock | Fixed | Fixed | Flexible | Yes |

Lock controls in the Gantt chart:
- Click any bar to open lock popup (Lock this step / Lock all steps / Soft lock / Unlock)
- Date range picker with Lock range / Unlock range buttons
- Locked bars show coloured borders: blue (step), amber (product), red (date), purple (soft)

### Product Attributes Shown
- **Allergen pill** — A, B, C, D, E, F or blank
- **Position pill** — ▲ FIRST or ▼ LAST (purple) for position-constrained products
- Lock badge with scope label

### Products Screen
- Tab 1: **Order Lines** — live order data with deadline colour coding (green/amber/yellow/red), overdue badge, quantity, priority
- Tab 2: **Master Products** — full product catalogue with add/edit dialog including position constraint setting

### Schedule Screen
- Shows approved plans only

### Settings Screen
- Machine management (active/inactive)
- Shift hour overrides per machine

---

## Project Structure

```
lib/
├── main.dart                          # App entry point, navigation
├── widgets.dart                       # Shared widgets (AllergenPill, PositionPill, LockBadge, etc.)
├── core/
│   ├── api.dart                       # All API calls to FastAPI backend
│   ├── models.dart                    # Data models (Plan, Assignment, Product, OrderLine, etc.)
│   └── theme.dart                     # AppColors, AppText, shared styles
└── screens/
    ├── planning/
    │   └── planning_screen.dart       # Main planning UI (Gantt, By Product, By Machine)
    ├── products/
    │   └── products_screen.dart       # Order lines and master products
    ├── schedule/
    │   └── schedule_screen.dart       # Approved plan view
    └── settings/
        └── settings_screen.dart       # Machine and shift settings
```

---

## Getting Started

### Prerequisites

- Flutter SDK 3.x ([install guide](https://docs.flutter.dev/get-started/install))
- Chrome browser (for web target)
- ScheduleAI backend running on `http://127.0.0.1:8000`

### Installation

```bash
git clone https://github.com/PrasaiNarayan/ScheduleAI-frontend.git
cd ScheduleAI-frontend
flutter pub get
```

### Running

```bash
flutter run -d chrome
```

> If you see font loading errors on startup (no internet), this is CanvasKit trying to download Roboto from Google Fonts. The app will still work — fonts fall back to system fonts. To avoid it, remove the Google Fonts preconnect link from `web/index.html`.

### Backend

The frontend expects the ScheduleAI FastAPI backend at `http://127.0.0.1:8000/api`.
Change the base URL in `lib/core/api.dart`:

```dart
static const _base = 'http://127.0.0.1:8000/api';
```

---

## Backend Repository

The backend (FastAPI + OR-Tools + SQL Server) is in a separate repository:
[ScheduleAI Backend](https://github.com/Narayanprasai) — link TBD

---

## Constraints Modelled (Backend)

The CP-SAT solver enforces these constraints — the frontend surfaces all of them:

1. Fixed step duration
2. Shift window per machine per day
3. No machine overlap
4. Sequential step ordering (Mix before Bake before Pack)
5. Cooling gaps (30min after Bake, 15min after Fry, 60min for Cold Desserts)
6. Allergen ordering — A before B before C on the same machine same day
7. Deadline — last step must finish before order line deadline
8. First-only products — must run before all normal products on assigned machine
9. Last-only products — must run after all normal products on assigned machine
10. Hard locks — exact time and machine preserved on replan
11. Soft locks — same day and machine, time flexible on replan

---


