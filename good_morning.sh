#!/bin/bash
# Greeting for Ahlad: one smooth announcement, only when the screen is unlocked.
# Usage: bash ~/good_morning.sh         (normal, respects GAP_SECONDS)
#        bash ~/good_morning.sh --now   (skips the gap, handy for testing)

VOLUME=40            # volume used on external speakers
GAP_SECONDS=0        # minimum time between greetings (0 = announce on every unlock)
VOICE="Samantha"     # falls back to the default voice if not installed
RATE=175             # words per minute (default is about 200)

LAST_GREETED="/tmp/last_greeted.marker"
MORNING_MARKER="/tmp/good_morning_$(date +%Y-%m-%d).marker"
LOCK_DIR="/tmp/ahlad_greeting.lock"

FORCE=0
[ "$1" = "--now" ] && FORCE=1

# Every decision is written to this log, so you can always see why it did or did not speak
LOG="$HOME/announcements.log"
log() { echo "$(date '+%Y-%m-%d %H:%M:%S') [greeting] $1" >> "$LOG" 2>/dev/null; }

# ---------- helpers ----------

screen_locked() {
    ioreg -n Root -d1 2>/dev/null | grep -qi 'CGSSessionScreenIsLocked.\{0,5\}Yes'
}

in_call() {
    pmset -g assertions 2>/dev/null | grep -qiE 'call in progress|in a meeting|zoom\.us|FaceTime|Webex'
}

# Prints the transport of the current output device (e.g. "Built-in", "USB", "Bluetooth")
output_transport() {
    system_profiler SPAudioDataType 2>/dev/null | awk '
        /^        [^ ].*:$/ { if (def && tr != "") { print tr; found = 1; exit } def = 0; tr = "" }
        /Default Output Device: Yes/ { def = 1 }
        /Transport:/ { sub(/.*Transport: /, ""); tr = $0 }
        END { if (!found && def && tr != "") print tr }'
}

set_volume_if_external() {
    local transport
    transport=$(output_transport)
    if [ -n "$transport" ] && [ "$transport" != "Built-in" ]; then
        osascript -e "set volume output volume $VOLUME"
    fi
}

speak() {
    if say -v '?' 2>/dev/null | grep -q "^$VOICE "; then
        say -v "$VOICE" -r "$RATE" "$1"
    else
        say -r "$RATE" "$1"
    fi
}

notify() {  # $1 = body, $2 = title (passed safely, so quotes in text never break it)
    osascript -e 'on run argv' \
              -e 'display notification (item 1 of argv) with title (item 2 of argv)' \
              -e 'end run' "$1" "$2" >/dev/null 2>&1
}

# ---------- 1. Stay silent while the screen is locked ----------
if screen_locked; then
    log "skipped: screen is locked"
    exit 0
fi

# ---------- 2. Only one copy of this script at a time ----------
if ! mkdir "$LOCK_DIR" 2>/dev/null; then
    # a lock older than 5 minutes is leftover from a crash, clear it
    if [ -n "$(find "$LOCK_DIR" -maxdepth 0 -mmin +5 2>/dev/null)" ]; then
        rmdir "$LOCK_DIR" 2>/dev/null
        mkdir "$LOCK_DIR" 2>/dev/null || { log "skipped: another copy is running"; exit 0; }
    else
        log "skipped: another copy is running"
        exit 0
    fi
fi
trap 'rmdir "$LOCK_DIR" 2>/dev/null' EXIT

# ---------- 3. Respect the gap (GAP_SECONDS, 0 = no limit) ----------
NOW=$(date +%s)
if [ "$FORCE" -eq 0 ] && [ -f "$LAST_GREETED" ]; then
    LAST=$(cat "$LAST_GREETED" 2>/dev/null)
    case "$LAST" in ''|*[!0-9]*) LAST=0 ;; esac
    if [ $((NOW - LAST)) -lt "$GAP_SECONDS" ]; then
        log "skipped: only $((NOW - LAST))s since the last announcement (need $GAP_SECONDS)"
        exit 0
    fi
fi

# ---------- 4. Build ONE message ----------
HOUR=$(date +%-H)
TIME=$(date +"%-I:%M %p")
DAY=$(date +"%A")
DATE=$(date +"%-d")
MONTH=$(date +"%B")

QUOTES=(
    "Stop waiting for the right moment. This is it. Go!"
    "The task is not going to do itself. Start now!"
    "Done is better than perfect. Start before you are ready!"
    "Every minute you delay is a minute stolen from your future self!"
    "You have been thinking about it long enough. Do it now!"
    "The best time to start was yesterday. The next best time is right now!"
    "Stop planning and start doing. Plans mean nothing without action!"
    "One minute of action beats one hour of thinking. Move!"
    "Procrastination is just fear in disguise. Push through it now!"
    "Motivation does not come before action. Action comes first. Go!"
    "You do not need more time. You need to start with the time you have!"
    "The task feels bigger in your head than it is in reality. Begin and see!"
    "Stop waiting to feel ready. You never will. Start anyway!"
    "The pain of discipline is nothing compared to the pain of regret!"
    "Do not wait for inspiration. Start working and inspiration will find you!"
    "You are not tired. You are avoiding it. Start and the energy will come!"
    "The hardest part is starting. Just start. Everything else follows!"
    "Imperfect action beats perfect inaction every time!"
    "Five minutes of doing beats five hours of planning. Go!"
    "Do the hard thing first and the rest of the day will feel easy!"
)
QUOTE=${QUOTES[$RANDOM % ${#QUOTES[@]}]}

IS_MORNING_FIRST=0
INCLUDE_QUOTE=1

if [ "$HOUR" -eq 0 ]; then
    # 12 AM: late night
    INCLUDE_QUOTE=0
    TITLE="Late night Ahlad 😴"
    MESSAGE="Sleep, it is late night. Take rest and wake up fresh tomorrow. It is $TIME, $DAY, $DATE $MONTH."
elif [ "$HOUR" -le 5 ]; then
    # 1 AM to 5 AM: early morning
    INCLUDE_QUOTE=0
    TITLE="Too early Ahlad 🌙"
    MESSAGE="It is too early in the morning, Ahlad. It is $TIME, $DAY, $DATE $MONTH."
elif [ "$HOUR" -le 11 ]; then
    # 6 AM to 11 AM: morning
    TITLE="Good morning Ahlad! ☀️"
    if [ ! -f "$MORNING_MARKER" ]; then
        IS_MORNING_FIRST=1
        MESSAGE="Good morning Ahlad! Today is $DAY, $DATE $MONTH and the time is $TIME. Before you start your day, drink some water, grab a good book, and make yourself a nice cup of tea."
    else
        MESSAGE="Good morning Ahlad! It is $TIME, $DAY, $DATE $MONTH."
    fi
elif [ "$HOUR" -le 14 ]; then
    # 12 PM to 2:59 PM: afternoon
    TITLE="Good afternoon Ahlad! 🌤️"
    MESSAGE="Good afternoon Ahlad! It is $TIME, $DAY, $DATE $MONTH."
elif [ "$HOUR" -le 21 ]; then
    # 3 PM to 9:59 PM: evening
    TITLE="Good evening Ahlad! 🌆"
    MESSAGE="Good evening Ahlad! It is $TIME, $DAY, $DATE $MONTH."
else
    # 10 PM to 11:59 PM: night
    TITLE="Good night Ahlad! 🌙"
    MESSAGE="Good night Ahlad! It is $TIME, $DAY, $DATE $MONTH."
fi

if [ "$INCLUDE_QUOTE" -eq 1 ]; then
    SPOKEN="$MESSAGE Ahlad, $QUOTE"
    BODY="$MESSAGE $QUOTE"
else
    SPOKEN="$MESSAGE"
    BODY="$MESSAGE"
fi

# ---------- 5. Announce ----------
if in_call; then
    log "in a call: notification only, no voice"
    # you are in a call: show the text only, no voice
    notify "$BODY" "$TITLE"
    echo "$NOW" > "$LAST_GREETED"
    exit 0
fi

set_volume_if_external
notify "$BODY" "$TITLE"

# only mark as "greeted" if the voice really played
if speak "$SPOKEN"; then
    log "announced: $TITLE"
    echo "$NOW" > "$LAST_GREETED"
    [ "$IS_MORNING_FIRST" -eq 1 ] && touch "$MORNING_MARKER"
else
    log "voice failed to play, so this was not counted as announced"
fi
