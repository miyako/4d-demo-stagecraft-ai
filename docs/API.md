# External services

All are free, need no account or key, and are called from 4D with `4D.HTTPRequest`. The application starts and works without a network.

| Service | Used for | Endpoint | Cache |
|---|---|---|---|
| [Nager.Date](https://date.nager.at) | Public holidays in GB, IE and NL | `/api/v3/PublicHolidays/{year}/{country}` | `PublicHoliday`, per country and year |
| [Open-Meteo](https://open-meteo.com) | Weather at the get-in | `/v1/forecast`, `archive-api…/v1/archive` | `WeatherDay`, per venue and day |
| [Nominatim](https://nominatim.org) | Position of a venue | `/search?format=jsonv2` | On the venue, with source and time |
| [Overpass](https://overpass-api.de) | Hotels and guest houses within 900 m | `/api/interpreter` | `NearbyPlace`, per venue |

## Behaviour

- **When.** Only on a button: *Refresh holidays*, *Refresh weather*, *Locate on OpenStreetMap*, *Look up*. Nothing runs in the background.
- **Cache.** There is no automatic expiry; answers are kept until refreshed. Old rows are replaced only after a complete new answer was parsed, in a transaction. A failed refresh keeps what was there.
- **First start.** `Resources/fixtures/` holds real answers recorded by `Scripts/fetch_fixtures.py`. They are parsed by the same code as live ones.
- **Provenance.** Each request writes URL, time (UTC), HTTP status, result and payload to `ApiLog`. Settings shows the latest.
- **Forecast or not.** A forecast is used if the dates are within 15 days of the real date. Otherwise the same days a year earlier are used, and labelled "a year earlier" on screen and paper.
- **Failure.** Time-out, HTTP error, empty or malformed answer: a sentence for the user, a row in the log, no change to the data.
- **Manners.** At least 1.1 seconds between requests, 25 s time-out, a generic `User-Agent`. Only venue addresses, positions and dates are sent. No personal data leaves the application.

## Attribution

Weather: Open-Meteo.com, CC BY 4.0. Places: © OpenStreetMap contributors, ODbL. Holidays: Nager.Date.
