// Automated checks, run headless by Scripts/test.sh on a fresh data file. Results: Evidence/tests.txt
property lines : Collection
property group : Text

Class constructor()
	This.lines:=[]

Function check($name : Text; $ok : Boolean; $detail : Text)
	This.lines.push(($ok ? "PASS " : "FAIL ")+This.group+": "+$name+(($detail#"") ? (" ["+$detail+"]") : ""))

Function equal($name : Text; $got : Variant; $want : Variant)
	This.check($name; $got=$want; "got "+String($got)+", expected "+String($want))

// A refusal must fail with the wording of a business rule and leave the counted records alone
Function refused($name : Text; $r : Object; $words : Text)
	This.check($name; Not($r.success) && (Position($words; $r.message)>0) && Bool($r.expected); String($r.message))

Function run() : Collection
	var $t : Text
	For each ($t; ["seed"; "arithmetic"; "drives"; "schedule"; "bookings"; "rollback"; "company"; "packing"; "settlement"; "costs"; "documents"; "search"; "services"; "preferences"; "colours"; "drawings"; "pdf"; "register"; "reset"])
		This.group:=$t
		Try
			This[$t]()
		Catch
			This.check("runs to the end"; False; Last errors.extract("message").join(" / "))
		End try
	End for each
	This.lines.push("TOTAL "+String(This.lines.length)+" checks, "+String(This.lines.filter(Formula(Position("FAIL"; $1.value)=1)).length)+" failed")
	return This.lines

Function booking($venue : Text; $production : Text; $from : Date) : cs.BookingEntity
	return ds.Booking.query("venue.code = :1 and production.code = :2 and startsOn = :3 order by ID desc"; $venue; $production; $from).first()

Function id($table : Text; $code : Text) : Integer
	return ds[$table].query("code = :1"; $code).first().ID

Function pencilData($venue : Text; $production : Text; $from : Date; $to : Date) : Object
	return {productionID: This.id("Production"; $production); venueID: This.id("Venue"; $venue); startsOn: $from; endsOn: $to; dealType: "versus"; guarantee: 1000000; splitPct: 70; avgTicket: 2400; notes: ""}

// ------------------------------------------------------------- groups
Function seed()
	var $r : Object
	var $t; $rel : Text
	var $n : Integer
	var $b : cs.BookingEntity
	var $p : cs.PerformanceEntity
	var $l : 4D.Entity
	This.check("the season is there"; cs.SeedData.new().isSeeded(); "")
	$n:=ds.Booking.all().length
	$r:=cs.SeedData.new().ensure()
	This.check("a second start adds nothing"; $r.success && Not($r.created) && (ds.Booking.all().length=$n); String($n)+" bookings")
	This.equal("productions"; ds.Production.all().length; 3)
	This.equal("bookings"; $n; 33)
	This.equal("performances without a booking"; ds.Performance.query("booking = null").length; 0)
	This.equal("calls without a role"; ds.CastCall.query("role = null").length; 0)
	This.equal("packing lines without a list"; ds.PackingLine.query("packingList = null").length; 0)
	This.equal("journeys without a booking"; ds.Journey.query("booking = null").length; 0)
	$n:=0
	For each ($b; ds.Booking.query("status in :1"; cs.BookingService.me.live()))
		If (($b.packingLists.length#1) || ($b.journeys.length#1) || ($b.performances.length#cs.BookingService.me.schedule($b.production; $b.startsOn; $b.endsOn).length))
			$n+=1
		End if
	End for each
	This.equal("live bookings with an incomplete plan"; $n; 0)
	$n:=0
	For each ($p; ds.Performance.query("ticketsSold > 0"))
		If (($p.ticketsSold+$p.comps)>$p.booking.venue.capacity)
			$n+=1
		End if
	End for each
	This.equal("oversold performances"; $n; 0)
	$n:=0
	For each ($l; ds.PackingLine.query("packingList.status = :1"; "loaded"))
		If ($l.qtyPacked<$l.qtyRequired)
			$n+=1
		End if
	End for each
	This.equal("loaded lists with a missing piece"; $n; 0)
	This.equal("person called twice in one performance"; This.doubleCalls(); 0)

Function doubleCalls() : Integer
	var $n : Integer
	var $p : cs.PerformanceEntity
	var $ids : Collection
	For each ($p; ds.Performance.query("status = :1"; "scheduled"))
		$ids:=$p.calls.query("personID # null").toCollection("personID").extract("personID")
		If ($ids.distinct().length#$ids.length)
			$n+=1
		End if
	End for each
	return $n

Function arithmetic()
	var $s : cs.SettlementService:=cs.SettlementService.me
	var $o : Object
	var $f : cs.Fmt:=cs.Fmt.me
	$o:=$s.calculate({gross: 1200000; vatPct: 20; offTop: 20000; recharges: 30000; credits: 5000; dealType: "versus"; guarantee: 500000; splitPct: 70})
	This.equal("VAT inside the ticket price"; $o.vat; 200000)
	This.equal("net box office"; $o.net; 980000)
	This.equal("70% beats the guarantee"; $o.share; 686000)
	This.equal("due after recharge and credit"; $o.due; 661000)
	This.equal("venue keeps the rest"; $o.venueShare; 294000)
	$o:=$s.calculate({gross: 600000; vatPct: 20; offTop: 0; recharges: 0; credits: 0; dealType: "versus"; guarantee: 500000; splitPct: 70})
	This.equal("the guarantee protects a weak week"; $o.share; 500000)
	This.equal("basis"; $o.basis; "guarantee")
	$o:=$s.calculate({gross: 100000; vatPct: 0; offTop: 150000; recharges: 0; credits: 0; dealType: "split"; guarantee: 0; splitPct: 70})
	This.equal("a negative net gives no negative share"; $o.share; 0)
	$o:=$s.calculate({gross: 100001; vatPct: 9; offTop: 0; recharges: 0; credits: 0; dealType: "guarantee"; guarantee: 70000; splitPct: 0})
	This.equal("VAT is rounded to the penny"; $o.vat; 8257)
	This.equal("money format"; $f.money(-123456789); "−£1,234,567.89")
	This.equal("clock over midnight"; $f.clock(1500); "01:00")
	This.equal("Monday of a Sunday"; $f.monday(!2027-02-14!); !2027-02-08!)
	This.equal("null link as number"; $f.ref(Null); 0)

Function drives()
	var $l : cs.LogisticsService:=cs.LogisticsService.me
	var $v : Object:={}
	var $c : Text
	var $o : Object
	For each ($c; ["PERT"; "TRUR"; "DURH"; "HEXH"; "KILK"; "CARD"; "DELF"])
		$v[$c]:=ds.Venue.query("code = :1"; $c).first()
	End for each
	This.check("one degree of latitude is 111 km"; Abs($l.crow(50; 0; 51; 0)-111.2)<0.2; String($l.crow(50; 0; 51; 0)))
	This.equal("no distance to itself"; $l.crow(52; 1; 52; 1); 0)
	$o:=$l.leg($v.PERT; $v.TRUR)
	This.check("a long drive includes the drivers' rest"; ($o.hours>9) && ($o.elapsed>=($o.hours+11)); String($o.hours)+" h at the wheel, "+String($o.elapsed)+" h in all")
	This.check("Wales to Ireland crosses the sea"; $l.leg($v.CARD; $v.KILK).crossing; "")
	This.check("England to Scotland does not"; Not($l.leg($v.DURH; $v.PERT).crossing); "")
	This.check("Perth on Saturday, Truro on Sunday is impossible"; Not($l.feasible($v.PERT; !2027-02-06!; 4; $v.TRUR; !2027-02-07!).ok); "")
	This.check("Durham on Saturday, Hexham on Tuesday is fine"; $l.feasible($v.DURH; !2027-02-13!; 4; $v.HEXH; !2027-02-16!).ok; "")

Function schedule()
	var $s : cs.BookingService:=cs.BookingService.me
	var $salt; $midw; $hour : 4D.Entity
	var $rows : Collection
	$salt:=ds.Production.query("code = :1"; "SALT").first()
	$midw:=ds.Production.query("code = :1"; "MIDW").first()
	$hour:=ds.Production.query("code = :1"; "HOUR").first()
	$rows:=$s.schedule($salt; !2027-03-02!; !2027-03-06!)
	This.equal("evening show, Tuesday to Saturday"; $rows.length; 5)
	This.equal("no show on a long get-in day"; $rows.query("onDate = :1"; !2027-03-02!).length; 0)
	This.equal("two shows on Saturday"; $rows.query("onDate = :1"; !2027-03-06!).length; 2)
	This.equal("family show, Wednesday to Sunday"; $s.schedule($midw; !2027-03-03!; !2027-03-07!).length; 7)
	This.equal("a short get-in allows a first night"; $s.schedule($hour; !2027-03-02!; !2027-03-02!).length; 1)
	This.equal("no evening show on Sunday"; $s.schedule($salt; !2027-03-02!; !2027-03-07!).query("onDate = :1"; !2027-03-07!).length; 0)

Function bookings()
	var $s : cs.BookingService:=cs.BookingService.me
	var $r; $d : Object
	var $b : cs.BookingEntity
	var $n : Integer
	$d:=This.pencilData("CANT"; "SALT"; !2027-03-02!; !2027-03-06!)
	$d.endsOn:=!2027-03-01!
	This.refused("the end before the start"; $s.pencil($d); "last day")
	$d:=This.pencilData("CANT"; "SALT"; !2027-03-02!; !2027-03-06!)
	$d.splitPct:=120
	This.refused("a split over 100%"; $s.pencil($d); "between 0 and 100")
	$d.splitPct:=70
	$d.guarantee:=0
	This.refused("a versus deal without a guarantee"; $s.pencil($d); "guarantee")
	$d.guarantee:=1000000
	$r:=$s.pencil($d)
	This.check("a pencil is created"; $r.success; String($r.number))
	This.equal("it ranks behind the Lewes pencil"; $r.rank; 2)
	This.refused("the same pencil twice"; $s.pencil($d); "already pencilled")
	This.refused("confirming a stage that is too small"; $s.confirm(This.booking("LEWE"; "SALT"; !2027-03-02!).ID); "Stage width")
	$d:=This.pencilData("HARR"; "SALT"; !2027-03-02!; !2027-03-06!)
	This.refused("confirming a venue taken by the other tour"; $s.confirm($s.pencil($d).bookingID); "is taken by")
	$d:=This.pencilData("TRUR"; "SALT"; !2027-02-28!; !2027-03-01!)
	This.refused("confirming a drive that cannot be made"; $s.confirm($s.pencil($d).bookingID); "in time")
	$r:=$s.confirm($r.bookingID)
	$b:=This.booking("CANT"; "SALT"; !2027-03-02!)
	This.check("Canterbury is confirmed"; $r.success && ($b.status="confirmed"); String($r.message))
	This.equal("performances created"; $b.performances.length; 5)
	This.equal("calls created, twelve per performance"; ds.CastCall.query("performance.bookingID = :1"; $b.ID).length; 60)
	This.equal("the competing pencils are released"; $r.released; 2)
	This.equal("the next truck now starts from Canterbury"; This.booking("CARD"; "SALT"; !2027-03-09!).journey.fromPlace; "Canterbury")
	This.refused("confirming twice"; $s.confirm($b.ID); "only a pencil")
	This.refused("playing a booking in the future"; $s.markPlayed($b.ID); "last performance")
	This.refused("cancelling without a reason"; $s.cancel($b.ID; ""); "reason")
	$r:=cs.LogisticsService.me.bookStay($b.ID; "Test House"; 2; 5000; "Test"; "")
	This.check("rooms are booked for it"; $r.success; String($r.message))
	$r:=$s.cancel($b.ID; "Test")
	$b.reload()
	This.equal("cancelling gives the rooms back"; cs.LogisticsService.me.roomNightsBooked($b); 0)
	This.equal("and their cost is reversed"; ds.Cost.query("bookingID = :1"; $b.ID).sum("amount"); 0)
	This.check("cancelling releases everything"; $r.success && ($b.packingList=Null) && ($b.journey=Null) && ($b.performances.query("status = :1"; "scheduled").length=0) && (ds.CastCall.query("performance.bookingID = :1 and status # :2"; $b.ID; "released").length=0); "")
	This.equal("the next truck starts from King's Lynn again"; This.booking("CARD"; "SALT"; !2027-03-09!).journey.fromPlace; "King's Lynn")
	This.refused("cancelling a settled booking"; $s.cancel(This.booking("SHRW"; "SALT"; !2027-01-12!).ID; "x"); "no longer be cancelled")
	This.refused("cancelling a loaded booking"; $s.cancel(This.booking("DURH"; "SALT"; !2027-02-09!).ID; "x"); "already loaded")
	This.check("holidays are pointed out"; $s.checks(This.booking("KILK"; "SALT"; !2027-03-16!)).query("text = :1"; "@Patrick@").length=1; "")
	$n:=ds.AuditEntry.query("entity = :1 and entityID = :2"; "Booking"; $b.ID).length
	This.equal("each change is in the audit trail"; $n; 4)  // pencilled, confirmed, rooms booked, cancelled

// A failure half way must leave no trace
Function rollback()
	var $before; $after : Object
	var $r : Object
	var $b : cs.BookingEntity
	$b:=This.booking("STIR"; "MIDW"; !2027-03-10!)
	$before:=This.counts()
	$r:=cs.Db.me.atomic(This; This.confirmThenFail; [$b.ID])
	$after:=This.counts()
	This.check("the failure is reported"; Not($r.success) && ($r.message="Stopped on purpose"); $r.message)
	This.equal("all counts are as before"; JSON Stringify($after); JSON Stringify($before))
	$b.reload()
	This.equal("the booking is still a pencil"; $b.status; "pencilled")
	$r:=cs.Db.me.atomic(This; This.breakReference; [])
	This.check("a booking without a venue cannot be saved unnoticed"; Not($r.success); $r.message)
	This.equal("and leaves nothing"; JSON Stringify(This.counts()); JSON Stringify($before))

Function confirmThenFail($id : Integer) : Object
	cs.BookingService.me._confirm($id)
	cs.Db.me.fail("Stopped on purpose")
	return {}

Function breakReference() : Object
	cs.BookingService.me._pencil({productionID: 0; venueID: 0; startsOn: !2027-05-01!; endsOn: !2027-05-02!; dealType: "split"; splitPct: 70; guarantee: 0})
	return {}

Function counts() : Object
	var $o : Object:={}
	var $t : Text
	For each ($t; ["Booking"; "Performance"; "CastCall"; "PackingList"; "PackingLine"; "Journey"; "AuditEntry"; "Settlement"; "IssuedDocument"; "Cost"])
		$o[$t]:=ds[$t].all().length
	End for each
	$o.numbers:=ds.Counter.all().sum("current")
	return $o

Function company()
	var $s : cs.CompanyService:=cs.CompanyService.me
	var $r : Object
	var $lead; $swing; $tam : Integer
	var $calls : 4D.EntitySelection
	$lead:=This.id("Person"; "P01")
	$swing:=This.id("Person"; "P08")
	This.refused("an absence without a reason"; $s.recordAbsence($lead; !2027-02-17!; !2027-02-18!; ""); "reason")
	This.refused("an absence that ends before it starts"; $s.recordAbsence($lead; !2027-02-18!; !2027-02-17!; "x"); "on or after")
	This.refused("an absence over performances already played"; $s.recordAbsence($lead; !2027-02-03!; !2027-02-04!; "x"); "already appeared")
	$r:=$s.recordAbsence($lead; !2027-02-17!; !2027-02-18!; "Flu")
	This.check("the understudy takes over"; $r.success && ($r.gaps=0) && ($r.changes=2); String($r.changes)+" changes")
	// the swing is used up now: a second absence needs a chain
	$r:=$s.recordAbsence(This.id("Person"; "P02"); !2027-02-17!; !2027-02-17!; "Voice")
	This.check("a chain or an honest gap is found"; $r.success; String($r.changes)+" changes, "+String($r.gaps)+" gaps")
	This.equal("nobody plays two parts at once"; This.doubleCalls(); 0)
	$calls:=ds.CastCall.query("performance.onDate = :1 and personID in :2"; !2027-02-17!; [$lead; This.id("Person"; "P02")])
	This.equal("absent people have no calls"; $calls.length; 0)
	This.refused("the same absence twice"; $s.recordAbsence($lead; !2027-02-18!; !2027-02-19!; "x"); "already has an absence")
	$r:=$s.withdrawAbsence(ds.Absence.query("personID = :1 and status = :2"; $lead; "recorded").first().ID)
	$s.withdrawAbsence(ds.Absence.query("personID = :1 and status = :2"; This.id("Person"; "P02"); "recorded").first().ID)
	$calls:=ds.CastCall.query("performance.onDate = :1 and role.name = :2"; !2027-02-17!; "Mercy Tallow")
	This.check("withdrawing brings the lead back"; $r.success && ($calls.first().personID=$lead) && ($calls.first().status="called"); "")
	This.refused("withdrawing twice"; $s.withdrawAbsence(ds.Absence.query("personID = :1"; $lead).first().ID); "already been withdrawn")
	var $b : cs.BookingEntity
	$b:=This.booking("SHRW"; "MIDW"; !2027-02-17!)
	This.equal("seeded gaps for Shrewsbury"; ds.CastCall.query("performance.bookingID = :1 and status = :2 and role.required = true"; $b.ID; "uncovered").length; 7)
	This.refused("a relief for a covered part"; $s.engageRelief($b.ID; ds.Role.query("name = :1"; "Pim").first().ID; "Some One"; 60000); "already covered")
	$r:=$s.engageRelief($b.ID; ds.Role.query("name = :1"; "Bird puppets").first().ID; "Isolde Farrant"; 60000)
	This.check("a relief fills the gaps"; $r.success && ($r.covered=7); String($r.covered))
	This.equal("twelve parts make a full row for thirteen people"; $s.matrix(This.id("Production"; "SALT"); !2027-02-15!; 28).length; 13)
	This.refused("a driver without a licence"; cs.LogisticsService.me.assignDriver($b.journey.ID; $lead); "HGV licence")

Function packing()
	var $s : cs.PackingService:=cs.PackingService.me
	var $b : cs.BookingEntity:=This.booking("HEXH"; "SALT"; !2027-02-16!)
	var $list; $big; $small; $asset : 4D.Entity
	var $line : cs.PackingLineEntity
	var $r; $t : Object
	$list:=$b.packingList
	$big:=ds.Vehicle.query("code = :1"; "BERT").first()
	$small:=ds.Vehicle.query("code = :1"; "JUNO").first()
	$line:=$list.lines.query("asset.code = :1"; "SN-04").first()
	$asset:=$line.asset
	This.equal("nine radio packs needed, seven free"; $line.qtyAllocated; 7)
	This.check("stock is never promised twice"; ($line.qtyAllocated+This.booking("SHRW"; "MIDW"; !2027-02-17!).packingList.lines.query("asset.code = :1"; "SN-04").first().qtyAllocated)<=($asset.qtyOwned-$asset.qtyRepair); "")
	This.refused("loading an incomplete list"; $s.load($list.ID; $big.ID; "Test"); "not complete")
	This.refused("packing more than there is"; $s.pack($line.ID; 9); "available to pack")
	$r:=$s.hire($line.ID)
	This.equal("two hired for five days"; $r.cost; 2*5*2400)
	This.refused("hiring again"; $s.hire($line.ID); "Nothing is missing")
	This.equal("the hire is charged once"; $b.costs.query("category = :1"; "Hire").length; 1)
	$r:=$s.packAll($list.ID)
	This.equal("the list is packed"; $r.status; "packed")
	$t:=$s.totals($b.packingList)
	This.equal("pieces"; $t.required; 146)
	This.check("departments add up to the load"; (Abs($t.byCategory.sum("weight")-$t.weight)<0.001) && (Abs($t.byCategory.sum("volume")-$t.volume)<0.001); String(Round($t.weight; 1))+" kg, "+String(Round($t.volume; 2))+" m³")
	This.refused("a truck that is too small"; $s.load($list.ID; $small.ID; "Test"); "holds 38.0")
	$r:=$s.load($list.ID; $big.ID; "Test")
	This.check("the right truck is loaded"; $r.success; String($r.message))
	This.refused("loading twice"; $s.load($list.ID; $big.ID; "Test"); "already loaded")
	This.refused("changing a loaded list"; $s.pack($line.ID; 0); "truck has gone")
	This.refused("unloading after the get-in"; $s.unload(This.booking("DURH"; "SALT"; !2027-02-09!).packingList.ID); "get-in has begun")
	$r:=$s.unload($list.ID)
	This.check("unloading before the truck leaves"; $r.success; String($r.message))
	This.refused("unloading twice"; $s.unload($list.ID); "not loaded")
	This.check("and loading again"; $s.load($list.ID; $big.ID; "Test").success; "")
	$list:=This.booking("SHRW"; "MIDW"; !2027-02-17!).packingList
	$s.packAll($list.ID)
	This.refused("one truck for two tours"; $s.load($list.ID; $big.ID; "Test"); "out with another production")

Function settlement()
	var $s : cs.SettlementService:=cs.SettlementService.me
	var $b : cs.BookingEntity:=This.booking("PERT"; "SALT"; !2027-02-02!)
	var $r; $o; $r2 : Object
	var $p : cs.PerformanceEntity
	var $first; $second : 4D.Entity
	$p:=$b.performances.first()
	This.refused("more people than seats"; $s.recordReturns($p.ID; 480; 1; 100); "more people")
	This.refused("takings without tickets"; $s.recordReturns($p.ID; 0; 1; 100); "ticket")
	This.refused("returns before the performance"; $s.recordReturns(This.booking("HEXH"; "SALT"; !2027-02-16!).performances.first().ID; 1; 0; 100); "from the day")
	This.refused("settling a booking that has not been played"; $s.issue(This.booking("HEXH"; "SALT"; !2027-02-16!).ID; ""); "needs a played booking")
	$r:=$s.issue($b.ID; "")
	This.check("version 1 is issued"; $r.success && ($r.version=1); String($r.message))
	$b.reload()
	This.equal("the booking is settled"; $b.status; "settled")
	$first:=$s.current($b)
	$o:=$s.figures($b)
	This.equal("the statement holds the calculated amount"; $first.due; $o.due)
	This.equal("takings equal the sum of the performances"; $first.gross; $b.performances.sum("gross"))
	$r2:=$s.issue($b.ID; "")
	This.check("issuing again changes nothing"; $r2.existing && ($r2.settlementID=$r.settlementID); "")
	This.refused("a deduction of nothing"; $s.addLine($b.ID; "recharge"; "x"; 0); "greater than zero")
	$s.addLine($b.ID; "recharge"; "Extra crew"; 31000)
	This.refused("the same deduction twice"; $s.addLine($b.ID; "recharge"; "Extra crew"; 31000); "already been entered")
	This.check("the statement is out of date"; $s.isStale($b); "")
	This.refused("a correction without a reason"; $s.issue($b.ID; ""); "why")
	$r2:=$s.issue($b.ID; "Late crew recharge")
	$second:=ds.Settlement.get($r2.settlementID)
	$first.reload()
	This.check("version 2 replaces version 1 under the same number"; ($second.version=2) && ($first.status="superseded") && ($first.number=$second.number); $second.number)
	This.equal("the difference is the recharge"; $first.due-$second.due; 31000)
	This.equal("one valid statement"; ds.Settlement.query("bookingID = :1 and status = :2"; $b.ID; "issued").length; 1)

Function costs()
	var $s : cs.SettlementService:=cs.SettlementService.me
	var $id : Integer:=This.booking("DURH"; "SALT"; !2027-02-09!).ID
	var $r : Object
	var $sum : Real
	var $rows : Collection
	var $p : 4D.Entity
	$sum:=ds.Cost.query("bookingID = :1"; $id).sum("amount")
	$r:=$s.addCost($id; "Travel"; "Tolls"; 1500; "test-key")
	This.check("a cost is recorded"; $r.success; "")
	This.refused("the same key twice"; $s.addCost($id; "Travel"; "Tolls"; 1500; "test-key"); "already been recorded")
	This.refused("an unknown category"; $s.addCost($id; "Biscuits"; "x"; 1; ""); "category")
	This.check("a reversal"; $s.reverseCost($r.costID).success; "")
	This.refused("reversing twice"; $s.reverseCost($r.costID); "already been reversed")
	This.equal("the total is as before"; ds.Cost.query("bookingID = :1"; $id).sum("amount"); $sum)
	For each ($p; ds.Production.all())
		$rows:=$s.budget($p.ID)
		This.equal("costs in the budget of "+$p.title; $rows.query("category # :1"; "Wages").sum("actual")+$rows.query("category # :1"; "Wages").sum("committed"); ds.Cost.query("booking.productionID = :1"; $p.ID).sum("amount"))
	End for each
	// one person, one week: seven days of a weekly fee plus per diems
	$p:=ds.Production.new()
	$p.code:="TEST"
	$p.title:="Test"
	$p.save()
	var $k : 4D.Entity
	$k:=ds.Contract.new()
	$k.number:="CT-TEST"
	$k.personID:=This.id("Person"; "P23")
	$k.productionID:=$p.ID
	$k.startsOn:=!2027-06-07!
	$k.endsOn:=!2027-06-20!
	$k.weeklyFee:=70000
	$k.perDiem:=2000
	$k.status:="signed"
	$k.save()
	This.equal("wages for one week"; $s.wages($p.ID; !2027-06-07!; !2027-06-13!); 84000)
	This.equal("wages stop with the contract"; $s.wages($p.ID; !2027-06-14!; !2027-07-31!); 84000)
	$k.drop()
	$p.drop()

Function documents()
	var $d : cs.DocumentService:=cs.DocumentService.me
	var $b : cs.BookingEntity:=This.booking("PERT"; "SALT"; !2027-02-02!)
	var $doc : 4D.Entity
	var $r; $r2 : Object
	var $rows; $pages : Collection
	var $n : Integer
	$doc:=ds.IssuedDocument.query("bookingID = :1 and status = :2"; $b.ID; "current").first()
	$rows:=$doc.snapshot.blocks
	This.equal("statement: rows equal performances"; $rows.query("t = :1 and layout = :2"; "row"; "show").length; $b.performances.length)
	This.equal("statement: the last total is the amount due"; $rows.query("t = :1 and layout = :2"; "total"; "money").pop().c[1]; cs.Fmt.me.money(cs.SettlementService.me.current($b).due))
	This.equal("statement: total takings"; $rows.query("t = :1 and layout = :2"; "total"; "show").first().c[5]; cs.Fmt.me.money($b.performances.sum("gross")))
	This.check("the snapshot matches its checksum"; $d.verify($doc); "")
	$doc.snapshot.blocks[0].t:="changed"
	This.check("a changed snapshot is noticed"; Not($d.verify($doc)); "")
	$doc.reload()
	$r:=$d.issue("Packing list"; This.booking("HEXH"; "SALT"; !2027-02-16!).ID; {})
	$r2:=$d.issue("Packing list"; This.booking("HEXH"; "SALT"; !2027-02-16!).ID; {})
	This.check("issuing twice gives one document"; $r2.success && $r2.existing && ($r.documentID=$r2.documentID); String($r2.message)+String($r.number))
	$r:=$d.issue("Tour book"; This.id("Production"; "SALT"); {})
	$doc:=ds.IssuedDocument.get($r.documentID)
	$pages:=cs.PdfRenderer.new().paginate($doc.snapshot.blocks)
	$n:=ds.Booking.query("production.code = :1 and status = :2 and endsOn >= :3"; "SALT"; "confirmed"; cs.Fmt.me.today()).length
	This.check("the tour book has a page for every date, plus cover, route and company"; $pages.length>=($n+3); String($pages.length)+" pages, "+String($n)+" dates")
	This.check("no page is overfull"; $pages.every(Formula($1.value.map(Formula(cs.PdfRenderer.new().height($1.value))).sum()<=660)); "")
	This.refused("a tour book without dates ahead"; $d.issue("Tour book"; This.id("Production"; "HOUR"); {}); "no confirmed dates")
	This.refused("a comparison of nothing"; $d.issue("Venue comparison"; This.id("Production"; "SALT"); {venues: []; from: !2027-03-02!; to: !2027-03-06!}); "at least one")

Function search()
	var $s : cs.SearchService:=cs.SearchService.me
	var $all : Collection
	var $n : Integer
	$all:=$s.run({kind: "Bookings"; text: "Hexham"; status: ""; from: !00-00-00!; to: !00-00-00!; minSeats: 0})
	This.equal("bookings in Hexham"; $all.length; 2)
	This.equal("only confirmed ones"; $s.run({kind: "Bookings"; text: "Hexham"; status: "confirmed"; from: !00-00-00!; to: !00-00-00!; minSeats: 0}).length; 1)
	$all:=$s.run({kind: "Bookings"; text: ""; status: ""; from: !2027-02-09!; to: !2027-02-14!; minSeats: 0})
	This.equal("bookings in this week"; $all.length; 2)
	This.equal("venues with 450 seats or more"; $s.run({kind: "Venues"; text: ""; status: ""; from: !00-00-00!; to: !00-00-00!; minSeats: 450}).length; ds.Venue.query("capacity >= 450").length)
	This.check("a part finds its people"; $s.run({kind: "People"; text: "Mercy"; status: ""; from: !00-00-00!; to: !00-00-00!; minSeats: 0}).length=3; "")
	$all:=$s.run({kind: "Everything"; text: ""; status: ""; from: !00-00-00!; to: !00-00-00!; minSeats: 0})
	$n:=$s.facets($all; "kind").sum("count")
	This.equal("the chips add up"; $n; $all.length)
	This.equal("an @ in the text is only a character"; $s.run({kind: "Everything"; text: "zzz@"; status: ""; from: !00-00-00!; to: !00-00-00!; minSeats: 0}).length; 0)
	This.check("CSV quotes quotes"; Position("\"\"nice\"\""; $s.csv([{kind: "a"; ref: "b"; title: "a \"nice\" one"; detail: ""; status: ""; date: ""}]))>0; "")

Function services()
	var $j; $r : Object
	var $rows : Collection
	var $v : 4D.Entity
	$j:=JSON Parse(File("/RESOURCES/fixtures/holidays.json").getText(); Is object)
	$rows:=cs.HolidayAPI.new().parse("IE"; $j.sets.query("country = :1 and year = :2"; "IE"; 2027).first().body)
	This.check("Nager.Date: St Patrick's Day"; $rows.query("onDate = :1"; !2027-03-17!).length=1; String($rows.length)+" days")
	$j:=JSON Parse(File("/RESOURCES/fixtures/weather.json").getText(); Is object)
	$rows:=cs.WeatherAPI.new().parse($j.sets[0].body)
	This.check("Open-Meteo: five days with numbers"; ($rows.length=5) && (Value type($rows[0].tMax)=Is real); String($rows.length))
	This.equal("a year earlier is filed under this year"; cs.WeatherAPI.new().shiftYear($rows)[0].onDate; !2027-02-09!)
	$j:=JSON Parse(File("/RESOURCES/fixtures/nominatim.json").getText(); Is object)
	$rows:=cs.PlaceAPI.new().parsePlaces($j.body)
	This.check("Nominatim: a position in Hexham"; ($rows.length>0) && (Abs($rows[0].latitude-54.97)<0.05); "")
	$j:=JSON Parse(File("/RESOURCES/fixtures/nearby.json").getText(); Is object)
	$v:=ds.Venue.query("code = :1"; "DURH").first()
	$rows:=cs.PlaceAPI.new().parseNearby($j.sets.query("venue = :1"; "DURH").first().body; $v.latitude; $v.longitude)
	This.check("Overpass: beds sorted by distance, within reach"; ($rows.length>2) && ($rows[0].distanceM<=$rows[1].distanceM) && ($rows.max("distanceM")<1000); String($rows.length))
	This.check("a broken answer is refused"; This.throws(Formula(cs.WeatherAPI.new().parse({error: True}))); "")
	This.check("an empty answer is refused"; This.throws(Formula(cs.PlaceAPI.new().parseNearby({}; 0; 0))); "")
	This.equal("addresses are encoded"; cs.Http.new().encode("Nun's Island, é"); "Nun%27s%20Island%2C%20%C3%A9")
	$r:=cs.Http.new().getJSON("Test"; "http://127.0.0.1:9/nothing")
	This.check("no network: a message, not a crash"; Not($r.success) && ($r.message#""); $r.message)
	This.check("the failure is in the log"; ds.ApiLog.query("service = :1 and success = false"; "Test").length=1; "")
	This.check("cached holidays survive a failed refresh"; ds.PublicHoliday.query("country = :1"; "GB").length>0; "")

Function throws($f : 4D.Function) : Boolean
	Try
		$f.call()
	Catch
		return True
	End try
	return False

Function preferences()
	var $file : 4D.File:=Folder(Temporary folder; fk platform path).file("stagecraft-test-prefs.json")
	var $p : cs.Prefs
	var $n : Integer
	If ($file.exists)
		$file.delete()
	End if
	$p:=cs.Prefs.new($file)
	This.equal("defaults"; $p.current.family; "velvet")
	$p.current.family:="harbour"
	$p.keepSearch("a"; {text: "x"})
	$p.keepSearch("a"; {text: "y"})
	$p:=cs.Prefs.new($file)
	This.check("saved and read back"; ($p.current.family="harbour") && ($p.current.savedSearches.length=1) && ($p.current.savedSearches[0].criteria.text="y"); "")
	This.check("a search needs a name"; Not($p.keepSearch(""; {}).success); "")
	$file.setText("{ broken")
	This.equal("a damaged file gives the defaults"; cs.Prefs.new($file).current.family; "velvet")
	$file.delete()

// WCAG contrast of text on its background in all six themes
Function colours()
	var $t : cs.Theme:=cs.Theme.new("velvet"; "light"; "footlight")
	var $fam; $pair : Text
	var $dark : Boolean
	var $p : Object
	var $worst; $r : Real
	var $a : Collection
	For each ($fam; $t.families())
		For each ($dark; [False; True])
			$p:=$t.palette($fam; $dark)
			$worst:=21
			For each ($pair; ["text card"; "text bg"; "text alt"; "muted card"; "muted bg"; "barText bar"; "barMuted bar"; "good card"; "warn card"; "bad card"])
				$a:=Split string($pair; " ")
				$r:=This.contrast($p[$a[0]]; $p[$a[1]])
				$worst:=$r<$worst ? $r : $worst
			End for each
			This.check($p.name+" is readable"; $worst>=4.5; "lowest contrast "+String(Round($worst; 2)))
		End for each
	End for each

Function contrast($a : Text; $b : Text) : Real
	var $x; $y : Real
	$x:=This.luminance($a)+0.05
	$y:=This.luminance($b)+0.05
	return $x>$y ? $x/$y : $y/$x

Function luminance($hex : Text) : Real
	var $v; $i : Integer
	var $c; $sum : Real
	var $w : Collection:=[0.2126; 0.7152; 0.0722]
	$v:=cs.Theme.new("velvet"; "light"; "").rgb($hex)
	For ($i; 0; 2)
		$c:=(($v\(256^(2-$i)))%256)/255
		$sum+=$w[$i]*($c<=0.03928 ? ($c/12.92) : ((($c+0.055)/1.055)^2.4))
	End for
	return $sum

Function drawings()
	var $s : cs.Scenic:=cs.Scenic.new(cs.Theme.new("velvet"; "dark"; "rose").c)
	var $b : cs.BookingEntity:=This.booking("DURH"; "SALT"; !2027-02-09!)
	var $svg : Text
	var $all : Object:={}
	var $k : Text
	var $w; $h : Integer
	var $pic : Picture
	$all.strip:=$s.strip(!2027-01-11!; 91; $b.ID; 1320; 104)
	$all.month:=$s.month(!2027-02-01!; $b.ID; 780; 518)
	$all.cues:=$s.cueLights(cs.BookingService.me.readiness($b); 424; 176)
	$all.day:=$s.dayLine(cs.DayService.me.runningOrder($b; !2027-02-13!); "#A33A4E"; 406; 516)
	$all.matrix:=$s.matrix(cs.CompanyService.me.matrix($b.productionID; !2027-02-08!; 28); !2027-02-08!; 28; 0; 900; 35)
	$all.stages:=$s.stagePlans($b.production; cs.VenueService.me.compare($b.production; [$b.venueID]; $b.startsOn; $b.endsOn); 848; 344)
	$all.cover:=$s.proscenium("#A33A4E")
	For each ($k; $all)
		$svg:=$all[$k]
		$pic:=$s.picture($svg)
		PICTURE PROPERTIES($pic; $w; $h)
		This.check($k+" is a picture"; ($w>0) && ($h>0); String($w)+" × "+String($h))
	End for each
	This.equal("the running order of the last day ends with the get-out"; cs.DayService.me.runningOrder($b; !2027-02-13!).pop().title; "Get-out")
	This.check("names are escaped"; Position("&lt;b&gt;"; $s.label(0; 0; "<b>"; 10; "#000000"; ""))>0; "")

Function pdf()
	var $d : 4D.Entity
	var $file : 4D.File
	var $r : Object
	For each ($d; [ds.IssuedDocument.query("kind = :1 and status = :2"; "Tour book"; "current").first(); ds.IssuedDocument.query("kind = :1 and version = 2"; "Venue settlement").first()])
		$file:=Folder("/PACKAGE/out/test-pdf").file($d.number+".pdf")
		$r:=cs.PdfRenderer.new().render($d; $file)
		This.check($d.kind+" is written"; $r.success && ($file.size>8000); $r.message+", "+String($file.size\1024)+" KB")
	End for each

Function register()
	cs.RecordTests.new(This).run()

Function reset()
	var $before : Integer:=ds.AppMeta.query("metaKey = :1"; "seedVersion").first().ID
	var $r : Object
	$r:=cs.SeedData.new().reset()
	This.check("the season is rebuilt"; $r.success; String($r.message))
	This.equal("33 bookings again"; ds.Booking.all().length; 33)
	This.equal("the test pencils are gone"; ds.Booking.query("venue.code = :1 and startsOn = :2"; "TRUR"; !2027-02-28!).length; 0)
	This.equal("no relief left"; ds.Person.query("name = :1"; "Isolde Farrant").length; 0)
