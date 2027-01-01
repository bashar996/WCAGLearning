# WCAG for Designers — iOS

Native SwiftUI app built from `project/WCAG for Designers iOS.dc.html` (the Claude Design handoff).
No third-party dependencies.

## Run it on your iPhone

You need a Mac with **Xcode 16 or newer** and an Apple ID.

1. Open `ios/WCAGforDesigners.xcodeproj` in Xcode.
2. Select the **WCAGforDesigners** target → **Signing & Capabilities**.
   - Tick **Automatically manage signing** (already on).
   - **Team:** choose your Apple ID. If it isn't listed, add it under Xcode → Settings → Accounts.
   - If Xcode says the bundle ID is taken, change `app.wcagfordesigners.ios` to something unique, such as `com.yourname.wcagfordesigners`.
3. Plug in your iPhone (or pair it over Wi-Fi), then pick it in the device menu at the top of the window.
4. On the iPhone, turn on **Developer Mode**: Settings → Privacy & Security → Developer Mode. The phone restarts.
5. Press **Run** (⌘R).
6. The first time, iOS blocks the app until you trust the developer: Settings → General → VPN & Device Management → your Apple ID → Trust.

With a free Apple ID, the app stops opening after 7 days; press Run again to reinstall it. A paid developer account removes that limit and lets you use TestFlight.

To try other sizes without a device, run it on a simulator: an iPhone Duo folded, open sideways and open upright, an iPhone in portrait and landscape, and an iPad. The Duo's side column needs Xcode 27.1 or newer.

## How the layout adapts

Navigation is Apple's own everywhere: a `TabView` with a `NavigationStack` in each tab. iOS decides where the bars go, and the app never draws its own.

| Where | Bars | Pages |
|---|---|---|
| Duo folded | Column at the side: clock, Back, the lesson's tick, tabs | One column |
| Duo open, sideways | Same column | Two-page spread, split at the fold |
| Duo open, upright | Back and the tick at the top, tabs at the bottom | One column |
| Regular iPhone, upright | Back and the tick at the top, tabs at the bottom | One column |
| Regular iPhone on its side, iPad | Apple's standard bars | Two-page spread from 700 pt of content |

The pages follow the width iOS leaves for content, not the window: a Duo keeps 84 pt at the side for the clock and bars, so a folded one has 382 pt and an open one held sideways 867 pt. In a spread each page scrolls on its own. A lesson is read on the first page, with the demo and quick check on the second.

## What's in it

- **Placement:** scope, then 6 questions, which place you on the knowledge × scope matrix. It sets lesson depth, path and practice task.
- **Today:** today's lesson poster, review due, the 86-dot WCAG map and your path.
- **Learn:** six paths, the Atlas (4 principles → 13 guidelines → 86 criteria) with level filters, the three levels and the law map.
- **Lessons:** all 86 WCAG 2.2 criteria, each with a full See it / Apply it / Lead it lesson and a quick check. 13 lessons have interactive demos: contrast slider (1.4.3), colour-blindness simulation (1.4.1), simulated taps on a target (2.5.8), parallax with a Reduce motion switch (2.3.3), a focus ring to tune (2.4.13), text to enlarge to 200% (1.4.4), a form error to fix (3.3.1), a reading order to hear (1.3.2), alt text to write for a photo (1.1.1), a muted film to caption (1.2.2), a card to move with a shaky drag (2.5.7), a code to carry between two apps (3.3.8) and a call to run by ear (4.1.2).
- **Cognitive track (optional):** the 23 criteria that touch attention, memory and reading, in three groups (Attention, Memory and load, Language and reading). Chosen at the start or later in You. On this track, Today's lesson, the path list and refresher reviews use only those 23, and each of those lessons shows its group and a “Who this helps” note based on the Benefits section of W3C's Understanding page. The Atlas, the map and the other practice modes stay as they are. Progress is shared between tracks.
- **Practice:** spaced review (1, 3, 7, 21, 60 days), Name it (8 scenarios), and a task for your scope.
- **You:** local profile, scope, appearance (Auto / Light / Dark), text size (100 / 115 / 130 %, on top of iOS Dynamic Type), Reduce motion, Hide particles, Mirror layout.
- **Account:** log in / sign up with Google, Apple, Microsoft, GitHub or email, plus a profile. **These are local only for now:** they create a profile stored on the phone and nothing is sent anywhere.

Progress, placement, settings and the profile are saved on the device in `UserDefaults`.

## Save a copy, bring it back

- **Save a copy** (You, under the counts) opens the system's save screen with the hand-over file described below. After a real save the button shows Saved and the count, until progress changes or the app is opened again.
- **Bring back** opens the system's file picker. The copy is checked (format, checksum, that it reads, both counts) before anything is stored. If there is progress here already, the app asks "Replace what's here?" with both counts. If anything is wrong, what was there stays.
- On a fresh install, the first screen offers **Bring back a copy**. It skips placement and opens You.

A copy holds everything that is saved, settings and profile included. This is separate from Quarto's one-time import (`HandOverImport.run`): it can be done as often as you like, and neither affects the other.

## Quarto

Design Accessibly also runs inside Quarto, an app that holds several apps on a shelf. Two things here serve that:

- **The package.** Everything except the app's entry point is the Swift package `DesignAccessiblyKit` (`Package.swift`), which this app uses too. A host makes one `DesignAccessiblySession` and shows a `DesignAccessiblyRootView`. Given `allApps`, the interface adds the All apps button to the navigation bar, after Back.
- **The hand-over.** When it opens and after each save, this app writes a copy of its progress to the App Group `group.app.slipbox.Slipbox`, in "Design Accessibly hand-over": the saved state, the track and, last, a manifest with the date, the counts and a checksum. Quarto opens `designaccessibly-old://hand-over`, which makes a fresh copy and shows "Your progress is copied." Quarto checks the copy, imports it once and never writes back. If the App Group can't be reached, the screen shares the same copy as a file.

This app only reads its own progress for the copy; it never changes or removes it. **Never delete the app to update it:** its progress is only on the phone, and in any copy you saved.

## Accessibility

- Text scales with iOS Dynamic Type (capped at Accessibility 3) and with the in-app text size.
- Posters are hidden from VoiceOver. So are the demo canvases, except the dots in 1.4.1, which are described. Map dots, tabs, chips and switches have labels, traits and values.
- Results that appear without a page change (answers, messages, the demos' verdicts) are announced through `Spoken.announce`.
- Right and wrong always carry a tick or a cross as well as color. A dot due for review is half filled.
- Animation stops when Reduce Motion is on in iOS or in the app.
- Supports portrait and landscape (WCAG 1.3.4).
- Tap targets are 44 pt, except the option chips in lessons (40 pt) and the map dots (24 pt), which meet 2.5.8.

## Project layout

```
content/                 lesson copy, shared by iOS, web and Electron
  wcag.json              principles, guidelines, the 86 criteria
  app.json               paths, practice scenarios, scope tasks, placement questions, laws
  lessons/<num>.json     one full lesson per criterion
  cognitive.json         the Cognitive track: groups, order, and the “Who this helps” notes
tools/gen-content.js     validates content/ and generates Library.swift
Package.swift            DesignAccessiblyKit: everything below except App/
Tests/                   the package's tests (the hand-over, bringing a copy back, font sizes, page layout)
Config/                  the app's Info.plist additions and entitlements
WCAGforDesigners.xcodeproj
WCAGforDesigners/
  App/          the app target: entry point, hand-over screen, Assets.xcassets (icon, accent colour)
  Kit/          what a host uses: session, root view, All apps button, hand-over and import
  Model/        Library.swift (generated, do not edit), Models.swift, AppStore.swift (state + persistence)
  Design/       Theme (colours, fonts), Components, Particles (poster and demo engine)
  Views/        Root (layout + tabs), Today, Learn, Criterion, Demos + NewDemos + MoreDemos, Practice, You, Copy (save and bring back), Account, Onboarding
  Resources/Fonts   Newsreader, Hanken Grotesk, JetBrains Mono (static instances, SIL OFL)
licenses/       font licences
```

The project uses Xcode 16's folder-synchronised groups: new files dropped into `WCAGforDesigners/App/` join the app, and files anywhere else in `WCAGforDesigners/` join the package.

### Editing lesson content

Edit the JSON in `content/`, then from the repository root:

```
node tools/gen-content.js           # validate and regenerate Library.swift
node tools/gen-content.js --check   # validate only, and list which path lessons are missing
```

To run the package's tests, open the folder (not the project) in Xcode and test the `DesignAccessiblyKit` scheme on an iPhone simulator.

The check rejects a lesson with missing fields, a quiz without exactly three options, or a criterion number that isn't in WCAG 2.2.

## Known gaps

- Sign-in is local; the platform buttons use letter monograms until the official logos are added.
- The app icon is a placeholder.
- "WCAG" is a W3C trademark. Check the name before you submit to the App Store.
