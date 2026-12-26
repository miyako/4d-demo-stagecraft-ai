# Design rationale

## Two concepts

### A. The office: modules in a sidebar

```text
┌──────────┬──────────────────────────────────────────┐
│ Bookings │  Bookings                     [+ New]    │
│ Venues   │  ┌────────────────────────────────────┐  │
│ People   │  │ No.   Show    Venue   Dates  State │  │
│ Stock    │  │ …                                  │  │
│ Trucks   │  └────────────────────────────────────┘  │
│ Finance  │  Detail of the selected row, with tabs   │
│ Reports  │  General │ Cast │ Kit │ Travel │ Money   │
└──────────┴──────────────────────────────────────────┘
```

One module per table, a list on top, a form underneath. Familiar and quick to build. But it describes the database, not the tour. To learn whether Hexham is ready you open five modules and remember which row was selected in each.

### B. The tour strip: one route, nine points of view (chosen)

```text
┌─────────────────────────────────────────────────────┐
│ Stagecraft  Call board  Route  Company  Load  …     │
├─────────────────────────────────────────────────────┤
│ Salt Road    ▓Perth▓ ▓Durham▓ ▓Hexham▓ ┆Galway┆     │  always there
│ Midwinter      ▓Lewes▓ ▓Canterbury▓ ▓Shrewsbury▓    │
├──────────────────┬───────────────┬──────────────────┤
│ this week: ready?│ today, by hour│ needs a decision │  one page
└──────────────────┴───────────────┴──────────────────┘
```

The route stays on top of every page. Click a week and every page is about that week: its cast, truck, stage and money.

### Why B

People in a touring company think in weeks and towns. The strip gives them that as the only navigation they must learn, and it shows the condition of the season at the same time: pale is over, solid is confirmed, dashed is a pencil. The subject never gets lost when the point of view changes. The price is about 100 pixels of height and a limit of four simultaneous tours (the lines get thinner from the third).

## Recurring ideas

- **Cue lights.** Backstage, a red light means stand by and a green one means go. Five of them answer "is this week ready?" Each opens the page that can change it. Here red means something is missing, amber nearly there and green ready, with words under each lamp.
- **Drawn to scale.** Three stages at one scale, with the set as a dashed box, answer "does it fit?" faster than a table. The table is still there.
- **The truck** is drawn with the volume each department takes.
- **The settlement** is a waterfall from takings to the amount due, in the order of the contract.
- **Refusals say why.** Lewes is refused with "the show needs 10.0 m, the venue has 9.0 m".

- **Consequences before saving.** An edit that touches confirmed weeks names each week and what happens to it, and the button then says *Save with these effects*. The editing window opens from the page where the record is used, so there is no separate module of master data.

## Appearance

Three theme families, each light and dark: *Velvet* (House lights, Blackout), *Harbour* (Matinee, Night boat) and *Ghostlight* (Rehearsal room, Ghostlight). They follow the system or are fixed. There are four accents, two row heights and a choice of first page. Georgia is used for titles, the system face for everything else. The automated checks require a contrast of 4.5:1 for the ten main text and background pairs in all six themes. Colour is never the only sign of a state.

Printed documents ignore the theme.

## Keyboard

⌘1 to ⌘9 change pages, Tab moves through fields, Return confirms and Escape leaves a dialog. The drawings need a pointer; the board's list, the venue list, the search and the lists on each page reach most of the same records.
