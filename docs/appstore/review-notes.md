# App Review notes: RunCheck

Paste the text below into App Store Connect → App Review Information → Notes (plain text, under 4,000 characters).

## 1.6.2 (build 26)

3,377 characters. Settings redesign, January 2027.

```
1. WALKTHROUGH
No recording attached; available on request. From launch: Health permission, first-launch tab picker (Steps by default), Summary (Daily/Week/Month), a Steps or Running tab with goal ring and chart, and Settings (Tabs, Goals, Highlights, Preferences, Apple Health, About). No accounts, UGC or paid content.

2. PURPOSE AND TARGET AUDIENCE
RunCheck is a private stats app for walkers, joggers and runners. It reads Apple Health on device, sorts movement by speed into walk, jog and run, and shows daily, weekly and monthly totals against goals, plus optional sleep stats. No account or subscription; works offline. English and Arabic (Saudi wording, RTL).

3. SETUP AND MAIN FEATURES
No login. Please test on an iPhone with some step history (or zeros if Health is empty).
a) Launch, Continue, Turn On All and Allow on the Health sheet.
b) Tab picker: keep Steps (optionally add Running), Continue.
c) Summary: Daily / Week / Month; swipe between days or weeks.
d) Settings > Tabs: turn on Race. Then Settings > Goals > Race: tap Riyadh Marathon under Find a race, or enter any race. Keep Training plan on, then Save.
e) Tap the race card at the top of Summary: stage, this week's progress, weekly plan, preparation guide, registration links.

NEW IN 1.6.2:
- The You tab is now called Settings, with its options regrouped on one screen.
- Tab bar: up to five tabs share the bar. With more, or with larger text, the other tabs scroll and Settings stays at the end.
- Darker green accent in light mode for easier reading.
- Settings > About has a Rate RunCheck link to the App Store review page, shown after the app has been used on 3 different days.
Unchanged from 1.6.1: the Race tab is optional and off by default. Race reminders are local notifications, off by default, and ask for permission only when turned on. On iPhones set to the Saudi Arabia region, Summary shows a Riyadh Marathon banner that can be closed.
No new Health data types.

4. EXTERNAL SERVICES
Only Apple services: a daily App Store lookup (itunes.apple.com/lookup, app ID and country only) and Apple's in-app App Store page when the user taps an app in More from Mujassir. Race links open the organiser's website in the browser; RunCheck sends it no data and takes no payment. No third-party SDKs, analytics, ads, auth, payments or AI.

5. REGIONAL DIFFERENCES
The race banner shows only in the race's region. Arabic is RTL with the iPhone's number and date formats. Otherwise the same everywhere offered.

6. REGULATED INDUSTRY / THIRD-PARTY MATERIAL
Not a medical device; no medical advice, and the race screen says so. The Riyadh Marathon is named only to identify the event. The app states it is not affiliated with the organiser and uses its own artwork, not the event's logo. The organiser's guides are linked, not copied.

Permissions: Apple Health read only (steps, walking/running distance and speed, walking step length, body weight, active energy, exercise minutes, workouts, sleep analysis). Never writes to Health; the update usage string is required by HealthKit and says so. Notifications optional. Health data stays on device, not in iCloud, not for ads. App Group group.com.mujassir.runcheck shares an on-device widget snapshot only. No location, motion, camera, mic or contacts.
Privacy: https://mujassir.com/runcheck/privacy
Support: https://mujassir.com/runcheck/support
```

## 1.6.1

3,343 characters. Race training, reminders and the Riyadh Marathon, December 2026.

```
1. WALKTHROUGH
No recording attached; available on request. From launch: Health permission, first-launch tab picker (Steps by default), Summary (Daily/Week/Month), a Steps or Running tab with goal ring and chart, and You (Tabs, Goals, Highlights, Body, Language, Advanced, Appearance, Units, About). No accounts, UGC or paid content.

2. PURPOSE AND TARGET AUDIENCE
RunCheck is a private stats app for walkers, joggers and runners. It reads Apple Health on device, sorts movement by speed into walk, jog and run, and shows daily, weekly and monthly totals against goals, plus optional sleep stats. No account or subscription; works offline. English and Arabic (Saudi wording, RTL).

3. SETUP AND MAIN FEATURES
No login. Please test on an iPhone with some step history (or zeros if Health is empty).
a) Launch, Continue, Turn On All and Allow on the Health sheet.
b) Tab picker: keep Steps (optionally add Running), Continue.
c) Summary: Daily / Week / Month; swipe between days or weeks.
d) You > Goals > Race: tap Riyadh Marathon under Find a race, or enter any race. Keep Training plan on, then Save.
e) Tap the race card at the top of Summary: stage, this week's progress, weekly plan, preparation guide, registration links.

NEW IN 1.6.1:
- Race training: a race goal with a countdown, weekly distance targets worked out on device from recent runs, a short preparation guide and estimated race times. General fitness guidance only.
- Race tab: optional, off by default (You > Tabs). Past races the user adds, with splits and tips worked out on device from Apple Health.
- Race reminders: local notifications, off by default. Permission is requested only when the user turns Reminders on. No push notifications.
- On iPhones set to the Saudi Arabia region, Summary shows a banner for the Riyadh Marathon (6 February 2027) that can be closed. In other regions it is listed in You > Goals > Race.
No new Health data types.

4. EXTERNAL SERVICES
Only Apple services: a daily App Store lookup (itunes.apple.com/lookup, app ID and country only) and Apple's in-app App Store page when the user taps an app in More from Mujassir. Race links open the organiser's website in the browser; RunCheck sends it no data and takes no payment. No third-party SDKs, analytics, ads, auth, payments or AI.

5. REGIONAL DIFFERENCES
The race banner shows only in the race's region. Arabic is RTL with the iPhone's number and date formats. Otherwise the same everywhere offered.

6. REGULATED INDUSTRY / THIRD-PARTY MATERIAL
Not a medical device; no medical advice, and the race screen says so. The Riyadh Marathon is named only to identify the event. The app states it is not affiliated with the organiser and uses its own artwork, not the event's logo. The organiser's guides are linked, not copied.

Permissions: Apple Health read only (steps, walking/running distance and speed, walking step length, body weight, active energy, exercise minutes, workouts, sleep analysis). Never writes to Health; the update usage string is required by HealthKit and says so. Notifications optional. Health data stays on device, not in iCloud, not for ads. App Group group.com.mujassir.runcheck shares an on-device widget snapshot only. No location, motion, camera, mic or contacts.
Privacy: https://mujassir.com/runcheck/privacy
Support: https://mujassir.com/runcheck/support
```

## 1.5.6 (build 1)

3,493 characters. More from Mujassir, December 2026.

```
1. WALKTHROUGH
No recording attached; available on request. From launch: Health permission, first-launch tab picker (Steps by default), Summary (Daily/Week/Month) with Step Streak and the optional Sleep tab, a Steps or Running tab with goal ring and "by this point" chart, You → Highlights (Personal bests, Year in Review), and You (Tabs, Goals, Body, Language, Advanced, Appearance, Units, About). No accounts, UGC or paid content.

2. PURPOSE AND TARGET AUDIENCE
RunCheck is a private stats app for walkers, joggers and runners. It reads Apple Health on device, sorts movement by speed into walk, jog and run, and shows daily, weekly and monthly totals against goals, plus optional sleep stats. No account or subscription; works offline. Localized in English and Arabic (Saudi wording, RTL).

3. SETUP AND MAIN FEATURES
No login. Please test on an iPhone with some step history (or zeros if Health is empty).
a) Launch → Continue → Turn On All and Allow on the Health sheet.
b) Tab picker: keep Steps (optionally add Running) → Continue.
c) Summary: Daily / Week / Month; swipe between days or weeks.
d) Steps or Running: goal ring, by-each-day, comparison chart.
e) You: Tabs (Sleep tab is optional, off by default); Goals; Body; Language; Advanced; Units; About.
f) Widgets: Add Widget → RunCheck; edit Daily/Weekly/Monthly, modes and Sleep.

NEW IN 1.5.6:
- You → About → More from Mujassir lists the developer's other two apps (Cassette, Offload). Tapping one shows Apple's in-app App Store page (StoreKit, SKStoreProductViewController); if it can't load, the App Store app opens instead. No tracking, no data shared, no payments in RunCheck.
No new Health data types and no new permissions.
Since 1.5.5 (all on device from Health): Personal bests and Year in Review (You → Highlights; Gregorian year, plus the Hijri year on a Hijri-calendar iPhone), Sleep tab → Sleep and activity, and You → About → What's New.

4. EXTERNAL SERVICES
Only Apple services: a daily App Store lookup (itunes.apple.com/lookup) for the latest version number (app ID and country only), and Apple's in-app App Store page (StoreKit), loaded only when the user taps an app in More from Mujassir. No third-party SDKs, analytics, ads, auth, payments or AI. Siri and Shortcuts answers, sleep need, personal bests and Year in Review are computed on device from Health.

5. REGIONAL DIFFERENCES
English and Arabic. Arabic is RTL with the iPhone's number/date formats. Stats week/month ranges stay Gregorian so they match Health history; streaks and sleep nights count local calendar days; Year in Review uses the Gregorian year, plus the Hijri year on a Hijri-calendar iPhone. Otherwise the same everywhere offered.

6. REGULATED INDUSTRY / THIRD-PARTY MATERIAL
Not applicable. Activity and sleep stats only; not a medical device; no medical advice; no third-party content.

Permissions: Apple Health read only (steps, walking/running distance and speed, walking step length, body weight, active energy, exercise minutes, workouts, sleep analysis). Step length and weight are read only to make distance and energy estimates match the user. Never writes to Health; the update usage string is required by HealthKit and says so. Health data stays on device, not in iCloud, not for ads. App Group group.com.mujassir.runcheck shares an on-device widget snapshot only. No location, motion, camera, mic, contacts or notifications.
Privacy: https://mujassir.com/runcheck/privacy
Support: https://mujassir.com/runcheck/support
```

## 1.5.5 (build 2)

3,994 characters. For issue #45 (#34, #35, #39), December 2026.

```
1. WALKTHROUGH
No recording attached; available on request. From launch: Health permission, first-launch tab picker (Steps by default), Summary (Daily/Week/Month) with Step Streak and the optional Sleep tab, a Steps or Running tab with goal ring and "by this point" chart, You → Highlights (Personal bests, Year in Review), and You (Tabs, Goals, Body, Language, Advanced, Appearance, Units, About). No accounts, UGC or paid content.

2. PURPOSE AND TARGET AUDIENCE
RunCheck is a private stats app for walkers, joggers and runners. It reads Apple Health on device, sorts movement by speed into walk, jog and run, and shows daily, weekly and monthly totals against goals, plus optional sleep stats. No account or subscription; works offline. Localized in English and Arabic (Saudi wording, RTL).

3. SETUP AND MAIN FEATURES
No login. Please test on an iPhone with some step history (or zeros if Health is empty).
a) Launch → Continue → Turn On All and Allow on the Health sheet.
b) Tab picker: keep Steps (optionally add Running) → Continue.
c) Summary: Daily / Week / Month; swipe between days or weeks.
d) Steps or Running: goal ring, by-each-day, comparison chart.
e) You: Tabs (Sleep tab is optional, off by default); Goals; Body; Language; Advanced; Units; About.
f) Widgets: Add Widget → RunCheck; edit Daily/Weekly/Monthly, modes and Sleep.

NEW IN 1.5.5 (all computed on device from Health data the app already reads):
- Personal bests (You → Highlights → Personal bests): fastest km/mile, 5 km and 10 km; longest run, jog and walk; most steps in a day and a week; most distance in a day. Worked out from the last year of Health data and kept on the iPhone. Sessions that set a record show a trophy and a Personal best card.
- Year in Review (You → Highlights; a Summary card in December and January, and on a Hijri-calendar iPhone one for the Hijri year in Dhu al-Hijjah and Muharram, with a Gregorian / Hijri switch; each card can be closed for the year): totals, active days, best month, streaks, bests and sleep for this year or last year, shareable as an image card through the system share sheet.
- Sleep tab → Sleep and activity: compares the last 90 days (sleep after step-goal days, steps and run speed after nights at the sleep goal); shown only with enough data.
- You → About → What's New lists every version.
No new Health data types and no new permissions. Nothing leaves the iPhone.
Since 1.5.1: more accurate sleep nights, sleep needed and sleep debt, a Sleep widget option.

4. EXTERNAL SERVICES
None except a daily App Store lookup (itunes.apple.com/lookup) for the latest version number (app ID and country only). No third-party SDKs, analytics, ads, auth, payments or AI. Siri and Shortcuts answers, sleep need, personal bests and Year in Review are computed on device from Health.

5. REGIONAL DIFFERENCES
English and Arabic. Arabic is RTL with the iPhone's number/date formats. Stats week/month ranges stay Gregorian so they match Health history; streaks and sleep nights count local calendar days; Year in Review uses the Gregorian year, plus the Hijri year on a Hijri-calendar iPhone; display formatting follows the region. Otherwise the same everywhere offered.

6. REGULATED INDUSTRY / THIRD-PARTY MATERIAL
Not applicable. Activity and sleep stats only; not a medical device; no medical advice; no third-party content.

Permissions: Apple Health read only (steps, walking/running distance and speed, walking step length, body weight, active energy, exercise minutes, workouts, sleep analysis). Step length and weight are read only to make distance and energy estimates match the user. Never writes to Health; the update usage string is required by HealthKit and says so. Health data stays on device, not in iCloud, not for ads. App Group group.com.mujassir.runcheck shares an on-device widget snapshot only. No location, motion, camera, mic, contacts or notifications.
Privacy: https://mujassir.com/runcheck/privacy
Support: https://mujassir.com/runcheck/support
```

## 1.5.1 (build 2)

3,774 characters. For issue #33 (sleep from #32), December 2026.

```
1. WALKTHROUGH
No screen recording attached; available on request. From launch: Health permission, first-launch tab picker (Steps by default), Summary (Daily/Week/Month) with Step Streak and the optional Sleep tab, a Steps or Running tab with goal ring and "by this point" chart, and You (Tabs, Goals, Body, Language, Advanced, Appearance, Units, About). No accounts, UGC or paid content.

2. PURPOSE AND TARGET AUDIENCE
RunCheck is a private stats app for walkers, joggers and runners. It reads Apple Health on device, sorts movement by speed into walk, jog and run, and shows daily, weekly and monthly totals against goals, plus optional sleep stats. No account or subscription; works offline. Localized in English and Arabic (Saudi wording, RTL).

3. SETUP AND MAIN FEATURES
No login. Please test on an iPhone with some step history (or zeros if Health is empty).
a) Launch → Continue → Turn On All and Allow on the Health sheet.
b) Tab picker: keep Steps (optionally add Running) → Continue.
c) Summary: Daily / Week / Month; swipe between days or weeks.
d) Steps or Running: goal ring, by-each-day, comparison chart.
e) You: Tabs (Sleep tab is optional, off by default); Goals; Body; Language; Advanced; Units; About.
f) Widgets: Add Widget → RunCheck; edit Daily/Weekly/Monthly, modes and Sleep.

NEW IN 1.5.1 (sleep; Sleep tab is optional: You → Tabs → Sleep):
- More accurate nights: naps are kept apart from the main night; when an Apple Watch and another app both record sleep, one source is used; wake-ups count only awake stretches of 2 minutes or more.
- Sleep needed tonight = sleep goal + a small amount for activity + half the sleep debt. Shown on Sleep → Daily and in You → Goals (Daily). New cards: asleep timeline, naps, restorative sleep, sleep debt, stage totals with the usual range, and a sleep streak.
- Week and Month: each night's bar is split into Deep, Core and REM.
- Widgets: edit widget → Sleep shows last night vs the goal (Today) or the average night (This Week / This Month). Step and sleep streaks show from 2 days or nights in a row.
No new Health data types: sleep analysis was already read in 1.4.1. Sleep is read and computed on device only; nothing leaves the iPhone.
Since 1.5.0, also: Siri and Shortcuts (App Intents), step streaks, and step length and weight from Health (You → Body).

4. EXTERNAL SERVICES
None except a daily App Store lookup (itunes.apple.com/lookup) for the latest version number (app ID and country only). No third-party SDKs, analytics, ads, auth, payments or AI. Siri and Shortcuts answers and sleep need are computed on device from Health. On-device: HealthKit, App Intents, SwiftUI, Swift Charts, WidgetKit.

5. REGIONAL DIFFERENCES
English and Arabic. Arabic is RTL with the iPhone's number/date formats. Stats week/month ranges stay Gregorian so they match Health history; streaks and sleep nights count local calendar days; display formatting follows the region. Otherwise the same everywhere offered.

6. REGULATED INDUSTRY / THIRD-PARTY MATERIAL
Not applicable. Activity and sleep stats only; not a medical device; no medical advice; no third-party content.

Permissions: Apple Health read only (steps, walking/running distance and speed, walking step length, body weight, active energy, exercise minutes, workouts, sleep analysis). Step length and weight are read only to make distance and energy estimates match the user. Never writes to Health; the update usage string is required by HealthKit and says so. Health data stays on device, not in iCloud, not for ads. App Group group.com.mujassir.runcheck shares an on-device widget snapshot only. No location, motion, camera, mic, contacts or notifications.
Privacy: https://mujassir.com/runcheck/privacy
Support: https://mujassir.com/runcheck/support
```

## 1.5.0 (build 1)

3,611 characters. Entered in App Store Connect for issue #31 on 9 December 2026.

```
1. WALKTHROUGH
No screen recording attached; available on request. From launch: Health permission, first-launch tab picker (Steps by default), Summary (Daily/Week/Month) with the new Step Streak card, a Steps or Running tab with goal ring and "by this point" chart, and You (Tabs, Goals, Body, Language, Advanced, Appearance, Units, About). No accounts, UGC or paid content.

2. PURPOSE AND TARGET AUDIENCE
RunCheck is a private stats app for walkers, joggers and runners. It reads Apple Health on device, sorts movement by speed into walk, jog and run, and shows daily, weekly and monthly totals against goals, plus optional sleep stats. No account or subscription; works offline. Localized in English and Arabic (Saudi wording, RTL).

3. SETUP AND MAIN FEATURES
No login. Please test on an iPhone with some step history (or zeros if Health is empty).
a) Launch → Continue → Turn On All and Allow on the Health sheet.
b) Tab picker: keep Steps (optionally add Running) → Continue.
c) Summary: Daily / Week / Month; swipe between days or weeks.
d) Steps or Running: goal ring, by-each-day, comparison chart.
e) You: Tabs (Sleep tab is optional, off by default); Goals; Body; Language; Advanced; Units; About.
f) Widgets: Add Widget → RunCheck; edit Daily/Weekly/Monthly and modes.

NEW IN 1.5.0:
- Siri and Shortcuts (App Intents, no SiriKit entitlement): say "How many steps have I taken in RunCheck", "RunCheck energy today", "RunCheck goal progress", or "How far have I been walking in RunCheck". Answers are spoken and shown as a snippet. "Open Tab" opens a RunCheck tab. All are also in the Shortcuts app. If Health access is missing, RunCheck opens instead of answering. English and Arabic phrases.
- Step streaks: Summary (Daily, today) shows the current and best run of days at the step goal. Widgets have an optional Step Streak chip (edit widget → Step Streak).
- Step length and weight: walking distance from steps uses the 30-day average walking step length from Health, and energy uses the latest body weight from Health. You → Body shows both, with a Use weight from Health toggle and a manual weight fallback. Updating users see the Health sheet once more for these two read types.

4. EXTERNAL SERVICES
None except a daily App Store lookup (itunes.apple.com/lookup) for the latest version number (app ID and country only). No third-party SDKs, analytics, ads, auth, payments or AI. Siri and Shortcuts answers are computed on device from Health. On-device: HealthKit, App Intents, SwiftUI, Swift Charts, WidgetKit.

5. REGIONAL DIFFERENCES
English and Arabic. Arabic is RTL with the iPhone's number/date formats. Stats week/month ranges stay Gregorian so they match Health history; streaks count local calendar days; display formatting follows the region. Otherwise the same everywhere offered.

6. REGULATED INDUSTRY / THIRD-PARTY MATERIAL
Not applicable. Activity and sleep stats only; not a medical device; no medical advice; no third-party content.

Permissions: Apple Health read only (steps, walking/running distance and speed, walking step length, body weight, active energy, exercise minutes, workouts, sleep analysis). Step length and weight are read only to make distance and energy estimates match the user. Never writes to Health; the update usage string is required by HealthKit and says so. Health data stays on device, not in iCloud, not for ads. App Group group.com.mujassir.runcheck shares an on-device widget snapshot only. No location, motion, camera, mic, contacts or notifications.
Privacy: https://mujassir.com/runcheck/privacy
Support: https://mujassir.com/runcheck/support
```

## 1.4.1 (build 2)

3,480 characters. Entered in App Store Connect for issue #29 on 7 December 2026.

```
1. WALKTHROUGH
No screen recording attached; available on request. From launch: Health permission, first-launch tab picker (Steps by default), Summary (Daily/Week/Month), swipe between days or weeks, a Steps or Running tab with goal ring and "by this point" chart, a session detail, and You (Tabs, Goals, Language, Advanced, Appearance, Units, About). No accounts, UGC or paid content.

2. PURPOSE AND TARGET AUDIENCE
RunCheck is a private stats app for walkers, joggers and runners. It reads Apple Health on device, sorts movement by speed into walk, jog and run, and shows daily, weekly and monthly totals against goals, plus optional sleep stats. No account or subscription; works offline. Localized in English and Arabic (Saudi wording, RTL).

3. SETUP AND MAIN FEATURES
No login. Please test on an iPhone with some step history (or zeros if Health is empty).
a) Launch → Continue → Turn On All and Allow on the Health sheet.
b) Tab picker: keep Steps (optionally add Running) → Continue.
c) Summary: Daily / Week / Month; swipe between days or weeks; Month has this month and the three before.
d) Steps or Running: goal ring, by-each-day, comparison chart vs 7 days / 4 weeks before.
e) You: Tabs; Goals (Suggest Higher Goals); Language (opens Settings → RunCheck → Language); Advanced (pace); Units; About.
f) Widgets: Add Widget → RunCheck; edit Daily/Weekly/Monthly and modes; tap opens that period.

From 1.4.0: Arabic (RTL); default 4,000 steps/day; running goals from last 30 days; opt-in Suggest Higher Goals; pace under You → Advanced.

NEW IN 1.4.1: Sleep tab, OFF by default. Turn it on in You → Tabs. Sleep read access is asked for on the same Health sheet as the other types (updating users see the sheet once more for it). Daily shows the night's stages, bedtime, wake-up, time in bed, efficiency and awakenings; Week/Month show time asleep vs a sleep goal (You → Goals, default 8h, 4–12h), schedule and consistency. If Health has no sleep in the last 90 days, an alert offers Add Anyway, Open Health or Not Now. Sleep data comes from Apple Watch, Sleep Focus or another app; RunCheck only reads it to show these stats. Sleep is not in Summary rings, widgets or goal suggestions.

4. EXTERNAL SERVICES
None except a daily App Store lookup (itunes.apple.com/lookup) for the latest version number (app ID and country only). No third-party SDKs, analytics, ads, auth, payments or AI. On-device: HealthKit, SwiftUI, Swift Charts, WidgetKit. Ratings use Apple's system review prompt only.

5. REGIONAL DIFFERENCES
English and Arabic. Arabic is RTL with the iPhone's number/date formats. Stats week/month ranges stay Gregorian (Sunday-start) so they match Health history; display formatting follows the region. Otherwise the same everywhere offered.

6. REGULATED INDUSTRY / THIRD-PARTY MATERIAL
Not applicable. Activity and sleep stats only; not a medical device; no medical advice; no third-party content.

Permissions: Apple Health read only (steps, walking/running distance and speed, active energy, exercise minutes, workouts, sleep analysis). Never writes to Health; the update usage string is required by HealthKit and says so. Background delivery only refreshes steps. Health data stays on device, not in iCloud, not for ads. App Group group.com.mujassir.runcheck shares an on-device widget snapshot only. No location, motion, camera, mic, contacts or notifications.
Privacy: https://mujassir.com/runcheck/privacy
Support: https://mujassir.com/runcheck/support
```

## 1.4.0 (build 1)

3,048 characters. Ready to paste for issue #27.

```
1. WALKTHROUGH
No screen recording is attached; we can provide one on request. From launch: Health permission, first-launch tab picker (Steps by default), Summary (Daily/Week/Month), swipe between days or weeks, a Steps or Running tab with goal ring and "by this point" chart, a session detail, and You (Tabs, Goals, Language, Advanced, Appearance, Units, Check for Updates, What's New, Privacy, Support). No accounts, UGC or paid content.

2. PURPOSE AND TARGET AUDIENCE
RunCheck is a private stats app for walkers, joggers and runners. It reads Apple Health on device, sorts movement by speed into walk, jog and run, and shows daily, weekly and monthly totals against goals. No account or subscription; works offline. Localized in English and Arabic (Saudi wording, RTL).

3. SETUP AND MAIN FEATURES
No login. Please test on an iPhone with some step history (or zeros if Health is empty).
a) Launch → Continue → Turn On All and Allow on the Health sheet.
b) Tab picker: keep Steps (optionally add Running) → Continue.
c) Summary: Daily / Week / Month; swipe between days or weeks; Month has this month and the three before.
d) Steps or Running: goal ring, by-each-day, comparison chart vs 7 days / 4 weeks before.
e) You: Tabs; Goals (Suggest Higher Goals); Language (opens Settings → RunCheck → Language); Advanced (pace); Units; About.
f) Widgets: Add Widget → RunCheck; edit Daily/Weekly/Monthly and modes; tap opens that period.

New in 1.4.0: Arabic (RTL, locale numbers); default 4,000 steps/day with matching walk and energy goals (weekly ×5, monthly ×20); running/jogging goals from last 30 days when first set; opt-in Suggest Higher Goals; pace under You → Advanced; Check for Updates shows a result. Existing users keep old goals. 1.3.1 was TestFlight-only and is not this build.

4. EXTERNAL SERVICES
None except a daily App Store lookup (itunes.apple.com/lookup) for the latest version number (app ID and country only). No third-party SDKs, analytics, ads, auth, payments or AI. On-device: HealthKit, SwiftUI, Swift Charts, WidgetKit. Ratings use Apple's system review prompt only.

5. REGIONAL DIFFERENCES
English and Arabic. Arabic is RTL with the iPhone's number/date formats. Stats week/month ranges stay Gregorian (Sunday-start) so they match Health history; display formatting follows the region. Otherwise the same everywhere offered.

6. REGULATED INDUSTRY / THIRD-PARTY MATERIAL
Not applicable. Activity stats only; not a medical device; no medical advice; no third-party content.

Permissions: Apple Health read only (steps, walking/running distance and speed, active energy, exercise minutes, workouts). Never writes to Health; the update usage string is required by HealthKit and says so. Background delivery only refreshes steps. Health data stays on device, not in iCloud, not for ads. App Group group.com.mujassir.runcheck shares an on-device widget snapshot only. No location, motion, camera, mic, contacts or notifications.
Privacy: https://mujassir.com/runcheck/privacy
Support: https://mujassir.com/runcheck/support
```

## 1.3.0 (build 3)

3,862 characters. Entered in App Store Connect on 1 December 2026.

```
1. WALKTHROUGH
No screen recording is attached to this update; we can provide one on request. From launch, the main flow is: the Apple Health permission sheet, the first-launch tab picker (Steps selected by default), Summary (Daily, Week and Month rings and totals), swiping left and right between days, a Running or Steps tab with its goal ring and the "by this point" comparison chart, a session's detail, and You (Tabs, Goals, Appearance, Units, Apple Health status, Check for Updates, What's New, Privacy Policy, Support). Steps are in section 3. RunCheck has no accounts, no user-generated content and no paid content.

2. PURPOSE AND TARGET AUDIENCE
RunCheck is a stats app for people who walk, jog or run and want a simple, private view of that activity. It reads the data their iPhone and Apple Watch already save to Apple Health, sorts movement into walk, jog and run sessions by speed, and shows daily, weekly and monthly totals against goals they set. There is no account or subscription, and it works offline.

3. SETUP AND MAIN FEATURES
No login is needed. RunCheck shows data that already exists in Apple Health, so please test on an iPhone that has some step history (any iPhone carried for a day, or one paired with an Apple Watch). With an empty Health history the screens show zeros.
a) Launch, tap Continue, then Turn On All and Allow on the Health sheet.
b) On the tab picker, keep Steps on (optionally add Running), then Continue.
c) Summary: switch Daily, Week and Month. Swipe the stats left or right to move between days or weeks. Month has buttons for this month and the three before it.
d) Steps or Running tab: the goal ring, "By each day", and the comparison chart against the 7 days (or 4 weeks) before.
e) You: Tabs, Goals (daily, weekly, monthly), Appearance, Units, About.
f) Widgets: long-press the Home Screen, Add Widget, RunCheck. Edit the widget to pick Daily, Weekly or Monthly and which modes to show. Small shows the period title and rings; medium shows rings and counts; large Weekly or Monthly shows a Now vs Avg graph. Tapping a widget opens RunCheck on that period's view.

New in 1.3.0: the widget options above, tapping a widget to open its view, the month buttons, and a one-time What's New sheet for people updating from an earlier version (fresh installs don't see it; it is also under You > About).

4. EXTERNAL SERVICES
None, apart from one request: about once a day RunCheck asks Apple's App Store lookup service (itunes.apple.com/lookup) for its latest version number, sending only the app ID and a country code, so it can offer an update. There are no third-party SDKs, analytics, advertising, authentication, payment or AI services. Everything runs on the device using Apple frameworks (HealthKit, SwiftUI, Swift Charts, WidgetKit). Ratings use Apple's system review prompt only.

5. REGIONAL DIFFERENCES
None. The app works the same in every region where it is available.

6. REGULATED INDUSTRY / THIRD-PARTY MATERIAL
Not applicable. RunCheck shows activity statistics only; it is not a medical device and gives no medical advice. It contains no third-party content.

Permissions: Apple Health, read only (steps, walking and running distance, walking and running speed, active energy, exercise minutes, workouts) to calculate the stats. RunCheck never writes to Apple Health; the update usage string is present only because HealthKit requires it, and it says so. HealthKit background delivery only refreshes step totals. Health data never leaves the device, is not stored in iCloud and is not used for advertising. The App Group (group.com.mujassir.runcheck) only shares an on-device progress snapshot with the widget. RunCheck does not use location, motion, camera, microphone, contacts or notifications.
Privacy policy: https://mujassir.com/runcheck/privacy
Support: https://mujassir.com/runcheck/support
```
