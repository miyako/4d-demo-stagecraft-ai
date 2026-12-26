// Issued documents are snapshots: the content is frozen with a checksum, so a reprint always
// matches what was issued. Issuing unchanged content returns the existing document.
shared singleton Class constructor()

Function kinds() : Collection
	return ["Tour book"; "Venue settlement"; "Packing list"; "Daily call sheet"; "Venue comparison"]

Function issue($kind : Text; $refID : Integer; $options : Object) : Object
	return cs.Db.me.atomic(This; This.write; [$kind; $refID; $options])

Function write($kind : Text; $refID : Integer; $options : Object) : Object
	var $content; $snap : Object
	var $sum; $key; $number : Text
	var $old; $d : cs.IssuedDocumentEntity
	var $prefix : Object:={}
	Case of
		: ($kind="Tour book")
			$content:=This.tourBook($refID)
		: ($kind="Venue settlement")
			$content:=This.settlement($refID)
		: ($kind="Packing list")
			$content:=This.packing($refID)
		: ($kind="Daily call sheet")
			$content:=This.callSheet($refID; $options.date)
		: ($kind="Venue comparison")
			$content:=This.comparison($refID; $options)
		Else
			cs.Db.me.fail("Unknown document: "+$kind)
	End case
	$snap:={title: $content.title; subtitle: $content.subtitle; blocks: $content.blocks}
	$sum:=Generate digest(JSON Stringify($snap); SHA256 digest)
	$key:=$kind+"|"+$content.key
	$old:=ds.IssuedDocument.query("dedupeKey = :1 and status = :2"; $key; "current").first()
	If (($old#Null) && ($old.checksum=$sum))
		return {documentID: $old.ID; number: $old.number; version: $old.version; existing: True}
	End if
	$prefix["Tour book"]:="TB"
	$prefix["Packing list"]:="PK"
	$prefix["Daily call sheet"]:="CS"
	$prefix["Venue comparison"]:="VC"
	Case of
		: ($old#Null)
			$number:=$old.number
			$old.status:="superseded"
			cs.Db.me.save($old)
		: ($kind="Venue settlement")
			$number:=$content.number
		Else
			$number:=cs.Db.me.nextNumber($kind; $prefix[$kind])
	End case
	$d:=ds.IssuedDocument.new()
	$d.number:=$number
	$d.kind:=$kind
	$d.title:=$content.title
	$d.version:=$old=Null ? 1 : ($old.version+1)
	If (Num($content.bookingID)#0)
		$d.bookingID:=$content.bookingID
	End if
	$d.productionID:=$content.productionID
	$d.issuedOn:=cs.Fmt.me.today()
	$d.status:="current"
	$d.checksum:=$sum
	$d.dedupeKey:=$key
	$d.snapshot:=$snap
	cs.Db.me.save($d)
	cs.Db.me.audit("IssuedDocument"; $d.ID; "issued"; ""; "v"+String($d.version); $d.number+" "+$d.title)
	return {documentID: $d.ID; number: $d.number; version: $d.version; existing: False}

// A reprint must be the document that was issued
Function verify($d : cs.IssuedDocumentEntity) : Boolean
	return Generate digest(JSON Stringify($d.snapshot); SHA256 digest)=$d.checksum

// ------------------------------------------------------------- settlement
Function settlement($bookingID : Integer) : Object
	var $b : cs.BookingEntity:=ds.Booking.get($bookingID)
	var $o : Object:=cs.SettlementService.me.figures($b)
	var $s : cs.SettlementEntity:=cs.SettlementService.me.current($b)
	var $f : cs.Fmt:=cs.Fmt.me
	var $k : Collection:=[]
	var $p : cs.PerformanceEntity
	var $l : 4D.Entity
	var $scenic : cs.Scenic:=cs.Scenic.new({})
	$scenic:=cs.Scenic.new($scenic.ink())
	$k.push({t: "kpi"; items: [{label: "Box office takings"; value: $f.pounds($o.gross)}; {label: "Tickets sold"; value: $f.num($o.sold)}; {label: "Average house"; value: $f.pct($o.house)}; {label: "Due to the company"; value: $f.money($o.due)}]})
	$k.push({t: "kv"; label: "Venue"; value: $b.venue.place})
	$k.push({t: "kv"; label: "Production and dates"; value: $b.production.title+", "+$b.dates+" ("+$b.number+")"})
	$k.push({t: "kv"; label: "Agreed terms"; value: $b.dealText+"; VAT on tickets "+$f.pct($b.vatPct)})
	$k.push({t: "kv"; label: "Statement"; value: $s.number+", version "+String($s.version)})
	If ($s.reason#"")
		$k.push({t: "kv"; label: "Corrected because"; value: $s.reason})
	End if
	$k.push({t: "h"; text: "Box office returns"})
	$k.push({t: "head"; layout: "show"; c: ["Date"; "Time"; "Performance"; "Sold"; "Comps"; "Takings"]})
	For each ($p; $b.performances.query("status # :1"; "cancelled").orderBy("onDate, startMin"))
		$k.push({t: "row"; layout: "show"; c: [$f.dow($p.onDate); $p.startText; $p.kind; $f.num($p.ticketsSold); $f.num($p.comps); $f.money($p.gross)]})
	End for each
	$k.push({t: "total"; layout: "show"; c: ["Total"; ""; ""; $f.num($o.sold); $f.num($o.comps); $f.money($o.gross)]})
	$k.push({t: "h"; text: "Settlement"})
	$k.push({t: "head"; layout: "money"; c: ["Item"; "Amount"]})
	$k.push({t: "row"; layout: "money"; c: ["Box office takings, VAT included"; $f.money($o.gross)]})
	$k.push({t: "row"; layout: "money"; c: ["Less VAT at "+$f.pct($b.vatPct); $f.money(-$o.vat)]})
	For each ($l; $b.settlementLines.query("kind = :1"; "offTop").orderBy("ID"))
		$k.push({t: "row"; layout: "money"; c: ["Less "+$l.label; $f.money(-$l.amount)]})
	End for each
	$k.push({t: "total"; layout: "money"; c: ["Net box office"; $f.money($o.net)]})
	If ($o.guarantee>0)
		$k.push({t: "row"; layout: "money"; c: ["Guarantee"+(($o.basis="guarantee") ? ", applies" : ", exceeded"); $f.money($o.guarantee)]})
	End if
	If ($b.dealType#"guarantee")
		$k.push({t: "row"; layout: "money"; c: [$f.pct($b.splitPct)+" of net box office"+(($o.basis="split") ? ", applies" : ", below the guarantee"); $f.money($o.split)]})
	End if
	$k.push({t: "total"; layout: "money"; c: ["Company share"; $f.money($o.share)]})
	For each ($l; $b.settlementLines.query("kind # :1"; "offTop").orderBy("kind desc, ID"))
		$k.push({t: "row"; layout: "money"; c: [($l.kind="credit" ? "Plus " : "Less ")+$l.label; $f.money($l.kind="credit" ? $l.amount : -$l.amount)]})
	End for each
	$k.push({t: "total"; layout: "money"; c: ["Due to Lantern Lane Theatre Company"; $f.money($o.due)]})
	$k.push({t: "h"; text: "How the takings divide"})
	$k.push({t: "chart"; svg: $scenic.waterfall($o; 523; 360); h: 372})
	$k.push({t: "sign"; left: "For the venue: "+$b.venue.contact; right: "For the company: tour manager"})
	return {title: "Venue settlement"; subtitle: $b.venue.place+" · "+$b.production.title+" · "+$b.dates; blocks: $k; key: String($b.ID); bookingID: $b.ID; productionID: $b.productionID; number: $s.number}

// ------------------------------------------------------------- packing list
Function packing($bookingID : Integer) : Object
	var $b : cs.BookingEntity:=ds.Booking.get($bookingID)
	var $list : 4D.Entity
	var $line : cs.PackingLineEntity
	var $t : Object
	var $f : cs.Fmt:=cs.Fmt.me
	var $k : Collection:=[]
	var $cat; $name; $tick : Text
	var $v : 4D.Entity
	var $scenic : cs.Scenic:=cs.Scenic.new({})
	$scenic:=cs.Scenic.new($scenic.ink())
	cs.Db.me.require($b#Null; "Choose a booking first.")
	$list:=$b.packingList
	cs.Db.me.require($list#Null; "This booking has no packing list yet. Confirm it first.")
	$t:=cs.PackingService.me.totals($list)
	$v:=$list.vehicle=Null ? ds.Vehicle.all().orderBy("volumeM3 desc").first() : $list.vehicle
	$k.push({t: "kpi"; items: [{label: "Pieces"; value: $f.num($t.required)}; {label: "Weight"; value: $f.num($t.weight)+" kg"}; {label: "Volume"; value: $f.dec($t.volume)+" m³"}; {label: "Short"; value: String($t.short)}]})
	$k.push({t: "kv"; label: "Going to"; value: $b.venue.place+", "+$b.venue.address})
	$k.push({t: "kv"; label: "Get-in"; value: $f.longDay($b.startsOn)+", "+String($b.venue.getInFrom; "00")+":00, "+$b.venue.loading})
	$k.push({t: "kv"; label: "Truck"; value: $list.vehicle=Null ? "Not assigned" : ($v.name+" ("+$v.code+")")})
	$k.push({t: "kv"; label: "State"; value: $list.number+", "+$list.status+(($list.loadedBy#"") ? (", loaded by "+$list.loadedBy) : "")})
	$k.push({t: "chart"; svg: $scenic.truck($t; $v; $list.status; 640; 256); h: 210})
	For each ($cat; $t.byCategory.orderBy("weight desc").extract("category"))
		$k.push({t: "h"; text: $cat})
		$k.push({t: "head"; layout: "pack"; c: ["Code"; "Item"; "Needed"; "Packed"; "Weight"; ""]})
		For each ($line; $list.lines.query("asset.category = :1"; $cat).orderBy("asset.name"))
			$name:=$line.asset.name
			If ($line.qtyHired>0)
				$name+=", "+String($line.qtyHired)+" hired"
			End if
			$tick:=($line.qtyPacked>=$line.qtyRequired) ? "✓" : "☐"
			$k.push({t: "row"; layout: "pack"; c: [$line.asset.code; $name; String($line.qtyRequired); String($line.qtyPacked); $f.num($line.qtyRequired*$line.asset.weightKg)+" kg"; $tick]})
		End for each
	End for each
	$k.push({t: "sign"; left: "Loaded by"; right: "Checked at the get-in"})
	return {title: "Packing list"; subtitle: $b.production.title+" · "+$b.venue.place+" · "+$b.dates; blocks: $k; key: String($b.ID); bookingID: $b.ID; productionID: $b.productionID}

// ------------------------------------------------------------- call sheet
Function callSheet($bookingID : Integer; $d : Date) : Object
	var $b : cs.BookingEntity:=ds.Booking.get($bookingID)
	var $k : Collection:=[]
	var $f : cs.Fmt:=cs.Fmt.me
	var $o : Object
	var $p : cs.PerformanceEntity
	var $call; $w : 4D.Entity
	cs.Db.me.require($b#Null; "Choose a booking first.")
	cs.Db.me.require(($d>=$b.startsOn) && ($d<=$b.endsOn); "That day is outside the booking.")
	$k.push({t: "kv"; label: "Venue"; value: $b.venue.place+", "+$b.venue.address})
	$k.push({t: "kv"; label: "House contact"; value: $b.venue.contact+", "+$b.venue.phone})
	$w:=ds.WeatherDay.query("venueID = :1 and onDate = :2"; $b.venueID; $d).first()
	If ($w#Null)
		$k.push({t: "kv"; label: "Weather ("+$w.basis+")"; value: cs.WeatherAPI.new().describe($w.code)+", "+String(Round($w.tMin; 0))+" to "+String(Round($w.tMax; 0))+" °C, wind "+String(Round($w.wind; 0))+" km/h"})
	End if
	$k.push({t: "h"; text: "Running order"})
	$k.push({t: "head"; layout: "call"; c: ["Time"; "What"; "Detail"; "Until"]})
	For each ($o; cs.DayService.me.runningOrder($b; $d))
		$k.push({t: "row"; layout: "call"; c: [$f.clock($o.from); $o.title; $o.lines[0]; $f.clock($o.to)]})
	End for each
	For each ($p; $b.performances.query("onDate = :1 and status # :2"; $d; "cancelled").orderBy("startMin"))
		$k.push({t: "h"; text: $p.startText+" "+$p.kind+": who is called"})
		$k.push({t: "head"; layout: "call"; c: ["Call"; "Name"; "Part or post"; "Note"]})
		For each ($call; $p.calls.orderBy("role.sortOrder"))
			$k.push({t: "row"; layout: "call"; c: [$f.clock($p.startMin-(($call.role.department="Cast") ? 35 : 90)); $call.person=Null ? "NOT COVERED" : $call.person.name; $call.role.name; $call.status="covering" ? "covering" : (($call.status="uncovered") ? "find cover" : "")]})
		End for each
	End for each
	return {title: "Daily call sheet"; subtitle: $f.longDay($d)+" · "+$b.production.title+" · "+$b.venue.city; blocks: $k; key: String($b.ID)+"-"+$f.iso($d); bookingID: $b.ID; productionID: $b.productionID}

// ------------------------------------------------------------- venue comparison
Function comparison($productionID : Integer; $o : Object) : Object
	var $p : 4D.Entity:=ds.Production.get($productionID)
	var $rows : Collection
	var $r; $c : Object
	var $k : Collection:=[]
	var $f : cs.Fmt:=cs.Fmt.me
	var $scenic : cs.Scenic:=cs.Scenic.new({})
	$scenic:=cs.Scenic.new($scenic.ink())
	cs.Db.me.require(($o.venues#Null) && ($o.venues.length>0); "Tick at least one venue to compare.")
	$rows:=cs.VenueService.me.compare($p; $o.venues; $o.from; $o.to)
	$k.push({t: "p"; text: "For "+$p.title+", "+$f.range($o.from; $o.to)+". Stages are drawn to one scale with the set's footprint. Takings are an estimate at 65% houses and a £24 average ticket."})
	$k.push({t: "chart"; svg: $scenic.stagePlans($p; $rows; 750; 420); h: 300})
	For each ($r; $rows)
		$k.push({t: "h"; text: $r.name+", "+$r.city})
		$k.push({t: "kv"; label: "Seats and takings"; value: $f.num($r.capacity)+" seats, "+String($r.shows)+" performances, about "+$f.pounds($r.potential)})
		$k.push({t: "kv"; label: "Getting there"; value: $f.num($r.km)+" km, "+$f.dec($r.hours)+" h at the wheel"+($r.crossing ? ", sea crossing" : "")+", loading: "+$r.loading})
		If ($r.holidays#"none")
			$k.push({t: "kv"; label: "Holidays"; value: $r.holidays})
		End if
		For each ($c; $r.checks.query("level # :1"; "ok"))
			$k.push({t: "kv"; label: $c.level="block" ? "Does not fit" : "Adjust"; value: $c.label+": needs "+$c.need+", has "+$c.has})
		End for each
	End for each
	return {title: "Venue comparison"; subtitle: $p.title+" · "+$f.range($o.from; $o.to); blocks: $k; key: String($p.ID)+"-"+$f.iso($o.from)+"-"+$o.venues.copy().sort().join("."); bookingID: 0; productionID: $p.ID}

// ------------------------------------------------------------- tour book
Function tourBook($productionID : Integer) : Object
	var $p : 4D.Entity:=ds.Production.get($productionID)
	var $k; $stops; $lines : Collection
	var $f : cs.Fmt:=cs.Fmt.me
	var $b : cs.BookingEntity
	var $sel : 4D.EntitySelection
	var $j; $s; $c; $w : 4D.Entity
	var $perf : cs.PerformanceEntity
	var $h : Object
	var $scenic : cs.Scenic:=cs.Scenic.new({})
	var $last : Text
	$scenic:=cs.Scenic.new($scenic.ink())
	cs.Db.me.require($p#Null; "Choose a production.")
	$sel:=ds.Booking.query("productionID = :1 and status in :2 and endsOn >= :3 order by startsOn"; $p.ID; cs.BookingService.me.live(); cs.Fmt.me.today())
	cs.Db.me.require($sel.length>0; $p.title+" has no confirmed dates ahead.")
	$k:=[{t: "cover"; svg: $scenic.proscenium($p.color); title: $p.title; strapline: $p.strapline+" · "+$p.author; dates: "Tour book, "+$f.range($sel.first().startsOn; $sel.last().endsOn)}; {t: "break"}]
	$k.push({t: "h"; text: "Route"})
	$k.push({t: "head"; layout: "route"; c: ["Dates"; "Venue"; "Town"; "Shows"; "km"; "Drive"]})
	$stops:=[]
	For each ($b; $sel)
		$j:=$b.journey
		$k.push({t: "row"; layout: "route"; c: [$f.shortDay($b.startsOn)+" – "+$f.shortDay($b.endsOn); $b.venue.name; $b.venue.city+" ("+$b.venue.country+")"; String($b.performances.query("status # :1"; "cancelled").length); $j=Null ? "—" : $f.num($j.distanceKm); $j=Null ? "—" : ($f.dec($j.driveHours)+" h")]})
		$stops.push({ID: $b.ID; city: $b.venue.city; latitude: $b.venue.latitude; longitude: $b.venue.longitude; status: $b.status; color: $p.color; past: False})
	End for each
	$k.push({t: "chart"; svg: $scenic.routeMap($stops; 0; 523; 360); h: 372})
	For each ($b; $sel)
		$k.push({t: "break"})
		$k.push({t: "h"; text: $b.venue.place+", "+$b.dates})
		$k.push({t: "kv"; label: "Address"; value: $b.venue.address+", "+$b.venue.city+", "+$b.venue.country})
		$k.push({t: "kv"; label: "House contact"; value: $b.venue.contact+", "+$b.venue.phone})
		$k.push({t: "kv"; label: "Get-in"; value: $f.longDay($b.startsOn)+", "+String($b.venue.getInFrom; "00")+":00, "+$b.venue.loading+"; curfew "+String($b.venue.curfew; "00")+":00"})
		$k.push({t: "kv"; label: "Stage"; value: $f.dec($b.venue.stageW)+" × "+$f.dec($b.venue.stageD)+" m, "+$f.dec($b.venue.flyH)+" m high, "+String($b.venue.powerA)+" A"})
		If ($b.venue.notes#"")
			$k.push({t: "kv"; label: "Notes"; value: $b.venue.notes})
		End if
		$j:=$b.journey
		If ($j#Null)
			$k.push({t: "kv"; label: "Truck"; value: "Leaves "+$j.fromPlace+" "+$f.dow($j.departOn)+" at "+String($j.departHour; "00")+":00, "+$f.num($j.distanceKm)+" km"+($j.crossing ? ", sea crossing" : "")+($j.driver=Null ? "" : (", driver "+$j.driver.name))})
		End if
		$lines:=[]
		For each ($s; $b.stays.query("status # :1"; "cancelled"))
			$lines.push($s.hotel+" ("+String($s.rooms)+" rooms)")
		End for each
		$k.push({t: "kv"; label: "Staying at"; value: $lines.length=0 ? "To be booked" : $lines.join(", ")})
		For each ($h; cs.VenueService.me.holidays($b.venue.country; $b.startsOn; $b.endsOn))
			$k.push({t: "kv"; label: "Public holiday"; value: $f.dow($h.onDate)+", "+$h.name+($h.national ? "" : (" ("+$h.regions+")"))})
		End for each
		$w:=ds.WeatherDay.query("venueID = :1 and onDate = :2"; $b.venueID; $b.startsOn).first()
		If ($w#Null)
			$k.push({t: "kv"; label: "Get-in weather"; value: cs.WeatherAPI.new().describe($w.code)+", "+String(Round($w.tMin; 0))+" to "+String(Round($w.tMax; 0))+" °C ("+$w.basis+", Open-Meteo)"})
		End if
		$k.push({t: "h"; text: "Performances"})
		$k.push({t: "head"; layout: "call"; c: ["Time"; "Day"; "Performance"; "Down at"]})
		For each ($perf; $b.performances.query("status # :1"; "cancelled").orderBy("onDate, startMin"))
			$k.push({t: "row"; layout: "call"; c: [$perf.startText; $f.dow($perf.onDate); $perf.kind; $f.clock($perf.startMin+$p.runMinutes+$p.intervalMinutes)]})
		End for each
		$k.push({t: "chart"; svg: $scenic.stageCard($p; cs.VenueService.me.compare($p; [$b.venueID]; $b.startsOn; $b.endsOn).first(); 523; 182); h: 190})
	End for each
	$k.push({t: "break"})
	$k.push({t: "h"; text: "The company"})
	$k.push({t: "head"; layout: "call"; c: ["Code"; "Name"; "Part or post"; "Telephone"]})
	For each ($c; ds.Casting.query("role.productionID = :1 and priority = 1"; $p.ID).orderBy("role.sortOrder"))
		$k.push({t: "row"; layout: "call"; c: [$c.person.code; $c.person.name; $c.role.name; $c.person.phone]})
	End for each
	return {title: "Tour book"; subtitle: $p.title+" · "+$p.strapline; blocks: $k; key: String($p.ID); bookingID: 0; productionID: $p.ID}
