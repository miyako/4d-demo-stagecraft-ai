// Load: the packing list of the selected booking and the truck it goes on.
property main : cs.MainController

Class constructor($main : cs.MainController)
	This.main:=$main
	Form.lines:=[]
	Form.depts:=[]
	Form.dd_vehicle:={values: []; ids: []; index: 0}

Function load()
	var $b : cs.BookingEntity:=This.main.booking
	var $list; $v : 4D.Entity
	var $l : cs.PackingLineEntity
	var $s : cs.Scenic:=This.main.scenic
	var $f : cs.Fmt:=cs.Fmt.me
	var $t; $o; $c : Object
	var $name; $keep : Text
	$c:=This.main.theme.c
	Form.lines:=[]
	Form.depts:=[]
	$keep:=Form.dd_vehicle.index>=0 ? String(Form.dd_vehicle.values.length>0 ? Form.dd_vehicle.values[Form.dd_vehicle.index] : "") : ""
	Form.dd_vehicle:={values: []; ids: []; index: 0}
	For each ($v; ds.Vehicle.all().orderBy("volumeM3 desc"))
		Form.dd_vehicle.values.push($v.name)
		Form.dd_vehicle.ids.push($v.ID)
	End for each
	$list:=$b=Null ? Null : $b.packingList
	For each ($name; ["btn_realloc"; "btn_hire"; "btn_pack"; "btn_packAll"])
		OBJECT SET ENABLED(*; $name; ($list#Null) && (["open"; "packed"].indexOf($list.status)>=0))
	End for each
	OBJECT SET ENABLED(*; "btn_plPrint"; $list#Null)
	OBJECT SET ENABLED(*; "btn_load"; ($list#Null) && ((["open"; "packed"].indexOf($list.status)>=0) || (($list.status="loaded") && ($b.startsOn>$f.today()))))
	OBJECT SET TITLE(*; "btn_load"; ($list#Null) && ($list.status="loaded") ? "Unload the truck" : "Load the truck")
	If ($list=Null)
		Form.plTitle:=($b#Null) && ($b.status="pencilled") ? "A pencil has no packing list yet: confirm the booking first" : "No packing list for this booking"
		Form.loadText:=""
		Form.truckPic:=$s.picture($s.truck({}; Null; ""; 516; 262))
		return 
	End if
	For each ($l; $list.lines.orderBy("asset.code"))
		$o:={ID: $l.ID; name: $l.asset.name; category: $l.asset.category; need: $l.qtyRequired; stock: $l.qtyAllocated; hired: $l.qtyHired; packed: $l.qtyPacked; meta: {stroke: $c.text}}
		Case of
			: ($l.shortfall>0)
				$o.state:=String($l.shortfall)+" short"+(($l.asset.qtyRepair>0) ? (", "+String($l.asset.qtyRepair)+" in repair") : "")
				$o.meta:={stroke: $c.bad}
			: ($l.qtyPacked>=$l.qtyRequired)
				$o.state:="ticked"
				$o.meta:={stroke: $c.good}
			Else
				$o.state:="to pack"
		End case
		Form.lines.push($o)
	End for each
	If ($list.vehicle#Null)
		$keep:=$list.vehicle.name
	End if
	If (Form.dd_vehicle.values.indexOf($keep)>=0)
		Form.dd_vehicle.index:=Form.dd_vehicle.values.indexOf($keep)
	End if
	$t:=cs.PackingService.me.totals($list)
	For each ($o; $t.byCategory.orderBy("weight desc"))
		$o.weightText:=$f.num($o.weight)+" kg"
		$o.volumeText:=$f.dec($o.volume)+" m³"
		Form.depts.push($o)
	End for each
	Form.plTitle:=$list.number+" for "+$b.venue.place+": "+$list.status+", "+String($t.packed)+" of "+String($t.required)+" pieces ticked"+($t.short>0 ? (", "+String($t.short)+" short") : "")
	$v:=ds.Vehicle.get(Form.dd_vehicle.ids[Form.dd_vehicle.index])
	Form.truckPic:=$s.picture($s.truck($t; $v; $list.status; 516; 262))
	Case of
		: ($list.status="loaded")
			Form.loadText:="Loaded on "+$f.dow($list.loadedOn)+" by "+Lowercase($list.loadedBy)+"."
		: ($list.status="returned")
			Form.loadText:="Back in stock after the run."
		: ($t.volume>$v.volumeM3) || ($t.weight>$v.payloadKg)
			Form.loadText:=$v.name+" is too small for this load."
		Else
			Form.loadText:=$v.name+" has room: "+$f.dec($v.volumeM3-$t.volume)+" m³ and "+$f.num($v.payloadKg-$t.weight)+" kg to spare."
	End case

Function handle($n : Text; $e : Object)
	Case of
		: ($n="dd_vehicle")
			This.load()
		: ($n="btn_kitNew")
			This.main.edit("stock"; 0)
		: ($n="btn_kitEdit")
			If (Form.lines_item=Null)
				This.main.say("Choose a line of the packing list first. Find lists everything in stock."; True)
			Else
				This.main.edit("stock"; ds.PackingLine.get(Form.lines_item.ID).assetID)
			End if
		: ($n="btn_realloc")
			This.reallocate()
		: ($n="btn_hire")
			This.hire()
		: ($n="btn_pack") || (($n="lb_lines") && ($e.code=On Double Clicked))
			If (Form.lines_item=Null)
				This.main.say("Choose a line first."; True)
			Else
				// a second click takes the tick off again
				This.main.done(cs.PackingService.me.pack(Form.lines_item.ID; Form.lines_item.packed>=Form.lines_item.need ? 0 : Form.lines_item.need); Form.lines_item.name+(Form.lines_item.packed>=Form.lines_item.need ? " unpacked." : " ticked."))
			End if
		: ($n="btn_packAll")
			This.packAll()
		: ($n="btn_load")
			If (This.main.booking.packingList.status="loaded")
				This.unloadTruck()
			Else
				This.loadTruck()
			End if
		: ($n="btn_plPrint")
			This.main.issueAndPrint("Packing list"; This.main.bookingID; {})
	End case

Function listID() : Integer
	return This.main.booking.packingList.ID

Function reallocate() : Object
	var $r : Object:=cs.PackingService.me.reallocate(This.listID())
	This.main.done($r; $r.success ? ($r.found>0 ? (cs.Fmt.me.plural($r.found; "piece"; "pieces")+" found in stock.") : "Nothing more is free on these dates.") : "")
	return $r

Function hire() : Object
	var $l : cs.PackingLineEntity
	var $r : Object:={success: False; message: "Nothing is missing on this list."}
	var $cost; $n : Integer
	For each ($l; This.main.booking.packingList.lines)
		If ($l.shortfall>0)
			$r:=cs.PackingService.me.hire($l.ID)
			If ($r.success)
				$cost+=$r.cost
				$n+=$r.hired
			End if
		End if
	End for each
	This.main.done($r; cs.Fmt.me.plural($n; "piece"; "pieces")+" hired for "+cs.Fmt.me.money($cost)+", charged to this booking.")
	return $r

Function packAll() : Object
	var $r : Object:=cs.PackingService.me.packAll(This.listID())
	This.main.done($r; $r.success ? ($r.status="packed" ? "Everything is ticked. The truck can be loaded." : "Ticked what is here; some lines are still short.") : "")
	return $r

Function loadTruck() : Object
	var $r : Object:=cs.PackingService.me.load(This.listID(); Form.dd_vehicle.ids[Form.dd_vehicle.index]; "Stage crew")
	This.main.done($r; "Loaded. The list is closed until the kit comes back.")
	return $r

Function unloadTruck() : Object
	var $r : Object:=cs.PackingService.me.unload(This.listID())
	This.main.done($r; "Unloaded. The list can be changed again.")
	return $r
