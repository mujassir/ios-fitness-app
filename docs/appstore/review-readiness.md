# App Review readiness: RunCheck 1.2.0 (build 21)

Checked on 29 November 2026 against the App Review Guidelines and the code on `develop` (9e92869 plus the privacy manifest fix below). App ID 6838771772. What's entered in App Store Connect is in `metadata.md`; the notes to paste are in `review-notes.md`.

## Lessons from earlier reviews

- **Unreachable features still count.** GPS workout code (Move, Log, LocationService, PedometerService) stays excluded from the target in `project.yml`, so the app doesn't ask for location or motion.
- **HealthKit needs both purpose strings.** Read and update strings stay; the update string says RunCheck doesn't write. The app requests read types only (`toShare: []`).
- **Privacy "collected data" means off-device.** Still empty; App Privacy stays **Data Not Collected**. The App Group is on-device only.
- **A new version doesn't inherit the screen recording.** Record and attach again for 1.2.0.
- **What's New is customer-facing.** A note about screenshot sizes had slipped into the 1.2.0 What's New text; removed.

## Checklist

| Area | Guideline | Status |
|---|---|---|
| Build | — | **Uploaded.** 1.2.0 (20) from `develop`, Release, includes the widget. Build 21 needed only to ship the privacy manifest fix below. |
| Permissions match features | 2.5.4, 5.1.1 | OK. HealthKit read only. No location, motion, camera or notifications; the GPS code is excluded from the target. |
| Network and third-party code | 5.1.1, 5.1.2 | OK. Only `UpdateChecker` (iTunes lookup: app ID and country). No SDKs. |
| Privacy manifest | ITMS-91053 | **Fixed (not yet in a build).** App now declares UserDefaults reasons CA92.1 and 1C8F.1 (App Group); the widget got its own `RunCheckWidgets/PrivacyInfo.xcprivacy` (1C8F.1). Build 20 was accepted without it. |
| Accounts, purchases, user content | 5.1.1(v), 3.1.1, 1.2 | Not applicable. None. |
| Export compliance | — | OK. `ITSAppUsesNonExemptEncryption = NO`. |
| Debug-only code | 2.1 | OK. `DebugFlags` returns false in Release, so celebrations are current-period, once per period. |
| Health claims | 1.4.1 | OK. Description and notes say it isn't a medical device. |
| Support, privacy, marketing URLs | 1.5, 5.1.1 | OK. All three return HTTP 200 (`mujassir.com/runcheck`, `/privacy`, `/support`). |
| Review notes | 2.1 | **Done.** Rewritten in Apple's six-part format (3,552 characters) in `review-notes.md`. |
| What's New, description | 2.3 | **Fixed.** Removed the internal screenshot note; added the comparison chart and swiping; "Today" → "Daily". |
| Version 1.2.0 in App Store Connect | — | **Done.** Created (Prepare for Submission) with build 20 attached. Release: automatically after approval. |
| URLs | 1.5, 5.1.1 | **Fixed.** Support `https://mujassir.com/runcheck/support` and Marketing `https://mujassir.com/runcheck/` saved on 1.2.0; Privacy Policy `https://mujassir.com/runcheck/privacy` saved on App Privacy (was the old github.io page; goes live with 1.2.0). |
| Content Rights, age rating | — | OK. "Does not contain third-party content"; 4+. |
| App Privacy | 5.1 | OK. Published, Data Not Collected. |
| Sign-in required | 2.1 | OK. Off on 1.2.0. |
| Text fields on 1.2.0 | 2.1, 2.3 | **Done.** Promotional text (shortened to 166 of 170), description, What's New and review notes saved from `metadata.md` and `review-notes.md`; keywords unchanged. |
| Screenshots | 2.3.3 | OK as is. 5 screenshots carried over from 1.1.0 (5 of 10). Optional: replace them with the newer ones in `/Users/mujassir/Downloads/Runcheck_Screenshots` (1206 × 2622). |
| Screen recording | 2.1 | **Skipped for 1.2.0** (your choice). Notes section 1 now says none is attached and one can be provided on request. If Apple replies with 2.1 Information Needed, record it using the list below and reply with it. |
| TestFlight pass | 2.1 | **To do (you).** Install build 20 (or 21) from TestFlight on your iPhone and run the flow once. |
| Submit for Review | — | **Submitted** 29 November 2026, 5:45 PM. Status: Waiting for Review (Apple says up to 48 hours). Releases automatically after approval. |

## Screen recording: what to record

On your iPhone with the TestFlight build:

1. Delete RunCheck, then reinstall it from TestFlight, so onboarding and the tab picker show.
2. Start Screen Recording from Control Center, then go to the Home Screen.
3. Open RunCheck. Tap Continue, then Turn On All and Allow on the Health sheet.
4. On the tab picker keep Steps on, add Running, then Continue.
5. Summary: tap Week, then Month, then back to Daily. Swipe the stats right and left to change day.
6. Open Steps: scroll to the comparison chart. Open Running: tap a session to show its detail, then go back.
7. You: scroll through Tabs, Goals, Appearance, Units, Apple Health and About; tap Privacy Policy, then come back.
8. Go Home, long-press, Add Widget, RunCheck, add the small widget.
9. Stop the recording, AirDrop it to the Mac, rename it with a lowercase `.mp4` extension, and drag it onto **App Review Information → Attachment**.

## Optional

- Upload build 21 with the privacy manifest fix before submitting, so the declared reasons match the App Group use.
- Replace one screenshot with the new comparison chart.
