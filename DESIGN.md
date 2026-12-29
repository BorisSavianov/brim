# Brim

An iPhone app to track calories and protein by typing the numbers.

## Design
- Today: two tanks of liquid. Calories has a limit line, protein a goal line. The number rides the surface. Entries list below.
- Log: the button grows into a sheet with a keypad, optional name, and one-tap repeats of past foods with undo.
- Trend: 7 or 30 days. The tanks shrink into the selected day's bars; tapping a day grows them back.
- Widget: small and medium; tap opens logging.
- Colours: "Daylight" (coral calories, blue-violet protein), dark from sunset to sunrise (computed for Sofia, no location permission). Manual override in settings.
- Motion: waves, slosh on add, liquid tilts with the phone, haptics. All off with Reduce Motion.

## How
Native SwiftUI + WidgetKit, iOS 26+. `BrimCore` package holds the logic (tested with `swift test`).
Data is one JSON file in the app group; only the app writes it. No account, no sync.
Goals are kept with their start date, so past days are judged by the goal in force then.

Rejected: React Native (the widget would still be Swift), web app (no widget).
