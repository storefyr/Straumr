#!/bin/sh
set -eu

REPOSITORY=${STRAUMR_REPOSITORY:-storefyr/Straumr}
ARCH=${STRAUMR_ARCH:-aarch64}
PR_NUMBER=${STRAUMR_PR_NUMBER:-19}
DESTINATION=${1:-defaultuser@JollaPhone2026.local}
RUN_ID=${2:-${STRAUMR_RUN_ID:-}}
ARTIFACT_NAME="rpms-$ARCH"

if [ "$#" -gt 2 ]; then
    printf 'Brug: %s [bruger@vært] [CI-run-id]\n' "$0" >&2
    exit 2
fi

case "$ARCH" in
    aarch64|armv7hl) ;;
    *)
        printf 'FEJL: Ukendt arkitektur: %s\n' "$ARCH" >&2
        exit 2
        ;;
esac

case "$PR_NUMBER" in
    ""|*[!0-9]*)
        printf 'FEJL: PR-nummer skal være numerisk: %s\n' "$PR_NUMBER" >&2
        exit 2
        ;;
esac

case "$DESTINATION" in
    ""|*[!A-Za-z0-9@._-]*|[!A-Za-z0-9]*)
        printf 'FEJL: Ugyldig SSH-destination: %s\n' "$DESTINATION" >&2
        exit 2
        ;;
esac

for COMMAND in gh scp ssh mktemp find awk sha256sum grep; do
    if ! command -v "$COMMAND" >/dev/null 2>&1; then
        printf 'FEJL: %s blev ikke fundet på computeren. Ingen ændringer udført.\n' "$COMMAND" >&2
        exit 1
    fi
done

if ! gh auth status >/dev/null 2>&1; then
    printf 'FEJL: GitHub CLI er ikke autentificeret. Kør gh auth login og prøv igen.\n' >&2
    exit 1
fi

if [ -z "$RUN_ID" ]; then
    if ! BRANCH=$(gh pr view "$PR_NUMBER" --repo "$REPOSITORY" --json headRefName --jq '.headRefName'); then
        printf 'FEJL: Grenen for PR #%s kunne ikke læses.\n' "$PR_NUMBER" >&2
        exit 1
    fi
    if ! RUN_ID=$(gh run list --repo "$REPOSITORY" --branch "$BRANCH" --event pull_request --status success --limit 1 --json databaseId --jq '.[0].databaseId // empty'); then
        printf 'FEJL: Seneste beståede CI-run for PR #%s kunne ikke findes.\n' "$PR_NUMBER" >&2
        exit 1
    fi
fi

case "$RUN_ID" in
    ""|*[!0-9]*)
        printf 'FEJL: Intet gyldigt CI-run-id blev fundet: %s\n' "$RUN_ID" >&2
        exit 1
        ;;
esac

TMP_DIR=$(mktemp -d "/tmp/straumr-destination-XXXXXX")
REMOTE_RPM=""

cleanup() {
    if [ -n "$REMOTE_RPM" ]; then
        ssh "$DESTINATION" "rm -f '$REMOTE_RPM'" >/dev/null 2>&1 || true
    fi
    rm -rf "$TMP_DIR"
}

trap cleanup EXIT
trap 'exit 1' HUP INT TERM

printf 'Henter %s fra CI-run %s.\n' "$ARTIFACT_NAME" "$RUN_ID"
if ! gh run download "$RUN_ID" --repo "$REPOSITORY" --name "$ARTIFACT_NAME" --dir "$TMP_DIR"; then
    printf 'FEJL: CI-artefaktet kunne ikke hentes. Kontrollér run-id, repository og GitHub-adgang.\n' >&2
    exit 1
fi

RPM_FILES=$(find "$TMP_DIR" -type f -name '*.rpm' -print)
RPM_COUNT=$(printf '%s\n' "$RPM_FILES" | awk 'NF { n++ } END { print n + 0 }')
if [ "$RPM_COUNT" -ne 1 ]; then
    printf 'FEJL: Forventede ét RPM i artefaktet, men fandt %s:\n%s\n' "$RPM_COUNT" "$RPM_FILES" >&2
    exit 1
fi
RPM_FILE=$RPM_FILES

printf 'Kontrollerer SSH og destinationsværktøjer på %s.\n' "$DESTINATION"
if ! ssh "$DESTINATION" 'command -v rpm >/dev/null 2>&1 && command -v devel-su >/dev/null 2>&1 && command -v sha256sum >/dev/null 2>&1 && command -v awk >/dev/null 2>&1 && command -v mktemp >/dev/null 2>&1'; then
    printf 'FEJL: Destinationen kræver SSH, Developer Mode, rpm, devel-su, sha256sum, awk og mktemp. Ingen installation udført.\n' >&2
    exit 1
fi

if ! REMOTE_RPM=$(ssh "$DESTINATION" 'mktemp /tmp/straumr-destination-XXXXXX'); then
    printf 'FEJL: Midlertidig destinationsfil kunne ikke oprettes.\n' >&2
    exit 1
fi

case "$REMOTE_RPM" in
    /tmp/straumr-destination-*) ;;
    *)
        printf 'FEJL: Uventet destinationssti: %s\n' "$REMOTE_RPM" >&2
        exit 1
        ;;
esac

case "$REMOTE_RPM" in
    *[!A-Za-z0-9/._-]*)
        printf 'FEJL: Ugyldig destinationssti: %s\n' "$REMOTE_RPM" >&2
        exit 1
        ;;
esac

printf 'Overfører pakken til destinationen.\n'
if ! scp "$RPM_FILE" "$DESTINATION:$REMOTE_RPM"; then
    printf 'FEJL: Pakken kunne ikke overføres. Ingen installation udført.\n' >&2
    exit 1
fi

LOCAL_SHA=$(sha256sum "$RPM_FILE" | awk '{print $1}')
if ! REMOTE_SHA=$(ssh "$DESTINATION" "sha256sum '$REMOTE_RPM' | awk '{print \$1}'"); then
    printf 'FEJL: SHA-256 kunne ikke beregnes på destinationen.\n' >&2
    exit 1
fi
if [ "$LOCAL_SHA" != "$REMOTE_SHA" ]; then
    printf 'FEJL: SHA-256 afviger efter overførslen. Ingen installation udført.\n' >&2
    exit 1
fi

if ! REMOTE_ARCH=$(ssh "$DESTINATION" "rpm -qp --qf '%{ARCH}' '$REMOTE_RPM'"); then
    printf 'FEJL: Pakkearkitekturen kunne ikke læses.\n' >&2
    exit 1
fi
if [ "$REMOTE_ARCH" != "$ARCH" ]; then
    printf 'FEJL: Forkert arkitektur: forventede %s, fik %s. Ingen installation udført.\n' "$ARCH" "$REMOTE_ARCH" >&2
    exit 1
fi

if ! ssh "$DESTINATION" "rpm -qpl '$REMOTE_RPM'" | grep -F 'qml/components/PriceGraphPager.qml' >/dev/null; then
    printf 'FEJL: Pakken mangler qml/components/PriceGraphPager.qml. Ingen installation udført.\n' >&2
    exit 1
fi

if ! CANDIDATE_VERSION=$(ssh "$DESTINATION" "rpm -qp --qf '%{VERSION}-%{RELEASE}' '$REMOTE_RPM'"); then
    printf 'FEJL: Pakkeversionen kunne ikke læses.\n' >&2
    exit 1
fi

printf 'Installerer Straumr %s (%s). Sikkerhedskode kan være påkrævet.\n' "$CANDIDATE_VERSION" "$REMOTE_ARCH"
if ! ssh -t "$DESTINATION" "devel-su rpm -Uvh --replacepkgs '$REMOTE_RPM'"; then
    printf 'FEJL: Installationen mislykkedes.\n' >&2
    exit 1
fi

if ! INSTALLED_VERSION=$(ssh "$DESTINATION" "rpm -q --qf '%{VERSION}-%{RELEASE}' harbour-straumr"); then
    printf 'FEJL: Den installerede version kunne ikke læses.\n' >&2
    exit 1
fi
if ! INSTALLED_ARCH=$(ssh "$DESTINATION" "rpm -q --qf '%{ARCH}' harbour-straumr"); then
    printf 'FEJL: Den installerede arkitektur kunne ikke læses.\n' >&2
    exit 1
fi
if [ "$INSTALLED_VERSION" != "$CANDIDATE_VERSION" ] || [ "$INSTALLED_ARCH" != "$REMOTE_ARCH" ]; then
    printf 'FEJL: Versionskontrol afviger: pakke %s (%s), installeret %s (%s).\n' "$CANDIDATE_VERSION" "$REMOTE_ARCH" "$INSTALLED_VERSION" "$INSTALLED_ARCH" >&2
    exit 1
fi

if ! ssh "$DESTINATION" 'rpm -ql harbour-straumr' | grep -F 'qml/components/PriceGraphPager.qml' >/dev/null; then
    printf 'FEJL: Den installerede pakke mangler qml/components/PriceGraphPager.qml.\n' >&2
    exit 1
fi

printf '%s\n' \
    '' \
    'Installation og pakkeverifikation er bestået.' \
    "Destination: $DESTINATION" \
    "CI-run: $RUN_ID" \
    "Pakkeversion: $INSTALLED_VERSION" \
    "Arkitektur: $INSTALLED_ARCH" \
    "SHA-256: $LOCAL_SHA" \
    '' \
    'Den fysiske validering er nu den eneste resterende manuelle del:' \
    '1. Åbn Straumr og kontrollér I dag (DK2) samt 1 / 2.' \
    '2. Stryg venstre og højre. Sideskift, sidesnap og skiftet mellem 1 / 2 og 2 / 2 skal virke.' \
    '3. Tryk på sideprikkerne, vælg Opdater og kontrollér derefter covervisningen.' \
    '4. Uden morgendagens priser skal indikatoren være skjult, og der må ikke findes en tom morgaside.' \
    '' \
    'Registrér resultatet som Alt OK eller med konkret fejl, tidspunkt og skærmbillede.'
