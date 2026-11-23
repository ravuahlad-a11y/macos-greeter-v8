# Mac announcement assistant (v8)

A small set of scripts that greets you out loud, with a pop-up notification, every time you unlock your Mac or wake it from sleep.

## Why it is useful

- **Starts your day with a friendly hello.** The message depends on the time, so you hear "Good morning", "Good afternoon", "Good evening" or "Good night".
- **Shows the date and time** each time, so you don't need to check the clock.
- **Nudges healthy habits.** In the first morning greeting it reminds you to drink water, grab a book and make tea.
- **Gives a short motivational quote** from 6 AM to 11:59 PM to help you get started.
- **Stays out of your way.** It is silent while the screen is locked, and it shows text only (no voice) during Teams, Zoom or FaceTime calls.
- **Explains itself.** Every decision is written to `~/announcements.log`, so you can see why it spoke or stayed quiet.

## What it says

| Time | Greeting |
|---|---|
| 12 AM | "Sleep, it is late night. Take rest and wake up fresh tomorrow." |
| 1 AM to 5 AM | "It is too early in the morning." |
| 6 AM to 11:59 AM | "Good morning" (the first one of the day adds the water, book and tea reminder) |
| 12 PM to 2:59 PM | "Good afternoon" |
| 3 PM to 9:59 PM | "Good evening" |
| 10 PM to 11:59 PM | "Good night" |

## Files in this repo

| File | What it does |
|---|---|
| `good_morning.sh` | Builds the message, checks the rules above, speaks it and shows the notification. |
| `unlock_watcher.sh` | Runs in the background. Notices unlock and wake events and calls `good_morning.sh`. |

## How it detects an unlock

The watcher checks the macOS "screen locked" flag every 2 seconds. It announces when the flag changes from locked to unlocked. If the clock jumps by more than 10 seconds while the screen is unlocked, the Mac was asleep and has just woken without a password, so it announces then too.

## Install (macOS)

1. Download `good_morning.sh` and `unlock_watcher.sh` from this repo.
2. Move both into your home folder (`~`).
3. Make them runnable:
   ```bash
   chmod +x ~/good_morning.sh ~/unlock_watcher.sh
   ```
4. Create a login agent at `~/Library/LaunchAgents/com.user.unlockwatcher.plist` that runs `/bin/bash $HOME/unlock_watcher.sh` at login, then start it:
   ```bash
   launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.user.unlockwatcher.plist
   ```

The watcher greets you once when it starts, so you will hear it right after installing.

## Settings

- `GAP_SECONDS` in `good_morning.sh`: minimum time between greetings. `0` means every unlock (current setting).
- The name "Ahlad" appears in the messages. Change it in `good_morning.sh` if you want your own name.

## Version history

| Version | Date | What changed |
|---|---|---|
| **v8** | 2026-11-19 | Greeting hours changed: "Good evening" runs 3 PM to 9:59 PM, and "Good night" runs 10 PM to 11:59 PM. Nothing else changed from v7. |
| **v7** | 2026-11-19 | Announces on every unlock and wake (hourly limit removed, `GAP_SECONDS=0`). New greeting slots: "Good morning" 6 AM to 11:59 AM, "Good afternoon" 12 PM to 2:59 PM, "Good evening" 3 PM to 6:59 PM, "Good night" 7 PM to 11:59 PM. |
| **v6** | 2026-11-16 | Added a log file at `~/announcements.log` that records every lock, unlock and greeting decision. The watcher greets once at login or restart, so the old login trigger is no longer needed. |
| **v5** | 2026-11-16 | Announces at most once per hour on unlock (`GAP_SECONDS=3600`). |
| **v4** | 2026-11-16 | Added `unlock_watcher.sh`, which detects unlock and wake events. |
| **v3** | 2026-11-16 | Time-of-day greeting slots added. Fixed a bug where a second morning unlock said "Good afternoon". |
| **v2** | 2026-11-16 | Full rewrite: silent while locked, one combined message, volume set to 40 only on external speakers, text-only during calls, Samantha voice at a calmer speed, one copy runs at a time. |
| **v1** | before 2026-11-16 | Original simple greeting with date and time and a 2-hour gap between greetings. |

Older versions are kept in the original `mac-announcements` repo under `announcement_versions/`.
