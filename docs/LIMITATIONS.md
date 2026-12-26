# Limitations

## Not tested

- **Mouse and keyboard.** The acceptance run drives the real window and calls the functions behind the buttons. It checks that the clickable drawings resolve to the right records. It does not send real clicks or keystrokes, and shortcuts were not pressed.
- **Windows, client/server, a built application.** Only 4D 21.3 on macOS, single user, project mode. There is no record locking dialog for concurrent users.
- **A printer.** PDF export only.
- **VoiceOver** and other assistive technology.

## Simplified on purpose

- **Driving time** is an estimate from straight-line distance, not a route. Ferries are a fixed 7 hours. Drivers' hours are a planning rule, not legal compliance.
- **Tax.** One VAT rate per booking, everything in pounds. No foreign withholding tax, currency conversion or cross-border customs papers. This is not an accounting system.
- **Rooms** are recorded, not reserved with the hotel.
- **Casting** looks one step down the chain of understudies. A longer chain is reported as a gap. Swings, split tracks and rehearsal calls are not modelled.
- **The working date** is stored in the data file so that the 2027 season stays meaningful. A real company would use the real date.
- **The weather** for dates more than 15 days from the real date is that of a year earlier, and says so.

## Not built

- Forms to create or edit productions, venues, people and stock. They come from the seed; bookings, casting, packing, travel, rooms, money and documents can be worked on.
- Users, passwords and permissions.
- Editing a confirmed week's dates or terms. Cancel it and pencil again.
- E-mailing documents.
- A choice of language. The interface is English.

## Technical notes

- Service requests wait for the answer; the window is blocked for up to 28 seconds if a server is slow.
- Cached answers do not expire by themselves. Their date is shown in Settings.
- Overpass answers depend on OpenStreetMap coverage, and the public server is sometimes busy.
- The venues, their stages and addresses are invented and placed in real towns. "Locate on OpenStreetMap" may find a similarly named street.
- `DataClass.getCount()` was seen to return one record too many after transactions in the same session (4D 21.3). The code counts selections instead.
- Main window size is fixed at 1320 × 860.
