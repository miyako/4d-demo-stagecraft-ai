// Acceptance of the record editor in its real window, part by part; run by cs.Evidence. The page
// buttons are called as functions, and the editor's own functions do the rest. No clicks are sent.
property m : cs.MainController
property e : cs.Evidence

Class constructor($m : cs.MainController)
	This.m:=$m
	This.e:=cs.Evidence.me

Function press($page : Integer; $button : Text; $queue : Collection)
	This.m.go($page)
	This.e.queue:=$queue
	This.m.pages[$page-1].handle($button; {code: On Clicked})
	This.e.check("the editor closed when its work was done"; This.e.queue.length=0; $button)

Function booking($venue : Text; $from : Date) : cs.BookingEntity
	return ds.Booking.query("venue.code = :1 and startsOn = :2 and status # :3"; $venue; $from; "cancelled").first()

// ------------------------------------------------------------- four new records
Function newVenue()
	This.press(5; "btn_venNew"; [{do: "refuse"; name: "an empty venue is refused in the editor"}; \
		{do: "set"; key: "name"; value: "Wherry Theatre"}; {do: "set"; key: "city"; value: "Ipswich"}; {do: "set"; key: "address"; value: "Orwell Quay"}; {do: "set"; key: "latitude"; value: 52.053}; {do: "set"; key: "longitude"; value: 1.156}; {do: "set"; key: "capacity"; value: 380}; \
		{do: "set"; key: "stageW"; value: 11}; {do: "set"; key: "stageD"; value: 9}; {do: "set"; key: "flyH"; value: 7}; {do: "set"; key: "powerA"; value: 160}; {do: "set"; key: "loading"; value: "Level dock"}; {do: "set"; key: "contact"; value: "Hester Quayle"}; {do: "set"; key: "phone"; value: "01632 960 201"}; {do: "set"; key: "notes"; value: "Swing bridge closes at high water"}; \
		{do: "run"; work: Formula($1.editor.draw())}; {do: "shot"; name: "25-edit-venue"}; {do: "ok"; name: "a venue is created in the editor"}])
	This.e.check("the new venue is ticked for comparison"; This.m.pages[4].ticked.indexOf(ds.Venue.query("code = :1"; "IPSW").first().ID)>=0; Form.msg)

Function newStock()
	This.press(4; "btn_kitNew"; [{do: "refuse"; name: "an item without a name is refused in the editor"}; \
		{do: "set"; key: "name"; value: "Tin moon, 1.8 m"}; {do: "set"; key: "qtyOwned"; value: 2}; {do: "set"; key: "weightKg"; value: 21}; {do: "set"; key: "volumeM3"; value: 0.4}; {do: "set"; key: "hirePounds"; value: 18.5}; \
		{do: "ok"; name: "an item of stock is created in the editor"}])
	This.e.check("the item has a code of its department"; ds.Asset.query("code = :1"; "SC-12").length=1; Form.msg)

Function newPerson()
	This.press(3; "btn_perNew"; [{do: "refuse"; name: "a person without a name is refused in the editor"}; \
		{do: "set"; key: "name"; value: "Ignatius Bell"}; {do: "set"; key: "skills"; value: "actor, concertina"}; {do: "set"; key: "homeTown"; value: "Lowestoft"}; {do: "set"; key: "email"; value: "ignatius.bell@example.com"}; {do: "set"; key: "phone"; value: "07700 900 201"}; \
		{do: "ok"; name: "a person is created in the editor"}])

Function newProduction()
	var $p : Integer:=ds.Person.query("name = :1"; "Ignatius Bell").first().ID
	var $moon : Integer:=ds.Asset.query("code = :1"; "SC-12").first().ID
	var $skip : Integer:=ds.Asset.query("code = :1"; "PR-01").first().ID
	This.press(2; "btn_showNew"; [{do: "refuse"; name: "a production without a title is refused in the editor"}; \
		{do: "set"; key: "title"; value: "The Tin Moon"}; {do: "set"; key: "strapline"; value: "One lamp, two liars"}; {do: "set"; key: "author"; value: "Perpetua Lisle"}; {do: "set"; key: "openedOn"; value: !2027-03-01!}; {do: "set"; key: "closesOn"; value: !2027-04-24!}; {do: "set"; key: "getInHours"; value: 5}; {do: "set"; key: "runMinutes"; value: 80}; {do: "set"; key: "intervalMinutes"; value: 0}; \
		{do: "press"; button: "btn_roleAdd"}; {do: "run"; work: Formula(Form.role.name:="The Moonraker")}; {do: "run"; work: Formula($1.editor.cast(ds.Person.query("name = :1"; "Ignatius Bell").first().ID))}; \
		{do: "press"; button: "btn_roleAdd"}; {do: "run"; work: Formula(Form.role.name:="The Constable")}; {do: "run"; work: Formula($1.editor.rows())}; \
		{do: "run"; work: Formula($1.editor.addKit(ds.Asset.query("code = :1"; "SC-12").first().ID))}; {do: "run"; work: Formula($1.editor.addKit(ds.Asset.query("code = :1"; "PR-01").first().ID))}; \
		{do: "ok"; name: "a production is created in the editor"}])
	This.e.check("the new show is ready to be placed"; (This.m.page=5) && (This.m.pages[4].showID=ds.Production.query("title = :1"; "The Tin Moon").first().ID) && (ds.Casting.query("personID = :1"; $p).length=1); Form.cmpTitle+" "+String(Form.cmpFrom))
	This.e.check("its kit list is stored"; ds.ManifestLine.query("production.title = :1 and assetID in :2"; "The Tin Moon"; [$moon; $skip]).length=2; "")
	This.m.pages[4].ticked:=[ds.Venue.query("code = :1"; "IPSW").first().ID]
	This.m.refresh()

// ------------------------------------------------------------- the new records at work
// Contract for the lead, then pencil and confirm through the ordinary pages
Function book()
	var $b : cs.BookingEntity
	var $r : Object
	This.m.pages[2].personID:=ds.Person.query("name = :1"; "Ignatius Bell").first().ID
	This.e.queue:=[{do: "press"; button: "btn_dealAdd"}; {do: "run"; work: Formula($1.editor.signFor(ds.Production.query("title = :1"; "The Tin Moon").first().ID))}; {do: "shot"; name: "26-edit-person"}; {do: "ok"; name: "a contract is added in the editor"}]
	This.m.edit("person"; This.m.pages[2].personID)
	This.m.pages[4].showID:=ds.Production.query("title = :1"; "The Tin Moon").first().ID
	Form.cmpFrom:=!2027-03-02!
	Form.cmpTo:=!2027-03-06!
	This.m.pages[4].ticked:=[ds.Venue.query("code = :1"; "IPSW").first().ID]
	This.m.go(5)
	This.e.queue:=[{do: "ok"; name: "the new show is pencilled at the new venue"}]
	This.m.pages[4].handle("btn_pencil"; {code: On Clicked})
	$b:=This.m.booking
	This.e.check("the pencil is selected"; ($b.venue.code="IPSW") && ($b.status="pencilled"); $b.number)
	This.m.go(1)
	$r:=This.m.pages[0].confirm()
	$b:=This.m.booking
	This.e.check("and confirmed with calls and a packing list"; $r.success && ($b.performances.length=6) && (ds.CastCall.query("performance.bookingID = :1 and status = :2"; $b.ID; "called").length=6) && ($b.packingList.lines.length=2); Form.msg)
	This.e.check("three tours share the strip"; This.m.scenic.lanes(This.m.stripFrom; This.m.stripFrom+91; $b.ID).length=3; "")
	// cast the second part from the show's own screen
	This.e.queue:=[{do: "run"; work: Formula($1.editor.pick(1))}; {do: "run"; work: Formula($1.editor.cast(ds.Person.query("code = :1"; "P23").first().ID))}; {do: "shot"; name: "27-edit-production"}; {do: "ok"; name: "an understudy without a contract closes no gap, so nothing needs agreeing"}]
	This.m.edit("production"; $b.productionID)
	This.e.queue:=[{do: "shot"; name: "28-edit-stock"}; {do: "cancel"}]
	This.m.edit("stock"; ds.Asset.query("code = :1"; "SC-12").first().ID)

// ------------------------------------------------------------- effects, conflicts, refusals
Function contract()
	var $n : Integer
	var $id : Integer:=ds.Person.query("code = :1"; "P06").first().ID
	This.m.select(This.booking("KILK"; !2027-03-16!).ID)
	This.m.pages[2].personID:=$id
	$n:=ds.CastCall.query("personID = :1 and performance.booking.venue.code = :2"; $id; "KILK").length
	This.press(3; "btn_perEdit"; [{do: "run"; work: Formula(Form.deal.endsOn:=!2027-03-13!)}; {do: "run"; work: Formula($1.editor.rows())}; {do: "effects"; name: "a shorter contract shows its effects first"; want: "Kilkenny"}; {do: "shot"; name: "31-edit-person-effects"}; {do: "ok"; name: "and is saved when agreed"}])
	This.e.check("the calls after the contract are gone"; ($n>0) && (ds.CastCall.query("personID = :1 and performance.booking.venue.code = :2"; $id; "KILK").length=0); String($n)+" calls moved. "+Form.msg)

Function repair()
	This.m.select(This.booking("KLYN"; !2027-02-23!).ID)
	This.m.go(4)
	Form.lines_item:=Form.lines.query("name = :1"; "Line speaker").first()
	This.e.queue:=[{do: "set"; key: "qtyRepair"; value: 5}; {do: "effects"; name: "kit in repair shows the shortages first"; want: "more pieces short"}; {do: "shot"; name: "32-edit-stock-effects"}; {do: "ok"; name: "and is saved when agreed"}]
	This.m.pages[3].handle("btn_kitEdit"; {code: On Clicked})
	This.e.check("the packing list is short"; Form.lines.query("name = :1 and state = :2"; "Line speaker"; "@short@").length=1; Form.plTitle)

Function conflict()
	This.m.pages[4].ticked:=[ds.Venue.query("code = :1"; "TRUR").first().ID]
	This.press(5; "btn_venEdit"; [{do: "run"; work: Formula(cs.Evidence.me.elsewhere())}; {do: "set"; key: "contact"; value: "Demelza Quick"}; {do: "refuse"; name: "a save over somebody else's change is stopped"}; {do: "shot"; name: "33-edit-conflict"}; {do: "press"; button: "btn_reload"}; {do: "set"; key: "contact"; value: "Demelza Quick"}; {do: "ok"; name: "after reopening the change is saved"}])
	This.e.check("both changes are kept"; ds.Venue.query("code = :1 and phone = :2 and contact = :3"; "TRUR"; "01632 960 777"; "Demelza Quick").length=1; "")

Function removal()
	var $id : Integer:=ds.Venue.query("code = :1"; "FROM").first().ID
	This.m.pages[4].ticked:=[$id]
	This.press(5; "btn_venEdit"; [{do: "press"; button: "btn_delete"}; {do: "press"; button: "btn_delete"}; {do: "shot"; name: "34-edit-refused-deletion"}; {do: "run"; work: Formula(cs.Evidence.me.check("a venue with bookings is not deleted"; Position("Retire it instead"; Form.error)>0; Form.error))}; {do: "press"; button: "btn_retire"}])
	This.e.check("retired, it leaves the list and keeps its bookings"; ds.Venue.get($id).retired && (Form.venues.query("ID = :1"; $id).length=0) && (ds.Booking.query("venueID = :1"; $id).length>0); Form.msg)

Function findRecords()
	var $p : cs.FindPage:=This.m.pages[7]
	This.m.go(8)
	$p.clear()
	Form.q.text:="moon"
	$p.load()
	This.e.check("find lists the new show, its kit and its lead"; (Form.results.query("kind = :1"; "Production").length=1) && (Form.results.query("kind = :1"; "Equipment").length=1) && (Form.results.query("kind = :1"; "Person").length=1); String(Form.results.length))
	This.e.queue:=[{do: "cancel"}]
	$p.edit(Form.results.query("kind = :1"; "Production").first())
	This.e.check("find opens the editor"; This.e.queue.length=0; "")
	Form.dd_new.index:=2
	This.e.queue:=[{do: "set"; key: "name"; value: "Half typed"}; {do: "press"; button: "btn_no"}; {do: "run"; work: Formula(cs.Evidence.me.check("closing asks before typed work is lost"; Position("not saved"; Form.effects)>0; Form.effects))}; {do: "run"; work: Formula(cs.Evidence.me.check("find starts a new venue"; (Form.kind="venue") && (Form.d.ID=0); Form.title))}; {do: "cancel"}]
	$p.handle("dd_new"; {code: On Data Change})
	$p.open(Form.results.query("kind = :1"; "Production").first())
	This.e.check("find opens a production on its route"; (This.m.page=2) && (This.m.booking.production.title="The Tin Moon"); Form.subtitle)
	This.m.go(8)

// One editor in the current theme
Function look($name : Text)
	This.e.queue:=[{do: "shot"; name: $name}; {do: "cancel"}]
	Case of
		: ($name="@production")
			This.m.edit("production"; ds.Production.query("code = :1"; "SALT").first().ID)
		: ($name="@venue")
			This.m.edit("venue"; ds.Venue.query("code = :1"; "HEXH").first().ID)
		: ($name="@stock")
			This.m.edit("stock"; ds.Asset.query("code = :1"; "SN-01").first().ID)
		Else
			This.m.edit("person"; ds.Person.query("code = :1"; "P11").first().ID)
	End case

// ------------------------------------------------------------- after reopening
Function persisted()
	var $p : 4D.Entity:=ds.Production.query("title = :1"; "The Tin Moon").first()
	This.e.check("after reopening: the new show has its parts, cast and kit"; ($p#Null) && ($p.roles.length=2) && (ds.Casting.query("role.productionID = :1"; $p.ID).length=2) && ($p.manifest.length=2); $p.code)
	This.e.check("after reopening: the new venue, person and item are there"; (ds.Venue.query("code = :1 and capacity = 380"; "IPSW").length=1) && (ds.Person.query("name = :1"; "Ignatius Bell").first().contracts.length=1) && (ds.Asset.query("code = :1 and hireDay = 1850"; "SC-12").length=1); "")
	This.e.check("after reopening: edits, stock in repair and the retired venue are kept"; (ds.Venue.query("code = :1 and contact = :2"; "TRUR"; "Demelza Quick").length=1) && (ds.Asset.query("code = :1"; "SN-01").first().qtyRepair=5) && ds.Venue.query("code = :1"; "FROM").first().retired; "")
	This.e.check("after reopening: the new booking is confirmed"; This.booking("IPSW"; !2027-03-02!).status="confirmed"; "")
