# Plan og testgrundlag for dconf-migrationsrest

## Formål og aktuel status

Formålet er at fjerne dokumenterede Straumr-henvisninger fra begivenhedsvisningen uden at ændre andre widgets. `cleanup-straumr-dconf.sh` er implementeret og har bestået 22 tests med testdobbeltgængere. Scriptet er ikke kørt på destinationsmaskinellen. Ingen dconf-skrivning, filsletning eller Lipstick-genstart er gennemført.

## Bekræftet destinationsfund

Inspektionen 2026-12-31 returnerede:

```text
['/usr/share/lipstick-jolla-home-qt5/eventsview/weather/WeatherLoader.qml', '/usr/share/lipstick-jolla-home-qt5/eventsview/calendar/CalendarWidgetLoader.qml', '/usr/share/harbour-straumr/eventsview/PriceWidget.qml']
```

Kun den sidste post matcher en kendt historisk Straumr-sti. Vejr- og kalenderposterne skal bevares uændret og i deres oprindelige rækkefølge.

## Kendte historiske henvisninger

Nøglen er `/desktop/lipstick-jolla-home/events_screen_widgets`. Versionshistorikken dokumenterer disse Straumr-stier:

- `/usr/share/lipstick-jolla-home-qt5/eventsview/PriceWidget.qml`
- `/usr/share/harbour-straumr/eventsview/PriceWidget.qml`

Andre stier med `straumr` stopper den automatiske behandling og registreres til særskilt vurdering. En generel teksterstatning eller en fast liste med vejr- og kalenderwidgets anvendes ikke.

## Trin 1: Skrivebeskyttet inspektion

Den indledende inspektion er gennemført med:

```bash
dconf read /desktop/lipstick-jolla-home/events_screen_widgets
rpm -q harbour-straumr harbour-straumr-widget
```

Scriptet aflæser selv den aktuelle værdi før enhver ændring. Hvis ingen kendt post findes, afsluttes uden backup, skrivning eller genstart.

## Trin 2: Automatisk lokal backup

Før en bekræftet ændring opretter scriptet:

- en backup i `$HOME/straumr-dconf-backup-<tidsstempel>.ini`
- filrettigheder `0600` gennem `umask 077`
- en SHA-256-kontrolsum, når `sha256sum` er tilgængelig

Backup oprettes med `dconf dump /desktop/lipstick-jolla-home/`. Indholdet udskrives ikke og indskrives ikke i projektlageret. En fejl under backup stopper før dconf-skrivning.

## Trin 3: Implementeret oprydningsfunktion

`cleanup-straumr-dconf.sh` ligger uden for programmets RPM-pakke og har følgende adfærd:

1. Validér, at dconf-værdien er en liste på én linje med absolutte stier, før nogen ændring forsøges.
2. Afvis escape-sekvenser, kontroltegn, ukendt syntaks og ukendte Straumr-stier uden skrivning.
3. Fjern kun hele poster, der svarer nøjagtigt til de to dokumenterede Straumr-stier.
4. Bevar alle øvrige poster og deres rækkefølge. Ingen standardliste erstatter den aktuelle liste.
5. Opret backup og skriv kun, når mindst én kendt post fjernes.
6. Fortolk og sammenlign den nye værdi semantisk efter skrivning.
7. Understøt `--genstart`, som først genstarter Lipstick efter en verificeret skrivning. Uden flaget udføres ingen genstart.

## Trin 4: Testramme

Testrammen køres med:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tests -p 'test_*.py' -v
```

Resultat 2026-12-31: **22 tests bestået**. Testdobbeltgængere for `dconf` og `systemctl` forhindrer skrivning til en rigtig brugerprofil. Dækningen omfatter:

- manglende nøgle, tom liste og `@as []`
- den præcise indsendte destinationsliste
- begge kendte Straumr-stier og duplikater
- tom restliste efter fjernelse
- brugerdefinerede widgets og stier med mellemrum
- ukendte Straumr-stier, relativ sti, escape-sekvens, ugyldig syntaks og flere linjer
- læse-, backup- og skrivefejl
- afvigende verifikation
- genstart ved succes og fejl samt ugyldige argumenter

## Trin 5: Betinget eksekvering på destinationen

Den bekræftede post opfylder betingelsen for eksekvering. Én samlet kommando henter, kontrolsumverificerer og kører den gennemgåede scriptversion:

```bash
sh -c '
set -e
file=/tmp/cleanup-straumr-dconf.sh
curl --fail --location --output "$file" https://raw.githubusercontent.com/storefyr/Straumr/vibe/dconf-oprydning-8411bd/cleanup-straumr-dconf.sh
sum=$(sha256sum "$file" | awk "{print \$1}")
[ "$sum" = "a0c466d0ee0bedfdb2b74cfeb8f26b925f289e05a95113c811914ac2c6b38378" ] || { printf "FEJL: Kontrolsummen afviger. Scriptet køres ikke.\n" >&2; exit 1; }
printf "Kontrolsum verificeret.\n"
sh "$file" --genstart
'
```

Kommandoen er verificeret med isolerede testdobbeltgængere. Efter kørslen:

1. Kontrollér scriptets backupsti, kontrolsum og verifikationsresultat.
2. Kontrollér med `dconf read`, at kun vejr- og kalenderposterne er bevaret.
3. Kontrollér, at systemwidgets og Straumr v2.0.0 stadig fungerer efter Lipstick-genstarten.
4. Registrér før- og eftertilstand, backupfilens kontrolsum og valideringsresultatet i et nyt checkpoint.

## Acceptkriterier

- Den bekræftede Straumr-post er væk efter en vellykket oprydning.
- Vejr-, kalender- og eventuelle andre ikke-Straumr-poster er uændrede.
- Ingen skrivning sker ved ingen match, ukendt syntaks eller usikker fortolkning.
- Backup er lokal og adgangskontrolleret.
- Straumr og systemwidgets fungerer efter genstart.
