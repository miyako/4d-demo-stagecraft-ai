// Equipment packing lists: shared stock is allocated once, shortages are hired, trucks are loaded within limits.
shared singleton Class constructor()

// Units of an asset free for this booking. Kit travels with its production, so only lists of
// other productions whose dates overlap (one day each side for the drive) compete for it.
Function free($asset : 4D.Entity; $b : cs.BookingEntity) : Integer
	var $used : Integer
	$used:=ds.PackingLine.query("assetID = :1 and packingList.status in :2 and packingList.booking.productionID # :3 and packingList.booking.startsOn <= :4 and packingList.booking.endsOn >= :5"; $asset.ID; ["open"; "packed"; "loaded"]; $b.productionID; $b.endsOn+1; $b.startsOn-1).sum("qtyAllocated")
	return cs.Fmt.me.most(0; $asset.qtyOwned-$asset.qtyRepair-$used)

Function createList($b : cs.BookingEntity) : cs.PackingListEntity
	var $list; $line : 4D.Entity
	var $m : 4D.Entity
	$list:=ds.PackingList.new()
	$list.number:=cs.Db.me.nextNumber("packing"; "PL")
	$list.booking:=$b
	$list.status:="open"
	cs.Db.me.save($list)
	For each ($m; $b.production.manifest)
		$line:=ds.PackingLine.new()
		$line.packingList:=$list
		$line.asset:=$m.asset
		$line.qtyRequired:=$m.qty
		$line.qtyAllocated:=cs.Fmt.me.least($m.qty; This.free($m.asset; $b))
		cs.Db.me.save($line)
	End for each
	return $list

// Tries again to fill shortages from stock, for example after another tour returns its kit
Function reallocate($listID : Integer) : Object
	return cs.Db.me.atomic(This; This._reallocate; [$listID])

Function _reallocate($listID : Integer) : Object
	var $list : 4D.Entity:=ds.PackingList.get($listID)
	var $line : cs.PackingLineEntity
	var $extra; $n : Integer
	cs.Db.me.require($list#Null; "This booking has no packing list.")
	cs.Db.me.require($list.status="open"; "Only an open list can be reallocated.")
	For each ($line; $list.lines)
		If ($line.shortfall>0)
			$extra:=cs.Fmt.me.least($line.shortfall; This.free($line.asset; $list.booking)-$line.qtyAllocated)
			If ($extra>0)
				$line.qtyAllocated:=$line.qtyAllocated+$extra
				cs.Db.me.save($line)
				$n+=$extra
			End if
		End if
	End for each
	return {found: $n}

Function hire($lineID : Integer) : Object
	return cs.Db.me.atomic(This; This._hire; [$lineID])

Function _hire($lineID : Integer) : Object
	var $line : cs.PackingLineEntity:=ds.PackingLine.get($lineID)
	var $b : cs.BookingEntity
	var $c : 4D.Entity
	var $qty; $days : Integer
	cs.Db.me.require($line#Null; "Choose a line with a shortage.")
	cs.Db.me.require($line.packingList.status="open"; "This list is already "+$line.packingList.status+".")
	$qty:=$line.shortfall
	cs.Db.me.require($qty>0; "Nothing is missing on this line.")
	$b:=$line.packingList.booking
	$days:=$b.endsOn-$b.startsOn+1
	$line.qtyHired:=$line.qtyHired+$qty
	cs.Db.me.save($line)
	$c:=ds.Cost.new()
	$c.booking:=$b
	$c.category:="Hire"
	$c.description:=String($qty)+" × "+$line.asset.name+", "+String($days)+" days"
	$c.amount:=$qty*$days*$line.asset.hireDay
	$c.onDate:=cs.Fmt.me.today()
	$c.dedupeKey:="hire-"+String($line.ID)+"-"+String($line.qtyHired)
	cs.Db.me.save($c)
	cs.Db.me.audit("PackingList"; $line.packingListID; "hired in"; ""; ""; $c.description)
	return {hired: $qty; cost: $c.amount; description: $c.description}

Function pack($lineID : Integer; $qty : Integer) : Object
	return cs.Db.me.atomic(This; This._pack; [$lineID; $qty])

Function _pack($lineID : Integer; $qty : Integer) : Object
	var $line : cs.PackingLineEntity:=ds.PackingLine.get($lineID)
	var $have : Integer
	cs.Db.me.require($line#Null; "Choose a line first.")
	cs.Db.me.require(["open"; "packed"].indexOf($line.packingList.status)>=0; "The truck has gone: this list is "+$line.packingList.status+".")
	$have:=$line.qtyAllocated+$line.qtyHired
	cs.Db.me.require($qty>=0; "A packed quantity cannot be negative.")
	cs.Db.me.require($qty<=$have; "Only "+String($have)+" × "+$line.asset.name+" are available to pack.")
	cs.Db.me.require($qty<=$line.qtyRequired; "The show needs only "+String($line.qtyRequired)+".")
	$line.qtyPacked:=$qty
	cs.Db.me.save($line)
	This._refresh($line.packingListID)
	return {packed: $qty}

// Checks off everything that is physically there
Function packAll($listID : Integer) : Object
	return cs.Db.me.atomic(This; This._packAll; [$listID])

Function _packAll($listID : Integer) : Object
	var $list : 4D.Entity:=ds.PackingList.get($listID)
	var $line : cs.PackingLineEntity
	cs.Db.me.require($list#Null; "This booking has no packing list.")
	cs.Db.me.require($list.status="open"; "This list is already "+$list.status+".")
	For each ($line; $list.lines)
		$line.qtyPacked:=cs.Fmt.me.least($line.qtyRequired; $line.qtyAllocated+$line.qtyHired)
		cs.Db.me.save($line)
	End for each
	This._refresh($listID)
	return {status: ds.PackingList.get($listID).status}

Function _refresh($listID : Integer)
	var $list : 4D.Entity:=ds.PackingList.get($listID)
	var $line : 4D.Entity
	var $state : Text:="packed"
	For each ($line; ds.PackingLine.query("packingListID = :1"; $listID))
		If ($line.qtyPacked<$line.qtyRequired)
			$state:="open"
		End if
	End for each
	If ($list.status#$state)
		$list.status:=$state
		cs.Db.me.save($list)
	End if

// {weight; volume; required; packed; short; byCategory:[{category; volume; weight}]}
Function totals($list : 4D.Entity) : Object
	var $o : Object:={weight: 0; volume: 0; required: 0; packed: 0; short: 0; byCategory: []}
	var $line : cs.PackingLineEntity
	var $cat : Object
	If ($list=Null)
		return $o
	End if
	For each ($line; $list.lines)
		$o.required+=$line.qtyRequired
		$o.packed+=$line.qtyPacked
		$o.short+=$line.shortfall
		$o.weight+=$line.qtyRequired*$line.weightEach
		$o.volume+=$line.qtyRequired*$line.volumeEach
		$cat:=$o.byCategory.query("category = :1"; $line.asset.category).first()
		If ($cat=Null)
			$cat:={category: $line.asset.category; volume: 0; weight: 0; pieces: 0}
			$o.byCategory.push($cat)
		End if
		$cat.volume+=$line.qtyRequired*$line.volumeEach
		$cat.weight+=$line.qtyRequired*$line.weightEach
		$cat.pieces+=$line.qtyRequired
	End for each
	return $o

Function load($listID : Integer; $vehicleID : Integer; $by : Text) : Object
	return cs.Db.me.atomic(This; This._load; [$listID; $vehicleID; $by])

Function _load($listID : Integer; $vehicleID : Integer; $by : Text) : Object
	var $list : 4D.Entity:=ds.PackingList.get($listID)
	var $v : 4D.Entity:=ds.Vehicle.get($vehicleID)
	var $t : Object
	var $other : 4D.Entity
	var $b : cs.BookingEntity
	var $j : 4D.Entity
	cs.Db.me.require($list#Null; "This booking has no packing list.")
	cs.Db.me.require($v#Null; "Choose a truck first.")
	cs.Db.me.require($list.status#"loaded"; "This list is already loaded.")
	cs.Db.me.require($list.status="packed"; "The list is not complete: pack or hire everything first.")
	$t:=This.totals($list)
	cs.Db.me.require($t.weight<=$v.payloadKg; $v.name+" carries "+cs.Fmt.me.num($v.payloadKg)+" kg; this load weighs "+cs.Fmt.me.num($t.weight)+" kg.")
	cs.Db.me.require($t.volume<=$v.volumeM3; $v.name+" holds "+cs.Fmt.me.dec($v.volumeM3)+" m³; this load needs "+cs.Fmt.me.dec($t.volume)+" m³.")
	$b:=$list.booking
	$other:=ds.PackingList.query("vehicleID = :1 and status = :2 and ID # :3 and booking.productionID # :4 and booking.startsOn <= :5 and booking.endsOn >= :6"; $v.ID; "loaded"; $list.ID; $b.productionID; $b.endsOn+1; $b.startsOn-1).first()
	cs.Db.me.require($other=Null; $v.name+" is out with another production on these dates.")
	$list.vehicle:=$v
	$list.status:="loaded"
	$list.loadedOn:=cs.Fmt.me.today()
	$list.loadedBy:=$by
	cs.Db.me.save($list)
	This.freeze($list)
	$j:=$b.journey
	If ($j#Null)
		$j.vehicle:=$v
		cs.Db.me.save($j)
	End if
	cs.Db.me.audit("PackingList"; $list.ID; "loaded"; "packed"; "loaded"; $list.number+" on "+$v.name)
	return {listID: $list.ID}

// Takes the load off again, as long as the truck has not left for the get-in
Function unload($listID : Integer) : Object
	return cs.Db.me.atomic(This; This._unload; [$listID])

Function _unload($listID : Integer) : Object
	var $line : cs.PackingLineEntity
	var $list : 4D.Entity:=ds.PackingList.get($listID)
	cs.Db.me.require($list#Null; "This booking has no packing list.")
	cs.Db.me.require($list.status="loaded"; "This list is not loaded.")
	cs.Db.me.require($list.booking.startsOn>cs.Fmt.me.today(); "The get-in has begun: the load stays with the show.")
	For each ($line; $list.lines)
		$line.unitWeight:=0
		$line.unitVolume:=0
		cs.Db.me.save($line)
	End for each
	$list.vehicle:=Null
	$list.status:="packed"
	$list.loadedOn:=!00-00-00!
	$list.loadedBy:=""
	cs.Db.me.save($list)
	cs.Db.me.audit("PackingList"; $list.ID; "unloaded"; "loaded"; "packed"; $list.number)
	return {listID: $list.ID}

// Notes the weights a truck was loaded with, unless that has been done
Function freeze($list : 4D.Entity)
	var $line : cs.PackingLineEntity
	For each ($line; $list.lines)
		If (Not($line.isFrozen))
			$line.unitWeight:=$line.asset.weightKg
			$line.unitVolume:=$line.asset.volumeM3
			cs.Db.me.save($line)
		End if
	End for each

// ------------------------------------------------------------- after an edit
// Lists that can still change: confirmed bookings whose truck has not been loaded, first date first
Function openLists() : 4D.EntitySelection
	return ds.PackingList.query("status in :1 and booking.status = :2 order by booking.startsOn"; ["open"; "packed"]; "confirmed")

// Brings the open lists of a production in line with its kit list, for the equipment named.
// Loaded lists stay as they were loaded; the answer says how many of those there are.
Function syncKit($productionID : Integer; $assetIDs : Collection) : Integer
	var $list : 4D.Entity
	var $assetID; $qty : Integer
	var $line : cs.PackingLineEntity
	For each ($list; This.openLists().query("booking.productionID = :1"; $productionID).orderBy("booking.startsOn"))
		For each ($assetID; $assetIDs)
			$qty:=Num(ds.ManifestLine.query("productionID = :1 and assetID = :2"; $productionID; $assetID).sum("qty"))
			$line:=ds.PackingLine.query("packingListID = :1 and assetID = :2"; $list.ID; $assetID).first()
			If (($line=Null) && ($qty>0))
				$line:=ds.PackingLine.new()
				$line.packingListID:=$list.ID
				$line.assetID:=$assetID
			End if
			If ($line#Null)
				If (($qty=0) && ($line.qtyHired=0))
					cs.Db.me.drop(ds.PackingLine.query("ID = :1"; $line.ID))
				Else
					$line.qtyRequired:=$qty
					This._allot($line; $list.booking)
				End if
			End if
		End for each
		This._refresh($list.ID)
	End for each
	return ds.PackingList.query("status = :1 and booking.status = :2 and booking.productionID = :3"; "loaded"; "confirmed"; $productionID).length

// Shares out an item again after the number in stock has changed
Function recount($assetID : Integer)
	var $list : 4D.Entity
	var $line : cs.PackingLineEntity
	For each ($list; This.openLists().query("lines.assetID = :1"; $assetID).orderBy("booking.startsOn"))
		For each ($line; ds.PackingLine.query("packingListID = :1 and assetID = :2"; $list.ID; $assetID))
			This._allot($line; $list.booking)
		End for each
		This._refresh($list.ID)
	End for each

// What stock can give, after what is already hired; ticks never exceed what is there
Function _allot($line : cs.PackingLineEntity; $b : cs.BookingEntity)
	var $f : cs.Fmt:=cs.Fmt.me
	$line.qtyAllocated:=$f.most(0; $f.least($line.qtyRequired-$line.qtyHired; This.free(ds.Asset.get($line.assetID); $b)))
	$line.qtyPacked:=$f.least($line.qtyPacked; $f.least($line.qtyRequired; $line.qtyAllocated+$line.qtyHired))
	cs.Db.me.save($line)
