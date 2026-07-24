# Grundner Koppeling – Inrichtings- en Testhandleiding

> Praktische handleiding om de extensie **Maiburg / Grundner Koppeling** in te
> richten en volledig te testen. De code is Engelstalig, de schermteksten zijn
> Nederlands. Objectnummers vallen in het bereik **51100–51149**.

---

## Inhoud

1. [Vereisten](#1-vereisten)
2. [Stap 1 – Extensie publiceren](#stap-1--extensie-publiceren)
3. [Stap 2 – Azure Blob Storage inrichten](#stap-2--azure-blob-storage-inrichten)
4. [Stap 3 – Permissiesets toewijzen](#stap-3--permissiesets-toewijzen)
5. [Stap 4 – Grundner Instellingen invullen](#stap-4--grundner-instellingen-invullen)
6. [Stap 5 – Uitvoerplaatsen vastleggen](#stap-5--uitvoerplaatsen-vastleggen)
7. [Stap 6 – Locatie als platenmagazijn instellen](#stap-6--locatie-als-platenmagazijn-instellen)
8. [Stap 7 – Artikelen inrichten](#stap-7--artikelen-inrichten)
9. [Stap 8 – Voorraadquery en terugkoppeling plannen (optioneel)](#stap-8--voorraadquery-en-terugkoppeling-plannen-optioneel)
10. [Testplan](#testplan)
11. [Verwachte bestanden in Azure](#verwachte-bestanden-in-azure)
12. [Problemen oplossen](#problemen-oplossen)

---

## 1. Vereisten

| Onderdeel | Waarde |
|---|---|
| Business Central | Sandbox/omgeving BC **28.1** (zie `launch.json`) |
| Rechten | Beheerder in BC + toegang tot de Azure Portal |
| Azure | Een Storage Account met blob-container en SAS-token |
| Artikelen | Vaste artikelen voor **Dekplaat** en **Afdekkarton** |

---

## Stap 1 – Extensie publiceren

1. Open het project in VS Code.
2. Zorg dat `.alpackages` **één consistente symbolset** bevat (28.1) – gemengde
   versies veroorzaken compilatiefouten.
3. Druk op **F5** (Publish met debug) of **Ctrl+F5** (publish zonder debug).
4. Controleer dat de extensie **Maiburg** verschijnt onder
   *Extensiebeheer* in BC.

> Tip: eerst alleen bouwen kan met **Ctrl+Shift+B** (AL: Package).

---

## Stap 2 – Azure Blob Storage inrichten

Eenmalig in de **Azure Portal**:

1. Maak een **Storage Account** aan (bijv. `maiburgstorage`).
2. Maak een **blob-container** aan (bijv. `grundner-communication`).
3. Maak de volgende **virtuele submappen** aan (upload een dummybestand):
   - `outbound/` – bestanden van BC naar de machine
   - `outbound/labels/` – BMP-labelbestanden
   - `inbound/` – bestanden van de machine naar BC (voorraad, terugkoppeling)
4. Genereer een **SAS-token** (Account SAS):
   - Allowed services: **Blob**
   - Allowed resource types: **Object** (en Container voor mappen)
   - Allowed permissions: **Read, Write, Delete, List**
   - Ruime vervaldatum (minimaal 1 jaar)
5. Kopieer het SAS-token (de tekst ná het `?`).

---

## Stap 3 – Permissiesets toewijzen

De extensie levert twee permissiesets:

| Permissieset (code) | Voor wie | Rechten |
|---|---|---|
| **Grundner Gebruiker** (`Grundner User`) | magazijnmedewerkers | verzenden, volgorde aanpassen, logboek lezen, voorraad opvragen, terugkoppeling ophalen |
| **Grundner Beheer** (`Grundner Admin`) | beheerders | + Instellingen beheren, status terugzetten |

Toewijzen via **Gebruikers → selecteer gebruiker → Permissiesets**.

---

## Stap 4 – Grundner Instellingen invullen

Zoek (Alt+Q) op **Grundner Instellingen** en vul in:

| Sneltab | Veld | Voorbeeld |
|---|---|---|
| Azure Blob Storage | Azure Storage-account | `maiburgstorage` |
| Azure Blob Storage | Azure Container | `grundner-communication` |
| Azure Blob Storage | Azure SAS-token | `sv=2024-...` (zonder `?`) |
| Artikelen | Dekplaat artikelnr. | bijv. `DEKPLAAT` |
| Artikelen | Afdekkarton artikelnr. | bijv. `AFDEKKARTON` |
| Label | Label X-positie | `550` |
| Label | Label Y-positie | `800` |
| Overig | Standaard uitvoerplaatsnr. | `1` |

Klik op **Test verbinding**. Verwacht: *"Verbinding met Azure Blob Storage is
geslaagd."* Er verschijnt een bestand `outbound/connection-test.txt` in Azure.

---

## Stap 5 – Uitvoerplaatsen vastleggen

Zoek op **Grundner Uitvoerplaatsen** en voeg de fysieke uitvoerplaatsen toe:

| Code | Omschrijving | Uitvoerplaatsnr. |
|---|---|---|
| `UP1` | Uitvoerbaan 1 | 1 |
| `UP2` | Uitvoerbaan 2 | 2 |

---

## Stap 6 – Locatie als platenmagazijn instellen

Open de **Locatiekaart** van de magazijnlocatie → sneltab **Grundner
Platenmagazijn**:

1. Zet **Platenmagazijn** aan.
2. Vul **Grundner Uitvoerplaatsnr.** (AssistEdit opent de uitvoerplaatsenlijst).

---

## Stap 7 – Artikelen inrichten

Open de **Artikelkaart** → sneltab **Grundner**:

- Vul **Grundner Typenr.** (1–4095) voor elk plaatartikel dat via het
  platenmagazijn loopt.
- Doe dit ook voor het **Dekplaat**- en **Afdekkarton**-artikel uit de
  instellingen.

> Voor de **voorraadquery** (Stap 8) bepaalt BC de eigen voorraad per typenummer
> op basis van de artikelvoorraad op platenmagazijnlocaties. Het **minimum**
> waarmee tekorten worden bepaald komt uit het veld **Bestelpunt** (`Reorder
> Point`) op de artikelkaart.

---

## Stap 8 – Voorraadquery en terugkoppeling plannen (optioneel)

De voorraadquery en de terugkoppeling kunnen handmatig vanaf hun pagina worden
uitgevoerd, of onbewaakt via een **wachtrij-item** (job queue).

### Handmatig

| Functie | Pagina | Actie |
|---|---|---|
| Voorraad opvragen | **Grundner Voorraad** | **Voorraad opvragen** → later **Reactie ophalen** |
| Terugkoppeling | **Grundner Terugkoppeling** | **Terugkoppeling ophalen** |
| Aanvulling bekijken | **Grundner Aanvuldashboard** | toont tekorten (minimum vs. magazijnvoorraad) |

### Onbewaakt (job queue)

Zoek op **Wachtrij-items** en maak twee items aan:

| Objecttype | Object-id/naam | Beschrijving |
|---|---|---|
| Codeunit | **Grundner Stock Query** | haalt `Stock.csv` uit `inbound`, werkt voorraad bij |
| Codeunit | **Grundner Response** | haalt `Report_Commissioning.csv` uit `inbound`, verwerkt terugkoppeling |

Stel een passende **herhaling** in (bijv. elke paar minuten). De `OnRun` van beide
codeunits verwerkt beschikbare inbound-bestanden en verwijdert ze na verwerking.

---

## Testplan

Voer de scenario's op volgorde uit. Vink af per stap.

### T1 – Stamgegevens en validatie

| Stap | Verwacht resultaat |
|---|---|
| Locatiekaart openen | Sneltab **Grundner Platenmagazijn** zichtbaar |
| Platenmagazijn aanzetten | Wordt opgeslagen |
| Uitvoerplaatsnr. `256` invullen | Foutmelding: waarde buiten bereik (0–255) |
| Artikelkaart openen | Sneltab **Grundner** zichtbaar |
| Grundner Typenr. `0` invullen | Foutmelding: waarde 1–4095 |
| Grundner Typenr. `42` invullen | Wordt opgeslagen |

### T2 – Verbinding met Azure

| Stap | Verwacht resultaat |
|---|---|
| Correcte instellingen + **Test verbinding** | Succesmelding, testbestand in `outbound/` |
| Onjuist SAS-token → Test | Foutmelding met statuscode **403** |
| Onjuiste containernaam → Test | Foutmelding met statuscode **404** |

### T3 – Volgorde aanpassen (tussenscherm)

Voorbereiding: maak een **magazijnpick** met minimaal 2 plaatregels op de
platenmagazijnlocatie.

| Stap | Verwacht resultaat |
|---|---|
| Pick openen → actie **Pas volgorde aan** | Scherm **Grundner Pickregel Volgorde** opent |
| **Omhoog**/**Omlaag** op een regel | Volgnummer wijzigt (±10), lijst hersorteert |
| **Nummers herinitialiseren** | Volgnummers worden 10, 20, 30, … |

### T4 – Pickopdracht verzenden

| Stap | Verwacht resultaat |
|---|---|
| Pick zonder platenmagazijnregels | Knop **Verstuur opdracht naar platenmagazijn** uitgegrijsd |
| Plaatartikel zonder typenummer | Knop uitgegrijsd |
| Geldige pick → knop actief → klikken | Melding *"Opdracht … is succesvol verstuurd naar het platenmagazijn."* |
| Na verzending | **Verstuurd naar platenmagazijn** = aan, **Verstuurd op/door** gevuld |
| Regel in **Grundner Verzonden Opdrachten** | Status = **Verstuurd** |

### T5 – CSV-inhoud controleren

Open `outbound/output_commissioning.csv` in Azure en controleer:

- [ ] Eerste regel = **dekplaat** (typenummer uit instellingen, aantal 1)
- [ ] Middelste regels = **pickregels**, gesorteerd op Grundner Volgnummer
- [ ] Laatste regel = **afdekkarton** (typenummer uit instellingen, aantal 1)
- [ ] Formaat per regel: `job-no;type;quantity;uitvoerplaats;0;0;0;0;;`
- [ ] Job No. is maximaal **8** tekens
- [ ] Puntkomma als scheidingsteken, **geen** headerregel

### T6 – Labels

| Stap | Verwacht resultaat |
|---|---|
| Na verzending in `outbound/labels/` | Per plaat een `{JobNo}_{volgnr}.bmp` |
| Positiebestanden in `outbound/` | `{JobNo}.csv` (plaat 1), `{JobNo}-{n}.csv` (plaat 2+) |
| BMP openen | Label met vaste tekst **Uitlevering:**, Job No. en afleveradres (naam/adres/postcode+plaats), 90° geroteerd |

> Het afleveradres komt uit het bron-**verkooporder** (Ship-to). Bij een pick
> zonder verkooporderbron blijft het adres leeg – de rest van het label werkt wel.

### T7 – Statusbeheer / opnieuw instellen

| Stap | Verwacht resultaat |
|---|---|
| Verzonden pick → actie **Opnieuw instellen (verstuurd)** | Bevestigingsvraag |
| Bevestigen | Status teruggezet, velden leeg, opnieuw verzendbaar |
| Actie zichtbaar voor niet-beheerder | Alleen **Grundner Beheer** mag terugzetten |
| **Pas volgorde aan** na verzending | Melding dat wijzigen niet meer kan |

### T8 – Foutafhandeling

| Stap | Verwacht resultaat |
|---|---|
| Verzenden zónder ingevulde instellingen | Foutmelding vanuit Grundner Instellingen |
| Verzenden met onjuist SAS-token | Verzenden mislukt; logregel met **Status = Fout** en foutmelding |
| Na fout | Verzendstatus **niet** op "verstuurd" gezet (teruggedraaid) |

### T9 – Voorraadquery

Voorbereiding: minstens één plaatartikel met **Grundner Typenr.** en voorraad op
een platenmagazijnlocatie. Leg voor de inbound-test een `Stock.csv` klaar in
`inbound/` (formaat per regel: `typenr;materiaal;lengte;breedte;dikte;`
`magazijnvoorraad;beschikbaar;gereserveerd;`).

| Stap | Verwacht resultaat |
|---|---|
| **Grundner Voorraad** → **Voorraad opvragen** | Melding verstuurd; leeg `outbound/stock_request.csv` in Azure; **Voorraadquery actief** = aan |
| `Stock.csv` in `inbound/` → **Reactie ophalen** | Werktabel gevuld: één regel per typenr., **BC-voorraad** en **Afwijking** berekend; inbound-bestand verwijderd |
| Afwijking ≠ 0 | Regel wordt **rood** (Unfavorable) weergegeven |
| Geen `Stock.csv` aanwezig → **Reactie ophalen** | Melding dat er geen reactie beschikbaar is |
| **Grundner Aanvuldashboard** openen | Tekort (minimum − magazijnvoorraad) en status **Aanvullen/Voldoende** per type |

### T10 – Terugkoppeling

Voorbereiding: leg een `Report_Commissioning.csv` klaar in `inbound/` met minimaal
één regel voor een verzonden **Job No.** (`finished = 1` op de laatste regel).

| Stap | Verwacht resultaat |
|---|---|
| **Grundner Terugkoppeling** → **Terugkoppeling ophalen** | Per afgeleverde plaat een logregel; inbound-bestand verwijderd |
| Afgeleverd aantal wijkt af van verwacht | Logregel **Status = Afwijking** met toelichting |
| Regel met `finished = 1` | Bijbehorende **Grundner Verzonden Opdracht** krijgt status **Bevestigd** |
| Verzonden Opdracht → actie **Terugkoppeling** | Opent de terugkoppelingsregels voor die order |

---

## Verwachte bestanden in Azure

| Map | Bestand | Wanneer |
|---|---|---|
| `outbound/` | `connection-test.txt` | bij Test verbinding |
| `outbound/` | `output_commissioning.csv` | bij verzenden |
| `outbound/` | `{JobNo}.csv`, `{JobNo}-{n}.csv` | positiebestanden per plaat |
| `outbound/` | `stock_request.csv` (leeg) | bij Voorraad opvragen |
| `outbound/labels/` | `{JobNo}_{volgnr}.bmp` | labels per plaat |
| `inbound/` | `Stock.csv` | door de machine geplaatst; door BC gelezen en verwijderd |
| `inbound/` | `Report_Commissioning.csv` | door de machine geplaatst; door BC gelezen en verwijderd |

---

## Problemen oplossen

| Symptoom | Oorzaak | Oplossing |
|---|---|---|
| Statuscode **403** | SAS-token verlopen/onjuist | Nieuw SAS-token genereren en opslaan |
| Statuscode **404** | Container/submap ontbreekt | Container en submappen aanmaken in Azure |
| Knop **Verstuur** blijft grijs | Geen platenmagazijnregel of typenummer 0 | Locatie/artikel controleren |
| Foutmelding "instellingen niet geconfigureerd" | Verplichte velden leeg | Grundner Instellingen volledig invullen |
| Label zonder adres | Pick niet gekoppeld aan verkooporder | Adres komt alleen uit een verkooporderbron |
| Machine reageert niet op CSV | Bestand nog in `outbound/`, connector leest niet | Grundner-connector op de magazijn-pc controleren |
| **Reactie ophalen** blijft leeg | Nog geen `Stock.csv` in `inbound/` | Wachten op de machine of de connector controleren |
| Terugkoppeling wordt niet verwerkt | `Report_Commissioning.csv` ontbreekt in `inbound/` of `inbound/` bestaat niet | Inbound-map en connector controleren |
| Voorraadquery blijft "actief" | Reactie nog niet opgehaald | **Reactie ophalen** uitvoeren of job queue plannen |

---

*Zie `.github/copilot-instructions.md` voor de technische structuur van de
extensie. De labelopmaak (`src/reports/GrundnerLabel.rdlc`) is voorlopig en wordt
definitief gemaakt in afstemming met Maiburg Hout B.V.*
