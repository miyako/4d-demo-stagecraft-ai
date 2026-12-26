Class extends Entity

Function get isLive() : Boolean
	return ["confirmed"; "played"; "settled"].indexOf(This.status)>=0

Function get dates() : Text
	return cs.Fmt.me.range(This.startsOn; This.endsOn)

Function get dealText() : Text
	var $f : cs.Fmt:=cs.Fmt.me
	Case of
		: (This.dealType="guarantee")
			return "Guarantee "+$f.pounds(This.guarantee)
		: (This.dealType="split")
			return $f.pct(This.splitPct)+" of net box office"
		: (This.dealType="versus")
			return $f.pounds(This.guarantee)+" or "+$f.pct(This.splitPct)+" of net, whichever is greater"
	End case
	return ""

Function get label() : Text
	return This.number+" · "+This.venue.name+", "+This.venue.city

// The house and running times that apply: as they were on the night once the booking is closed,
// so that later changes to the venue or the production leave it alone.
Function get terms() : Object
	var $v; $p : 4D.Entity
	If (This.asPlayed#Null)
		return This.asPlayed
	End if
	$v:=This.venue
	$p:=This.production
	return {seats: $v.capacity; getInFrom: $v.getInFrom; loading: $v.loading; runMinutes: $p.runMinutes; intervalMinutes: $p.intervalMinutes; getInHours: $p.getInHours; getOutHours: $p.getOutHours}

Function get packingList() : cs.PackingListEntity
	return This.packingLists.query("status # :1"; "released").first()

Function get journey() : cs.JourneyEntity
	return This.journeys.query("status # :1"; "cancelled").first()
