# App Review notes: RunCheck

Paste the text below into App Store Connect → App Review Information → Notes (plain text, under 4,000 characters).

## 1.3.0

```
1. WALKTHROUGH
No screen recording is attached to this update; we can provide one on request. From launch, the main flow is: the Apple Health permission sheet, the first-launch tab picker (Steps selected by default), Summary (Daily, Week and Month rings and totals), swiping left and right between days, a Running or Steps tab with its goal ring and the "by this point" comparison chart, a session's detail, and You (Tabs, Goals, Appearance, Units, Apple Health status, Check for Updates, Privacy Policy, Support). Steps are in section 3. RunCheck has no accounts, no user-generated content and no paid content.

2. PURPOSE AND TARGET AUDIENCE
RunCheck is a stats app for people who walk, jog or run and want a simple, private view of that activity. It reads the data their iPhone and Apple Watch already save to Apple Health, sorts movement into walk, jog and run sessions by speed, and shows daily, weekly and monthly totals against goals they set. There is no account or subscription, and it works offline.

3. SETUP AND MAIN FEATURES
No login is needed. RunCheck shows data that already exists in Apple Health, so please test on an iPhone that has some step history (any iPhone carried for a day, or one paired with an Apple Watch). With an empty Health history the screens show zeros.
a) Launch, tap Continue, then Turn On All and Allow on the Health sheet.
b) On the tab picker, keep Steps on (optionally add Running), then Continue.
c) Summary: switch Daily, Week and Month. Swipe the stats left or right to move between days or weeks.
d) Steps or Running tab: the goal ring, "By each day", and the comparison chart against the 7 days (or 4 weeks) before.
e) You: Tabs, Goals (daily, weekly, monthly), Appearance, Units, About.
f) Optional: long-press the Home Screen, Add Widget, RunCheck. Edit the widget to pick Daily / Weekly / Monthly and which modes to show. Small shows the period title and rings; medium shows rings and counts; large weekly/monthly shows a Now vs Avg graph.

New in 1.3.0: richer Home Screen widgets — period (Daily/Weekly/Monthly), per-mode toggles, small rings-only layout with Today/This Week/This Month, medium compact layout, and a Now vs Avg comparison graph on the large weekly/monthly widget.

4. EXTERNAL SERVICES
None, apart from one request: about once a day RunCheck asks Apple's App Store lookup service (itunes.apple.com/lookup) for its latest version number, sending only the app ID and a country code, so it can offer an update. There are no third-party SDKs, analytics, advertising, authentication, payment or AI services. Everything runs on the device using Apple frameworks (HealthKit, SwiftUI, Swift Charts, WidgetKit).

5. REGIONAL DIFFERENCES
None. The app works the same in every region where it is available.

6. REGULATED INDUSTRY / THIRD-PARTY MATERIAL
Not applicable. RunCheck shows activity statistics only; it is not a medical device and gives no medical advice. It contains no third-party content.

Permissions: Apple Health, read only (steps, walking and running distance, walking and running speed, active energy, exercise minutes, workouts) to calculate the stats. RunCheck never writes to Apple Health; the update usage string is present only because HealthKit requires it, and it says so. HealthKit background delivery only refreshes step totals. Health data never leaves the device, is not stored in iCloud and is not used for advertising. The App Group (group.com.mujassir.runcheck) only shares an on-device progress snapshot with the widget. RunCheck does not use location, motion, camera, microphone, contacts or notifications.
Privacy policy: https://mujassir.com/runcheck/privacy
Support: https://mujassir.com/runcheck/support
```

## 1.2.0 (previous)

```
1. WALKTHROUGH
No screen recording is attached to this update; we can provide one on request. From launch, the main flow is: the Apple Health permission sheet, the first-launch tab picker (Steps selected by default), Summary (Daily, Week and Month rings and totals), swiping left and right between days, a Running or Steps tab with its goal ring and the "by this point" comparison chart, a session's detail, and You (Tabs, Goals, Appearance, Units, Apple Health status, Check for Updates, Privacy Policy, Support). Steps are in section 3. RunCheck has no accounts, no user-generated content and no paid content.

2. PURPOSE AND TARGET AUDIENCE
RunCheck is a stats app for people who walk, jog or run and want a simple, private view of that activity. It reads the data their iPhone and Apple Watch already save to Apple Health, sorts movement into walk, jog and run sessions by speed, and shows daily, weekly and monthly totals against goals they set. There is no account or subscription, and it works offline.

3. SETUP AND MAIN FEATURES
No login is needed. RunCheck shows data that already exists in Apple Health, so please test on an iPhone that has some step history (any iPhone carried for a day, or one paired with an Apple Watch). With an empty Health history the screens show zeros.
a) Launch, tap Continue, then Turn On All and Allow on the Health sheet.
b) On the tab picker, keep Steps on (optionally add Running), then Continue.
c) Summary: switch Daily, Week and Month. Swipe the stats left or right to move between days or weeks.
d) Steps or Running tab: the goal ring, "By each day", and the comparison chart against the 7 days (or 4 weeks) before.
e) You: Tabs, Goals (daily, weekly, monthly), Appearance, Units, About.
f) Optional: long-press the Home Screen, Add Widget, RunCheck.

New in 1.2.0: first-launch tab picker (Steps by default), Home Screen widgets, a one-time goal celebration per day/week/month, the comparison chart, swiping between days and weeks, and jogs or runs under 500 m counted as Walk.

4. EXTERNAL SERVICES
None, apart from one request: about once a day RunCheck asks Apple's App Store lookup service (itunes.apple.com/lookup) for its latest version number, sending only the app ID and a country code, so it can offer an update. There are no third-party SDKs, analytics, advertising, authentication, payment or AI services. Everything runs on the device using Apple frameworks (HealthKit, SwiftUI, Swift Charts, WidgetKit).

5. REGIONAL DIFFERENCES
None. The app works the same in every region where it is available.

6. REGULATED INDUSTRY / THIRD-PARTY MATERIAL
Not applicable. RunCheck shows activity statistics only; it is not a medical device and gives no medical advice. It contains no third-party content.

Permissions: Apple Health, read only (steps, walking and running distance, walking and running speed, active energy, exercise minutes, workouts) to calculate the stats. RunCheck never writes to Apple Health; the update usage string is present only because HealthKit requires it, and it says so. HealthKit background delivery only refreshes step totals. Health data never leaves the device, is not stored in iCloud and is not used for advertising. The App Group (group.com.mujassir.runcheck) only shares an on-device progress snapshot with the widget. RunCheck does not use location, motion, camera, microphone, contacts or notifications.
Privacy policy: https://mujassir.com/runcheck/privacy
Support: https://mujassir.com/runcheck/support
```
