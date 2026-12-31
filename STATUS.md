# Status for Session01spor01

## Gældende checkpoint

- Basis for oprydningen: `edb418d` på `main`.
- Programændringer på `main`: `9c171141b9ff00d66d0973bf0624e147d4270fdc`.
- Gældende `main` og mærkning `v2.0.0`: `a09f86974c77b6d6315b86e3448b51dc561fe061`.
- Integration: [pull request #2](https://github.com/storefyr/Straumr/pull/2) er integreret med rebase. Referencerne i dette checkpoint peger på de nye indskrivninger på `main`.
- Udgivelse: [v2.0.0](https://github.com/storefyr/Straumr/releases/tag/v2.0.0), offentliggjort 2026-12-31T20:35:03Z.
- Omfang: hovedside, covervisning, prisdata og opdatering på Jolla Phone 2026.

## Realiserede beslutninger

- Den mislykkede begivenhedsvisningswidget er fjernet fra projektmappens gældende tilstand. Tidligere versioner bevares uændret i versionshistorikken.
- `debug-widget.sh`, `fix-dconf.sh` og `WIDGET-TROUBLESHOOTING.md` er fjernet.
- `PriceModel` ejer datahentning og totalprisberegning. `PriceUtils.js` indeholder kun visningshjælpere.
- Dublerede prisberegninger og ubrugte modelmetoder er fjernet.
- Opdateringsskriptet opgraderer uden forudgående afinstallation, ændrer ikke dconf og genstarter ikke Lipstick.

## Validering

- Statiske kontroller, 13 funktionstests af `PriceUtils.js` og lokale tests med testdobbeltgængere for opdateringsskriptet: bestået.
- Filindholdet på `main` er kontrolleret identisk med det validerede head fra pull request #2.
- [CI-run 53033003413](https://github.com/storefyr/Straumr/actions/runs/53033003413) for pull request #2: bestået.
- [CI-run 53033828097](https://github.com/storefyr/Straumr/actions/runs/53033828097) for `main`: bestået.
- [CI-run 53033859140](https://github.com/storefyr/Straumr/actions/runs/53033859140) for `v2.0.0`: bygning og offentliggørelse bestået.
- Begge RPM-filer er hentet fra udgivelsen og kontrolleret for gyldig RPM-signatur og forventet filnavn.

| RPM-fil | SHA-256 |
|---------|---------|
| `harbour-straumr-2.0.0-1.aarch64.rpm` | `ec557730f5d5d05d30ba13a4e0c389ed85f6395ffd9f7a1a7209ac107bcd8853` |
| `harbour-straumr-2.0.0-1.armv7hl.rpm` | `ea6fa1f752556f1c3b79808f386edfb82f1eab3cc21256665f00aa6afbe9b095` |

## Næste realisering

Destinationsvalidering kræver fysisk adgang til Jolla Phone 2026:

1. Åbn Terminal på Jolla Phone 2026.
2. Kør `curl -LO https://raw.githubusercontent.com/storefyr/Straumr/main/update-straumr.sh && sh update-straumr.sh 2.0.0 aarch64`.
3. Indtast sikkerhedskoden, når `devel-su` beder om den, og vent til installationen meldes afsluttet.
4. Åbn Straumr fra programoversigten. Kontrollér, at aktuel totalpris samt grafer for i dag og i morgen vises uden fejl.
5. Træk ned på hovedsiden for manuel opdatering, og kontrollér, at opdateringen gennemføres uden fejl.
6. Stryg fra hjemmeskærmen til venstre til covervisningen. Kontrollér aktuel totalpris og prisgrafer.
7. Registrér resultatet og eventuelle fejl i et nyt checkpoint.

## Afvigelser

- Den endelige destinationsvalidering resterer.
- CI melder, at Node.js 20 er udfaset for flere anvendte actions. Kørslerne tvinges til Node.js 24 og er bestået; advarslen består og bør indgå i en senere CI-forbedring.
