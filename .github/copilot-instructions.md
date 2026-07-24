# Copilot Instructions – Maiburg / Grundner Koppeling

> **Keep this file up to date.** Whenever you add, rename, or remove an object,
> field, or convention, update the relevant section below (especially the
> **Object Overview** table and **Conventions**). Treat this file as the single
> source of truth for how this extension is structured.

## Project

AL extension for **Microsoft Dynamics 365 Business Central** that connects BC to a
**Grundner** automated board warehouse (platenmagazijn) for **Maiburg Hout B.V.**
Pick orders are exported as **CSV** (semicolon-separated, Windows-1252) and
exchanged via **Azure Blob Storage**. Includes label generation and an
intermediate screen for sequencing and status management.

- **Publisher:** VBS · **Name:** Maiburg
- **Target:** BC 28.1 · **runtime:** 16.0
- **Object/field ID range:** `51100`–`51149`
- **Features:** `NoImplicitWith`, `TranslationFile`
- Grundner protocol: Gateway Communication v3.6, §1.3 "Order a board to a specific
  output place" (command `!P`).

## Conventions

- **Language of code = English (en-US).** All object names, field names,
  procedures, variables, captions, tooltips, labels and error messages are in
  **English**. File names are English too.
- **UI translation = Dutch** via XLF (`TranslationFile` feature). Never hardcode
  Dutch in AL source; add/adjust translations in the XLF instead (see Translation
  Workflow).
- Object names are prefixed with **`Grundner`**.
- Extension **field numbers must be in `51100`–`5149`** (e.g. field `51100`).
- Always write **XML doc comments** (`/// <summary>`) on public procedures.
- Order variable declarations by type: Record, Report, Codeunit, XmlPort, Page,
  Query, Notification, ... (CodeCop `AA0189`/ordering).
- Pages require `ApplicationArea`, `ToolTip`, and (for root pages)
  `UsageCategory` — analyzers CodeCop + UICop + PerTenantExtensionCop are enabled.
- `DataClassification` on every persisted field (`CustomerContent`, or
  `EndUserIdentifiableInformation` for user fields).
- Keys in a **table extension may only reference the extension's own fields**.
- Use Dutch business terminology in translations consistent with the build guide:
  Board Warehouse = *Platenmagazijn*, Pick order = *Pickopdracht*, Pick line =
  *Pickregel*, Cover Board = *Dekplaat*, Cover Carton = *Afdekkarton*,
  Output Place = *Uitvoerplaats*.

## Folder structure

```
src/
├── tableext/     Extensions on standard BC tables (Location, Item, Whse. Act. Header/Line)
├── tables/       New tables (Output Place, Pick Log, Pick Log Line, Setup, Stock, Response Log)
├── pageext/      Extensions on standard pages (Location Card, Item Card, Warehouse Pick)
├── pages/        New pages (lists, cards, listpart, sequence screen, stock, response)
├── codeunits/    Business logic (Shipment, Setup Mgt., Azure Blob, Label Generation, Stock Query, Response)
├── reports/      Grundner Label report
└── permissionsets/  Grundner User / Grundner Admin
translations/     Maiburg.g.xlf (generated) + Maiburg.nl-NL.xlf (Dutch)
sample-data/      Test master data (master/) + reference output files (outbound/)
                  + reference inbound files (inbound/, preliminary format)
```

## Object Overview (ID range 51100–50149)

| No.   | Object                          | Type           | File |
|-------|---------------------------------|----------------|------|
| 51100 | Grundner Output Place           | Table          | tables/GrundnerOutputPlace.Table.al |
| 51101 | Grundner Pick Log               | Table          | tables/GrundnerPickLog.Table.al |
| 51102 | Grundner Pick Log Line          | Table          | tables/GrundnerPickLogLine.Table.al |
| 51103 | Grundner Setup                  | Table          | tables/GrundnerSetup.Table.al |
| 51104 | Grundner Stock                  | Table          | tables/GrundnerStock.Table.al |
| 51105 | Grundner Response Log           | Table          | tables/GrundnerResponseLog.Table.al |
| 51101 | Grundner Item Ext               | TableExtension | tableext/ItemExt.TableExt.al |
| 51102 | Grundner Whse. Act. Hdr Ext     | TableExtension | tableext/WarehouseActivityHeaderExt.TableExt.al |
| 51103 | Grundner Whse. Act. Line Ext    | TableExtension | tableext/WarehouseActivityLineExt.TableExt.al |
| 51100 | Grundner Output Place List      | Page (List)    | pages/GrundnerOutputPlaceList.Page.al |
| 51101 | Grundner Sent Orders            | Page (List)    | pages/GrundnerPickLogList.Page.al |
| 51102 | Grundner Order Detail           | Page (Card)    | pages/GrundnerPickLogCard.Page.al |
| 51103 | Grundner Setup List             | Page (List)    | pages/GrundnerSetupList.Page.al |
| 51104 | Grundner Pick Line Sequence     | Page (List)    | pages/GrundnerPickOrderSeq.Page.al |
| 51105 | Grundner Order Lines Sub        | Page (ListPart)| pages/GrundnerOrderLinesSub.Page.al |
| 51106 | Grundner Stock List             | Page (List)    | pages/GrundnerStockList.Page.al |
| 51108 | Grundner Response List          | Page (List)    | pages/GrundnerResponseList.Page.al |
| 51101 | Grundner Item Card Ext          | PageExtension  | pageext/ItemCardExt.PageExt.al |
| 51102 | Grundner Whse. Pick Ext         | PageExtension  | pageext/WarehousePickExt.PageExt.al |
| 51100 | Grundner Shipment               | Codeunit       | codeunits/GrundnerShipment.Codeunit.al |
| 51101 | Grundner Setup Mgt.             | Codeunit       | codeunits/GrundnerSetupMgt.Codeunit.al |
| 51102 | Grundner Azure Blob             | Codeunit       | codeunits/GrundnerAzureBlob.Codeunit.al |
| 51103 | Grundner Label Generation       | Codeunit       | codeunits/GrundnerLabelGeneration.Codeunit.al |
| 51104 | Grundner Stock Query            | Codeunit       | codeunits/GrundnerStockQuery.Codeunit.al |
| 51105 | Grundner Response               | Codeunit       | codeunits/GrundnerResponse.Codeunit.al |
| 51100 | Grundner Label                  | Report         | reports/GrundnerLabel.Report.al (+ reports/GrundnerLabel.rdlc) |
| 51101 | Grundner Clear Test Data        | Report         | reports/GrundnerClearData.Report.al |
| 51100 | Grundner User                   | PermissionSet  | permissionsets/GrundnerUser.PermissionSet.al |
| 51101 | Grundner Admin                  | PermissionSet  | permissionsets/GrundnerAdmin.PermissionSet.al |

## Extension fields on standard tables

| Table                     | Field name                  | Type     | Notes |
|---------------------------|-----------------------------|----------|-------|
| Item                      | Grundner Type No.           | Integer  | 1..4095, validated |
| Warehouse Activity Header | Grundner Sent               | Boolean  | locked after sending |
| Warehouse Activity Header | Grundner Sent On            | DateTime | set on send |
| Warehouse Activity Header | Grundner Sent By            | Code[50] | UserId on send |
| Warehouse Activity Line   | Grundner Sequence No.       | Integer  | user-defined pick sequence |

Location itself has no Grundner-specific fields or extension objects anymore —
`tableext/LocationExt.TableExt.al` and `pageext/LocationCardExt.PageExt.al`
were removed once their last field (`Grundner Output Place Code`) moved to
Grundner Setup.

**Grundner Setup** (table 51103) is keyed by a composite primary key
`Location Code` (Code[10], "Opslaglocatie", TableRelation → Location) +
`Bin Code` (Code[10], "Bin Code", TableRelation → Bin filtered on the setup's
`Location Code`), so there can be one setup per bin/storage location. A
location/bin combination is considered a Grundner board warehouse **if and
only if** a Grundner Setup record exists for that exact `Location Code` +
`Bin Code` pair — there is no separate flag on Location anymore.
`Grundner Setup Mgt.` exposes `IsBoardWarehouseLocation(LocationCode; BinCode)`
(true only if both match a Grundner Setup record), `GetBoardWarehouseLocationFilter()`
(an OR-filter of all distinct board warehouse location codes), and
`GetOutputPlaceCode(LocationCode)` (looks up the Grundner Setup for that
location and returns its `Default Output Place Code`, or blank if none is
configured) so callers never need to inspect Location directly. Extra field
`Stock Query Active` (Boolean) — true while a stock query is awaiting a
response. `GetOrCreate` returns the first record (creating a blank-key
default if none). `GetSetup` has two overloads: a location-aware
`GetSetup(var GrundnerSetup; LocationCode: Code[10])` that first looks for a
setup with a matching `Location Code` and falls back to the first configured
setup if none matches (so single-location installs keep working), and a
parameterless `GetSetup(var GrundnerSetup)` (delegates with a blank location)
for flows that are not tied to one location (stock query, response poller,
connection test).

## Key flows

- **Send** (`Grundner Shipment.SendPickOrder`): validate → generate Job No.
  (≤8 alphanumeric) → resolve the order's board warehouse storage location
  (`GetBoardWarehouseLocationCode`, first Take line on a board-warehouse
  location) → resolve the applicable `Grundner Setup` for that location → build
  CSV (`job-no;type;quantity;output-place;0;0;0;0;;`) in order Cover Board →
  pick lines (sorted by Grundner Sequence No.) → Cover Carton → upload
  `output_commissioning.csv` to `outbound` → create labels → write log → set
  header sent fields. The resolved location code is threaded into every Azure
  Blob call and into label generation so a multi-location setup uses the right
  Azure account. Wrapped in a `[TryFunction]`; on failure the status change
  rolls back and the error is logged (`Status = Error`).
- **Enable rule** (`CanBeSent`): at least one Take line on a board-warehouse
  location (per `Grundner Setup Mgt.IsBoardWarehouseLocation`), all such items
  have `Grundner Type No. > 0`, and not yet sent.
- **Azure Blob** (`Grundner Azure Blob`): `HttpClient` to
  `https://{account}.blob.core.windows.net/{container}/{subfolder}/{file}?{SAS}`.
  Every procedure (`UploadFile`, `UploadBinaryFile`, `TryDownloadFile`,
  `DeleteFile`) takes a `LocationCode: Code[10]` parameter that is passed to
  `GetSetup` to resolve the right storage account/container/SAS token; pass a
  blank code when the flow is not tied to a single board warehouse location.
  `UploadFile`/`UploadBinaryFile` do a PUT with header `x-ms-blob-type: BlockBlob`,
  expecting HTTP **201**. `TryDownloadFile` does a GET (200 → content, 404 → false),
  `DeleteFile` does a DELETE (202/404 = success). Downloads read from `inbound`.
- **Stock query** (`Grundner Stock Query`, §1.14, `?m`→`!c`): `QueryStock` uploads an
  empty `stock_request.csv` to `outbound` and sets `Stock Query Active`.
  `RetrieveResponse` (also `OnRun`, for a job queue) loops through **all**
  `Grundner Setup` records and tries to download `stock_request.csv` from `inbound` for
  each; rebuilds the `Grundner Stock` table (one row per type per
  Location Code + Bin Code, tagged accordingly), fills `BC Stock` by summing
  `Warehouse Entry."Qty. (Base)"` for that exact Location Code + Bin Code,
  computes `Variance`, then deletes the inbound file for that setup. Surfaced
  on page `Grundner Stock List`.
- **Response** (`Grundner Response`, §2.2, `!F`): `PollResponse` (also `OnRun`, for a
  job queue) loops through **all** `Grundner Setup` records (each may point to a
  different Azure Storage account/container) and tries to download
  `Report_Commissioning.csv` from `inbound` for each; when found it writes one
  `Grundner Response Log` row per delivered board, compares delivered vs. expected
  quantity (`Status = Variance` on mismatch), sets the related Pick Log to
  `Confirmed` when `finished = 1`, then deletes the inbound file for that setup.
- **Labels** (`Grundner Label Generation`): per board a position CSV to `outbound`
  and a BMP (rendered via report 51100) to `outbound/labels`. The RDLC layout
  (`reports/GrundnerLabel.rdlc`) prints a **delivery label**: fixed Dutch text
  `Uitlevering:` + Job No. + ship-to address (name/address/post code+city),
  rotated 90° (RDLC `WritingMode = Rotate270`). The ship-to address is resolved
  from the source Sales Header (`Grundner Shipment.ResolveShipTo`) and stored on
  the Pick Log (`Ship-to Name/Address/Post Code/City`). BMP rendering is guarded
  by a `[TryFunction]`; the layout is preliminary and finalized later with Maiburg.
- **Clear test data** (`Grundner Clear Test Data`, report 51101, `GrundnerAdmin`
  permission set only): a `ProcessingOnly` report that, after a confirmation
  dialog, deletes all rows from `Grundner Pick Log`, `Grundner Pick Log Line`,
  `Grundner Response Log` and `Grundner Stock`. `Grundner Setup` and
  `Grundner Output Place` are **not** affected (both hold configuration/master
  data). Intended for clearing test/demo data.
- **Setup** is keyed by `Location Code` + `Bin Code` (one setup per bin /
  storage location); Azure credentials + item numbers + label position live here.
  A location/bin combination's board-warehouse status is derived purely from the
  existence of a matching Grundner Setup record (`IsBoardWarehouseLocation(LocationCode; BinCode)`)
  — there is no boolean flag on Location. The send flow resolves the setup for
  the order's board warehouse location; stock query, response polling and the
  connection test are not tied to one order and use the first configured setup
  (blank location code).

## Build & symbols

- Build with the AL: package/build. `app.json` must reference a **consistent
  symbol set** — keep only one version series in `.alpackages`
  (currently **28.1** app packages + System platform 28.0). Mixed 28.0/28.1
  packages cause `AL1022` / "target ... not found" cascades.
- `application = 28.1.0.0`, `platform = 28.0.0.0`.
- After a successful build, `translations/Maiburg.g.xlf` is regenerated.

## Translation workflow (nl-NL)

> **Always update the XLF as part of the same change.** Any AL edit that adds,
> renames, or removes a `Caption`, `ToolTip`, `Label`, or error message must be
> followed immediately by steps 1-3 below — never leave translation updates for
> a separate/later step.

1. Build to regenerate `translations/Maiburg.g.xlf`.
2. Sync the Dutch file `translations/Maiburg.nl-NL.xlf` from the `.g.xlf`
   (refresh), preserving existing translations.
3. Translate any new untranslated units into Dutch using the terminology in
   **Conventions**. Keep placeholders (`%1`, `%2`, ...) intact.
4. Never translate `Locked = true` labels (technical strings, URLs, CSV formats).

## Out of scope / follow-ups

- RDLC label layout (`reports/GrundnerLabel.rdlc`) — a preliminary delivery-label
  layout exists; exact fields, sizing, rotation direction and barcode finalized
  later with Maiburg Hout B.V. Fixed Dutch text on the physical label (e.g.
  `Uitlevering:`) lives in the RDLC, not in AL/XLF.
- Final object ID range and Azure Storage provisioning — confirm with GAC
  Business Solutions before production.
- Stock query (`?m`/`!c`) and response (`!F`) run on demand from their pages;
  schedule `Grundner Stock Query` / `Grundner Response` (`OnRun`) as job queue
  entries for unattended polling.
- Future Grundner commands: `<U`/`!u` (cancel order).
