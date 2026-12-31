# Plan for dconf-migrationsrest

## Formål og afgrænsning

Formålet er at fjerne dokumenterede Straumr-henvisninger fra begivenhedsvisningen uden at ændre andre widgets. Denne plan er ikke eksekveret. Ingen dconf-skrivning, filsletning eller Lipstick-genstart er gennemført.

## Kendte historiske henvisninger

Nøglen er `/desktop/lipstick-jolla-home/events_screen_widgets`. Versionshistorikken dokumenterer disse Straumr-stier:

- `/usr/share/lipstick-jolla-home-qt5/eventsview/PriceWidget.qml`
- `/usr/share/harbour-straumr/eventsview/PriceWidget.qml`

Andre stier med `straumr` skal stoppe den automatiske behandling og registreres til særskilt vurdering. En generel teksterstatning eller en fast liste med vejr- og kalenderwidgets må ikke anvendes.

## Trin 1: Skrivebeskyttet inspektion

På Jolla Phone 2026 aflæses den aktuelle tilstand:

```bash
dconf read /desktop/lipstick-jolla-home/events_screen_widgets
rpm -q harbour-straumr harbour-straumr-widget
```

Hvis uddata ikke indeholder `straumr`, afsluttes sporet uden ændringer. Resultatets konklusion registreres i checkpointet. Hvis en historisk sti findes, fortsættes med backup og den separate oprydningsgang.

## Trin 2: Lokal backup med adgangskontrol

Før en eventuel ændring oprettes en lokal backup med ejerens læse- og skriverettigheder som eneste adgang:

```bash
umask 077
dconf dump /desktop/lipstick-jolla-home/ > "$HOME/straumr-dconf-backup-$(date +%Y%m%dT%H%M%S).ini"
```

Backupfilen beholder versionshistorikken som bevismateriale og indskrives ikke i projektlageret. Filnavn og kontrolsum kan registreres i checkpointet uden at offentliggøre indholdet.

## Trin 3: Separat oprydningsfunktion

En fremtidig `cleanup-straumr-dconf.sh` skal ligge uden for programmets RPM-pakke og have følgende adfærd:

1. Validér, at dconf-værdien er en genkendelig liste af stier, før nogen ændring forsøges.
2. Fjern kun hele poster, der svarer nøjagtigt til de to dokumenterede Straumr-stier.
3. Bevar alle øvrige poster og deres rækkefølge. Ingen standardliste må erstatte brugerens aktuelle liste.
4. Stop uden skrivning ved ukendt syntaks, ukendte Straumr-stier eller usikker fortolkning.
5. Skriv kun, når en post faktisk er fjernet, og kontrollér derefter værdien med `dconf read`.
6. Understøt `--genstart`, som først må genstarte Lipstick efter en verificeret skrivning. Uden flaget afsluttes uden genstart og med en entydig meddelelse om den manglende genstart.

## Trin 4: Testramme før destinationsbrug

Funktionen skal afprøves med testdobbeltgængere for `dconf` og `systemctl`, så ingen test skriver til en rigtig brugerprofil. Testrammen skal mindst dække:

- manglende nøgle og tom liste
- kun systemwidgets uden Straumr
- systemwidgets og begge kendte Straumr-stier
- flere ens Straumr-poster
- brugerdefinerede widgets, som skal bevares uændret
- ukendte Straumr-stier og ugyldig syntaks, som skal stoppe uden skrivning
- mislykket skrivning og mislykket efterfølgende verifikation
- genstart kun efter succes og kun med `--genstart`

## Trin 5: Betinget eksekvering på destinationen

Kun hvis inspektionen finder en kendt Straumr-post:

1. Opret backup som beskrevet ovenfor.
2. Kør den testede oprydningsfunktion med `--genstart`.
3. Kontrollér, at de kendte Straumr-poster er væk, og at alle øvrige poster er bevaret.
4. Kontrollér, at systemwidgets og Straumr v2.0.0 stadig fungerer efter Lipstick-genstarten.
5. Registrér før- og eftertilstand, backupfilens kontrolsum og valideringsresultatet i et nyt checkpoint.

## Acceptkriterier

- Ingen dokumenterede Straumr-stier findes efter en vellykket oprydning.
- Alle ikke-Straumr-poster er uændrede.
- Ingen skrivning sker ved ingen match, ukendt syntaks eller usikker fortolkning.
- Backup er lokal og adgangskontrolleret.
- Straumr og systemwidgets fungerer efter en eventuel genstart.
