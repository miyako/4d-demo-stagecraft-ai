// What an edit does to confirmed bookings: a picture of each before and after, and the differences
// in words. Both pictures are taken inside the transaction of the save, so nothing is estimated.
shared singleton Class constructor()

// Confirmed bookings of these productions that are still running or to come
Function ofProductions($ids : Collection) : Collection
	return ds.Booking.query("status = :1 and endsOn >= :2 and productionID in :3 order by startsOn"; "confirmed"; cs.Fmt.me.today(); $ids).toCollection("ID").extract("ID")

Function ofVenue($venueID : Integer) : Collection
	var $out : Collection:=[]
	var $b; $next : cs.BookingEntity
	For each ($b; ds.Booking.query("status = :1 and endsOn >= :2 and venueID = :3 order by startsOn"; "confirmed"; cs.Fmt.me.today(); $venueID))
		$out.push($b.ID)
		// the road to the next town starts here
		$next:=cs.LogisticsService.me.neighbour($b.productionID; $b.startsOn; $b.endsOn; False; $b.ID)
		If ($next#Null)
			$out.push($next.ID)
		End if
	End for each
	return $out.distinct()

Function ofAsset($assetID : Integer) : Collection
	return ds.Booking.query("status = :1 and endsOn >= :2 and packingLists.lines.assetID = :3 order by startsOn"; "confirmed"; cs.Fmt.me.today(); $assetID).toCollection("ID").extract("ID")

Function picture($ids : Collection) : Collection
	var $out : Collection:=[]
	var $id : Integer
	For each ($id; $ids)
		$out.push(This.one(ds.Booking.get($id)))
	End for each
	return $out

Function one($b : cs.BookingEntity) : Object
	var $o; $c; $t : Object
	var $f : cs.Fmt:=cs.Fmt.me
	var $list; $j; $first : 4D.Entity
	var $big : 4D.EntitySelection
	var $key : Text
	$o:={label: $b.venue.city+", "+$b.dates; who: {}; gaps: []; warnings: []; late: False; tooBig: False}
	For each ($c; ds.CastCall.query("performance.bookingID = :1 and performance.status = :2"; $b.ID; "scheduled").toCollection("performanceID,roleID,personID,status,role.name,role.required"))
		$key:=String($c.performanceID)+"-"+String($c.roleID)
		$o.who[$key]:=$f.ref($c.personID)
		If (($c.status="uncovered") && $c.role.required)
			$o.gaps.push($c.role.name)
		End if
	End for each
	$list:=ds.PackingList.query("bookingID = :1 and status # :2"; $b.ID; "released").first()
	$t:=cs.PackingService.me.totals($list)
	$o.pieces:=$t.required
	$o.short:=$t.short
	$o.list:=$list=Null ? "" : $list.status
	If (($list#Null) && ($list.status#"loaded"))
		$big:=ds.Vehicle.query("payloadKg >= :1 and volumeM3 >= :2"; $t.weight; $t.volume)
		$o.tooBig:=($big.length=0)
	End if
	For each ($c; cs.BookingService.me.checks($b).query("level # :1"; "info"))
		$o.warnings.push($c.text)
	End for each
	$o.beds:=$f.most(0; cs.LogisticsService.me.roomNightsNeeded($b)-cs.LogisticsService.me.roomNightsBooked($b))
	$j:=ds.Journey.query("bookingID = :1 and status # :2"; $b.ID; "cancelled").first()
	$o.driver:=$j=Null ? 0 : $f.ref($j.driverID)
	$o.leaves:=$j=Null ? "" : ($f.dow($j.departOn)+" at "+String($j.departHour; "00")+":00")
	$first:=$b.performances.query("status = :1 and onDate = :2"; "scheduled"; $b.startsOn).orderBy("startMin").first()
	If ($first#Null)
		$o.late:=(($b.venue.getInFrom+$b.production.getInHours)*60)>($first.startMin-35)
	End if
	return $o

// One line per booking that differs
Function compare($before : Collection; $after : Collection) : Collection
	var $out : Collection:=[]
	var $f : cs.Fmt:=cs.Fmt.me
	var $i; $moved; $called; $gone : Integer
	var $a; $z : Object
	var $say : Collection
	var $key; $text : Text
	For ($i; 0; $before.length-1)
		$a:=$before[$i]
		$z:=$after[$i]
		$say:=[]
		$moved:=0
		$called:=0
		$gone:=0
		For each ($key; $z.who)
			Case of
				: ($a.who[$key]=Null)
					$called+=1
				: ($a.who[$key]#$z.who[$key])
					$moved+=1
			End case
		End for each
		For each ($key; $a.who)
			If ($z.who[$key]=Null)
				$gone+=1
			End if
		End for each
		If ($called>0)
			$say.push($f.plural($called; "new call"; "new calls"))
		End if
		If ($gone>0)
			$say.push($f.plural($gone; "call"; "calls")+" dropped")
		End if
		If ($moved>0)
			$say.push($f.plural($moved; "call"; "calls")+" recast")
		End if
		Case of
			: ($z.gaps.length>$a.gaps.length)
				$say.push($f.plural($z.gaps.length-$a.gaps.length; "new gap"; "new gaps")+" without cover ("+$z.gaps.distinct().join(", ")+")")
			: ($z.gaps.length<$a.gaps.length)
				$say.push($f.plural($a.gaps.length-$z.gaps.length; "gap"; "gaps")+" closed")
		End case
		If ($z.pieces#$a.pieces)
			$say.push("packing list "+String($a.pieces)+" → "+$f.plural($z.pieces; "piece"; "pieces"))
		End if
		Case of
			: ($z.short>$a.short)
				$say.push($f.plural($z.short-$a.short; "more piece"; "more pieces")+" short")
			: ($z.short<$a.short)
				$say.push($f.plural($a.short-$z.short; "short piece"; "short pieces")+" found")
		End case
		If (($a.list="packed") && ($z.list="open"))
			$say.push("the packed list is open again")
		End if
		If ($z.tooBig && Not($a.tooBig))
			$say.push("the load no longer fits any truck")
		End if
		If ($z.late && Not($a.late))
			$say.push("the get-in now runs into the first performance")
		End if
		If ($z.leaves#$a.leaves)
			$say.push("the truck leaves "+$z.leaves+", not "+$a.leaves)
		End if
		If (($a.driver#0) && ($z.driver=0))
			$say.push("the truck loses its driver")
		End if
		If ($z.beds>$a.beds)
			$say.push(String($z.beds-$a.beds)+" more room-nights to find")
		End if
		For each ($text; $z.warnings)
			If ($a.warnings.indexOf($text)<0)
				$say.push($text)
			End if
		End for each
		If ($say.length>0)
			$out.push($z.label+": "+$say.join("; "))
		End if
	End for
	return $out
