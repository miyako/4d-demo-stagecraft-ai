// The life of a booking: pencilled → confirmed → played → settled, or cancelled.
shared singleton Class constructor()

Function live() : Collection
	return ["confirmed"; "played"; "settled"]

// Performance pattern of a production: [{onDate; startMin; kind}]
Function schedule($p : 4D.Entity; $from : Date; $to : Date) : Collection
	var $out : Collection:=[]
	var $d : Date
	var $n; $i : Integer
	For ($i; 0; $to-$from)
		$d:=$from+$i
		$n:=Day number($d)  // 1 Sunday … 7 Saturday
		Case of
			: ($p.pattern="family")
				Case of
					: ($i=0)
						// get-in day
					: (($n=1) || ($n=7))
						$out.push({onDate: $d; startMin: 660; kind: "Family matinee"})
						$out.push({onDate: $d; startMin: 900; kind: "Family matinee"})
					Else
						$out.push({onDate: $d; startMin: 630; kind: "Schools"})
						If ($n=6)
							$out.push({onDate: $d; startMin: 1110; kind: "Early evening"})
						End if
				End case
			: ($n=1)
				// no Sunday performances
			Else
				If (($n=7) && ($i>0) && ($p.pattern#"studio"))
					$out.push({onDate: $d; startMin: 870; kind: "Matinee"})
				End if
				If (($i>0) || ($p.getInHours<=6))
					$out.push({onDate: $d; startMin: 1170; kind: "Evening"})
				End if
		End case
	End for
	return $out

// Every reason to hesitate: [{level: block|warn|info; text}]
Function checks($b : cs.BookingEntity) : Collection
	var $out : Collection:=[]
	var $o : cs.BookingEntity
	var $c; $go; $h; $slot : Object
	var $prev; $next : cs.BookingEntity
	var $p : 4D.Entity:=$b.production
	var $v : cs.VenueEntity:=$b.venue
	var $f : cs.Fmt:=cs.Fmt.me
	var $map : Object
	var $key; $seen : Text
	var $gaps : Integer
	For each ($o; ds.Booking.query("productionID = :1 and status in :2 and startsOn <= :3 and endsOn >= :4 and ID # :5"; $b.productionID; This.live(); $b.endsOn; $b.startsOn; $b.ID))
		$out.push({level: "block"; text: $p.title+" already plays "+$o.venue.place+" ("+$o.dates+")."})
	End for each
	For each ($o; ds.Booking.query("venueID = :1 and status in :2 and startsOn <= :3 and endsOn >= :4 and ID # :5 and productionID # :6"; $b.venueID; This.live(); $b.endsOn; $b.startsOn; $b.ID; $b.productionID))
		$out.push({level: "block"; text: $v.name+" is taken by "+$o.production.title+" ("+$o.dates+")."})
	End for each
	For each ($c; cs.VenueService.me.fit($p; $v))
		If ($c.level#"ok")
			$out.push({level: $c.level; text: $c.label+": the show needs "+$c.need+", the venue has "+$c.has+"."})
		End if
	End for each
	$prev:=cs.LogisticsService.me.neighbour($b.productionID; $b.startsOn; $b.endsOn; True; $b.ID)
	If ($prev#Null)
		$go:=cs.LogisticsService.me.feasible($prev.venue; $prev.endsOn; $p.getOutHours; $v; $b.startsOn)
		If (Not($go.ok))
			$out.push({level: "block"; text: "The trucks cannot get here from "+$prev.venue.city+" in time: "+$f.dec($go.elapsed)+" h needed, "+$f.dec($go.gap)+" h available."})
		End if
	End if
	$next:=cs.LogisticsService.me.neighbour($b.productionID; $b.startsOn; $b.endsOn; False; $b.ID)
	If ($next#Null)
		$go:=cs.LogisticsService.me.feasible($v; $b.endsOn; $p.getOutHours; $next.venue; $next.startsOn)
		If (Not($go.ok))
			$out.push({level: "block"; text: "The trucks cannot reach "+$next.venue.city+" afterwards: "+$f.dec($go.elapsed)+" h needed, "+$f.dec($go.gap)+" h available."})
		End if
	End if
	If (["pencilled"].indexOf($b.status)>=0)
		For each ($slot; This.schedule($p; $b.startsOn; $b.endsOn))
			If ($seen#$f.iso($slot.onDate))
				$seen:=$f.iso($slot.onDate)
				$map:=cs.CompanyService.me.assignment($b.productionID; $slot.onDate; [])
				For each ($key; $map)
					If (($map[$key]=0) && (ds.Role.get(Num($key)).required))
						$gaps+=1
					End if
				End for each
			End if
		End for each
		If ($gaps>0)
			$out.push({level: "warn"; text: $f.plural($gaps; "required call has"; "required calls have")+" no available person."})
		End if
	End if
	For each ($h; cs.VenueService.me.holidays($v.country; $b.startsOn; $b.endsOn))
		$out.push({level: "warn"; text: "Public holiday on "+$f.dow($h.onDate)+": "+$h.name+($h.national ? "." : (" ("+$h.regions+")."))})
	End for each
	For each ($o; ds.Booking.query("status = :1 and productionID = :2 and startsOn <= :3 and endsOn >= :4 and ID # :5"; "pencilled"; $b.productionID; $b.endsOn; $b.startsOn; $b.ID))
		$out.push({level: "info"; text: "Confirming releases the pencil at "+$o.venue.place+" ("+$o.dates+")."})
	End for each
	return $out

// ------------------------------------------------------------- pencil
Function pencil($data : Object) : Object
	return cs.Db.me.atomic(This; This._pencil; [$data])

Function _pencil($data : Object) : Object
	var $b : cs.BookingEntity
	var $p; $v : 4D.Entity
	$p:=ds.Production.get($data.productionID)
	$v:=ds.Venue.get($data.venueID)
	cs.Db.me.require($p#Null; "Choose a production.")
	cs.Db.me.require(Not($p.retired); $p.title+" is retired. Bring it back before booking it.")
	cs.Db.me.require(($v#Null) && ($v.code#"BASE"); "Choose a venue.")
	cs.Db.me.require(Not($v.retired); $v.name+" is retired. Bring it back before booking it.")
	cs.Db.me.require(($data.startsOn#!00-00-00!) && ($data.endsOn>=$data.startsOn); "The last day must be on or after the first day.")
	cs.Db.me.require(($data.endsOn-$data.startsOn)<21; "A single booking cannot run for more than three weeks.")
	cs.Db.me.require(["guarantee"; "split"; "versus"].indexOf($data.dealType)>=0; "Choose a deal type.")
	cs.Db.me.require((Num($data.splitPct)>=0) && (Num($data.splitPct)<=100); "The split must be between 0 and 100%.")
	cs.Db.me.require(($data.dealType="split") || (Num($data.guarantee)>0); "This deal needs a guarantee.")
	cs.Db.me.require(($data.dealType="guarantee") || (Num($data.splitPct)>0); "This deal needs a percentage.")
	cs.Db.me.require(ds.Booking.query("productionID = :1 and venueID = :2 and startsOn = :3 and status # :4"; $p.ID; $v.ID; $data.startsOn; "cancelled").length=0; $p.title+" is already pencilled or booked at "+$v.name+" from that date.")
	$b:=ds.Booking.new()
	$b.number:=cs.Db.me.nextNumber("booking"; "BK")
	$b.production:=$p
	$b.venue:=$v
	$b.status:="pencilled"
	$b.startsOn:=$data.startsOn
	$b.endsOn:=$data.endsOn
	$b.dealType:=$data.dealType
	$b.guarantee:=Num($data.guarantee)
	$b.splitPct:=Num($data.splitPct)
	$b.vatPct:=($v.country="GB") ? 20 : (($v.country="NL") ? 9 : 0)
	$b.avgTicket:=Num($data.avgTicket)=0 ? 2400 : $data.avgTicket
	$b.targetPct:=65
	$b.notes:=String($data.notes)="null" ? "" : String($data.notes)
	$b.revision:=1
	$b.pencilRank:=1+ds.Booking.query("status = :1 and startsOn <= :2 and endsOn >= :3 and (productionID = :4 or venueID = :5)"; "pencilled"; $b.endsOn; $b.startsOn; $p.ID; $v.ID).length
	cs.Db.me.save($b)
	cs.Db.me.audit("Booking"; $b.ID; "pencilled"; ""; "pencilled"; $b.number+" "+$v.place+" "+$b.dates)
	return {bookingID: $b.ID; number: $b.number; rank: $b.pencilRank}

// ------------------------------------------------------------- confirm
// One transaction: contract state, performances, cast calls, packing list, journeys, released pencils.
Function confirm($bookingID : Integer) : Object
	return cs.Db.me.atomic(This; This._confirm; [$bookingID])

Function _confirm($bookingID : Integer) : Object
	var $b : cs.BookingEntity:=ds.Booking.get($bookingID)
	var $o : cs.BookingEntity
	var $slot : Object
	var $blocks : Collection
	var $perf : cs.PerformanceEntity
	var $n; $released : Integer
	cs.Db.me.require($b#Null; "Choose a booking first.")
	cs.Db.me.require($b.status="pencilled"; $b.number+" is "+$b.status+"; only a pencil can be confirmed.")
	$blocks:=This.checks($b).query("level = :1"; "block")
	cs.Db.me.require($blocks.length=0; $blocks.length=0 ? "" : $blocks.extract("text").join(" "))
	$b.status:="confirmed"
	$b.confirmedOn:=cs.Fmt.me.today()
	cs.Db.me.save($b)
	For each ($slot; This.schedule($b.production; $b.startsOn; $b.endsOn))
		$perf:=ds.Performance.new()
		$perf.booking:=$b
		$perf.onDate:=$slot.onDate
		$perf.startMin:=$slot.startMin
		$perf.kind:=$slot.kind
		$perf.status:="scheduled"
		cs.Db.me.save($perf)
		cs.CompanyService.me.castPerformance($perf)
		$n+=1
	End for each
	cs.Db.me.require($n>0; "These dates leave no day to perform after the get-in.")
	cs.PackingService.me.createList($b)
	cs.LogisticsService.me.planJourney($b)
	cs.LogisticsService.me.replanAround($b)
	For each ($o; ds.Booking.query("status = :1 and productionID = :2 and startsOn <= :3 and endsOn >= :4 and ID # :5"; "pencilled"; $b.productionID; $b.endsOn; $b.startsOn; $b.ID))
		$o.status:="cancelled"
		$o.cancelledOn:=cs.Fmt.me.today()
		$o.cancelReason:="Released: "+$b.number+" confirmed"
		cs.Db.me.save($o)
		cs.Db.me.audit("Booking"; $o.ID; "pencil released"; "pencilled"; "cancelled"; $o.cancelReason)
		$released+=1
	End for each
	cs.Db.me.audit("Booking"; $b.ID; "confirmed"; "pencilled"; "confirmed"; $b.number+", "+String($n)+" performances")
	return {bookingID: $b.ID; performances: $n; released: $released}

// ------------------------------------------------------------- cancel
Function cancel($bookingID : Integer; $reason : Text) : Object
	return cs.Db.me.atomic(This; This._cancel; [$bookingID; $reason])

Function _cancel($bookingID : Integer; $reason : Text) : Object
	var $b : cs.BookingEntity:=ds.Booking.get($bookingID)
	var $from : Text
	var $p; $call; $list; $line; $j; $stay; $c : 4D.Entity
	cs.Db.me.require($b#Null; "Choose a booking first.")
	cs.Db.me.require(["pencilled"; "confirmed"].indexOf($b.status)>=0; $b.number+" is "+$b.status+" and can no longer be cancelled.")
	cs.Db.me.require($reason#""; "Give a reason for the cancellation.")
	cs.Db.me.require($b.performances.query("status = :1"; "played").length=0; "Performances have already been played.")
	$list:=$b.packingList
	cs.Db.me.require(($list=Null) || ($list.status#"loaded"); "The truck is already loaded for this booking. Unload it first.")
	$from:=$b.status
	For each ($p; $b.performances)
		$p.status:="cancelled"
		cs.Db.me.save($p)
		For each ($call; $p.calls)
			$call.status:="released"
			cs.Db.me.save($call)
		End for each
	End for each
	If ($list#Null)
		For each ($line; $list.lines)
			$line.qtyAllocated:=0
			$line.qtyPacked:=0
			cs.Db.me.save($line)
		End for each
		$list.status:="released"
		cs.Db.me.save($list)
	End if
	$j:=$b.journey
	If ($j#Null)
		$j.status:="cancelled"
		cs.Db.me.save($j)
	End if
	// rooms and hired kit are given back, and what they cost is reversed
	For each ($stay; $b.stays.query("status # :1"; "cancelled"))
		$stay.status:="cancelled"
		cs.Db.me.save($stay)
	End for each
	For each ($c; ds.Cost.query("bookingID = :1 and dedupeKey in :2"; $b.ID; ["stay-@"; "hire-@"]))
		If (ds.Cost.query("reversesID = :1"; $c.ID).length=0)
			cs.SettlementService.me._reverseCost($c.ID)
		End if
	End for each
	$b.status:="cancelled"
	$b.cancelledOn:=cs.Fmt.me.today()
	$b.cancelReason:=$reason
	cs.Db.me.save($b)
	cs.LogisticsService.me.replanAround($b)
	cs.Db.me.audit("Booking"; $b.ID; "cancelled"; $from; "cancelled"; $reason)
	return {bookingID: $b.ID}

// Closed bookings from before terms were kept: note them now, ahead of a change to venue or production
Function freeze($bookings : 4D.EntitySelection)
	var $b : cs.BookingEntity
	For each ($b; $bookings.query("status in :1"; ["played"; "settled"]))
		If ($b.asPlayed=Null)
			$b.asPlayed:=$b.terms
			cs.Db.me.save($b)
		End if
	End for each

// ------------------------------------------------------------- played
Function markPlayed($bookingID : Integer) : Object
	return cs.Db.me.atomic(This; This._markPlayed; [$bookingID])

Function _markPlayed($bookingID : Integer) : Object
	var $b : cs.BookingEntity:=ds.Booking.get($bookingID)
	var $p : cs.PerformanceEntity
	var $call; $list; $j : 4D.Entity
	cs.Db.me.require($b#Null; "Choose a booking first.")
	cs.Db.me.require($b.status="confirmed"; $b.number+" is "+$b.status+".")
	cs.Db.me.require($b.endsOn<cs.Fmt.me.today(); "The last performance is on "+cs.Fmt.me.day($b.endsOn)+".")
	For each ($p; $b.performances.query("status = :1"; "scheduled"))
		For each ($call; $p.uncovered)
			cs.Db.me.require(Not($call.role.required); $call.role.name+" was not covered on "+cs.Fmt.me.dow($p.onDate)+". Correct the calls first.")
		End for each
		$p.status:="played"
		cs.Db.me.save($p)
	End for each
	$list:=$b.packingList
	If ($list#Null)
		$list.status:="returned"
		cs.Db.me.save($list)
	End if
	$j:=$b.journey
	If ($j#Null)
		$j.status:="arrived"
		cs.Db.me.save($j)
	End if
	$b.asPlayed:=$b.terms
	$b.status:="played"
	$b.playedOn:=cs.Fmt.me.today()
	cs.Db.me.save($b)
	cs.Db.me.audit("Booking"; $b.ID; "played"; "confirmed"; "played"; $b.number)
	return {bookingID: $b.ID}

// ------------------------------------------------------------- readiness
// Five cue lights: [{key; label; state: go|standby|stop|off; done; total; text}]
Function readiness($b : cs.BookingEntity) : Collection
	var $out : Collection:=[]
	var $calls : 4D.EntitySelection
	var $gaps; $total; $need; $have : Integer
	var $t : Object
	var $list; $j : 4D.Entity
	var $f : cs.Fmt:=cs.Fmt.me
	var $state; $text : Text
	If ($b=Null)
		return $out
	End if
	$out.push({key: "paper"; label: "Contract"; page: 5; state: $b.isLive ? "go" : ($b.status="pencilled" ? "standby" : "off"); text: $b.isLive ? ("Confirmed "+$f.shortDay($b.confirmedOn)) : ($b.status="pencilled" ? ("Pencil no. "+String($b.pencilRank)) : "Cancelled")})
	If (Not($b.isLive))
		$out.push({key: "people"; label: "Company"; page: 3; state: "off"; text: "Not called yet"})
		$out.push({key: "kit"; label: "Kit"; page: 4; state: "off"; text: "No packing list"})
		$out.push({key: "travel"; label: "Trucks"; page: 2; state: "off"; text: "No journey"})
		$out.push({key: "beds"; label: "Beds"; page: 5; state: "off"; text: "No rooms"})
		return $out
	End if
	$calls:=ds.CastCall.query("performance.bookingID = :1"; $b.ID)
	$total:=$calls.length
	$gaps:=$calls.query("status = :1 and role.required = true"; "uncovered").length
	$out.push({key: "people"; label: "Company"; page: 3; state: $gaps=0 ? "go" : "stop"; text: $gaps=0 ? (String($total)+" calls filled") : $f.plural($gaps; "gap in the cast"; "gaps in the cast")})
	$list:=$b.packingList
	$t:=cs.PackingService.me.totals($list)
	Case of
		: ($list=Null)
			$state:="stop"
			$text:="No packing list"
		: ($t.short>0)
			$state:="stop"
			$text:=$f.plural($t.short; "item short"; "items short")
		: ($list.status="open")
			$state:="standby"
			$text:=String($t.packed)+" of "+String($t.required)+" packed"
		Else
			$state:="go"
			$text:=$list.status="packed" ? "Packed, not loaded" : ($list.status="loaded" ? "Loaded" : "Returned")
	End case
	$out.push({key: "kit"; label: "Kit"; page: 4; state: $state; text: $text})
	$j:=$b.journey
	Case of
		: ($j=Null)
			$state:="stop"
			$text:="No journey"
		: ($j.status="arrived")
			$state:="go"
			$text:="Arrived"
		: ($j.driver=Null)
			$state:="standby"
			$text:="No driver yet"
		Else
			$state:="go"
			$text:="Leaves "+$f.dow($j.departOn)+" "+String($j.departHour; "00")+":00"
	End case
	$out.push({key: "travel"; label: "Trucks"; page: 2; state: $state; text: $text})
	$need:=cs.LogisticsService.me.roomNightsNeeded($b)
	$have:=cs.LogisticsService.me.roomNightsBooked($b)
	$out.push({key: "beds"; label: "Beds"; page: 5; state: $have>=$need ? "go" : ($have>0 ? "standby" : "stop"); text: $have>=$need ? "Everyone housed" : (String($have)+" of "+String($need)+" room-nights")})
	return $out

// ------------------------------------------------------------- preview
// What a new pencil would run into, for the dialog. Nothing is saved.
Function previewText($productionID : Integer; $venueID : Integer; $from : Date; $to : Date) : Text
	var $b : cs.BookingEntity
	var $lines : Collection
	If (($from=!00-00-00!) || ($to<$from) || (($to-$from)>20))
		return "Choose a get-in day and a last performance within three weeks."
	End if
	$b:=ds.Booking.new()
	$b.productionID:=$productionID
	$b.venueID:=$venueID
	$b.startsOn:=$from
	$b.endsOn:=$to
	$b.status:="pencilled"
	$lines:=This.checks($b).map(Formula(($1.value.level="block" ? "Stops it: " : "Note: ")+$1.value.text))
	return String(This.schedule($b.production; $from; $to).length)+" performances. "+($lines.length=0 ? "Nothing stands in the way." : $lines.slice(0; 4).join("\n"))
