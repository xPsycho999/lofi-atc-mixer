#!/bin/bash

# ==========================================
# ABHÄNGIGKEITEN (Dependency Check)
# ==========================================
REQUIRED_DEPS=(mpv yt-dlp fzf socat)
MISSING_DEPS=()
for dep in "${REQUIRED_DEPS[@]}"; do
    command -v "$dep" &> /dev/null || MISSING_DEPS+=("$dep")
done
if [ "${#MISSING_DEPS[@]}" -gt 0 ]; then
    echo "❌ Error / Fehler: Missing / Fehlende Abhängigkeiten: ${MISSING_DEPS[*]}"
    echo "   sudo pacman -S ${MISSING_DEPS[*]}"
    exit 1
fi

# ==========================================
# KONFIGURATION (Config Dir, Custom Streams, Saved State)
# ==========================================
CONFIG_DIR="$HOME/.config/lofi-atc"
STREAMS_FILE="$CONFIG_DIR/streams.conf"
STATE_FILE="$CONFIG_DIR/state.conf"
mkdir -p "$CONFIG_DIR"

# ==========================================
# SPRACHAUSWAHL (Language Selection)
# ==========================================
declare -A LANGS=(
    ["🇩🇪 Deutsch"]="de"
    ["🇬🇧 English"]="en"
)

LANG_MENU=$(printf "%s\n" "${!LANGS[@]}" | sort -r | fzf --prompt="🌐 Select Language / Sprache wählen (ESC to exit): " --border=rounded --height=20% --color=bg+:#2e3440,fg+:#d8dee9,hl+:#88c0d0,prompt:#b48ead,pointer:#bf616a)
[[ -z "$LANG_MENU" ]] && exit 0
LANG_SEL="${LANGS[$LANG_MENU]}"

# ==========================================
# ÜBERSETZUNGEN (Translations)
# ==========================================
declare -A MUSIC_STREAMS
declare -A AMBIENCE_STREAMS
declare -A ATC_STREAMS=(
    ["🇺🇸 Los Angeles (LAX Tower)"]="http://d.liveatc.net/klax_twr"
    ["🇺🇸 New York (JFK Tower)"]="http://d.liveatc.net/kjfk_twr"
    ["🇺🇸 Atlanta (ATL Tower)"]="http://d.liveatc.net/katl_twr"
    ["🇺🇸 San Francisco (SFO Tower)"]="http://d.liveatc.net/ksfo_twr"
)

if [ "$LANG_SEL" == "de" ]; then
    # Deutsche UI-Texte
    T_PR_MUSIC="🎵 Wähle deinen Vibe (ESC zum Beenden): "
    T_PR_AMB="🌧️ Wähle deine Ambience (ESC zum Beenden): "
    T_PR_ATC="✈️  Wähle deinen Tower (ESC zum Beenden): "
    T_CTRL_TITLE="STEUERUNG:"
    T_CTRL_MUSIC="Musik lauter/leiser"
    T_CTRL_AMB="Ambience lauter/leiser"
    T_CTRL_ATC="ATC lauter/leiser"
    T_CTRL_VHF="Musik-Filter wechseln (VHF/Vinyl/AM/Unterwasser)"
    T_CTRL_MUTE="ATC stumm schalten (Mute)"
    T_CTRL_QUIT="Zurück zum Menü"
    T_STAT_MUS="Musik"
    T_STAT_ATC="ATC"
    T_VIS_START="(Visualizer startet...)"
    T_VIS_NONE="(cava nicht installiert)"
    T_BYE="\n👋 Ciao! Guten Flug!"
    T_PENDING="[Warten auf Auswahl...]"
    T_RESUME_LABEL="Letzte Session fortsetzen"
    T_NEW_SESSION="🆕 Neue Session"
    T_PR_RESUME="▶️  Fortsetzen oder neu starten? (ESC für neu): "
    T_SESSION_STATS="⏱️  Gehört: %d Minuten"

    MUSIC_STREAMS=(
        ["🎧 Lofi Girl (Klassiker)"]="https://www.youtube.com/@LofiGirl/live"
        ["🌃 Synthwave / Retrowave"]="https://www.youtube.com/watch?v=4xDzrJKXOOY"
        ["🎷 Chillhop Radio"]="https://www.youtube.com/watch?v=5yx6BWlEVcY"
        ["☕ Jazz / Bossa Nova"]="https://www.youtube.com/watch?v=nOa1kTGU5pU"
    )
    AMBIENCE_STREAMS=(
        ["🚫 Keine (Stumm)"]="NONE"
        ["🌧️ Sanfter Regen"]="https://www.youtube.com/watch?v=PhDPj2sfKm0"
        ["✈️ Flugzeug Kabine"]="https://www.youtube.com/watch?v=co7KgV2edvI"
    )
else
    # English UI Texts
    T_PR_MUSIC="🎵 Choose your Vibe (ESC to exit): "
    T_PR_AMB="🌧️ Choose your Ambience (ESC to exit): "
    T_PR_ATC="✈️  Choose your Tower (ESC to exit): "
    T_CTRL_TITLE="CONTROLS:"
    T_CTRL_MUSIC="Music Volume Up/Down"
    T_CTRL_AMB="Ambience Volume Up/Down"
    T_CTRL_ATC="ATC Volume Up/Down"
    T_CTRL_VHF="Cycle Music Filter (VHF/Vinyl/AM/Underwater)"
    T_CTRL_MUTE="Mute/Unmute ATC"
    T_CTRL_QUIT="Return to Menu"
    T_STAT_MUS="Music"
    T_STAT_ATC="ATC"
    T_VIS_START="(Visualizer starting...)"
    T_VIS_NONE="(cava not installed)"
    T_BYE="\n👋 Bye! Have a safe flight!"
    T_PENDING="[Waiting for selection...]"
    T_RESUME_LABEL="Resume last session"
    T_NEW_SESSION="🆕 New Session"
    T_PR_RESUME="▶️  Resume or start new? (ESC for new): "
    T_SESSION_STATS="⏱️  Listened: %d minutes"

    MUSIC_STREAMS=(
        ["🎧 Lofi Girl (Classic)"]="https://www.youtube.com/@LofiGirl/live"
        ["🌃 Synthwave / Retrowave"]="https://www.youtube.com/watch?v=4xDzrJKXOOY"
        ["🎷 Chillhop Radio"]="https://www.youtube.com/watch?v=5yx6BWlEVcY"
        ["☕ Jazz / Bossa Nova"]="https://www.youtube.com/watch?v=nOa1kTGU5pU"
    )
    AMBIENCE_STREAMS=(
        ["🚫 None (Mute)"]="NONE"
        ["🌧️ Soft Rain"]="https://www.youtube.com/watch?v=PhDPj2sfKm0"
        ["✈️ Airplane Cabin"]="https://www.youtube.com/watch?v=co7KgV2edvI"
    )
fi

# Benutzerdefinierte Streams einbinden (fügt Einträge zu obigen Arrays hinzu)
if [[ ! -f "$STREAMS_FILE" ]]; then
    cat <<'EOF' > "$STREAMS_FILE"
# lofi-atc-mixer custom streams
# Uncomment and edit to add your own entries. They show up in the fzf
# menus alongside the built-in ones, regardless of chosen UI language.
#
# MUSIC_STREAMS["🎸 My Custom Stream"]="https://www.youtube.com/watch?v=XXXXXXXXXXX"
# AMBIENCE_STREAMS["🔥 Fireplace"]="https://www.youtube.com/watch?v=XXXXXXXXXXX"
# ATC_STREAMS["🇩🇪 Frankfurt (FRA Tower)"]="http://d.liveatc.net/eddf_twr"
EOF
fi
source "$STREAMS_FILE"

# ==========================================
# SYSTEM SETUP & FUNKTIONEN
# ==========================================
SOCK_MUSIC="/tmp/lofi-atc-music.sock"
SOCK_AMB="/tmp/lofi-atc-amb.sock"
SOCK_ATC="/tmp/lofi-atc-atc.sock"

# Cava & Status Setup
FIFO_CAVA="/tmp/lofi-cava.fifo"
FILE_CAVA="/tmp/lofi-cava.state"
CONF_CAVA="/tmp/lofi-cava.conf"
FILE_STATUS="/tmp/lofi-status.env"

SPIN_CHARS=('/' '-' '\' '|')
LOOP_COUNT=0

# Musik-Filter-Presets, zyklisch mit [F]
FILTER_NAMES=("OFF" "VHF" "VINYL" "AM" "UNDERWATER")
FILTER_AF=("" "highpass=f=400,lowpass=f=3000" "lowpass=f=5000,highpass=f=80" "highpass=f=500,lowpass=f=2500" "lowpass=f=300")

# Nach wie vielen aufeinanderfolgenden [FAIL]-Sekunden ein Stream neu gestartet wird
RESTART_THRESHOLD=8

# Hörzeit-Statistik
TOTAL_SECONDS=0
SESSION_ACTIVE=0
SESSION_START=0

# MPRIS-Integration: nur aktiv, wenn das AUR-Paket 'mpv-mpris' bereits installiert ist
MPRIS_ARGS=()
if command -v pacman &> /dev/null && pacman -Qq mpv-mpris &> /dev/null; then
    MPRIS_SO=$(pacman -Ql mpv-mpris 2>/dev/null | awk '{print $2}' | grep -m1 '\.so$')
    [[ -n "$MPRIS_SO" ]] && MPRIS_ARGS=(--script="$MPRIS_SO")
fi

# Funktion zum sauberen Beenden der Hintergrundprozesse
cleanup_streams() {
    [[ -n "$PID_MUSIC" ]] && kill "$PID_MUSIC" 2>/dev/null
    [[ -n "$PID_AMB" ]] && kill "$PID_AMB" 2>/dev/null
    [[ -n "$PID_ATC" ]] && kill "$PID_ATC" 2>/dev/null
    [[ -n "$PID_CAVA" ]] && kill "$PID_CAVA" 2>/dev/null
    [[ -n "$PID_READER" ]] && kill "$PID_READER" 2>/dev/null
    [[ -n "$PID_STAT" ]] && kill "$PID_STAT" 2>/dev/null
    rm -f "$SOCK_MUSIC" "$SOCK_AMB" "$SOCK_ATC" "$FIFO_CAVA" "$FILE_CAVA" "$CONF_CAVA" "$FILE_STATUS"
}

# Merkt sich die aktuelle Kombination + Lautstärken für "Resume last session"
save_state() {
    [[ -z "$MUSIC_URL" ]] && return
    cat <<EOF > "$STATE_FILE"
SAVED_MUSIC_CHOICE="$MUSIC_CHOICE"
SAVED_MUSIC_URL="$MUSIC_URL"
SAVED_AMB_CHOICE="$AMB_CHOICE"
SAVED_AMB_URL="$AMB_URL"
SAVED_ATC_CHOICE="$ATC_CHOICE"
SAVED_ATC_URL="$ATC_URL"
SAVED_VOL_MUSIC=$VOL_MUSIC
SAVED_VOL_AMB=$VOL_AMB
SAVED_VOL_ATC=$VOL_ATC
EOF
}

# Addiert die Dauer der laufenden Session zur Gesamt-Hörzeit
accumulate_session_time() {
    if [[ "$SESSION_ACTIVE" -eq 1 ]]; then
        TOTAL_SECONDS=$(( TOTAL_SECONDS + $(date +%s) - SESSION_START ))
        SESSION_ACTIVE=0
    fi
}

on_exit() {
    save_state
    accumulate_session_time
    cleanup_streams
    clear
    if [[ "$TOTAL_SECONDS" -gt 0 ]]; then
        printf "$T_SESSION_STATS\n" "$(( TOTAL_SECONDS / 60 ))"
    fi
    echo -e "$T_BYE"
    exit
}

# Erzeugt eine horizontale Rahmenlinie, die sich an die Terminalbreite anpasst
box_border() {
    local cols bw border
    cols=$(tput cols 2>/dev/null || echo 42)
    bw=$(( cols - 4 ))
    (( bw > 60 )) && bw=60
    (( bw < 20 )) && bw=20
    printf -v border '%*s' "$bw" ''
    echo "${border// /─}"
}

# Dynamischer Header Renderer
print_header() {
    clear
    local border
    border=$(box_border)
    echo -e "${C_SEC}           __|__${C_RST}"
    echo -e "${C_MAIN}  --@--@--(_)--@--@--${C_RST}"
    echo -e "${C_MAIN}┌${border}┐${C_RST}"
    echo -e "${C_MAIN}│${C_RST} 🎵 ${C_SEC}${1}${C_RST}"
    echo -e "${C_MAIN}│${C_RST} 🌧️ ${C_SEC}${2}${C_RST}"
    echo -e "${C_MAIN}│${C_RST} ✈️  ${C_SEC}${3}${C_RST}"
    echo -e "${C_MAIN}└${border}┘${C_RST}"
}

# Rendert Header + Steuerung + Platzhalterzeilen für draw_ui (initial & bei Resize)
render_session_screen() {
    print_header "$MUSIC_CHOICE" "$AMB_CHOICE" "$ATC_CHOICE"
    echo -e " \e[1m$T_CTRL_TITLE\e[0m"
    echo -e " [\e[1;33mW / S\e[0m] $T_CTRL_MUSIC"
    echo -e " [\e[1;33mE / D\e[0m] $T_CTRL_AMB"
    echo -e " [\e[1;33m↑ / ↓\e[0m] $T_CTRL_ATC"
    echo -e " [\e[1;35m  F  \e[0m] $T_CTRL_VHF"
    echo -e " [\e[1;31m  M  \e[0m] $T_CTRL_MUTE"
    echo -e " [\e[1;31m  Q  \e[0m] $T_CTRL_QUIT"
    echo -e "${C_MAIN}└$(box_border)┘${C_RST}"
    # Platzhalter für Visualizer & Status (siehe draw_ui Cursor-Logik)
    echo ""
    echo ""
    # Konsole-Tab-Titel
    echo -en "\e]0;🎵 ${MUSIC_CHOICE} | ✈ ${ATC_CHOICE}\a"
}

# Diese Funktion überprüft asynchron die Verbindung (Live/Buffering/Offline)
get_status_raw() {
    local sock="$1"
    if [[ ! -S "$sock" ]]; then
        echo -en "\e[1;31m[FAIL]\e[0m"
        return
    fi
    local res
    res=$(timeout 0.2 socat - "$sock" <<< '{ "command": ["get_property", "core-idle"] }' 2>/dev/null)

    if [[ -z "$res" ]]; then
        echo -en "\e[1;31m[FAIL]\e[0m"
    elif [[ "$res" == *'"data":false'* ]]; then
        echo -en "\e[1;32m[LIVE]\e[0m"
    else
        echo -en "\e[1;33m[LOAD_SPIN]\e[0m"
    fi
}

# Erzeugt einen kleinen Balken-Indikator für Lautstärken (0-130%)
vol_bar() {
    local pct="$1" width=10 filled empty f e
    (( pct < 0 )) && pct=0
    (( pct > 130 )) && pct=130
    filled=$(( pct * width / 130 ))
    empty=$(( width - filled ))
    printf -v f '%*s' "$filled" ''
    printf -v e '%*s' "$empty" ''
    echo "${f// /█}${e// /░}"
}

# Sanftes Ein-/Ausblenden der Lautstärke (läuft im Hintergrund, blockiert nicht)
fade_volume() {
    local sock="$1" from="$2" to="$3"
    (
        local steps=8 i v
        for ((i=1; i<=steps; i++)); do
            v=$(( from + (to - from) * i / steps ))
            echo "{ \"command\": [\"set_property\", \"volume\", $v] }" | socat - "$sock" >/dev/null 2>&1
            sleep 0.03
        done
    ) &
}

# Wartet auf einen frisch gestarteten mpv-Socket und blendet dann sanft ein
wait_for_socket_then_fade() {
    local sock="$1" target="$2"
    (
        local tries=0
        while [[ ! -S "$sock" && $tries -lt 50 ]]; do
            sleep 0.1
            ((tries++))
        done
        [[ -S "$sock" ]] || exit 0
        local steps=10 i v
        for ((i=1; i<=steps; i++)); do
            v=$(( target * i / steps ))
            echo "{ \"command\": [\"set_property\", \"volume\", $v] }" | socat - "$sock" >/dev/null 2>&1
            sleep 0.05
        done
    ) &
}

# Startet einen mpv-Layer neu (self-healing bei wiederholtem [FAIL])
restart_stream() {
    local url="$1" vol="$2" sock="$3" pidvar="$4"
    shift 4
    local old_pid="${!pidvar}"
    [[ -n "$old_pid" ]] && kill "$old_pid" 2>/dev/null
    rm -f "$sock"
    mpv --no-video --volume="$vol" --input-ipc-server="$sock" "$@" "$url" > /dev/null 2>&1 &
    printf -v "$pidvar" '%s' "$!"
}

# Wertet die RESTART_*-Flags aus dem Status-Worker aus und startet betroffene Layer neu
handle_auto_recovery() {
    local r_music="$1" r_atc="$2" r_amb="$3"

    if [[ "$r_music" == "1" && "$RESTART_MUSIC_ACKED" != "1" ]]; then
        restart_stream "$MUSIC_URL" "$VOL_MUSIC" "$SOCK_MUSIC" PID_MUSIC "${MPRIS_ARGS[@]}"
        if [[ "$FILTER_IDX" -gt 0 ]]; then
            ( sleep 1; echo "{ \"command\": [\"set_property\", \"af\", \"${FILTER_AF[$FILTER_IDX]}\"] }" | socat - "$SOCK_MUSIC" >/dev/null 2>&1 ) &
        fi
        RESTART_MUSIC_ACKED=1
    elif [[ "$r_music" != "1" ]]; then
        RESTART_MUSIC_ACKED=0
    fi

    if [[ "$r_atc" == "1" && "$RESTART_ATC_ACKED" != "1" ]]; then
        restart_stream "$ATC_URL" "$VOL_ATC" "$SOCK_ATC" PID_ATC
        if [[ "$MUTE_ATC" -eq 1 ]]; then
            ( sleep 1; echo '{ "command": ["set_property", "mute", true] }' | socat - "$SOCK_ATC" >/dev/null 2>&1 ) &
        fi
        RESTART_ATC_ACKED=1
    elif [[ "$r_atc" != "1" ]]; then
        RESTART_ATC_ACKED=0
    fi

    if [[ "$AMB_URL" != "NONE" ]]; then
        if [[ "$r_amb" == "1" && "$RESTART_AMB_ACKED" != "1" ]]; then
            restart_stream "$AMB_URL" "$VOL_AMB" "$SOCK_AMB" PID_AMB
            RESTART_AMB_ACKED=1
        elif [[ "$r_amb" != "1" ]]; then
            RESTART_AMB_ACKED=0
        fi
    fi
}

# Setzt die Header-Farbpalette passend zum Musik-Genre
apply_music_theme() {
    case "$1" in
        *"Synthwave"*)
            C_MAIN="\e[38;5;201m" # Neon Pink
            C_SEC="\e[38;5;51m"   # Cyan
            ;;
        *"Lofi"*)
            C_MAIN="\e[38;5;150m" # Pastel Green
            C_SEC="\e[38;5;183m"  # Pastel Purple
            ;;
        *"Chillhop"*)
            C_MAIN="\e[38;5;214m" # Orange
            C_SEC="\e[38;5;220m"  # Yellow
            ;;
        *"Jazz"*)
            C_MAIN="\e[38;5;137m" # Brown
            C_SEC="\e[38;5;178m"  # Gold
            ;;
    esac
}

draw_ui() {
    LOOP_COUNT=$(( (LOOP_COUNT + 1) % 1000 ))
    local spin_idx=$(( (LOOP_COUNT / 4) % 4 ))
    local spin_char="${SPIN_CHARS[$spin_idx]}"

    local STAT_MUSIC="\e[1;33m[LOAD_SPIN]\e[0m"
    local STAT_ATC="\e[1;33m[LOAD_SPIN]\e[0m"
    local STAT_AMB="\e[1;33m[LOAD_SPIN]\e[0m"
    local CLOCK_STR="--:--:--Z"
    local RESTART_MUSIC=0 RESTART_ATC=0 RESTART_AMB=0
    if [[ -f "$FILE_STATUS" ]]; then
        source "$FILE_STATUS" 2>/dev/null
    fi

    local stat_music="${STAT_MUSIC//LOAD_SPIN/LOAD $spin_char}"
    local stat_atc="${STAT_ATC//LOAD_SPIN/LOAD $spin_char}"
    local stat_amb="${STAT_AMB//LOAD_SPIN/LOAD $spin_char}"

    handle_auto_recovery "$RESTART_MUSIC" "$RESTART_ATC" "$RESTART_AMB"

    local vis_str="   $T_VIS_START"
    if [[ -n "$PID_CAVA" && -f "$FILE_CAVA" ]]; then
        local raw_data bars b
        raw_data=$(< "$FILE_CAVA")
        IFS=';' read -ra bars <<< "$raw_data"
        vis_str=""
        local vis_chars=(' ' '▂' '▃' '▄' '▅' '▆' '▇' '█')
        for b in "${bars[@]}"; do
            [[ "$b" =~ ^[0-7]$ ]] && vis_str+="${vis_chars[$b]}"
        done
        vis_str=$(printf "%-*s" "${CAVA_BARS:-36}" "$vis_str")
    elif ! command -v cava &> /dev/null; then
        vis_str="   $T_VIS_NONE"
    fi

    local hl="" rst="\e[0m"

    # Musik-Segment
    [[ "$LAST_ADJ" == "MUSIC" ]] && (( SECONDS - LAST_ADJ_AT <= 1 )) && hl="\e[7m"
    local seg_music
    seg_music=$(printf "🎵 %s: %b%3d%%\e[0m [%s]%b %s" "$T_STAT_MUS" "$hl" "$VOL_MUSIC" "$(vol_bar "$VOL_MUSIC")" "$rst" "$stat_music")
    [[ "$FILTER_IDX" -gt 0 ]] && seg_music+=" \e[1;35m[${FILTER_NAMES[$FILTER_IDX]}]\e[0m"

    # Ambience-Segment
    hl=""
    [[ "$LAST_ADJ" == "AMB" ]] && (( SECONDS - LAST_ADJ_AT <= 1 )) && hl="\e[7m"
    local seg_amb
    if [[ "$AMB_URL" != "NONE" ]]; then
        seg_amb=$(printf "🌧️ %b%3d%%\e[0m [%s]%b %s" "$hl" "$VOL_AMB" "$(vol_bar "$VOL_AMB")" "$rst" "$stat_amb")
    else
        seg_amb="🌧️ \e[1;30m[OFF]\e[0m"
    fi

    # ATC-Segment
    hl=""
    [[ "$LAST_ADJ" == "ATC" ]] && (( SECONDS - LAST_ADJ_AT <= 1 )) && hl="\e[7m"
    local atc_vol_str
    if [ "$MUTE_ATC" -eq 1 ]; then
        atc_vol_str="\e[1;31m[MUTED]\e[0m"
    else
        atc_vol_str=$(printf "%3d%%" "$VOL_ATC")
    fi
    local seg_atc
    seg_atc=$(printf "✈️ %s: %b%-15b\e[0m [%s]%b %s" "$T_STAT_ATC" "$hl" "$atc_vol_str" "$(vol_bar "$VOL_ATC")" "$rst" "$stat_atc")

    printf "\r\e[1A\e[K %b %s \e[0m\n\e[K${C_MAIN}>> Status:\e[0m %b  |  %b  |  %b  |  🕐 %s" \
        "${C_SEC}" "$vis_str" "$seg_music" "$seg_amb" "$seg_atc" "$CLOCK_STR"
}

trap on_exit EXIT
RESIZED=0
trap 'RESIZED=1' SIGWINCH

# ==========================================
# GESPEICHERTE SESSION (Resume Last Session)
# ==========================================
DO_RESUME=0
if [[ -f "$STATE_FILE" ]]; then
    source "$STATE_FILE" 2>/dev/null
    if [[ -n "$SAVED_MUSIC_URL" && -n "$SAVED_AMB_URL" && -n "$SAVED_ATC_URL" ]]; then
        RESUME_LABEL="▶️  $T_RESUME_LABEL: $SAVED_MUSIC_CHOICE + $SAVED_AMB_CHOICE + $SAVED_ATC_CHOICE"
        RESUME_PICK=$(printf "%s\n%s\n" "$RESUME_LABEL" "$T_NEW_SESSION" | fzf --prompt="$T_PR_RESUME" --border=rounded --height=20% --color=bg+:#2e3440,fg+:#d8dee9,hl+:#88c0d0,prompt:#b48ead,pointer:#bf616a)
        [[ "$RESUME_PICK" == "$RESUME_LABEL" ]] && DO_RESUME=1
    fi
fi

# ==========================================
# HAUPTSCHLEIFE (Main Loop)
# ==========================================
while true; do
    # Default Farben für das Menü (Bevor Musik gewählt wird)
    C_MAIN="\e[1;36m"
    C_SEC="\e[1;35m"
    C_RST="\e[0m"

    if [[ "$DO_RESUME" -eq 1 ]]; then
        MUSIC_CHOICE="$SAVED_MUSIC_CHOICE"
        MUSIC_URL="$SAVED_MUSIC_URL"
        AMB_CHOICE="$SAVED_AMB_CHOICE"
        AMB_URL="$SAVED_AMB_URL"
        ATC_CHOICE="$SAVED_ATC_CHOICE"
        ATC_URL="$SAVED_ATC_URL"
        VOL_MUSIC="${SAVED_VOL_MUSIC:-50}"
        VOL_AMB="${SAVED_VOL_AMB:-50}"
        VOL_ATC="${SAVED_VOL_ATC:-80}"
        DO_RESUME=0
        apply_music_theme "$MUSIC_CHOICE"
    else
        # 1. Auswahl Musik
        print_header "$T_PENDING" "$T_PENDING" "$T_PENDING"
        MUSIC_CHOICE=$(printf "%s\n" "${!MUSIC_STREAMS[@]}" | sort | fzf --prompt="$T_PR_MUSIC" --border=rounded --height=40% --color=bg+:#2e3440,fg+:#d8dee9,hl+:#88c0d0,prompt:#b48ead,pointer:#bf616a)
        [[ -z "$MUSIC_CHOICE" ]] && break
        MUSIC_URL="${MUSIC_STREAMS[$MUSIC_CHOICE]}"

        apply_music_theme "$MUSIC_CHOICE"

        # 2. Auswahl Ambience
        print_header "$MUSIC_CHOICE" "$T_PENDING" "$T_PENDING"
        AMB_CHOICE=$(printf "%s\n" "${!AMBIENCE_STREAMS[@]}" | sort | fzf --prompt="$T_PR_AMB" --border=rounded --height=40% --color=bg+:#2e3440,fg+:#d8dee9,hl+:#81a1c1,prompt:#81a1c1,pointer:#bf616a)
        [[ -z "$AMB_CHOICE" ]] && break
        AMB_URL="${AMBIENCE_STREAMS[$AMB_CHOICE]}"

        # 3. Auswahl ATC
        print_header "$MUSIC_CHOICE" "$AMB_CHOICE" "$T_PENDING"
        ATC_CHOICE=$(printf "%s\n" "${!ATC_STREAMS[@]}" | sort | fzf --prompt="$T_PR_ATC" --border=rounded --height=40% --color=bg+:#2e3440,fg+:#d8dee9,hl+:#88c0d0,prompt:#a3be8c,pointer:#bf616a)
        [[ -z "$ATC_CHOICE" ]] && break
        ATC_URL="${ATC_STREAMS[$ATC_CHOICE]}"

        VOL_MUSIC=50
        VOL_AMB=50
        VOL_ATC=80
    fi

    # Reset Variablen
    MUTE_ATC=0
    FILTER_IDX=0
    RESTART_MUSIC_ACKED=0
    RESTART_ATC_ACKED=0
    RESTART_AMB_ACKED=0
    LAST_ADJ=""
    LAST_ADJ_AT=0
    cleanup_streams

    # ==========================================
    # CAVA TUNING & SETUP
    # ==========================================
    CAVA_BARS=36
    if command -v cava &> /dev/null; then
        COLS_NOW=$(tput cols 2>/dev/null || echo 60)
        CAVA_BARS=$(( COLS_NOW - 10 ))
        (( CAVA_BARS > 60 )) && CAVA_BARS=60
        (( CAVA_BARS < 10 )) && CAVA_BARS=10

        rm -f "$FIFO_CAVA" "$FILE_CAVA"
        mkfifo "$FIFO_CAVA"

        cat <<EOF > "$CONF_CAVA"
[general]
framerate = 40
bars = $CAVA_BARS
[smoothing]
monstercat = 1
noise_reduction = 0.5
[output]
method = raw
raw_target = $FIFO_CAVA
data_format = ascii
ascii_max_range = 7
bar_delimiter = 59
EOF

        cava -p "$CONF_CAVA" >/dev/null 2>&1 &
        PID_CAVA=$!

        (
            while read -r line; do
                echo "$line" > "$FILE_CAVA"
            done < "$FIFO_CAVA"
        ) &
        PID_READER=$!
    fi

    # Finaler Screen Render mit Steuerung
    render_session_screen

    # Streams starten (Fade-In statt hartem Einsatz)
    mpv --no-video --volume=0 --input-ipc-server="$SOCK_MUSIC" "${MPRIS_ARGS[@]}" "$MUSIC_URL" > /dev/null 2>&1 &
    PID_MUSIC=$!
    wait_for_socket_then_fade "$SOCK_MUSIC" "$VOL_MUSIC"

    if [[ "$AMB_URL" != "NONE" ]]; then
        mpv --no-video --volume=0 --input-ipc-server="$SOCK_AMB" "$AMB_URL" > /dev/null 2>&1 &
        PID_AMB=$!
        wait_for_socket_then_fade "$SOCK_AMB" "$VOL_AMB"
    fi

    mpv --no-video --volume=0 --input-ipc-server="$SOCK_ATC" "$ATC_URL" > /dev/null 2>&1 &
    PID_ATC=$!
    wait_for_socket_then_fade "$SOCK_ATC" "$VOL_ATC"

    SESSION_START=$(date +%s)
    SESSION_ACTIVE=1
    save_state

    # Status-Worker im Hintergrund (Status, Auto-Recovery, Uhrzeit)
    echo "STAT_MUSIC='\e[1;33m[LOAD_SPIN]\e[0m'; STAT_ATC='\e[1;33m[LOAD_SPIN]\e[0m'; STAT_AMB='\e[1;33m[LOAD_SPIN]\e[0m'; RESTART_MUSIC=0; RESTART_ATC=0; RESTART_AMB=0; CLOCK_STR='--:--:--Z'" > "$FILE_STATUS"
    (
        fail_music=0
        fail_atc=0
        fail_amb=0
        retry_music=0
        retry_atc=0
        retry_amb=0
        MAX_RETRIES=3
        while true; do
            s_m=$(get_status_raw "$SOCK_MUSIC")
            s_a=$(get_status_raw "$SOCK_ATC")
            s_amb="\e[1;30m[OFF]\e[0m"
            if [[ "$AMB_URL" != "NONE" ]]; then
                s_amb=$(get_status_raw "$SOCK_AMB")
            fi

            r_m=0; r_a=0; r_amb=0

            if (( retry_music >= MAX_RETRIES )); then
                s_m="\e[1;31m[DEAD]\e[0m"
            else
                if [[ "$s_m" == *FAIL* ]]; then ((fail_music++)); else fail_music=0; retry_music=0; fi
                if (( fail_music >= RESTART_THRESHOLD )); then r_m=1; fail_music=0; ((retry_music++)); fi
            fi

            if (( retry_atc >= MAX_RETRIES )); then
                s_a="\e[1;31m[DEAD]\e[0m"
            else
                if [[ "$s_a" == *FAIL* ]]; then ((fail_atc++)); else fail_atc=0; retry_atc=0; fi
                if (( fail_atc >= RESTART_THRESHOLD )); then r_a=1; fail_atc=0; ((retry_atc++)); fi
            fi

            if [[ "$AMB_URL" != "NONE" ]]; then
                if (( retry_amb >= MAX_RETRIES )); then
                    s_amb="\e[1;31m[DEAD]\e[0m"
                else
                    if [[ "$s_amb" == *FAIL* ]]; then ((fail_amb++)); else fail_amb=0; retry_amb=0; fi
                    if (( fail_amb >= RESTART_THRESHOLD )); then r_amb=1; fail_amb=0; ((retry_amb++)); fi
                fi
            fi

            cat <<EOF > "$FILE_STATUS"
STAT_MUSIC="$s_m"
STAT_ATC="$s_a"
STAT_AMB="$s_amb"
RESTART_MUSIC=$r_m
RESTART_ATC=$r_a
RESTART_AMB=$r_amb
CLOCK_STR="$(date -u +%H:%M:%SZ)"
EOF
            sleep 1
        done
    ) &
    PID_STAT=$!

    # ==========================================
    # LIVE-KONTROLLSCHLEIFE (Player Loop)
    # ==========================================
    while true; do
        if [[ "$RESIZED" -eq 1 ]]; then
            RESIZED=0
            render_session_screen
        fi

        if read -rsn1 -t 0.03 key; then
            case "$key" in
                $'\x1b') # Pfeiltasten
                    read -rsn2 -t 0.1 rest
                    case "$rest" in
                        '[A') # Hoch (ATC)
                            ((VOL_ATC < 130)) && VOL_ATC=$((VOL_ATC + 5))
                            LAST_ADJ="ATC"; LAST_ADJ_AT=$SECONDS
                            echo "{ \"command\": [\"set_property\", \"volume\", $VOL_ATC] }" | socat - "$SOCK_ATC" >/dev/null 2>&1
                            ;;
                        '[B') # Runter (ATC)
                            ((VOL_ATC > 0)) && VOL_ATC=$((VOL_ATC - 5))
                            LAST_ADJ="ATC"; LAST_ADJ_AT=$SECONDS
                            echo "{ \"command\": [\"set_property\", \"volume\", $VOL_ATC] }" | socat - "$SOCK_ATC" >/dev/null 2>&1
                            ;;
                    esac
                    ;;
                w|W) # Hoch (Musik)
                    ((VOL_MUSIC < 130)) && VOL_MUSIC=$((VOL_MUSIC + 5))
                    LAST_ADJ="MUSIC"; LAST_ADJ_AT=$SECONDS
                    echo "{ \"command\": [\"set_property\", \"volume\", $VOL_MUSIC] }" | socat - "$SOCK_MUSIC" >/dev/null 2>&1
                    ;;
                s|S) # Runter (Musik)
                    ((VOL_MUSIC > 0)) && VOL_MUSIC=$((VOL_MUSIC - 5))
                    LAST_ADJ="MUSIC"; LAST_ADJ_AT=$SECONDS
                    echo "{ \"command\": [\"set_property\", \"volume\", $VOL_MUSIC] }" | socat - "$SOCK_MUSIC" >/dev/null 2>&1
                    ;;
                e|E) # Hoch (Ambience)
                    if [[ "$AMB_URL" != "NONE" ]]; then
                        ((VOL_AMB < 130)) && VOL_AMB=$((VOL_AMB + 5))
                        LAST_ADJ="AMB"; LAST_ADJ_AT=$SECONDS
                        echo "{ \"command\": [\"set_property\", \"volume\", $VOL_AMB] }" | socat - "$SOCK_AMB" >/dev/null 2>&1
                    fi
                    ;;
                d|D) # Runter (Ambience)
                    if [[ "$AMB_URL" != "NONE" ]]; then
                        ((VOL_AMB > 0)) && VOL_AMB=$((VOL_AMB - 5))
                        LAST_ADJ="AMB"; LAST_ADJ_AT=$SECONDS
                        echo "{ \"command\": [\"set_property\", \"volume\", $VOL_AMB] }" | socat - "$SOCK_AMB" >/dev/null 2>&1
                    fi
                    ;;
                f|F) # Musik-Filter-Preset weiterschalten
                    FILTER_IDX=$(( (FILTER_IDX + 1) % ${#FILTER_NAMES[@]} ))
                    echo "{ \"command\": [\"set_property\", \"af\", \"${FILTER_AF[$FILTER_IDX]}\"] }" | socat - "$SOCK_MUSIC" >/dev/null 2>&1
                    ;;
                m|M) # Mute (ATC) mit sanftem Fade
                    if [ "$MUTE_ATC" -eq 0 ]; then
                        MUTE_ATC=1
                        fade_volume "$SOCK_ATC" "$VOL_ATC" 0
                    else
                        MUTE_ATC=0
                        fade_volume "$SOCK_ATC" 0 "$VOL_ATC"
                    fi
                    ;;
                q|Q) # Zurück zum Menü
                    save_state
                    accumulate_session_time
                    cleanup_streams
                    break
                    ;;
            esac
        fi

        draw_ui
    done
done
