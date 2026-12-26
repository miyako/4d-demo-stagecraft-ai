// The shell: navigation, the tour strip, the selected booking, messages and the walkthrough bar.
// Each page has its own class; business rules live in the services.
property f : cs.Fmt
property prefs : cs.Prefs
property theme : cs.Theme
property scenic : cs.Scenic
property tour : cs.Tour
property pages : Collection
property page : Integer
property bookingID : Integer
property day : Date
property stripFrom : Date

Class constructor()
	var $b : cs.BookingEntity
	var $today : Date
	This.f:=cs.Fmt.me
	This.prefs:=cs.Prefs.new()
	$today:=This.f.today()
	This.day:=$today
	This.stripFrom:=This.f.monday($today)-28
	Form.quick:=""
	Form.msg:=""
	$b:=ds.Booking.query("startsOn <= :1 and endsOn >= :1 and status = :2 order by startsOn"; $today; "confirmed").first()
	If ($b=Null)
		$b:=ds.Booking.query("status # :1 order by startsOn desc"; "cancelled").first()
	End if
	This.bookingID:=$b=Null ? 0 : $b.ID
	This.page:=1
	This.pages:=[cs.BoardPage.new(This); cs.RoutePage.new(This); cs.CompanyPage.new(This); cs.LoadPage.new(This); cs.VenuesPage.new(This); cs.MoneyPage.new(This); cs.DocumentsPage.new(This); cs.FindPage.new(This); cs.SettingsPage.new(This)]
	This.tour:=cs.Tour.new(This)
	This.applyTheme()
	This.tour.show()
	This.go(This.prefs.current.landing)

Function names() : Collection
	return ["Call board"; "Route"; "Company"; "Load"; "Venues"; "Money"; "Documents"; "Find"; "Settings"]

Function get booking() : cs.BookingEntity
	return ds.Booking.get(This.bookingID)

Function get evidence() : Boolean
	return (Storage.paths#Null) && (Storage.paths.mode#Null)

// ------------------------------------------------------------- appearance
Function applyTheme()
	var $p : Object:=This.prefs.current
	SET APPLICATION COLOR SCHEME($p.appearance="system" ? "inherited" : $p.appearance)
	This.theme:=cs.Theme.new($p.family; $p.appearance; $p.accent)
	This.scenic:=cs.Scenic.new(This.theme.c)
	Use (Storage)
		Storage.ui:=New shared object("family"; $p.family; "appearance"; $p.appearance; "accent"; $p.accent)
	End use
	This.theme.apply()
	ARRAY TEXT($names; 0)
	var $i; $h : Integer
	$h:=$p.density="compact" ? 20 : 25
	FORM GET OBJECTS($names; Form all pages)
	For ($i; 1; Size of array($names))
		If (Position("lb_"; $names{$i})=1)
			LISTBOX SET ROWS HEIGHT(*; $names{$i}; $h; lk pixels)
		End if
	End for

Function drawShell()
	Form.navPic:=This.scenic.picture(This.scenic.nav(This.names(); This.page; 810; 54))
	Form.stripPic:=This.scenic.picture(This.scenic.strip(This.stripFrom; 91; This.bookingID; 1320; 104))

// ------------------------------------------------------------- navigation
Function go($page : Integer)
	This.page:=(($page<1) || ($page>9)) ? 1 : $page
	FORM GOTO PAGE(This.page)
	This.refresh()

Function refresh()
	var $sub : Collection
	var $b : cs.BookingEntity:=This.booking
	$sub:=["What is happening, what is ready and what still needs you"; "Where every tour goes next"; "Who plays what, on which night"; "What travels, and whether it fits"; "Which stage suits the show"; "What the week earned, and what we are owed"; "Issued papers, kept exactly as they were"; "Every record, by any combination of facts"; "Appearance, calendar and services"]
	Form.title:=This.names()[This.page-1]
	Form.subtitle:=$sub[This.page-1]
	If (($b#Null) && ([1; 3; 4; 5; 6; 7].indexOf(This.page)>=0))
		Form.subtitle:=$b.production.title+"  ›  "+$b.venue.city+", "+$b.dates+"  ›  "+Lowercase(This.names()[This.page-1])
	End if
	This.drawShell()
	This.pages[This.page-1].load()
	This.tour.show()

// Makes a booking the subject of every page
Function select($bookingID : Integer)
	var $b : cs.BookingEntity:=ds.Booking.get($bookingID)
	If ($b=Null)
		return 
	End if
	This.bookingID:=$bookingID
	var $today : Date:=This.f.today()
	This.day:=(($today>=$b.startsOn) && ($today<=$b.endsOn)) ? $today : $b.startsOn
	If (($b.startsOn<This.stripFrom) || ($b.endsOn>=(This.stripFrom+91)))
		This.stripFrom:=This.f.monday($b.startsOn)-28
	End if
	This.pages[4].follow($b)

// ------------------------------------------------------------- messages
Function say($text : Text; $isError : Boolean)
	Form.msg:=$text
	OBJECT SET RGB COLORS(*; "note_msg"; This.theme.rgb($isError ? This.theme.c.bad : This.theme.c.good); Background color none)

// Reports a service result and refreshes what is on screen
Function done($r : Object; $text : Text) : Boolean
	This.say($r.success ? $text : $r.message; Not($r.success))
	This.refresh()
	return $r.success

// Opens the shared question dialog. The dialog runs the action itself and stays open on a refusal.
Function ask($spec : Object) : Object
	var $data : Object:={spec: $spec}
	var $win : Integer
	$win:=Open form window("Ask"; Movable form dialog box; Horizontally centered; Vertically centered)
	SET WINDOW TITLE($spec.title; $win)
	var $l; $t; $r; $b : Integer
	GET WINDOW RECT($l; $t; $r; $b; $win)
	SET WINDOW RECT($l; $t; $r; $b-((6-$spec.fields.length)*34); $win)
	DIALOG("Ask"; $data)
	CLOSE WINDOW($win)
	return $data.result

// Opens the record editor. ID 0 starts a new record. Answers what was done, or Null after Close.
Function edit($kind : Text; $id : Integer) : Object
	var $data; $r : Object
	var $win : Integer
	If (($id#0) && (cs.RecordService.me.of($kind).entity($id)=Null))
		This.say("That record has been deleted."; True)
		return Null
	End if
	$data:={kind: $kind; id: $id; bookingID: This.bookingID}
	$win:=Open form window("Edit"; Movable form dialog box; Horizontally centered; Vertically centered)
	SET WINDOW TITLE("Edit a "+($kind="stock" ? "stock item" : $kind); $win)
	DIALOG("Edit"; $data)
	CLOSE WINDOW($win)
	$r:=$data.result
	If ($r#Null)
		This.done($r; This.outcome($r))
	End if
	return $r

Function outcome($r : Object) : Text
	Case of
		: (Bool($r.deleted))
			return $r.label+" is deleted."
		: (Bool($r.retired))
			return $r.label+" is retired. It stays in the records and is no longer offered."
		: (Bool($r.restored))
			return $r.label+" is back in use."
		: (Bool($r.created))
			return $r.label+" is in the register."
		: ($r.changed.length=0)
			return "Nothing was changed."
	End case
	return $r.label+" is saved."+($r.effects.length>0 ? (" "+This.f.plural($r.effects.length; "effect"; "effects")+" on confirmed bookings.") : "")

Function exports() : 4D.Folder
	If ((Storage.paths#Null) && (Storage.paths.exports#Null))
		return Folder(Storage.paths.exports)
	End if
	return Folder(fk documents folder).folder("Stagecraft")

// Writes an issued document as PDF and opens it
Function pdf($documentID : Integer) : Object
	var $d : cs.IssuedDocumentEntity:=ds.IssuedDocument.get($documentID)
	var $file : 4D.File
	var $r : Object
	$file:=This.exports().file($d.number+" v"+String($d.version)+" "+$d.kind+".pdf")
	$r:=cs.PdfRenderer.new().render($d; $file)
	If ($r.success && Not(This.evidence))
		OPEN URL($file.platformPath)
	End if
	return $r

// Issues a document for the current context, then opens it as PDF
Function issueAndPrint($kind : Text; $refID : Integer; $options : Object)
	var $r; $p : Object
	$r:=cs.DocumentService.me.issue($kind; $refID; $options)
	If ($r.success)
		$p:=This.pdf($r.documentID)
		This.done($p; $r.number+" version "+String($r.version)+($r.existing ? " (unchanged)" : "")+". "+$p.message)
	Else
		This.done($r; "")
	End if

// ------------------------------------------------------------- events
Function handle($e : Object)
	var $n : Text:=String($e.objectName)
	var $id : Text
	Case of
		: ($e.code=On Load)
			// the constructor has prepared everything
		: ($e.code=On Timer)
			SET TIMER(0)
			If (This.evidence)
				cs.Evidence.me.step(This)
			End if
		: ($n="")
			// clicks on the background
		: ($n="pic_nav") && ($e.code=On Clicked)
			$id:=SVG Find element ID by coordinates(*; "pic_nav"; MouseX; MouseY)
			If ($id="nav-@")
				This.say(""; False)
				This.go(Num(Substring($id; 5)))
			End if
		: ($n="sc_@")
			This.go(Num(Substring($n; 4)))
		: ($n="pic_strip") && ($e.code=On Clicked)
			This.stripHit(SVG Find element ID by coordinates(*; "pic_strip"; MouseX; MouseY))
		: ($n="in_quick") && ($e.code=On Data Change)
			This.pages[7].quick(Form.quick)
		: ($n="btn_tour")
			This.tour.start()
		: ($n="btn_do")
			This.tour.perform()
		: ($n="btn_back")
			This.tour.move(-1)
		: ($n="btn_next")
			This.tour.move(1)
		: ($n="btn_end")
			This.tour.stop()
		Else
			This.pages[This.page-1].handle($n; $e)
	End case

Function stripHit($id : Text)
	Case of
		: ($id="bk-@")
			This.say(""; False)
			This.select(Num(Substring($id; 4)))
			This.refresh()
		: ($id="strip-back")
			This.stripFrom-=28
			This.drawShell()
		: ($id="strip-on")
			This.stripFrom+=28
			This.drawShell()
	End case
