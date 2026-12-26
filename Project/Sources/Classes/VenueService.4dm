// Venue suitability and side-by-side comparison.
shared singleton Class constructor()

// Technical fit of a production on a stage, saved or still being typed: [{label; need; has; level}] level ok, warn or block
Function fit($p : 4D.Entity; $v : Object) : Collection
	var $f : cs.Fmt:=cs.Fmt.me
	return [\
		{label: "Stage width"; need: $f.dec($p.stageW)+" m"; has: $f.dec($v.stageW)+" m"; level: $v.stageW>=$p.stageW ? "ok" : "block"}; \
		{label: "Stage depth"; need: $f.dec($p.stageD)+" m"; has: $f.dec($v.stageD)+" m"; level: $v.stageD>=$p.stageD ? "ok" : "block"}; \
		{label: "Flying height"; need: $f.dec($p.flyH)+" m"; has: $f.dec($v.flyH)+" m"; level: $v.flyH>=$p.flyH ? "ok" : ($v.flyH>=($p.flyH-1) ? "warn" : "block")}; \
		{label: "Power"; need: String($p.powerA)+" A"; has: String($v.powerA)+" A"; level: $v.powerA>=$p.powerA ? "ok" : "warn"}]

Function worst($checks : Collection) : Text
	If ($checks.query("level = :1"; "block").length>0)
		return "block"
	End if
	return $checks.query("level = :1"; "warn").length>0 ? "warn" : "ok"

// Everything a tour booker weighs up, for each candidate venue
Function compare($p : 4D.Entity; $venueIDs : Collection; $from : Date; $to : Date) : Collection
	var $out : Collection:=[]
	var $id : Integer
	var $v : cs.VenueEntity
	var $prev : cs.BookingEntity
	var $leg; $o; $w : Object
	var $shows : Integer
	var $h : Collection
	$prev:=cs.LogisticsService.me.neighbour($p.ID; $from; $to; True; 0)
	$shows:=cs.BookingService.me.schedule($p; $from; $to).length
	For each ($id; $venueIDs)
		$v:=ds.Venue.get($id)
		If ($v#Null)
			$o:={ID: $v.ID; name: $v.name; city: $v.city; country: $v.country; capacity: $v.capacity; stageW: $v.stageW; stageD: $v.stageD; loading: $v.loading}
			$o.checks:=This.fit($p; $v)
			$o.level:=This.worst($o.checks)
			$leg:=cs.LogisticsService.me.leg($prev=Null ? ds.Venue.query("code = :1"; "BASE").first() : $prev.venue; $v)
			$o.km:=$leg.km
			$o.hours:=$leg.hours
			$o.crossing:=$leg.crossing
			$o.shows:=$shows
			// gross potential at 65% houses and a £24 average ticket, for comparison only
			$o.potential:=Round($v.capacity*$shows*0.65*2400; 0)
			$h:=This.holidays($v.country; $from; $to)
			$o.holidays:=$h.length=0 ? "none" : $h.extract("name").join(", ")
			$o.taken:=ds.Booking.query("venueID = :1 and status in :2 and startsOn <= :3 and endsOn >= :4 and productionID # :5"; $v.ID; ["confirmed"; "played"; "settled"]; $to; $from; $p.ID).length>0
			$out.push($o)
		End if
	End for each
	return $out

Function holidays($country : Text; $from : Date; $to : Date) : Collection
	return ds.PublicHoliday.query("country = :1 and onDate >= :2 and onDate <= :3 order by onDate"; $country; $from; $to).toCollection("onDate,name,localName,national,regions")
