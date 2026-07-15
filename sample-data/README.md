# Voorbeeldbestanden – Testen zonder echte Grundner-koppeling

Deze map bevat voorbeeldbestanden om de Grundner-koppeling te testen **zonder de
echte machine of Azure-omgeving**.

Er zijn twee soorten bestanden:

| Map | Doel |
|---|---|
| `master/` | Voorbeeld-**stamgegevens** om snel testdata in BC in te richten |
| `outbound/` | **Referentie-output**: exact het formaat dat de extensie zelf genereert |
| `inbound/` | **Referentie-input**: voorbeeld-terugmeldingen van de machine (voorlopig formaat) |

De extensie **exporteert** alleen (BC → machine). Er is geen import-functionaliteit
in BC; de `master/`-bestanden zijn bedoeld als invulhulp/naslag, niet om
automatisch te importeren.

---

## 1. Stamgegevens invoeren (`master/`)

Neem de waarden over in BC. Dit kan handmatig, of via een RapidStart
configuratiepakket dat je zelf op basis van deze kolommen samenstelt.

| Bestand | Waar invoeren in BC |
|---|---|
| `GrundnerOutputPlaces.csv` | Pagina **Grundner Uitvoerplaatsen** |
| `Items-GrundnerTypeNo.csv` | **Artikelkaart** → sneltab **Grundner** → *Grundner Typenr.* |
| `GrundnerSetup.txt` | Pagina **Grundner Instellingen** |

Zet daarna op de **Locatiekaart** van je testlocatie *Platenmagazijn* = aan en
kies een *Grundner Uitvoerplaatsnr.*

---

## 2. Testen zonder echte Azure/machine

Je hebt geen productie-Azure nodig. Kies één van deze opties:

### Optie A – Azurite (lokale Azure-emulator, aanbevolen)

1. Installeer Azurite: `npm install -g azurite` (of via de VS Code-extensie *Azurite*).
2. Start Azurite: `azurite --silent --location ./azurite --debug ./azurite/debug.log`
3. Maak in Azurite een container + submappen `outbound/` en `outbound/labels/`
   (bijv. met *Azure Storage Explorer* op `http://127.0.0.1:10000`).
4. Genereer een SAS-token in Storage Explorer en vul de **Grundner Instellingen**
   met het Azurite-account (`devstoreaccount1`) en dat token.
5. Verstuur een testpick en controleer of de bestanden verschijnen.

> Let op: Azurite gebruikt een andere host-URL dan productie. De huidige
> `Grundner Azure Blob`-codeunit bouwt de URL op als
> `https://{account}.blob.core.windows.net/...`. Voor Azurite (host
> `127.0.0.1:10000/devstoreaccount1`) kan een kleine aanpassing van de
> URL-opbouw nodig zijn. Gebruik anders Optie B of C.

### Optie B – Echte (test)Storage Account

Gebruik een gratis/test Azure Storage Account. Dit is het meest waarheidsgetrouw
en vereist geen codewijziging. Zie de hoofdhandleiding
`Inrichting-en-Testplan.md`.

### Optie C – Alleen formaat controleren

Wil je alleen de logica en het CSV-formaat controleren (niet de upload)? Verstuur
een pick en vergelijk de gegenereerde bestanden met de referentiebestanden in
`outbound/`. De verzendlogica logt bovendien alles in **Grundner Verzonden
Opdrachten** (met logregels), ook als je de daadwerkelijke upload naar een
testomgeving richt.

---

## 3. Referentie-output (`outbound/`)

Deze bestanden laten zien wat de extensie oplevert voor een voorbeeldopdracht
**Job No. `MB240001`**, uitvoerplaats **1**, met deze regels:

| Volgnr. | Regeltype | Artikel | Typenr. | Aantal |
|---|---|---|---|---|
| 1 | Dekplaat | DEKPLAAT | 15 | 1 |
| 2 | Pickregel | PLAAT-001 | 42 | 5 |
| 3 | Pickregel | PLAAT-002 | 108 | 2 |
| 4 | Afdekkarton | AFDEKKARTON | 99 | 1 |

| Bestand | Inhoud |
|---|---|
| `output_commissioning.csv` | De commissioning-lijst (§1.3, commando `!P`) |
| `MB240001.csv` | Positiebestand plaat 1 |
| `MB240001-2.csv` … `-4.csv` | Positiebestanden plaat 2 t/m 4 |

**Formaat commissioning-regel:** `job-no;type;quantity;uitvoerplaats;0;0;0;0;;`
**Formaat positieregel:** `X;Y;0;ElementID;`
**Encoding (productie):** Windows-1252, puntkomma-gescheiden, geen headerregel.

> De labels (`{JobNo}_{volgnr}.bmp`) worden als afbeelding gerenderd via report
> 51100 en zijn daarom niet als tekstvoorbeeld opgenomen.
