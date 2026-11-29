# App Review readiness: RunCheck 1.2.0 (build 4)

Checked against the App Review Guidelines, the code and the App Store Connect record (app ID 6838771772). What's entered there is in `metadata.md`.

## Lessons from earlier reviews

- **Unreachable features still count.** GPS workout code stays excluded from the 1.x target in `project.yml`.
- **HealthKit needs both purpose strings.** Read + update strings remain; the update string says RunCheck doesn't write.
- **Privacy "collected data" means off-device.** Still empty; App Privacy stays **Data Not Collected**. App Group is on-device only.
- **New version does not inherit the screen recording attachment.** Record and attach again for 1.2.0.

## Checklist

| Area | Guideline | Status |
|---|---|---|
| Version bump | — | **Done in repo.** `project.yml` → MARKETING_VERSION 1.2.0, CURRENT_PROJECT_VERSION 4. |
| Archive + upload | — | **Uploaded.** Archive `RunCheck-1.2.0.xcarchive`; IPA uploaded to App Store Connect (processing → TestFlight). Build **1.2.0 (4)**. |
| ASC version 1.2.0 | — | **To do (you).** Create version; attach build 4 once processing finishes. |
| What's New / promo / description / notes | 2.3, 2.1 | Copy ready in `metadata.md` and `review-notes.md`. |
| **ASC URLs (three fields)** | 1.5, 5.1.1 | **Set manually:** Marketing `https://mujassir.com/runcheck`; Privacy `https://mujassir.com/runcheck/privacy`; Support `https://mujassir.com/runcheck/support`. Confirm Support page returns 200 before submit. |
| Screen recording attachment | 2.1 | **To do (you).** Attachments do not carry over. |
| Permissions match features | 2.5.4, 5.1.1 | OK. HealthKit read only; LocationService still excluded. Widget uses App Group snapshot only. |
| Privacy manifest | ITMS-91053 | OK. UserDefaults CA92.1; no collected data; tracking false. |
| Export compliance | — | OK. `ITSAppUsesNonExemptEncryption = NO`. |
| Screenshots | 2.3.3 | **Upload from** `/Users/mujassir/Downloads/Runcheck_Screenshots` (1206×2622), matching mujassir.com/runcheck. |
| Submit for Review | — | After build, recording, screenshots, and URLs are set. |

## Screen recording: what to record

On a physical iPhone with build 4 from TestFlight:

1. Start Screen Recording from Control Center, then go to the Home Screen.
2. Open RunCheck (delete/reinstall from TestFlight first for onboarding + mode picker).
3. Allow Health; on the mode picker leave Steps on (or add Running); Continue.
4. Show Summary rings; open Steps (or Running) and show a goal celebration if a target is already met.
5. You → Tabs / Goals / About (Privacy + Support).
6. Optional: add the RunCheck Home Screen widget.
7. Stop, AirDrop to the Mac, rename to a lowercase `.mp4`, drag onto **App Review Information → Attachment**.
