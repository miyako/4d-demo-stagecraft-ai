// Settings: preferences (kept in the user's folder), the company calendar and the public services.
property main : cs.MainController

Class constructor($main : cs.MainController)
	var $p : Object:=$main.prefs.current
	This.main:=$main
	Form.api:=[]
	Form.dd_family:={values: ["Velvet: House lights / Blackout"; "Harbour: Matinee / Night boat"; "Ghostlight: Rehearsal / Ghostlight"]; index: cs.Theme.new("velvet"; "light"; "").families().indexOf($p.family)}
	Form.dd_appearance:={values: ["Follow the system"; "Light"; "Dark"]; index: ["system"; "light"; "dark"].indexOf($p.appearance)}
	Form.dd_accent:={values: ["Footlight amber"; "Rose gel"; "Steel blue"; "Green room"]; index: ["footlight"; "rose"; "steel"; "green"].indexOf($p.accent)}
	Form.dd_density:={values: ["Comfortable"; "Compact"]; index: $p.density="compact" ? 1 : 0}
	Form.dd_landing:={values: $main.names(); index: $p.landing-1}
	Form.showWeather:=$p.showWeather
	Form.workDate:=cs.Fmt.me.today()
	Form.svcMsg:=""

Function load()
	var $l : 4D.Entity
	var $h : 4D.EntitySelection
	Form.themePic:=This.main.scenic.picture(This.main.scenic.palette(This.main.theme; 392; 180))
	Form.prefNote:="Kept in "+This.main.prefs.file.fullName+" in your user folder, apart from the tour's records. Printed documents always use the same ink colours."
	Form.dataNote:="The demonstration season is set in early 2027. \"Today\" on every page is this working date, "+cs.Fmt.me.longDay(cs.Fmt.me.today())+". Moving it changes nothing but the point of view."
	$h:=ds.PublicHoliday.all()
	Form.svcNote:="Holidays: "+String($h.length)+" from Nager.Date for Great Britain, Ireland and the Netherlands.\nWeather: Open-Meteo, a forecast up to 15 days ahead, otherwise the same days a year earlier; the page always says which.\nPlaces: OpenStreetMap (Nominatim, Overpass).\nThe first answers came with the application, so nothing here needs a network."
	Form.api:=[]
	For each ($l; ds.ApiLog.all().orderBy("ID desc").slice(0; 60))
		Form.api.push({service: $l.service; when: Replace string(Substring($l.fetchedAt; 1; 16); "T"; " ")+" UTC"; httpStatus: $l.httpStatus; result: $l.success ? "received" : $l.detail})
	End for each

Function handle($n : Text; $e : Object)
	var $r : Object
	Case of
		: (["dd_family"; "dd_appearance"; "dd_accent"; "dd_density"; "dd_landing"; "cb_weather"].indexOf($n)>=0)
			This.apply()
		: ($n="btn_work")
			This.moveTo(Form.workDate)
		: ($n="btn_reset")
			$r:=This.main.ask(This.resetSpec())
			If ($r#Null)
				This.afterReset($r)
			End if
		: ($n="btn_hols")
			This.holidays()
		: ($n="btn_weather")
			This.weather()
	End case

Function apply()
	var $p : Object:=This.main.prefs.current
	$p.family:=["velvet"; "harbour"; "ghostlight"][Form.dd_family.index]
	$p.appearance:=["system"; "light"; "dark"][Form.dd_appearance.index]
	$p.accent:=["footlight"; "rose"; "steel"; "green"][Form.dd_accent.index]
	$p.density:=Form.dd_density.index=1 ? "compact" : "comfortable"
	$p.landing:=Form.dd_landing.index+1
	$p.showWeather:=Form.showWeather
	This.main.prefs.save()
	This.main.applyTheme()
	This.main.say("Saved."; False)
	This.main.refresh()

Function moveTo($d : Date) : Object
	var $r : Object
	If ($d=!00-00-00!)
		$r:={success: False; message: "Type a date first."}
	Else
		$r:=cs.Db.me.atomic(cs.SeedData.new(); cs.SeedData.new().setToday; [$d])
	End if
	If ($r.success)
		This.main.day:=$d
		This.main.stripFrom:=cs.Fmt.me.monday($d)-28
	End if
	This.main.done($r; "Today is now "+cs.Fmt.me.day(cs.Fmt.me.today())+".")
	return $r

Function resetSpec() : Object
	return {title: "Rebuild the demonstration season"; intro: "Every record in this data file is deleted and the season is built again. Your preferences stay. Type REBUILD to go ahead."; ok: "Rebuild"; fields: [{key: "word"; label: "Confirmation"; kind: "text"; value: ""}]; action: Formula($2.word="REBUILD" ? cs.SeedData.new().reset() : {success: False; message: "Nothing was changed. Type REBUILD to go ahead."})}

Function afterReset($r : Object)
	var $b : cs.BookingEntity
	$b:=ds.Booking.query("status = :1 and startsOn <= :2 and endsOn >= :2 order by startsOn"; "confirmed"; cs.Fmt.me.today()).first()
	This.main.select($b=Null ? 0 : $b.ID)
	This.main.done($r; "The season is back to its starting point.")

Function holidays() : Object
	var $c : Text
	var $r : Object
	var $said : Collection:=[]
	var $year : Integer:=Year of(cs.Fmt.me.today())
	For each ($c; ["GB"; "IE"; "NL"])
		$r:=cs.HolidayAPI.new().refresh($c; $year)
		$said.push($r.message)
	End for each
	Form.svcMsg:=$said.join("\n")
	This.load()
	return $r

Function weather() : Object
	var $b : cs.BookingEntity
	var $r : Object:={success: False; message: "No confirmed bookings ahead."}
	var $said : Collection:=[]
	For each ($b; ds.Booking.query("status = :1 and endsOn >= :2 order by startsOn"; "confirmed"; cs.Fmt.me.today()).slice(0; 4))
		$r:=cs.WeatherAPI.new().refresh($b.venue; $b.startsOn; $b.endsOn)
		$said.push($b.venue.city+": "+$r.message)
	End for each
	Form.svcMsg:=$said.join("\n")
	This.load()
	return $r
