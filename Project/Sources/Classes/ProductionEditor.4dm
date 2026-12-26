// The production page of the editor: the show, its stage needs, parts and cast, kit list and budget.
property main : cs.EditDialog
property people : Collection

Class constructor($main : cs.EditDialog)
	This.main:=$main
	This.people:=[]

Function hint() : Text
	return "Changing parts, cast or kit also changes confirmed bookings to come. You see what happens to them before anything is saved. Played and settled weeks and issued papers stay as they are."

Function load()
	var $k : cs.ProductionRecord:=cs.ProductionRecord.me
	var $colors : Collection:=$k.colors()
	var $stock : 4D.EntitySelection
	If ($colors.query("hex = :1"; Form.d.color).length=0)
		$colors.push({hex: Form.d.color; name: "As before"})
	End if
	Form.dd_pattern:=This.main.choices($k.patterns().extract("name"); $k.patterns().extract("code"); Form.d.pattern)
	Form.dd_color:=This.main.choices($colors.extract("name"); $colors.extract("hex"); Form.d.color)
	Form.dd_rDept:=This.main.choices(cs.PersonRecord.me.departments(); cs.PersonRecord.me.departments(); "Cast")
	This.people:=ds.Person.query("active = true order by name").toCollection("ID,name,kind")
	Form.dd_actor:=This.main.choices(["Choose a person"].concat(This.people.extract("name")); [0].concat(This.people.extract("ID")); 0)
	$stock:=ds.Asset.query("retired = false order by name")
	Form.dd_asset:=This.main.choices(["Choose an item"].concat($stock.toCollection("name").extract("name")); [0].concat($stock.toCollection("ID").extract("ID")); 0)
	Form.kit:=Form.d.kit
	Form.budget:=Form.d.budget
	Form.pStatus:=Form.d.ID=0 ? "Give a tour period; parts and kit can follow later." : This.status()
	This.swatch()
	This.pick(Form.d.roles.length>0 ? 0 : -1)

Function status() : Text
	var $n : Integer:=ds.Booking.query("productionID = :1 and status = :2 and endsOn >= :3"; Form.d.ID; "confirmed"; cs.Fmt.me.today()).length
	return cs.Fmt.me.plural($n; "confirmed booking"; "confirmed bookings")+" running or to come"

Function swatch()
	var $rgb : Integer
	$rgb:=This.main.theme.rgb(Uppercase(String(This.main.chosen(Form.dd_color))))
	OBJECT SET RGB COLORS(*; "swatch"; $rgb; $rgb)

// Makes a part the one being edited and shows its people
Function pick($index : Integer)
	Form.role:=($index>=0) && ($index<Form.d.roles.length) ? Form.d.roles[$index] : {name: ""; department: "Cast"; required: False; cast: []; none: True}
	OBJECT SET ENTERABLE(*; "in_rName"; Form.role.none=Null)
	OBJECT SET ENABLED(*; "in_rNeed"; Form.role.none=Null)
	OBJECT SET ENABLED(*; "dd_rDept"; Form.role.none=Null)
	OBJECT SET ENABLED(*; "btn_cast@"; Form.role.none=Null)
	Form.dd_rDept.index:=Form.dd_rDept.ids.indexOf(Form.role.department)
	This.rows()
	If ($index>=0)
		LISTBOX SELECT ROW(*; "lb_roles"; $index+1; lk replace selection)
	End if

// Text of the lists, from the draft
Function rows()
	var $o : Object
	var $id; $i : Integer
	var $p; $k : 4D.Entity
	For each ($o; Form.d.roles)
		$o.need:=$o.required ? "yes" : "—"
		$o.who:=$o.cast.length=0 ? "nobody yet" : (This.nameOf($o.cast[0])+($o.cast.length>1 ? (" + "+String($o.cast.length-1)) : ""))
	End for each
	Form.roles:=Form.d.roles
	Form.cast:=[]
	For each ($id; Form.role.cast)
		$i+=1
		$p:=ds.Person.get($id)
		$k:=ds.Contract.query("personID = :1 and productionID = :2 and status = :3 order by endsOn desc"; $id; Form.d.ID; "signed").first()
		Form.cast.push({ID: $id; order: $i=1 ? "Principal" : ("Understudy "+String($i-1)); name: This.nameOf($id); until: $k=Null ? "no contract" : ("until "+cs.Fmt.me.shortDay($k.endsOn))})
	End for each

Function nameOf($personID : Integer) : Text
	var $p : 4D.Entity:=ds.Person.get($personID)
	return $p=Null ? "?" : $p.name

Function gather()
	Form.d.pattern:=This.main.chosen(Form.dd_pattern)
	Form.d.color:=This.main.chosen(Form.dd_color)

// True when the draft has changed
Function handle($n : Text; $e : Object) : Boolean
	var $i : Integer
	Case of
		: ($n="lb_roles")
			$i:=Form.roles_item=Null ? -1 : Form.d.roles.indexOf(Form.roles_item)
			If (($e.code=On Selection Change) && ($i>=0))
				This.pick($i)
			End if
			return False
		: ($n="lb_kit") || ($n="lb_budget")
			return $e.code=On Data Change
		: ($n="lb_cast") || ($n="dd_asset") || ($n="dd_actor")
			return False
		: ($n="dd_color")
			This.swatch()
		: ($n="dd_rDept")
			Form.role.department:=This.main.chosen(Form.dd_rDept)
		: ($n="in_r@")
			This.rows()
		: ($n="btn_roleAdd")
			This.addRole("New part")
		: ($n="btn_roleDel")
			$i:=Form.d.roles.indexOf(Form.role)
			If ($i<0)
				return False
			End if
			Form.d.roles.remove($i)
			This.pick(cs.Fmt.me.least($i; Form.d.roles.length-1))
		: ($n="btn_castAdd")
			return This.cast(This.main.chosen(Form.dd_actor))
		: ($n="btn_castUp")
			return This.moveUp()
		: ($n="btn_castDel")
			$i:=Form.cast_item=Null ? -1 : Form.role.cast.indexOf(Form.cast_item.ID)
			If ($i<0)
				return False
			End if
			Form.role.cast.remove($i)
			This.rows()
		: ($n="btn_kitAdd")
			return This.addKit(This.main.chosen(Form.dd_asset))
		: ($n="btn_kitDel")
			$i:=Form.kit_item=Null ? -1 : Form.d.kit.indexOf(Form.kit_item)
			If ($i<0)
				return False
			End if
			Form.d.kit.remove($i)
			Form.kit:=Form.d.kit
	End case
	return True

Function addRole($name : Text)
	Form.d.roles.push({ID: 0; name: $name; department: "Cast"; required: True; cast: []})
	This.pick(Form.d.roles.length-1)
	GOTO OBJECT(*; "in_rName")

Function cast($personID : Integer) : Boolean
	If (($personID=0) || (Form.role.cast.indexOf($personID)>=0))
		This.main.show(""; $personID=0 ? "Choose a person first." : (This.nameOf($personID)+" is already on this part."); "")
		return False
	End if
	Form.role.cast.push($personID)
	Form.dd_actor.index:=0
	This.rows()
	return True

Function moveUp() : Boolean
	var $i; $id : Integer
	$i:=Form.cast_item=Null ? -1 : Form.role.cast.indexOf(Form.cast_item.ID)
	If ($i<1)
		return False
	End if
	$id:=Form.role.cast[$i]
	Form.role.cast.remove($i)
	Form.role.cast.insert($i-1; $id)
	This.rows()
	return True

Function addKit($assetID : Integer) : Boolean
	If (($assetID=0) || (Form.d.kit.query("assetID = :1"; $assetID).length>0))
		This.main.show(""; $assetID=0 ? "Choose an item first." : "That item is already on the kit list. Change its number in the list."; "")
		return False
	End if
	Form.d.kit.push({ID: 0; assetID: $assetID; name: ds.Asset.get($assetID).name; qty: 1})
	Form.dd_asset.index:=0
	Form.kit:=Form.d.kit
	return True
