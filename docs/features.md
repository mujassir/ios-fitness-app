# RunCheck features

RunCheck reads the steps, distance, speed, energy and sleep already in Apple Health and turns them into walk, jog, run and sleep stats. It only reads Health. It never records workouts or writes to Health.

This page lists everything in the app as of November 2026, including the changes since 1.0.0 (build 2).

## Contents

- [Tabs](#tabs)
- [Daily, Week and Month](#daily-week-and-month)
- [Summary](#summary)
- [Running, Jogging and Walk](#running-jogging-and-walk)
- [Steps](#steps)
- [Energy](#energy)
- [Sleep](#sleep)
- [Race](#race)
- [Sessions](#sessions)
- [Session detail](#session-detail)
- [You (settings)](#you-settings)
- [Race training](#race-training)
- [Highlights](#highlights)
- [Health access](#health-access)
- [Siri and Shortcuts](#siri-and-shortcuts)
- [App updates](#app-updates)
- [Speed and loading](#speed-and-loading)
- [Colours](#colours)
- [What's new since 1.0.0](#whats-new-since-100)

## Tabs

The bottom bar has **Summary**, up to seven optional tabs, and **You**.

| Tab | Shows | On by default |
|---|---|---|
| Summary | Every kind together: rings, totals and activity cards | Always |
| Running | Running distance, time, pace, energy, steps and sessions | No (picker) |
| Jogging | The same for jogging | No |
| Walk | The same for walking | No |
| Steps | Steps against the step goal, distance and energy | Yes (new installs) |
| Energy | Active energy against the energy goal, and energy by kind | No |
| Sleep | Time asleep against the sleep goal, sleep stages, bedtimes and wake-ups | No |
| Race | The next race, estimated times, training, past races and tips | No |
| Settings | Tabs, goals, highlights, preferences, Health access and app info | Always |

- Turn tabs on or off in **Settings → Tabs**.
- Up to five tabs share the bar. With more, or with larger text, the bar scrolls sideways and **Settings** stays pinned at the end.
- The selected tab gets a centred highlight. Icons always show their kind's colour, and labels stay in the text colour.
- The bar floats over the content. Every screen leaves room at the bottom, so the last card scrolls clear of the bar.

<p>
  <img src="screenshots/you-tabs.jpg" width="200" alt="Tab switches in Settings">
  <img src="screenshots/steps-daily.jpg" width="200" alt="Tab bar scrolled to Running, Steps and Energy">
</p>

## Daily, Week and Month

Every stats tab except Race has a **Daily / Week / Month** picker at the top. It's the same height and style as the bottom bar.

- **Daily** shows a strip of this week's days (Sunday to Saturday). Tap a day to see it, and swipe the strip to go to earlier weeks. Future days are greyed out.
- **Week** shows this month's weeks as **Week 1**, **Week 2** and so on, with their dates (for example 22–28). Tap a week to see it, and swipe to go to other months.
- **Month** shows the whole month.

The choice is shared across tabs. If you pick 24 November in Daily on Summary and then open Running, Running also shows 24 November. The same goes for the chosen week and month. The scroll position is kept too, so going from Energy's "By each day" list to Steps keeps your place.

The day and week chips take the colour of the tab you're on.

## Summary

<p>
  <img src="screenshots/summary-daily.jpg" width="200" alt="Summary Daily with concentric rings">
  <img src="screenshots/summary-week.jpg" width="200" alt="Summary Week with week chips">
  <img src="screenshots/summary-by-each-day.jpg" width="200" alt="Summary activity cards and By each day">
  <img src="screenshots/summary-month.jpg" width="200" alt="Summary Month">
  <img src="screenshots/summary-month-weeks.jpg" width="200" alt="Summary Month week cards">
</p>

- **Rings**: one ring per tab that's on (Running, Jogging, Walk, Steps, Energy), one inside the other. Each fills against its own goal for the period (daily goal in Daily, weekly in Week, monthly in Month). A ring with nothing in it is hidden. Next to the rings, each kind shows its value and goal, such as "9.85 km of 3.00 km".
- **Totals**: distance, steps, energy and time for the day, week or month.
- **Race** (Daily, today, at the top): the countdown to the race you're training for. With no race set, iPhones in a region with an organised race coming up see a banner for it, with **Set up my race** and **Register**. Closing the banner hides that event for good.
- **Step streak** (Daily, today): days in a row that met the daily step goal, and the best streak. Today doesn't break the streak until the day ends; it adds a day once the goal is met. Days are read from the last year of steps, and the best is remembered beyond that. Changing the daily step goal starts the best over. The card is hidden while Health returns no data. Home Screen widgets can show it as a flame and a number: edit the widget and turn on **Step Streak**.
- **Activity cards**: one card each for Walk, Jogging and Running, with distance, time, average speed and energy. A card only shows when that kind has at least one session. It says "N sessions" only when there's more than one.
  - Tap a card with one session to open that session's detail.
  - Tap a card with several sessions to open the list of them.
- **By each day** (Week only): each day of the week with a small set of rings, a coloured bar per kind and the day's steps. It comes after the activity cards.
- **Month**: after the totals, a card for each week of the month (newest first) with steps, distance, time and the sessions by kind, such as "1 walk · 2 jogging · 3 running". Tap a week to open it.

## Running, Jogging and Walk

<p>
  <img src="screenshots/running-daily.jpg" width="200" alt="Running Daily with goal ring and session">
  <img src="screenshots/jogging-week.jpg" width="200" alt="Jogging Week">
  <img src="screenshots/walk-week.jpg" width="200" alt="Walk Week">
</p>

Each kind has its own tab:

- A large ring with the distance against that kind's goal for the period, for example "9.85 km of 3.00 km running goal".
- Time, pace, energy and steps tiles.
- **By each day** (Week and Month): the distance for each day.
- **Sessions**: that kind's sessions, newest first. Each row shows the date (like "22 Nov") as the title, the start time below it, and the distance and duration on the right. The section is hidden when there are none.

## Steps

<p>
  <img src="screenshots/steps-daily.jpg" width="200" alt="Steps Daily">
  <img src="screenshots/steps-by-each-day.jpg" width="200" alt="Steps Week with By each day">
</p>

- A ring with steps against the step goal for the period.
- Distance and energy tiles.
- **By each day** (Week and Month): a bar and the step count for each day.

## Energy

<p>
  <img src="screenshots/energy-month.jpg" width="200" alt="Energy Month">
</p>

- A ring with active energy (kcal) against the energy goal for the period.
- Time and steps tiles.
- Energy by kind: Walk, Jogging and Running.
- **By each day** (Week and Month): a bar and the energy for each day.

## Sleep

Sleep comes from Apple Health: an Apple Watch worn to bed, the iPhone Sleep Focus schedule, or another sleep app. A night is filed under the morning it ends (records from 6 pm the day before to 6 pm that day), so Monday shows Sunday night's sleep. Where an iPhone and a Watch both record the same night, each minute counts once and the Watch's stages win.

- **Daily**: a ring with time asleep against the sleep goal; **Bedtime**, **Wake Up**, **In Bed**, **Efficiency** (asleep ÷ in bed), **Awake** and **Woke Up** (times awake during the night) tiles; a **Sleep stages** chart showing when you were awake, in REM, core or deep sleep; and the time and share of each stage.
- **Week and Month**: a ring with the average night against the goal; **Goal Met** (nights at or above the goal), **Avg In Bed**, **Avg Bedtime**, **Avg Wake Up**, **Efficiency** and **Consistency** (how much bedtime moves, ± minutes) tiles; a **Time asleep** bar chart stacked by stage with the goal and average lines; a **Sleep schedule** chart from bedtime to wake-up for each night; average stages; and **By each night**.
- Nights without stages (iPhone only, or older Watches) show as plain **Asleep**.
- Sleep has no ring on Summary and no widget.

## Race

Everything about races in one tab. It has no Daily / Week / Month picker, no ring on Summary and no widget.

- **Next race**: the countdown, goal time, goal pace and estimated time. It's the same race as **Settings → Goals → Race**.
- **For your next race**: what to work on, from the last race.
- **Estimated race times** and **Running each week**.
- **Past races**: the goal race moves here after race day, or once its result is in Health on the day. Add earlier races by hand. Half and full marathon distances from the last year are offered under **Was this a race?**. The fastest of two or more races at the same distance gets a trophy.

**How a race is found.** The whole race counts, from start to finish: running, jogging, walking and standing still. It doesn't use sessions, which a long walk or stop would split.

1. A workout recorded that day (run, walk or hike) measuring 95–110% of the race distance is used from start to end, pauses included.
2. Without one, it's the fastest stretch of the race distance within one outing (no pause over 15 minutes), so the walk to the start is left out.
3. If nothing reached the full distance, an outing of at least 95% of it.

Distances are scaled to the race's own, so splits line up with the course markers; **Measured** shows what Health had. An **official time** replaces the finish time. Splits, halves and the time for each way of moving always come from Health.

**Tips** are fixed rules worked out on the iPhone, up to three to work on and two that went well:

| To work on | When |
|---|---|
| Late walking | At least 5% of the race walked in its last 40%, and three times the share walked before |
| Slower second half | 5% or more slower than the first |
| Long stops | At least 3 minutes and 2% of the race |
| Tempo drop | Steps a minute while running or jogging 5% lower in the last third than the first |

Went well: goal time met, faster second half, even pace (halves within 2%), steady tempo (within 2%), under a minute stopped (10 km and up). Races under 3 km only get the goal time.

Only what you type is saved (name, day, distance, times). Results are read from Health again each time, and nothing new is asked for.

## Sessions

RunCheck builds sessions from Health's minute-by-minute steps, distance and speed.

- Each minute is sorted by speed into walk, jog or run. Defaults: walk under 5 km/h, jog 5 to 8 km/h, run over 8 km/h.
- Runs are found first, then jogs, then walks. Each minute belongs to one session only, so a slower minute inside a run doesn't also show up as a separate jog or walk.
- A session absorbs short pauses and short slower stretches, up to 3 minutes, such as a walk break during a run. A 61-minute run with a few slow minutes counts as one run, not as three runs and a jog.
- A session has to last a minimum time to count. Defaults: walk 10 min, jog 5 min, run 5 min.
- Walk sessions only count steady walks. Moving around at home or the office still adds to the Walk totals, but isn't listed as a session.

| Kind | Speed | Minimum session | Breaks joined if shorter than |
|---|---|---|---|
| Walk | under 5 km/h | 10 min | 2 min |
| Jogging | 5 to 8 km/h | 5 min | 30 s |
| Running | over 8 km/h | 5 min | 10 s |

Jogging or running under **500 m** is reclassified as Walk (totals and session kind). Walk listability rules still apply for the Sessions list.

Because Health data comes in one-minute steps, a break is always joined if it's a minute or less, whatever the setting. The speeds can be changed in **Settings → Walk, jog and run speeds**.

## Session detail

Tap a session to open it:

- The date, start and end time, and duration.
- Tiles in this order: **Distance**, **Avg speed**, **Energy**, **Steps**.
- **Speed**, **Pace** and **Tempo** cards with average, minimum and maximum. The unit (km/h, min/km, spm) is shown once in the card's header, not after every number.
- A **Graph** of speed, pace or tempo over the session.
- **Each km** (or **Each mile**): the time and speed for each kilometre, from 1 to the end. The last row is a partial kilometre when the distance isn't a whole number.

## You (settings)

<p>
  <img src="screenshots/you-tabs.jpg" width="200" alt="You: Tabs">
  <img src="screenshots/you-goals.jpg" width="200" alt="You: Goals">
</p>

- **Tabs**: turn Running, Jogging, Walk, Steps, Energy, Sleep and Race on or off. The switches use the system colour, and each icon shows its kind's colour.
- **Goals**: pick **Daily**, **Weekly** or **Monthly**, then set the goals for that period. Only the tabs that are on show a goal. If no tab is on, the steps goal still shows, because Summary then uses a steps ring.

  | Goal | Daily | Weekly | Monthly |
  |---|---|---|---|
  | Steps | 10,000 | 70,000 | 300,000 |
  | Running | 3 km | 15 km | 60 km |
  | Jogging | 2 km | 10 km | 40 km |
  | Walk | 3 km | 20 km | 80 km |
  | Energy | 400 kcal | 2,800 kcal | 12,000 kcal |

  Sleep has one goal, hours per night (8 h by default, 4–12 h in 15-minute steps). Week and Month compare the average night with it.

- **Appearance**: **System** (the default, follows the iPhone), **Light** or **Dark**. Alerts and sheets follow it too.
- **Units**: kilometres or miles.
- **Body**: **Use weight from Health** (on by default) uses the latest weight in Apple Health to estimate energy. Turn it off, or have no weight in Health, and the weight you set here is used. **Walking step length** is your 30-day average from Apple Health (the standard 76 cm when Health has none). It turns steps into distance when Health has steps but no distance; it doesn't change how walk, jog and run are told apart. A walk goal you never set follows it (4,000 steps' worth).
- **Pace**: the speeds where jogging and running start.
- **Sessions**: for walk, jog and run, the minimum session length and the join window.
- **Apple Health**: whether Health is available, whether access is set up, and a button to allow access or manage it in the Health app.
- **About**: version, **Rate RunCheck** (opens the App Store review page; shown after you've used the app on 3 different days), **What’s New** (the new features in every version, newest first), **Check for Updates** (or **Update to x.y** when a newer version is out), Privacy Policy and Support.

## Race training

Works for any race in any city. Set it up in **Settings → Goals → Race** (shown while the Race tab is on), or from the Summary banner.

- **Race**: distance, race day, name and an optional goal time. **Find a race** lists organised events (the first is the Riyadh Marathon, 6 February 2027), which fill in the date, the distances and the organiser's minimum ages.
- **Training plan**: a distance and a long run for each week up to race day, in five stages: Base, Build (4 to 7 weeks before race week), Peak (3 weeks), Taper (the last 2 weeks) and Race week. It starts from the last 4 full weeks of runs and jogs, goes up by at most about 10% a week, and has an easier week every fourth week. Missed distance isn't added to the next week. When there isn't time to get ready for the distance, setup says so and suggests a shorter one.
- **Race screen**: days to go, goal time and estimate, the stage, this week against the plan (runs and jogs both count), every week of the plan, and a preparation guide to tick off.
- **Reminders** (off until turned on): running days at a time you pick, new stages, the day before, and race morning. They are local notifications; permission is asked for only when you turn them on.
- **Registration** (organised events): links to register and to the organiser's page and training guide, opened in the browser, and a switch to note that you've registered. RunCheck isn't affiliated with the organisers and can't see registrations.

To add an event, add an entry to `RaceEvent.all` in `Stride/Models/RaceEvent.swift` and its picture (our own artwork, not the event's logo) to the asset catalog.

## Highlights

- **Personal bests** (Settings → Highlights): fastest km (or mile in miles), 5 km and 10 km from runs and jogs; longest run, jog and walk; most steps in a day and in a week; most distance in a day. Worked out from the last year of Health data at most once an hour, and kept on the iPhone so older records stay. A session that set one shows a trophy in its list and a **Personal best** card in its detail.
- **Year in Review** (a Summary card in December and January, and Settings → Highlights; with a Hijri calendar on the iPhone, a Gregorian / Hijri switch and a second Summary card for the Hijri year in Dhu al-Hijjah and Muharram): steps, distance, energy, active days, days at the step goal, each kind's sessions, distance and time, the longest run, best month, most active weekday, longest step streak, personal bests set that year, and sleep (average night, nights at the goal). Pick this year or last year, and share it as a card. Closing a Summary card hides it for that year. Dates and month names follow the review's calendar.
- **Sleep and activity** (Sleep tab): compares the last 90 days of sleep with movement: sleep after days at the step goal, steps the day after nights at the sleep goal, and run and jog speed after nights at the sleep goal. Each one shows only with at least 5 days (3 runs or jogs) on each side and a clear difference.

## Health access

- On first launch, RunCheck explains what it reads and asks for Health access.
- If access is missing later (for example the categories were turned off, or the sheet was dismissed), RunCheck asks again on launch. If Health still returns no data at all, it shows **No Health data** with **Open Health**, **Try Again** and **Not Now**. iOS doesn't tell apps which read permissions were denied, so "no data at all" is the signal.
- Stats refresh when the app comes back from the background, and when you pull down to refresh. HealthKit background delivery refreshes step totals when Health gets new data.

## Siri and Shortcuts

RunCheck answers fitness questions in Siri, Spotlight and the Shortcuts app with no setup. The numbers are the same ones the Summary tab and the widgets show.

| Action | Returns | Try saying |
|---|---|---|
| Steps Today | Steps today (number) | "How many steps have I taken in RunCheck" |
| Distance | Walking, jogging or running distance today, this week or this month (km or mi, from Settings → Distance units) | "RunCheck walking distance" |
| Goal Progress | Percent of the steps, walk, jog, run or energy goal for Daily, Weekly or Monthly | "RunCheck goal progress" |
| Energy Today | Active energy today (kcal) | "RunCheck energy today" |
| Open Tab | Opens a tab on today, this week or this month (a tab that's off opens Summary) | "Open Walk in RunCheck" |

- Siri speaks the answer and shows a card with a ring, for example "You've taken 6,240 steps today, 62% of your goal." A distance with no goal for that period says "No goal set."
- Each action returns its value, so Shortcuts automations can use it.
- Health data needs the iPhone unlocked, so Siri asks to unlock first.
- If RunCheck hasn't been set up, or Health access is missing or returns no data, the action asks to open RunCheck instead of answering zero.
- A load from the last two minutes is reused, and so are the Week and Month results the app has already worked out, so answers are quick.
- The phrases and answers are in English and Arabic.

## App updates

- About once a day, RunCheck asks Apple's App Store lookup service for the latest version number. If a newer version is out and your iOS version supports it, it shows an alert with **Update** (opens the App Store page) and **Not Now**.
- Choosing **Not Now** skips that version, so the alert doesn't keep coming back. You can still update from **Settings → About**.
- This is the only request RunCheck makes on its own (the App Store page in More from Mujassir loads when you tap an app, and race links open in your browser). It sends only the app's App Store ID and a country code.

## Speed and loading

- Week and Month results are worked out once and cached, so going back to Month is instant.
- This week and this month are prepared in the background after Health data loads, and again after you change a setting that affects the stats (pace, session lengths, body weight, step length).
- If a period isn't ready yet, a small loading card shows instead of an empty screen.
- Only the tab on screen is built, which keeps switching tabs quick.

## Colours

Each kind has one colour, used for its tab icon, rings, chips, cards and goal values:

| Kind | Colour |
|---|---|
| Summary | Green |
| Running | Red |
| Jogging | Orange |
| Walk | Blue |
| Steps | Cyan |
| Energy | Purple |
| Race | Pink |
| You | System default |

## What's new since 1.0.0

1.0.0 had two tabs (Stats and You), a single daily step goal and a sessions list on the Stats tab. Since then:

**Navigation**
- Stats is now **Summary**, and there are new optional **Running**, **Jogging**, **Walk**, **Steps** and **Energy** tabs. New installs default to Steps and choose tabs on first launch.
- The tab bar scrolls when there are more tabs than fit.
- **Today** is now **Daily**. The day strip moved to Daily, and Week shows the month's weeks as **Week 1–5** chips that you swipe by month.
- The Daily/Week/Month choice, the selected day or week, and the scroll position are kept when you switch tabs.

**Summary**
- Concentric rings, one per tab that's on, with empty rings hidden.
- Walk, Jogging and Running cards only show when there's a session. You can tap them.
- A **By each day** section in Week.

**Sessions**
- Sessions moved to their kind's tab, and the section hides when it's empty.
- Better session detection: a long run with short slower stretches stays one run.
- Session rows show the date as the title.
- Session detail now has an **Avg speed** tile, cleaner Speed/Pace/Tempo cards and an **Each km** section.

**Settings**
- Daily, weekly and monthly goals for steps, energy and each kind. Only the tabs that are on show their goals.
- An **Appearance** setting: System, Light or Dark.

**App**
- Version check with an update prompt, and a Check for Updates button.
- Health access is asked for again when it's missing.
- Week and Month are cached and prepared in the background, with a loading card.
