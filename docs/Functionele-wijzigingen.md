# Functionele wijzigingen – Maiburg / Grundner koppeling

Overzicht van alle functionele wijzigingen en functionaliteit die in deze extensie
(`Maiburg Grundner storage interface (MBG)`) zijn gerealiseerd. Technische details
staan in `.github/copilot-instructions.md`; dit document beschrijft het **functionele
gedrag** voor key users, testers en beheerders.

> **Onderhoud:** dit document moet bij elke functionele wijziging worden bijgewerkt
> (nieuwe functie, gewijzigd gedrag, verwijderde functie). Voeg nieuwe wijzigingen
> toe in het hoofdstuk van de betreffende functie en vermeld ze in het
> [Wijzigingslogboek](#wijzigingslogboek) onderaan.

## Inhoud

1. [Overzicht](#1-overzicht)
2. [Inrichting](#2-inrichting)
3. [Artikelen](#3-artikelen)
4. [Magazijnpicks en platenmagazijn](#4-magazijnpicks-en-platenmagazijn)
5. [Wachtrij naar het platenmagazijn](#5-wachtrij-naar-het-platenmagazijn)
6. [Opdrachten splitsen](#6-opdrachten-splitsen)
7. [Terugkoppeling van het platenmagazijn](#7-terugkoppeling-van-het-platenmagazijn)
8. [Voorraadvergelijking](#8-voorraadvergelijking)
9. [Labels](#9-labels)
10. [Overige aanpassingen aan standaardschermen](#10-overige-aanpassingen-aan-standaardschermen)
11. [Magazijnontvangst zoeken](#11-magazijnontvangst-zoeken)
12. [Testhulpmiddelen](#12-testhulpmiddelen)
13. [Rechten](#13-rechten)
14. [Wijzigingslogboek](#wijzigingslogboek)

---

## 1. Overzicht

De extensie koppelt Business Central aan het **Grundner platenmagazijn** van
Maiburg Hout B.V. Pickopdrachten voor het platenmagazijn worden als CSV-bestand
(puntkomma-gescheiden, Windows-1252) uitgewisseld via **Azure Blob Storage**.
Het magazijn meldt terug welke platen zijn geleverd, waarna de pick in Business
Central kan worden geregistreerd. Daarnaast bevat de extensie labelgeneratie en een
tussenscherm (wachtrij) om volgorde en status van opdrachten te beheren.

Globale flow:

1. Een magazijnpick bevat regels uit het platenmagazijn.
2. De gebruiker zet de pick in de wachtrij (**Created**).
3. De wachtrijverwerking verstuurt één opdracht tegelijk naar het magazijn (**Sent**).
4. Het magazijn meldt terug dat de opdracht gereed is (**Processed**).
5. Na registratie van de pick in Business Central is de opdracht **Completed**.
6. Bij een fout krijgt de opdracht de status **Error**.

## 2. Inrichting

### Platenmagazijn-instelling (`MBG Setup`)

- Per combinatie van **Locatiecode + Vakcode** (opslaglocatie) is één instelling mogelijk.
- Een locatie/vak is een **platenmagazijn als en alleen als** er een instelling voor die
  exacte combinatie bestaat. Er is geen aparte vlag meer op de locatie.
- Per instelling worden vastgelegd: Azure-gegevens (opslagaccount, container, SAS-token),
  standaard uitvoerplaats, artikelnummers en de positie van het label.
- **Nummerreeks** (verplicht): levert de Grundner-opdrachtnummers (Job No.). Een
  nummerreeks met handmatige nummers wordt geweigerd; opdrachtnummers zijn altijd automatisch.
- Veld **Test**: zet de testmodus aan (zie [Testhulpmiddelen](#12-testhulpmiddelen)).
- Zonder ingestelde nummerreeks kan een opdracht niet in de wachtrij worden gezet.
- Voor stroom die niet aan één locatie gebonden is (voorraadvraag, terugkoppeling,
  verbindingstest) wordt de eerste ingestelde instelling gebruikt.

### Uitvoerplaatsen (`MBG Output Place`)

Lijst met uitvoerplaatsen van het platenmagazijn (**Uitvoerplaats**), beheerd via de
pagina *Output Place List*.

## 3. Artikelen

Extra velden op de artikelkaart (tab *Platenmagazijn*):

| Veld | Functie |
|------|---------|
| **Grundner Type No.** | Typenummer van de plaat in het Grundner-systeem (1–4095). Artikelen zonder typenummer kunnen niet naar het platenmagazijn worden gestuurd. |
| **Grundner Minimum Stock** | Minimale voorraad in het platenmagazijn; wordt gebruikt in de voorraadvergelijking (in plaats van het bestelpunt van het artikel). |

## 4. Magazijnpicks en platenmagazijn

Extra velden en gedrag op magazijnpicks (*Warehouse Pick*, *Warehouse Picks*, *Whse. Pick Subform*):

- **Board Warehouse** (regel): wordt automatisch bepaald op basis van locatie + vak
  en geeft aan of de regel uit het platenmagazijn komt. Ook voor regels die door het
  standaard aanmaakproces van picks worden gemaakt.
- **Board Warehouse** (kop): toont of de pick regels uit het platenmagazijn bevat; filterbaar.
- **Sequence No.**: door de gebruiker te bepalen volgorde van de pickregels.
- **Split No.**: groepeert regels in een afzonderlijk verzendbare deelopdracht (zie [hoofdstuk 6](#6-opdrachten-splitsen)).
- **Grundner Sent / Sent On / Sent By**: geven aan dat de pick in de wachtrij is gezet,
  wanneer en door wie. Een reeds in de wachtrij gezette pick kan niet opnieuw worden aangeboden.
- **Hoeveelheid te verwerken wordt 0**: bij het aanmaken van een pick wordt *Qty. to Handle*
  op 0 gezet voor de Take-regels uit het platenmagazijn en de bijbehorende Place-regels.
  Pas zodra het magazijn de levering bevestigt (zie [hoofdstuk 7](#7-terugkoppeling-van-het-platenmagazijn))
  wordt de te verwerken hoeveelheid verhoogd. Na registratie van de pick wordt een eventueel
  resterende hoeveelheid weer op 0 gezet, zodat een deelregistratie niet voor een nieuwe levering wordt aangezien.
- **Vergrendeling van handmatige wijzigingen**: zodra een opdracht de status *Sent*,
  *Processed* of *Completed* heeft, zijn *Location Code*, *Bin Code*, *Quantity* en
  *Qty. to Handle* van de bijbehorende pickregels niet meer te wijzigen. Alleen bij status
  *Created* of *Error* kan nog handmatig worden aangepast. Regels buiten het platenmagazijn worden nooit vergrendeld.
- Actie **Queue order for board warehouse** op de pick: zet de hoofdopdracht **en alle verzendbare deelopdrachten** in één keer in de wachtrij en toont een samenvatting met alle opdrachtnummers.

### Wanneer mag een pick worden verzonden?

- Er is minimaal één Take-regel op een platenmagazijn-locatie (binnen de betreffende deelopdracht).
- Alle betrokken artikelen hebben een *Grundner Type No.* groter dan 0.
- De (deel)opdracht is nog niet eerder in de wachtrij gezet of verzonden (een opdracht met status *Error* mag opnieuw).

## 5. Wachtrij naar het platenmagazijn

Het fysieke platenmagazijn kan maar één opdracht tegelijk verwerken. Daarom worden
opdrachten eerst in een wachtrij gezet en pas verzonden wanneer het magazijn vrij is.

### Statussen (`MBG Pick Log`)

| Status | Betekenis |
|--------|-----------|
| **Created** | In de wachtrij gezet, nog niet verzonden. Alleen deze opdrachten worden door de wachtrijverwerking opgepakt. |
| **Sent** | CSV en labels zijn geüpload naar het magazijn. |
| **Processed** | Het magazijn heeft gemeld dat de opdracht gereed is (`finished = 1`). |
| **Completed** | De bijbehorende magazijnpick is geregistreerd; het geregistreerde picknummer (*Registered Pick No.*) wordt op de opdracht vastgelegd. |
| **Error** | Fout bij in de wachtrij zetten of verzenden; de foutmelding staat op de opdracht. |

### In de wachtrij zetten

- Bepaalt de opslaglocatie van de opdracht en de bijbehorende instelling.
- Wijst een nieuw opdrachtnummer toe uit de nummerreeks van de instelling.
- Legt de opdracht en regels vast (eerst **Dekplaat**, dan de pickregels op volgorde van
  *Sequence No.*, dan **Afdekkarton**).
- Genereert op dit moment nog **geen** CSV of labels; dat gebeurt pas bij verzending.
- Bij een fout wordt alles teruggedraaid en de fout op de opdracht vastgelegd (status *Error*).

### Wachtrijverwerking (`MBG Queue Processor`)

- Verwerkt alle opdrachten met status *Created* op volgorde van **wachtrijprioriteit**.
- Controleert eerst of het magazijn het vorige bestand (`output_commissioning.csv`) al heeft
  opgehaald. Zolang dat niet zo is, blijft de opdracht in de wachtrij staan. Opdrachten voor een andere locatie worden wel verder verwerkt.
- Bouwt de CSV op uit de opdrachtregels (`opdrachtnr;type;aantal;uitvoerplaats;0;0;0;0;;`),
  uploadt deze, maakt de labels en zet de status op *Sent*.
- Kan ook als taakwachtrij-item (job queue) worden ingepland voor onbeheerde verwerking.
- Actie **Send now** (op *Job Queue* en *Order Detail*) verstuurt één opdracht direct; er
  verschijnt een duidelijke melding als het magazijn nog bezet is.

### Wachtrijscherm (*MBG Job Queue*)

- Gesorteerd op wachtrijprioriteit.
- Standaard worden opdrachten met status *Processed* verborgen (alleen nog wachten op registratie van de pick); het filter kan door de gebruiker worden verwijderd.
- **Move up / Move down**: wisselt de wachtrijprioriteit met de aangrenzende opdracht met status *Created*, zodat een spoedopdracht voor andere opdrachten kan worden gezet. Nieuwe opdrachten krijgen de hoogste prioriteit + 10.000 (FIFO).
- **Resend (test)**: zet een opdracht terug naar *Created*, wist de foutmelding en geeft een nieuwe wachtrijprioriteit. Alleen beschikbaar als de status niet *Created* is en na bevestiging; bedoeld voor testen en herstel na een fout.
- Detailscherm **Order Detail** met opdrachtregels (**Order Lines Sub**) en overzicht **Order Details**.

## 6. Opdrachten splitsen

### Vóór het in de wachtrij zetten (deelopdrachten)

Op de pickregels kunnen één of meer Take-regels naar een **deelopdracht** worden verplaatst:

- **Split order** – verplaatst geselecteerde regels naar een nieuwe deelopdracht.
- **Remove from sub-order** – zet regels terug in de hoofdopdracht.
- **Queue sub-order** – zet alleen die deelopdracht in de wachtrij.

Elke deelopdracht krijgt een eigen opdrachtnummer, wachtrij-item, CSV en labels. Wijzigen
kan alleen zolang de deelopdracht niet in de wachtrij staat of verzonden is. Splitsen is
optioneel; ongesplitste orders werken ongewijzigd.

### Na het in de wachtrij zetten (opdracht in de wachtrij splitsen)

Op het scherm *Order Detail* kan in de kolom **Qty to Split** bij één of meer pickregels
een hoeveelheid worden ingevuld. Met de knop **Create split order** worden die hoeveelheden
naar **één nieuwe opdracht** verplaatst:

- Alleen mogelijk zolang de opdracht de status *Created* heeft.
- De oorspronkelijke opdracht moet minimaal één pickregel behouden.
- Dekplaat en afdekkarton kunnen niet worden afgesplitst, maar worden altijd aan de nieuwe opdracht toegevoegd.
- Wordt de volledige hoeveelheid van een regel afgesplitst, dan verdwijnt de regel en worden de resterende regels opnieuw genummerd; anders wordt de hoeveelheid verlaagd.

## 7. Terugkoppeling van het platenmagazijn

- De terugkoppeling (`Report_Commissioning.csv`) wordt per ingestelde locatie opgehaald
  (op aanvraag of via een taakwachtrij-item).
- Per geleverde plaat wordt een regel in het **terugkoppellogboek** (*Response Log*, pagina *Response List*) vastgelegd.
- Geleverde en verwachte hoeveelheid worden vergeleken; bij een afwijking krijgt de regel de status **Variance**.
- Meldt het magazijn dat de opdracht gereed is (`finished = 1`), dan wordt de opdracht *Processed*.
- De te verwerken hoeveelheid (*Qty. to Handle*) wordt verhoogd op de bijbehorende Take-regel en Place-regel met de geleverde hoeveelheid. Dit is begrensd door de nog openstaande hoeveelheid van de regel. Het artikel wordt bepaald via het gemelde Grundner-typenummer.
- Na registratie van de pick (*Whse.-Activity-Register*) worden alle opdrachten van die pick *Completed*.
- Het verwerkte bestand wordt na afloop uit de inbound-map verwijderd.

## 8. Voorraadvergelijking

- **Query stock** stuurt een voorraadvraag naar het magazijn; **Retrieve response** haalt het antwoord op (ook als taakwachtrij-item in te plannen).
- Het resultaat staat in *Plate Warehouse Stock* (*MBG Stock List*): per type en per locatie/vak de magazijnvoorraad, beschikbare en gereserveerde voorraad, de voorraad volgens Business Central en het **verschil**.
- De BC-voorraad is de som van de magazijnposten (*Warehouse Entry*) voor exact die locatie en dat vak.
- Het veld **Grundner Minimum Stock** van het artikel wordt gebruikt als minimumvoorraad.

## 9. Labels

Per plaat wordt een positiebestand (CSV) en een label (BMP) naar het magazijn gestuurd.
Het label is een **afleverlabel** (90° gedraaid), opgedeeld in drie vlakken:

- **Boven:** naam, adres, postcode en plaats van de afleveradres (afkomstig van de bronverkoopkop).
- **Linksonder:** *Afzender:* Maiburg Verkoop met het adres uit de bedrijfsgegevens.
- **Rechtsonder:** *Verzenddetails:* met *Levering: <verkooporderno.>* en *Pak nr: <volgnummer>*.

De lay-out is voorlopig en wordt in overleg met Maiburg definitief gemaakt.

## 10. Overige aanpassingen aan standaardschermen

| Scherm | Aanpassing |
|--------|------------|
| **Bin Contents List** | Extra kolommen *Lot No.* en *Expiration Date* van de laatst geregistreerde magazijnpost voor die locatie, dat vak, artikel en variant. |

De aanpassingen aan *Item Journal*, *Item Reclass. Journal* en *Get Sales Orders* (rapport 698)
zijn verplaatst naar de extensie **Maiburg Customizations (MBC)** en worden beschreven in
`Functionele-wijzigingen.md` van die extensie. Het gedrag is ongewijzigd.

## 11. Magazijnontvangst zoeken

Losse pagina **Find Warehouse Receipt** (*Magazijnontvangst zoeken*, `MBG Receipt Lookup`, pagina 51107):

- De gebruiker voert een **verzendnummer leverancier** (*Vendor Shipment No.*, Code[35]) in en drukt op **Enter**.
- Het systeem zoekt de magazijnontvangst met dat verzendnummer en opent deze direct in het scherm **Warehouse Receipt**.
- Zijn er **meerdere** magazijnontvangsten met hetzelfde nummer, dan wordt de lijst **Warehouse Receipts** gefilterd op dat nummer geopend.
- Wordt **geen** magazijnontvangst gevonden, dan volgt de melding dat er voor het nummer geen magazijnontvangst kan worden gevonden.
- Na elke zoekactie wordt het veld leeggemaakt, zodat direct een volgend nummer kan worden gescand of ingevoerd.
- Actie **Warehouse Receipts** op de pagina opent de lijst met magazijnontvangsten.

## 12. Testhulpmiddelen

- **Testmodus** (*Test* op de instelling): na het verzenden van een opdracht wordt automatisch een fictieve terugkoppeling (`Report_Commissioning.csv`) in de inbound-map geplaatst. Alle regels worden volledig geleverd en alleen de laatste regel is gemarkeerd als gereed. Hiermee kan de volledige keten (verzenden – terugkoppelen – registreren) worden getest zonder fysieke machine. Zonder testmodus wordt geen dummy-bestand aangemaakt.
- **Resend (test)**: zie [hoofdstuk 5](#5-wachtrij-naar-het-platenmagazijn).
- **Clear Test Data** (rapport 51101, alleen beheerders): wist na bevestiging alle regels in het wachtrijlogboek (opdrachten en regels), het terugkoppellogboek en de voorraadtabel. Instellingen en uitvoerplaatsen blijven behouden.

## 13. Rechten

| Permissieset | Doel |
|--------------|------|
| **MBG User** (*Plate Warehouse User*) | Dagelijks gebruik: wachtrij, opdrachten, voorraad, terugkoppeling, magazijnontvangst zoeken, labels. |
| **MBG Admin** (*Plate Warehouse Admin*) | Bevat *MBG User* en daarnaast beheer van instellingen en uitvoerplaatsen en het wissen van testdata. |

## Wijzigingslogboek

Nieuwe wijzigingen bovenaan toevoegen, met datum, korte omschrijving en verwijzing naar het hoofdstuk.

| Datum | Wijziging | Hoofdstuk |
|-------|-----------|-----------|
| 2026-10-09 | Versie 28.0.261009.0; de aanpassingen aan *Item Journal*, *Item Reclass. Journal* (*Item Description 2*) en het *Get Sales Orders*-filter verplaatst naar de aparte, onafhankelijke extensie *Maiburg Customizations (MBC)*. Alle Grundner-schermen, inclusief *Bin Contents List*, blijven in deze extensie. Gedrag ongewijzigd. | [10](#10-overige-aanpassingen-aan-standaardschermen) |
| 2026-10-07 | Nieuwe pagina *Find Warehouse Receipt* (verzendnummer leverancier → magazijnontvangst openen) met actie naar de magazijnontvangsten; Nederlandse vertaling toegevoegd. | [11](#11-magazijnontvangst-zoeken) |
| 2026-09-23 | Versie 28.0.260923.0; appnaam aangepast naar *Maiburg Grundner storage interface (MBG)*. | – |
| Eerder | Eerste versie en uitbreidingen: wachtrij met prioriteit en handmatig herordenen, verzenden via wachtrijverwerking, splitsen van opdrachten (vooraf en in de wachtrij), terugkoppeling met *Qty. to Handle*-sturing, vergrendeling van handmatige picks, voorraadvergelijking, afleverlabel, testmodus, *Resend (test)*, *Clear Test Data*, lotnummer/vervaldatum op *Bin Contents List*, *Item Description 2* op artikelboeken, filter op niet-vrijgegeven verkooporders in *Get Sales Orders*. | 2 – 10, 12 |
