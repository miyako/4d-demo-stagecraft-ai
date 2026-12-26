// What happens on one day of a booking, minute by minute, and what still needs a decision.
shared singleton Class constructor()

// [{from; to; title; lines; kind}] kind: in, show, out, free
Function runningOrder($b : cs.BookingEntity; $d : Date) : Collection
	var $out : Collection:=[]
	var $p : cs.PerformanceEntity
	var $prod : 4D.Entity
	var $f : cs.Fmt:=cs.Fmt.me
	var $in; $down; $half : Integer
	var $last : 4D.Entity
	If (($b=Null) || ($d<$b.startsOn) || ($d>$b.endsOn))
		return $out
	End if
	$prod:=$b.production
	If ($d=$b.startsOn)
		$in:=$b.venue.getInFrom*60
		$out.push({from: $in; to: $in+($prod.getInHours*60); title: "Get-in"; lines: ["Truck to "+Lowercase($b.venue.loading); "Fit-up, "+String($prod.getInHours)+" hours"]; kind: "in"})
		$out.push({from: $in+($prod.getInHours*60); to: $in+(($prod.getInHours+2)*60); title: "Focus and sound check"; lines: ["Lighting focus, then company on stage"]; kind: "in"})
	End if
	For each ($p; $b.performances.query("onDate = :1 and status # :2"; $d; "cancelled").orderBy("startMin"))
		$down:=$p.startMin+$prod.runMinutes+$prod.intervalMinutes
		$half:=$p.startMin-35
		$out.push({from: $half; to: $down; title: $f.clock($p.startMin)+"  Curtain up"; lines: ["Half "+$f.clock($half)+" · beginners "+$f.clock($p.startMin-5); $p.kind+(($prod.intervalMinutes>0) ? (" · interval "+$f.clock($p.startMin+($prod.runMinutes\2))) : ""); "Curtain down "+$f.clock($down)]; kind: "show"; performanceID: $p.ID; gaps: $p.uncovered.length})
	End for each
	$last:=$b.performances.query("status # :1"; "cancelled").orderBy("onDate desc, startMin desc").first()
	If (($last#Null) && ($last.onDate=$d))
		$down:=$last.startMin+$prod.runMinutes+$prod.intervalMinutes+15
		$out.push({from: $down; to: $down+($prod.getOutHours*60); title: "Get-out"; lines: ["Strike and load, "+String($prod.getOutHours)+" hours"]; kind: "out"})
	End if
	return $out

// Things that need a decision, most urgent first: [{level; what; where; page; bookingID}]
Function attention() : Collection
	var $out : Collection:=[]
	var $b : cs.BookingEntity
	var $today : Date:=cs.Fmt.me.today()
	var $f : cs.Fmt:=cs.Fmt.me
	var $calls : 4D.EntitySelection
	var $call; $w : 4D.Entity
	var $t; $l : Object
	var $n; $days : Integer
	For each ($b; ds.Booking.query("status = :1 and startsOn <= :2 order by startsOn"; "confirmed"; $today+45))
		$days:=$b.startsOn-$today
		$calls:=ds.CastCall.query("performance.bookingID = :1 and status = :2 and role.required = true and performance.status = :3"; $b.ID; "uncovered"; "scheduled")
		If ($calls.length>0)
			$call:=$calls.orderBy("performance.onDate").first()
			$out.push({rank: 1; level: "stop"; what: $f.plural($calls.length; "gap"; "gaps")+": "+$call.role.name+" from "+$f.shortDay($call.performance.onDate); where: $b.venue.city; page: 3; bookingID: $b.ID})
		End if
		If ($b.endsOn<$today)
			$out.push({rank: 2; level: "standby"; what: "Close the booking: the run has ended"; where: $b.venue.city; page: 1; bookingID: $b.ID})
		Else
			$t:=cs.PackingService.me.totals($b.packingList)
			If (($t.short>0) && ($days<=28))
				$out.push({rank: 3; level: "stop"; what: $f.plural($t.short; "item"; "items")+" short on the packing list"; where: $b.venue.city; page: 4; bookingID: $b.ID})
			End if
			If (($days>=0) && ($days<=21))
				$n:=cs.LogisticsService.me.roomNightsNeeded($b)-cs.LogisticsService.me.roomNightsBooked($b)
				If ($n>0)
					$out.push({rank: 4; level: $days<=10 ? "stop" : "standby"; what: "Beds: "+String($n)+" room-nights missing"; where: $b.venue.city; page: 5; bookingID: $b.ID})
				End if
				If (($b.journey#Null) && ($b.journey.driver=Null))
					$out.push({rank: 5; level: "standby"; what: "No driver for the truck on "+$f.shortDay($b.journey.departOn); where: $b.venue.city; page: 2; bookingID: $b.ID})
				End if
			End if
			For each ($l; cs.VenueService.me.holidays($b.venue.country; $b.startsOn; $b.endsOn).query("national = true"))
				$out.push({rank: 7; level: "standby"; what: $l.name+", "+$f.shortDay($l.onDate)+": check staffing rates"; where: $b.venue.city; page: 2; bookingID: $b.ID})
			End for each
			$w:=ds.WeatherDay.query("venueID = :1 and onDate = :2 and basis = :3"; $b.venueID; $b.startsOn; "forecast").first()
			If (($w#Null) && (cs.WeatherAPI.new().risk($w)#""))
				$out.push({rank: 6; level: "standby"; what: "Get-in: "+cs.WeatherAPI.new().risk($w); where: $b.venue.city; page: 1; bookingID: $b.ID})
			End if
		End if
	End for each
	For each ($b; ds.Booking.query("status = :1 order by endsOn"; "played"))
		$out.push({rank: 2; level: "standby"; what: "Settle with the venue"; where: $b.venue.city; page: 6; bookingID: $b.ID})
	End for each
	For each ($b; ds.Booking.query("status = :1"; "settled"))
		If (cs.SettlementService.me.isStale($b))
			$out.push({rank: 2; level: "stop"; what: "Settlement changed since it was issued"; where: $b.venue.city; page: 6; bookingID: $b.ID})
		End if
	End for each
	For each ($b; ds.Booking.query("status = :1 and startsOn >= :2 and startsOn <= :3 order by startsOn"; "pencilled"; $today; $today+30))
		$out.push({rank: 6; level: "standby"; what: "Pencil starts in "+$f.plural($b.startsOn-$today; "day"; "days")+": confirm or release"; where: $b.venue.city; page: 5; bookingID: $b.ID})
	End for each
	return $out.orderBy("rank asc")
