# Status for Straumr

## Gældende checkpoint for Session02spor01

- Charge: Frembring forskellige grafvisninger, der kan skiftes mellem ved at stryge til siderne.
- Arbejdsgrundlag: `6bba8ae9713208e258ca85f690adfbb36e8228c8` på `main`.
- `PriceGraphPager` samler graferne for i dag og i morgen på hovedsiden i en vandret `ListView` med `SnapOneItem`, fuld sidebredde og fast sidesnap. Sideprikker og en dansk strygevejledning viser den aktive side.
- Sidetallet er dynamisk: morgendagens side og sideindikatoren vises kun, når morgendagens priser findes. Sideprikkerne kan også aktivere en side direkte.
- `PriceGraph` har fået egenskaben `scrollEnabled`. Den er kun deaktiveret inde i sidevisningen, hvor søjlerne tilpasses sidebredden, så grafens eget rulleområde ikke konkurrerer med sideskiftet. Covervisningen bevarer de oprindelige separate grafer med vandret rulning.
- `validate-straumr-destination.sh` automatiserer autentificeret artefakthentning på en computer, SSH-overførsel, SHA-256-, arkitektur- og indholdskontrol, installation samt efterfølgende versionskontrol. Scriptet bruger PR #19 og vælger automatisk det seneste beståede CI-run; SSH-destination og run-id kan angives som argumenter.
- Scriptet stopper før installation ved manglende GitHub-autentificering, manglende SSH-forudsætninger, flere RPM-filer, checksumafvigelse, forkert arkitektur eller manglende `PriceGraphPager.qml`. Kun fysiske strygninger og visuel observation kræver manuel betjening.
- Validering: 52 tests i Python og 6 tests i Node.js er bestået. Scriptets 11 tests bruger dobbeltgængere for `gh`, `scp` og `ssh`. Den autentificerede artefakthentning og automatiske valg af seneste beståede CI-run er verificeret med GitHub CLI. Artefakthentningen gav præcis én `aarch64`-RPM.
- Shellsyntaks, YAML, blokkontrol af QML, SailJail og `git diff --check` er bestået.
- Bygning og kørsel af QML er ikke udført lokalt, fordi Sailfish SDK ikke findes i sandkassen. [CI-run 53170421796](https://github.com/storefyr/Straumr/actions/runs/53170421796) for programcommit `82ffab190ea46e3298d2512dca68df190543428e` er bestået med projektvalidering, 41 tests i Python, 6 tests i Node.js, begge RPM-arkitekturer og pakkeverifikation. Releasejobbet blev korrekt sprunget over, fordi der ikke var et tag.
- [CI-run 53173318793](https://github.com/storefyr/Straumr/actions/runs/53173318793) for commit `1917408b2f2519050f18cbbb16e03e5b9c79d2aa` er bestået med 52 tests i Python, 6 tests i Node.js, syntakskontrol af destinationsscriptet, begge RPM-arkitekturer og pakkeverifikation. Releasejobbet blev korrekt sprunget over, fordi der ikke var et tag.
- Destinationsvalidering af strygning, sidesnap, sideindikator og visning uden morgendagens priser afventer på Jolla Phone 2026.

## Historisk checkpoint for Session01spor01

- Basis for nærværende checkpoint: `89bcce47e6223ee58c821ba0e8cb611f751ae89b` på `main`.
- Seneste integrerede programændring: `f1b076d011c51d165cca0c43f438cbf1a79e7b82`.
- Integration: [PR #11](https://github.com/storefyr/Straumr/pull/11), [PR #12](https://github.com/storefyr/Straumr/pull/12), [PR #13](https://github.com/storefyr/Straumr/pull/13), [PR #14](https://github.com/storefyr/Straumr/pull/14), [PR #15](https://github.com/storefyr/Straumr/pull/15), [PR #16](https://github.com/storefyr/Straumr/pull/16) og [PR #17](https://github.com/storefyr/Straumr/pull/17) er integreret med rebase. Tidligere integrationshistorik bevares i git-historikken.
- Den historiske udgivelse [v2.0.0](https://github.com/storefyr/Straumr/releases/tag/v2.0.0) blev offentliggjort 2026-12-31T20:35:03Z. Destinationsvalideringen af denne version på Jolla Phone 2026 var “Alt OK”. Efterfølgende udgivelser findes under [udgivelser](https://github.com/storefyr/Straumr/releases).
- De integrerede forbedringer kræver destinationsvalidering. Den aktuelle publiceringsstatus fremgår af udgivelsesoversigten.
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

- Følgende lokale kontroller er bestået for den aktuelle programmelstand:
  - `PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tests -p 'test_*.py' -v`: **36 tests bestået**.
  - `node tests/test_price_utils.js`: **6 tests bestået**.
  - `sh -n cleanup-straumr-dconf.sh` og `sh -n update-straumr.sh`.
  - `node --check qml/js/PriceUtils.js`.
  - QML-blokkontrol, YAML-parse og `git diff --check`.
  - Syntakskontrol af den dokumenterede `mktemp`-kommando.
- Dconf-testene bruger isolerede `dconf`- og `systemctl`-dobbeltgængere. De omfatter succesfuld og mislykket gendannelse samt kontrol af, at resultatloggen findes før genstart.
- C++-kompilering og QML-kørsel er ikke udført lokalt, fordi Sailfish-byggesættet ikke findes i sandkassen. [CI-run 53119229752](https://github.com/storefyr/Straumr/actions/runs/53119229752) for det oprindelige programcommit og [CI-run 53119707740](https://github.com/storefyr/Straumr/actions/runs/53119707740) for den oprindelige endelige HEAD er begge bestået med 24 tests, begge RPM-arkitekturer og `verify-packages`.
- [Main-CI 53120432825](https://github.com/storefyr/Straumr/actions/runs/53120432825) for den integrerede stand `2b9a933ed6303dfba68eddef4b07b9ad250faf9e` er bestået med 24 tests, bygning af både `aarch64` og `armv7hl` samt `verify-packages`. Releasejobbet blev korrekt sprunget over, fordi der ikke var et tag.
- [Main-CI 53143173631](https://github.com/storefyr/Straumr/actions/runs/53143173631) for den integrerede tarifrettelse `c6bf36e7420d3eca142d645ad3566d8772d313e7` er bestået med versionskontrol, tests, begge RPM-arkitekturer og `verify-packages`.
- Tarifvalg, generationskontrol, fejlvisning og grafens negativprisforløb kræver ny destinationsvalidering på Jolla Phone 2026. De må ikke betragtes som destinationsbekræftede alene ud fra CI og de lokale kontroller.
- [CI-run 53033859140](https://github.com/storefyr/Straumr/actions/runs/53033859140) for `v2.0.0`: historisk bygning og offentliggørelse bestået.
- [CI-run 53043118292](https://github.com/storefyr/Straumr/actions/runs/53043118292) for Node.js 24-actionopdateringen: historisk bestået uden Node.js 20-advarsler.
- [CI-run 53050807684](https://github.com/storefyr/Straumr/actions/runs/53050807684) for den gennemførte dconf-ændring: historisk bestået med 22 tests.

| Historisk RPM-fil fra v2.0.0 | SHA-256 |
|---------|---------|
| `harbour-straumr-2.0.0-1.aarch64.rpm` | `ec557730f5d5d05d30ba13a4e0c389ed85f6395ffd9f7a1a7209ac107bcd8853` |
| `harbour-straumr-2.0.0-1.armv7hl.rpm` | `ea6fa1f752556f1c3b79808f386edfb82f1eab3cc21256665f00aa6afbe9b095` |

## Næste realisering

- Afprøv de tidligere prisfejlstier, breddeændringer, negative totalpriser og annullering af forældede svar på Jolla Phone 2026.
- HTTP 429 og `Retry-After` må kun observeres ved naturligt forekommende fejl og må ikke fremprovokeres med gentagne kald.
- Releaseaktionens resultat registreres via dynamiske CI-henvisninger, og artefaktkontrolsummer verificeres efter download.
- Den forbedrede dconf-version skal kun anvendes efter særskilt vurdering; den allerede gennemførte migration skal ikke gentages.

## Afvigelser

- Den forbedrede dconf-version er testet med dobbeltgængere, men ikke kørt på Jolla Phone 2026. Den historiske destinationsvalidering gælder den tidligere scriptversion.
- Releasevejen valideres gennem tagkørsler. Resultatet for `v2.0.1` er registreret her efter afvist notatredigering; `v2.0.2`, `v2.0.3` og `v2.0.4` har dynamiske CI-henvisninger i udgivelsesnoterne.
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

- Udgivelsen blev publiceret 2027-01-01T11:21:24Z fra tagcommit `3a5da0f0738d1f6ffcc6ced18cc2084c2ad10328` efter versionsbump på main-standen `9f501f1dcd16a034a61a4783efcd419bc2224aaf`.
- [CI-run 53130960228](https://github.com/storefyr/Straumr/actions/runs/53130960228) er bestået med versionskontrol, tests, begge RPM-builds, pakkeverifikation og publicering.
- [Udgivelsessiden](https://github.com/storefyr/Straumr/releases/tag/v2.0.1) indeholder artefakterne og de automatiske ændringsnoter.
- Redigering af udgivelsesnoterne blev afvist med “Editing GitHub releases is not allowed.” De automatiske noter er derfor uændrede, og valideringsoplysningerne registreres her.
- CI kontrollerede, at YAML, RPM-specfil, opdateringsskript og tag havde samme version. Qmake-kontrollen er tilføjet senere.

| RPM-fil fra v2.0.1 | SHA-256 |
|--------------------|---------|
| `harbour-straumr-2.0.1-1.aarch64.rpm` | `acb0ef40a6d4e2f950a25a325b8c6e702e3444671731ff6e8fb39a34a88fe604` |
| `harbour-straumr-2.0.1-1.armv7hl.rpm` | `1bfb6e47d64be5578c9e0f28137e94c6b6ba41f20cf69a8230a398667a412935` |

- Destinationsvalidering af de nye prisforbedringer afventer og må ikke forveksles med den automatiserede bygning og pakkeverifikation.

## Versionsvisning

- Arbejdsgrundlag: `3a5da0f0738d1f6ffcc6ced18cc2084c2ad10328`. Implementeringen findes på `vibe/versionsvisning-8411bd`; aktuel integrationsstatus fremgår af git-historikken.
- Qmake-definitionen `VERSION` eksponeres gennem `applicationVersion` og QML-egenskaben `straumrVersion`. Versionsnummeret vises først i bundteksten på både hovedside og cover.
- Hovedsidens rulleområde reserverer plads til bundteksten, og coverets bundtekst brydes over flere linjer ved behov.
- Versionsvisningen er versionsbestemt til [v2.0.2](https://github.com/storefyr/Straumr/releases/tag/v2.0.2); den tidligere pakkeversion `2.0.1` er bevaret som historisk reference.
- Lokale kontroller omfatter 28 Python-tests og 6 Node-tests.
- [CI-run 53133050462](https://github.com/storefyr/Straumr/actions/runs/53133050462) for programcommit `6b762292d3f5c41245d2d6b10bad3cb4672a1fa9` er bestået med versionskontrol, begge RPM-arkitekturer og `verify-packages`.
- Et skærmbillede fra Jolla Phone 2026 bekræftede `Straumr 2.0.2` nederst på hovedsiden. Coverets og bundtekstens visuelle placering er efterfølgende godkendt i `v2.0.4`. Øvrige prisforbedringer vurderes separat.

## Udgivelse v2.0.2

- Udgivelsesgrundlaget er main-standen `8f748408483771d542f983f23ec38239b0e211cb` efterfulgt af versionsbump til `2.0.2`.
- Udgivelsen blev publiceret 2027-01-01T12:24:17Z fra tagcommit `20fbbf1b40a1ca7fe86c2c208bddd6a669fa04b6`.
- Udgivelsen omfatter versionsvisningen på hovedside og cover samt de tidligere prisforbedringer.
- YAML, RPM-specfil, qmake og opdateringsskript er opdateret til `2.0.2`, så den viste version og pakkeversionen stemmer overens.
- [Main-CI 53137213121](https://github.com/storefyr/Straumr/actions/runs/53137213121) og [release-CI 53137694431](https://github.com/storefyr/Straumr/actions/runs/53137694431) er bestået. [Udgivelsessiden](https://github.com/storefyr/Straumr/releases/tag/v2.0.2) indeholder artefakter og ændringsnoter med dynamisk henvisning til workflow-revision og CI-run.

| RPM-fil fra v2.0.2 | SHA-256 |
|--------------------|---------|
| `harbour-straumr-2.0.2-1.aarch64.rpm` | `2fe3fe3334cb265a01734f570543d4e86999b734931df6a7bb3cc0f1fb9be44d` |
| `harbour-straumr-2.0.2-1.armv7hl.rpm` | `3c69e958cd44578f1ec9e925dbb4f6d5633654a6e9fe5941a432052709829834` |

- Skærmbilledet bekræftede versionsvisningen på hovedsiden i `v2.0.2`. Coverets og bundtekstens placering er efterfølgende godkendt i `v2.0.4`; øvrige prisfejlstier er registreret separat.

## Udgivelse v2.0.3

- Udgivelsesgrundlaget er main-standen `c6bf36e7420d3eca142d645ad3566d8772d313e7` efter integrationen af PR #11, efterfulgt af versionsbump til `2.0.3` i PR #12.
- Udgivelsen blev publiceret 2027-01-01T13:36:05Z fra tagcommit `4f6d46bb1519b50c160d076ffcfb0dff614b5656`.
- Udgivelsen omfatter daglig proceslokal tarifmellemlagring, HTTP-statusvisning, `Retry-After`, annullering af forældede svar samt de tidligere prisforbedringer og versionsvisningen.
- YAML, RPM-specfil, qmake, opdateringsskript og installationsvejledningen er opdateret til `2.0.3`, så den viste version og pakkeversionen stemmer overens.
- [PR-CI 53144711846](https://github.com/storefyr/Straumr/actions/runs/53144711846), [main-CI 53145130715](https://github.com/storefyr/Straumr/actions/runs/53145130715) og [release-CI 53145547158](https://github.com/storefyr/Straumr/actions/runs/53145547158) er bestået med versionskontrol, tests, begge RPM-arkitekturer og `verify-packages`. Releasejobbet publicerede udgivelsen efter pakkeverifikationen.
- [Udgivelsessiden](https://github.com/storefyr/Straumr/releases/tag/v2.0.3) indeholder begge artefakter og ændringsnoter med verificeret tag, workflow-revision og CI-henvisning uden uevaluerede udtryk.

| RPM-fil fra v2.0.3 | Størrelse | SHA-256 |
|--------------------|-----------|---------|
| `harbour-straumr-2.0.3-1.aarch64.rpm` | 51196 byte | `20c20d57e0d80a227d841b463f3229e8805e4cb57006d108657da6cc51a58e44` |
| `harbour-straumr-2.0.3-1.armv7hl.rpm` | 47859 byte | `4fa7fac0ebb8aa0db1b7d53656f655a1b5050bb89fefc7eaf1261ef2036b3730` |

- Kontrolsummerne og RPM-signaturerne er verificeret efter download fra udgivelsen. Destinationsafprøvningen bekræftede versionsvisning og HTTP 429-visning, men afslørede resterende kaldproblemer, som er registreret nedenfor.

## Tarifmellemlager og kaldgrænser

- Arbejdsgrundlag: `20fbbf1b40a1ca7fe86c2c208bddd6a669fa04b6`. Implementeringen på `vibe/tarifcache-8411bd` er integreret gennem [PR #11](https://github.com/storefyr/Straumr/pull/11) med rebase.
- Gyldige tariffer mellemlagres for den aktuelle kalenderdag i den kørende proces og genbruges ved spotopdateringer. Spotpriserne opdateres fortsat hvert 15. minut. En genstart kan give et nyt kald samme dag.
- HTTP-status vises i tariffejl. HTTP 429 respekterer `Retry-After` med en standardpause på 300 sekunder, når headeren mangler eller er ugyldig; øvrige fejl får en pause på 60 sekunder.
- Forældede aktive netværkssvar annulleres ved ny opdateringsgeneration, så hurtige manuelle opdateringer ikke skaber unødige parallelle kald.
- Baggrunden er Energinets [API-vejledning](https://www.energidataservice.dk/guides/api-guides), som anbefaler at respektere opdateringsfrekvens og undgå gentagne kald efter uændrede data.
- Lokale kildereggressionstests omfatter 32 Python-tests og 6 Node-tests.
- [CI-run 53140244034](https://github.com/storefyr/Straumr/actions/runs/53140244034) for programcommit `79e32ede82b1c4107a98f3b13a12c2ed14f4f17d` og [CI-run 53140786832](https://github.com/storefyr/Straumr/actions/runs/53140786832) for det daværende PR-hoved er bestået med versionskontrol, begge RPM-arkitekturer og `verify-packages`.
- Destinationsfundene for denne implementering og den efterfølgende rettelse er registreret nedenfor. CI er ikke runtime-bevis for netværksadfærden.

## Udgivelse v2.0.4

- Udgivelsesgrundlaget er main-standen `f1b076d011c51d165cca0c43f438cbf1a79e7b82` efter integrationen af PR #14, efterfulgt af versionsbump til `2.0.4` i PR #15.
- Udgivelsen blev publiceret 2027-01-01T15:43:51Z fra tagcommit `b4353fc0af3f0befa4c926288a6769ae0b281a82`.
- Udgivelsen samler alle fire tariffer i ét kald, forhindrer parallell coveropdatering og bevarer en aktiv `Retry-After`.
- YAML, RPM-specfil, qmake, opdateringsskript og installationsvejledningen er opdateret til `2.0.4`, så den viste version og pakkeversionen stemmer overens.
- [PR-CI 53159453967](https://github.com/storefyr/Straumr/actions/runs/53159453967), [main-CI 53159863954](https://github.com/storefyr/Straumr/actions/runs/53159863954) og [release-CI 53160280812](https://github.com/storefyr/Straumr/actions/runs/53160280812) er bestået med versionskontrol, 36 Python-tests, 6 Node-tests, begge RPM-arkitekturer og `verify-packages`. Releasejobbet publicerede udgivelsen efter pakkeverifikationen.
- [Udgivelsessiden](https://github.com/storefyr/Straumr/releases/tag/v2.0.4) indeholder begge artefakter og ændringsnoter med verificeret tag, workflow-revision og CI-henvisning uden uevaluerede udtryk.

| RPM-fil fra v2.0.4 | Størrelse | SHA-256 |
|--------------------|-----------|---------|
| `harbour-straumr-2.0.4-1.aarch64.rpm` | 53189 byte | `dedf50a57947ded62b8154d43ca3844c14eec957af95a69ff16a5625aed07e7f` |
| `harbour-straumr-2.0.4-1.armv7hl.rpm` | 49926 byte | `435988fdef8cac5492a7b84d3b4c4bce2aafcab3c6ef1d63676f95084218b880` |

- Kontrolsummerne og RPM-signaturerne er verificeret efter download fra udgivelsen. Den rettede netværksadfærd er destinationsvalideret som beskrevet nedenfor.

## Destinationsvalidering af v2.0.4

- Loggen fra Jolla Phone 2026 den 2027-01-01 17:02:36–17:03:21 kommer fra processen `harbour-straumr[4700]` og indeholder den nye logtekst for det kombinerede tarifkald.
- Første opdatering hentede 192 spotposter og startede ét kombineret tarifkald. Svaret indeholdt 62 tarifposter og gav `system=0.049`, `transmission=0.056`, `elafgift=0.008` og `nettarifC=ja`.
- Opdateringerne 17:02:50, 17:03:15 og 17:03:21 hentede hver 192 spotposter og genbrugte de samme tariffer uden et nyt kombineret tarifkald. Fire opdateringer brugte dermed ét tarifkald og bekræfter den proceslokale daglige mellemlagring.
- Der var kun én opdatering før 17:02:50, så den tidligere dobbelte opstart optrådte ikke i dette forløb. Ingen HTTP 429 optrådte i den validerede log.
- Loggen bekræfter netværks- og mellemlageradfærden. En efterfølgende destinationsmelding godkender coverets og bundtekstens visuelle placering.
- HTTP 429 og bevarelse af en kortere aktiv `Retry-After` er ikke afprøvet i det vellykkede forløb og må ikke fremprovokeres.

## Destinationsfund for v2.0.3 og kombineret tarifkald

- Et skærmbillede fra 2027-01-01 16:04:11 bekræfter `Straumr 2.0.3` og HTTP 429 for Nettarif C, Transmissions nettarif og Elafgift med en angivet ventetid på 36 sekunder. Systemtarif er ikke nævnt i fejlen.
- Loggen fra 2027-01-01 16:08:43 bekræfter den nye tekst om HTTP 429 og en nedtællende pause fra 59 til 44 sekunder. Samme log viser to opdateringer samme sekund og fire parallelle tarifkald. Systemtarif og Transmissions nettarif modtog poster, mens Nettarif C og Elafgift fik HTTP 429.
- [Dataset-metadata](https://api.energidataservice.dk/meta/dataset/DatahubPricelist) angiver daglig opdatering, anbefaler ét kald pr. GLN- og ChargeTypeCode-kombination pr. dag og præciserer, at kaldgrænsen gælder hele datasættet. Metadata anbefaler også kombinerede GLN- og ChargeTypeCode-filtre.
- Den konkrete dobbeltstart kom fra både `PriceModel`-konstruktøren og coverets aktivering. De fire parallelle kald øgede belastningen på datasetniveau. Standardpausen på 60 sekunder kunne desuden erstatte en kortere aktiv `Retry-After`.
- Rettelsen på `vibe/tarifkald-8411bd` samler alle fire tariffer i ét kald med GLN-, ChargeType- og ChargeTypeCode-filtre. Lokale valg kræver den præcise kombination samt ChargeType `D03` og en gyldig periode. Talvalideringen er uændret.
- Coveraktivering bruger `refreshIfIdle()`, så en igangværende opdatering ikke startes parallelt. Manuel opdatering kan stadig annullere forældede svar. En aktiv `Retry-After` bevares, mens øvrige fejl får 60 sekunders pause og manglende eller ugyldig header ved HTTP 429 får 300 sekunder.
- Lokale kontroller er bestået med 36 Python-tests og 6 Node-tests. Rettelsen er integreret gennem PR #14 og versionsbestemt til `2.0.4`. Den efterfølgende destinationsvalidering er registreret ovenfor.
