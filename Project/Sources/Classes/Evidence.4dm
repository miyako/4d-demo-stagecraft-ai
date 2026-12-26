// Self-driving acceptance inside the real windows (Scripts/evidence.sh). It calls the same page
// functions as the buttons, checks the stored data and captures what is on screen. It sends no
// mouse or keyboard events, so clicks themselves are not covered.
property index : Integer
property lines : Collection
property pending : Text
property queue : Collection

singleton Class constructor()
	This.index:=0
	This.lines:=[]
	This.pending:=""
	This.queue:=[]

Function out() : 4D.Folder
	return Folder("/PACKAGE/out/gui")

Function check($name : Text; $ok : Boolean; $detail : Text)
	This.lines.push(($ok ? "PASS " : "FAIL ")+$name+(($detail#"") ? (" ["+$detail+"]") : ""))

Function shot($name : Text)
	var $pic : Picture
	FORM SCREENSHOT($pic)
	This.out().folder("screens").create()
	WRITE PICTURE FILE(This.out().folder("screens").file($name+".png").platformPath; $pic; ".png")

Function step($m : cs.MainController)
	var $script : Collection
	var $o : Object
	If (This.pending#"")
		// one tick after the action the window has been repainted
		This.shot(This.pending)
		This.check("on screen: "+This.pending; FORM Get current page=$m.page; Form.title)
		This.pending:=""
		SET TIMER(10)
		return 
	End if
	Case of
		: (Storage.paths.mode="look")
			$script:=This.lookScript()
		: (Storage.paths.mode="verify")
			$script:=This.verifyScript()
		Else
			$script:=This.evidenceScript()
	End case
	If (This.index>=$script.length)
		This.finish()
		return 
	End if
	$o:=$script[This.index]
	This.index+=1
	If (Storage.paths.mode="look")
		// development mode: errors are logged with their call chain
		ON ERR CALL("Dev_Error")
		This[$o.do]($m; $o)
		ON ERR CALL("")
		If ($o.shot#Null)
			This.pending:=$o.shot
		End if
		SET TIMER(20)
		return 
	End if
	Try
		This[$o.do]($m; $o)
	Catch
		This.check("step "+String(This.index)+" "+$o.do; False; Last errors.extract("message").join(" / "))
	End try
	If ($o.shot#Null)
		This.pending:=$o.shot
	End if
	SET TIMER(25)

Function finish()
	var $failed : Integer
	$failed:=This.lines.filter(Formula(Position("FAIL"; $1.value)=1)).length
	This.lines.push("TOTAL "+String(This.lines.length)+" failed "+String($failed))
	This.out().file(Storage.paths.mode+".txt").setText(This.lines.join("\n")+"\n")
	QUIT 4D

// ------------------------------------------------------------- scripts
Function lookScript() : Collection
	var $i : Integer
	var $s : Collection:=[]
	For ($i; 1; 9)
		$s.push({do: "goto"; page: $i; shot: "look-"+String($i)})
	End for
	return $s

Function evidenceScript() : Collection
	return [{do: "goto"; page: 1; shot: "01-call-board"}; {do: "hits"}; {do: "hitsHere"; pic: "pic_cues"; w: 424; h: 176; want: "cue-@"; min: 4}; {do: "startTour"}; \
		{do: "perform"; at: 0; shot: "02-next-week-not-ready"}; {do: "perform"; at: 1; shot: "03-venue-comparison"}; {do: "perform"; at: 2; shot: "04-confirmed"}; {do: "checkBooking"}; \
		{do: "goto"; page: 2; shot: "05-route"}; {do: "hitsHere"; pic: "pic_month"; w: 780; h: 518; want: "bk-@"; min: 30}; {do: "hitsHere"; pic: "pic_map"; w: 458; h: 366; want: "bk-@"; min: 11}; {do: "perform"; at: 3; shot: "06-company-cover"}; {do: "checkCover"}; {do: "hitsHere"; pic: "pic_matrix"; w: 900; h: 500; want: "p-@"; min: 13}; {do: "perform"; at: 4; shot: "07-load"}; {do: "checkLoad"}; \
		{do: "perform"; at: 5; shot: "08-money-corrected"}; {do: "checkMoney"}; {do: "hitsHere"; pic: "pic_budget"; w: 366; h: 296; want: "cat-@"; min: 6}; {do: "perform"; at: 6; shot: "09-tour-book"}; {do: "checkPdf"}; {do: "perform"; at: 7; shot: "10-find"}; {do: "hitsHere"; pic: "pic_facets"; w: 332; h: 134; want: "fc-@"; min: 3}; {do: "searches"}; {do: "stopTour"}; \
		{do: "absenceDialog"}; {do: "reliefDialog"}; {do: "pencilDialog"}; {do: "deductionDialog"}; {do: "resetDialog"}; \
		{do: "register"; part: "newVenue"}; {do: "register"; part: "newStock"}; {do: "register"; part: "newPerson"}; {do: "register"; part: "newProduction"; shot: "29-new-show-on-venues"}; {do: "register"; part: "book"; shot: "30-new-show-confirmed"}; \
		{do: "register"; part: "contract"}; {do: "register"; part: "repair"}; {do: "register"; part: "conflict"}; {do: "register"; part: "removal"}; {do: "register"; part: "findRecords"; shot: "35-find-register"}; \
		{do: "documents"}; {do: "live"; shot: "11-settings"}; \
		{do: "look"; family: 0; mode: 2; accent: 0}; {do: "goto"; page: 1; shot: "12-blackout-board"}; {do: "perform"; at: 1; shot: "13-blackout-venues"}; {do: "goto"; page: 3; shot: "14-blackout-company"}; {do: "register"; part: "look"; name: "36-blackout-edit-production"}; \
		{do: "stopTour"}; {do: "look"; family: 1; mode: 1; accent: 2}; {do: "goto"; page: 2; shot: "15-matinee-route"}; {do: "goto"; page: 6; shot: "16-matinee-money"}; {do: "register"; part: "look"; name: "37-matinee-edit-venue"}; \
		{do: "look"; family: 1; mode: 2; accent: 0}; {do: "register"; part: "look"; name: "39-nightboat-edit-production"}; {do: "register"; part: "look"; name: "40-nightboat-edit-venue"}; {do: "register"; part: "look"; name: "41-nightboat-edit-person"}; {do: "register"; part: "look"; name: "42-nightboat-edit-stock"}; \
		{do: "look"; family: 2; mode: 1; accent: 0}; {do: "register"; part: "look"; name: "43-rehearsal-edit-production"}; {do: "register"; part: "look"; name: "44-rehearsal-edit-venue"}; {do: "register"; part: "look"; name: "45-rehearsal-edit-person"}; {do: "register"; part: "look"; name: "46-rehearsal-edit-stock"}; \
		{do: "look"; family: 2; mode: 2; accent: 1}; {do: "goto"; page: 4; shot: "17-ghostlight-load"}; {do: "register"; part: "look"; name: "38-ghostlight-edit-person"}]

Function verifyScript() : Collection
	return [{do: "persisted"; shot: "18-reopened"}]

// ------------------------------------------------------------- steps
Function goto($m : cs.MainController; $o : Object)
	$m.go($o.page)

Function look($m : cs.MainController; $o : Object)
	Form.dd_family.index:=$o.family
	Form.dd_appearance.index:=$o.mode
	Form.dd_accent.index:=$o.accent
	$m.pages[8].apply()
	This.check("theme changes"; $m.prefs.file.exists; $m.theme.name)

// Every clickable drawing answers a hit test with the record it shows. The click itself is not sent.
Function hits($m : cs.MainController; $o : Object)
	var $found : Collection
	$found:=This.scan("pic_strip"; 1320; 104; "bk-@")
	This.check("tour strip finds bookings under the pointer"; $found.length>=20; String($found.length)+" bookings")
	$m.stripHit($found[0])
	This.check("a strip click selects the booking"; $m.bookingID=Num(Substring($found[0]; 4)); $m.booking.number)
	This.check("navigation finds nine pages"; This.scan("pic_nav"; 810; 54; "nav-@").length=9; "")

// The drawing of the page now on screen
Function hitsHere($m : cs.MainController; $o : Object)
	var $n : Integer
	$n:=This.scan($o.pic; $o.w; $o.h; $o.want).length
	This.check($o.pic+" finds "+$o.want+" under the pointer"; $n>=$o.min; String($n)+" found")

Function scan($name : Text; $w : Integer; $h : Integer; $want : Text) : Collection
	var $x; $y : Integer
	var $id : Text
	var $found : Collection:=[]
	For ($y; 4; $h-1; 9)
		For ($x; 6; $w-1; 11)
			$id:=SVG Find element ID by coordinates(*; $name; $x; $y)
			If (($id=$want) && ($found.indexOf($id)<0))
				$found.push($id)
			End if
		End for
	End for
	return $found

Function startTour($m : cs.MainController; $o : Object)
	$m.tour.start()
	This.check("walkthrough starts at Durham"; $m.booking.venue.code="DURH"; Form.tourTitle)

Function stopTour($m : cs.MainController; $o : Object)
	$m.tour.stop()

Function perform($m : cs.MainController; $o : Object)
	var $r : Object
	$m.tour.at:=$o.at
	$m.tour.enter()
	$r:=$m.tour.perform()
	This.check("walkthrough step "+String($o.at+1); $r.success; Form.msg)

Function checkBooking($m : cs.MainController; $o : Object)
	var $b : cs.BookingEntity:=$m.booking
	This.check("Canterbury is confirmed"; ($b.venue.code="CANT") && ($b.status="confirmed"); $b.number)
	This.check("performances, calls, list and journey exist"; ($b.performances.length=5) && ($b.packingList#Null) && ($b.journey#Null); String(ds.CastCall.query("performance.bookingID = :1"; $b.ID).length)+" calls")
	This.check("the Lewes pencil is released"; ds.Booking.query("venue.code = :1 and startsOn = :2"; "LEWE"; !2027-03-02!).first().status="cancelled"; "")

Function checkCover($m : cs.MainController; $o : Object)
	var $calls : 4D.EntitySelection
	$calls:=ds.CastCall.query("performance.onDate >= :1 and performance.onDate <= :2 and role.name = :3"; !2027-02-11!; !2027-02-13!; "Mercy Tallow")
	This.check("Mercy Tallow is covered in four performances"; ($calls.length=4) && ($calls.query("status = :1"; "covering").length=4); $calls.first().person.name)

Function checkLoad($m : cs.MainController; $o : Object)
	This.check("the Hexham truck is loaded, the hire is charged"; ($m.booking.packingList.status="loaded") && ($m.booking.costs.query("category = :1"; "Hire").length=1); cs.Fmt.me.money($m.booking.costs.query("category = :1"; "Hire").sum("amount")))

Function checkMoney($m : cs.MainController; $o : Object)
	var $s : 4D.EntitySelection:=$m.booking.settlements.orderBy("version")
	This.check("settlement versions 1 and 2, first superseded"; ($s.length=2) && ($s[0].status="superseded") && ($s[1].status="issued") && (($s[0].due-$s[1].due)=31000); cs.Fmt.me.money($s[0].due)+" then "+cs.Fmt.me.money($s[1].due))

Function checkPdf($m : cs.MainController; $o : Object)
	var $f : 4D.File
	$f:=$m.exports().files().query("name = :1"; "TB@").first()
	This.check("the tour book PDF is on disk"; ($f#Null) && ($f.size>20000); $f=Null ? "" : ($f.fullName+", "+String($f.size\1024)+" KB"))

Function searches($m : cs.MainController; $o : Object)
	var $p : cs.FindPage:=$m.pages[7]
	var $n : Integer
	$n:=Form.results.length
	$p.narrow("kind"; "Booking")
	This.check("a chip narrows the results"; (Form.results.length>0) && (Form.results.length<$n); String(Form.results.length)+" of "+String($n))
	This.check("search kept"; $m.prefs.keepSearch("Hexham weeks"; $p.criteria()).success; "")
	$p.clear()
	$p.recall($m.prefs.current.savedSearches[0])
	This.check("a kept search gives the same records"; Form.results.length=$n; String(Form.results.length))
	This.check("CSV export"; $p.export().size>100; "")
	$p.open(Form.results.query("kind = :1"; "Booking").first())
	This.check("opening a result selects its booking"; ($m.page=1) && ($m.booking.venue.city="Hexham"); $m.booking.number)

// ------------------------------------------------------------- the record editor
Function register($m : cs.MainController; $o : Object)
	var $x : cs.RegisterEvidence:=cs.RegisterEvidence.new($m)
	If ($o.name#Null)
		$x[$o.part]($o.name)
	Else
		$x[$o.part]()
	End if

// The other person: saves a venue while the editor is open on it
Function elsewhere()
	var $d; $r : Object
	$d:=cs.RecordService.me.open("venue"; ds.Venue.query("code = :1"; "TRUR").first().ID)
	$d.phone:="01632 960 777"
	$r:=cs.RecordService.me.save($d)
	This.check("somebody else saves first"; $r.success; String($r.message))

// Works through the queue while the editor is on screen
Function editStep($d : cs.EditDialog)
	var $o; $r : Object
	If (This.queue.length=0)
		CANCEL
		return 
	End if
	$o:=This.queue.shift()
	Case of
		: ($o.do="shot")
			This.shot($o.name)
			This.check("on screen: "+$o.name; FORM Get current page=(cs.RecordService.me.kinds().indexOf(Form.kind)+1); Form.title)
		: ($o.do="set")
			Form.d[$o.key]:=$o.value
			$d.touched()
		: ($o.do="run")
			$o.work.call(Null; $d)
		: ($o.do="press")
			$d.handle({code: On Clicked; objectName: $o.button})
		: ($o.do="refuse")
			$r:=$d.save()
			This.check($o.name; Not($r.success) && Not(Bool($r.consent)) && (Form.error#""); Form.error)
		: ($o.do="effects")
			$r:=$d.save()
			This.check($o.name; Bool($r.consent) && (Position($o.want; Form.effects)>0); Form.effects)
		: ($o.do="ok")
			$r:=$d.save()
			This.check($o.name; $r.success; String($r.message)+String($r.label))
			If ($r.success)
				ACCEPT
				return 
			End if
		: ($o.do="cancel")
			CANCEL
			return 
	End case
	SET TIMER(25)

// ------------------------------------------------------------- real dialogs
// dialogStep works through the queue while the dialog is on screen.
Function dialogStep($d : cs.AskDialog)
	var $o; $r : Object
	var $l; $t; $r2; $b : Integer
	If (This.queue.length=0)
		CANCEL
		return 
	End if
	$o:=This.queue.shift()
	Case of
		: ($o.do="shot")
			This.shot($o.name)
			GET WINDOW RECT($l; $t; $r2; $b; Current form window)
			This.check("the dialog fits its "+String($d.spec.fields.length)+" fields"; Abs(($b-$t)-(470-((6-$d.spec.fields.length)*34)))<=2; String($r2-$l)+" × "+String($b-$t))
		: ($o.do="set")
			Form[$o.key]:=$o.value
			$d.preview()
		: ($o.do="refuse")
			$r:=$d.submit()
			This.check($o.name; Not($r.success) && (Form.error#""); Form.error)
		: ($o.do="ok")
			$r:=$d.submit()
			This.check($o.name; $r.success; String($r.message))
			If ($r.success)
				ACCEPT
				return 
			End if
		: ($o.do="cancel")
			CANCEL
			return 
	End case
	SET TIMER(25)

Function absenceDialog($m : cs.MainController; $o : Object)
	$m.select(ds.Booking.query("venue.code = :1 and startsOn = :2"; "KLYN"; !2027-02-23!).first().ID)
	$m.pages[2].personID:=ds.Person.query("code = :1"; "P02").first().ID
	$m.go(3)
	This.queue:=[{do: "refuse"; name: "an absence without a reason is refused in the dialog"}; {do: "set"; key: "d0"; value: !2027-02-24!}; {do: "set"; key: "d1"; value: !2027-02-26!}; {do: "set"; key: "t2"; value: "Dental surgery"}; {do: "shot"; name: "20-dialog-absence"}; {do: "ok"; name: "absence recorded from the dialog"}]
	$m.pages[2].handle("btn_absence"; {code: On Clicked})

Function reliefDialog($m : cs.MainController; $o : Object)
	var $b : cs.BookingEntity:=ds.Booking.query("venue.code = :1 and startsOn = :2"; "SHRW"; !2027-02-17!).first()
	$m.select($b.ID)
	$m.go(3)
	This.queue:=[{do: "refuse"; name: "a relief needs a name"}; {do: "set"; key: "t1"; value: "Isolde Farrant"}; {do: "shot"; name: "21-dialog-relief"}; {do: "ok"; name: "relief engaged from the dialog"}]
	$m.pages[2].handle("btn_relief"; {code: On Clicked})
	This.check("no gaps left in Shrewsbury"; ds.CastCall.query("performance.bookingID = :1 and status = :2 and role.required = true"; $b.ID; "uncovered").length=0; "")

Function pencilDialog($m : cs.MainController; $o : Object)
	$m.go(5)
	$m.pages[4].ticked:=[ds.Venue.query("code = :1"; "TRUR").first().ID]
	Form.cmpFrom:=!2027-03-30!
	Form.cmpTo:=!2027-04-03!
	$m.select(ds.Booking.query("venue.code = :1 and startsOn = :2"; "KILK"; !2027-03-16!).first().ID)
	$m.pages[4].ticked:=[ds.Venue.query("code = :1"; "TRUR").first().ID]
	Form.cmpFrom:=!2027-03-30!
	Form.cmpTo:=!2027-04-03!
	$m.pages[4].load()
	This.queue:=[{do: "set"; key: "n3"; value: 0}; {do: "refuse"; name: "a guarantee deal without a guarantee is refused"}; {do: "set"; key: "n3"; value: 11500}; {do: "shot"; name: "22-dialog-pencil"}; {do: "ok"; name: "booking pencilled from the dialog"}]
	$m.pages[4].handle("btn_pencil"; {code: On Clicked})
	This.check("the new pencil is selected"; ($m.booking.status="pencilled") && ($m.booking.venue.code="TRUR"); $m.booking.number)

Function deductionDialog($m : cs.MainController; $o : Object)
	var $b : cs.BookingEntity:=ds.Booking.query("venue.code = :1 and startsOn = :2"; "HARR"; !2027-01-26!).first()
	$m.select($b.ID)
	$m.go(6)
	This.queue:=[{do: "refuse"; name: "a deduction needs a description"}; {do: "set"; key: "t1"; value: "Damaged gel frames"}; {do: "set"; key: "n2"; value: 84.5}; {do: "shot"; name: "23-dialog-deduction"}; {do: "ok"; name: "deduction added from the dialog"}]
	$m.pages[5].handle("btn_line"; {code: On Clicked})
	This.check("the issued statement is now out of date"; cs.SettlementService.me.isStale($m.booking); Form.wfTitle)
	This.queue:=[{do: "refuse"; name: "a correction needs a reason"}; {do: "set"; key: "t0"; value: "Damage found at the get-out"}; {do: "ok"; name: "correction issued from the dialog"}]
	$m.pages[5].handle("btn_issue"; {code: On Clicked})

Function resetDialog($m : cs.MainController; $o : Object)
	var $n : Integer:=ds.Booking.all().length
	$m.go(9)
	This.queue:=[{do: "refuse"; name: "rebuilding needs the word REBUILD"}; {do: "shot"; name: "24-dialog-reset"}; {do: "cancel"}]
	$m.pages[8].handle("btn_reset"; {code: On Clicked})
	This.check("cancelled rebuild changes nothing"; ds.Booking.all().length=$n; String($n)+" bookings")

// ------------------------------------------------------------- documents and services
Function documents($m : cs.MainController; $o : Object)
	var $kind : Text
	var $r : Object
	var $page : cs.DocumentsPage:=$m.pages[6]
	$m.select(ds.Booking.query("venue.code = :1 and startsOn = :2"; "HEXH"; !2027-02-16!).first().ID)
	$m.day:=!2027-02-20!
	$m.go(7)
	For each ($kind; ["Packing list"; "Daily call sheet"])
		$r:=$page.issue($kind)
		This.check($kind+" is issued"; $r.success; $r.success ? $r.number : $r.message)
		$r:=$page.save()
		This.check($kind+" PDF"; $r.success && (Position($kind; $r.message)>0); $r.message)
	End for each
	$r:=$page.issue("Packing list")
	This.check("issuing again returns the same document"; Bool($r.existing); String($r.number)+String($r.message))
	$m.select(ds.Booking.query("venue.code = :1 and startsOn = :2"; "PERT"; !2027-02-02!).first().ID)
	$r:=$m.pages[5].statement()
	This.check("settlement PDF"; $r.success; $r.message)
	$r:=cs.DocumentService.me.issue("Venue comparison"; ds.Production.query("code = :1"; "SALT").first().ID; {venues: ds.Venue.query("code in :1"; ["LEWE"; "TRUR"; "CANT"]).toCollection("ID").extract("ID"); from: !2027-03-02!; to: !2027-03-06!})
	$r:=$m.pdf($r.documentID)
	This.check("venue comparison PDF"; $r.success; $r.message)

Function live($m : cs.MainController; $o : Object)
	var $r : Object
	var $v : cs.VenueEntity
	$m.go(9)
	$r:=$m.pages[8].holidays()
	This.check("live: Nager.Date"; $r.success; $r.message)
	$v:=ds.Venue.query("code = :1"; "HEXH").first()
	$r:=cs.WeatherAPI.new().refresh($v; !2027-02-16!; !2027-02-20!)
	This.check("live: Open-Meteo"; $r.success; $r.message)
	This.queue:=[{do: "ok"; name: "the effects of a new position are agreed to"}]
	Form.focusID:=$v.ID
	$r:=$m.pages[4].locate()
	This.queue:=[]
	This.check("live: Nominatim"; $r.success; $r.message)
	$v.reload()
	$r:=cs.PlaceAPI.new().bedsNear($v)
	This.check("live: Overpass"; $r.success; $r.message)
	$m.refresh()

Function persisted($m : cs.MainController; $o : Object)
	var $s : 4D.EntitySelection
	$s:=ds.Settlement.query("booking.venue.code = :1 and booking.startsOn = :2 order by version"; "PERT"; !2027-02-02!)
	This.check("after reopening: settlement v2 is there"; ($s.length=2) && ($s[1].version=2); $s[1].number)
	This.check("after reopening: Canterbury is confirmed"; ds.Booking.query("venue.code = :1 and startsOn = :2"; "CANT"; !2027-03-02!).first().status="confirmed"; "")
	This.check("after reopening: the seed did not run again"; ds.Production.all().length=4; String(ds.Booking.all().length)+" bookings")
	cs.RegisterEvidence.new($m).persisted()
	This.check("after reopening: theme and kept search are remembered"; ($m.prefs.current.family="ghostlight") && ($m.prefs.current.savedSearches.length=1); $m.theme.name)
	This.check("after reopening: documents match their checksums"; ds.IssuedDocument.all().toCollection("ID").extract("ID").every(Formula(cs.DocumentService.me.verify(ds.IssuedDocument.get($1.value)))); String(ds.IssuedDocument.all().length)+" documents")
	$m.go(7)
