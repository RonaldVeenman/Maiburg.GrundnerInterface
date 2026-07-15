# Referentie-input – Terugmeldingen van de Grundner-machine (machine → BC)

Deze map bevat **voorbeeld-inputbestanden**: de berichten die de Grundner Gateway
terugstuurt naar Business Central. Hiermee kun je de (toekomstige)
inbound-verwerking voorbereiden en testen zonder echte machine.

> **Let op – voorlopig formaat.** De inbound-richting is in de huidige extensie
> **nog niet geïmplementeerd** (zie de toekomstige fases in de bouwgids). De
> exacte veldindeling van onderstaande bestanden moet nog worden **geverifieerd
> tegen de Grundner Gateway Communication v3.6** (§2.2 `!F`, §1.14 `?m`/`!c`,
> §1.12 `<U`/`!u`). Beschouw dit als een startpunt/scaffolding, niet als de
> definitieve specificatie.

Alle voorbeelden zijn consistent met de outbound-referentie in `../outbound/`
(opdracht **Job No. `MB240001`**, uitvoerplaats **1**). Conventies zoals bij
outbound: puntkomma-gescheiden, geen headerregel, encoding **Windows-1252**.

| Bestand | Grundner-commando | Richting | Betekenis |
|---|---|---|---|
| `delivery_report.csv` | `!F` (§2.2) | machine → BC | Bevestiging van succesvolle aflevering per regel |
| `stock_query_response.csv` | `!c` (§1.14) | machine → BC | Antwoord op een voorraadopvraging per typenummer |
| `cancel_confirmation.csv` | `!u` (§1.12) | machine → BC | Bevestiging van het annuleren van een opdracht |

## Veronderstelde veldindeling (te bevestigen)

### `delivery_report.csv` (`!F`)
```
job-no;type;quantity;uitvoerplaats;resultcode
```
- `resultcode`: `0` = succesvol afgeleverd, anders foutcode.

### `stock_query_response.csv` (`!c`)
```
type;beschikbaar-aantal
```

### `cancel_confirmation.csv` (`!u`)
```
job-no;resultcode
```
- `resultcode`: `0` = geannuleerd, anders foutcode.

## Zo test je ermee

1. Plaats deze bestanden in de (test)map die je als **inbound** gaat gebruiken
   (bijv. `inbound/` in dezelfde Azure-container, naast `outbound/`).
2. Zodra de inbound-verwerking is gebouwd, laat je die de bestanden inlezen en
   controleer je of BC:
   - de bijbehorende **Grundner Verzonden Opdracht** op status **Bevestigd** zet
     (bij `!F`);
   - een voorraadoverzicht toont (bij `!c`);
   - de opdracht als geannuleerd markeert (bij `!u`).
3. Vergelijk het ingelezen resultaat met de verwachting hieronder.

| Bestand | Verwacht effect in BC (toekomstige fase) |
|---|---|
| `delivery_report.csv` | Opdracht `MB240001` → status **Bevestigd** |
| `stock_query_response.csv` | Voorraad per typenummer zichtbaar |
| `cancel_confirmation.csv` | Opdracht `MB240001` → geannuleerd |
