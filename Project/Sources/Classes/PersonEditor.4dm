// The person page of the editor: details, contracts, and the parts they can play.
property main : cs.EditDialog

Class constructor($main : cs.EditDialog)
	This.main:=$main

Function hint() : Text
	return "A contract decides who can be called: changing its dates recasts the performances to come, and you see the result first. Weeks that are played or settled keep the wages they had; add a new contract from a later day for a raise."

Function load()
	var $c : 4D.Entity
	var $shows : 4D.EntitySelection
	Form.dd_wDept:=This.main.choices(cs.PersonRecord.me.departments(); cs.PersonRecord.me.departments(); Form.d.department)
	Form.dd_licence:=This.main.choices(["none"].concat(cs.PersonRecord.me.licences().slice(1)); cs.PersonRecord.me.licences(); Form.d.licence)
	$shows:=ds.Production.query("retired = false or ID in :1 order by title"; Form.d.contracts.extract("productionID"))
	Form.dd_kShow:=This.main.choices($shows.toCollection("title").extract("title"); $shows.toCollection("ID").extract("ID"); 0)
	Form.parts:=[]
	For each ($c; ds.Casting.query("personID = :1 order by role.productionID, role.sortOrder"; Form.d.ID))
		Form.parts.push({show: $c.role.production.title; role: $c.role.name; order: $c.priority=1 ? "Principal" : ("Understudy "+String($c.priority-1))})
	End for each
	This.pick(Form.d.contracts.length-1)

Function pick($index : Integer)
	var $k : Text
	Form.deal:=($index>=0) && ($index<Form.d.contracts.length) ? Form.d.contracts[$index] : {productionID: 0; startsOn: !00-00-00!; endsOn: !00-00-00!; weekPounds: 0; dayPounds: 0; none: True}
	For each ($k; ["in_kFrom"; "in_kTo"; "in_kWeek"; "in_kDay"])
		OBJECT SET ENTERABLE(*; $k; Form.deal.none=Null)
	End for each
	OBJECT SET ENABLED(*; "dd_kShow"; Form.deal.none=Null)
	Form.dd_kShow.index:=Form.dd_kShow.ids.indexOf(Form.deal.productionID)
	This.rows()
	If ($index>=0)
		LISTBOX SELECT ROW(*; "lb_deals"; $index+1; lk replace selection)
	End if

Function rows()
	var $o : Object
	var $p : 4D.Entity
	var $f : cs.Fmt:=cs.Fmt.me
	For each ($o; Form.d.contracts)
		$p:=ds.Production.get($o.productionID)
		$o.show:=$p=Null ? "Choose…" : $p.title
		$o.from:=$f.day($f.date($o.startsOn))
		$o.to:=$f.day($f.date($o.endsOn))
		$o.week:=$f.money($f.real($o.weekPounds)*100)
		$o.day:=$f.money($f.real($o.dayPounds)*100)
	End for each
	Form.deals:=Form.d.contracts

Function gather()
	Form.d.department:=This.main.chosen(Form.dd_wDept)
	Form.d.licence:=This.main.chosen(Form.dd_licence)

Function handle($n : Text; $e : Object) : Boolean
	var $i : Integer
	Case of
		: ($n="lb_deals")
			$i:=Form.deals_item=Null ? -1 : Form.d.contracts.indexOf(Form.deals_item)
			If (($e.code=On Selection Change) && ($i>=0))
				This.pick($i)
			End if
			return False
		: ($n="lb_@")
			return False
		: ($n="dd_kShow")
			This.signFor(This.main.chosen(Form.dd_kShow))
		: ($n="in_k@")
			This.rows()
		: ($n="btn_dealAdd")
			This.add()
		: ($n="btn_dealDel")
			$i:=Form.d.contracts.indexOf(Form.deal)
			If ($i<0)
				return False
			End if
			Form.d.contracts.remove($i)
			This.pick(cs.Fmt.me.least($i; Form.d.contracts.length-1))
	End case
	return True

Function add()
	var $today : Date:=cs.Fmt.me.today()
	Form.d.contracts.push({ID: 0; number: "new"; productionID: 0; startsOn: $today; endsOn: $today; weekPounds: 560; dayPounds: 26})
	This.pick(Form.d.contracts.length-1)

// A new contract starts out with the days of the tour, from today at the earliest
Function signFor($productionID : Integer)
	var $p : 4D.Entity:=ds.Production.get($productionID)
	Form.deal.productionID:=$productionID
	Form.dd_kShow.index:=Form.dd_kShow.ids.indexOf($productionID)
	If (($p#Null) && (Form.deal.ID=0))
		Form.deal.startsOn:=$p.openedOn>cs.Fmt.me.today() ? $p.openedOn : cs.Fmt.me.today()
		Form.deal.endsOn:=$p.closesOn>Form.deal.startsOn ? $p.closesOn : Form.deal.startsOn
	End if
	This.rows()
