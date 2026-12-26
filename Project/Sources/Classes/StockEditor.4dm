// The stock page of the editor: one line of equipment, who carries it and where it is due.
property main : cs.EditDialog

Class constructor($main : cs.EditDialog)
	This.main:=$main

Function hint() : Text
	return "Fewer pieces, or more in repair, can leave packing lists short: you see which before anything is saved. Trucks that are loaded keep their load, with the weights they were loaded with."

Function load()
	var $c : Collection:=cs.StockRecord.me.categories().extract("name")
	var $l : cs.PackingLineEntity
	var $m : 4D.Entity
	Form.dd_category:=This.main.choices($c; $c; Form.d.category)
	Form.carry:=[]
	For each ($m; ds.ManifestLine.query("assetID = :1 order by production.title"; Form.d.ID))
		Form.carry.push({show: $m.production.title; qty: $m.qty})
	End for each
	Form.lists:=[]
	For each ($l; ds.PackingLine.query("assetID = :1 and packingList.booking.status = :2 order by packingList.booking.startsOn"; Form.d.ID; "confirmed"))
		Form.lists.push({where: $l.packingList.booking.venue.city+", "+cs.Fmt.me.shortDay($l.packingList.booking.startsOn); need: $l.qtyRequired; stock: $l.qtyAllocated; status: $l.packingList.status})
	End for each

Function gather()
	Form.d.category:=This.main.chosen(Form.dd_category)

Function handle($n : Text; $e : Object) : Boolean
	return Not($n="lb_@")
