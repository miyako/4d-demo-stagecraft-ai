# Architecture

A single-user native 4D 21.3 project. No web server, REST, SQL server, plug-ins, components, 4D Write Pro, 4D View Pro or other licensed parts, and no JavaScript.

```mermaid
flowchart TB
  F[Native forms: Main, Ask, Edit] --> C[MainController, 9 page classes, EditDialog + 4 editors]
  C --> S[Domain services]
  C --> V[Scenic: SVG drawings]
  C --> T[Theme, Prefs]
  S --> D[Db: transactions, checked saves, numbers, audit]
  S --> R[DocumentService → PdfRenderer → Doc_* print forms]
  S --> A[HolidayAPI, WeatherAPI, PlaceAPI → Http]
  D --> O[(ORDA)]
  A --> D
  X[TestSuite, Evidence, Tour, SeedData] --> C
  X --> S
```

| Layer | Classes | Rule |
|---|---|---|
| Forms | `Main` (nine pages), `Ask`, `Edit` (four pages), 28 `Doc_*` print forms | Object methods are one call into a class |
| Pages | `BoardPage`, `RoutePage`, `CompanyPage`, `LoadPage`, `VenuesPage`, `MoneyPage`, `DocumentsPage`, `FindPage`, `SettingsPage` | Collect input, call a service, show the result |
| Editors | `EditDialog`, `ProductionEditor`, `VenueEditor`, `PersonEditor`, `StockEditor` | Fill the form from a draft and gather it again; no rules |
| Register | `RecordService`, `ProductionRecord`, `VenueRecord`, `PersonRecord`, `StockRecord`, `ImpactService` | Validation, saving, retiring and deleting; no form access |
| Services | `BookingService`, `CompanyService`, `PackingService`, `LogisticsService`, `VenueService`, `SettlementService`, `DayService`, `DocumentService`, `SearchService` | All business rules; no form access |
| Persistence | `Db`, entity classes | `atomic()` is the only place with transactions |
| Outside | `Http`, three API classes | Each request writes an `ApiLog` row |
| Drawing | `Scenic`, `Theme` | Screen colours come from `Theme`; print uses fixed ink colours |

## Decisions

**One result shape.** Services return `{success, message, …}`. A rule violation is a sentence for the user. An unexpected error keeps its call chain in `trace` and is reported, not swallowed.

**`Db.atomic(owner; function; arguments)`** starts the transaction, runs the work, validates, or cancels on any throw. `Db.save()` throws when 4D refuses a save, so a half-written unit of work cannot be validated.

**Editors work on drafts.** `RecordService.open()` returns a plain object with the record, its related rows and a fingerprint of all their stamps. The form edits the draft; the database is not touched until `save()`, which compares the fingerprint first. A change to a related row, such as a contract, therefore counts as a conflict too.

**Effects are measured, not predicted.** A save takes a picture of the confirmed bookings, makes the change with the real casting and packing services, takes a second picture and compares. If they differ and the user has not agreed to exactly these effects, the transaction is rolled back and the effects are shown.

**The seed is a replay.** `SeedData` does not insert finished rows. It moves the working date through the season and calls the same services as the buttons. Seeded data therefore obeys the application's rules, and seeding tests the services.

**Documents are data.** An issued document stores its content blocks and a checksum. The renderer reads only the snapshot. A reprint in a year shows what was issued.

**Forms are generated.** `Scripts/build_forms.py` and `Scripts/build_print_forms.py` write the `.4DForm` files from one column plan, so screen, print and code agree. The forms remain ordinary 4D forms and open in the form editor. A change made in the editor is lost if the script is run again.

**Drawings are SVG pictures**, made in 4D code. Clicks are resolved with `SVG Find element ID by coordinates`. 4D ignores fully transparent shapes there, so click targets have 1% opacity.

**Preferences** are a JSON file in the user's folder (`Stagecraft/preferences.json`), never in the data file.

## Entry points

`On Startup` seeds an empty data file and opens the window. A data file that contains anything is left alone. `Test_Run`, `Seed_Run` and `Build_Compile` are called by the scripts.
