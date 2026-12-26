# Business analysis and domain model

## The business

Lantern Lane Theatre Company (invented) sends two or three shows on the road at once. A booking is a week at one venue. It is worth money only if the set fits the stage, the truck arrives in time, every part has somebody to play it, and the venue pays the agreed share. These conditions belong to different people in the company, and they change each other: a new week moves the truck of the next one; a sick lead moves an understudy out of a smaller part.

That dependency is the subject of the application. A booking is not a record with fields to fill in but a promise with consequences.

## Who uses it

| Role | Question | Page |
|---|---|---|
| Tour booker | Where can we play the empty week, on what terms? | Venues, Route |
| Company manager | Who plays tonight if she cannot? | Company |
| Production manager | Is everything on the truck, and does it fit? | Load |
| General manager | What does the venue owe us, and is the tour on budget? | Money |
| Everybody on the road | Where am I tomorrow? | Call board, tour book, call sheet |

## Core entities

Production, Venue, Booking, Performance, Role, Person, CastCall, Asset, PackingList, Vehicle, Journey, Stay, Settlement, Cost, IssuedDocument. All 29 tables and 30 relations: [DATA_MODEL.md](DATA_MODEL.md).

## Lifecycles

```mermaid
stateDiagram-v2
  [*] --> pencilled: pencil
  pencilled --> confirmed: confirm (all blocking checks pass)
  pencilled --> cancelled: released or cancelled with a reason
  confirmed --> played: last performance is over
  confirmed --> cancelled: cancel with a reason, truck not loaded
  played --> settled: settlement issued
  settled --> settled: corrected settlement, next version
```

| Object | States |
|---|---|
| Packing list | open → packed → loaded → returned; loaded → packed (unloaded before the get-in); released with a cancelled booking |
| Settlement, issued document | current → superseded |
| Absence | recorded → withdrawn |
| Performance | scheduled → played |
| Production, venue, person, stock | in use → retired → in use |

Several pencils may compete for the same week, ranked in order of arrival. Only one booking can be confirmed; confirming it releases the production's other pencils on those dates.

## Rules

**Fit.** Stage width and depth block a confirmation when too small. A flying height up to one metre short, or too little power, gives a warning, because these can be solved with money.

**Travel.** Distance is the great circle plus 25%. Trucks average 65 km/h, drivers rest 11 hours after every 9 at the wheel, a sea crossing adds 7 hours. The time between get-out and the next get-in must be long enough on both sides of a booking. This is an estimate, not a routing service.

**Casting.** Principals first, then a free understudy, then a chain of one step: an understudy leaves a smaller part that somebody free can take. If nobody can cover, the call stays open and is shown as a gap.

**Stock.** Kit travels with its production, so only overlapping weeks of *other* productions compete, with a day on each side for the drive. Pieces in repair do not count. What is missing can be hired; the hire is charged once.

**Settlement.** Ticket prices include VAT.

```text
VAT            = gross × rate / (100 + rate)
net            = gross − VAT − deductions off the top
company share  = guarantee, or split % of net, or the greater of the two
due            = company share − recharges + credits
```

Example from the walkthrough: £37,440.00 gross at 20% leaves £31,200.00; card fees of £748.80 leave £30,451.20; 70% is £21,315.84, more than the £12,500 guarantee; recharges of £730.00 leave **£20,585.84**.

**The register** is what bookings refer to: productions, venues, people and stock.

- An edit that changes a confirmed booking to come needs consent to its exact effects. If the effects change in between, it asks again.
- History stays. A closed booking keeps the seats, get-in and running times it was played with; a loaded truck keeps its load and weights; the contract of a played week keeps its wages; a part that was played is retired, not deleted.
- A record that is referred to cannot be deleted. A record a coming booking needs cannot be retired.
- Codes are unique and permanent.
- The workshop, where the trucks start, cannot be retired or deleted.
- Moving a venue by more than two kilometres drops the beds and weather looked up for the old position.

**Costs** are never edited. A wrong cost is cancelled by an equal and opposite entry.

## Units of work

Each runs in one transaction. A thrown error or a refused save rolls back everything.

| Operation | Writes | Repeated call |
|---|---|---|
| Confirm | booking, performances, cast calls, packing list and lines, own and next journey, released pencils, audit | refused: only a pencil can be confirmed |
| Cancel | booking, performances, calls, list, journey, stays, reversed costs of rooms and hire, next journey, audit | refused |
| Absence | absence, every affected call | refused: already recorded |
| Hire | line, cost | refused: nothing is missing; the cost has a unique key |
| Load, unload | list, journey, audit | refused |
| Settle | settlement version, earlier version superseded, booking, document, audit | returns the existing statement |
| Issue document | snapshot, number, earlier version superseded | returns the existing document when nothing changed |
| Save a production, venue, person or item | the record, its parts, casting, contracts, kit or budget; calls, packing lists and journeys of confirmed bookings; audit | refused if the record changed since it was opened |
| Retire, bring back, delete | the record and what belongs only to it, audit | refused |
| Refresh a public service | cached rows of that key | replaced only after a complete answer was parsed |
