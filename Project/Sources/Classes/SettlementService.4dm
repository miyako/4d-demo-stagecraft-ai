// Box office returns, venue settlements and the tour budget. All amounts are integer pence.
shared singleton Class constructor()

// Pure arithmetic, tested on its own.
// $in: {gross; vatPct; offTop; recharges; credits; dealType; guarantee; splitPct}
Function calculate($in : Object) : Object
	var $o : Object:={gross: $in.gross; offTop: $in.offTop; recharges: $in.recharges; credits: $in.credits}
	$o.vat:=Round($in.gross*$in.vatPct/(100+$in.vatPct); 0)  // tickets are sold VAT inclusive
	$o.net:=$in.gross-$o.vat-$in.offTop
	$o.split:=Round(cs.Fmt.me.most(0; $o.net)*$in.splitPct/100; 0)
	$o.guarantee:=$in.dealType="split" ? 0 : $in.guarantee
	Case of
		: ($in.dealType="guarantee")
			$o.share:=$in.guarantee
			$o.basis:="guarantee"
		: ($in.dealType="split")
			$o.share:=$o.split
			$o.basis:="split"
		Else
			$o.basis:=$o.split>$in.guarantee ? "split" : "guarantee"
			$o.share:=$o.split>$in.guarantee ? $o.split : $in.guarantee
	End case
	$o.venueShare:=$o.net-$o.share
	$o.due:=$o.share-$in.recharges+$in.credits
	return $o

Function figures($b : cs.BookingEntity) : Object
	// queried afresh: relations of an entity already in memory do not show new records
	var $lines : 4D.EntitySelection:=ds.SettlementLine.query("bookingID = :1"; $b.ID)
	var $perfs : 4D.EntitySelection:=ds.Performance.query("bookingID = :1"; $b.ID)
	var $o : Object
	$o:=This.calculate({gross: Num($perfs.sum("gross")); vatPct: $b.vatPct; offTop: Num($lines.query("kind = :1"; "offTop").sum("amount")); recharges: Num($lines.query("kind = :1"; "recharge").sum("amount")); credits: Num($lines.query("kind = :1"; "credit").sum("amount")); dealType: $b.dealType; guarantee: $b.guarantee; splitPct: $b.splitPct})
	$o.sold:=Num($perfs.sum("ticketsSold"))
	$o.comps:=Num($perfs.sum("comps"))
	$o.seats:=$perfs.query("status # :1"; "cancelled").length*$b.terms.seats
	$o.house:=$o.seats=0 ? 0 : (100*($o.sold+$o.comps)/$o.seats)
	return $o

// The settlement this booking would give at its target house, before any returns are in
Function projection($b : cs.BookingEntity) : Object
	var $shows : Integer
	var $o : Object
	// a confirmed booking has its own performances; a pencil follows the pattern of the show
	$shows:=ds.Performance.query("bookingID = :1 and status # :2"; $b.ID; "cancelled").length
	If ($shows=0)
		$shows:=cs.BookingService.me.schedule($b.production; $b.startsOn; $b.endsOn).length
	End if
	$o:=This.calculate({gross: Round($shows*$b.venue.capacity*$b.targetPct/100; 0)*$b.avgTicket; vatPct: $b.vatPct; offTop: 0; recharges: 0; credits: 0; dealType: $b.dealType; guarantee: $b.guarantee; splitPct: $b.splitPct})
	$o.projected:=True
	return $o

Function current($b : cs.BookingEntity) : cs.SettlementEntity
	return ds.Settlement.query("bookingID = :1 and status = :2"; $b.ID; "issued").first()

// Has anything changed since the statement was issued?
Function isStale($b : cs.BookingEntity) : Boolean
	var $s : cs.SettlementEntity:=This.current($b)
	var $o : Object
	If ($s=Null)
		return False
	End if
	$o:=This.figures($b)
	return Not(($s.gross=$o.gross) && ($s.offTop=$o.offTop) && ($s.recharges=($o.recharges-$o.credits)) && ($s.due=$o.due))

Function recordReturns($performanceID : Integer; $sold : Integer; $comps : Integer; $gross : Integer) : Object
	return cs.Db.me.atomic(This; This._recordReturns; [$performanceID; $sold; $comps; $gross])

Function _recordReturns($performanceID : Integer; $sold : Integer; $comps : Integer; $gross : Integer) : Object
	var $p : cs.PerformanceEntity:=ds.Performance.get($performanceID)
	var $before : Text
	cs.Db.me.require($p#Null; "Choose a performance first.")
	cs.Db.me.require($p.status#"cancelled"; "That performance was cancelled.")
	cs.Db.me.require($p.onDate<=cs.Fmt.me.today(); "Returns can be entered from the day of the performance.")
	cs.Db.me.require(($sold>=0) && ($comps>=0) && ($gross>=0); "Returns cannot be negative.")
	cs.Db.me.require(($sold+$comps)<=$p.booking.terms.seats; "That is more people than the "+String($p.booking.terms.seats)+" seats at "+$p.booking.venue.name+".")
	cs.Db.me.require(($sold>0) || ($gross=0); "Takings need at least one ticket sold.")
	$before:=String($p.ticketsSold)+" sold, "+cs.Fmt.me.money($p.gross)
	$p.ticketsSold:=$sold
	$p.comps:=$comps
	$p.gross:=$gross
	cs.Db.me.save($p)
	cs.Db.me.audit("Performance"; $p.ID; "returns recorded"; $before; String($sold)+" sold, "+cs.Fmt.me.money($gross); $p.booking.number+" "+cs.Fmt.me.dow($p.onDate))
	return {performanceID: $p.ID}

Function addLine($bookingID : Integer; $kind : Text; $label : Text; $amount : Integer) : Object
	return cs.Db.me.atomic(This; This._addLine; [$bookingID; $kind; $label; $amount])

Function _addLine($bookingID : Integer; $kind : Text; $label : Text; $amount : Integer) : Object
	var $b : cs.BookingEntity:=ds.Booking.get($bookingID)
	var $l : 4D.Entity
	cs.Db.me.require($b#Null; "Choose a booking first.")
	cs.Db.me.require(["played"; "settled"].indexOf($b.status)>=0; "Deductions are agreed after the last performance.")
	cs.Db.me.require(["offTop"; "recharge"; "credit"].indexOf($kind)>=0; "Choose where the amount belongs.")
	cs.Db.me.require($label#""; "Describe the deduction.")
	cs.Db.me.require($amount>0; "Enter an amount greater than zero.")
	cs.Db.me.require(ds.SettlementLine.query("bookingID = :1 and kind = :2 and label = :3 and amount = :4"; $b.ID; $kind; $label; $amount).length=0; "The same line has already been entered.")
	$l:=ds.SettlementLine.new()
	$l.booking:=$b
	$l.kind:=$kind
	$l.label:=$label
	$l.amount:=$amount
	cs.Db.me.save($l)
	cs.Db.me.audit("Booking"; $b.ID; "settlement line"; ""; $kind; $label+" "+cs.Fmt.me.money($amount))
	return {lineID: $l.ID}

// Issues version 1, or a corrected version when the figures changed. Issuing unchanged figures
// again returns the statement that already exists.
Function issue($bookingID : Integer; $reason : Text) : Object
	return cs.Db.me.atomic(This; This._issue; [$bookingID; $reason])

Function _issue($bookingID : Integer; $reason : Text) : Object
	var $b : cs.BookingEntity:=ds.Booking.get($bookingID)
	var $old; $s : cs.SettlementEntity
	var $missing : Integer
	var $o; $doc : Object
	cs.Db.me.require($b#Null; "Choose a booking first.")
	cs.Db.me.require(["played"; "settled"].indexOf($b.status)>=0; $b.number+" is "+$b.status+". A settlement needs a played booking.")
	$missing:=$b.performances.query("status = :1 and ticketsSold = 0 and gross = 0"; "played").length
	cs.Db.me.require($missing=0; "Box office returns are missing for "+cs.Fmt.me.plural($missing; "performance"; "performances")+".")
	$old:=This.current($b)
	If (($old#Null) && Not(This.isStale($b)))
		$doc:=ds.IssuedDocument.query("bookingID = :1 and kind = :2 and status = :3"; $b.ID; "Venue settlement"; "current").first()
		return {settlementID: $old.ID; version: $old.version; existing: True; documentID: $doc=Null ? 0 : $doc.ID}
	End if
	cs.Db.me.require(($old=Null) || ($reason#""); "Say why the statement is being corrected.")
	$o:=This.figures($b)
	$s:=ds.Settlement.new()
	$s.booking:=$b
	$s.number:=$old=Null ? cs.Db.me.nextNumber("settlement"; "ST") : $old.number
	$s.version:=$old=Null ? 1 : ($old.version+1)
	$s.status:="issued"
	$s.gross:=$o.gross
	$s.vat:=$o.vat
	$s.offTop:=$o.offTop
	$s.net:=$o.net
	$s.share:=$o.share
	$s.recharges:=$o.recharges-$o.credits
	$s.due:=$o.due
	$s.issuedOn:=cs.Fmt.me.today()
	$s.reason:=$old=Null ? "" : $reason
	If ($old#Null)
		$old.status:="superseded"
		cs.Db.me.save($old)
	End if
	cs.Db.me.save($s)
	If ($b.status="played")
		$b.status:="settled"
		$b.settledOn:=cs.Fmt.me.today()
		cs.Db.me.save($b)
	End if
	$doc:=cs.DocumentService.me.write("Venue settlement"; $b.ID)
	cs.Db.me.audit("Booking"; $b.ID; $old=Null ? "settlement issued" : "settlement corrected"; $old=Null ? "" : ("v"+String($old.version)); "v"+String($s.version); $s.number+" due "+cs.Fmt.me.money($s.due)+(($reason="") ? "" : (": "+$reason)))
	return {settlementID: $s.ID; version: $s.version; existing: False; documentID: $doc.documentID; number: $s.number}

// ------------------------------------------------------------- costs and budget
Function addCost($bookingID : Integer; $category : Text; $description : Text; $amount : Integer; $dedupeKey : Text) : Object
	return cs.Db.me.atomic(This; This._addCost; [$bookingID; $category; $description; $amount; $dedupeKey])

Function _addCost($bookingID : Integer; $category : Text; $description : Text; $amount : Integer; $dedupeKey : Text) : Object
	var $c : 4D.Entity
	cs.Db.me.require(ds.Booking.get($bookingID)#Null; "Choose a booking first.")
	cs.Db.me.require(This.categories().indexOf($category)>=0; "Choose a budget category.")
	cs.Db.me.require($amount>0; "Enter an amount greater than zero.")
	cs.Db.me.require(($dedupeKey="") || (ds.Cost.query("dedupeKey = :1"; $dedupeKey).length=0); "This cost has already been recorded.")
	$c:=ds.Cost.new()
	$c.bookingID:=$bookingID
	$c.category:=$category
	$c.description:=$description
	$c.amount:=$amount
	$c.onDate:=cs.Fmt.me.today()
	$c.dedupeKey:=$dedupeKey
	cs.Db.me.save($c)
	return {costID: $c.ID}

// A wrong cost is never edited: an equal and opposite entry cancels it.
Function reverseCost($costID : Integer) : Object
	return cs.Db.me.atomic(This; This._reverseCost; [$costID])

Function _reverseCost($costID : Integer) : Object
	var $c; $r : 4D.Entity
	$c:=ds.Cost.get($costID)
	cs.Db.me.require($c#Null; "Choose a cost first.")
	cs.Db.me.require($c.reversesID=0; "A reversal cannot itself be reversed.")
	cs.Db.me.require(ds.Cost.query("reversesID = :1"; $c.ID).length=0; "This cost has already been reversed.")
	$r:=ds.Cost.new()
	$r.bookingID:=$c.bookingID
	$r.category:=$c.category
	$r.description:="Reversal: "+$c.description
	$r.amount:=-$c.amount
	$r.onDate:=cs.Fmt.me.today()
	$r.reversesID:=$c.ID
	cs.Db.me.save($r)
	cs.Db.me.audit("Cost"; $c.ID; "reversed"; ""; ""; $r.description)
	return {costID: $r.ID}

Function categories() : Collection
	return ["Wages"; "Travel"; "Accommodation"; "Hire"; "Marketing"; "Royalties"]

// Wages earned under signed contracts up to a date
Function wages($productionID : Integer; $from : Date; $to : Date) : Integer
	var $k : 4D.Entity
	var $a; $z : Date
	var $sum : Real
	For each ($k; ds.Contract.query("productionID = :1 and status = :2 and startsOn <= :3 and endsOn >= :4"; $productionID; "signed"; $to; $from))
		$a:=$k.startsOn>$from ? $k.startsOn : $from
		$z:=$k.endsOn<$to ? $k.endsOn : $to
		$sum+=($z-$a+1)*(($k.weeklyFee/7)+$k.perDiem)
	End for each
	return Round($sum; 0)

// [{category; planned; actual; committed}] actual = up to today, committed = already ordered for later dates
Function budget($productionID : Integer) : Collection
	var $out : Collection:=[]
	var $cat : Text
	var $p : 4D.Entity:=ds.Production.get($productionID)
	var $today : Date:=cs.Fmt.me.today()
	var $o : Object
	var $line : 4D.Entity
	var $costs : 4D.EntitySelection
	For each ($cat; This.categories())
		$o:={category: $cat; planned: 0; actual: 0; committed: 0}
		$line:=ds.BudgetLine.query("productionID = :1 and category = :2"; $productionID; $cat).first()
		If ($line#Null)
			$o.planned:=$line.planned
		End if
		$costs:=ds.Cost.query("booking.productionID = :1 and category = :2"; $productionID; $cat)
		$o.actual:=Num($costs.query("booking.startsOn <= :1"; $today).sum("amount"))
		$o.committed:=Num($costs.query("booking.startsOn > :1"; $today).sum("amount"))
		If ($cat="Wages")
			$o.actual+=This.wages($productionID; $p.openedOn; $today<$p.closesOn ? $today : $p.closesOn)
			If ($today<$p.closesOn)
				$o.committed+=This.wages($productionID; $today+1; $p.closesOn)
			End if
		End if
		$out.push($o)
	End for each
	return $out

// Money in and out for one booking
Function result($b : cs.BookingEntity) : Object
	var $o : Object:={income: 0; costs: 0; wages: 0}
	$o.income:=This.figures($b).due
	$o.costs:=Num($b.costs.sum("amount"))
	$o.wages:=This.wages($b.productionID; $b.startsOn; $b.endsOn)
	$o.margin:=$o.income-$o.costs-$o.wages
	return $o
