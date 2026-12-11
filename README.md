# SpeakBetter

Your personal British English and communication coach for iPhone.

This first version is the foundation: the five tabs (Today, Practice, Learn, My
English, Progress), the colours and styles from the plan, on-device storage, and
push-to-talk speaking practice with British English transcription. Everything
stays on your iPhone. There is no account, no server and nothing to pay for.

## What works today

* **Practice**: choose a scenario, press and hold the microphone, speak, let go.
  You get the transcript exactly as recognised, your length, word count, pace,
  fillers and long pauses, and you can replay your recording.
* **Today**: your next suggested scenario and a daily plan based on your time.
* **Progress**: every attempt you've saved, newest first. Swipe left to delete.
* **My English**: example natural British phrases. Your own corrections come later.
* **Learn**: LearnEnglish (British Council) lessons by level and skill, opened in an in-app browser and marked done by hand, then follow-up questions with a grammar check. Past C1 it moves on to authentic BBC and Guardian material and C1 to C2 challenges (nuance, idioms, register, debate).

If something isn't available (no microphone permission, the British English
speech model isn't downloaded yet, an older iPhone), the app says so in plain
words and still saves your recording. It never makes up a number.

---

## Build and run it on your Mac

You need a Mac, Xcode, and a free Apple ID. No paid developer account.

### 1. Install Xcode

Which Xcode you can use depends on your Mac's macOS version
(Apple menu  → About This Mac).

| Your macOS | Install | iPhone Duo |
| --- | --- | --- |
| Tahoe 26.2 to 26.5 | **Xcode 26.6** | The app's layout adapts to the Duo's big screen, but there is no Duo simulator, and installing onto a phone running iOS 27 may not work. |
| Tahoe 26.6 or later | **Xcode 27.1 or later** (27.2 is current) | Full Duo support: iOS 27.1 SDK and, once Apple adds it, the Duo simulator. |

Get Xcode from the Mac App Store. It's large, so allow time for the download.
Open it once and let it install the extra components it asks for, including the
**iOS** platform.

You don't need to change anything in the project to move from Xcode 26 to 27
later: open the same project in the newer Xcode.

### 2. Get the code

Easiest: in Xcode choose **Integrate → Clone…**, sign in to GitHub when asked,
and pick `harshitadavuluri27/englishassistant-`.

Or on the GitHub page press **Code → Download ZIP**, then double-click the ZIP.

### 3. Open the project

Double-click **`SpeakBetter.xcodeproj`**. Xcode loads the `SpeakBetterKit`
package automatically (watch the progress in the top bar).

### 4. Sign in with your Apple ID (one time)

1. **Xcode → Settings → Apple Accounts**, press **+**, add your Apple ID.
2. In the left sidebar click the blue **SpeakBetter** project, then the
   **SpeakBetter** target, then the **Signing & Capabilities** tab.
3. Set **Team** to *Your Name (Personal Team)*.

The bundle identifier includes your team ID automatically, so it's unique to you.

### 5a. Run it in the simulator

1. At the top of the Xcode window, pick an iPhone simulator (for example
   *iPhone 17 Pro*).
2. Press **▶ Run** (or ⌘R).

The simulator uses your Mac's microphone. Transcription may not be available in
the simulator; the app will tell you and still save the recording.

**Demo mode** shows the full flow with a sample transcript and no microphone:
**Product → Scheme → Edit Scheme… → Run → Arguments**, add
`-SpeakBetterDemo YES` under *Arguments Passed On Launch*. Untick it to go back
to real recording.

### 5b. Run it on your iPhone

1. Connect your iPhone with a cable and unlock it. Tap **Trust** if asked.
2. On the iPhone: **Settings → Privacy & Security → Developer Mode**, turn it on
   and restart when asked.
3. In Xcode, pick your iPhone at the top of the window and press **▶ Run**.
4. The first time, the iPhone may block the app. Go to **Settings → General →
   VPN & Device Management**, tap your Apple ID and tap **Trust**.
5. In the app, open **Practice**, pick a scenario, and if a banner offers it, tap
   **Download British English** (free, one time, stays on the phone).

With a free Apple ID the app stops opening after **7 days**. Connect the phone and
press **▶ Run** again to renew it. Your saved practice is kept.

### Run the tests

In Xcode press **⌘U** (Product → Test). Or in Terminal:

```sh
cd Packages/SpeakBetterKit
swift test
```

---

## For developers

* Architecture and decisions: [`docs/architecture.md`](docs/architecture.md).
* Which test checks which requirement: [`docs/test-plan.md`](docs/test-plan.md).
* Minimum iOS: 26.0. Swift 6. MVVM with SwiftUI and Observation, SOLID throughout (see the architecture doc). No third-party dependencies.
* The Xcode project is generated from `project.yml` with
  [XcodeGen](https://github.com/yonaskolb/XcodeGen) and committed, so you only need
  XcodeGen if you change `project.yml`: `brew install xcodegen && xcodegen`.
* CI (GitHub Actions, macOS) runs the package tests and builds the app for the
  simulator on every push.

```
App/                      @main app and composition root
Packages/SpeakBetterKit/
  Sources/Domain          entities, contracts, state machine, metrics, rules (Foundation only)
  Sources/DesignSystem    tokens and shared components
  Sources/Features        view models (ViewModels/) and SwiftUI views (Views/): MVVM
  Sources/Infrastructure  AVFoundation, Speech and SwiftData adapters
  Tests/                  Swift Testing unit tests
project.yml               XcodeGen spec
```
