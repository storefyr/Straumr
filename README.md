# Straumr

Straumr er programmel til Sailfish OS på Jolla Phone 2026. Straumr viser aktuel og kommende elpris for Østdanmark (DK2) på hovedsiden og i covervisningen.

## Funktioner

- Hovedside med aktuel totalpris og strygbare grafer for i dag og i morgen
- Covervisning med aktuel totalpris og samme prisgrafer
- Automatisk opdatering hvert 15. minut samt manuel opdatering
- SailJail med Internet som eneste tilladelse
- Fælles datamodel for alle visninger
- Eksplicitte fejltilstande ved manglende priser eller tariffer
- Beskyttelse mod at ældre netværkssvar overskriver en nyere opdatering
- Tidsgrænse på 20 sekunder for hvert netværkssvar
- Totalpriser vises kun, når alle tariffer er valideret
- Ét kombineret tarifkald, daglig tarifmellemlagring og respekt for APIets kaldgrænser
- Versionsnummer i bundteksten på hovedside og cover

## Prisberegning

Straumr viser samlet elpris for DK2 inklusive nettarif, Energinet-tariffer, elafgift og moms:

`(spot + nettarif(tid) + systemtarif + transmissionsnettarif + elafgift) × 1,25`

Elselskabstillæg, netabo og effektabonnement er ikke medregnet. Der vælges kun en tarifpost, hvis gyldighedsperiode omfatter den aktuelle dato. Manglende eller ugyldige tariffer giver en fejlmeddelelse i stedet for en totalpris beregnet med stille nulværdier. En manglende aktuel pris vises ikke som en gratis pris.

## Datakilder

- **Spotpriser**: [Energi Data Service](https://www.energidataservice.dk/) (Energinet), datasæt `DayAheadPrices`, prisområde `DK2`, DKK/MWh. [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
- **Tariffer**: Energinet `DatahubPricelist` — Systemtarif, Transmissions nettarif, Elafgift (Energinet GLN `5790000432752`) og Nettarif C (Radius Elnet GLN `5790000705689`).

Alle fire tariffer hentes med ét kombineret `DatahubPricelist`-kald og filtreres lokalt på GLN, ChargeType `D03` og ChargeTypeCode (`41000`, `40000`, `EA-001` og `DT_C_01`). Gyldige tariffer mellemlagres for den aktuelle kalenderdag i den kørende proces i stedet for at blive hentet ved hver spotopdatering. En genstart kan derfor give et nyt kald samme dag. HTTP 429 og `Retry-After` respekteres, en aktiv pause overskrives ikke af standardpausen, og coveraktivering starter ikke en parallell opdatering. Forældede aktive svar annulleres ved ny manuel opdatering. Energinets [API-vejledning](https://www.energidataservice.dk/guides/api-guides) og [dataset-metadata](https://api.energidataservice.dk/meta/dataset/DatahubPricelist) anbefaler at respektere opdateringsfrekvensen og undgå gentagne kald efter uændrede data. Kaldgrænsen gælder hele datasættet.

## Arkitektur

```text
src/
├── harbour-straumr.cpp
├── pricemodel.cpp
└── pricemodel.h
qml/
├── harbour-straumr.qml
├── cover/CoverPage.qml
├── pages/MainPage.qml
├── components/PriceDisplay.qml
├── components/PriceGraph.qml
├── components/PriceGraphPager.qml
└── js/PriceUtils.js
```

`PriceModel` er en C++-model, som ejer datahentning, tariffer og totalprisberegning. Alle visninger tilgår samme modelinstans. Hver opdatering har et generationsnummer, så forsinkede svar fra ældre opdateringer ignoreres. Egenskaben `totalsValid` er kun sand efter validerede tariffer; grafer og aktuel totalpris skjules derfor under opdatering og ved fejl. Hvert netværkssvar har en tidsgrænse på 20 sekunder. Grafens totalpriser beregnes gennem `PriceModel.totalForRecord`; grafen genberegner søjlebredden ved ændringer, markerer den seneste time før nu og bruger et fælles minimum- og maksimuminterval med nulpunktslinje, så negative totalpriser vises korrekt.

`PriceGraphPager` samler graferne for i dag og i morgen i en vandret sidevisning på hovedsiden. Strygning skifter side med fast sidesnap, og sideprikkerne viser samtidig den aktive graf. Når morgendagens priser mangler, reduceres visningen til én side. Inde i sidevisningen deaktiveres grafens egen vandrette rulning, så bevægelsen ikke opfanges af to konkurrerende rulleområder. Covervisningen bevarer de separate grafer.

`PriceUtils.js` indeholder udelukkende formatering, prisniveauer, datohjælpere og beregning af den aktuelle tidsmarkering til visningen.

Qmake-definitionen `VERSION` eksponeres gennem programmets `applicationVersion` og QML-egenskaben `straumrVersion`. Begge bundtekster viser dermed samme versionsnummer som pakkefilerne. CI kontrollerer, at qmake, RPM-metadata og opdateringsskriptet har samme version.

## Installation og opdatering

### Automatisk opdatering

```bash
curl -LO https://raw.githubusercontent.com/storefyr/Straumr/main/update-straumr.sh && sh update-straumr.sh
```

Opdateringsskriptet henter og installerer version 2.0.4 til `aarch64`. En anden version og arkitektur kan angives som første og andet argument:

```bash
sh update-straumr.sh 2.0.4 armv7hl
```

Developer Mode og sikkerhedskode er påkrævet til installationen. Opdateringsskriptet ændrer ikke dconf og genstarter ikke Lipstick.

Version 2.0.0 og nyere indeholder ikke den tidligere begivenhedsvisningswidget. Opdateringsskriptet fjerner den gamle separate pakke `harbour-straumr-widget`, når pakken er installeret.

### Manuel installation

RPM-pakker findes under [udgivelser](https://github.com/storefyr/Straumr/releases):

| Fil | Destinationsmaskinel |
|-----|----------------------|
| `harbour-straumr-X.Y.Z-1.aarch64.rpm` | Jolla Phone 2026, Xperia 10 III/IV/V |
| `harbour-straumr-X.Y.Z-1.armv7hl.rpm` | Ældre maskinel |

```bash
devel-su
pkcon install local ~/Downloads/harbour-straumr-*-1.aarch64.rpm
```

### Automatiseret destinationsvalidering

`validate-straumr-destination.sh` kører på en computer og automatiserer hentning af CI-artefaktet, SSH-overførsel, SHA-256-kontrol, arkitekturkontrol, installation og verifikation af den installerede pakke. Computeren skal have GitHub CLI (`gh`) med aktiv autentificering samt `ssh` og `scp`. Telefonen skal have Developer Mode og SSH aktiveret. Scriptet gemmer ingen adgangstegn og installerer ikke noget, hvis overførsels- eller pakkekontrollerne fejler.

Kør fra projektets rod:

```bash
sh validate-straumr-destination.sh defaultuser@JollaPhone2026.local
```

Første argument er SSH-destinationen og kan udelades for standardværten. Andet argument kan bruges til at fastlåse et bestemt CI-run-id. Når det udelades, vælger scriptet automatisk det seneste beståede CI-run for PR #19. SSH-autentificering og sikkerhedskode kan stadig kræve interaktiv bekræftelse. Efter vellykket installation viser scriptet de fysiske strygninger, som skal observeres på telefonen; de kan ikke verificeres alene gennem pakkekontrollen.

## Bygning

Åbn `harbour-straumr.pro` i Sailfish SDK, vælg et byggesæt og byg projektet. Til Jolla Phone 2026 anvendes et `aarch64`-byggesæt.

CI validerer projektfilerne og bygger RPM-pakker til `aarch64` og `armv7hl`. Jobbet `verify-packages` henter begge artefakter og kontrollerer filnavne samt RPM-signatur uden at publicere noget. Sailfish-buildaktionen er pinnet til commit `7f0423ce7ad045b50e2d1b8926734fc9cd1e9a7c`. En udgivelse oprettes først efter pakkeverifikationen ved mærkning med `v*`. Releaseaktionen valideres gennem den efterfølgende tagkørsel, og versionskontrollen stopper bygningen, hvis tagget og pakkemetadata ikke stemmer overens. Udgivelsesnoterne indeholder en dynamisk henvisning til det aktuelle CI-run.

## Status

Det gældende checkpoint og den næste realisering beskrives i [STATUS.md](STATUS.md). Den bekræftede dconf-migrationsrest er fjernet med `cleanup-straumr-dconf.sh` efter [DCONF-PLAN.md](DCONF-PLAN.md), med resultatet “Alt OK” for Straumr samt vejr- og kalenderwidgets.
