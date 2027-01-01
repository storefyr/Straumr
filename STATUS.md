# Status for Session01spor01

## Gældende checkpoint

- Basis for nærværende checkpoint: `2b9a933ed6303dfba68eddef4b07b9ad250faf9e` på `main`.
- Integreret programændring: `1f2a51fc6893ef235769e6b37d572b8f50a858c8`.
- Integration: [Pull request #5](https://github.com/storefyr/Straumr/pull/5) er integreret med rebase. De tidligere arbejdscommit-id’er er erstattet af de nævnte main-commit-id’er.
- Forrige publicerede programmelstand var [v2.0.0](https://github.com/storefyr/Straumr/releases/tag/v2.0.0), offentliggjort 2026-12-31T20:35:03Z. Destinationsvalideringen af denne version på Jolla Phone 2026 var “Alt OK”. Aktuel udgivelsesstatus findes under [udgivelser](https://github.com/storefyr/Straumr/releases).
- De integrerede forbedringer kræver destinationsvalidering. Den aktuelle publiceringsstatus fremgår af de enkelte udgivelsesnoter.
- Dconf-oprydningen 2026-12-31 er gennemført med resultatet “Alt OK” for Straumr samt vejr- og kalenderwidgets efter Lipstick-genstart.
- Verificeret widgetliste efter den gennemførte oprydning: kun vejr og kalender i deres oprindelige rækkefølge.
- Historisk backup: `/home/defaultuser/straumr-dconf-backup-20261231T232455.ini`, rettigheder `600`, SHA-256 `4f7f7f9af2af241603e6a0acccea346b2d21ea0e4fc7080ddd6f491c7e8e6f6e`.
- Lipstick-status efter den gennemførte genstart: `active`.
- Den forbedrede `cleanup-straumr-dconf.sh` har SHA-256 `3c162213b67a462593c8d0002f6b945ae2519aa90295181e6ad52f8d633211e6` og 24 beståede lokale tests. Denne scriptversion er ikke kørt på destinationen.

## Realiserede beslutninger

- Den mislykkede begivenhedsvisningswidget og tilhørende fejlsøgningsspor er fjernet fra projektets gældende tilstand.
- `PriceModel` ejer datahentning og totalprisberegning. `PriceUtils.js` indeholder kun visningshjælpere.
- Tarifvalg accepterer kun en post med en gyldighedsperiode, som omfatter den aktuelle dato. Der er ingen fallback til den første post i et sorteret svar.
- Systemtarif, transmissionsnettarif og elafgift kræver en numerisk `Price1`. Nettarif C kræver numeriske `Price1` til `Price24`.
- Netværksfejl, tomme tariffsvar, manglende gyldig periode og ugyldige prisfelter giver en eksplicit dansk fejltilstand. Prisdata og aktuel totalpris ryddes, så en delvis beregning ikke præsenteres som gyldig.
- Hver opdatering tildeles et generationsnummer. Forsinkede spot- og tariffsvar fra ældre generationer ignoreres.
- En manglende eller ugyldig aktuel pris giver en fejlmeddelelse. `PriceDisplay` viser hverken `0 øre/kWh`, totalpris eller prisniveau uden en aktuel pris.
- `PriceGraph` genberegner søjlebredden ved pris-, bredde- og marginændringer. Minimum, maksimum og nulpunktslinje håndterer både positive og negative totalpriser.
- Dconf-scriptet gendanner og verificerer originalværdien ved fejl i læsning, fortolkning eller semantisk verifikation efter skrivning. Backup bevares ved mislykket gendannelse.
- Dconf-scriptet skriver en adgangskontrolleret resultatlog før Lipstick-genstart. En genstartsfejl efter en verificeret skrivning udløser ikke automatisk gendannelse.
- Den dokumenterede hentningskommando bruger `mktemp` og oprydning med `trap` i stedet for en fast delt sti.
- CI har et `verify-packages`-job, som henter begge RPM-artefakter og kontrollerer forventede filnavne og RPM-signatur uden publicering. Releasejobbet afhænger af denne verifikation.
- `coderus/github-sfos-build` er pinnet til commit `7f0423ce7ad045b50e2d1b8926734fc9cd1e9a7c`.

## Validering

- Følgende lokale kontroller er bestået for den integrerede programmelstand:
  - `PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tests -p 'test_*.py' -v`: **24 tests bestået**.
  - `sh -n cleanup-straumr-dconf.sh` og `sh -n update-straumr.sh`.
  - `node --check qml/js/PriceUtils.js`.
  - QML-blokkontrol, YAML-parse og `git diff --check`.
  - Syntakskontrol af den dokumenterede `mktemp`-kommando.
- Dconf-testene bruger isolerede `dconf`- og `systemctl`-dobbeltgængere. De omfatter succesfuld og mislykket gendannelse samt kontrol af, at resultatloggen findes før genstart.
- C++-kompilering og QML-kørsel er ikke udført lokalt, fordi Sailfish-byggesættet ikke findes i sandkassen. [CI-run 53119229752](https://github.com/storefyr/Straumr/actions/runs/53119229752) for det oprindelige programcommit og [CI-run 53119707740](https://github.com/storefyr/Straumr/actions/runs/53119707740) for den oprindelige endelige HEAD er begge bestået med 24 tests, begge RPM-arkitekturer og `verify-packages`.
- [Main-CI 53120432825](https://github.com/storefyr/Straumr/actions/runs/53120432825) for den integrerede stand `2b9a933ed6303dfba68eddef4b07b9ad250faf9e` er bestået med 24 tests, bygning af både `aarch64` og `armv7hl` samt `verify-packages`. Releasejobbet blev korrekt sprunget over, fordi der ikke var et tag.
- Tarifvalg, generationskontrol, fejlvisning og grafens negativprisforløb kræver ny destinationsvalidering på Jolla Phone 2026. De må ikke betragtes som destinationsbekræftede alene ud fra CI og de lokale kontroller.
- [CI-run 53033859140](https://github.com/storefyr/Straumr/actions/runs/53033859140) for `v2.0.0`: historisk bygning og offentliggørelse bestået.
- [CI-run 53043118292](https://github.com/storefyr/Straumr/actions/runs/53043118292) for Node.js 24-actionopdateringen: historisk bestået uden Node.js 20-advarsler.
- [CI-run 53050807684](https://github.com/storefyr/Straumr/actions/runs/53050807684) for den gennemførte dconf-ændring: historisk bestået med 22 tests.

| Historisk RPM-fil fra v2.0.0 | SHA-256 |
|---------|---------|
| `harbour-straumr-2.0.0-1.aarch64.rpm` | `ec557730f5d5d05d30ba13a4e0c389ed85f6395ffd9f7a1a7209ac107bcd8853` |
| `harbour-straumr-2.0.0-1.armv7hl.rpm` | `ea6fa1f752556f1c3b79808f386edfb82f1eab3cc21256665f00aa6afbe9b095` |

## Næste realisering

- Anvend den versionsbestemte udgivelse som grundlag for destinationspakken.
- Afprøv de nye prisfejlstier, samtidige opdateringer, breddeændringer og negative totalpriser på Jolla Phone 2026 efter installation af den aktuelle version.
- Releaseaktionens resultat og artefaktkontrolsummer registreres i de enkelte udgivelsesnoter.
- Den forbedrede dconf-version skal kun anvendes efter særskilt vurdering; den allerede gennemførte migration skal ikke gentages.

## Afvigelser

- Den forbedrede dconf-version er testet med dobbeltgængere, men ikke kørt på Jolla Phone 2026. Den historiske destinationsvalidering gælder den tidligere scriptversion.
- Releasevejen valideres gennem tagkørsler. Det aktuelle resultat for `v2.0.1` registreres i udgivelsesnoterne.
- Det forsvundne terminaloutput fra den historiske kørsel er dokumenteret i [DCONF-PLAN.md](DCONF-PLAN.md). Den forbedrede version forebygger tab af resultatoplysninger ved at skrive resultatloggen før genstart.

## Supplerende prisforbedring

- Arbejdsgrundlag: `9f45fe7c2431bffe3e590ba201df78bc4e6804d2`. Implementeringen findes på `vibe/prisgyldighed-timeout-8411bd`; aktuel integrationsstatus fremgår af git-historikken.
- `PriceModel.totalsValid` er kun sand efter validerede tariffer. Grafer og aktuel totalpris skjules under opdatering og ved fejl, og `totalForRecord` afviser beregning uden gyldige tariffer eller med ugyldige timefelter og prisfelter.
- Hvert spotsvar og tariffsvar har en tidsgrænse på 20 sekunder. Overskridelse af tidsgrænsen rapporteres som en dansk fejl i stedet for at efterlade opdateringen hængende.
- Grafens aktuelle markering vælger nu den seneste time før nu i stedet for den første fremtidige time. Beregningen er flyttet til `PriceUtils.js` og dækket af seks Node-tests.
- Lokale kontroller af QML, JavaScript, shell og dconf er bestået med 24 dconf-tests og seks Node-tests.
- [CI-run 53126338566](https://github.com/storefyr/Straumr/actions/runs/53126338566) for programcommit `40b3310fb6905b75f6b50a9c0fccc14dfa87b3ed` er bestået med begge RPM-arkitekturer, Node-testene og `verify-packages`. Releasejobbet blev korrekt sprunget over.
- Destinationsvalidering af tidsgrænsen, gyldighedstilstanden og den rettede tidsmarkering afventer.

## Udgivelse v2.0.1

- Udgivelsesgrundlaget er main-standen `9f501f1dcd16a034a61a4783efcd419bc2224aaf` med pakkeversion `2.0.1`.
- Udgivelsen bruger tagget `v2.0.1`. [Udgivelsessiden](https://github.com/storefyr/Straumr/releases/tag/v2.0.1) indeholder de endelige artefakter, CI-resultatet og kontrolsummerne.
- CI kontrollerer, at YAML, RPM-specfil, opdateringsskript og tag har samme version.
- Destinationsvalidering af de nye prisforbedringer afventer og må ikke forveksles med den automatiserede bygning og pakkeverifikation.

## Versionsvisning

- Arbejdsgrundlag: `3a5da0f0738d1f6ffcc6ced18cc2084c2ad10328`. Implementeringen findes på `vibe/versionsvisning-8411bd`; aktuel integrationsstatus fremgår af git-historikken.
- Qmake-definitionen `VERSION` eksponeres gennem `applicationVersion` og QML-egenskaben `straumrVersion`. Versionsnummeret vises først i bundteksten på både hovedside og cover.
- Hovedsidens rulleområde reserverer plads til bundteksten, og coverets bundtekst brydes over flere linjer ved behov.
- Pakkeversionen forbliver `2.0.1`; der er ikke oprettet en ny udgivelse for versionsvisningen.
- Lokale kontroller omfatter 28 Python-tests og 6 Node-tests.
- [CI-run 53133050462](https://github.com/storefyr/Straumr/actions/runs/53133050462) for programcommit `6b762292d3f5c41245d2d6b10bad3cb4672a1fa9` er bestået med versionskontrol, begge RPM-arkitekturer og `verify-packages`.
- Destinationsvalidering af versionsnummerets synlighed og placering afventer.
