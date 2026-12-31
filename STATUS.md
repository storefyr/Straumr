# Status for Session01spor01

## Gældende checkpoint

- Basis for oprydningen: `edb418d` på `main`.
- Programændringer: `9c171141b9ff00d66d0973bf0624e147d4270fdc`.
- Udgivet programmelstand og mærkning `v2.0.0`: `a09f86974c77b6d6315b86e3448b51dc561fe061`.
- Udgivelse: [v2.0.0](https://github.com/storefyr/Straumr/releases/tag/v2.0.0), offentliggjort 2026-12-31T20:35:03Z.
- Destinationsvalidering på Jolla Phone 2026: bestået med resultatet “Alt OK”, meldt 2026-12-31.
- Dconf-inspektion 2026-12-31: vejr, kalender og `/usr/share/harbour-straumr/eventsview/PriceWidget.qml` blev fundet. Kun Straumr-posten er kandidat til fjernelse.
- Dconf-oprydning: `cleanup-straumr-dconf.sh` er implementeret og har bestået 22 tests. Destinationskørsel er ikke udført.
- Omfang: hovedside, covervisning, prisdata og opdatering på Jolla Phone 2026.

## Realiserede beslutninger

- Den mislykkede begivenhedsvisningswidget er fjernet fra projektmappens gældende tilstand. Tidligere versioner bevares uændret i versionshistorikken.
- `debug-widget.sh`, `fix-dconf.sh` og `WIDGET-TROUBLESHOOTING.md` er fjernet.
- `PriceModel` ejer datahentning og totalprisberegning. `PriceUtils.js` indeholder kun visningshjælpere.
- Dublerede prisberegninger og ubrugte modelmetoder er fjernet.
- Opdateringsskriptet opgraderer uden forudgående afinstallation, ændrer ikke dconf og genstarter ikke Lipstick.
- CI-actions anvender Node.js 24 gennem `actions/checkout@v7`, `actions/upload-artifact@v7`, `actions/download-artifact@v8` og `softprops/action-gh-release@v3`.
- Dconf-oprydningen ligger i et separat script uden for RPM-pakken og ændrer ikke `v2.0.0`-indholdet. Vejr, kalender og andre ikke-Straumr-poster skal bevares.

## Validering

- Statiske kontroller, 13 funktionstests af `PriceUtils.js` og lokale tests med testdobbeltgængere for opdateringsskriptet: bestået.
- Destinationsvalidering af `v2.0.0` på Jolla Phone 2026: “Alt OK”.
- 22 tests af `cleanup-straumr-dconf.sh` med isolerede `dconf`- og `systemctl`-dobbeltgængere: bestået 2026-12-31.
- [CI-run 53033828097](https://github.com/storefyr/Straumr/actions/runs/53033828097) for den udgivne `main`-tilstand: bestået.
- [CI-run 53033859140](https://github.com/storefyr/Straumr/actions/runs/53033859140) for `v2.0.0`: bygning og offentliggørelse bestået.
- [CI-run 53043118292](https://github.com/storefyr/Straumr/actions/runs/53043118292) for Node.js 24-actionopdateringen: bestået uden Node.js 20-advarsler.
- Dconf-scriptets samlede CI-validering har en separat pull request som valideringsgrundlag.
- Begge RPM-filer er hentet fra udgivelsen og kontrolleret for gyldig RPM-signatur og forventet filnavn.

| RPM-fil | SHA-256 |
|---------|---------|
| `harbour-straumr-2.0.0-1.aarch64.rpm` | `ec557730f5d5d05d30ba13a4e0c389ed85f6395ffd9f7a1a7209ac107bcd8853` |
| `harbour-straumr-2.0.0-1.armv7hl.rpm` | `ea6fa1f752556f1c3b79808f386edfb82f1eab3cc21256665f00aa6afbe9b095` |

## Næste realisering

- Kør den samlede kommando i [DCONF-PLAN.md](DCONF-PLAN.md) på Jolla Phone 2026. Kommandoen henter, kontrolsumverificerer og kører scriptet uden manuelle mellemtrin og er verificeret med testdobbeltgængere.
- Forventet restliste er vejr- og kalenderposterne i deres oprindelige rækkefølge.
- Registrér scriptets backupsti, SHA-256-kontrolsum, efterfølgende `dconf read` og funktionskontrol af Straumr og systemwidgets.

## Afvigelser

- Ingen kendte programmel- eller valideringsafvigelser efter resultatet “Alt OK”.
- Den bekræftede dconf-rest er ikke fjernet endnu. Scriptet er testet, men destinationskørslen resterer.
