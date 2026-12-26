// The venue page of the editor, with the stage drawn to scale while it is typed.
property main : cs.EditDialog

Class constructor($main : cs.EditDialog)
	This.main:=$main

Function hint() : Text
	return "The stage, position and get-in hour count for confirmed bookings to come: you see the effects before anything is saved. Played and settled bookings keep the house they were played in."

Function load()
	var $c : Collection:=cs.VenueRecord.me.countries()
	var $b : cs.BookingEntity
	var $shows : 4D.EntitySelection
	Form.dd_country:=This.main.choices($c.extract("name"); $c.extract("code"); Form.d.country)
	Form.vbook:=[]
	For each ($b; ds.Booking.query("venueID = :1 order by startsOn desc"; Form.d.ID))
		Form.vbook.push({dates: $b.dates; show: $b.production.title; status: $b.status})
	End for each
	$shows:=ds.Production.query("retired = false order by closesOn desc")
	Form.dd_vshow:=This.main.choices($shows.toCollection("title").extract("title"); $shows.toCollection("ID").extract("ID"); 0)
	Form.dd_vshow.index:=$shows.length=0 ? -1 : 0
	$b:=ds.Booking.get(Num(Form.bookingID))
	If (($b#Null) && (Form.dd_vshow.ids.indexOf($b.productionID)>=0))
		Form.dd_vshow.index:=Form.dd_vshow.ids.indexOf($b.productionID)
	End if
	This.source()
	This.draw()

Function source()
	Form.vSource:=Form.d.geoSource="" ? "Driving times are worked out from the position." : ("Position: "+Form.d.geoSource+(Form.d.geocodedAt="" ? "" : (", "+Substring(Form.d.geocodedAt; 1; 10))))

Function draw()
	var $p : 4D.Entity
	var $o : Object
	var $d : Object:=Form.d
	var $s : cs.Scenic:=This.main.scenic
	var $f : cs.Fmt:=cs.Fmt.me
	Form.vplanPic:=Null
	$p:=ds.Production.get(Num(This.main.chosen(Form.dd_vshow)))
	If (($p=Null) || ($f.real($d.stageW)<=0) || ($f.real($d.stageD)<=0))
		return 
	End if
	$o:={ID: 1; name: $d.name; city: $d.city; capacity: $f.real($d.capacity); stageW: $f.real($d.stageW); stageD: $f.real($d.stageD); flyH: $f.real($d.flyH); powerA: $f.real($d.powerA); taken: False}
	$o.checks:=cs.VenueService.me.fit($p; $o)
	$o.level:=cs.VenueService.me.worst($o.checks)
	Form.vplanPic:=$s.picture($s.stageAlone($p; $o; 360; 476))

Function gather()
	Form.d.country:=This.main.chosen(Form.dd_country)

Function handle($n : Text; $e : Object) : Boolean
	Case of
		: ($n="btn_find")
			return This.lookUp()
		: ($n="lb_@") || ($n="pic_@")
			return False
		: ($n="dd_vshow")
			This.draw()
			return False
	End case
	This.draw()
	return True

// Asks OpenStreetMap; the answer goes into the draft and is saved with it
Function lookUp() : Boolean
	var $r : Object
	If (cs.Fmt.me.text(Form.d.city)="")
		This.main.show(""; "Type the address and the town first."; "")
		return False
	End if
	$r:=cs.PlaceAPI.new().find(cs.Fmt.me.text(Form.d.address)+", "+Form.d.city)
	If (Not($r.success))
		This.main.show(""; $r.message; "")
		return False
	End if
	This.place($r)
	return True

Function place($r : Object)
	Form.d.latitude:=$r.latitude
	Form.d.longitude:=$r.longitude
	Form.d.geoSource:="OpenStreetMap Nominatim"
	Form.d.geocodedAt:=$r.fetchedAt
	This.source()
