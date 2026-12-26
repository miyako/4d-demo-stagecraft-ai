// Money: returns, the settlement and the tour budget.
property main : cs.MainController
property category : Text

Class constructor($main : cs.MainController)
	This.main:=$main
	This.category:=""
	Form.perfs:=[]
	Form.deds:=[]
	Form.costs:=[]

Function load()
	var $b : cs.BookingEntity:=This.main.booking
	var $f : cs.Fmt:=cs.Fmt.me
	var $s : cs.Scenic:=This.main.scenic
	var $p : cs.PerformanceEntity
	var $l; $c : 4D.Entity
	var $o; $res : Object
	var $cur : cs.SettlementEntity
	var $sel : 4D.EntitySelection
	Form.perfs:=[]
	Form.deds:=[]
	Form.costs:=[]
	If ($b=Null)
		return 
	End if
	For each ($p; $b.performances.query("status # :1"; "cancelled").orderBy("onDate, startMin"))
		Form.perfs.push({ID: $p.ID; day: $f.dow($p.onDate); time: $p.startText; kind: $p.kind; sold: $p.ticketsSold; comps: $p.comps; takings: $p.gross/100})
	End for each
	$o:=cs.SettlementService.me.figures($b)
	Form.boxNote:=$b.isLive ? ($f.num($o.sold)+" tickets, "+$f.pct($o.house)+" of the seats. Double-click a figure to change it.") : "Returns are entered once the booking is confirmed."
	For each ($l; $b.settlementLines)
		Form.deds.push({where: $l.kind="offTop" ? "Off the top" : ($l.kind="credit" ? "Credit to us" : "Recharge"); label: $l.label; amount: $f.money($l.amount)})
	End for each
	If ($o.gross=0)
		$o:=cs.SettlementService.me.projection($b)
	End if
	$cur:=cs.SettlementService.me.current($b)
	Case of
		: ($cur=Null)
			Form.wfTitle:=$o.projected=Null ? "Settlement preview" : ("Projection at "+$f.pct($b.targetPct)+" houses")
			OBJECT SET TITLE(*; "btn_issue"; "Issue settlement")
		: (cs.SettlementService.me.isStale($b))
			Form.wfTitle:=$cur.number+" version "+String($cur.version)+" no longer matches"
			OBJECT SET TITLE(*; "btn_issue"; "Issue a correction…")
		Else
			Form.wfTitle:=$cur.number+" version "+String($cur.version)+", issued "+$f.shortDay($cur.issuedOn)
			OBJECT SET TITLE(*; "btn_issue"; "Issue settlement")
	End case
	OBJECT SET ENABLED(*; "btn_setPdf"; $cur#Null)
	Form.fallPic:=$s.picture($s.waterfall($o; 384; 450))
	$res:=cs.SettlementService.me.result($b)
	Form.wfNote:="Terms: "+$b.dealText+".\n"+($o.projected#Null ? "No returns yet. This assumes the target house and a "+$f.money($b.avgTicket)+" average ticket." : ("After "+$f.pounds($res.costs)+" of costs and "+$f.pounds($res.wages)+" of wages this booking leaves "+$f.money($res.margin)+"."))
	Form.budTitle:=$b.production.title+", whole tour"+((This.category#"") ? (": "+This.category) : "")
	Form.budgetPic:=$s.picture($s.budget(cs.SettlementService.me.budget($b.productionID); 366; 296))
	$sel:=This.category="" ? $b.costs : ds.Cost.query("booking.productionID = :1 and category = :2"; $b.productionID; This.category)
	For each ($c; $sel.orderBy("onDate desc, ID desc"))
		Form.costs.push({ID: $c.ID; what: ((This.category="") ? "" : ($c.booking.venue.city+": "))+$c.description; amount: $f.pounds($c.amount)})
	End for each

Function handle($n : Text; $e : Object)
	var $id : Text
	var $r : Object
	Case of
		: ($n="lb_perf") && ($e.code=On Data Change) && (Form.perfs_item#Null)
			This.record(Form.perfs_item)
		: ($n="pic_budget") && ($e.code=On Clicked)
			$id:=SVG Find element ID by coordinates(*; "pic_budget"; MouseX; MouseY)
			This.category:=($id="cat-@") && (This.category#Substring($id; 5)) ? Substring($id; 5) : ""
			This.load()
		: ($n="btn_line")
			$r:=This.main.ask(This.lineSpec())
			If ($r#Null)
				This.main.done($r; "Added to the settlement of "+This.main.booking.venue.city+".")
			End if
		: ($n="btn_issue")
			This.issue()
		: ($n="btn_setPdf")
			This.statement()
		: ($n="btn_cost")
			$r:=This.main.ask(This.costSpec())
			If ($r#Null)
				This.main.done($r; "Cost recorded.")
			End if
		: ($n="btn_reverse")
			This.main.done(cs.SettlementService.me.reverseCost(Form.costs_item=Null ? 0 : Form.costs_item.ID); "Reversed with an equal and opposite entry.")
	End case

Function record($o : Object) : Object
	var $r : Object
	$r:=cs.SettlementService.me.recordReturns($o.ID; $o.sold; $o.comps; Round($o.takings*100; 0))
	This.main.done($r; "Returns saved for "+$o.day+" "+$o.time+".")
	return $r

Function lineSpec() : Object
	return {title: "Deduction or credit"; intro: "Off the top comes out before the split. Recharges and credits change only what the venue pays us."; ok: "Add"; id: This.main.bookingID; \
		fields: [{key: "kind"; label: "Where it belongs"; kind: "choice"; values: ["Recharge from the venue"; "Off the top"; "Credit to us"]; ids: ["recharge"; "offTop"; "credit"]; value: 0}; {key: "label"; label: "What it is"; kind: "text"; value: ""}; {key: "amount"; label: "Amount, £"; kind: "number"; value: 0}]; \
		action: Formula(cs.SettlementService.me.addLine($1.id; $2.kind; $2.label; Round($2.amount*100; 0)))}

Function costSpec() : Object
	var $cats : Collection:=cs.SettlementService.me.categories().slice(1)
	return {title: "Record a cost"; intro: "Charged to "+This.main.booking.venue.city+". Wages follow from the contracts and are not entered here."; ok: "Record"; id: This.main.bookingID; \
		fields: [{key: "category"; label: "Category"; kind: "choice"; values: $cats; ids: $cats; value: 0}; {key: "what"; label: "What for"; kind: "text"; value: ""}; {key: "amount"; label: "Amount, £"; kind: "number"; value: 0}]; \
		action: Formula(cs.SettlementService.me.addCost($1.id; $2.category; $2.what; Round($2.amount*100; 0); ""))}

Function correctionSpec() : Object
	return {title: "Correct the settlement"; intro: "The figures changed after the statement was issued. The old version is kept and marked as superseded."; ok: "Issue correction"; id: This.main.bookingID; fields: [{key: "reason"; label: "What changed"; kind: "text"; value: ""}]; action: Formula(cs.SettlementService.me.issue($1.id; $2.reason))}

Function issue()
	var $r : Object
	If (cs.SettlementService.me.isStale(This.main.booking))
		$r:=This.main.ask(This.correctionSpec())
	Else
		$r:=cs.SettlementService.me.issue(This.main.bookingID; "")
	End if
	If ($r#Null)
		This.main.done($r; $r.success ? ($r.existing ? "Nothing changed: the issued statement still stands." : ($r.number+" version "+String($r.version)+" is issued.")) : "")
	End if

Function statement() : Object
	var $d : 4D.Entity
	var $r : Object
	$d:=ds.IssuedDocument.query("bookingID = :1 and kind = :2 and status = :3"; This.main.bookingID; "Venue settlement"; "current").first()
	$r:=$d=Null ? {success: False; message: "Issue the settlement first."} : This.main.pdf($d.ID)
	This.main.done($r; $r.message)
	return $r
