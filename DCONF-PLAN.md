# Dconf-oprydning

## Gennemført resultat på destinationen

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

Den gennemførte kørsel anvendte scriptversionen med SHA-256 `a0c466d0ee0bedfdb2b74cfeb8f26b925f289e05a95113c811914ac2c6b38378`. Denne værdi bevares som historisk bevis og må ikke forveksles med den forbedrede version nedenfor.

## Historisk grundlag

Inspektionen før oprydningen returnerede:

```text
['/usr/share/lipstick-jolla-home-qt5/eventsview/weather/WeatherLoader.qml', '/usr/share/lipstick-jolla-home-qt5/eventsview/calendar/CalendarWidgetLoader.qml', '/usr/share/harbour-straumr/eventsview/PriceWidget.qml']
```

Versionshistorikken dokumenterer også denne mulige historiske sti:

```text
/usr/share/lipstick-jolla-home-qt5/eventsview/PriceWidget.qml
```

Andre stier med `straumr` stopper den automatiske behandling. Ingen generel teksterstatning eller fast standardliste er anvendt.

## Implementeret oprydningsfunktion

`cleanup-straumr-dconf.sh` ligger uden for programmets RPM-pakke og har følgende adfærd:

1. Validér, at dconf-værdien er en liste på én linje med absolutte stier.
2. Afvis escape-sekvenser, kontroltegn, ukendt syntaks og ukendte Straumr-stier uden skrivning.
3. Fjern kun hele poster med nøjagtigt match til de dokumenterede Straumr-stier.
4. Bevar alle øvrige poster og deres rækkefølge.
5. Opret lokal backup med rettigheder `0600` og udskriv SHA-256, når `sha256sum` er tilgængelig.
6. Skriv kun ved mindst ét match og verificér derefter resultatet semantisk.
7. Gendan og verificér den oprindelige værdi, hvis læsning, fortolkning eller sammenligning efter skrivningen fejler. Backup bevares også ved mislykket gendannelse.
8. Skriv en resultatlog med rettigheder `0600` før en eventuel Lipstick-genstart. Loggen indeholder backup-sti, antal fjernede poster, ny værdi og backup-kontrolsum når tilgængelig.
9. Genstart først Lipstick efter verificeret skrivning og succesfuld logskrivning, når `--genstart` er angivet. En genstartsfejl udløser ikke gendannelse af en allerede verificeret dconf-værdi.

## Testramme

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tests -p 'test_*.py' -v
```

Resultat for den forbedrede version: **24 tests bestået lokalt**. Testdobbeltgængere for `dconf` og `systemctl` forhindrer skrivning til en rigtig brugerprofil. Dækningen omfatter den præcise destinationsliste, duplikater, tom restliste, brugerdefinerede stier, ugyldig syntaks, ukendte Straumr-stier, I/O-fejl, verifikationsfejl, succesfuld og mislykket gendannelse, resultatlog samt genstart.

Den tidligere version havde 22 beståede tests lokalt og i [CI-run 53046797513](https://github.com/storefyr/Straumr/actions/runs/53046797513). Den forbedrede version har også bestået 24 tests i [CI-run 53119229752](https://github.com/storefyr/Straumr/actions/runs/53119229752) for programcommit `592938f1437d8a1f467b58c17bea4101b4289f64`.

## Forbedret hentningskommando

Den tidligere kommando anvendte en fast delt sti i `/tmp`. Den forbedrede form opretter en entydig fil med `mktemp` og fjerner den ved afslutning. Kommandoen nedenfor er en reference til den forbedrede version på arbejdsgrenen; den er ikke en anmodning om at gentage den allerede gennemførte oprydning.

```bash
sh -c '
set -e
file=$(mktemp "/tmp/straumr-dconf-download-XXXXXX")
trap "rm -f \"$file\"" EXIT
curl --fail --location --output "$file" https://raw.githubusercontent.com/storefyr/Straumr/vibe/forbedring-fejlhaandtering-8411bd/cleanup-straumr-dconf.sh
sum=$(sha256sum "$file" | awk "{print \$1}")
[ "$sum" = "3c162213b67a462593c8d0002f6b945ae2519aa90295181e6ad52f8d633211e6" ] || { printf "FEJL: Kontrolsummen afviger. Scriptet køres ikke.\n" >&2; exit 1; }
printf "Kontrolsum verificeret.\n"
sh "$file" --genstart
dconf read /desktop/lipstick-jolla-home/events_screen_widgets
'
```

Scriptets forbedrede SHA-256 er `3c162213b67a462593c8d0002f6b945ae2519aa90295181e6ad52f8d633211e6`. Resultatloggen får navnet `$HOME/straumr-dconf-result-<tidsstempel>.log` og kan læses efter en genstart, også når terminalens oprindelige uddata er forsvundet.

**Destinationsstatus for den forbedrede version:** ikke kørt på Jolla Phone 2026. Den eksisterende widgetliste er allerede renset, og ingen ny oprydning eller genstart er nødvendig for den gennemførte migration.

## Genopretning af uddata fra den gennemførte kørsel

Lipstick-genstarten lukkede terminalsessionen, så det oprindelige output forsvandt. En efterfølgende skrivebeskyttet kommando genetablerede:

- den aktuelle widgetliste uden Straumr-posten
- backup-filens sti og rettigheder `600`
- backup-filens SHA-256
- Lipstick-status `active`

Ingen ny oprydning eller genstart var nødvendig.

## Opfyldte acceptkriterier for den gennemførte migration

- Den bekræftede Straumr-post er fjernet.
- Vejr- og kalenderposterne er bevaret uændret og i deres oprindelige rækkefølge.
- Backup er lokal og adgangskontrolleret.
- Lipstick er aktiv efter genstart.
- Straumr samt vejr- og kalenderwidgets fungerer med resultatet “Alt OK”.
