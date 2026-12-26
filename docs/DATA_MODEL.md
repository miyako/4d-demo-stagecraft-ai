# Data model

Generated from `catalog.4DCatalog` by `Scripts/build_data_model.py`. All amounts are integer pence. Dates are local calendar dates; `startMin` is minutes after midnight.

```mermaid
erDiagram
  Production ||--o{ Role : roles
  Person ||--o{ Contract : contracts
  Production ||--o{ Contract : contracts
  Role ||--o{ Casting : castings
  Person ||--o{ Casting : castings
  Person ||--o{ Absence : absences
  Production ||--o{ Booking : bookings
  Venue ||--o{ Booking : bookings
  Booking ||--o{ Performance : performances
  Performance ||--o{ CastCall : calls
  Role ||--o{ CastCall : calls
  Person ||--o{ CastCall : calls
  Production ||--o{ ManifestLine : manifest
  Asset ||--o{ ManifestLine : manifestLines
  Booking ||--o{ PackingList : packingLists
  Vehicle ||--o{ PackingList : packingLists
  PackingList ||--o{ PackingLine : lines
  Asset ||--o{ PackingLine : packingLines
  Booking ||--o{ Journey : journeys
  Vehicle ||--o{ Journey : journeys
  Person ||--o{ Journey : journeys
  Booking ||--o{ Stay : stays
  Production ||--o{ BudgetLine : budget
  Booking ||--o{ Cost : costs
  Booking ||--o{ Settlement : settlements
  Booking ||--o{ SettlementLine : settlementLines
  Booking ||--o{ IssuedDocument : documents
  Production ||--o{ IssuedDocument : documents
  Venue ||--o{ WeatherDay : weather
  Venue ||--o{ NearbyPlace : nearby
```

## Tables (29)

### Production

A show on tour: performance pattern, set footprint, fit-up times.

`ID` Integer, `code` Text, `title` Text, `strapline` Text, `author` Text, `status` Text, `pattern` Text, `runMinutes` Integer, `intervalMinutes` Integer, `stageW` Real, `stageD` Real, `flyH` Real, `powerA` Integer, `getInHours` Integer, `getOutHours` Integer, `color` Text, `openedOn` Date, `closesOn` Date, `retired` Boolean

### Role

A part or a crew post of a production.

`ID` Integer, `productionID` Integer, `name` Text, `department` Text, `required` Boolean, `sortOrder` Integer, `retired` Boolean

### Person

Actor, stage crew or driver.

`ID` Integer, `code` Text, `name` Text, `kind` Text, `skills` Text, `homeTown` Text, `email` Text, `phone` Text, `licence` Text, `active` Boolean

### Contract

Engagement for a production and period, weekly fee.

`ID` Integer, `number` Text, `personID` Integer, `productionID` Integer, `startsOn` Date, `endsOn` Date, `weeklyFee` Integer, `perDiem` Integer, `status` Text

### Casting

Who may play a part: principal (priority 1) and understudies.

`ID` Integer, `roleID` Integer, `personID` Integer, `priority` Integer

### Absence

A period somebody cannot work.

`ID` Integer, `personID` Integer, `fromOn` Date, `toOn` Date, `reason` Text, `status` Text, `recordedOn` Date

### Venue

Theatre with stage dimensions, access and position.

`ID` Integer, `code` Text, `name` Text, `city` Text, `country` Text, `address` Text, `latitude` Real, `longitude` Real, `capacity` Integer, `stageW` Real, `stageD` Real, `flyH` Real, `powerA` Integer, `loading` Text, `getInFrom` Integer, `curfew` Integer, `contact` Text, `phone` Text, `notes` Long text, `geoSource` Text, `geocodedAt` Text, `retired` Boolean

### Booking

One week at one venue: dates, deal and state.

`ID` Integer, `number` Text, `productionID` Integer, `venueID` Integer, `status` Text, `pencilRank` Integer, `startsOn` Date, `endsOn` Date, `dealType` Text, `guarantee` Integer, `splitPct` Real, `vatPct` Real, `avgTicket` Integer, `targetPct` Real, `confirmedOn` Date, `playedOn` Date, `settledOn` Date, `cancelledOn` Date, `cancelReason` Text, `notes` Long text, `revision` Integer, `asPlayed` Object

### Performance

One show, with box office returns.

`ID` Integer, `bookingID` Integer, `onDate` Date, `startMin` Integer, `kind` Text, `status` Text, `ticketsSold` Integer, `comps` Integer, `gross` Integer

### CastCall

One person called for one part in one performance.

`ID` Integer, `performanceID` Integer, `roleID` Integer, `personID` Integer, `originalPersonID` Integer, `status` Text

### Asset

Costume, scenery, lighting, sound or props in stock.

`ID` Integer, `code` Text, `name` Text, `category` Text, `qtyOwned` Integer, `qtyRepair` Integer, `weightKg` Real, `volumeM3` Real, `hireDay` Integer, `retired` Boolean

### ManifestLine

What a production always travels with.

`ID` Integer, `productionID` Integer, `assetID` Integer, `qty` Integer, `loadOrder` Integer

### PackingList

The load for one booking.

`ID` Integer, `number` Text, `bookingID` Integer, `vehicleID` Integer, `status` Text, `loadedOn` Date, `loadedBy` Text

### PackingLine

Needed, allocated, hired and packed quantity of one asset.

`ID` Integer, `packingListID` Integer, `assetID` Integer, `qtyRequired` Integer, `qtyAllocated` Integer, `qtyHired` Integer, `qtyPacked` Integer, `unitWeight` Real, `unitVolume` Real

### Vehicle

Truck with payload and volume.

`ID` Integer, `code` Text, `name` Text, `payloadKg` Real, `volumeM3` Real

### Journey

Truck movement to a booking.

`ID` Integer, `bookingID` Integer, `vehicleID` Integer, `driverID` Integer, `fromPlace` Text, `toPlace` Text, `departOn` Date, `departHour` Integer, `distanceKm` Real, `driveHours` Real, `crossing` Boolean, `status` Text

### Stay

Rooms booked for the company.

`ID` Integer, `bookingID` Integer, `hotel` Text, `rooms` Integer, `nights` Integer, `rate` Integer, `checkIn` Date, `checkOut` Date, `status` Text, `source` Text, `osmRef` Text

### BudgetLine

Planned amount per production and category.

`ID` Integer, `productionID` Integer, `category` Text, `planned` Integer

### Cost

A cost, or the reversal of one.

`ID` Integer, `bookingID` Integer, `category` Text, `description` Text, `amount` Integer, `onDate` Date, `reversesID` Integer, `dedupeKey` Text

### Settlement

Issued settlement version.

`ID` Integer, `number` Text, `bookingID` Integer, `version` Integer, `status` Text, `gross` Integer, `vat` Integer, `offTop` Integer, `net` Integer, `share` Integer, `recharges` Integer, `due` Integer, `issuedOn` Date, `reason` Text

### SettlementLine

Deduction, recharge or credit.

`ID` Integer, `bookingID` Integer, `kind` Text, `label` Text, `amount` Integer

### IssuedDocument

Frozen snapshot of a printed document.

`ID` Integer, `number` Text, `kind` Text, `title` Text, `version` Integer, `bookingID` Integer, `productionID` Integer, `issuedOn` Date, `status` Text, `checksum` Text, `dedupeKey` Text, `snapshot` Object

### PublicHoliday

Cache of Nager.Date.

`ID` Integer, `country` Text, `onDate` Date, `name` Text, `localName` Text, `national` Boolean, `regions` Text, `fetchedAt` Text

### WeatherDay

Cache of Open-Meteo.

`ID` Integer, `venueID` Integer, `onDate` Date, `basis` Text, `code` Integer, `tMin` Real, `tMax` Real, `rain` Real, `wind` Real, `fetchedAt` Text

### NearbyPlace

Cache of Overpass.

`ID` Integer, `venueID` Integer, `osmRef` Text, `name` Text, `kind` Text, `distanceM` Integer, `latitude` Real, `longitude` Real, `fetchedAt` Text

### AuditEntry

State changes of business records.

`ID` Integer, `atTime` Text, `entity` Text, `entityID` Integer, `action` Text, `fromState` Text, `toState` Text, `detail` Text

### Counter

Document and record numbers.

`ID` Integer, `name` Text, `current` Integer

### ApiLog

Every request: URL, time, status, payload.

`ID` Integer, `service` Text, `url` Long text, `fetchedAt` Text, `httpStatus` Integer, `success` Boolean, `detail` Text, `payload` Long text

### AppMeta

Seed version and working date.

`ID` Integer, `metaKey` Text, `metaValue` Text

## Relations (30)

| Many | Key | One | From many | From one |
|---|---|---|---|---|
| Role | `productionID` | Production | `production` | `roles` |
| Contract | `personID` | Person | `person` | `contracts` |
| Contract | `productionID` | Production | `production` | `contracts` |
| Casting | `roleID` | Role | `role` | `castings` |
| Casting | `personID` | Person | `person` | `castings` |
| Absence | `personID` | Person | `person` | `absences` |
| Booking | `productionID` | Production | `production` | `bookings` |
| Booking | `venueID` | Venue | `venue` | `bookings` |
| Performance | `bookingID` | Booking | `booking` | `performances` |
| CastCall | `performanceID` | Performance | `performance` | `calls` |
| CastCall | `roleID` | Role | `role` | `calls` |
| CastCall | `personID` | Person | `person` | `calls` |
| ManifestLine | `productionID` | Production | `production` | `manifest` |
| ManifestLine | `assetID` | Asset | `asset` | `manifestLines` |
| PackingList | `bookingID` | Booking | `booking` | `packingLists` |
| PackingList | `vehicleID` | Vehicle | `vehicle` | `packingLists` |
| PackingLine | `packingListID` | PackingList | `packingList` | `lines` |
| PackingLine | `assetID` | Asset | `asset` | `packingLines` |
| Journey | `bookingID` | Booking | `booking` | `journeys` |
| Journey | `vehicleID` | Vehicle | `vehicle` | `journeys` |
| Journey | `driverID` | Person | `driver` | `journeys` |
| Stay | `bookingID` | Booking | `booking` | `stays` |
| BudgetLine | `productionID` | Production | `production` | `budget` |
| Cost | `bookingID` | Booking | `booking` | `costs` |
| Settlement | `bookingID` | Booking | `booking` | `settlements` |
| SettlementLine | `bookingID` | Booking | `booking` | `settlementLines` |
| IssuedDocument | `bookingID` | Booking | `booking` | `documents` |
| IssuedDocument | `productionID` | Production | `production` | `documents` |
| WeatherDay | `venueID` | Venue | `venue` | `weather` |
| NearbyPlace | `venueID` | Venue | `venue` | `nearby` |
