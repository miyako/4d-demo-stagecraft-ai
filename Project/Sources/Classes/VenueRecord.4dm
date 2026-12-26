// A venue and its stage. The company's own workshop (code BASE) is a venue too, and is protected.
shared singleton Class constructor()

Function table() : Text
	return "Venue"

// Countries the application knows the ticket tax, holidays and sea crossings of
Function countries() : Collection
	return [{code: "GB"; name: "United Kingdom"}; {code: "IE"; name: "Ireland"}; {code: "NL"; name: "Netherlands"}]

Function fields() : Collection
	return ["code"; "name"; "city"; "country"; "address"; "latitude"; "longitude"; "capacity"; "stageW"; "stageD"; "flyH"; "powerA"; "loading"; "getInFrom"; "curfew"; "contact"; "phone"; "notes"; "geoSource"; "geocodedAt"]

Function blank() : Object
	return {code: ""; name: ""; city: ""; country: "GB"; address: ""; latitude: 0; longitude: 0; capacity: 0; stageW: 0; stageD: 0; flyH: 0; powerA: 0; loading: ""; getInFrom: 9; curfew: 23; contact: ""; phone: ""; notes: ""; geoSource: ""; geocodedAt: ""}

Function entity($id : Integer) : 4D.Entity
	return ds.Venue.get($id)

Function draft($e : 4D.Entity) : Object
	return $e.toObject(This.fields())

Function rows($id : Integer) : Collection
	return [ds.Venue.query("ID = :1"; $id)]

Function label($e : 4D.Entity) : Text
	return $e.name

Function isRetired($e : 4D.Entity) : Boolean
	return $e.retired

Function setRetired($e : 4D.Entity; $on : Boolean)
	$e.retired:=$on

Function tidy($d : Object)
	var $f : cs.Fmt:=cs.Fmt.me
	var $k : Text
	For each ($k; ["code"; "name"; "city"; "country"; "address"; "loading"; "contact"; "phone"; "notes"; "geoSource"; "geocodedAt"])
		$d[$k]:=$f.text($d[$k])
	End for each
	For each ($k; ["latitude"; "longitude"; "stageW"; "stageD"; "flyH"])
		$d[$k]:=$f.real($d[$k])
	End for each
	For each ($k; ["capacity"; "powerA"; "getInFrom"; "curfew"])
		$d[$k]:=Round($f.real($d[$k]); 0)
	End for each
	$d.code:=Uppercase($d.code)
	$d.country:=Uppercase($d.country)
	If (($d.code="") && ($d.ID=0) && (Length($d.city)>1))
		$d.code:=This.codeFor($d.city)
	End if

// DURH for Durham, DUR2 when that is taken
Function codeFor($city : Text) : Text
	var $stem : Text
	var $i : Integer
	For ($i; 1; Length($city))
		If ((Length($stem)<4) && Match regex("[A-Z]"; Uppercase($city[[$i]]); 1))
			$stem+=Uppercase($city[[$i]])
		End if
	End for
	If ((Length($stem)>1) && (ds.Venue.query("code = :1"; $stem).length=0))
		return $stem
	End if
	return cs.RecordService.me.freeCode("Venue"; Substring($stem+"VEN"; 1; 3); "0")

Function problems($d : Object; $e : 4D.Entity) : Collection
	var $r : cs.RecordService:=cs.RecordService.me
	var $out : Collection:=[]
	var $isBase : Boolean:=($d.code="BASE")
	var $full : Integer
	var $p : cs.PerformanceEntity
	$out.push($r.codeProblem("Venue"; $d; $e))
	If (($d.name="") || ($d.city=""))
		$out.push("Give the venue a name and a town.")
	End if
	If (This.countries().extract("code").indexOf($d.country)<0)
		$out.push("Choose a country.")
	End if
	If (($d.latitude=0) && ($d.longitude=0))
		$out.push("The position is missing: look it up, or type latitude and longitude. Driving times depend on it.")
	Else
		$r.between($out; $d.latitude; 49; 62; "Latitude")
		$r.between($out; $d.longitude; -11; 8; "Longitude")
	End if
	If (Not($isBase))
		$r.between($out; $d.capacity; 1; 5000; "The number of seats")
	End if
	$r.between($out; $d.stageW; 2; 40; "The stage width")
	$r.between($out; $d.stageD; 2; 40; "The stage depth")
	$r.between($out; $d.flyH; 0; 40; "The flying height")
	$r.between($out; $d.powerA; 0; 2000; "The power supply")
	$r.between($out; $d.getInFrom; 0; 23; "The get-in hour")
	$r.between($out; $d.curfew; 1; 24; "The curfew hour")
	If ($d.curfew<=$d.getInFrom)
		$out.push("The curfew must be later than the get-in.")
	End if
	If (($e#Null) && ($d.capacity<$e.capacity))
		For each ($p; ds.Performance.query("booking.venueID = :1 and booking.status = :2 and ticketsSold > 0"; $e.ID; "confirmed"))
			$full:=cs.Fmt.me.most($full; $p.ticketsSold+$p.comps)
		End for each
		If ($full>$d.capacity)
			$out.push(String($full)+" people have already been in for one performance of the current booking; the house cannot be smaller.")
		End if
	End if
	return $out.filter(Formula($1.value#""))

Function scope($d : Object; $e : 4D.Entity) : Collection
	return cs.ImpactService.me.ofVenue($e.ID)

Function write($d : Object; $e : 4D.Entity) : Object
	var $changed : Collection:=[]
	var $notes : Collection:=[]
	var $k : Text
	var $n : Integer
	var $moved : Boolean
	var $b : cs.BookingEntity
	If ($e=Null)
		$e:=ds.Venue.new()
	Else
		cs.BookingService.me.freeze(ds.Booking.query("venueID = :1"; $e.ID))
		$moved:=(cs.LogisticsService.me.crow($e.latitude; $e.longitude; $d.latitude; $d.longitude)>2)
	End if
	If ((($e.latitude#$d.latitude) || ($e.longitude#$d.longitude)) && ($d.geoSource=$e.geoSource) && ($d.geocodedAt=$e.geocodedAt))
		$d.geoSource:="Typed in"
		$d.geocodedAt:=""
	End if
	For each ($k; This.fields())
		cs.Db.me.assign($e; $k; $d[$k]; $changed)
	End for each
	cs.Db.me.save($e)
	If ($moved)
		// looked up for the old position
		cs.Db.me.drop(ds.NearbyPlace.query("venueID = :1"; $e.ID))
		cs.Db.me.drop(ds.WeatherDay.query("venueID = :1"; $e.ID))
	End if
	If (($d.ID#0) && (($changed.indexOf("latitude")>=0) || ($changed.indexOf("longitude")>=0) || ($changed.indexOf("getInFrom")>=0) || ($changed.indexOf("country")>=0) || ($changed.indexOf("city")>=0)))
		For each ($b; ds.Booking.query("venueID = :1 and status = :2 and endsOn >= :3"; $e.ID; "confirmed"; cs.Fmt.me.today()))
			If ($b.startsOn>cs.Fmt.me.today())
				cs.LogisticsService.me.planJourney($b)
			End if
			cs.LogisticsService.me.replanAround($b)
		End for each
	End if
	If (($d.ID#0) && ($changed.indexOf("country")>=0))
		$n:=ds.Booking.query("venueID = :1 and status in :2"; $e.ID; ["pencilled"; "confirmed"]).length
		If ($n>0)
			$notes.push(cs.Fmt.me.plural($n; "booking keeps"; "bookings keep")+" the ticket tax rate agreed when pencilled")
		End if
	End if
	return {id: $e.ID; label: $e.name; changed: $changed; notes: $notes}

// Why it cannot be deleted
Function uses($e : 4D.Entity) : Collection
	var $n : Integer
	var $out : Collection:=This._base($e)
	$n:=ds.Booking.query("venueID = :1"; $e.ID).length
	If ($n>0)
		$out.push(cs.Fmt.me.plural($n; "booking refers"; "bookings refer")+" to it")
	End if
	return $out

// Why it cannot be retired
Function busy($e : 4D.Entity) : Collection
	var $b : cs.BookingEntity
	var $out : Collection:=This._base($e)
	For each ($b; ds.Booking.query("venueID = :1 and status in :2 order by startsOn"; $e.ID; ["pencilled"; "confirmed"; "played"]).slice(0; 3))
		$out.push($b.number+" ("+$b.dates+") is "+($b.status="played" ? "not settled" : $b.status))
	End for each
	return $out

Function _base($e : 4D.Entity) : Collection
	return $e.code="BASE" ? ["the trucks start from it"] : []

Function erase($e : 4D.Entity)
	cs.Db.me.drop(ds.NearbyPlace.query("venueID = :1"; $e.ID))
	cs.Db.me.drop(ds.WeatherDay.query("venueID = :1"; $e.ID))
	cs.Db.me.drop(ds.Venue.query("ID = :1"; $e.ID))
