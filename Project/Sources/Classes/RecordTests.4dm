// Automated checks of the register: creating, editing, refusing, retiring and deleting the four
// kinds of record, and what an edit does to bookings. Called by cs.TestSuite.
property t : cs.TestSuite
property s : cs.RecordService

Class constructor($t : cs.TestSuite)
	This.t:=$t
	This.s:=cs.RecordService.me

Function run()
	var $g : Text
	For each ($g; ["validation"; "creation"; "flows"; "editing"; "conflicts"; "rollback"; "contracts"; "castAndKit"; "stock"; "venues"; "history"; "removal"; "finding"])
		This.t.group:="register, "+$g
		Try
			This[$g]()
		Catch
			This.t.check("runs to the end"; False; Last errors.extract("message").join(" / "))
		End try
	End for each

Function id($table : Text; $code : Text) : Integer
	return This.t.id($table; $code)

Function open($kind : Text; $table : Text; $code : Text) : Object
	return This.s.open($kind; This.id($table; $code))

// Saves, agreeing to whatever the edit does to confirmed bookings
Function agree($d : Object) : Object
	var $r : Object:=This.s.save($d)
	If (Bool($r.consent))
		$d.consent:=$r.effects.join("\n")
		$r:=This.s.save($d)
	End if
	return $r

Function venue($name : Text; $city : Text) : Object
	var $d : Object:=This.s.open("venue"; 0)
	$d.name:=$name
	$d.city:=$city
	$d.latitude:=52.06
	$d.longitude:=1.15
	$d.capacity:=380
	$d.stageW:=11
	$d.stageD:=9
	$d.flyH:=7
	$d.powerA:=200
	$d.loading:="Level dock"
	return $d

Function counts() : Text
	return ["Production"; "Role"; "Casting"; "ManifestLine"; "BudgetLine"; "Venue"; "Person"; "Contract"; "Asset"; "AuditEntry"; "CastCall"; "PackingLine"; "Counter"].map(Formula(String(ds[$1.value].all().length))).join("/")

// ------------------------------------------------------------- what is refused
Function validation()
	var $d; $r : Object
	var $before : Text:=This.counts()
	$d:=This.s.open("production"; 0)
	This.t.refused("an empty production"; This.s.save($d); "title")
	$d.title:="Test"
	$d.openedOn:=!2027-05-10!
	$d.closesOn:=!2027-05-01!
	This.t.refused("a tour that ends before it starts"; This.s.save($d); "last day on or after")
	$d.closesOn:=!2027-06-30!
	$d.roles:=[{ID: 0; name: "Ada"; department: "Cast"; required: True; cast: []}; {ID: 0; name: "Ada"; department: "Cast"; required: True; cast: []}]
	This.t.refused("two parts with one name"; This.s.save($d); "two parts called Ada")
	$d.roles:=[{ID: 0; name: "Ada"; department: "Cast"; required: True; cast: [This.id("Person"; "P01"); This.id("Person"; "P01")]}]
	This.t.refused("the same person twice in a part"; This.s.save($d); "named twice")
	$d.roles:=[]
	$d.kit:=[{ID: 0; assetID: This.id("Asset"; "LX-01"); qty: 0}]
	This.t.refused("a kit line without a number"; This.s.save($d); "1 or more")
	$d.kit:=[]
	$d.code:="SALT"
	This.t.refused("a code in use"; This.s.save($d); "already taken")
	$d:=This.s.open("venue"; 0)
	$r:=This.s.save($d)
	This.t.refused("an empty venue"; $r; "position is missing")
	This.t.check("every problem is listed at once"; (Position("name and a town"; $r.message)>0) && (Position("seats"; $r.message)>0); "")
	$d:=This.venue("Test"; "Ipswich")
	$d.curfew:=8
	This.t.refused("a curfew before the get-in"; This.s.save($d); "curfew must be later")
	$d.curfew:=23
	$d.latitude:=-33
	This.t.refused("a position on the other side of the world"; This.s.save($d); "Latitude")
	$d:=This.s.open("person"; 0)
	$d.name:="Test Person"
	$d.email:="nobody"
	This.t.refused("half an e-mail address"; This.s.save($d); "e-mail")
	$d.email:=""
	$d.contracts:=[{ID: 0; productionID: This.id("Production"; "SALT"); startsOn: !2027-03-01!; endsOn: !2027-03-20!; weekPounds: 500; dayPounds: 26}; {ID: 0; productionID: This.id("Production"; "SALT"); startsOn: !2027-03-15!; endsOn: !2027-03-30!; weekPounds: 500; dayPounds: 26}]
	This.t.refused("two contracts at once for one show"; This.s.save($d); "overlap")
	$d.contracts.pop()
	$d.contracts[0].weekPounds:=0
	This.t.refused("a contract without a fee"; This.s.save($d); "weekly fee")
	$d:=This.s.open("stock"; 0)
	$d.name:="Test lamp"
	$d.weightKg:=4
	$d.volumeM3:=0.02
	$d.qtyOwned:=3
	$d.qtyRepair:=4
	This.t.refused("more in repair than owned"; This.s.save($d); "in repair must be between 0 and the 3")
	$d.qtyRepair:=0
	$d.weightKg:=Null
	This.t.refused("an item without a weight"; This.s.save($d); "weight of one piece")
	This.t.equal("refused records leave nothing behind"; This.counts(); $before)

// ------------------------------------------------------------- new records
Function creation()
	var $d; $r : Object
	var $e : 4D.Entity
	$d:=This.s.open("stock"; 0)
	$d.name:="Tin moon, 1.8 m"
	$d.category:="Scenery"
	$d.qtyOwned:=2
	$d.weightKg:=21
	$d.volumeM3:=0.4
	$d.hirePounds:=18.5
	$r:=This.s.save($d)
	$e:=ds.Asset.get($r.id)
	This.t.check("equipment is created"; $r.success && $r.created && ($e.code="SC-12") && ($e.hireDay=1850) && Not($e.retired); $e.code)
	$r:=This.s.save(This.venue("Wherry Theatre"; "Ipswich"))
	$e:=ds.Venue.get($r.id)
	This.t.check("a venue is created with a code from its town"; $r.success && ($e.code="IPSW") && ($e.capacity=380) && ($e.geoSource="Typed in"); $e.code)
	$d:=This.s.open("production"; 0)
	$d.title:="The Tin Moon"
	$d.strapline:="One lamp, two liars"
	$d.author:="Perpetua Lisle"
	$d.pattern:="studio"
	$d.getInHours:=5
	$d.runMinutes:=80
	$d.intervalMinutes:=0
	$d.stageW:=7
	$d.openedOn:=!2027-05-03!
	$d.closesOn:=!2027-06-26!
	$d.kit:=[{ID: 0; assetID: This.id("Asset"; "SC-12"); qty: 3}; {ID: 0; assetID: This.id("Asset"; "PR-01"); qty: 1}]
	$d.budget.query("category = :1"; "Hire").first().pounds:=900
	$r:=This.s.save($d)
	$e:=ds.Production.get($r.id)
	This.t.check("a production is created with kit and budget"; $r.success && ($e.code="TIN") && ($e.status="planned") && ($e.manifest.length=2) && (ds.BudgetLine.query("productionID = :1 and category = :2"; $e.ID; "Hire").first().planned=90000); $e.code+" "+$e.status)
	$d:=This.s.open("person"; 0)
	$d.name:="Ignatius Bell"
	$d.department:="Cast"
	$d.licence:="HGV class 2"
	$d.email:="ignatius.bell@example.com"
	$d.contracts:=[{ID: 0; productionID: This.id("Production"; "TIN"); startsOn: !2027-04-26!; endsOn: !2027-06-27!; weekPounds: 595.5; dayPounds: 26}]
	$r:=This.s.save($d)
	$e:=ds.Person.get($r.id)
	This.t.check("a person is created with a contract"; $r.success && $e.active && ($e.contracts.length=1) && ($e.contracts.first().weeklyFee=59550) && ($e.contracts.first().status="signed"); $e.code+" "+$e.contracts.first().number)
	This.t.equal("contract numbers stay unique"; ds.Contract.query("number = :1"; $e.contracts.first().number).length; 1)
	$d:=This.open("production"; "Production"; "TIN")
	$d.roles:=[{ID: 0; name: "The Moonraker"; department: "Cast"; required: True; cast: [$e.ID]}; {ID: 0; name: "The Constable"; department: "Cast"; required: True; cast: []}]
	$r:=This.s.save($d)
	This.t.check("parts are added and cast"; $r.success && (ds.Casting.query("role.name = :1"; "The Moonraker").first().personID=$e.ID); $r.changed.join(", "))
	This.t.equal("each creation is on record"; ds.AuditEntry.query("action = :1 and entity in :2"; "created"; ["Production"; "Venue"; "Person"; "Asset"]).length; 4)

// ------------------------------------------------------------- the new records at work
Function flows()
	var $r; $row : Object
	var $b : cs.BookingEntity
	var $line : cs.PackingLineEntity
	$row:=cs.VenueService.me.compare(ds.Production.query("code = :1"; "TIN").first(); [This.id("Venue"; "IPSW")]; !2027-05-04!; !2027-05-08!).first()
	This.t.check("the new venue can be compared"; ($row.level="ok") && ($row.km>0); String($row.km)+" km")
	$r:=cs.BookingService.me.pencil(This.t.pencilData("IPSW"; "TIN"; !2027-05-04!; !2027-05-08!))
	This.t.check("the new show is pencilled at the new venue"; $r.success; String($r.number)+String($r.message))
	$r:=cs.BookingService.me.confirm($r.bookingID)
	This.t.check("and confirmed"; $r.success && ($r.performances=5); String($r.message))
	$b:=This.t.booking("IPSW"; "TIN"; !2027-05-04!)
	This.t.equal("the new person is called for every performance"; ds.CastCall.query("performance.bookingID = :1 and person.name = :2 and status = :3"; $b.ID; "Ignatius Bell"; "called").length; 5)
	This.t.equal("the uncast part is an open gap"; ds.CastCall.query("performance.bookingID = :1 and status = :2"; $b.ID; "uncovered").length; 5)
	$line:=$b.packingList.lines.query("asset.code = :1"; "SC-12").first()
	This.t.check("the new kit is on the packing list, one short"; ($line.qtyRequired=3) && ($line.shortfall=1); "")
	This.t.check("the missing piece is hired at the new price"; cs.PackingService.me.hire($line.ID).cost=(5*1850); "")
	This.t.check("the new driver takes the truck"; cs.LogisticsService.me.assignDriver($b.journey.ID; ds.Person.query("name = :1"; "Ignatius Bell").first().ID).success; "")
	$r:=cs.DocumentService.me.issue("Tour book"; $b.productionID; {})
	This.t.check("a tour book is issued"; $r.success && (Position("Wherry Theatre"; JSON Stringify(ds.IssuedDocument.get($r.documentID).snapshot))>0); String($r.number)+String($r.message))
	$r:=cs.DocumentService.me.issue("Packing list"; $b.ID; {})
	This.t.check("a packing list is issued"; $r.success && (Position("Tin moon"; JSON Stringify(ds.IssuedDocument.get($r.documentID).snapshot))>0); String($r.number)+String($r.message))

// ------------------------------------------------------------- edits
Function editing()
	var $d; $r : Object
	var $e : 4D.Entity
	var $n : Integer
	$d:=This.open("venue"; "Venue"; "TRUR")
	$d.contact:="Demelza Quick"
	$r:=This.s.save($d)
	$e:=ds.Venue.query("code = :1"; "TRUR").first()
	This.t.check("a venue is edited"; $r.success && Not($r.created) && ($e.contact="Demelza Quick"); $r.changed.join(", "))
	This.t.equal("only the changed field is on record"; ds.AuditEntry.query("entity = :1 and action = :2 order by ID desc"; "Venue"; "edited").first().detail; $e.name+": contact")
	$n:=ds.AuditEntry.all().length
	$r:=This.s.save(This.open("venue"; "Venue"; "TRUR"))
	This.t.check("saving without a change records nothing"; $r.success && ($r.changed.length=0) && (ds.AuditEntry.all().length=$n); "")
	$r:=This.s.save(This.open("production"; "Production"; "SALT"))
	This.t.check("nor for a production with all its rows"; $r.success && ($r.changed.length=0); $r.changed.join(", ")+String($r.message))
	$d:=This.open("person"; "Person"; "P05")
	$d.name:=Uppercase($d.name)
	$r:=This.s.save($d)
	This.t.check("a change of capitals counts"; $r.success && ($r.changed.indexOf("name")>=0); "")
	$d:=This.open("person"; "Person"; "P05")
	$d.name:="Cressida Voss"
	$d.homeTown:="Whitby"
	$r:=This.s.save($d)
	This.t.check("a person is edited"; $r.success && (ds.Person.query("code = :1"; "P05").first().homeTown="Whitby"); "")
	$d:=This.open("stock"; "Asset"; "PR-05")
	$d.name:="Kitchen table and five chairs"
	$d.hirePounds:=31
	$r:=This.s.save($d)
	This.t.check("equipment is edited"; $r.success && (ds.Asset.query("code = :1"; "PR-05").first().hireDay=3100); "")
	$d:=This.open("production"; "Production"; "TIN")
	$d.strapline:="One lamp, three liars"
	$d.budget.query("category = :1"; "Marketing").first().pounds:=450
	$r:=This.s.save($d)
	This.t.check("a production is edited"; $r.success && (ds.BudgetLine.query("production.code = :1 and category = :2"; "TIN"; "Marketing").first().planned=45000); $r.changed.join(", "))
	$d:=This.open("stock"; "Asset"; "PR-05")
	$d.code:="PR-99"
	This.t.refused("a code never changes"; This.s.save($d); "cannot be changed")

Function conflicts()
	var $mine; $theirs; $r : Object
	var $x : 4D.Entity
	$mine:=This.open("venue"; "Venue"; "TRUR")
	$theirs:=This.open("venue"; "Venue"; "TRUR")
	$theirs.phone:="01632 960 999"
	This.t.check("the first save goes through"; This.s.save($theirs).success; "")
	$mine.phone:="01632 960 111"
	$r:=This.s.save($mine)
	This.t.refused("the second is stopped"; $r; "Somebody else changed")
	This.t.check("and marked as a conflict"; Bool($r.conflict) && (ds.Venue.query("code = :1"; "TRUR").first().phone="01632 960 999"); "")
	$mine:=This.open("production"; "Production"; "TIN")
	$x:=ds.Role.query("name = :1"; "The Constable").first()
	$x.required:=False
	$x.save()
	This.t.check("a changed part is a conflict for the production"; Bool(This.s.save($mine).conflict); "")
	$mine:=This.open("production"; "Production"; "TIN")
	$x.required:=True
	$x.save()
	This.t.check("deleting an outdated version is stopped too"; Bool(This.s.remove($mine).conflict); "")
	This.t.check("and so is retiring one"; Bool(This.s.retire($mine).conflict); "")
	$mine:=This.open("production"; "Production"; "TIN")
	$x:=ds.Casting.new()
	$x.roleID:=ds.Role.query("name = :1"; "The Constable").first().ID
	$x.personID:=This.id("Person"; "P23")
	$x.priority:=1
	$x.save()
	This.t.check("an added understudy is a conflict"; Bool(This.s.save($mine).conflict); "")
	$x.drop()
	$r:=This.s.save(cs.RecordService.me.open("venue"; 0))
	This.t.check("a new record has no conflict"; Not(Bool($r.conflict)); "")

// A failure late in a save undoes the rows written before it
Function rollback()
	var $d; $r : Object
	var $before : Text:=This.counts()
	var $p : 4D.Entity
	$d:=This.open("production"; "Production"; "TIN")
	$d.title:="Changed halfway"
	$d.roles.push({ID: 0; name: "A lamp"; department: "Crew"; required: False; cast: []})
	$d.budget.push({category: "Travel"; pounds: 5})
	$d.roles[2].cast:=[This.id("Person"; "P24")]
	// the budget line is written last; a category longer than the rules allow never gets that far,
	// so the failure is forced by a service that breaks after the parts are saved
	$r:=cs.Db.me.atomic(This; This._breakLate; [$d])
	$p:=ds.Production.query("code = :1"; "TIN").first()
	This.t.check("a late failure undoes everything"; Not($r.success) && ($p.title="The Tin Moon") && (This.counts()=$before); String($r.message))
	This.t.equal("no part is left over"; ds.Role.query("name = :1"; "A lamp").length; 0)
	// asking for consent happens after the rows are written, so it must leave no trace either
	$d:=This.open("production"; "Production"; "SALT")
	$d.roles.remove(0)
	$before:=This.counts()
	$r:=This.s.save($d)
	This.t.check("an edit waiting for consent leaves no trace"; Bool($r.consent) && (This.counts()=$before) && (ds.Role.query("name = :1 and retired = false"; "Mercy Tallow").length=1); String($r.effects.length)+" bookings affected")

Function _breakLate($d : Object) : Object
	cs.ProductionRecord.me.tidy($d)
	cs.ProductionRecord.me.write($d; cs.ProductionRecord.me.entity($d.ID))
	cs.Db.me.require(ds.Role.query("name = :1"; "A lamp").length=1; "The part was not written.")
	cs.Db.me.fail("Broken on purpose after the rows were written.")

// ------------------------------------------------------------- effects on confirmed bookings
Function contracts()
	var $d; $r; $k : Object
	var $e : 4D.Entity
	var $b : cs.BookingEntity
	var $gaps : Integer
	// a principal leaves early: the cascade covers, or there is a gap
	$d:=This.open("person"; "Person"; "P02")
	$k:=$d.contracts[0]
	$k.endsOn:=!2027-03-10!
	$b:=This.t.booking("KILK"; "SALT"; !2027-03-16!)
	$gaps:=ds.CastCall.query("performance.bookingID = :1 and personID = :2"; $b.ID; $d.ID).length
	$r:=This.s.save($d)
	This.t.check("a shorter contract shows who has to be recast"; Bool($r.consent) && (Position("Kilkenny"; $r.effects.join(" "))>0) && (Position("recast"; $r.effects.join(" "))>0); $r.effects.join(" | "))
	$d.consent:="something else"
	This.t.check("consent to other effects does not count"; Bool(This.s.save($d).consent); "")
	$d.consent:=$r.effects.join("\n")
	$r:=This.s.save($d)
	This.t.check("with consent the cast is changed"; $r.success && ($gaps>0) && (ds.CastCall.query("performance.bookingID = :1 and personID = :2"; $b.ID; $d.ID).length=0); String($gaps)+" calls")
	$d:=This.open("person"; "Person"; "P02")
	$d.contracts[0].endsOn:=!2027-04-11!
	$r:=This.agree($d)
	This.t.equal("a longer contract brings them back"; ds.CastCall.query("performance.bookingID = :1 and personID = :2 and status = :3"; $b.ID; $d.ID; "called").length; $gaps)
	// history
	$d:=This.open("person"; "Person"; "P01")
	$d.contracts[0].weekPounds:=999
	This.t.refused("a raise cannot reach back into settled weeks"; This.s.save($d); "would change the wages of")
	$d:=This.open("person"; "Person"; "P01")
	$d.contracts:=[]
	This.t.refused("nor can the contract disappear"; This.s.save($d); "would change the wages of")
	$d:=This.open("person"; "Person"; "P01")
	$d.contracts[0].endsOn:=!2027-02-14!
	$d.contracts.push({ID: 0; productionID: $d.contracts[0].productionID; startsOn: !2027-02-15!; endsOn: !2027-04-11!; weekPounds: 720; dayPounds: 26})
	$r:=This.agree($d)
	This.t.check("a new contract from a later day carries the raise"; $r.success && (ds.Contract.query("personID = :1"; $d.ID).length=2); String($r.message))
	$d:=This.open("person"; "Person"; "P27")
	$d.contracts[0].weekPounds:=1
	This.t.refused("a closed tour is closed"; This.s.save($d); "settled")
	// a driver without a licence
	$b:=This.t.booking("IPSW"; "TIN"; !2027-05-04!)
	$e:=ds.Person.query("name = :1"; "Ignatius Bell").first()
	$d:=This.s.open("person"; $e.ID)
	$d.licence:=""
	$r:=This.s.save($d)
	This.t.check("losing the licence shows the truck without a driver"; Bool($r.consent) && (Position("loses its driver"; $r.effects.join(" "))>0); $r.effects.join(" "))
	$r:=This.agree($d)
	This.t.check("and takes them off the wheel"; $r.success && (ds.Journey.query("bookingID = :1"; $b.ID).first().driver=Null); "")

Function castAndKit()
	var $d; $r; $row : Object
	var $b; $loaded : cs.BookingEntity
	var $n; $pieces : Integer
	var $p : 4D.Entity
	$b:=This.t.booking("IPSW"; "TIN"; !2027-05-04!)
	// cast the open part
	$d:=This.s.open("person"; This.id("Person"; "P24"))
	$d.contracts.push({ID: 0; productionID: $b.productionID; startsOn: !2027-04-26!; endsOn: !2027-06-27!; weekPounds: 560; dayPounds: 26})
	This.t.check("somebody from a closed tour signs again"; This.agree($d).success; "")
	$d:=This.open("production"; "Production"; "TIN")
	$d.roles[1].cast:=[This.id("Person"; "P24")]
	$r:=This.s.save($d)
	This.t.check("casting a part shows the gaps closing"; Bool($r.consent) && (Position("5 gaps closed"; $r.effects.join(" "))>0); $r.effects.join(" "))
	This.t.check("the new principal is called, not covering"; This.agree($d).success && (ds.CastCall.query("performance.bookingID = :1 and role.name = :2 and status = :3"; $b.ID; "The Constable"; "called").length=5); "")
	$d:=This.open("production"; "Production"; "TIN")
	$d.roles.push({ID: 0; name: "The Bailiff"; department: "Cast"; required: True; cast: []})
	$r:=This.s.save($d)
	This.t.check("a new part without anybody is a new gap"; Bool($r.consent) && (Position("5 new gaps without cover (The Bailiff)"; $r.effects.join(" "))>0); $r.effects.join(" "))
	This.agree($d)
	$d:=This.open("production"; "Production"; "TIN")
	$d.roles:=$d.roles.query("name # :1"; "The Bailiff")
	$r:=This.agree($d)
	This.t.check("an unplayed part disappears with its calls"; $r.success && (ds.Role.query("name = :1"; "The Bailiff").length=0); String($r.message))
	// kit
	$d:=This.open("production"; "Production"; "TIN")
	$row:=$d.kit.query("name = :1"; "Tin moon@").first()
	$row.qty:=6
	$r:=This.s.save($d)
	This.t.check("a longer kit list shows what is short"; Bool($r.consent) && (Position("short"; $r.effects.join(" "))>0); $r.effects.join(" "))
	This.agree($d)
	This.t.equal("the open packing list follows"; ds.PackingLine.query("packingList.bookingID = :1 and asset.code = :2"; $b.ID; "SC-12").first().shortfall; 3)
	// a loaded truck keeps its load
	$loaded:=This.t.booking("DURH"; "SALT"; !2027-02-09!)
	$pieces:=cs.PackingService.me.totals($loaded.packingList).required
	$d:=This.open("production"; "Production"; "SALT")
	$n:=$d.kit.length
	$d.kit:=$d.kit.query("name # :1"; "Rowing boat")
	$r:=This.agree($d)
	This.t.check("an item leaves the kit list"; $r.success && (ds.ManifestLine.query("production.code = :1"; "SALT").length=($n-1)); String($r.message))
	This.t.equal("the loaded truck keeps it"; cs.PackingService.me.totals(ds.Booking.get($loaded.ID).packingList).required; $pieces)
	This.t.equal("open lists drop it"; ds.PackingLine.query("asset.code = :1 and packingList.status in :2 and packingList.booking.status = :3"; "PR-02"; ["open"; "packed"]; "confirmed").length; 0)
	// a part that has been played
	$d:=This.open("production"; "Production"; "SALT")
	$d.roles:=$d.roles.query("name # :1"; "Wardrobe")
	$n:=ds.CastCall.query("role.name = :1 and performance.onDate < :2 and performance.booking.production.code = :3"; "Wardrobe"; cs.Fmt.me.today(); "SALT").length
	$r:=This.agree($d)
	$p:=ds.Role.query("name = :1 and production.code = :2"; "Wardrobe"; "SALT").first()
	This.t.check("a part that was played is kept for the record"; $r.success && ($p#Null) && $p.retired && ($n>0) && (ds.CastCall.query("roleID = :1"; $p.ID).length>=$n); String($n)+" past calls")
	This.t.equal("and has no calls to come"; ds.CastCall.query("roleID = :1 and performance.onDate >= :2 and performance.status = :3"; $p.ID; cs.Fmt.me.today(); "scheduled").length; 0)

Function stock()
	var $d; $r : Object
	var $line : 4D.Entity
	var $n; $before : Integer
	// speakers: 12 owned, 6 with one tour and 4 with the other
	$d:=This.open("stock"; "Asset"; "SN-01")
	$d.qtyRepair:=4
	$r:=This.s.save($d)
	This.t.check("kit in repair shows the shortages"; Bool($r.consent) && (Position("short"; $r.effects.join(" "))>0); $r.effects.join(" | "))
	$r:=This.agree($d)
	For each ($line; ds.PackingLine.query("asset.code = :1 and packingList.status in :2 and packingList.booking.status = :3"; "SN-01"; ["open"; "packed"]; "confirmed"))
		If ($line.qtyAllocated>8)
			$n+=1
		End if
	End for each
	This.t.check("no list holds more than there is"; $r.success && ($n=0); "")
	$before:=ds.PackingLine.query("asset.code = :1 and packingList.status in :2"; "SN-01"; ["loaded"; "returned"]).sum("qtyAllocated")
	$d:=This.open("stock"; "Asset"; "SN-01")
	$d.qtyRepair:=0
	$r:=This.agree($d)
	This.t.check("repaired kit fills the lists again"; $r.success && (ds.PackingLine.query("asset.code = :1 and packingList.status = :2 and packingList.booking.status = :3"; "SN-01"; "open"; "confirmed").toCollection().every(Formula(($1.value.qtyAllocated+$1.value.qtyHired)>=$1.value.qtyRequired))); String($r.message))
	This.t.equal("loaded and returned lists were not touched"; ds.PackingLine.query("asset.code = :1 and packingList.status in :2"; "SN-01"; ["loaded"; "returned"]).sum("qtyAllocated"); $before)
	$d:=This.open("stock"; "Asset"; "SN-01")
	$d.qtyOwned:=2
	This.t.refused("fewer than are out on a truck"; This.s.save($d); "on a loaded truck")

Function venues()
	var $d; $r : Object
	var $b : cs.BookingEntity
	var $km : Real
	$b:=This.t.booking("KILK"; "SALT"; !2027-03-16!)
	$d:=This.open("venue"; "Venue"; "KILK")
	$d.stageW:=6
	$r:=This.s.save($d)
	This.t.check("a smaller stage shows that the show no longer fits"; Bool($r.consent) && (Position("Stage width"; $r.effects.join(" "))>0); $r.effects.join(" "))
	This.t.check("until agreed, the stage keeps its size"; ds.Venue.query("code = :1"; "KILK").first().stageW>6; "")
	$d:=This.open("venue"; "Venue"; "KILK")
	$km:=ds.Journey.query("bookingID = :1"; $b.ID).first().distanceKm
	$d.latitude:=54.6
	$d.longitude:=-5.93
	$r:=This.agree($d)
	This.t.check("a new position plans the truck again"; $r.success && (ds.Journey.query("bookingID = :1"; $b.ID).first().distanceKm#$km); String($r.message))
	$b:=This.t.booking("DURH"; "SALT"; !2027-02-09!)
	$r:=cs.SettlementService.me.recordReturns($b.performances.orderBy("onDate").first().ID; 210; 6; 504000)
	This.t.check("returns are in for the first night in Durham"; $r.success; String($r.message))
	$d:=This.open("venue"; "Venue"; "DURH")
	$d.capacity:=20
	This.t.refused("a house smaller than last night's audience"; This.s.save($d); "already been in")

// ------------------------------------------------------------- what is closed stays closed
Function history()
	var $d; $r; $before : Object
	var $s : 4D.Entity
	var $b : cs.BookingEntity
	var $sum : Text
	var $facts : Collection
	$b:=This.t.booking("BUXT"; "HOUR"; !2026-09-15!)
	$before:=cs.SettlementService.me.figures($b)
	$s:=ds.Settlement.query("bookingID = :1"; $b.ID).first()
	$facts:=[$s.due; $s.gross; cs.SettlementService.me.result($b).wages; $before.house; cs.PackingService.me.totals($b.packingList).weight; JSON Stringify(cs.DayService.me.runningOrder($b; $b.startsOn))]
	$sum:=ds.IssuedDocument.all().orderBy("ID").toCollection("checksum,status").extract("checksum"; "a"; "status"; "b").map(Formula(String($1.value.a)+String($1.value.b))).join(" ")
	$d:=This.open("venue"; "Venue"; "BUXT")
	$d.capacity:=$d.capacity*2
	$d.getInFrom:=11
	$d.name:="Renamed House"
	$r:=This.agree($d)
	This.t.check("the venue of a settled booking is edited"; $r.success; String($r.message))
	$d:=This.open("production"; "Production"; "HOUR")
	$d.runMinutes:=200
	$d.getInHours:=9
	$d.title:="Smaller Hours"
	$r:=This.agree($d)
	This.t.check("its production too"; $r.success; String($r.message))
	$d:=This.open("stock"; "Asset"; "SC-09")
	$d.weightKg:=$d.weightKg*3
	$r:=This.agree($d)
	This.t.check("and its kit"; $r.success; String($r.message))
	$b:=ds.Booking.get($b.ID)
	$s:=ds.Settlement.query("bookingID = :1"; $b.ID).first()
	This.t.equal("settlement, house, wages, load and running order are as they were"; [$s.due; $s.gross; cs.SettlementService.me.result($b).wages; cs.SettlementService.me.figures($b).house; cs.PackingService.me.totals($b.packingList).weight; JSON Stringify(cs.DayService.me.runningOrder($b; $b.startsOn))].join("|"); $facts.join("|"))
	This.t.check("the statement is not out of date"; Not(cs.SettlementService.me.isStale($b)); "")
	This.t.equal("no issued paper changed"; ds.IssuedDocument.all().orderBy("ID").toCollection("checksum,status").extract("checksum"; "a"; "status"; "b").map(Formula(String($1.value.a)+String($1.value.b))).join(" "); $sum)
	This.t.check("every paper matches its checksum"; ds.IssuedDocument.all().toCollection("ID").extract("ID").every(Formula(cs.DocumentService.me.verify(ds.IssuedDocument.get($1.value)))); String(ds.IssuedDocument.all().length)+" papers")
	This.t.check("the old name is still on the old paper"; Position("Renamed House"; JSON Stringify(ds.IssuedDocument.query("bookingID = :1"; $b.ID).first().snapshot))=0; "")

// ------------------------------------------------------------- delete and retire
Function removal()
	var $d; $r : Object
	var $n : Integer
	$r:=This.s.remove(This.open("venue"; "Venue"; "BUXT"))
	This.t.refused("a venue with bookings is not deleted"; $r; "bookings refer to it")
	This.t.check("retiring is offered instead"; Bool($r.inUse) && Bool($r.canRetire) && (Position("Retire it instead"; $r.message)>0); "")
	$r:=This.s.remove(This.open("venue"; "Venue"; "KILK"))
	This.t.check("but not while a booking is confirmed there"; Not($r.success) && Not(Bool($r.canRetire)); $r.message)
	This.t.refused("retiring it is refused as well"; This.s.retire(This.open("venue"; "Venue"; "KILK")); "is confirmed")
	This.t.refused("the workshop stays"; This.s.remove(This.open("venue"; "Venue"; "BASE")); "trucks start from it")
	This.t.refused("a production with bookings is not deleted"; This.s.remove(This.open("production"; "Production"; "HOUR")); "papers were issued")
	This.t.refused("a person who was called is not deleted"; This.s.remove(This.open("person"; "Person"; "P01")); "calls name them")
	This.t.refused("a person under contract is not retired"; This.s.retire(This.open("person"; "Person"; "P01")); "runs until")
	This.t.refused("kit on packing lists is not deleted"; This.s.remove(This.open("stock"; "Asset"; "LX-01")); "carry it")
	This.t.refused("kit of a touring show is not retired"; This.s.retire(This.open("stock"; "Asset"; "LX-01")); "carry it")
	// retired records step back, and can return
	This.t.check("a venue is retired"; This.s.retire(This.open("venue"; "Venue"; "BUXT")).success; "")
	This.t.refused("it cannot be pencilled"; cs.BookingService.me.pencil(This.t.pencilData("BUXT"; "SALT"; !2027-08-03!; !2027-08-07!)); "is retired")
	This.t.check("its bookings are still there"; ds.Venue.query("code = :1"; "BUXT").first().bookings.length>1; "")
	This.t.check("a closed production is retired"; This.s.retire(This.open("production"; "Production"; "HOUR")).success; "")
	This.t.refused("it cannot be pencilled either"; cs.BookingService.me.pencil(This.t.pencilData("IPSW"; "HOUR"; !2027-08-03!; !2027-08-07!)); "is retired")
	This.t.check("its people can retire"; This.s.retire(This.open("person"; "Person"; "P27")).success; "")
	$d:=This.open("production"; "Production"; "TIN")
	$d.roles[0].cast.push(This.id("Person"; "P27"))
	This.t.refused("a retired person is not cast"; This.s.save($d); "is retired and cannot be cast")
	This.t.check("its kit can retire"; This.s.retire(This.open("stock"; "Asset"; "SC-09")).success; "")
	$d:=This.open("production"; "Production"; "TIN")
	$d.kit.push({ID: 0; assetID: This.id("Asset"; "SC-09"); qty: 1})
	This.t.refused("retired kit joins no show"; This.s.save($d); "is retired and cannot join")
	This.t.check("a venue comes back"; This.s.restore(This.open("venue"; "Venue"; "BUXT")).success && Not(ds.Venue.query("code = :1"; "BUXT").first().retired); "")
	// unused records go for good
	$d:=This.venue("Mistake Hall"; "Nowhere")
	$r:=This.s.save($d)
	$r:=This.s.remove(This.s.open("venue"; $r.id))
	This.t.check("an unused venue is deleted"; $r.success && (ds.Venue.query("name = :1"; "Mistake Hall").length=0); "")
	$d:=This.s.open("production"; 0)
	$d.title:="Mistake"
	$d.openedOn:=!2027-07-01!
	$d.closesOn:=!2027-07-31!
	$d.roles:=[{ID: 0; name: "Somebody"; department: "Cast"; required: True; cast: [This.id("Person"; "P23")]}]
	$d.kit:=[{ID: 0; assetID: This.id("Asset"; "PR-01"); qty: 1}]
	$r:=This.s.save($d)
	$n:=ds.Role.all().length
	$r:=This.s.remove(This.s.open("production"; $r.id))
	This.t.check("an unused production goes with its parts and kit list"; $r.success && (ds.Role.all().length=($n-1)) && (ds.ManifestLine.query("production = null").length=0) && (ds.Casting.query("role = null").length=0); String($r.message))
	$d:=This.s.open("person"; 0)
	$d.name:="Mistaken Identity"
	$r:=This.s.save($d)
	This.t.check("an unused person is deleted"; This.s.remove(This.s.open("person"; $r.id)).success; "")
	$d:=This.s.open("stock"; 0)
	$d.name:="Mistaken lamp"
	$d.category:="Lighting"
	$d.weightKg:=1
	$d.volumeM3:=0.01
	$r:=This.s.save($d)
	This.t.check("unused stock is deleted"; This.s.remove(This.s.open("stock"; $r.id)).success; "")
	This.t.equal("deletions are on record"; ds.AuditEntry.query("action = :1"; "deleted").length; 4)

Function finding()
	var $q : cs.SearchService:=cs.SearchService.me
	var $c : Object:={kind: "Everything"; text: "Tin Moon"; status: ""; from: !00-00-00!; to: !00-00-00!; minSeats: 0}
	This.t.check("as a production"; $q.run($c).query("kind = :1"; "Production").length=1; "")
	This.t.check("as equipment"; $q.run($c).query("kind = :1"; "Equipment").length=1; "")
	This.t.check("as a booking"; $q.run($c).query("kind = :1"; "Booking").length=1; "")
	$c.text:="Ignatius"
	This.t.equal("and the new person"; $q.run($c).query("kind = :1"; "Person").length; 1)
	$c.text:="Ipswich"
	This.t.check("and the new venue"; $q.run($c).query("kind = :1"; "Venue").length=1; "")
	$c.text:=""
	$c.status:="retired"
	This.t.equal("retired records can be listed"; $q.run($c).extract("kind").sort().join(","); "Equipment,Person,Production")
