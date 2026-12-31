# Status for Session01spor01

## Gældende checkpoint

- Basis for oprydningen: `edb418d` på `main`.
- Programændringer: `9c171141b9ff00d66d0973bf0624e147d4270fdc`.
- Udgivet programmelstand og mærkning `v2.0.0`: `a09f86974c77b6d6315b86e3448b51dc561fe061`.
- Udgivelse: [v2.0.0](https://github.com/storefyr/Straumr/releases/tag/v2.0.0), offentliggjort 2026-12-31T20:35:03Z.
- Destinationsvalidering af programmet på Jolla Phone 2026: “Alt OK”.
- Dconf-oprydning 2026-12-31: gennemført med resultatet “Alt OK” for Straumr samt vejr- og kalenderwidgets efter Lipstick-genstart.
- Endelig widgetliste: kun vejr og kalender i deres oprindelige rækkefølge.
- Backup: `/home/defaultuser/straumr-dconf-backup-20261231T232455.ini`, rettigheder `600`.
- Backup-SHA-256: `4f7f7f9af2af241603e6a0acccea346b2d21ea0e4fc7080ddd6f491c7e8e6f6e`.
- Lipstick-status efter genstart: `active`.
- `cleanup-straumr-dconf.sh`: 22 tests bestået, placeret uden for RPM-pakken.

## Realiserede beslutninger

- Den mislykkede begivenhedsvisningswidget og tilhørende fejlsøgningsspor er fjernet fra projektets gældende tilstand.
- `PriceModel` ejer datahentning og totalprisberegning. `PriceUtils.js` indeholder kun visningshjælpere.
- Opdateringsskriptet opgraderer uden forudgående afinstallation og ændrer ikke dconf.
- CI-actions anvender Node.js 24 gennem `actions/checkout@v7`, `actions/upload-artifact@v7`, `actions/download-artifact@v8` og `softprops/action-gh-release@v3`.
- Den bekræftede dconf-rest er fjernet med det separate script. Vejr, kalender og deres rækkefølge er bevaret.

## Validering

- Programmets destinationsvalidering på Jolla Phone 2026: “Alt OK”.
- Dconf-oprydningens destinationsvalidering: “Alt OK” for Straumr samt vejr- og kalenderwidgets.
- 22 tests af `cleanup-straumr-dconf.sh` med isolerede `dconf`- og `systemctl`-dobbeltgængere: bestået lokalt og i [CI-run 53046797513](https://github.com/storefyr/Straumr/actions/runs/53046797513).
- Den samlede kommando med kontrolsumkontrol, backup, oprydning, genstart og automatisk slutfremvisning: verificeret med testdobbeltgængere og derefter gennemført på destinationen.
- [CI-run 53033859140](https://github.com/storefyr/Straumr/actions/runs/53033859140) for `v2.0.0`: bygning og offentliggørelse bestået.
- [CI-run 53043118292](https://github.com/storefyr/Straumr/actions/runs/53043118292) for Node.js 24-actionopdateringen: bestået uden Node.js 20-advarsler.
- Dconf-ændringens samlede validering har [pull request #4](https://github.com/storefyr/Straumr/pull/4) som valideringsgrundlag.
- Terminalens uddata forsvandt ved genstart. Aktuel liste, backup-sti, rettigheder, kontrolsum og Lipstick-status blev efterfølgende genetableret med skrivebeskyttede kommandoer.

| RPM-fil | SHA-256 |
|---------|---------|
| `harbour-straumr-2.0.0-1.aarch64.rpm` | `ec557730f5d5d05d30ba13a4e0c389ed85f6395ffd9f7a1a7209ac107bcd8853` |
| `harbour-straumr-2.0.0-1.armv7hl.rpm` | `ea6fa1f752556f1c3b79808f386edfb82f1eab3cc21256665f00aa6afbe9b095` |

## Næste realisering

- Ingen kendte programmel-, dconf- eller destinationsmæssige restpunkter. [Pull request #4](https://github.com/storefyr/Straumr/pull/4) udgør validations- og integrationsgrundlaget for den gennemførte dconf-ændring.

## Afvigelser

- Ingen åbne afvigelser. Det forsvundne terminaloutput er erstattet af verificerede backup- og tilstandsoplysninger som dokumenteret i [DCONF-PLAN.md](DCONF-PLAN.md).
