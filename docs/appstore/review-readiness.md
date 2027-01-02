# App Review readiness: RunCheck

## 1.6.2 (build 26)

Checked on 1 January 2027 against the App Review Guidelines, App Store Connect and the code. **Submitted for review on 1 January 2027, 6:00 PM (Asia/Riyadh): Waiting for Review.** 1.6.1 is live.

| Area | Guideline | Status |
|---|---|---|
| Version and build | — | **Done.** 1.6.2 created, build 26 attached. Automatic release, all users at once, keep existing rating. |
| What's New, English and Arabic | 2.3 | **Done.** |
| English description | 2.3 | **Fixed.** You → Tabs is now Settings → Tabs. Removed "Minimum session length and how short breaks are joined": the app has no such setting. |
| Review notes | 2.1 | **Done.** 3,377 characters (`review-notes.md`). No recording attached. |
| Screenshots | 2.3.3 | **Fixed.** Removed English 8 to 10 and Arabic 9, which showed the old You screen; they stay in the Asset Library. 7 English and 9 Arabic are left. **Next version:** add new Settings screenshots, and replace the last Arabic one (the 1.4.0 What's New sheet). |
| App Privacy, Content Rights | 5.1 | OK. Data Not Collected, published. No third-party content. |
| Permissions, privacy manifests, export compliance | 5.1.1 | OK. Health read only; manifests in the app and the widget; no non-exempt encryption. |
| Marketing, support and privacy URLs | 1.5 | OK. All return 200. |
| Unit tests | — | 170 passed. |
| Look through the app on a device | 2.1 | **Not done.** Installed on an iPhone 17 Pro, not opened by the agent. |

## 1.4.1 (build 2)

**Submitted for review on 7 December 2026** (issue #29): Waiting for Review. 1.4.0 (1) was released on 6 December, so nothing else was in review. Version 1.4.1 created with build 2; English and Arabic What's New pasted (`metadata.md`, `metadata-ar.md`); review notes for 1.4.1 (3,480 characters, `review-notes.md`) explain why the app reads sleep and that the Sleep tab is off by default. App Privacy unchanged: sleep is Health data, read on device and not collected. Screenshots unchanged (no Sleep screenshot). Not done before submission: expiring 1.4.1 (1) in TestFlight, the device spot-check in English and Arabic, and the Saudi/Hijri check for sleep nights.

## 1.4.0 (build 1)

Checked on 6 December 2026 (Asia/Riyadh) against the App Review Guidelines, the App Store Connect record and the code on `develop`. App ID 6838771772. English copy: `metadata.md`. Arabic listing: `metadata-ar.md`. Notes: `review-notes.md`. GitHub: issue #27 / task MA-40.

**Submitted for review on 6 December 2026** (1.4.0, build 1): Waiting for Review. 1.3.0 (3) is live and nothing else was in review. Version 1.4.0 created with build 1; English What's New and the 1.4.0 review notes (3,048 characters) pasted; **Arabic (ar-SA)** added with name, subtitle, What's New, promotional text, description, keywords (96 / 100 bytes) and URLs from `metadata-ar.md`, plus 10 Arabic iPhone screenshots (`01-summary-daily` … `10-whats-new`, 1206 × 2622). Automatic release, all users at once, keep existing rating. Not done before submission: the TestFlight spot-check in English and Arabic, and the Saudi/Hijri date check.

Note: `Views/Move/**` and `Views/Log/**` are excluded, but `Services/WorkoutSessionManager.swift` and `Services/LocationService.swift` are still compiled (CLLocationManager, no location purpose string). They are unreachable, as in the approved 1.3.0; exclude them too before any build that could reach them.

## Lessons from earlier reviews

- **Unreachable features still count.** GPS workout code stays excluded from the target in `project.yml`.
- **HealthKit needs both purpose strings.** Read and update strings stay; the app requests read types only (`toShare: []`).
- **Privacy "collected data" means off-device.** Still empty; App Privacy stays **Data Not Collected**.
- **Custom review prompts break 5.6.1.** System `AppStore.requestReview` only.
- **What's New is customer-facing.** Keep internal checklist notes out of the store text.
- **Only one version in the review queue.** 1.3.0 is Ready for Distribution / live — 1.4.0 is clear to create.

## Checklist

| Area | Guideline | Status |
|---|---|---|
| Code on `develop` / `main` | — | **Done (agent).** Remaining 1.4.0 sources, string catalogs, docs committed and pushed; `develop` merged to `main`. |
| Build | — | **On App Store Connect.** Re-upload of 1.4.0 (1) rejected as duplicate (`bundle version must be higher than … ‘1’`), so build **1** is already present. Confirm it finished processing in TestFlight before attaching. Project stays at MARKETING_VERSION 1.4.0 / CURRENT_PROJECT_VERSION 1. |
| Version in App Store Connect | — | **To do (you).** Create **1.4.0**, attach build **1**. 1.3.0 is live — queue is clear. |
| English What's New | 2.3 | **Ready to paste** from `metadata.md` → Version 1.4.0. |
| Arabic localization | 2.3 | **Ready to paste** from `metadata-ar.md` (name, subtitle, What's New, promo, description, keywords). Add **Arabic** localization in ASC. |
| Arabic screenshots | 2.3.3 | **Optional (you).** Accept English fallback for now, or capture with device language العربية / region Saudi Arabia. |
| Review notes | 2.1 | **Ready to paste** (`review-notes.md` 1.4.0, 3,048 characters). |
| Permissions match features | 2.5.4, 5.1.1 | OK. HealthKit read only; no location/motion strings needed. |
| Network and third-party code | 5.1.1, 5.1.2 | OK. Only `UpdateChecker` (iTunes lookup). |
| Privacy manifest | ITMS-91053 | OK. App CA92.1 + 1C8F.1; widget 1C8F.1. |
| Accounts, purchases, UGC | 5.1.1(v), 3.1.1, 1.2 | N/A. StoreKit only for system review prompt. |
| Export compliance | — | OK. `ITSAppUsesNonExemptEncryption = NO`. |
| Health claims | 1.4.1 | OK. Notes/description say not a medical device. |
| Support / privacy / marketing URLs | 1.5, 5.1.1 | OK. All return HTTP 200 (checked 6 December 2026). |
| App Privacy, Content Rights, age | 5.1 | OK / carry over. Published Data Not Collected; no third-party content; 4+. |
| Sign-in required | 2.1 | OK. Off. |
| Unit tests | — | **52 passed** (6 December 2026). |
| TestFlight EN/AR spot-check | 2.1 | **Partial (agent) / confirm (you).** Debug build installed on Apple iPhone XVII; launch blocked (device locked). Full EN/AR TestFlight pass + Language / Goals / widgets still on you. |
| Hijri / Saudi region dates | 2.1 | **Code note.** Stats week/month ranges use Gregorian Sunday-start (`StatsPeriod.sundayCalendar`) so Health ranges stay stable; display formatting follows locale. Spot-check on device with Region = Saudi Arabia / Hijri calendar. |
| Screen recording | 2.1 | Not attached; notes say available on request. |
| Submit for Review | — | **Ready once ASC version + build + paste are done.** Do not submit if any other version enters Waiting/In Review first. |
| After approval | — | Tag `v1.4.0` + GitHub release (issue #27). Skip until approved. |

## Screen recording: what to record

1. Delete RunCheck, reinstall from TestFlight.
2. Start Screen Recording → open RunCheck → Health allow → tab picker (Steps).
3. Summary Daily / Week / Month; swipe days.
4. Steps tab: comparison chart. You → Goals (Suggest Higher Goals), Language, Advanced.
5. Switch iPhone language to Arabic, reopen, show RTL Summary briefly.
6. Optional: add/edit a widget.
7. Stop, rename `.mp4`, attach under App Review Information if Apple asks.

## Blocked on Mujassir (ASC UI / device)

1. Confirm **1.4.0 (1)** finished processing in TestFlight.
2. Create ASC version **1.4.0**, attach build **1**.
3. Add **Arabic** localization; paste `metadata-ar.md`.
4. Paste English What's New + review notes.
5. Arabic screenshots or accept English fallback.
6. Spot-check TestFlight EN + AR (Language row, Goals, widgets) and Saudi/Hijri date ranges.
7. **Add for Review → Submit for Review**.
