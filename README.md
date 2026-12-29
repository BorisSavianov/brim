# Brim

A small iPhone app for tracking calories and protein by typing the numbers. Two tanks fill as you eat.

<p>
  <img src="docs/today.png" width="240" alt="Today: two tanks of liquid showing calories and protein">
  <img src="docs/log.png" width="240" alt="Logging: a large keypad and one-tap repeats of past foods">
  <img src="docs/trend.png" width="240" alt="Trend: seven days of calories and protein against their goals">
</p>

- Calories have a limit line, protein a goal line. The liquid moves, sloshes and tilts with the phone.
- Log with a keypad, or tap a past food to add it again.
- 7 and 30 day trend; tap a day to see or fix it.
- Small and medium Home Screen widgets.
- Dark from sunset to sunrise. No account, no network: the log stays on the phone.

## Build

You need Xcode 26 or later, iOS 26 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
brew install xcodegen
xcodegen generate
open Brim.xcodeproj
```

To run it on your own phone:

1. Create `Signing.xcconfig` containing `DEVELOPMENT_TEAM = YOURTEAMID`.
2. Replace `com.bsavyanov.brim` in `project.yml` and `Shared/Store.swift` with your own identifier (it also names the app group).

Sunset and sunrise are computed for Sofia; change `Sun.sofia` in `BrimCore/Sources/BrimCore/Sun.swift`.

## Test

```bash
cd BrimCore && swift test
```

The design notes are in [DESIGN.md](DESIGN.md).

## License

[MIT](LICENSE)
