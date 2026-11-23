#!/bin/bash
# Notices when you unlock the Mac or wake it from standby and asks good_morning.sh to greet you.
# good_morning.sh decides whether to speak: at most once per hour (see GAP_SECONDS there).
# It checks the lock state every couple of seconds and notices when it changes.
# No special permissions needed. Writes what it sees to ~/announcements.log.

CHECK_EVERY=2      # seconds between checks
WAKE_GAP=10        # if more than this many seconds passed between two checks, the Mac was asleep
SETTLE=2           # wait a moment after unlock so the desktop is ready before speaking
GREETING="$HOME/good_morning.sh"
LOG="$HOME/announcements.log"

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') [watcher]  $1" >> "$LOG" 2>/dev/null; }

# Is the screen locked right now?
screen_locked() {
    ioreg -n Root -d1 2>/dev/null | grep -qi 'CGSSessionScreenIsLocked.\{0,5\}Yes'
}

# Inputs: was_locked (0/1), is_locked (0/1), seconds since the last check.
# Prints "unlock", "wake", or nothing.
decide() {
    if [ "$1" -eq 1 ] && [ "$2" -eq 0 ]; then
        echo unlock      # was locked, now isn't: you just unlocked
    elif [ "$2" -eq 0 ] && [ "$3" -gt "$WAKE_GAP" ]; then
        echo wake        # time jumped while unlocked: the Mac slept and woke without a password
    fi
}

# lets a test load the functions above without starting the loop
if [ "$1" = "--source-only" ]; then return 0 2>/dev/null || exit 0; fi

# keep the log small: past about 200 KB, keep only the last 300 lines
if [ -f "$LOG" ] && [ "$(wc -c < "$LOG" | tr -d ' ')" -gt 200000 ]; then
    tail -n 300 "$LOG" > "$LOG.tmp" && mv "$LOG.tmp" "$LOG"
fi

PREV_LOCKED=0
PREV_TIME=$(date +%s)
if screen_locked; then PREV_LOCKED=1; fi
log "started (screen is $([ "$PREV_LOCKED" -eq 1 ] && echo locked || echo unlocked))"

# greet once when the watcher starts, which is when you log in or restart
if [ "$PREV_LOCKED" -eq 0 ]; then
    sleep 5
    log "login/start: asking greeting script"
    bash "$GREETING" >/dev/null 2>&1 &
fi

while true; do
    sleep "$CHECK_EVERY"
    NOW=$(date +%s)
    if screen_locked; then CUR=1; else CUR=0; fi

    if [ "$CUR" -ne "$PREV_LOCKED" ]; then
        if [ "$CUR" -eq 1 ]; then log "screen locked"; else log "screen unlocked"; fi
    fi

    EVENT=$(decide "$PREV_LOCKED" "$CUR" $((NOW - PREV_TIME)))
    PREV_LOCKED=$CUR
    PREV_TIME=$NOW

    if [ -n "$EVENT" ]; then
        log "event: $EVENT, asking greeting script"
        sleep "$SETTLE"
        bash "$GREETING" >/dev/null 2>&1 &
        PREV_TIME=$(date +%s)
    fi
done
