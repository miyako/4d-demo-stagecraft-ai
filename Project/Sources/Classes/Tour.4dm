// The guided walkthrough: eight steps through one week, on real records. Every step can be done by
// hand or with "Do it for me", which calls the same page functions as the buttons.
property main : cs.MainController
property at : Integer

Class constructor($main : cs.MainController)
	This.main:=$main
	This.at:=-1

Function steps() : Collection
	return [\
		{page: 1; title: "1 of 8 · Read the cue lights"; text: "The Salt Road plays Durham this week. Five lights show what is ready: red means stop, amber stand by, green go. \"Do it for me\" opens next week in Hexham, which is not ready."}; \
		{page: 5; title: "2 of 8 · Compare stages for an empty week"; text: "Nothing is confirmed for 2–6 March; Lewes holds the only pencil. Tick up to three venues. The dashed box is the set at the same scale as the stage: Lewes is too small."}; \
		{page: 1; title: "3 of 8 · Pencil, try, confirm"; text: "First the Lewes pencil is tried and refused, with reasons. Then Canterbury is pencilled and confirmed: performances, casting, packing list and trucks follow in one step, and Lewes is released."}; \
		{page: 3; title: "4 of 8 · The lead is ill"; text: "Rosalind Ekwueme cannot play Mercy Tallow from Thursday to Saturday. Record the absence: the understudies are found for every performance and the calls change at once."}; \
		{page: 4; title: "5 of 8 · Pack the truck for Hexham"; text: "Three radio packs are in repair and the other tour has six, so two are missing. Loading is refused until they are hired and everything is ticked, and again for a truck that is too small."}; \
		{page: 6; title: "6 of 8 · Settle Perth, then correct it"; text: "Issue the statement for last week. Then a late recharge arrives: the issued version no longer matches, and a correction becomes version 2 with a reason. Version 1 is kept."}; \
		{page: 7; title: "7 of 8 · Print the tour book"; text: "Route, venues, performances, holidays, beds and the company list for every confirmed date ahead, saved as PDF. Issue it again unchanged and you get the same document, not a copy."}; \
		{page: 8; title: "8 of 8 · Find it again"; text: "Type a town, a name, a piece of kit or a number. Narrow the list with the chips, keep the search, export it, or open any record where it belongs."}]

Function tips() : Collection
	return ["Click a cue light to go to the page that can change it. Click any week on the strip to make it the subject of every page."; "Click a day or a stop to select its booking. Dashed blocks are pencils."; "Click a name to see their calls. Reporting an absence shows who takes over before you save."; "Double-click a line to tick it. The truck shows how much room each department takes."; "Tick up to three venues to see them at one scale. Change the dates to compare another week."; "Edit sold, comps and takings in the list. Click a budget bar to see the costs behind it."; "Issued documents never change. A correction makes a new version."; "⌘1 to ⌘9 switch pages from anywhere. Press Tab in \"Find anything\" to search."; "Preferences apply at once."]

Function show()
	var $on : Boolean:=This.at>=0
	var $o : Object
	var $n : Text
	For each ($n; ["btn_do"; "btn_back"; "btn_next"; "btn_end"])
		OBJECT SET VISIBLE(*; $n; $on)
	End for each
	If ($on)
		$o:=This.steps()[This.at]
		Form.tourTitle:=$o.title
		Form.tourText:=$o.text
	Else
		Form.tourTitle:="Good to know"
		Form.tourText:=This.tips()[This.main.page-1]
	End if

Function start()
	This.at:=0
	This.enter()

Function stop()
	This.at:=-1
	This.show()

Function move($by : Integer)
	If ((This.at+$by)>=This.steps().length)
		This.stop()
		return 
	End if
	This.at:=cs.Fmt.me.most(0; This.at+$by)
	This.enter()

Function find($code : Text; $production : Text; $from : Date) : cs.BookingEntity
	return ds.Booking.query("venue.code = :1 and production.code = :2 and startsOn = :3 and status # :4"; $code; $production; $from; "cancelled").first()

// Selects the record the step is about
Function enter()
	var $b : cs.BookingEntity
	var $m : cs.MainController:=This.main
	var $lead : 4D.Entity
	Case of
		: (This.at=0) || (This.at=3)
			$b:=This.find("DURH"; "SALT"; !2027-02-09!)
		: (This.at=1) || (This.at=2)
			$b:=This.find("LEWE"; "SALT"; !2027-03-02!)
			If ($b=Null)
				$b:=This.find("CANT"; "SALT"; !2027-03-02!)
			End if
		: (This.at=4)
			$b:=This.find("HEXH"; "SALT"; !2027-02-16!)
		: (This.at=5)
			$b:=This.find("PERT"; "SALT"; !2027-02-02!)
		: (This.at=6)
			$b:=This.find("DURH"; "SALT"; !2027-02-09!)
	End case
	If ($b#Null)
		$m.select($b.ID)
	End if
	If (This.at=3)
		$lead:=ds.Person.query("code = :1"; "P01").first()
		$m.pages[2].personID:=$lead=Null ? 0 : $lead.ID
	End if
	$m.say(""; False)
	$m.go(This.steps()[This.at].page)

Function perform() : Object
	var $m : cs.MainController:=This.main
	var $r; $r2 : Object
	var $b : cs.BookingEntity
	var $lead; $v : 4D.Entity
	var $page : Integer
	$page:=This.steps()[This.at].page
	$r:={success: True; message: ""}
	Case of
		: (This.at=0)
			$b:=This.find("HEXH"; "SALT"; !2027-02-16!)
			$m.select($b.ID)
			$m.say("Hexham: two items of kit short, no driver, half the beds."; False)
		: (This.at=1)
			$m.pages[4].ticked:=ds.Venue.query("code in :1"; ["LEWE"; "TRUR"; "CANT"]).orderBy("code desc").toCollection("ID").extract("ID")
			$m.say("Canterbury fits without adjustments and is on the way."; False)
		: (This.at=2)
			$r:=This.pencilAndConfirm()
		: (This.at=3)
			$lead:=ds.Person.query("code = :1"; "P01").first()
			$r:=cs.CompanyService.me.recordAbsence($lead.ID; !2027-02-11!; !2027-02-13!; "Laryngitis")
			$m.say($r.success ? $m.pages[2].absenceText($r) : $r.message; Not($r.success))
		: (This.at=4)
			$r:=This.packHexham()
		: (This.at=5)
			$r:=This.settlePerth()
		: (This.at=6)
			$r:=$m.pages[6].issue("Tour book")
			If ($r.success)
				$r2:=$m.pages[6].save()
				$r.success:=$r2.success
				$r.message:=$r2.message
			End if
		: (This.at=7)
			$m.pages[7].clear()
			Form.q.text:="Hexham"
			$m.say("Everything that mentions Hexham."; False)
	End case
	$m.go($page)
	return $r

Function pencilAndConfirm() : Object
	var $m : cs.MainController:=This.main
	var $refused; $r : Object
	var $b : cs.BookingEntity:=This.find("LEWE"; "SALT"; !2027-03-02!)
	var $p : 4D.Entity:=ds.Production.query("code = :1"; "SALT").first()
	var $v : 4D.Entity:=ds.Venue.query("code = :1"; "CANT").first()
	$refused:=$b=Null ? {message: "Lewes is already released."} : cs.BookingService.me.confirm($b.ID)
	$r:=cs.BookingService.me.pencil({productionID: $p.ID; venueID: $v.ID; startsOn: !2027-03-02!; endsOn: !2027-03-06!; dealType: "versus"; guarantee: 1200000; splitPct: 70; avgTicket: 2500; notes: ""})
	If ($r.success)
		$m.select($r.bookingID)
		$r:=cs.BookingService.me.confirm($r.bookingID)
	End if
	$m.say($r.success ? ("Lewes refused: "+$refused.message+" Canterbury confirmed with "+String($r.performances)+" performances.") : $r.message; Not($r.success))
	$r.refused:=$refused.message
	return $r

Function packHexham() : Object
	var $m : cs.MainController:=This.main
	var $refused; $small; $r : Object
	var $list : 4D.Entity
	var $big; $juno : 4D.Entity
	$list:=This.find("HEXH"; "SALT"; !2027-02-16!).packingList
	$big:=ds.Vehicle.query("code = :1"; "BERT").first()
	$juno:=ds.Vehicle.query("code = :1"; "JUNO").first()
	$refused:=cs.PackingService.me.load($list.ID; $big.ID; "Stage crew")
	$r:=$m.pages[3].hire()
	If ($r.success)
		$r:=$m.pages[3].packAll()
	End if
	If ($r.success)
		$small:=cs.PackingService.me.load($list.ID; $juno.ID; "Stage crew")
		$r:=cs.PackingService.me.load($list.ID; $big.ID; "Stage crew")
	End if
	$m.say($r.success ? ("Refused first: "+$refused.message+" Then: "+$small.message+" Now loaded on Bertha.") : $r.message; Not($r.success))
	return $r

Function settlePerth() : Object
	var $m : cs.MainController:=This.main
	var $r : Object
	var $b : cs.BookingEntity:=This.find("PERT"; "SALT"; !2027-02-02!)
	$r:=cs.SettlementService.me.issue($b.ID; "")
	If ($r.success)
		$r:=cs.SettlementService.me.addLine($b.ID; "recharge"; "Extra crew hours, Saturday get-out"; 31000)
	End if
	If ($r.success)
		$r:=cs.SettlementService.me.issue($b.ID; "Late crew recharge from the venue")
	End if
	$m.say($r.success ? ($r.number+" was issued, then corrected to version "+String($r.version)+".") : $r.message; Not($r.success))
	return $r
