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

Function get packingList() : cs.PackingListEntity
	return This.packingLists.query("status # :1"; "released").first()

Function get journey() : cs.JourneyEntity
	return This.journeys.query("status # :1"; "cancelled").first()
