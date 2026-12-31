# Gennemført dconf-oprydning

## Resultat

Dconf-oprydningen er gennemført på Jolla Phone 2026 den 2026-12-31 med resultatet **“Alt OK”** for Straumr samt vejr- og kalenderwidgets efter Lipstick-genstart.

Fjernet post:

```text
/usr/share/harbour-straumr/eventsview/PriceWidget.qml
```

Verificeret slutliste:

```text
['/usr/share/lipstick-jolla-home-qt5/eventsview/weather/WeatherLoader.qml', '/usr/share/lipstick-jolla-home-qt5/eventsview/calendar/CalendarWidgetLoader.qml']
```

Backup-bevis:

- Fil: `/home/defaultuser/straumr-dconf-backup-20261231T232455.ini`
- Rettigheder: `600`
- SHA-256: `4f7f7f9af2af241603e6a0acccea346b2d21ea0e4fc7080ddd6f491c7e8e6f6e`
- Lipstick-status: `active`

## Historisk grundlag

Inspektionen før oprydningen returnerede:

```text
['/usr/share/lipstick-jolla-home-qt5/eventsview/weather/WeatherLoader.qml', '/usr/share/lipstick-jolla-home-qt5/eventsview/calendar/CalendarWidgetLoader.qml', '/usr/share/harbour-straumr/eventsview/PriceWidget.qml']
```

Versionshistorikken dokumenterer også denne mulige historiske sti:

```text
/usr/share/lipstick-jolla-home-qt5/eventsview/PriceWidget.qml
```

Andre stier med `straumr` skulle stoppe den automatiske behandling. Ingen generel teksterstatning eller fast standardliste er anvendt.

## Implementeret oprydningsfunktion

`cleanup-straumr-dconf.sh` ligger uden for programmets RPM-pakke og har følgende adfærd:

1. Validér, at dconf-værdien er en liste på én linje med absolutte stier.
2. Afvis escape-sekvenser, kontroltegn, ukendt syntaks og ukendte Straumr-stier uden skrivning.
3. Fjern kun hele poster med nøjagtigt match til de dokumenterede Straumr-stier.
4. Bevar alle øvrige poster og deres rækkefølge.
5. Opret lokal backup med rettigheder `0600` og udskriv SHA-256, når `sha256sum` er tilgængelig.
6. Skriv kun ved mindst ét match og verificér derefter resultatet semantisk.
7. Genstart først Lipstick efter verificeret skrivning, når `--genstart` er angivet.

## Testramme

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tests -p 'test_*.py' -v
```

Resultat: **22 tests bestået** lokalt og i [CI-run 53046797513](https://github.com/storefyr/Straumr/actions/runs/53046797513). Testdobbeltgængere for `dconf` og `systemctl` forhindrer skrivning til en rigtig brugerprofil. Dækningen omfatter den præcise destinationsliste, duplikater, tom restliste, brugerdefinerede stier, ugyldig syntaks, ukendte Straumr-stier, I/O-fejl, verifikationsfejl og genstart.

## Gennemført kommando

Den samlede kommando hentede, kontrolsumverificerede og kørte scriptet og afsluttede med `dconf read`:

```bash
sh -c '
set -e
file=/tmp/cleanup-straumr-dconf.sh
curl --fail --location --output "$file" https://raw.githubusercontent.com/storefyr/Straumr/vibe/dconf-oprydning-8411bd/cleanup-straumr-dconf.sh
sum=$(sha256sum "$file" | awk "{print \$1}")
[ "$sum" = "a0c466d0ee0bedfdb2b74cfeb8f26b925f289e05a95113c811914ac2c6b38378" ] || { printf "FEJL: Kontrolsummen afviger. Scriptet køres ikke.\n" >&2; exit 1; }
printf "Kontrolsum verificeret.\n"
sh "$file" --genstart
dconf read /desktop/lipstick-jolla-home/events_screen_widgets
'
```

Scriptets SHA-256 var `a0c466d0ee0bedfdb2b74cfeb8f26b925f289e05a95113c811914ac2c6b38378`.

## Genopretning af uddata

Lipstick-genstarten lukkede terminalsessionen, så det oprindelige output forsvandt. En efterfølgende skrivebeskyttet kommando genetablerede:

- den aktuelle widgetliste uden Straumr-posten
- backup-filens sti og rettigheder `600`
- backup-filens SHA-256
- Lipstick-status `active`

Ingen ny oprydning eller genstart var nødvendig.

## Opfyldte acceptkriterier

- Den bekræftede Straumr-post er fjernet.
- Vejr- og kalenderposterne er bevaret uændret og i deres oprindelige rækkefølge.
- Backup er lokal og adgangskontrolleret.
- Lipstick er aktiv efter genstart.
- Straumr samt vejr- og kalenderwidgets fungerer med resultatet “Alt OK”.
