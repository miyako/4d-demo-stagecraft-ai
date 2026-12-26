# Stagecraft

Production management for a touring theatre company, as a native 4D 21.3 desktop application: route, venues, cast, crew, packing lists, trucks, rooms, settlements and the tour book.

**Site:** <https://miyako.github.io/4d-demo-stagecraft-ai/> · **Brochure:** [PDF](site/public/Stagecraft-brochure.pdf) · Brief: [BRIEF.md](BRIEF.md) · Assignment: [INSTRUCTIONS.md](INSTRUCTIONS.md)

![Call board](docs/screenshots/02-next-week-not-ready.png)

## Features

- **Tour strip.** The route of every production stays on top. Click a week and all nine pages are about it.
- **Call board.** Five cue lights say whether a week is ready, with the day by the hour and a list of open decisions.
- **Route.** Calendar, map, truck movements with driving time and rest.
- **Company.** Availability matrix; an absence recasts every affected performance with understudies.
- **Load.** Packing lists from shared stock, hire of what is missing, trucks with payload and volume.
- **Venues.** Up to three stages drawn at one scale against the set, with takings, distance and holidays.
- **Money.** Box office returns, settlement by contract, corrected versions, budget.
- **Documents.** Tour book, venue settlement, packing list, call sheet and venue comparison as numbered, versioned PDFs.
- **Find.** Combined criteria, chips, kept searches, CSV export.
- **Editing.** Create and change productions, venues, people and stock. A change that touches confirmed weeks lists its effects before it is saved; settled weeks and issued papers stay as they are.
- Three theme families in light and dark, and an eight-step walkthrough on real records.
- Nager.Date, Open-Meteo and OpenStreetMap, cached and logged. No plug-ins, no web server, no keys.

| | |
|---|---|
| ![Venues](docs/screenshots/03-venue-comparison.png) | ![Company](docs/screenshots/06-company-cover.png) |
| ![Load](docs/screenshots/07-load.png) | ![Money](docs/screenshots/08-money-corrected.png) |
| ![Editing a production](docs/screenshots/27-edit-production.png) | ![Effects of an edit](docs/screenshots/32-edit-stock-effects.png) |
| ![Route](docs/screenshots/15-matinee-route.png) | ![Blackout](docs/screenshots/13-blackout-venues.png) |

## Install and launch

You need 4D 21.3 or later on macOS.

```bash
git clone https://github.com/miyako/4d-demo-stagecraft-ai.git
```

1. Open `Project/Stagecraft.4DProject`.
2. Create a new data file when asked. An empty file is filled with the demonstration season in a few seconds; a file that holds records is never touched.
3. If you close the window: **File ▸ Open Stagecraft** (⌘O).

"Today" in the application is 10 February 2027.

## The main workflow

Press **Walkthrough**, or do it by hand:

1. Hexham, next week, has a red light: two radio packs are missing.
2. The week of 2 March is empty. Compare three venues; the set is too wide for Lewes.
3. Confirming Lewes is refused. Pencil and confirm Canterbury: performances, 60 calls, packing list and trucks are written in one transaction.
4. The lead is ill for three days. The understudy takes four performances.
5. Hire the two packs, tick the list, load the bigger truck.
6. Settle Perth, then correct it: version 2, £20,585.84.
7. Issue the tour book as PDF.
8. Find everything about Hexham.

Details: [walkthrough](docs/TUTORIAL.md), [user guide](docs/USER_GUIDE.md).

## Verify

```bash
Scripts/compile.sh
```

```bash
Scripts/test.sh
```

```bash
Scripts/evidence.sh
```

Last run: compiled without messages; 308 of 308 automated checks; 138 of 138 in the running application; 10 of 10 after quitting and reopening. The run in the application calls the functions behind the buttons; real mouse clicks were not tested. What was checked how, and steps for a reviewer: [docs/TESTING.md](docs/TESTING.md).

## Documentation

| | |
|---|---|
| [Business analysis and domain model](docs/DOMAIN.md) | [Data model](docs/DATA_MODEL.md) |
| [Architecture](docs/ARCHITECTURE.md) | [Design rationale, two concepts](docs/DESIGN.md) |
| [External services](docs/API.md) | [Tests and evidence](docs/TESTING.md) |
| [User guide](docs/USER_GUIDE.md) | [Walkthrough](docs/TUTORIAL.md) |
| [Sample PDFs](docs/samples/) | [**Limitations**](docs/LIMITATIONS.md) |

Dataset: [season.json](Resources/seed/season.json), written by `Scripts/build_season.py`.

## Limitations in brief

One user, tested on macOS only. Driving times are estimates. Rooms are recorded, not reserved. Trucks come from the dataset and have no editing screen. Everything is in pounds with one VAT rate. It is not an accounting or drivers' hours system. Full list: [docs/LIMITATIONS.md](docs/LIMITATIONS.md).

## Website and brochure

The site is in `site/` (Astro) and is published by `.github/workflows/pages.yml`. `Scripts/brochure.sh` rebuilds the brochure with Google Chrome. The illustrations were generated with ByteDance Seedream 4.5 through OpenRouter; the application does not use OpenRouter.

## Run statistics

### First version

Built by Claude Code in one session, without a person in between.

| Measure | Value |
|---|---|
| Model | Claude Opus 5.6 |
| Total tokens | ≈ 16.5 million |
| — uncached input | 6,218 |
| — cache write | 814,304 |
| — cache read | 15,397,204 |
| — output | 299,888 |
| Model responses | 70 |
| Work time | 49 minutes, from 15:10 to 15:58 UTC on 26 December 2026 |
| OpenRouter | 3 images at $0.04, together $0.12 |

Read from the session transcript with `Scripts/run_metrics.py`: usage fields, counted once per response. The tokens cover the whole session, including a short connection check before the build and two context summaries. The time is wall clock from the start of the build, waiting for tools included. What came after this table was written (its commit, the closing report) is not counted.

### Editing screens

Added later in the same session, by the same model: about 6.9 million tokens (135,640 output, 707,592 cache write, 6,064,194 cache read, 52 uncached input) in 26 responses, 22 minutes of wall clock. Measured while this section was written, so the last test from a fresh copy, the commit and one context summary are not counted. No OpenRouter calls.

## Credits

4D conventions, known pitfalls, form and catalog schemas and form checks came from [miyako/skills](https://github.com/miyako/skills) (`4d-skills`: `4dform` and the schemas).

Holidays: [Nager.Date](https://date.nager.at). Weather: [Open-Meteo](https://open-meteo.com/), CC BY 4.0. Places: © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors, ODbL. The company, its people, venues and figures are invented; the towns are real.
