#!/bin/sh
set -eu

KEY="/desktop/lipstick-jolla-home/events_screen_widgets"
KNOWN_LIBSTICK="/usr/share/lipstick-jolla-home-qt5/eventsview/PriceWidget.qml"
KNOWN_HARBOUR="/usr/share/harbour-straumr/eventsview/PriceWidget.qml"
RESTART=0

if [ "$#" -gt 1 ]; then
    printf 'Brug: %s [--genstart]\n' "$0" >&2
    exit 2
fi

case "${1:-}" in
    "") ;;
    --genstart) RESTART=1 ;;
    *)
        printf 'Brug: %s [--genstart]\n' "$0" >&2
        exit 2
        ;;
esac

for COMMAND in dconf awk cmp date mktemp; do
    if ! command -v "$COMMAND" >/dev/null 2>&1; then
        printf 'FEJL: %s blev ikke fundet. Ingen ændringer udført.\n' "$COMMAND" >&2
        exit 1
    fi
done

if [ "$RESTART" -eq 1 ] && ! command -v systemctl >/dev/null 2>&1; then
    printf 'FEJL: systemctl blev ikke fundet. Ingen ændringer udført.\n' >&2
    exit 1
fi

if [ -z "${HOME:-}" ]; then
    printf 'FEJL: HOME er ikke sat. Ingen ændringer udført.\n' >&2
    exit 1
fi

parse_list() {
    awk '
function fail(message) {
    print "FEJL: " message > "/dev/stderr"
    failed = 1
    exit 1
}
function skip_space(    c) {
    while (pos <= n) {
        c = substr(text, pos, 1)
        if (c != " " && c != "\t") return
        pos++
    }
}
NR > 1 { fail("listen skal være på én linje") }
NR == 1 {
    text = $0
    sub(/^[ \t]+/, "", text)
    sub(/[ \t]+$/, "", text)
    if (text !~ /^\[.*\]$/) fail("forventet en liste")
    text = substr(text, 2, length(text) - 2)
    n = length(text)
    pos = 1
    skip_space()
    if (pos <= n) {
        while (pos <= n) {
            if (substr(text, pos, 1) != "\047") fail("forventet en tekststreng")
            pos++
            path = ""
            closed = 0
            while (pos <= n) {
                c = substr(text, pos, 1)
                if (c == "\047") {
                    closed = 1
                    pos++
                    break
                }
                if (c == "\\") fail("escape-sekvenser understøttes ikke")
                if (c == "\r") fail("kontroltegn understøttes ikke")
                path = path c
                pos++
            }
            if (!closed) fail("uafsluttet tekststreng")
            if (path !~ /^\//) fail("stier skal være absolutte")
            print path
            skip_space()
            if (pos > n) break
            if (substr(text, pos, 1) != ",") fail("forventet komma")
            pos++
            skip_space()
            if (pos > n) fail("manglende post efter komma")
        }
    }
}
END {
    if (failed) exit 1
}
' "$1"
}

build_value() {
    printf '['
    first=1
    while IFS= read -r path; do
        if [ "$first" -eq 0 ]; then
            printf ', '
        fi
        printf "%s" "'$path'"
        first=0
    done < "$1"
    printf ']'
}

if ! CURRENT=$(dconf read "$KEY"); then
    printf 'FEJL: dconf-værdien kunne ikke læses. Ingen ændringer udført.\n' >&2
    exit 1
fi

case "$CURRENT" in
    ""|"[]"|"@as []")
        printf 'Ingen kendte Straumr-poster fundet. Ingen ændringer udført.\n'
        exit 0
        ;;
esac

TMP_DIR=$(mktemp -d "/tmp/straumr-dconf-XXXXXX")
trap 'rm -rf "$TMP_DIR"' EXIT
trap 'exit 1' HUP INT TERM

printf '%s\n' "$CURRENT" > "$TMP_DIR/current-input"
if ! parse_list "$TMP_DIR/current-input" > "$TMP_DIR/parsed"; then
    printf 'FEJL: dconf-værdien kunne ikke fortolkes sikkert. Ingen ændringer udført.\n' >&2
    exit 1
fi

MATCH_COUNT=0
: > "$TMP_DIR/remaining"
while IFS= read -r path; do
    case "$path" in
        "$KNOWN_LIBSTICK"|"$KNOWN_HARBOUR")
            MATCH_COUNT=$((MATCH_COUNT + 1))
            ;;
        *)
            printf '%s\n' "$path" >> "$TMP_DIR/remaining"
            ;;
    esac
done < "$TMP_DIR/parsed"

if awk 'tolower($0) ~ /straumr/ { found = 1 } END { exit !found }' "$TMP_DIR/remaining"; then
    printf 'FEJL: Ukendte Straumr-stier kræver særskilt vurdering. Ingen ændringer udført:\n' >&2
    awk 'tolower($0) ~ /straumr/ { print }' "$TMP_DIR/remaining" >&2
    exit 1
fi

if [ "$MATCH_COUNT" -eq 0 ]; then
    printf 'Ingen kendte Straumr-poster fundet. Ingen ændringer udført.\n'
    exit 0
fi

NEW_VALUE=$(build_value "$TMP_DIR/remaining")
BACKUP_FILE="$HOME/straumr-dconf-backup-$(date +%Y%m%dT%H%M%S).ini"

if [ -e "$BACKUP_FILE" ]; then
    printf 'FEJL: Backupfilen findes allerede: %s\n' "$BACKUP_FILE" >&2
    exit 1
fi

if ! (umask 077; set -C; dconf dump /desktop/lipstick-jolla-home/ > "$BACKUP_FILE"); then
    printf 'FEJL: Backup kunne ikke oprettes: %s. Ingen dconf-skrivning udført.\n' "$BACKUP_FILE" >&2
    exit 1
fi

printf 'Backup oprettet: %s\n' "$BACKUP_FILE"
if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$BACKUP_FILE"
fi

RESULT_FILE="$HOME/straumr-dconf-result-$(date +%Y%m%dT%H%M%S).log"

rollback() {
    printf 'Forsøger at gendanne den oprindelige dconf-værdi.\n' >&2
    if ! dconf write "$KEY" "$CURRENT"; then
        printf 'FEJL: Gendannelsesskrivningen mislykkedes.\n' >&2
        return 1
    fi
    if ! RESTORED=$(dconf read "$KEY"); then
        printf 'FEJL: Den gendannede værdi kunne ikke læses.\n' >&2
        return 1
    fi
    if [ "$RESTORED" != "$CURRENT" ]; then
        printf 'FEJL: Den gendannede værdi afviger fra originalen.\n' >&2
        return 1
    fi
    printf 'Den oprindelige værdi er gendannet og verificeret.\n' >&2
}

fail_after_write() {
    printf 'FEJL: %s\n' "$1" >&2
    if rollback; then
        printf 'Ingen Lipstick-genstart udført.\n' >&2
    else
        printf 'FEJL: Rollback kunne ikke verificeres. Backup findes i %s\n' "$BACKUP_FILE" >&2
    fi
    exit 1
}

write_result() {
    if [ -e "$RESULT_FILE" ]; then
        printf 'FEJL: Resultatfilen findes allerede: %s\n' "$RESULT_FILE" >&2
        return 1
    fi
    if ! (umask 077; set -C; {
        printf 'Resultat: dconf opdateret og verificeret\n'
        printf 'Backup: %s\n' "$BACKUP_FILE"
        printf 'Fjernede poster: %s\n' "$MATCH_COUNT"
        printf 'Ny værdi: %s\n' "$NEW_VALUE"
        if command -v sha256sum >/dev/null 2>&1; then
            printf 'Backup SHA-256: '
            sha256sum "$BACKUP_FILE" | awk '{print $1}'
        fi
    } > "$RESULT_FILE"); then
        printf 'FEJL: Resultatloggen kunne ikke oprettes: %s\n' "$RESULT_FILE" >&2
        return 1
    fi
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$RESULT_FILE"
    fi
    printf 'Resultatlog: %s\n' "$RESULT_FILE"
}

if ! dconf write "$KEY" "$NEW_VALUE"; then
    printf 'FEJL: dconf-skrivning mislykkedes. Backup findes i %s\n' "$BACKUP_FILE" >&2
    exit 1
fi

if ! VERIFY=$(dconf read "$KEY"); then
    fail_after_write "Den nye værdi kunne ikke læses"
fi

printf '%s\n' "$VERIFY" > "$TMP_DIR/verify-input"
if ! parse_list "$TMP_DIR/verify-input" > "$TMP_DIR/verified"; then
    fail_after_write "Den nye værdi kunne ikke fortolkes efter skrivning"
fi

if ! cmp -s "$TMP_DIR/remaining" "$TMP_DIR/verified"; then
    fail_after_write "Verifikationen afviger fra det forventede resultat"
fi

printf 'dconf er opdateret og verificeret. Fjernede poster: %s.\n' "$MATCH_COUNT"

if ! write_result; then
    printf 'FEJL: dconf er ændret og verificeret, men resultatloggen mangler. Backup findes i %s. Lipstick genstartes ikke automatisk.\n' "$BACKUP_FILE" >&2
    exit 1
fi

if [ "$RESTART" -eq 1 ]; then
    printf 'Genstarter Lipstick. Skærmen kan blinke kort.\n'
    if ! systemctl --user restart lipstick; then
        printf 'FEJL: Lipstick kunne ikke genstartes. dconf er ændret og verificeret; resultatlog findes i %s og backup i %s\n' "$RESULT_FILE" "$BACKUP_FILE" >&2
        exit 1
    fi
    printf 'Lipstick er genstartet.\n'
else
    printf 'Lipstick er ikke genstartet. Genstart med: systemctl --user restart lipstick\n'
fi

printf 'Færdig. Backup findes i %s\nResultatlog findes i %s\n' "$BACKUP_FILE" "$RESULT_FILE"
