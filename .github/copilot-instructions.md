# Copilot Instructions – Maiburg / Grundner Koppeling

> **Keep this file up to date.** Whenever you add, rename, or remove an object,
> field, or convention, update the relevant section below (especially the
> **Object Overview** table and **Conventions**). Treat this file as the single
> source of truth for how this extension is structured.

> **Keep the functional change document up to date.** Every functional change
> (new feature, changed behaviour, removed feature, new/changed page, action, field
> or rule that a user can notice) must be described in
> [`docs/Functionele-wijzigingen.md`](../docs/Functionele-wijzigingen.md) **as part of
> the same change**: update the relevant chapter and add a line (date, short
> description, chapter) at the top of its **Wijzigingslogboek** table. That document
> is written in **Dutch** and describes behaviour from a user/key-user point of view
> (technical details belong in this file).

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
- Object names are prefixed with **`MBG`**.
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

## Companion extension: Maiburg Customizations (MBC)

The modifications of standard pages/reports that have **nothing to do with the Grundner
flow itself** live in the separate, independent extension `Maiburg Customizations (MBC)`
(repo folder `..\Maiburg.Customizations`, prefix `MBC`, ID range `53100`–`53149`). There is no
dependency in either direction: this extension must never reference MBC objects and vice versa.
It contains the page extensions for Item Journal and Item Reclass. Journal, the
`Item Journal Line` table extension (`Item Description 2`) and the `Get Sales Orders` (698)
event subscriber. All Grundner-specific page extensions (Location Card, Item Card, Warehouse
Pick(s), Whse. Pick Subform, Bin Contents List) stay in this extension.

## Folder structure

```
src/
├── tableext/     Extensions on standard BC tables (Location, Item, Whse. Act. Header/Line, Bin Content)
├── tables/       New tables (Output Place, Pick Log, Pick Log Line, Setup, Stock, Response Log)
├── pageext/      Extensions on standard pages (Location Card, Item Card, Warehouse Pick)
├── pages/        New pages (lists, cards, listpart, sequence screen, stock, response)
├── codeunits/    Business logic (Shipment, Setup Mgt., Azure Blob, Label Generation, Stock Query, Response)
├── reports/      MBG Label report
└── permissionsets/  MBG User / MBG Admin
docs/             Functionele-wijzigingen.md (functional change document, Dutch) + test plan documents
translations/     Maiburg.g.xlf (generated) + Maiburg.nl-NL.xlf (Dutch)
sample-data/      Test master data (master/) + reference output files (outbound/)
                  + reference inbound files (inbound/, preliminary format)
```

## Object Overview (ID range 51100–50149)

| No.   | Object                          | Type           | File |
|-------|---------------------------------|----------------|------|
| 51100 | MBG Output Place                | Table          | tables/MBGOutputPlace.Table.al |
| 51101 | MBG Pick Log                    | Table          | tables/MBGPickLog.Table.al |
| 51102 | MBG Pick Log Line               | Table          | tables/MBGPickLogLine.Table.al |
| 51103 | MBG Setup                       | Table          | tables/MBGSetup.Table.al |
| 51104 | MBG Stock                       | Table          | tables/MBGStock.Table.al |
| 51105 | MBG Response Log                | Table          | tables/MBGResponseLog.Table.al |
| 51100 | MBG Location Ext                | TableExtension | tableext/MBGLocationExt.TableExt.al (extends Location) |
| 51101 | MBG Item Ext                    | TableExtension | tableext/MBGItemExt.TableExt.al |
| 51102 | MBG Whse. Act. Hdr Ext          | TableExtension | tableext/MBGWhseActHdrExt.TableExt.al |
| 51103 | MBG Whse. Act. Line Ext         | TableExtension | tableext/MBGWhseActLineExt.TableExt.al |
| 51105 | MBG Bin Content Ext             | TableExtension | tableext/MBGBinContentExt.TableExt.al (extends "Bin Content") |
| 51100 | MBG Output Place List           | Page (List)    | pages/MBGOutputPlaceList.Page.al |
| 51101 | MBG Job Queue                   | Page (List)    | pages/MBGJobQueue.Page.al |
| 51102 | MBG Order Detail                | Page (Card)    | pages/MBGOrderDetail.Page.al |
| 51103 | MBG Setup List                  | Page (List)    | pages/MBGSetupList.Page.al |
| 51104 | MBG Order Details               | Page (List)    | pages/MBGOrderDetails.Page.al |
| 51105 | MBG Order Lines Sub             | Page (ListPart)| pages/MBGOrderLinesSub.Page.al |
| 51106 | MBG Stock List                  | Page (List)    | pages/MBGStockList.Page.al |
| 51107 | MBG Receipt Lookup              | Page (Card)    | pages/MBGReceiptLookup.Page.al (enter a Vendor Shipment No. + Enter → opens the matching Warehouse Receipt (5768); several matches open the Warehouse Receipts list (7332) filtered; none → message; action to Warehouse Receipts) |
| 51108 | MBG Response List                | Page (List)    | pages/MBGResponseList.Page.al |
| 51100 | MBG Location Card Ext           | PageExtension  | pageext/MBGLocationCardExt.PageExt.al (extends "Location Card") |
| 51101 | MBG Item Card Ext               | PageExtension  | pageext/MBGItemCardExt.PageExt.al |
| 51102 | MBG Whse. Pick Ext              | PageExtension  | pageext/MBGWhsePickExt.PageExt.al |
| 51103 | MBG Whse. Pick Subf. Ext        | PageExtension  | pageext/MBGWhsePickSubfExt.PageExt.al (extends "Whse. Pick Subform") |
| 51104 | MBG Warehouse Picks Ext         | PageExtension  | pageext/MBGWarehousePicksExt.PageExt.al (extends "Warehouse Picks") |
| 51100 | MBG Shipment                    | Codeunit       | codeunits/MBGShipment.Codeunit.al |
| 51101 | MBG Setup Mgt.                  | Codeunit       | codeunits/MBGSetupMgt.Codeunit.al |
| 51102 | MBG Azure Blob                  | Codeunit       | codeunits/MBGAzureBlob.Codeunit.al |
| 51103 | MBG Label Generation            | Codeunit       | codeunits/MBGLabelGeneration.Codeunit.al |
| 51104 | MBG Stock Query                 | Codeunit       | codeunits/MBGStockQuery.Codeunit.al |
| 51105 | MBG Response                    | Codeunit       | codeunits/MBGResponse.Codeunit.al |
| 51106 | MBG Queue Processor             | Codeunit       | codeunits/MBGQueueProcessor.Codeunit.al |
| 51100 | MBG Label                       | Report         | reports/MBGLabel.Report.al (+ reports/MBGLabel.rdl) |
| 51101 | MBG Clear Test Data             | Report         | reports/MBGClearTestData.Report.al |
| 51100 | MBG User                        | PermissionSet  | permissionsets/MBGUser.PermissionSet.al |
| 51101 | MBG Admin                       | PermissionSet  | permissionsets/MBGAdmin.PermissionSet.al |

> **File naming:** every file name matches its object name with spaces/punctuation
> removed (e.g. `MBG Order Details` → `MBGOrderDetails.Page.al`). Keep
> this in sync whenever an object is renamed.

## Extension fields on standard tables

| Table                     | Field name                  | Type     | Notes |
|---------------------------|-----------------------------|----------|-------|
| Item                      | Grundner Type No.           | Integer  | 1..4095, validated |
| Item                      | Grundner Minimum Stock      | Integer  | minimum stock level for the board warehouse; shown on Item Card ("Plate Warehouse" tab); used by `MBG Stock Query.FillBCStock` instead of `Item."Reorder Point"` |
| Warehouse Activity Header | Grundner Sent               | Boolean  | locked after queueing/sending |
| Warehouse Activity Header | Grundner Sent On            | DateTime | set on queueing |
| Warehouse Activity Header | Grundner Sent By            | Code[50] | UserId on queueing |
| Warehouse Activity Header | Grundner Board Warehouse    | Boolean  | FlowField, `Exist` on lines with the flag set |
| Warehouse Activity Line   | Sequence No.                | Integer  | user-defined pick sequence |
| Warehouse Activity Line   | Board Warehouse             | Boolean  | true if Location Code + Bin Code is a MBG Setup |
| Warehouse Activity Line   | Split No.                   | Integer  | 0 = main order; >0 groups Take lines into a separately sendable sub-order |
| Item Journal Line         | — | — | The `Item Description 2` FlowField is no longer part of this extension (moved to `Maiburg Customizations (MBC)`, tableextension 53107, field 53100) |

MBG Pick Log itself also has field `Queue Priority` (Integer) — see **MBG
Pick Log status** below — and field `Sales Order No.` (Code[20]), resolved in
`ResolveShipTo` from the source Sales Header's `No.` and printed as "Levering: <no.>"
on the MBG Label (see **Labels** below).

Location itself has no Grundner-specific fields anymore — its last field
(`Grundner Output Place Code`) moved to MBG Setup. `tableext/MBGLocationExt.TableExt.al`
and `pageext/MBGLocationCardExt.PageExt.al` remain as empty stub extensions (objects
51100) and can be removed entirely once confirmed unused.

**Board Warehouse flag**: the Warehouse Activity Line field `Board Warehouse`
is recalculated (via `MBG Setup Mgt.IsBoardWarehouseLocation`) whenever the line's
`Location Code` or `Bin Code` is validated (table extension field `modify` triggers), and on
insert (`OnBeforeInsertEvent` subscriber), so it also works for lines created by the standard
pick creation process. The same subscriber also clears `Qty. to Handle`/`Qty. to Handle (Base)`
to 0 on insert for board warehouse Take lines (identified by `Location Code`/`Bin Code`) **and**
their matching Place lines — the Place line's own bin is the destination, not the board
warehouse, so it's identified instead by `Action Type = Place` combined with
`MBG Setup Mgt.IsBoardWarehouseItem` (true if the line's item has a `Grundner Type No.`) —
since both lines are only handled once the Grundner response confirms delivery (see
**Response** below), and are reset back to 0 again after the pick is registered (see
**Completed** in **MBG Pick Log status** below). The Warehouse Activity Header exposes the
board warehouse indicator as a FlowField (`Exist` over lines with the flag set), so both are
filterable. Both fields are shown on the Warehouse Pick header/subform pages, the Warehouse
Picks list, and the Whse. Pick Subform.

**MBG Setup** (table 51103) is keyed by a composite primary key
`Location Code` (Code[10], "Opslaglocatie", TableRelation → Location) +
`Bin Code` (Code[10], "Bin Code", TableRelation → Bin filtered on the setup's
`Location Code`), so there can be one setup per bin/storage location. A
location/bin combination is considered a Grundner board warehouse **if and
only if** a MBG Setup record exists for that exact `Location Code` +
`Bin Code` pair — there is no separate flag on Location anymore.
`MBG Setup Mgt.` exposes `IsBoardWarehouseLocation(LocationCode; BinCode)`
(true only if both match a MBG Setup record), `GetBoardWarehouseLocationFilter()`
(an OR-filter of all distinct board warehouse location codes), and
`GetOutputPlaceCode(LocationCode)` (looks up the MBG Setup for that
location and returns its `Default Output Place Code`, or blank if none is
configured) so callers never need to inspect Location directly. Extra field
`Stock Query Active` (Boolean) — true while a stock query is awaiting a
response. `GetOrCreate` returns the first record (creating a blank-key
default if none). `GetSetup` has two overloads: a location-aware
`GetSetup(var MBGSetup; LocationCode: Code[10])` that first looks for a
setup with a matching `Location Code` and falls back to the first configured
setup if none matches (so single-location installs keep working), and a
parameterless `GetSetup(var MBGSetup)` (delegates with a blank location)
for flows that are not tied to one location (stock query, response poller,
connection test).

## Key flows

- **MBG Pick Log status**: `Created,Sent,Processed,Completed,Error`.
  - `Created` — the initial status written when an order/sub-order is added to the queue
    (`MBG Shipment.QueuePickOrder`/`WriteLogHeader`), and also the status a `Resend`
    puts an entry back into (see **Resend** below). Only `Created` entries are eligible to be
    picked up by the Queue Processor.
  - `Sent` — set once the Queue Processor (or the "Send now" action) has actually uploaded the
    CSV/labels for the entry.
  - `Processed` — set by `MBG Response.UpdateOrderStatus` once the Grundner response for
    that job reports `finished = 1` (the board warehouse has physically finished the order).
  - `Completed` — set once the related BC warehouse pick is registered/posted, via the
    `OnAfterRegisterWhseActivity` event subscriber (`MBG Shipment`, subscribes to
    `Codeunit::"Whse.-Activity-Register"`); all `Sent`/`Processed` entries for that Pick No. are
    moved to `Completed`, and their new `Registered Pick No.` field is filled in with the
    resulting `Registered Whse. Activity Hdr."No."` (looked up via its `Whse. Activity No.` =
    the original Pick No., taking the highest/most recent one — registered pick numbers come
    from their own No. Series). The same subscriber also resets `Qty. to Handle`/`Qty. to Handle
    (Base)` back to 0 on any remaining board warehouse Take lines and their matching Place
    lines of that pick (`MBG Shipment.ResetBoardWarehouseQtyToHandle`), so quantities left
    open by a partial registration aren't mistaken for new deliveries the next time the
    Grundner response is processed.
  - `Error` — set on a queueing or sending failure (with the error message stored on the entry).

  The entry also stores `Location Code` (the resolved board warehouse storage location) so the
  Queue Processor and Azure Blob calls never need to re-derive it from the (possibly
  since-changed) warehouse activity lines, and `Queue Priority` (Integer) — the position of the
  entry in the send queue; a lower value is sent earlier. New entries get
  `MBG Shipment.GetNextQueuePriority()` (current max + 10000), so normal FIFO ordering is
  preserved but there is room to move an entry ahead of others.
- **MBG Job Queue default filter**: page `MBG Job Queue` (51101) has a default
  `SourceTableView` filter excluding `Status = Processed`, so entries already handled by the
  board warehouse (awaiting only pick registration) don't clutter the queue view; users can
  remove the filter to see them again.
- **Manual queue reordering (rush orders)**: on page `MBG Job Queue` (51101), the
  `Move up`/`Move down` actions swap `Queue Priority` between the selected entry and the
  adjacent `Created`-status entry, letting a rush order be pushed ahead of others still waiting
  to be sent. The page is sorted on `Queue Priority` (`SourceTableView = sorting("Queue Priority")`).
  Only entries with `Status = Created` are still queued/reorderable; `Sent`/`Processed`/
  `Completed`/`Error` entries have already left the queue.
- **Resend (test action)**: `MBG Shipment.ResendOrder` resets an entry back to
  `Status = Created`, clears `Error Message`, and reassigns `Queue Priority` (via
  `GetNextQueuePriority`) so it is re-offered to the board warehouse by the Queue Processor.
  Exposed as the `Resend (test)` action on both `MBG Job Queue` and `MBG Order Detail`
  (enabled once `Status <> Created`, behind a confirmation dialog) — intended for testing, e.g.
  re-sending an order after fixing an `Error`.
- **Locking manual pick edits** (`MBG Shipment.IsSplitLocked`): once a split's Pick Log
  status is `Sent`, `Processed`, or `Completed`, its pick lines may no longer be changed by hand.
  Pageextension 51103 (`MBG Whse. Pick Subf. Ext`, extends "Whse. Pick Subform") checks
  `IsSplitLocked(Rec."No.", Rec."Split No.")` in `OnAfterGetRecord` and makes
  `Location Code`, `Bin Code`, `Quantity`, and `Qty. to Handle` non-editable for locked lines —
  the order and its pick can only still be changed manually while it is `Created` (not yet sent)
  or `Error`.
- **Queue** (`MBG Shipment.QueuePickOrder`): validate (`CanBeSent`) → resolve the order's
  (or sub-order's) board warehouse storage location (`GetBoardWarehouseLocationCode`, first
  Take line on a board-warehouse location within that split) → resolve the applicable
  `MBG Setup` for that location → generate Job No. (`MBG Shipment.GenerateJobNo`,
  `Codeunit "No. Series".GetNextNo` on the setup's `No. Series` field — not derived from the
  pick order or split number, so sub-orders no longer need to share a common job number
  prefix) → write the `MBG Pick Log` header (`Status = Created`, with
  `Location Code`, `Split No.` and a new `Queue Priority`) and its lines (Cover Board → pick lines,
  sorted by Sequence No., within that split → Cover Carton) → set the
  header's sent fields (only for the main order, `SplitNo = 0`, to lock it against
  re-queueing). No CSV or labels are generated yet — the physical board warehouse can only
  process one order at a time, so that only happens when the queue is actually processed (see
  **Queue Processor** below). Wrapped in a `[TryFunction]`; on failure the status change rolls
  back and the error is logged on the same entry (`Status = Error`, with `Split No.`).
- **Queue Processor** (`MBG Queue Processor`, codeunit 51106): `ProcessQueue` (also
  `OnRun`, for a job queue) loops through every `MBG Pick Log` entry with `Status = Created`,
  sorted by `Queue Priority`, and calls `SendQueuedOrder` for each. `SendQueuedOrder` first checks
  `MBG Azure Blob.FileExists('output_commissioning.csv', 'outbound', ...)` for the entry's
  `Location Code` — while a file is still pending there the physical board warehouse has not
  picked up the previous order, so the entry is left `Created` and skipped (any later entry for a
  different location is still tried). Once clear, the CSV is rebuilt from the entry's
  `MBG Pick Log Line` records (`MBG Shipment.BuildCsvFromLog`, using the same
  `job-no;type;quantity;output-place;0;0;0;0;;` format), uploaded, labels are created, and the
  entry is set to `Status = Sent` with the actual send date/time. On failure the entry is set to
  `Status = Error` with the error message. `SendQueuedOrder` is also called directly (for a
  single entry) by the "Send now" action on pages `MBG Job Queue` (51101) and
  `MBG Order Detail` (51102), which first check `IsOutboundBusy` to show a friendlier
  message when blocked.
- **Split orders (sub-orders)**: on `MBG Pick Details`, one or more
  selected Take lines can be moved to a new sub-order via the `Split order`
  action (`MBG Shipment.GetNextSplitNo` picks the next free
  Split No.), moved back to the main order via `Remove from sub-order`, and
  queued independently via `Queue sub-order` (`MBG Shipment.QueuePickOrder`
  with a non-zero `SplitNo`) — each sub-order gets its own Job No., `MBG Pick Log`
  entry (`Split No.` field) and later its own CSV upload and labels once the queue processes
  it, and can only be moved/renumbered/queued while it has not already been queued or sent
  (`MBG Shipment.IsSplitSent`). The main order (`SplitNo = 0`) is
  unaffected as long as it still has lines and keeps using the header's
  `Grundner Sent`/`Sent On`/`Sent By` fields exactly as before; splitting is
  fully optional and backward compatible with unsplit orders. The `Queue order for board
  warehouse` action on the Warehouse Pick page (`MBGWhsePickExt.PageExt.al`) calls
  `MBG Shipment.QueueAllSplits` instead of `QueuePickOrder` directly, so it queues the
  main order **and every sendable sub-order** in one click (iterating all distinct
  `Split No.` values on the header's board-warehouse Take lines) and reports a summary of
  all job numbers queued.
- **Enable rule** (`CanBeSent`): at least one Take line on a board-warehouse
  location within the given split (per `MBG Setup Mgt.IsBoardWarehouseLocation`),
  all such items have `Grundner Type No. > 0`, and that split has not yet been queued or sent
  (`IsSplitSent` treats any non-`Error` status as already queued/sent).
- **Splitting an already-queued line into a new order**: `MBG Pick Log Line` has an
  editable field `Qty to Split` (Integer) — only enterable on `Pick Line` rows (validated:
  must be Line Type = Pick Line and between 0 and the line's `Quantity`). On the
  `MBG Order Lines Sub` listpart (embedded in `MBG Order Detail`, page 51102) this
  field is shown as an inline, directly editable repeater column for every line; the user fills
  it in for as many pick lines as needed and then clicks the `Create split order` button, which
  calls `MBG Shipment.SplitLogLinesToNewOrder(LogEntryNo)` — no popup dialogs are involved.
  The procedure filters the entry's lines to `Line Type = Pick Line` and `Qty to Split > 0`
  (`Error(NoQtyToSplitErr)` if none are set) and moves each matching quantity to **a single new
  order**: the new `MBG Pick Log` entry (new `Job No.` via `GenerateJobNo`, `Status =
  Created`, a new `Queue Priority`) and its Cover Board/Cover Carton lines are only created once,
  on the first line actually split; every further matching line just adds another pick line to
  that same new entry. This only works while the entry's `Status` is still `Created` (not yet
  sent to the board warehouse, `CannotSplitStatusErr` otherwise); splitting away the full
  quantity of every remaining pick line in the original entry is blocked (it must keep at least
  one pick line, `CannotSplitLastLineErr`). Cover Board/Cover Carton lines themselves can never
  be split off, but are always added to the new order. If a line's full quantity is split off,
  that line is deleted and the original entry's remaining lines are renumbered/`Element
  ID`-regenerated (`RenumberLogLines`); otherwise its `Quantity` is reduced and its `Qty to
  Split` reset to 0. Unlike the pre-queueing "Split orders (sub-orders)" flow above (which
  operates on Warehouse Activity Lines via `Split No.` before queueing), this operates directly
  on an already-queued `MBG Pick Log`/`MBG Pick Log Line` entry, letting part or all of
  one or more lines be pulled out and sent as a single new job after the order has already been
  queued.
- **Azure Blob** (`MBG Azure Blob`): `HttpClient` to
  `https://{account}.blob.core.windows.net/{container}/{subfolder}/{file}?{SAS}`.
  Every procedure (`UploadFile`, `UploadBinaryFile`, `TryDownloadFile`,
  `DeleteFile`, `FileExists`) takes a `LocationCode: Code[10]` parameter that is passed to
  `GetSetup` to resolve the right storage account/container/SAS token; pass a
  blank code when the flow is not tied to a single board warehouse location.
  `UploadFile`/`UploadBinaryFile` do a PUT with header `x-ms-blob-type: BlockBlob`,
  expecting HTTP **201**. `TryDownloadFile` does a GET (200 → content, 404 → false),
  `DeleteFile` does a DELETE (202/404 = success). `FileExists` is a thin wrapper over
  `TryDownloadFile` that discards the content, used by the Queue Processor's guard.
  Downloads read from `inbound`.
- **Stock query** (`MBG Stock Query`, §1.14, `?m`→`!c`): `QueryStock` uploads an
  empty `stock_request.csv` to `inbound` and sets `Stock Query Active`.
  `RetrieveResponse` (also `OnRun`, for a job queue) loops through **all**
  `MBG Setup` records and tries to download `stock_request.csv` from `inbound` for
  each; rebuilds the `MBG Stock` table (one row per type per
  Location Code + Bin Code, tagged accordingly), fills `BC Stock` by summing
  `Warehouse Entry."Qty. (Base)"` for that exact Location Code + Bin Code,
  computes `Variance`, then deletes the inbound file for that setup. Surfaced
  on page `MBG Stock List`.
- **Response** (`MBG Response`, §2.2, `!F`): `PollResponse` (also `OnRun`, for a
  job queue) loops through **all** `MBG Setup` records (each may point to a
  different Azure Storage account/container) and tries to download
  `Report_Commissioning.csv` from `inbound` for each; when found it writes one
  `MBG Response Log` row per delivered board, compares delivered vs. expected
  quantity (`Status = Variance` on mismatch), sets the related Pick Log to
  `Processed` when `finished = 1`, increases `Qty. to Handle` on both the matching source
  Take line and its matching Place line (`Item No.` resolved from the reported Grundner type
  number, same pick/split) by the delivered quantity — capped at each line's own
  `Qty. Outstanding` so it can never exceed what is still outstanding — then deletes the inbound
  file for that setup. Together with the `Qty. to Handle` clearing on insert (see **Board
  Warehouse flag** above), this means board warehouse lines only show as handled once (and to
  the extent) the board warehouse has actually confirmed delivery.
- **Test mode (dummy response)**: `MBG Setup` field `Test` (Boolean). When set, `MBG Queue
  Processor.DoSendQueuedOrder` calls `MBG Response.CreateDummyResponseFile` right after a
  pick log entry is marked `Sent`, which uploads a fabricated `Report_Commissioning.csv` (one
  line per log line, delivered in full, only the last line flagged `finished = 1`) to the
  `inbound` folder for that entry's location — the same folder `PollResponse` downloads the
  real response from — so the full send/response/register round trip can be exercised without
  the physical Grundner machine. No dummy file is created when `Test` is not set.
- **Labels** (`MBG Label Generation`): per board a position CSV to `outbound`
  and a BMP (rendered via report 51100) to `outbound/labels`. The RDL layout
  (`reports/MBGLabel.rdl`) prints a **delivery label**, rotated 90° (`WritingMode
  = Rotate270` on every textbox/line so the bitmap reads correctly once physically
  rotated), divided by two lines into three areas:
  - top: ship-to name / address / post code+city (from the Pick Log, resolved from the
    source Sales Header via `MBG Shipment.ResolveShipTo`);
  - bottom-left: fixed text `Afzender:` + `Maiburg Verkoop`, then the company's own
    address/post code+city (from the `Company Information` table);
  - bottom-right: fixed text `Verzenddetails:`, then `Levering: <Sales Order No.>`
    (the Pick Log's `Sales Order No.`, itself resolved from the source Sales Header's
    `No.` in `ResolveShipTo`) and `Pak nr: <Sequence No.>` (the board's sequence number
    within the order).
  BMP rendering is guarded by a `[TryFunction]`; the layout is preliminary and
  finalized later with Maiburg.
- **Clear test data** (`MBG Clear Test Data`, report 51101, `MBG Admin`
  permission set only): a `ProcessingOnly` report that, after a confirmation
  dialog, deletes all rows from `MBG Pick Log`, `MBG Pick Log Line`,
  `MBG Response Log` and `MBG Stock`. `MBG Setup` and
  `MBG Output Place` are **not** affected (both hold configuration/master
  data). Intended for clearing test/demo data.
- **Setup** is keyed by `Location Code` + `Bin Code` (one setup per bin /
  storage location); Azure credentials + item numbers + label position live here.
  Field `No. Series` (mandatory, `TableRelation = "No. Series"`) supplies the Grundner job
  numbers for that setup; `OnValidate` rejects a No. Series that has `"Manual Nos." = true`
  (job numbers must be fully automatic), and `MBG Setup Mgt.GetSetup` calls
  `TestField("No. Series")` so queueing an order fails fast if it is not configured.
  A location/bin combination's board-warehouse status is derived purely from the
  existence of a matching MBG Setup record (`IsBoardWarehouseLocation(LocationCode; BinCode)`)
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

- RDLC label layout (`reports/MBGLabel.rdl`) — a preliminary delivery-label
  layout exists; exact fields, sizing, rotation direction and barcode finalized
  later with Maiburg Hout B.V. Fixed Dutch text on the physical label (e.g.
  `Afzender:`, `Verzenddetails:`) lives in the RDL, not in AL/XLF.
- Final object ID range and Azure Storage provisioning — confirm with GAC
  Business Solutions before production.
- Stock query (`?m`/`!c`) and response (`!F`) run on demand from their pages;
  schedule `MBG Stock Query` / `MBG Response` (`OnRun`) as job queue
  entries for unattended polling.
- Future Grundner commands: `<U`/`!u` (cancel order).
