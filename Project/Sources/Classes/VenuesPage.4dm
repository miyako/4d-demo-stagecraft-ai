// Venues: compare up to three stages for a date range, pencil one, and house the company.
property main : cs.MainController
property ticked : Collection
property hint : Boolean

Class constructor($main : cs.MainController)
	This.main:=$main
	This.ticked:=[]
	Form.vFilter:=""
	Form.venues:=[]
	Form.metrics:=[]
	Form.beds:=[]
	Form.vInfo:=""
	Form.cmpFrom:=!00-00-00!
	Form.cmpTo:=!00-00-00!
	If ($main.booking#Null)
		This.follow($main.booking)
	End if

// The comparison starts from the selected booking's own venue and dates
Function follow($b : cs.BookingEntity)
	Form.cmpFrom:=$b.startsOn
	Form.cmpTo:=$b.endsOn
	This.ticked:=[$b.venueID]

Function load()
	var $v : cs.VenueEntity
	var $s : cs.Scenic:=This.main.scenic
	var $b : cs.BookingEntity:=This.main.booking
	var $like : Text:="@"+Form.vFilter+"@"
	var $rows : Collection
	var $r : Object
	If ($b=Null)
		return 
	End if
	Form.venues:=[]
	For each ($v; ds.Venue.query("code # :1 and (name = :2 or city = :2 or country = :2) order by name"; "BASE"; $like))
		Form.venues.push({ID: $v.ID; tick: This.ticked.indexOf($v.ID)>=0; name: $v.name; city: $v.city+", "+$v.country; capacity: $v.capacity})
	End for each
	$rows:=cs.VenueService.me.compare($b.production; This.ticked; Form.cmpFrom; Form.cmpTo)
	Form.cmpTitle:=$b.production.title+": will it fit?"
	Form.plansPic:=$s.picture($s.stagePlans($b.production; $rows; 848; 344))
	Form.metrics:=[]
	For each ($r; $rows)
		Form.metrics.push({ID: $r.ID; name: $r.name; shows: $r.shows; potential: cs.Fmt.me.pounds($r.potential); km: cs.Fmt.me.num($r.km); hours: cs.Fmt.me.dec($r.hours)+($r.crossing ? "+⛴" : ""); holidays: $r.holidays})
	End for each
	This.focus(This.ticked.length>0 ? This.ticked[This.ticked.length-1] : $b.venueID)

// Details and beds of one venue
Function focus($venueID : Integer)
	var $v : cs.VenueEntity:=ds.Venue.get($venueID)
	Form.focusID:=$venueID
	If ($v=Null)
		return 
	End if
	Form.vInfo:=$v.name+": "+$v.address+", "+$v.city+". "+$v.loading+", get-in from "+String($v.getInFrom; "00")+":00."+(($v.notes#"") ? (" "+$v.notes+".") : "")+"\nPosition: "+$v.geoSource+(($v.geocodedAt#"") ? (", "+Substring($v.geocodedAt; 1; 10)) : "")
	Form.beds:=$v.nearby.orderBy("distanceM").toCollection("ID,name,kind,distanceM,osmRef")

Function handle($n : Text; $e : Object)
	var $r : Object
	Case of
		: ($n="in_vFilter") || ($n="in_cmpFrom") || ($n="in_cmpTo")
			This.load()
		: ($n="lb_venues") && ($e.code=On Data Change)
			This.tick(Form.venues_item)
		: ($n="lb_venues") && ($e.code=On Selection Change) && (Form.venues_item#Null)
			This.focus(Form.venues_item.ID)
		: ($n="btn_vClear")
			This.ticked:=[]
			This.load()
		: ($n="btn_locate")
			This.main.say("Asking OpenStreetMap…"; False)
			$r:=cs.PlaceAPI.new().locate(Form.focusID; ds.Venue.get(Form.focusID).address+", "+ds.Venue.get(Form.focusID).city)
			This.main.done($r; $r.message)
		: ($n="btn_vHoliday")
			$r:=cs.WeatherAPI.new().refresh(ds.Venue.get(Form.focusID); Form.cmpFrom; Form.cmpTo)
			This.main.done($r; $r.message)
		: ($n="btn_beds")
			$r:=cs.PlaceAPI.new().bedsNear(ds.Venue.get(Form.focusID))
			This.main.done($r; $r.message)
		: ($n="btn_cmpPrint")
			This.main.issueAndPrint("Venue comparison"; This.main.booking.productionID; {venues: This.ticked; from: Form.cmpFrom; to: Form.cmpTo})
		: ($n="btn_pencil")
			This.pencil()
		: ($n="btn_stay")
			This.stay()
	End case

Function tick($o : Object)
	If ($o=Null)
		return 
	End if
	If ($o.tick)
		If (This.ticked.length>=3)
			This.main.say("Three stages fit side by side. Untick one first."; True)
		Else
			This.ticked.push($o.ID)
		End if
	Else
		This.ticked:=This.ticked.filter(Formula($1.value#$2); $o.ID)
	End if
	This.load()

Function pencilSpec() : Object
	var $v : cs.VenueEntity:=ds.Venue.get(This.ticked[This.ticked.length-1])
	var $b : cs.BookingEntity:=This.main.booking
	return {title: "Pencil "+$v.name; intro: $b.production.title+" in "+$v.city+". A pencil holds the dates without a contract; several pencils may compete."; ok: "Pencil it"; productionID: $b.productionID; venueID: $v.ID; \
		fields: [{key: "from"; label: "Get-in day"; kind: "date"; value: Form.cmpFrom}; {key: "to"; label: "Last performance"; kind: "date"; value: Form.cmpTo}; {key: "deal"; label: "Deal"; kind: "choice"; values: ["The better of guarantee and percentage"; "Guarantee"; "Percentage of net box office"]; ids: ["versus"; "guarantee"; "split"]; value: 0}; {key: "guarantee"; label: "Guarantee, £"; kind: "number"; value: 12000}; {key: "split"; label: "Our percentage"; kind: "number"; value: 70}; {key: "ticket"; label: "Average ticket, £"; kind: "number"; value: 24}]; \
		preview: Formula(cs.BookingService.me.previewText($1.productionID; $1.venueID; $2.from; $2.to)); \
		action: Formula(cs.BookingService.me.pencil({productionID: $1.productionID; venueID: $1.venueID; startsOn: $2.from; endsOn: $2.to; dealType: $2.deal; guarantee: Round($2.guarantee*100; 0); splitPct: $2.split; avgTicket: Round($2.ticket*100; 0); notes: ""}))}

Function pencil()
	var $r : Object
	If (This.ticked.length=0)
		This.main.say("Tick the venue you want first."; True)
		return 
	End if
	$r:=This.main.ask(This.pencilSpec())
	If ($r#Null)
		If ($r.success)
			This.main.select($r.bookingID)
		End if
		This.main.done($r; $r.success ? ($r.number+" is pencilled. Confirm it on the call board.") : "")
	End if

Function staySpec() : Object
	var $b : cs.BookingEntity:=This.main.booking
	var $left; $nights : Integer
	$nights:=$b.endsOn-$b.startsOn+1
	$left:=(cs.LogisticsService.me.roomNightsNeeded($b)-cs.LogisticsService.me.roomNightsBooked($b))\$nights
	return {title: "Rooms in "+$b.venue.city; intro: "Still to house: "+cs.Fmt.me.plural($left; "person"; "people")+", "+cs.Fmt.me.plural($nights; "night"; "nights")+". The agreed rate is charged to the booking. This records the reservation; it does not contact the hotel."; ok: "Record rooms"; id: $b.ID; osm: Form.beds_item=Null ? "" : Form.beds_item.osmRef; \
		fields: [{key: "hotel"; label: "Where"; kind: "text"; value: Form.beds_item=Null ? "" : Form.beds_item.name}; {key: "rooms"; label: "Rooms"; kind: "number"; value: $left}; {key: "rate"; label: "Rate per night, £"; kind: "number"; value: 62}]; \
		action: Formula(cs.LogisticsService.me.bookStay($1.id; $2.hotel; $2.rooms; Round($2.rate*100; 0); $1.osm="" ? "Typed in" : "OpenStreetMap"; $1.osm))}

Function stay()
	var $r : Object
	var $b : cs.BookingEntity:=This.main.booking
	If ($b.status#"confirmed")
		This.main.say("Rooms can be booked once the booking is confirmed."; True)
		return 
	End if
	$r:=This.main.ask(This.staySpec())
	If ($r#Null)
		This.main.done($r; "Rooms recorded for "+$b.venue.city+".")
	End if
