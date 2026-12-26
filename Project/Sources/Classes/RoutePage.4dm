// Route: a month of every tour, the map and the trucks.
property main : cs.MainController
property month : Date

Class constructor($main : cs.MainController)
	var $t : Date:=cs.Fmt.me.today()
	This.main:=$main
	This.month:=$t-Day of($t)+1
	Form.legs:=[]
	Form.dd_driver:={values: []; index: -1; ids: []}

Function load()
	var $f : cs.Fmt:=cs.Fmt.me
	var $s : cs.Scenic:=This.main.scenic
	var $b : cs.BookingEntity
	var $sel : cs.BookingEntity:=This.main.booking
	var $stops : Collection:=[]
	var $j; $p : 4D.Entity
	var $today : Date:=$f.today()
	Form.monthTitle:=$f.monthName(Month of(This.month))+" "+String(Year of(This.month))
	Form.monthPic:=$s.picture($s.month(This.month; This.main.bookingID; 780; 518))
	If ($sel=Null)
		return 
	End if
	For each ($b; ds.Booking.query("productionID = :1 and status # :2 order by startsOn"; $sel.productionID; "cancelled"))
		$stops.push({ID: $b.ID; city: $b.venue.city; latitude: $b.venue.latitude; longitude: $b.venue.longitude; status: $b.status; color: $b.production.color; past: $b.endsOn<$today})
	End for each
	Form.mapPic:=$s.picture($s.routeMap($stops; This.main.bookingID; 458; 366))
	Form.legs:=[]
	For each ($j; ds.Journey.query("status = :1 and booking.endsOn >= :2 and booking.status = :3 order by departOn"; "planned"; $today; "confirmed"))
		Form.legs.push({ID: $j.ID; bookingID: $j.bookingID; leaves: $f.dow($j.departOn)+" "+String($j.departHour; "00")+":00"; to: $j.toPlace; km: $f.num($j.distanceKm); hours: $f.dec($j.driveHours); driver: $j.driver=Null ? "—" : $j.driver.name})
	End for each
	Form.dd_driver:={values: []; ids: []; index: 0}
	For each ($p; ds.Person.query("licence # :1 and contracts.productionID = :2 order by name"; ""; $sel.productionID))
		Form.dd_driver.values.push($p.name)
		Form.dd_driver.ids.push($p.ID)
	End for each

Function handle($n : Text; $e : Object)
	var $id : Text
	var $r : Object
	Case of
		: ($n="btn_monPrev") || ($n="btn_monNext")
			This.month:=Add to date(This.month; 0; $n="btn_monPrev" ? -1 : 1; 0)
			This.load()
		: (($n="pic_month") || ($n="pic_map")) && ($e.code=On Clicked)
			$id:=SVG Find element ID by coordinates(*; $n; MouseX; MouseY)
			If ($id="bk-@")
				This.main.select(Num(Split string($id; "-")[1]))
				If ($n="pic_month")
					This.main.day:=cs.Fmt.me.fromIso(Substring($id; Length($id)-9))
				End if
				This.main.refresh()
			End if
		: ($n="lb_legs") && ($e.code=On Double Clicked) && (Form.legs_item#Null)
			This.main.select(Form.legs_item.bookingID)
			This.main.refresh()
		: ($n="btn_showNew")
			This.newShow()
		: ($n="btn_showEdit")
			If (This.main.booking#Null)
				This.main.edit("production"; This.main.booking.productionID)
			End if
		: ($n="btn_driver")
			This.drive()
	End case

// A new show has no dates yet, so the next step is a venue
Function newShow()
	var $r : Object:=This.main.edit("production"; 0)
	If (($r#Null) && $r.created)
		This.main.pages[4].showID:=$r.id
		This.main.pages[4].proposeDates()
		This.main.go(5)
	End if

Function drive() : Object
	var $r : Object
	If ((Form.legs_item=Null) || (Form.dd_driver.index<0) || (Form.dd_driver.ids.length=0))
		$r:={success: False; message: "Choose a truck journey in the list first."}
	Else
		$r:=cs.LogisticsService.me.assignDriver(Form.legs_item.ID; Form.dd_driver.ids[Form.dd_driver.index])
	End if
	This.main.done($r; Form.legs_item=Null ? "" : ("Driver set for "+Form.legs_item.to+"."))
	return $r
