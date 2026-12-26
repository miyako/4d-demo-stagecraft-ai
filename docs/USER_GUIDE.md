# User guide

The season is a demonstration. "Today" is the working date, **10 February 2027**, whatever the real date. You can move it in Settings.

## The window

The bar at the top changes the page (⌘1–⌘9). Below it is the **tour strip**: one line per tour, one block per week. Pale is over, solid is confirmed, dashed is a pencil, the vertical line is today. Click a block and every page shows that week. *Earlier* and *later* move the strip.

The band at the bottom gives a hint, or the walkthrough.

## Pages

**Call board (⌘1).** Five cue lights for the selected week. Click one to go to the page that can change it. In the middle, one day by the hour. On the right, everything that needs a decision, most urgent first; double-click or *Go there*. Confirm, mark played or cancel the week here. Cancelling gives back rooms and hired kit and reverses their cost.

![Call board](screenshots/02-next-week-not-ready.png)

**Route (⌘2).** Month calendar, map and truck movements. Click a block or a stop to select it. Choose a driver and press *Give the wheel*. Only people with an HGV licence are accepted.

![Route](screenshots/05-route.png)

**Company (⌘3).** People against days for four weeks. Green is called, with a 2 when there are two shows; the accent colour is covering for somebody; red is away. *Report absence…* shows who will take over before you save. *Engage a relief…* fills calls nobody can cover.

![Company](screenshots/06-company-cover.png)

**Load (⌘4).** The packing list. Double-click a line to tick it. *Look in stock again* after another tour returns its kit, *Hire the missing* for the rest. The truck accepts a complete list within its payload and volume. Until the day of the get-in it can be unloaded again.

![Load](screenshots/07-load.png)

**Venues (⌘5).** Tick up to three to compare them at one scale, with takings, distance and holidays. *Pencil the ticked venue…* needs exactly one tick. *Look up* finds beds near the stage door; *Book…* records rooms (it does not contact the hotel).

![Venues](screenshots/03-venue-comparison.png)

**Money (⌘6).** Edit sold, comps and takings in the list. *Issue settlement* freezes a statement and its document. If something changes later, issue again with a reason: the correction is the next version and the old one stays. Click a budget bar to see its costs. *Reverse this cost* cancels one with an opposite entry.

![Money](screenshots/08-money-corrected.png)

**Documents (⌘7).** Choose a kind and issue it for the selected booking. Preview the pages, *Save as PDF*, or check that the stored document is still the one that was issued.

| Document | Number | Contents |
|---|---|---|
| Tour book | TB | Cover, route and map, one page per week, company list |
| Venue settlement | ST | Returns, calculation, chart, signatures |
| Packing list | PK | Truck, departments with subtotals, tick boxes |
| Daily call sheet | CS | Running order and calls per performance |
| Venue comparison | VC | Stages to scale, terms, reasons |

![Documents](screenshots/09-tour-book.png)

**Find (⌘8).** Words, kind, state, dates and seats together. Chips narrow the result. Keep a search under a name, or export the list as CSV. Double-click a record to open it where it belongs, or press *Edit…*. *Find anything* in the bar searches from every page.

![Find](screenshots/10-find.png)

**Settings (⌘9).** Theme, light or dark, accent, row height, first page, working date, public services and their log, and the rebuild of the demonstration season.

![Settings](screenshots/11-settings.png)

## Create and edit records

| Record | Create | Edit |
|---|---|---|
| Production | Route ▸ *New show…* | Route ▸ *Edit show…* |
| Venue | Venues ▸ *New venue…* | Venues ▸ *Edit this venue…* |
| Person | Company ▸ *New person…* | Company ▸ *Edit person…* |
| Stock | Load ▸ *New item…* | Load ▸ *Edit item…* |
| Any of them | Find ▸ *New record…* | Find ▸ *Edit…* |

Leave the code empty to get one. It cannot be changed later.

**Production.** The show, what it needs from a stage, its parts and posts, who can play them (the principal first, then the understudies), its kit list and its budget.

![Production](screenshots/36-blackout-edit-production.png)

**Venue.** The house and its stage, drawn to scale against a show of your choice. *Look up* finds the position from the address; driving times need it.

![Venue](screenshots/37-matinee-edit-venue.png)

**Person.** Contact, driving licence and contracts. Without a contract nobody is called. Parts are given in the production's screen. For a raise, add a contract from a later day: played weeks keep their wages.

**Stock.** Pieces owned and in repair, weight, space and hire price. On the right, the shows that carry the item and the lists it is on.

**A new show, from start to first night:** create the people, the stock and the production; add each person's contract for the show; choose the show on the Venues page, tick a venue and pencil it; confirm on the Call board.

### When a change touches confirmed bookings

Nothing is saved at first. The box at the bottom lists what would happen, for example calls recast, new gaps in the cast or pieces short. *Save with these effects* goes ahead; *Close* leaves everything as it was.

![Effects](screenshots/32-edit-stock-effects.png)

Settled weeks, issued documents and loaded trucks do not change.

### When somebody else was faster

If the record changed after you opened it, nothing is saved. *Open the current version* shows it; make your change again.

### Delete or retire

*Delete…* asks for a second click and works only for a record nothing refers to. Otherwise the reason is shown. *Retire* keeps the record and its history but no longer offers it. A record still needed by a coming booking cannot be retired. Retired records are found with Find ▸ State ▸ *retired*, and can be brought back there with *Edit…*.

## Start again

Settings ▸ *Rebuild the demonstration season…* deletes **all records** in the data file and builds the season again. You must type REBUILD. Preferences and saved PDFs stay.

PDFs and CSV files are saved in `Documents/Stagecraft`.
