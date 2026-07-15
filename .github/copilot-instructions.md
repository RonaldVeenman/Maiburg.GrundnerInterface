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
- **Object/field ID range:** `50100`–`50149`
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
- Extension **field numbers must be in `50100`–`50149`** (e.g. field `50100`).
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
├── tables/       New tables (Output Place, Pick Log, Pick Log Line, Setup)
├── pageext/      Extensions on standard pages (Location Card, Item Card, Warehouse Pick)
├── pages/        New pages (lists, cards, listpart, sequence screen)
├── codeunits/    Business logic (Shipment, Setup Mgt., Azure Blob, Label Generation)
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
| 51100 | Grundner Location Ext           | TableExtension | tableext/LocationExt.TableExt.al |
| 51101 | Grundner Item Ext               | TableExtension | tableext/ItemExt.TableExt.al |
| 51102 | Grundner Whse. Act. Hdr Ext     | TableExtension | tableext/WarehouseActivityHeaderExt.TableExt.al |
| 51103 | Grundner Whse. Act. Line Ext    | TableExtension | tableext/WarehouseActivityLineExt.TableExt.al |
| 51100 | Grundner Output Place List      | Page (List)    | pages/GrundnerOutputPlaceList.Page.al |
| 51101 | Grundner Sent Orders            | Page (List)    | pages/GrundnerPickLogList.Page.al |
| 51102 | Grundner Order Detail           | Page (Card)    | pages/GrundnerPickLogCard.Page.al |
| 51103 | Grundner Setup                  | Page (Card)    | pages/GrundnerSetup.Page.al |
| 51104 | Grundner Pick Line Sequence     | Page (List)    | pages/GrundnerPickOrderSeq.Page.al |
| 51105 | Grundner Order Lines Sub        | Page (ListPart)| pages/GrundnerOrderLinesSub.Page.al |
| 51100 | Grundner Location Card Ext      | PageExtension  | pageext/LocationCardExt.PageExt.al |
| 51101 | Grundner Item Card Ext          | PageExtension  | pageext/ItemCardExt.PageExt.al |
| 51102 | Grundner Whse. Pick Ext         | PageExtension  | pageext/WarehousePickExt.PageExt.al |
| 51100 | Grundner Shipment               | Codeunit       | codeunits/GrundnerShipment.Codeunit.al |
| 51101 | Grundner Setup Mgt.             | Codeunit       | codeunits/GrundnerSetupMgt.Codeunit.al |
| 51102 | Grundner Azure Blob             | Codeunit       | codeunits/GrundnerAzureBlob.Codeunit.al |
| 51103 | Grundner Label Generation       | Codeunit       | codeunits/GrundnerLabelGeneration.Codeunit.al |
| 51100 | Grundner Label                  | Report         | reports/GrundnerLabel.Report.al (+ reports/GrundnerLabel.rdlc) |
| 51100 | Grundner User                   | PermissionSet  | permissionsets/GrundnerUser.PermissionSet.al |
| 51101 | Grundner Admin                  | PermissionSet  | permissionsets/GrundnerAdmin.PermissionSet.al |

## Extension fields on standard tables

| Table                     | Field name                  | Type     | Notes |
|---------------------------|-----------------------------|----------|-------|
| Location                  | Grundner Board Warehouse    | Boolean  | marks a board warehouse location |
| Location                  | Grundner Output Place No.   | Integer  | 0..255, AssistEdit → Output Place List |
| Item                      | Grundner Type No.           | Integer  | 1..4095, validated |
| Warehouse Activity Header | Grundner Sent               | Boolean  | locked after sending |
| Warehouse Activity Header | Grundner Sent On            | DateTime | set on send |
| Warehouse Activity Header | Grundner Sent By            | Code[50] | UserId on send |
| Warehouse Activity Line   | Grundner Sequence No.       | Integer  | user-defined pick sequence |

## Key flows

- **Send** (`Grundner Shipment.SendPickOrder`): validate → generate Job No.
  (≤8 alphanumeric) → build CSV (`job-no;type;quantity;output-place;0;0;0;0;;`)
  in order Cover Board → pick lines (sorted by Grundner Sequence No.) → Cover
  Carton → upload `output_commissioning.csv` to `outbound` → create labels →
  write log → set header sent fields. Wrapped in a `[TryFunction]`; on failure the
  status change rolls back and the error is logged (`Status = Error`).
- **Enable rule** (`CanBeSent`): at least one Take line on a board-warehouse
  location, all such items have `Grundner Type No. > 0`, and not yet sent.
- **Azure Blob** (`Grundner Azure Blob`): `HttpClient` PUT to
  `https://{account}.blob.core.windows.net/{container}/{subfolder}/{file}?{SAS}`,
  header `x-ms-blob-type: BlockBlob`, expects HTTP **201**.
- **Labels** (`Grundner Label Generation`): per board a position CSV to `outbound`
  and a BMP (rendered via report 51100) to `outbound/labels`. The RDLC layout
  (`reports/GrundnerLabel.rdlc`) prints a **delivery label**: fixed Dutch text
  `Uitlevering:` + Job No. + ship-to address (name/address/post code+city),
  rotated 90° (RDLC `WritingMode = Rotate270`). The ship-to address is resolved
  from the source Sales Header (`Grundner Shipment.ResolveShipTo`) and stored on
  the Pick Log (`Ship-to Name/Address/Post Code/City`). BMP rendering is guarded
  by a `[TryFunction]`; the layout is preliminary and finalized later with Maiburg.
- **Setup** is a singleton (`GetOrCreate`); Azure credentials + item numbers +
  label position live here.

## Build & symbols

- Build with the AL: package/build. `app.json` must reference a **consistent
  symbol set** — keep only one version series in `.alpackages`
  (currently **28.1** app packages + System platform 28.0). Mixed 28.0/28.1
  packages cause `AL1022` / "target ... not found" cascades.
- `application = 28.1.0.0`, `platform = 28.0.0.0`.
- After a successful build, `translations/Maiburg.g.xlf` is regenerated.

## Translation workflow (nl-NL)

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
- Future Grundner commands: `!F` (delivery report), `<U`/`!u` (cancel), `?m`/`!c`
  (stock query).
