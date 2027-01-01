#!/bin/sh
set -eu

REPO="storefyr/Straumr"
VERSION="${1:-2.0.3}"
ARCH="${2:-aarch64}"

case "$ARCH" in
    aarch64|armv7hl) ;;
    *)
        printf 'FEJL: Ukendt arkitektur: %s\n' "$ARCH" >&2
        exit 1
        ;;
esac

for REQUIRED_COMMAND in curl rpm devel-su mktemp; do
    if ! command -v "$REQUIRED_COMMAND" >/dev/null 2>&1; then
        printf 'FEJL: %s blev ikke fundet. Developer Mode og Sailfish OS er påkrævet.\n' "$REQUIRED_COMMAND" >&2
        exit 1
    fi
done

RPM_NAME="harbour-straumr-${VERSION}-1.${ARCH}.rpm"
DOWNLOAD_URL="https://github.com/${REPO}/releases/download/v${VERSION}/${RPM_NAME}"
TMP_FILE=$(mktemp "/tmp/straumr-${VERSION}-XXXXXX")
trap 'rm -f "$TMP_FILE"' EXIT
trap 'exit 1' HUP INT TERM

printf '\nStraumr %s hentes for %s.\n' "$VERSION" "$ARCH"
curl --fail --location --silent --show-error --output "$TMP_FILE" "$DOWNLOAD_URL"

if ! rpm -qpl "$TMP_FILE" >/dev/null 2>&1; then
    printf 'FEJL: Den hentede fil er ikke en gyldig RPM-pakke.\n' >&2
    exit 1
fi

if rpm -q harbour-straumr-widget >/dev/null 2>&1; then
    printf 'Den gamle widgetpakke fjernes.\n'
    devel-su rpm -e harbour-straumr-widget
fi

printf 'Straumr %s installeres. Sikkerhedskode kan være påkrævet.\n' "$VERSION"
devel-su rpm -Uvh "$TMP_FILE"

printf '\nStraumr %s er installeret. Programmet kan åbnes fra programoversigten.\n' "$VERSION"
