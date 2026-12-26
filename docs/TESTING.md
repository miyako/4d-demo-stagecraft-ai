# Tests and evidence

## What kind of check is what

| Kind | How | Result |
|---|---|---|
| Static: forms | JSON schema for 4D forms, object method wiring, documented rules, layout audit | 31 of 31 valid, 0 findings, 2 notes to review (Return key on the default button of both dialogs, intended) |
| Static: schema | Catalog against 4D's DTD | valid |
| Static: code | 4D language server on all 60 class and method files | 0 diagnostics |
| Compilation | `Compile project` in 4D 21.3 | success, 0 messages: [compile.json](../Evidence/compile.json) |
| Automated | `TestSuite` on a fresh data file, headless | 308 of 308: [tests.txt](../Evidence/tests.txt) |
| In the running application | `Evidence` drives the real window through the walkthrough, dialogs, the editing screens, documents, live services and themes | 148 of 148: [acceptance.txt](../Evidence/acceptance.txt) |
| After quitting and reopening | Same data file, new process | 10 of 10: [reopened.txt](../Evidence/reopened.txt) |
| By eye | Screenshots and PDF pages looked at by the author (an AI) | [screenshots](screenshots/), [samples](samples/) |

**Real input:** none yet. No check here used the mouse or the keyboard; the runs in the application call the functions behind the buttons.

**Not checked:** real mouse clicks and keystrokes, Windows, a printer, several users, a built application. See [LIMITATIONS.md](LIMITATIONS.md).

The static checks used tools from [miyako/skills](https://github.com/miyako/skills), which is not part of this repository.

## Run it again

macOS, 4D 21.3. Set `FOURD` if 4D is somewhere else.

```bash
Scripts/compile.sh
```

```bash
Scripts/test.sh
```

```bash
Scripts/evidence.sh
```

The first two take seconds. The last opens the application window for about three minutes, needs a logged-in desktop, and calls the public services. All use data files under `out/`, never yours, and separate preferences. `Scripts/collect.sh` copies the results into `Evidence/` and `docs/`, and refuses if anything failed.

## What the automated checks cover

| Group | Examples |
|---|---|
| Seed, reset | 33 bookings, no orphans, a second start adds nothing, reset removes later records |
| Arithmetic | VAT, guarantee, split, negative net, rounding to the penny |
| Drives, schedule | Rest periods, sea crossing, impossible connections |
| Bookings | Refusals, one transaction, released pencils, cancelling gives back rooms and reverses costs |
| Rollback | A failure forced at the end of a confirmation leaves every count as before |
| Company | Understudy, chain, gap, relief, nobody in two parts |
| Packing | Shared stock, hire once, truck limits, unloading |
| Settlement, costs | Versions, staleness, reversal, totals |
| Documents, PDF | Statement equals the records, checksum, no duplicate, no overfull page |
| Register: creation, editing, validation | All four kinds with their parts, contracts, kit and budget; codes; every refusal is a sentence |
| Register: conflicts, rollback | A record or a related row changed since it was opened stops the save; a failure half-way leaves nothing |
| Register: history | Settled weeks, issued papers and loaded trucks are the same after edits |
| Register: contracts, stock, flows | Effects on confirmed bookings are shown and must be agreed; new records are booked, cast, packed, found and printed |
| Register: removal | Deletion refused with a reason, retiring, bringing back |
| Search, preferences | Criteria, facets, wildcard characters, CSV quoting, damaged preference file |
| Services | Recorded answers, broken and empty answers, no network |
| Colours, drawings | Contrast 4.5:1 in six themes, escaping |

## Defects found this way

- The statement was not seen as out of date after a recharge, because an entity kept its related records in memory.
- A packing list with hired items could not be issued.
- Click targets in the drawings had no effect: 4D ignores fully transparent shapes in hit tests.
- Dialogs did not shrink to their fields.
- A booking warned that its venue was taken by itself.
- Cancelling a week left its rooms booked, and a loaded truck could not be unloaded.

- An empty form gave a message about its code, not about the missing name.
- A set deeper than the stage was drawn over the venue's name.
- The month calendar knew only two shows.
- Text sat too high in every input box: 4D 21.3 writes at the top of an input. The box is now drawn separately, and the text is level with its label.
- The venue's notes were a single line and did not wrap.

## Acceptance by a reviewer

1. Open `Project/Stagecraft.4DProject`, create a new data file. The call board opens on Durham, 9–13 February 2027.
2. Follow [the walkthrough by hand](TUTORIAL.md#by-hand). Expect the refusals at steps 3 and 5, and £20,585.84 on version 2 at step 6 if the recharge is £310.
3. Settings: change the theme. Quit, reopen: theme, Canterbury and the settlement are still there.
4. Company ▸ click *Emrys Calloway* ▸ *Edit person…*. End the contract on 13 March 2027 and press *Save*: nothing is saved yet, and the calls that would be recast are listed. *Close* twice to discard.
5. Venues ▸ *Catherine Yard Theatre* ▸ *Edit this venue…* ▸ *Delete…*: refused, because bookings refer to it. *Retire* is accepted.
6. Turn the network off and press *Refresh holidays*: a message, and the holidays stay.
