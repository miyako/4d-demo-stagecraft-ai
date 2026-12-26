// Call board: the selected booking, its cue lights, one day in detail and the open decisions.
property main : cs.MainController

Class constructor($main : cs.MainController)
	This.main:=$main
	Form.att:=[]
	Form.bk:={venue: ""; info: ""; facts: ""}

Function load()
	var $b : cs.BookingEntity:=This.main.booking
	var $f : cs.Fmt:=cs.Fmt.me
	var $s : cs.Scenic:=This.main.scenic
	var $facts : Collection:=[]
	var $o : Object
	If ($b=Null)
		Form.bk:={venue: "No bookings yet"; info: "Pencil the first one on the Venues page."; facts: ""}
	Else
		Form.bk:={venue: $b.venue.place; info: $b.production.title+" · "+$b.dates+" · "+$b.number}
		$facts.push("Deal: "+$b.dealText)
		$facts.push("Get-in: "+$f.dow($b.startsOn)+" at "+String($b.venue.getInFrom; "00")+":00, "+Lowercase($b.venue.loading)+". Curfew "+String($b.venue.curfew; "00")+":00")
		$facts.push("House: "+$b.venue.contact+", "+$b.venue.phone)
		If ($b.venue.notes#"")
			$facts.push("Watch: "+$b.venue.notes)
		End if
		If (This.main.prefs.current.showWeather)
			$facts.push(This.weather($b))
		End if
		If ($b.status="pencilled")
			For each ($o; cs.BookingService.me.checks($b).slice(0; 4))
				$facts.push(($o.level="block" ? "Stops it: " : "Note: ")+$o.text)
			End for each
		End if
		If ($b.status="cancelled")
			$facts.push("Reason: "+$b.cancelReason)
		End if
		Form.bk.facts:=$facts.join("\n\n")
		Form.lifePic:=$s.picture($s.lifecycle($b.status; 408; 46))
		Form.cuePic:=$s.picture($s.cueLights(cs.BookingService.me.readiness($b); 424; 176))
		Form.dayTitle:=$f.longDay(This.main.day)
		Form.dayPic:=$s.picture($s.dayLine(cs.DayService.me.runningOrder($b; This.main.day); $b.production.color; 406; 516))
	End if
	OBJECT SET ENABLED(*; "btn_confirm"; ($b#Null) && ($b.status="pencilled"))
	OBJECT SET ENABLED(*; "btn_played"; ($b#Null) && ($b.status="confirmed") && ($b.endsOn<$f.today()))
	OBJECT SET ENABLED(*; "btn_cancel"; ($b#Null) && (["pencilled"; "confirmed"].indexOf($b.status)>=0))
	OBJECT SET ENABLED(*; "btn_call"; ($b#Null) && $b.isLive)
	Form.att:=cs.DayService.me.attention()
	For each ($o; Form.att)
		$o.meta:=$o.level="stop" ? {stroke: This.main.theme.c.bad} : {stroke: This.main.theme.c.text}
	End for each
	Form.attNote:=$f.plural(Form.att.length; "open point"; "open points")+", most urgent first"

Function weather($b : cs.BookingEntity) : Text
	var $w : 4D.Entity
	var $risk : Text
	$w:=ds.WeatherDay.query("venueID = :1 and onDate = :2"; $b.venueID; $b.startsOn).first()
	If ($w=Null)
		return "Weather: not looked up yet (Venues page)"
	End if
	$risk:=cs.WeatherAPI.new().risk($w)
	return "Get-in weather, "+$w.basis+": "+Lowercase(cs.WeatherAPI.new().describe($w.code))+", "+String(Round($w.tMin; 0))+" to "+String(Round($w.tMax; 0))+" °C, wind "+String(Round($w.wind; 0))+" km/h"+($risk="" ? "" : (". "+$risk))

Function handle($n : Text; $e : Object)
	var $m : cs.MainController:=This.main
	var $id : Text
	var $b : cs.BookingEntity:=$m.booking
	Case of
		: ($n="pic_cues") && ($e.code=On Clicked)
			$id:=SVG Find element ID by coordinates(*; "pic_cues"; MouseX; MouseY)
			If ($id="cue-@")
				$m.go(Num(Substring($id; 5)))
			End if
		: ($n="btn_dayPrev") || ($n="btn_dayNext")
			This.moveDay($n="btn_dayPrev" ? -1 : 1)
		: ($n="btn_confirm")
			This.confirm()
		: ($n="btn_played")
			$m.done(cs.BookingService.me.markPlayed($b.ID); $b.number+" is played. The kit is back in stock.")
		: ($n="btn_cancel")
			This.cancel()
		: ($n="btn_call")
			$m.issueAndPrint("Daily call sheet"; $b.ID; {date: $m.day})
		: ($n="btn_attOpen") || (($n="lb_att") && ($e.code=On Double Clicked))
			This.openItem(Form.att_item)
	End case

Function openItem($o : Object)
	If ($o=Null)
		This.main.say("Choose a point in the list first."; True)
		return 
	End if
	This.main.select($o.bookingID)
	This.main.go($o.page)

Function moveDay($by : Integer)
	var $b : cs.BookingEntity:=This.main.booking
	var $d : Date:=This.main.day+$by
	If (($b#Null) && ($d>=$b.startsOn) && ($d<=$b.endsOn))
		This.main.day:=$d
		This.load()
	End if

Function confirm() : Object
	var $r : Object
	$r:=cs.BookingService.me.confirm(This.main.bookingID)
	This.main.done($r; $r.success ? ("Confirmed: "+String($r.performances)+" performances cast, packing list and trucks planned"+($r.released>0 ? (", "+cs.Fmt.me.plural($r.released; "pencil"; "pencils")+" released") : "")+".") : "")
	return $r

Function cancelSpec() : Object
	var $b : cs.BookingEntity:=This.main.booking
	return {title: "Cancel "+$b.number; intro: "Performances are cancelled, everybody is released and the kit goes back to stock. The booking stays on record."; ok: "Cancel booking"; fields: [{key: "reason"; label: "Reason"; kind: "text"; value: ""}]; id: $b.ID; action: Formula(cs.BookingService.me.cancel($1.id; $2.reason))}

Function cancel()
	var $r : Object
	$r:=This.main.ask(This.cancelSpec())
	If ($r#Null)
		This.main.done($r; "The booking is cancelled.")
	End if
