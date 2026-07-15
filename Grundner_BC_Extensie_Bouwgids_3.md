# Grundner Koppeling – Bouwgids Business Central Extensie

> **Project:** Koppeling Grundner Platenmagazijn ↔ Microsoft Dynamics 365 Business Central  
> **Opdrachtgever:** Maiburg Hout B.V., Waalwijk  
> **Implementatiepartner:** GAC Business Solutions  
> **Versie bouwgids:** 1.0  
> **Datum:** Juli 2026

---

## Inhoudsopgave

1. [Vereisten en voorbereiding](#1-vereisten-en-voorbereiding)
2. [Projectstructuur](#2-projectstructuur)
3. [app.json configuratie](#3-appjson-configuratie)
4. [Fase 1 – Stamgegevens en inrichting](#4-fase-1--stamgegevens-en-inrichting)
5. [Fase 2 – Logboektabellen en tussenscherm](#5-fase-2--logboektabellen-en-tussenscherm)
6. [Fase 3 – Verzendknop en statusbeheer](#6-fase-3--verzendknop-en-statusbeheer)
7. [Fase 4 – CSV-generatie (§1.3 Grundner)](#7-fase-4--csv-generatie-13-grundner)
8. [Fase 5 – Azure Blob Storage verbinding](#8-fase-5--azure-blob-storage-verbinding)
9. [Fase 6 – Labelgeneratie (§1.8 Version 2)](#9-fase-6--labelgeneratie-18-version-2)
10. [Fase 7 – Instellingenpagina](#10-fase-7--instellingenpagina)
11. [Fase 8 – Volgordebepaling tussenscherm](#11-fase-8--volgordebepaling-tussenscherm)
12. [Fase 9 – Permissiesets](#12-fase-9--permissiesets)
13. [Copilot-prompts per fase](#13-copilot-prompts-per-fase)
14. [Testscenario's](#14-testscenarios)
15. [Veelvoorkomende fouten en oplossingen](#15-veelvoorkomende-fouten-en-oplossingen)

> **Let op:** paragraaf 1.1 t/m 1.2 beschrijven de projectinitialisatie en het gebruik van GitHub Copilot Chat. Er wordt geen Docker-container gebruikt – de extensie wordt rechtstreeks gepubliceerd naar de BC-omgeving van GAC Business Solutions.

---

## 1. Vereisten en voorbereiding

### 1.1 AL-project initialiseren in VS Code

De extensie wordt ontwikkeld en gepubliceerd naar de bestaande Business Central-omgeving van Maiburg Hout B.V. / GAC Business Solutions. Er is geen lokale Docker-container nodig.

1. Open VS Code
2. Druk op `Ctrl+Shift+P` → kies **AL: Go!**
3. Kies de serverversie die overeenkomt met de BC-omgeving (BC 24 of hoger)
4. Geef de projectmap op, bijvoorbeeld `C:\Projects\GrundnerKoppeling`
5. Kies **Your own server** en vul het serveradres van de BC-omgeving in, inclusief poort en tenant

VS Code maakt automatisch een basisstructuur aan met `app.json` en een voorbeeldobject.

> **Afstemmen met GAC Business Solutions:** vraag het serveradres, de tenant-ID, het object-ID-bereik en de publishcredentials op voordat je begint.

### 1.2 GitHub Copilot Chat openen

Druk op `Ctrl+Shift+I` om het Copilot Chat-venster te openen. Gebruik dit venster voor alle prompts uit hoofdstuk 13. Gebruik **niet** de inline-suggesties voor langere contextuele opdrachten – het chatvenster geeft betere resultaten voor volledige AL-objecten.

---

## 2. Projectstructuur

Gebruik de volgende mappenstructuur. Maak alle mappen aan voordat je begint met coderen:

```
GrundnerKoppeling/
│
├── app.json
├── .vscode/
│   └── launch.json
│
├── src/
│   ├── tableext/                  # TableExtensions op standaard BC-tabellen
│   │   ├── LocationExt.TableExt.al
│   │   ├── ItemExt.TableExt.al
│   │   ├── WarehouseActivityHeaderExt.TableExt.al
│   │   └── WarehouseActivityLineExt.TableExt.al
│   │
│   ├── tables/                    # Nieuwe tabellen
│   │   ├── GrundnerSetup.Table.al
│   │   ├── GrundnerOutputPlace.Table.al
│   │   ├── GrundnerPickLog.Table.al
│   │   └── GrundnerPickLogLine.Table.al
│   │
│   ├── pageext/                   # PageExtensions op standaard BC-pagina's
│   │   ├── LocationCardExt.PageExt.al
│   │   ├── ItemCardExt.PageExt.al
│   │   └── WarehousePickExt.PageExt.al
│   │
│   ├── pages/                     # Nieuwe pagina's
│   │   ├── GrundnerSetup.Page.al
│   │   ├── GrundnerOutputPlaceList.Page.al
│   │   ├── GrundnerPickLogList.Page.al
│   │   ├── GrundnerPickLogCard.Page.al
│   │   └── GrundnerPickOrderSeq.Page.al
│   │
│   ├── codeunits/                 # Businesslogica
│   │   ├── GrundnerVerzending.Codeunit.al
│   │   ├── GrundnerAzureBlob.Codeunit.al
│   │   ├── GrundnerLabelGeneratie.Codeunit.al
│   │   └── GrundnerSetupMgt.Codeunit.al
│   │
│   ├── reports/                   # Rapporten
│   │   └── GrundnerLabel.Report.al
│   │
│   └── permissionsets/            # Permissiesets
│       ├── GrundnerGebruiker.PermissionSet.al
│       └── GrundnerBeheer.PermissionSet.al
│
└── .gitignore
```

### 2.1 .gitignore aanmaken

Maak een `.gitignore`-bestand aan in de projectroot:

```gitignore
# VS Code
.vscode/
*.app

# AL
*.g.xlf
*.xlf
Translations/

# Tijdelijke bestanden
*.tmp
*.bak
```

---

## 3. app.json configuratie

Pas de automatisch gegenereerde `app.json` aan als volgt:

```json
{
  "id": "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx",
  "name": "Grundner Koppeling",
  "publisher": "GAC Business Solutions",
  "version": "1.0.0.0",
  "brief": "Koppeling tussen Business Central en het Grundner platenmagazijn van Maiburg Hout B.V.",
  "description": "Verstuurt pickopdrachten vanuit Business Central naar het Grundner geautomatiseerde platenmagazijn via Azure Blob Storage. Inclusief labelgeneratie (BMP) en tussenscherm voor statusbeheer.",
  "privacyStatement": "",
  "EULA": "",
  "help": "",
  "url": "",
  "logo": "",
  "dependencies": [
    {
      "id": "63ca2fa4-4f03-4f2b-a480-172fef340d3f",
      "name": "System Application",
      "publisher": "Microsoft",
      "version": "24.0.0.0"
    },
    {
      "id": "437dbf0e-84ff-417a-965d-ed2bb9650972",
      "name": "Base Application",
      "publisher": "Microsoft",
      "version": "24.0.0.0"
    }
  ],
  "screenshots": [],
  "platform": "24.0.0.0",
  "application": "24.0.0.0",
  "idRanges": [
    {
      "from": 50000,
      "to": 50099
    }
  ],
  "resourceExposurePolicy": {
    "allowDebugging": true,
    "allowDownloadingSource": false,
    "includeSourceInSymbolFile": false
  },
  "runtime": "12.0",
  "features": ["NoImplicitWith"]
}
```

> **Let op:** het `id`-veld moet een unieke GUID zijn. Genereer er een via `Ctrl+Shift+P` → **Insert GUID**. Stem het `idRanges`-bereik af met GAC Business Solutions voordat de extensie naar productie gaat.

---

## 4. Fase 1 – Stamgegevens en inrichting

### Objectenoverzicht

| Object | Type | Nummer | Bestand |
|---|---|---|---|
| Location (uitbreiding) | TableExtension | n.v.t. | `LocationExt.TableExt.al` |
| Item (uitbreiding) | TableExtension | n.v.t. | `ItemExt.TableExt.al` |
| Grundner Uitvoerplaats | Table | 50000 | `GrundnerOutputPlace.Table.al` |
| Location Card (uitbreiding) | PageExtension | n.v.t. | `LocationCardExt.PageExt.al` |
| Item Card (uitbreiding) | PageExtension | n.v.t. | `ItemCardExt.PageExt.al` |
| Grundner Uitvoerplaats Lijst | Page | 50000 | `GrundnerOutputPlaceList.Page.al` |

### 4.1 TableExtension – Location

**Bestand:** `src/tableext/LocationExt.TableExt.al`

Voeg toe aan table 14 (Location):

| Veld | Type | Validatie |
|---|---|---|
| `Platenmagazijn` | Boolean | — |
| `Grundner Uitvoerplaatsnummer` | Integer | Bereik 0..255 |

### 4.2 TableExtension – Item

**Bestand:** `src/tableext/ItemExt.TableExt.al`

Voeg toe aan table 27 (Item):

| Veld | Type | Validatie |
|---|---|---|
| `Grundner Typenummer` | Integer | Bereik 1..4095; fout als buiten bereik |

### 4.3 Table – Grundner Uitvoerplaats

**Bestand:** `src/tables/GrundnerOutputPlace.Table.al`

| Veld | Type | Opmerking |
|---|---|---|
| `Code` | Code 20 | Primary Key |
| `Omschrijving` | Text 100 | — |
| `Uitvoerplaatsnummer` | Integer | Bereik 0..255 |

### 4.4 PageExtension – Location Card

**Bestand:** `src/pageext/LocationCardExt.PageExt.al`

Voeg een nieuwe FastTab **Grundner Platenmagazijn** toe aan page 14 met:
- Veld `Platenmagazijn`
- Veld `Grundner Uitvoerplaatsnummer`
- Een `AssistEdit` op `Grundner Uitvoerplaatsnummer` die de tabel **Grundner Uitvoerplaats** opent als lookup

### 4.5 PageExtension – Item Card

**Bestand:** `src/pageext/ItemCardExt.PageExt.al`

Voeg veld `Grundner Typenummer` toe aan page 30, in een nieuwe FastTab **Grundner** of als aanvulling op de FastTab **Magazijn**.

---

## 5. Fase 2 – Logboektabellen en tussenscherm

### Objectenoverzicht

| Object | Type | Nummer | Bestand |
|---|---|---|---|
| Grundner Pickopdracht Log | Table | 50001 | `GrundnerPickLog.Table.al` |
| Grundner Pickopdracht Logregel | Table | 50002 | `GrundnerPickLogLine.Table.al` |
| Grundner Verzonden Opdrachten | Page (List) | 50001 | `GrundnerPickLogList.Page.al` |
| Grundner Opdracht Detail | Page (Card) | 50002 | `GrundnerPickLogCard.Page.al` |

### 5.1 Table – Grundner Pickopdracht Log

**Bestand:** `src/tables/GrundnerPickLog.Table.al`

| Veld | Type | Opmerking |
|---|---|---|
| `Entry No.` | Integer | PK, AutoIncrement |
| `Job No.` | Text 8 | Grundner ordernummer (max 8 tekens) |
| `Pickopdracht Nr.` | Code 20 | Relatie naar Warehouse Activity Header |
| `Verzenddatum` | Date | — |
| `Verzendtijd` | Time | — |
| `Verzonden door` | Code 50 | Relatie naar User |
| `Uitvoerplaatsnummer` | Integer | — |
| `Aantal regels` | Integer | — |
| `Status` | Option | Verstuurd, Bevestigd, Fout |
| `Grundner Typenummer` | Integer | — |

### 5.2 Table – Grundner Pickopdracht Logregel

**Bestand:** `src/tables/GrundnerPickLogLine.Table.al`

| Veld | Type | Opmerking |
|---|---|---|
| `Entry No.` | Integer | PK |
| `Log Entry No.` | Integer | Relatie naar Grundner Pickopdracht Log |
| `Volgnummer` | Integer | Volgorde in de opdracht |
| `Artikelnummer` | Code 20 | — |
| `Artikelomschrijving` | Text 100 | — |
| `Grundner Typenummer` | Integer | — |
| `Aantal` | Integer | — |
| `Element ID` | Text 14 | Bijv. MB240001_1 |
| `Regeltype` | Option | Dekplaat, Pickregel, Afdekkarton |

### 5.3 Page – Grundner Verzonden Opdrachten (List)

**Bestand:** `src/pages/GrundnerPickLogList.Page.al`

- **PageType:** List
- **SourceTable:** Grundner Pickopdracht Log
- **Kolommen:** Job No., Pickopdracht Nr., Verzenddatum, Verzendtijd, Verzonden door, Uitvoerplaatsnummer, Aantal regels, Status
- **FactBox:** subpage die de bijbehorende logregels toont, gefilterd op `Log Entry No.`
- **Actions:**
  - `Toon detail` → opent de Card page
  - `Pas volgorde aan` → fase 8
  - Navigeer naar het menu via **Magazijn → Grundner → Verzonden opdrachten**

---

## 6. Fase 3 – Verzendknop en statusbeheer

### Objectenoverzicht

| Object | Type | Nummer | Bestand |
|---|---|---|---|
| Warehouse Activity Header (uitbreiding) | TableExtension | n.v.t. | `WarehouseActivityHeaderExt.TableExt.al` |
| Warehouse Pick (uitbreiding) | PageExtension | n.v.t. | `WarehousePickExt.PageExt.al` |
| Grundner Verzending | Codeunit | 50000 | `GrundnerVerzending.Codeunit.al` |

### 6.1 TableExtension – Warehouse Activity Header

**Bestand:** `src/tableext/WarehouseActivityHeaderExt.TableExt.al`

Voeg toe aan table 5767 (Warehouse Activity Header):

| Veld | Type | Opmerking |
|---|---|---|
| `Verstuurd naar platenmagazijn` | Boolean | Geblokkeerd na verzending |
| `Verstuurd op` | DateTime | Automatisch ingevuld na verzending |
| `Verstuurd door` | Code 50 | Ingelogde gebruiker op moment van verzending |

### 6.2 PageExtension – Warehouse Pick

**Bestand:** `src/pageext/WarehousePickExt.PageExt.al`

Voeg toe aan page 5552 (Warehouse Pick):

**Action: Verstuur opdracht naar platenmagazijn**
- Zichtbaar en klikbaar als:
  - Minimaal één pickregel heeft een opslaglocatie met `Platenmagazijn = true`
  - Alle betreffende artikelen hebben `Grundner Typenummer > 0`
  - `Verstuurd naar platenmagazijn = false`
- Roept aan: `GrundnerVerzending.VerstuurPickopdracht(Rec)`

**Action: Opnieuw instellen (verstuurd)**
- Zichtbaar alleen als `Verstuurd naar platenmagazijn = true`
- Vereist bevestiging via `Confirm()`
- Zet `Verstuurd naar platenmagazijn` terug op `false`
- Wist `Verstuurd op` en `Verstuurd door`
- Alleen beschikbaar voor gebruikers met permissieset `GRUNDNER BEHEER`

### 6.3 Codeunit – Grundner Verzending (skelet)

**Bestand:** `src/codeunits/GrundnerVerzending.Codeunit.al`

Maak de codeunit aan met één publieke procedure als aansluiting voor fase 4:

```al
codeunit 50000 "Grundner Verzending"
{
    /// <summary>
    /// Verstuurt de geselecteerde pickopdracht naar het Grundner platenmagazijn.
    /// Genereert het CSV-bestand en BMP-labels en uploadt deze naar Azure Blob Storage.
    /// </summary>
    procedure VerstuurPickopdracht(WarehouseActivityHeader: Record "Warehouse Activity Header")
    begin
        // Wordt ingevuld in fase 4
    end;
}
```

---

## 7. Fase 4 – CSV-generatie (§1.3 Grundner)

### 7.1 CSV-formaat

Het CSV-bestand volgt de Grundner Gateway Communication specificatie §1.3 (Order a board to a specific output place). Elk veld wordt gescheiden door een puntkomma. Geen header-regel. Bestandsencoding: ANSI / Windows-1252.

**Veldvolgorde per regel:**

```
job-no;type;quantity;number of output place;Info;priority;Strapping mode;parameters strapping;JobAddition;RunInfo
```

**Voorbeeld (drie regels: dekplaat, pickregel, afdekkarton):**

```
MB240001;15;1;3;0;0;0;0;;
MB240001;42;5;3;0;0;0;0;;
MB240001;99;1;3;0;0;0;0;;
```

**Regels voor het job-no:**
- Maximaal 8 alfanumerieke tekens
- Afgeleid van het pickopdrachtnummer in Business Central
- Als het langer is dan 8 tekens: neem de laatste 8 tekens, of genereer een apart volgnummer

### 7.2 Logica in GrundnerVerzending.Codeunit.al

De procedure `VerstuurPickopdracht` voert de volgende stappen uit:

```
1.  Haal Grundner Instellingen op via GrundnerSetupMgt.HaalInstellingenOp()
2.  Valideer: zijn alle Grundner Typenummers gevuld?
3.  Genereer Job No. (max 8 tekens) uit Warehouse Activity Header."No."
4.  Stel volgorde samen:
      a. Regel 1: Dekplaat (Artikelnummer uit instellingen, Typenummer, qty=1)
      b. Regels 2..N: Pickregels gesorteerd op "Grundner Volgnummer"
         - Alleen regels waarbij Location."Platenmagazijn" = true
      c. Regel N+1: Afdekkarton (Artikelnummer uit instellingen, Typenummer, qty=1)
5.  Bouw CSV-tekst op per regel
6.  Roep GrundnerAzureBlob.UploadBestand() aan
       - Bestandsnaam: 'output_commissioning.csv'
       - Submap: 'outbound'
7.  Roep GrundnerLabelGeneratie.MaakLabels() aan
8.  Schrijf logrecord (Grundner Pickopdracht Log + Logregels)
9.  Zet Verstuurd naar platenmagazijn = true
    Stel Verstuurd op = CurrentDateTime in
    Stel Verstuurd door = UserId() in
10. Toon bevestigingsmelding
```

**Foutafhandeling:**

Omsluit de gehele procedure met `if not TryVerstuurPickopdracht(...) then`. Gebruik een `Try`-procedure om fouten op te vangen. Bij een fout:
- Rollback de statuswijziging (velden op Warehouse Activity Header terugzetten)
- Toon een foutmelding: `'Verzenden mislukt: ' + GetLastErrorText()`
- Schrijf de fout weg in het logboek (Status = Fout)

### 7.3 Hulpprocedures

Maak de volgende lokale procedures aan in de codeunit:

| Procedure | Doel |
|---|---|
| `GenereerJobNo(Nr: Code 20): Text[8]` | Kort het BC-nummer in tot 8 tekens |
| `BouwCSVRegel(...): Text` | Geeft één CSV-regel terug als Text |
| `HaalUitvoerplaatsnummer(...): Integer` | Haalt het uitvoerplaatsnummer op uit de locatiekaart |
| `ValideerPickregels(...): Boolean` | Controleert of alle artikelen een geldig Typenummer hebben |

---

## 8. Fase 5 – Azure Blob Storage verbinding

### 8.1 Werking

Business Central beschikt over `HttpClient`, `HttpRequestMessage` en `HttpResponseMessage` als standaard AL-typen. Gebruik deze voor REST-aanroepen naar de Azure Blob Storage API.

De authenticatie verloopt via een **SAS-token** (Shared Access Signature). Dit token wordt opgeslagen in de Grundner Instellingen en meegegeven als URL-parameter.

### 8.2 Blob-URL opbouwen

```
https://{StorageAccount}.blob.core.windows.net/{Container}/{Submap}/{Bestandsnaam}?{SASToken}
```

Voorbeeld:
```
https://maiburgstorage.blob.core.windows.net/grundner-communication/outbound/output_commissioning.csv?sv=2022-11-02&ss=b&...
```

### 8.3 Codeunit – Grundner Azure Blob

**Bestand:** `src/codeunits/GrundnerAzureBlob.Codeunit.al`

**Publieke procedures:**

```al
/// <summary>
/// Upload een tekstbestand naar Azure Blob Storage.
/// </summary>
procedure UploadBestand(Bestandsnaam: Text; Inhoud: Text; Submap: Text)

/// <summary>
/// Upload een binair bestand (bijv. BMP-label) naar Azure Blob Storage.
/// </summary>
procedure UploadBinairBestand(Bestandsnaam: Text; var Inhoud: InStream; Submap: Text)
```

**HTTP-instellingen per aanroep:**

| Instelling | Waarde |
|---|---|
| Methode | PUT |
| Content-Type tekst | `text/plain; charset=windows-1252` |
| Content-Type binair | `image/bmp` |
| x-ms-blob-type header | `BlockBlob` |
| Verwachte statuscodes | 201 (Created) = succes |

**Foutafhandeling:**

```al
if not HttpClient.Send(RequestMessage, ResponseMessage) then
    Error('Verbinding met Azure Blob Storage mislukt. Controleer de internetverbinding en SAS-token.');

if ResponseMessage.HttpStatusCode <> 201 then
    Error('Uploaden mislukt. Statuscode: %1. Controleer de instellingen in Grundner Instellingen.',
          ResponseMessage.HttpStatusCode);
```

### 8.4 Azure Blob Storage inrichten (eenmalig)

Voer deze stappen uit in de Azure Portal voordat de extensie in gebruik wordt genomen:

1. Maak een **Storage Account** aan (bijv. `maiburgstorage`)
2. Maak een **Blob Container** aan (bijv. `grundner-communication`)
3. Maak de volgende **virtuele submappen** aan door een dummy-bestand te uploaden:
   - `outbound/` – bestanden van BC naar de machine
   - `outbound/labels/` – BMP-labelbestanden
   - `processed/` – verwerkte bestanden (gearchiveerd door de connector)
   - `inbound/` – bestanden van de machine naar BC (toekomstige fase)
4. Genereer een **SAS-token** met de volgende rechten:
   - Allowed services: **Blob**
   - Allowed resource types: **Object**
   - Allowed permissions: **Read, Write, Delete, List**
   - Stel een ruime vervaldatum in (minimaal 1 jaar)
5. Kopieer het SAS-token en sla het op in de **Grundner Instellingen** pagina in BC

---

## 9. Fase 6 – Labelgeneratie (§1.8 Version 2)

### 9.1 Werking

Per plaat in de pickopdracht worden twee bestanden gegenereerd:

1. **BMP-labelbestand** – een afbeelding van het label, gegenereerd via een RDLC-rapport dat als PDF/BMP wordt gerenderd
2. **Positiebestand (CSV)** – bevat de X/Y-coördinaten en het Element ID

### 9.2 Bestandsnaamconventie

| Bestand | Naam | Voorbeeld |
|---|---|---|
| Label plaat 1 | `{JobNo}_{Volgnr}.bmp` | `MB240001_1.bmp` |
| Label plaat 2 | `{JobNo}_{Volgnr}.bmp` | `MB240001_2.bmp` |
| Positie plaat 1 | `{JobNo}.csv` | `MB240001.csv` |
| Positie plaat 2 | `{JobNo}-{Volgnr}.csv` | `MB240001-2.csv` |

### 9.3 Element ID

Het Element ID per plaat is: `{JobNo}_{Volgnummer}` (max 14 tekens). Inkorten als het langer is:
- Neem de laatste tekens van JobNo zodat het totaal ≤ 14 tekens is

### 9.4 Inhoud positiebestand (CSV)

Eén regel per plaat:

```
{X-pos};{Y-pos};0;{ElementID};
```

Voorbeeld:
```
550;800;0;MB240001_1;
```

X-pos en Y-pos worden opgehaald uit de **Grundner Instellingen** (vaste waarden, of later instelbaar per plaattype).

### 9.5 Codeunit – Grundner Labelgeneratie

**Bestand:** `src/codeunits/GrundnerLabelGeneratie.Codeunit.al`

**Publieke procedures:**

```al
/// <summary>
/// Genereert en uploadt labels en positiebestanden voor alle regels in de opdracht.
/// </summary>
procedure MaakLabels(JobNo: Text; var LogRegel: Record "Grundner Pickopdracht Logregel")

/// <summary>
/// Genereert het BMP-labelbestand voor één plaat en uploadt het naar Azure Blob Storage.
/// </summary>
local procedure MaakLabelBMP(JobNo: Text; Volgnummer: Integer; LogRegel: Record "Grundner Pickopdracht Logregel")

/// <summary>
/// Genereert het positiebestand (CSV) voor één plaat en uploadt het naar Azure Blob Storage.
/// </summary>
local procedure MaakPositiebestand(JobNo: Text; Volgnummer: Integer; ElementID: Text)
```

### 9.6 RDLC-rapport – Grundner Label

**Bestand:** `src/reports/GrundnerLabel.Report.al`

- **Dataset:** gebaseerd op Grundner Pickopdracht Logregel
- **Velden op het label** (te verfijnen met Maiburg Hout B.V.):
  - Artikelomschrijving
  - Artikelnummer
  - Job No. / Ordernummer
  - Aantal platen
  - Datum van picking
  - Grundner Typenummer
  - Barcode (EAN / Code128) van het artikelnummer
- **Render via:** `Report.SaveAs()` met `ReportFormat::Pdf` als tussenformaat

> **Opmerking:** de precieze labelinhoud (tekst, afmetingen, logo's, barcodes) wordt nader bepaald in afstemming met Maiburg Hout B.V. tijdens de implementatiefase. Het RDLC-rapport is het juiste punt om dit te configureren.

---

## 10. Fase 7 – Instellingenpagina

### Objectenoverzicht

| Object | Type | Nummer | Bestand |
|---|---|---|---|
| Grundner Instellingen | Table | 50003 | `GrundnerSetup.Table.al` |
| Grundner Instellingen | Page | 50003 | `GrundnerSetup.Page.al` |
| Grundner Instellingen Mgt. | Codeunit | 50001 | `GrundnerSetupMgt.Codeunit.al` |

### 10.1 Table – Grundner Instellingen

**Bestand:** `src/tables/GrundnerSetup.Table.al`

Singleton-tabel (PK = Code 10, altijd `''`):

| Veld | Type | Opmerking |
|---|---|---|
| `Primary Key` | Code 10 | Altijd leeg, singleton |
| `Azure Storage Account` | Text 100 | Bijv. `maiburgstorage` |
| `Azure Container` | Text 100 | Bijv. `grundner-communication` |
| `Azure SAS Token` | Text 500 | Verberg in UI, sla encrypted op |
| `Dekplaat Artikelnummer` | Code 20 | Relatie naar Item tabel |
| `Afdekkarton Artikelnummer` | Code 20 | Relatie naar Item tabel |
| `Label X-positie` | Integer | In mm (standaard: 550) |
| `Label Y-positie` | Integer | In mm (standaard: 800) |
| `Standaard Uitvoerplaatsnummer` | Integer | Bereik 0..255 |

### 10.2 Page – Grundner Instellingen

**Bestand:** `src/pages/GrundnerSetup.Page.al`

- **PageType:** Card
- **SourceTable:** Grundner Instellingen
- Azure SAS Token: toon als `ExtendedDatatype::Masked` (wachtwoordveld)
- **Action: Test verbinding**
  - Upload een leeg testbestand naar `outbound/connection-test.txt`
  - Toon bij succes: `'Verbinding met Azure Blob Storage succesvol.'`
  - Toon bij fout: de foutmelding uit `GrundnerAzureBlob`

### 10.3 Codeunit – Grundner Instellingen Mgt.

**Bestand:** `src/codeunits/GrundnerSetupMgt.Codeunit.al`

```al
codeunit 50001 "Grundner Instellingen Mgt."
{
    /// <summary>
    /// Haalt de Grundner Instellingen op. Geeft een foutmelding als de instellingen
    /// nog niet zijn geconfigureerd.
    /// </summary>
    procedure HaalInstellingenOp(var GrundnerSetup: Record "Grundner Instellingen")
    begin
        if not GrundnerSetup.Get() then
            Error('De Grundner Instellingen zijn nog niet geconfigureerd. ' +
                  'Ga naar Grundner Instellingen om de koppeling in te richten.');
        GrundnerSetup.TestField("Azure Storage Account");
        GrundnerSetup.TestField("Azure Container");
        GrundnerSetup.TestField("Azure SAS Token");
        GrundnerSetup.TestField("Dekplaat Artikelnummer");
        GrundnerSetup.TestField("Afdekkarton Artikelnummer");
    end;
}
```

---

## 11. Fase 8 – Volgordebepaling tussenscherm

### Objectenoverzicht

| Object | Type | Nummer | Bestand |
|---|---|---|---|
| Warehouse Activity Line (uitbreiding) | TableExtension | n.v.t. | `WarehouseActivityLineExt.TableExt.al` |
| Grundner Pickregel Volgorde | Page | 50004 | `GrundnerPickOrderSeq.Page.al` |

### 11.1 TableExtension – Warehouse Activity Line

**Bestand:** `src/tableext/WarehouseActivityLineExt.TableExt.al`

Voeg toe aan table 5770 (Warehouse Activity Line):

| Veld | Type | Opmerking |
|---|---|---|
| `Grundner Volgnummer` | Integer | Standaard 0; gebruiker past aan vóór verzending |

### 11.2 Page – Grundner Pickregel Volgorde

**Bestand:** `src/pages/GrundnerPickOrderSeq.Page.al`

- **PageType:** List
- **SourceTable:** Warehouse Activity Line
- **Filter:** alleen regels waarbij `Location."Platenmagazijn" = true`
- **Sortering:** op `Grundner Volgnummer` (oplopend)
- **Bewerkbare kolommen:** `Grundner Volgnummer`
- **Alleen-lezen kolommen:** Artikelomschrijving, Grundner Typenummer, Aantal, Opslaglocatie

**Actions:**

| Action | Gedrag |
|---|---|
| `Omhoog` | Verlaagt `Grundner Volgnummer` van geselecteerde regel met 10; hersorteert |
| `Omlaag` | Verhoogt `Grundner Volgnummer` van geselecteerde regel met 10; hersorteert |
| `Nummers herinitialiseren` | Hernummert alle volgnummers in stappen van 10 (10, 20, 30...) |

**Bewaking:** als `Verstuurd naar platenmagazijn = true`, blokkeer alle bewerking en toon:

```
'De volgorde kan niet meer worden gewijzigd omdat de opdracht al is verstuurd naar het platenmagazijn.'
```

---

## 12. Fase 9 – Permissiesets

### Objectenoverzicht

| Object | Type | Bestand |
|---|---|---|
| GRUNDNER GEBRUIKER | PermissionSet | `GrundnerGebruiker.PermissionSet.al` |
| GRUNDNER BEHEER | PermissionSet | `GrundnerBeheer.PermissionSet.al` |

### 12.1 PermissionSet – GRUNDNER GEBRUIKER

**Bestand:** `src/permissionsets/GrundnerGebruiker.PermissionSet.al`

| Object | Rechten |
|---|---|
| Table: Grundner Pickopdracht Log | R, I, M |
| Table: Grundner Pickopdracht Logregel | R, I, M |
| Table: Grundner Uitvoerplaats | R |
| Table: Grundner Instellingen | R |
| Page: Grundner Verzonden Opdrachten | X |
| Page: Grundner Pickregel Volgorde | X |
| Codeunit: Grundner Verzending | X |
| Codeunit: Grundner Azure Blob | X |
| Codeunit: Grundner Labelgeneratie | X |

### 12.2 PermissionSet – GRUNDNER BEHEER

Uitbreiding op GRUNDNER GEBRUIKER, aanvullend:

| Object | Aanvullende rechten |
|---|---|
| Table: Grundner Instellingen | I, M, D |
| Table: Grundner Uitvoerplaats | I, M, D |
| Page: Grundner Instellingen | X |
| Warehouse Activity Header (veld: Verstuurd naar platenmagazijn) | M (terugzetten) |

---

## 13. Copilot-prompts per fase

Gebruik het **Copilot Chat-venster** (`Ctrl+Shift+I`). Stuur eerst de context-prompt, daarna één fase per keer.

### 13.0 Context-prompt (éénmalig als eerste bericht)

```
Je werkt aan een Microsoft Dynamics 365 Business Central extensie in AL (Application Language),
versie BC24+. De extensie heet 'Grundner Koppeling' en koppelt Business Central aan een
Grundner geautomatiseerd platenmagazijn van Maiburg Hout B.V. in Waalwijk.

Communicatie verloopt via CSV-bestanden (puntkomma-gescheiden, ANSI/Windows-1252)
die via Azure Blob Storage worden uitgewisseld. De Grundner Gateway leest en schrijft
deze bestanden op een lokale Windows-pc in het magazijn.

Het belangrijkste protocol is Grundner Gateway Communication v3.6, §1.3 (Order a board
to a specific output place), commandocode !P.

Regels:
- Gebruik Nederlandse labels, tooltips en meldingen
- Objectnummers beginnen bij 50000
- Gebruik 'NoImplicitWith' feature
- Schrijf XML-documentatiecommentaar op alle publieke procedures (/// <summary>)
- Schrijf schone AL conform Microsoft best practices
- Lever per fase alleen de gevraagde objecten op, volledig en compileerbaar

Ik geef je nu de opdrachten per fase. Begin pas als ik de eerste fase-opdracht stuur.
```

### 13.1 Prompt – Fase 1

```
Fase 1: Stamgegevens en inrichting.

Maak de volgende AL-objecten aan:

1. TableExtension op table 14 (Location) met:
   - Veld 50000 'Platenmagazijn' (Boolean)
   - Veld 50001 'Grundner Uitvoerplaatsnummer' (Integer, MinValue 0, MaxValue 255)

2. TableExtension op table 27 (Item) met:
   - Veld 50000 'Grundner Typenummer' (Integer, MinValue 1, MaxValue 4095)
   - OnValidate: Error als waarde buiten bereik

3. Table 50000 'Grundner Uitvoerplaats' met:
   - Code (Code 20, PK)
   - Omschrijving (Text 100)
   - Uitvoerplaatsnummer (Integer, bereik 0..255)

4. PageExtension op page 14 (Location Card):
   - Nieuwe FastTab 'Grundner Platenmagazijn' met beide velden uit stap 1
   - AssistEdit op Uitvoerplaatsnummer opent list page op tabel Grundner Uitvoerplaats

5. PageExtension op page 30 (Item Card):
   - Nieuwe FastTab 'Grundner' met veld 'Grundner Typenummer'

6. List Page 50000 'Grundner Uitvoerplaats Lijst' op table Grundner Uitvoerplaats
   met kolommen Code, Omschrijving, Uitvoerplaatsnummer. LookupMode := true.

Geef alle zes objecten volledig uitgeschreven.
```

### 13.2 Prompt – Fase 2

```
Fase 2: Logboektabellen en tussenscherm.

Maak de volgende AL-objecten aan:

1. Table 50001 'Grundner Pickopdracht Log' (singleton per opdracht):
   Velden: Entry No. (Integer, AutoIncrement, PK), Job No. (Text 8),
   Pickopdracht Nr. (Code 20), Verzenddatum (Date), Verzendtijd (Time),
   Verzonden door (Code 50), Uitvoerplaatsnummer (Integer),
   Aantal regels (Integer), Status (Option: Verstuurd,Bevestigd,Fout).

2. Table 50002 'Grundner Pickopdracht Logregel':
   Velden: Entry No. (Integer, PK), Log Entry No. (Integer), Volgnummer (Integer),
   Artikelnummer (Code 20), Artikelomschrijving (Text 100),
   Grundner Typenummer (Integer), Aantal (Integer),
   Element ID (Text 14), Regeltype (Option: Dekplaat,Pickregel,Afdekkarton).

3. List Page 50001 'Grundner Verzonden Opdrachten' op table 50001:
   - Alle hoofdvelden als kolommen
   - FactBox (ListPart) die logregels toont gefilterd op Log Entry No.
   - Action 'Toon detail' opent Card Page

4. Card Page 50002 'Grundner Opdracht Detail' op table 50001:
   - Alle velden in FastTab Algemeen
   - ListPart met bijbehorende logregels

Geef alle vier objecten volledig.
```

### 13.3 Prompt – Fase 3

```
Fase 3: Verzendknop en statusbeheer.

1. TableExtension op table 5767 (Warehouse Activity Header):
   - Veld 50000 'Verstuurd naar platenmagazijn' (Boolean)
   - Veld 50001 'Verstuurd op' (DateTime)
   - Veld 50002 'Verstuurd door' (Code 50)

2. PageExtension op page 5552 (Warehouse Pick):
   - Action 'Verstuur opdracht naar platenmagazijn':
     Enabled als: minimaal één pickregel heeft Location.'Platenmagazijn'=true,
     alle betreffende artikelen hebben 'Grundner Typenummer' > 0,
     en 'Verstuurd naar platenmagazijn' = false.
     Roept GrundnerVerzending.VerstuurPickopdracht(Rec) aan.
   - Action 'Opnieuw instellen (verstuurd)':
     Visible als 'Verstuurd naar platenmagazijn' = true.
     Vraagt bevestiging. Zet velden terug. Toont waarschuwing.

3. Codeunit 50000 'Grundner Verzending':
   - Publieke procedure VerstuurPickopdracht(WarehouseActivityHeader: Record "Warehouse Activity Header")
   - Laat de body voorlopig leeg met een comment '// Fase 4'

Geef alle drie objecten volledig.
```

### 13.4 Prompt – Fase 4

```
Fase 4: Implementeer de procedure VerstuurPickopdracht in codeunit 50000 'Grundner Verzending'.

De procedure:
1. Roept GrundnerSetupMgt.HaalInstellingenOp() aan
2. Filtert Warehouse Activity Lines op Platenmagazijn = true
3. Valideert dat alle artikelen een Grundner Typenummer > 0 hebben
4. Genereert Job No. (max 8 tekens) uit Rec."No."
5. Bouwt CSV op in volgorde: dekplaat (1x), pickregels (gesorteerd op Grundner Volgnummer), afdekkarton (1x)
   Formaat per regel: job-no;type;quantity;uitvoerplaatsnummer;0;0;0;0;;
   Separator: puntkomma. Encoding: Windows-1252.
6. Roept GrundnerAzureBlob.UploadBestand('output_commissioning.csv', csvTekst, 'outbound') aan
7. Roept GrundnerLabelGeneratie.MaakLabels(JobNo, LogRegels) aan
8. Schrijft record in Grundner Pickopdracht Log en Grundner Pickopdracht Logregel
9. Zet Verstuurd naar platenmagazijn = true, legt datum/tijd/gebruiker vast
10. Toont melding 'Opdracht [JobNo] succesvol verstuurd naar het platenmagazijn.'

Gebruik een [TryFunction] voor de hoofdlogica zodat fouten netjes worden opgevangen.
Bij fout: toon GetLastErrorText(), rollback statuswijziging, log Status = Fout.

Voeg ook toe: hulpprocedures GenereerJobNo, BouwCSVRegel, ValideerPickregels.
```

### 13.5 Prompt – Fase 5

```
Fase 5: Codeunit 50002 'Grundner Azure Blob'.

Maak de codeunit aan met:

1. Procedure UploadBestand(Bestandsnaam: Text; Inhoud: Text; Submap: Text):
   - Bouw de blob-URL op: https://{StorageAccount}.blob.core.windows.net/{Container}/{Submap}/{Bestandsnaam}?{SASToken}
   - HttpClient PUT aanroep
   - Headers: x-ms-blob-type: BlockBlob, Content-Type: text/plain; charset=windows-1252
   - Statuscode 201 = succes, anders Error met statuscode

2. Procedure UploadBinairBestand(Bestandsnaam: Text; var Inhoud: InStream; Submap: Text):
   - Zelfde opbouw maar Content-Type: image/bmp
   - Gebruik HttpContent.WriteFrom(Inhoud) voor de InStream

3. Foutmeldingen in het Nederlands:
   - Verbindingsfout: 'Verbinding met Azure Blob Storage mislukt. Controleer internetverbinding en SAS-token.'
   - HTTP-fout: 'Uploaden mislukt. Statuscode: %1. Controleer de Grundner Instellingen.'

Haal StorageAccount, Container en SASToken op via GrundnerSetupMgt.
```

### 13.6 Prompt – Fase 6

```
Fase 6: Codeunit 50003 'Grundner Labelgeneratie' en Report 50000 'Grundner Label'.

Codeunit:
1. Publieke procedure MaakLabels(JobNo: Text; var LogRegel: Record "Grundner Pickopdracht Logregel"):
   Itereer over alle logregels, roep per regel MaakLabelBMP en MaakPositiebestand aan.

2. Lokale procedure MaakLabelBMP(JobNo: Text; Volgnummer: Integer):
   - Genereer bestandsnaam: JobNo + '_' + Format(Volgnummer) + '.bmp'
   - Render Report 50000 via Report.SaveAs() naar een TempBlob als PDF
   - Upload via GrundnerAzureBlob.UploadBinairBestand naar submap 'outbound/labels'

3. Lokale procedure MaakPositiebestand(JobNo: Text; Volgnummer: Integer; ElementID: Text):
   - Bestandsnaam: plaat 1 = JobNo + '.csv', plaat 2+ = JobNo + '-' + Format(Volgnummer) + '.csv'
   - Inhoud: {X-pos};{Y-pos};0;{ElementID};  (haal X/Y op uit Grundner Instellingen)
   - Upload via GrundnerAzureBlob.UploadBestand naar submap 'outbound'

Report 50000 'Grundner Label':
- Dataset op basis van Grundner Pickopdracht Logregel
- Velden: Artikelomschrijving, Artikelnummer, Job No., Aantal, Regeltype, Grundner Typenummer
- Leeg RDLC-layout (opmaak volgt later in afstemming met Maiburg Hout B.V.)
```

### 13.7 Prompt – Fase 7

```
Fase 7: Instellingenpagina.

1. Table 50003 'Grundner Instellingen' (singleton):
   Velden: Primary Key (Code 10, PK, always ''),
   Azure Storage Account (Text 100), Azure Container (Text 100),
   Azure SAS Token (Text 500, ExtendedDatatype::Masked),
   Dekplaat Artikelnummer (Code 20, TableRelation Item),
   Afdekkarton Artikelnummer (Code 20, TableRelation Item),
   Label X-positie (Integer, InitValue 550),
   Label Y-positie (Integer, InitValue 800),
   Standaard Uitvoerplaatsnummer (Integer, bereik 0..255).

2. Card Page 50003 'Grundner Instellingen':
   FastTab 'Azure Blob Storage': StorageAccount, Container, SASToken (masked)
   FastTab 'Artikelen': Dekplaat, Afdekkarton artikelnummers
   FastTab 'Label': X-pos, Y-pos
   FastTab 'Overig': Standaard uitvoerplaatsnummer
   Action 'Test verbinding': upload leeg tekstbestand 'connection-test.txt' naar 'outbound/',
   toon succesmelding of foutmelding.

3. Codeunit 50001 'Grundner Instellingen Mgt.':
   Procedure HaalInstellingenOp(var Setup: Record "Grundner Instellingen"):
   Get() op singleton, TestField op verplichte velden, Error als niet ingevuld.
```

### 13.8 Prompt – Fase 8

```
Fase 8: Volgordebepaling.

1. TableExtension op table 5770 (Warehouse Activity Line):
   Veld 50000 'Grundner Volgnummer' (Integer, InitValue 0)

2. Page 50004 'Grundner Pickregel Volgorde':
   PageType List, SourceTable "Warehouse Activity Line"
   Filter op Location."Platenmagazijn" = true
   Sortering op Grundner Volgnummer
   Bewerkbare kolom: Grundner Volgnummer
   Alleen-lezen: Artikelomschrijving, Grundner Typenummer (via Item), Aantal, Opslaglocatienummer

   Actions:
   - 'Omhoog': Grundner Volgnummer -= 10, herordeneer
   - 'Omlaag': Grundner Volgnummer += 10, herordeneer
   - 'Nummers herinitialiseren': hernummer in stappen van 10

   Als Warehouse Activity Header."Verstuurd naar platenmagazijn" = true:
   - Blokkeer alle bewerking (Editable := false)
   - Toon bericht boven in de pagina: 'Volgorde kan niet worden gewijzigd – opdracht al verstuurd.'

Voeg ook toe: Action 'Pas volgorde aan' in de PageExtension op page 5552 (Warehouse Pick),
die deze page opent gefilterd op de huidige pickopdracht. Actie alleen zichtbaar als
'Verstuurd naar platenmagazijn' = false.
```

### 13.9 Prompt – Fase 9

```
Fase 9: Permissiesets en afronding.

1. PermissionSet 'GRUNDNER GEBRUIKER':
   - Table 50001 (Grundner Pickopdracht Log): RIMD
   - Table 50002 (Grundner Pickopdracht Logregel): RIMD
   - Table 50000 (Grundner Uitvoerplaats): R
   - Table 50003 (Grundner Instellingen): R
   - Pages 50001, 50002, 50004: X
   - Codeunits 50000, 50002, 50003: X

2. PermissionSet 'GRUNDNER BEHEER' (uitbreiding van GRUNDNER GEBRUIKER):
   - Table 50003 (Grundner Instellingen): RIMD
   - Table 50000 (Grundner Uitvoerplaats): RIMD
   - Page 50003: X

3. Voeg XML-documentatiecommentaar toe (/// <summary>) aan alle publieke procedures
   in de codeunits die dit nog missen.

4. Controleer app.json: zorg dat alle objectnummers vallen in het idRange 50000–50099.
   Geef een overzicht van alle gemaakte objecten met nummer en type.
```

---

## 14. Testscenario's

Voer deze scenario's uit nadat elke fase is gebouwd, voordat je verdergaat met de volgende.

### 14.1 Fase 1 – Inrichting

| Stap | Verwacht resultaat |
|---|---|
| Open een opslaglocatiekaart | FastTab 'Grundner Platenmagazijn' zichtbaar |
| Zet vinkje 'Platenmagazijn' aan | Veld wordt opgeslagen |
| Vul uitvoerplaatsnummer 256 in | Foutmelding: waarde buiten bereik |
| Open een artikelkaart | FastTab 'Grundner' zichtbaar |
| Vul Grundner Typenummer 0 in | Foutmelding: waarde buiten bereik (1–4095) |
| Vul Grundner Typenummer 42 in | Waarde wordt opgeslagen |

### 14.2 Fase 3 – Verzendknop

| Stap | Verwacht resultaat |
|---|---|
| Open pickopdracht zonder Platenmagazijn-locaties | Knop niet zichtbaar of uitgegraaid |
| Open pickopdracht met Platenmagazijn-locatie, maar artikel zonder typenummer | Knop uitgegraaid |
| Open pickopdracht met Platenmagazijn-locatie en geldig typenummer | Knop actief |
| Klik op knop (Azure nog niet ingesteld) | Foutmelding vanuit GrundnerInstellingenMgt |
| Na verzending | Knop uitgegraaid, veld 'Verstuurd op' gevuld |
| Klik 'Opnieuw instellen' | Bevestigingsdialoog; na OK: veld teruggezet |

### 14.3 Fase 5 – Azure Blob Storage

| Stap | Verwacht resultaat |
|---|---|
| Vul correcte instellingen in en klik 'Test verbinding' | Succesmelding |
| Vul onjuist SAS-token in | Foutmelding met statuscode 403 |
| Vul onjuiste containernaam in | Foutmelding met statuscode 404 |
| Verstuur een pickopdracht | Bestand zichtbaar in Azure Portal onder `outbound/` |

### 14.4 Fase 4 – CSV-inhoud

Controleer het gegenereerde `output_commissioning.csv` in Azure Blob Storage:

```
✓ Eerste regel: dekplaat (typenummer uit instellingen, qty=1)
✓ Middelste regels: pickregels gesorteerd op Grundner Volgnummer
✓ Laatste regel: afdekkarton (typenummer uit instellingen, qty=1)
✓ Job No. maximaal 8 tekens
✓ Puntkomma als scheidingsteken
✓ Geen header-regel
✓ Encoding Windows-1252
```

### 14.5 Fase 8 – Volgorde

| Stap | Verwacht resultaat |
|---|---|
| Open 'Pas volgorde aan' voor een nog niet-verstuurde opdracht | Regels bewerkbaar, acties beschikbaar |
| Klik 'Omhoog' op de bovenste regel | Volgnummer verlaagt, volgorde hersorteert |
| Verstuur opdracht | CSV bevat regels in ingestelde volgorde |
| Open 'Pas volgorde aan' na verzending | Bericht: wijzigen niet mogelijk |

---

## 15. Veelvoorkomende fouten en oplossingen

### 15.1 AL-compilatiefouten

| Fout | Oorzaak | Oplossing |
|---|---|---|
| `The name '...' does not exist in the current context` | `NoImplicitWith` vereist expliciete With-referentie | Gebruik de recordvariabele expliciet: `Rec.FieldName` in plaats van `FieldName` |
| `Object number ... is already in use` | Dubbel objectnummer | Controleer alle objectnummers in `src/`; elk nummer mag maar één keer voorkomen |
| `The type 'InStream' cannot be used here` | InStream doorgeven als parameter zonder `var` | Gebruik altijd `var` bij InStream-parameters |
| `Field ... does not exist in table ...` | TableExtension nog niet gecompileerd | Bouw het project volledig (`Ctrl+Shift+B`) voordat je verwijzingen naar nieuwe velden maakt |

### 15.2 Azure Blob Storage fouten

| Statuscode | Betekenis | Oplossing |
|---|---|---|
| 400 Bad Request | Onjuiste blob-URL of ontbrekende headers | Controleer de URL-opbouw en de `x-ms-blob-type` header |
| 403 Forbidden | SAS-token verlopen of onjuist | Genereer een nieuw SAS-token in de Azure Portal |
| 404 Not Found | Container of submap bestaat niet | Maak de container en submappen aan in de Azure Portal |
| 409 Conflict | Bestand bestaat al en is vergrendeld | Gebruik een unieke bestandsnaam per opdracht (voeg timestamp toe) |

### 15.3 Grundner-machine fouten

| Symptoom | Mogelijke oorzaak | Oplossing |
|---|---|---|
| Machine reageert niet op CSV | CSV-bestand staat nog in `outbound/`, niet opgehaald door connector | Controleer of de lokale Grundner-connector draait op de magazijn-pc |
| Machine geeft foutcode | Onjuist typenummer in CSV | Verifieer het Grundner Typenummer op de artikelkaart in BC |
| Label wordt niet geprint | BMP-bestand ontbreekt of verkeerd benoemd | Controleer de bestandsnaamconventie: `{JobNo}_{Volgnummer}.bmp` |
| Volgorde klopt niet | Grundner Volgnummer niet ingesteld | Gebruik 'Pas volgorde aan' vóór het versturen |

### 15.4 Business Central publisher/subscriber conflicten

Als meerdere extensies dezelfde tabel of pagina uitbreiden, kunnen conflicten ontstaan. Zorg dat:
- Veldnummers uniek zijn binnen het afgesproken bereik
- Events altijd worden gevonden via `[EventSubscriber(...)]` met correcte objectreferenties
- De extensie nooit standaard BC-velden of -logica overschrijft, maar uitsluitend uitbreidt

---

## Bijlage A – Objectnummeroverzicht

| Nummer | Object | Type |
|---|---|---|
| 50000 | Grundner Uitvoerplaats | Table |
| 50001 | Grundner Pickopdracht Log | Table |
| 50002 | Grundner Pickopdracht Logregel | Table |
| 50003 | Grundner Instellingen | Table |
| 50000 | Grundner Uitvoerplaats Lijst | Page |
| 50001 | Grundner Verzonden Opdrachten | Page |
| 50002 | Grundner Opdracht Detail | Page |
| 50003 | Grundner Instellingen | Page |
| 50004 | Grundner Pickregel Volgorde | Page |
| 50000 | Grundner Label | Report |
| 50000 | Grundner Verzending | Codeunit |
| 50001 | Grundner Instellingen Mgt. | Codeunit |
| 50002 | Grundner Azure Blob | Codeunit |
| 50003 | Grundner Labelgeneratie | Codeunit |

> **Afstemmen met GAC Business Solutions:** de bovenstaande nummers zijn tijdelijk. Vraag het definitieve object-ID-bereik op bij GAC voordat de extensie naar acceptatie of productie gaat.

---

## Bijlage B – Grundner CSV-commandooverzicht

| Commandocode | Richting | Functie | In scope |
|---|---|---|---|
| `!P` | BC → Machine | Pickopdracht naar uitvoerplaats (§1.3) | ✅ Fase 4 |
| `!F` | Machine → BC | Rapportage succesvolle aflevering (§2.2) | 🔜 Toekomstige fase |
| `<U` / `!u` | BC ↔ Machine | Annuleren commissioning list (§1.12) | 🔜 Toekomstige fase |
| `?m` / `!c` | BC ↔ Machine | Voorraadopvraging (§1.14) | 🔜 Toekomstige fase |

---

*Bouwgids versie 1.0 – Juli 2026 – GAC Business Solutions / Maiburg Hout B.V.*
