// The demonstration season. It is replayed through the same services the interface uses, with the
// working date moving forward, so every seeded record obeys the application's own rules.
Class constructor()

Function season() : Object
	return JSON Parse(File("/RESOURCES/seed/season.json").getText(); Is object)

Function isSeeded() : Boolean
	return ds.AppMeta.query("metaKey = :1"; "seedVersion").length>0

// Fills an empty data file. A data file that holds anything is left alone.
Function ensure() : Object
	If (This.isSeeded())
		return {success: True; created: False; message: "The data file is already set up."}
	End if
	If (ds.Production.all().length>0)
		return {success: True; created: False; message: "This data file holds other records; nothing was added."}
	End if
	var $r : Object
	$r:=cs.Db.me.atomic(This; This.build; [])
	$r.created:=$r.success
	return $r

// Deletes the season and builds it again. All or nothing: a failure keeps the old records.
Function reset() : Object
	return cs.Db.me.atomic(This; This._reset; [])

Function _reset() : Object
	var $t : Text
	For each ($t; ["CastCall"; "Performance"; "PackingLine"; "PackingList"; "Journey"; "Stay"; "Cost"; "SettlementLine"; "Settlement"; "IssuedDocument"; "Booking"; "Absence"; "Casting"; "Role"; "Contract"; "Person"; "ManifestLine"; "Asset"; "BudgetLine"; "WeatherDay"; "NearbyPlace"; "Production"; "Venue"; "Vehicle"; "PublicHoliday"; "AuditEntry"; "Counter"; "AppMeta"])
		cs.Db.me.drop(ds[$t].all())
	End for each
	return This.build()

Function must($r : Object) : Object
	cs.Db.me.require($r.success; "Seed: "+String($r.message)+" ["+String($r.trace)+"]")
	return $r

Function setToday($d : Date)
	var $m : 4D.Entity
	$m:=ds.AppMeta.query("metaKey = :1"; "workingDate").first()
	If ($m=Null)
		$m:=ds.AppMeta.new()
		$m.metaKey:="workingDate"
	End if
	$m.metaValue:=cs.Fmt.me.iso($d)
	cs.Db.me.save($m)

Function build() : Object
	var $s; $o; $prod; $who; $venue; $asset : Object
	var $e; $x : 4D.Entity
	var $f : cs.Fmt:=cs.Fmt.me
	var $k; $code : Text
	var $n; $i : Integer
	var $b : cs.BookingEntity
	var $made : Collection:=[]
	var $final : Date
	$s:=This.season()
	$final:=$f.fromIso(String($s.workingDate))
	If (Value type($s.workingDate)=Is date)
		$final:=$s.workingDate
	End if
	$prod:={}
	$who:={}
	$venue:={}
	$asset:={}
	For each ($o; $s.productions)
		$e:=ds.Production.new()
		$e.fromObject($o)
		$e.openedOn:=This.asDate($o.openedOn)
		$e.closesOn:=This.asDate($o.closesOn)
		$e.status:=$e.closesOn<$final ? "closed" : "touring"
		cs.Db.me.save($e)
		$k:=$o.code
		$prod[$k]:=$e.ID
	End for each
	For each ($o; $s.venues)
		$n+=1
		$e:=ds.Venue.new()
		$e.fromObject($o)
		$e.phone:="01632 960 "+String(100+$n)
		$e.geoSource:="Seed, town centre"
		cs.Db.me.save($e)
		$k:=$o.code
		$venue[$k]:=$e.ID
	End for each
	$n:=0
	For each ($o; $s.people)
		$n+=1
		$e:=ds.Person.new()
		$e.code:=$o.code
		$e.name:=$o.name
		$e.kind:=$o.kind
		$e.skills:=$o.skills
		$e.homeTown:=$o.homeTown
		$e.licence:=$o.licence
		$e.active:=True
		$e.email:=Lowercase(Replace string($o.name; " "; "."))+"@example.com"
		$e.phone:="07700 900 "+String(100+$n)
		cs.Db.me.save($e)
		$k:=$o.code
		$who[$k]:=$e.ID
		$code:=$o.production
		$x:=ds.Contract.new()
		$x.number:="CT-"+String($n; "0000")
		$x.personID:=$e.ID
		$x.productionID:=$prod[$code]
		$x.startsOn:=This.asDate($s.contracts[$code][0])
		$x.endsOn:=This.asDate($s.contracts[$code][1])
		$x.weeklyFee:=$o.fee
		$x.perDiem:=$o.perDiem
		$x.status:="signed"
		cs.Db.me.save($x)
	End for each
	$n:=0
	For each ($o; $s.roles)
		$n+=1
		$e:=ds.Role.new()
		$k:=$o.production
		$e.productionID:=$prod[$k]
		$e.name:=$o.name
		$e.department:=$o.department
		$e.required:=($o.required=1)
		$e.sortOrder:=$n
		cs.Db.me.save($e)
		$i:=0
		For each ($code; Split string($o.people; " "))
			$i+=1
			$x:=ds.Casting.new()
			$x.roleID:=$e.ID
			$x.personID:=$who[$code]
			$x.priority:=$i
			cs.Db.me.save($x)
		End for each
	End for each
	For each ($o; $s.assets)
		$n+=1
		$e:=ds.Asset.new()
		$e.code:=$o.code
		$e.name:=$o.name
		$e.category:=$o.category
		$e.qtyOwned:=$o.owned
		$e.weightKg:=$o.weightKg
		$e.volumeM3:=$o.volumeM3
		$e.hireDay:=$o.hireDay
		cs.Db.me.save($e)
		$k:=$o.code
		$asset[$k]:=$e.ID
		For each ($code; ["SALT"; "MIDW"; "HOUR"])
			If (Num($o[$code])>0)
				$x:=ds.ManifestLine.new()
				$x.productionID:=$prod[$code]
				$x.assetID:=$e.ID
				$x.qty:=$o[$code]
				$x.loadOrder:=$n
				cs.Db.me.save($x)
			End if
		End for each
	End for each
	For each ($o; $s.vehicles)
		$e:=ds.Vehicle.new()
		$e.fromObject($o)
		cs.Db.me.save($e)
	End for each
	This.loadFixtures()
	// the season itself
	For each ($o; $s.bookings)
		This.setToday(This.asDate($o.startsOn)-75)
		If (This.asDate($o.startsOn)-75>$final)
			This.setToday($final)
		End if
		$o.bookingID:=This.playBooking($o; $s; $prod; $venue; $who; $final)
	End for each
	This.setToday($final)
	For each ($o; $s.assets.query("repairNow > 0"))
		$e:=ds.Asset.query("code = :1"; $o.code).first()
		$e.qtyRepair:=$o.repairNow
		cs.Db.me.save($e)
	End for each
	// lists of future bookings are drawn up against today's stock
	For each ($o; $s.bookings.query("until = :1 or until = :2"; "ready"; "confirmed"))
		$b:=ds.Booking.get($o.bookingID)
		This.rebuildList($b)
	End for each
	For each ($o; $s.people.query("reason # :1"; ""))
		$k:=$o.code
		This.must(cs.CompanyService.me.recordAbsence($who[$k]; This.asDate($o.absentFrom); This.asDate($o.absentTo); $o.reason))
	End for each
	This.budget($s)
	$e:=ds.AppMeta.new()
	$e.metaKey:="seedVersion"
	$e.metaValue:=String($s.version)
	cs.Db.me.save($e)
	return {bookings: $s.bookings.length; message: "The demonstration season is ready."}

Function asDate($v : Variant) : Date
	return Value type($v)=Is date ? $v : cs.Fmt.me.fromIso(String($v))

Function rebuildList($b : cs.BookingEntity)
	var $l : cs.PackingLineEntity
	For each ($l; $b.packingList.lines)
		$l.qtyAllocated:=0
		cs.Db.me.save($l)
	End for each
	For each ($l; $b.packingList.lines)
		$l.qtyAllocated:=cs.Fmt.me.least($l.qtyRequired; cs.PackingService.me.free($l.asset; $b))
		cs.Db.me.save($l)
	End for each

Function playBooking($o : Object; $s : Object; $prod : Object; $venue : Object; $who : Object; $final : Date) : Integer
	var $id; $i; $rooms; $n; $sold; $comps : Integer
	var $pk; $vk; $vehicle; $driver; $h1; $h2 : Text
	var $from; $to : Date
	var $b : cs.BookingEntity
	var $p : cs.PerformanceEntity
	var $line : cs.PackingLineEntity
	var $fig : Object
	var $rank : Integer
	$pk:=$o.production
	$vk:=$o.venue
	$from:=This.asDate($o.startsOn)
	$to:=This.asDate($o.endsOn)
	$rank:=["cancelled"; "pencilled"; "confirmed"; "ready"; "resident"; "played"; "settled"].indexOf($o.until)
	$id:=This.must(cs.BookingService.me.pencil({productionID: $prod[$pk]; venueID: $venue[$vk]; startsOn: $from; endsOn: $to; dealType: $o.deal; guarantee: $o.guarantee; splitPct: $o.split; avgTicket: $o.ticket; notes: ""})).bookingID
	If ($rank=0)
		This.must(cs.BookingService.me.confirm($id))
		This.setToday($from-50)
		This.must(cs.BookingService.me.cancel($id; "Venue closed for roof repairs"))
	End if
	If ($rank<2)
		return $id
	End if
	This.must(cs.BookingService.me.confirm($id))
	$b:=ds.Booking.get($id)
	This.must(cs.SettlementService.me.addCost($id; "Travel"; "Fuel, tolls and ferries, "+cs.Fmt.me.num($b.journey.distanceKm)+" km"; Round(($b.journey.distanceKm*115)+($b.journey.crossing ? 98000 : 9000); 0); "travel-"+String($id)))
	This.must(cs.SettlementService.me.addCost($id; "Marketing"; "Print and local advertising, "+$b.venue.city; 60000+($b.venue.capacity*100); "marketing-"+String($id)))
	If ($rank<3)
		return $id
	End if
	// a week or so before: beds, driver, kit
	This.setToday(($from-9)>$final ? $final : ($from-9))
	$vehicle:=$s.trucks[$pk][0]
	$driver:=$s.trucks[$pk][1]
	$rooms:=cs.LogisticsService.me.headcount($b)
	$h1:=$s.hotels[$id%$s.hotels.length]
	$h2:=$s.hotels[($id+3)%$s.hotels.length]
	This.must(cs.LogisticsService.me.bookStay($id; $h1; Int($rooms/2); 6200; "Seed"; ""))
	If ($rank<4)
		return $id  // the second half of the rooms is still to be booked
	End if
	This.must(cs.LogisticsService.me.bookStay($id; $h2; $rooms-Int($rooms/2); 5800; "Seed"; ""))
	This.must(cs.LogisticsService.me.assignDriver($b.journey.ID; $who[$driver]))
	For each ($line; $b.packingList.lines)
		If ($line.shortfall>0)
			This.must(cs.PackingService.me.hire($line.ID))
		End if
	End for each
	This.setToday(($from-1)>$final ? $final : ($from-1))
	This.must(cs.PackingService.me.packAll($b.packingList.ID))
	This.must(cs.PackingService.me.load($b.packingList.ID; ds.Vehicle.query("code = :1"; $vehicle).first().ID; "Stage crew"))
	// box office, day by day, up to the working date
	For each ($p; $b.performances.orderBy("onDate, startMin"))
		$i+=1
		If ($p.onDate<$final)
			This.setToday($p.onDate)
			$sold:=Round($b.venue.capacity*(($o.house+((($id*7)+($i*13))%19)-9)/100); 0)
			$comps:=4+(($id+$i)%7)
			This.must(cs.SettlementService.me.recordReturns($p.ID; cs.Fmt.me.least($sold; $b.venue.capacity-$comps); $comps; $sold*$o.ticket))
			If ($rank=4)
				$p.reload()
				$p.status:="played"
				cs.Db.me.save($p)
			End if
		End if
	End for each
	If ($rank<5)
		return $id
	End if
	This.setToday($to+2)
	This.must(cs.BookingService.me.markPlayed($id))
	This.must(cs.SettlementService.me.addLine($id; "offTop"; "Card and booking fees"; Round(Num($b.performances.sum("gross"))*0.02; 0)))
	This.must(cs.SettlementService.me.addLine($id; "recharge"; "Local crew, get-in and get-out"; 42000+(($id%5)*3500)))
	If ($rank<6)
		return $id
	End if
	This.setToday($to+2+($id%2))
	$fig:=cs.SettlementService.me.figures(ds.Booking.get($id))
	This.must(cs.SettlementService.me.issue($id; ""))
	This.must(cs.SettlementService.me.addCost($id; "Royalties"; "Writer's royalty, 8% of net box office"; Round($fig.net*0.08; 0); "royalty-"+String($id)))
	return $id

// Budgets are set as the plan would have been: a little above or below what was ordered
Function budget($s : Object)
	var $p; $e : 4D.Entity
	var $row; $factor : Object
	$factor:={Wages: 1.03; Travel: 0.94; Accommodation: 1.6; Hire: 3; Marketing: 1.35; Royalties: 2.2}
	For each ($p; ds.Production.all())
		For each ($row; cs.SettlementService.me.budget($p.ID))
			$e:=ds.BudgetLine.new()
			$e.productionID:=$p.ID
			$e.category:=$row.category
			$e.planned:=Round((($row.actual+$row.committed)*($p.status="closed" ? 1.02 : $factor[$row.category]))/50000; 0)*50000
			If ($e.planned<150000)
				$e.planned:=150000
			End if
			cs.Db.me.save($e)
		End for each
	End for each

// Recorded answers of the public APIs, so a first start needs no network
Function loadFixtures()
	var $j; $set : Object
	var $v : 4D.Entity
	$j:=JSON Parse(File("/RESOURCES/fixtures/holidays.json").getText(); Is object)
	For each ($set; $j.sets)
		cs.HolidayAPI.new().store($set.country; $set.year; cs.HolidayAPI.new().parse($set.country; $set.body); This.stamp($j.fetchedAt))
	End for each
	$j:=JSON Parse(File("/RESOURCES/fixtures/weather.json").getText(); Is object)
	For each ($set; $j.sets)
		$v:=ds.Venue.query("code = :1"; $set.venue).first()
		cs.WeatherAPI.new().store($v.ID; cs.WeatherAPI.new().shiftYear(cs.WeatherAPI.new().parse($set.body)); $j.basis; This.stamp($j.fetchedAt))
	End for each
	$j:=JSON Parse(File("/RESOURCES/fixtures/nearby.json").getText(); Is object)
	For each ($set; $j.sets)
		$v:=ds.Venue.query("code = :1"; $set.venue).first()
		cs.PlaceAPI.new().storeNearby($v.ID; cs.PlaceAPI.new().parseNearby($set.body; $v.latitude; $v.longitude); This.stamp($j.fetchedAt))
	End for each

Function stamp($v : Variant) : Text
	return Value type($v)=Is date ? cs.Fmt.me.iso($v) : String($v)
