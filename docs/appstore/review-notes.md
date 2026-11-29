# App Review notes: RunCheck 1.2.0

Paste into App Store Connect → App Review Information → Notes.

## Demo / screen recording

Attached in the App Review attachments: recorded on a physical iPhone running the latest iOS. It starts by launching RunCheck from the Home Screen and shows onboarding (if needed), the Apple Health permission sheet, the **first-launch mode picker** (Steps selected by default), Summary (Daily/Week/Month with rings), optional Running / Jogging / Walk / Steps / Energy tabs, a goal celebration when a target is met (once per period), Sessions with a session detail, You (Tabs, Goals, units, speed thresholds, Apple Health status, Check for Updates, Privacy Policy, Support), and adding a Home Screen widget if time allows. RunCheck has no accounts, no user-generated content and no paid content.

## App description for reviewers

RunCheck is a stats app for people who walk, jog or run and want a simple, private view of that activity. It reads the data their iPhone and Apple Watch already save to Apple Health, sorts movement into walk, jog and run sessions by speed, and shows daily, weekly and monthly totals on Summary plus optional focus tabs. Casual indoor steps are kept separate from real sessions. Jogging or running under 500 metres is counted as Walk. There is no account or subscription, and it works offline.

## How to test

a) Fresh install: allow Health, then choose tabs on the mode picker (Steps is pre-selected). Continue into Summary.
b) Summary: Daily / Week / Month with rings for enabled tabs.
c) You → Tabs: turn modes on or off; goals and widgets follow those preferences.
d) You → About: Privacy Policy (https://mujassir.com/runcheck/privacy) and Support (https://mujassir.com/runcheck/support).
e) Optional: long-press Home Screen → Add Widget → RunCheck to see daily progress for enabled tabs.

RunCheck shows data that already exists in Apple Health. On a device with an empty Health history the screens show zeros. Any iPhone that has been carried for a day, or an Apple Watch, provides steps, distance and workouts.

## What's new in this version (for reviewers)

- First-launch mode picker; new installs default to Steps (existing users keep their tabs).
- Home Screen widgets (small / medium) for preferred modes.
- One-shot goal celebration on Summary and mode screens.
- Jog/run under 500 m reclassified as Walk.
- ASC URLs: Marketing https://mujassir.com/runcheck · Privacy https://mujassir.com/runcheck/privacy · Support https://mujassir.com/runcheck/support

## Contact / backend / accounts

None. The only network request is an update check to Apple's App Store lookup service (itunes.apple.com/lookup, app ID and country code only), at most once a day, which shows an "Update available" alert linking to the App Store. RunCheck includes no third-party SDKs, analytics, advertising, authentication, payment or AI services. Everything runs on the device using Apple frameworks (HealthKit, SwiftUI, Swift Charts, WidgetKit).

## Permissions

Permissions: Apple Health, read only (steps, walking and running distance, walking and running speed, active energy, exercise minutes, workouts) to calculate the stats. RunCheck does not write to Apple Health. The NSHealthUpdateUsageDescription string is present only because the HealthKit entitlement requires it. RunCheck does not use location, motion, camera, microphone, contacts or notifications. HealthKit background delivery is used only to refresh step totals when Health gets new data. Health data never leaves the device, is never stored in iCloud, and is never used for advertising. The App Group (`group.com.mujassir.runcheck`) only shares an on-device progress snapshot with the widget extension.

Privacy policy: https://mujassir.com/runcheck/privacy  
Support: https://mujassir.com/runcheck/support  
Marketing: https://mujassir.com/runcheck
