// Get-in weather from Open-Meteo: a forecast when the date is close enough, otherwise what the
// same dates were like a year earlier. The basis is stored and always shown.
Class constructor()

Function describe($code : Integer) : Text
	Case of
		: ($code=0)
			return "Clear"
		: ($code<=2)
			return "Fair"
		: ($code=3)
			return "Overcast"
		: ($code<=48)
			return "Fog"
		: ($code<=57)
			return "Drizzle"
		: ($code<=67)
			return "Rain"
		: ($code<=77)
			return "Snow"
		: ($code<=82)
			return "Showers"
		: ($code<=86)
			return "Snow showers"
	End case
	return "Thunderstorm"

// Weather that slows an outdoor load-in
Function risk($d : 4D.Entity) : Text
	Case of
		: ($d.wind>=60)
			return "High wind: no tail-lift work above head height"
		: ($d.tMin<=0)
			return "Frost: grit the dock"
		: ($d.rain>=8)
			return "Heavy rain: cover the flight cases"
	End case
	return ""

Function parse($json : Object) : Collection
	var $out : Collection:=[]
	var $i : Integer
	var $d : Object
	var $day : Variant
	cs.Db.me.require(($json#Null) && ($json.daily#Null) && ($json.daily.time#Null); "Unexpected answer from Open-Meteo.")
	$d:=$json.daily
	For ($i; 0; $d.time.length-1)
		If ($d.temperature_2m_max[$i]#Null)
			$day:=$d.time[$i]
			$out.push({onDate: Value type($day)=Is date ? $day : cs.Fmt.me.fromIso(String($day)); code: Num($d.weather_code[$i]); tMax: $d.temperature_2m_max[$i]; tMin: $d.temperature_2m_min[$i]; rain: Num($d.precipitation_sum[$i]); wind: Num($d.wind_speed_10m_max[$i])})
		End if
	End for
	return $out

// Last year's days, filed under this year's dates
Function shiftYear($rows : Collection) : Collection
	var $r : Object
	For each ($r; $rows)
		$r.onDate:=Add to date($r.onDate; 1; 0; 0)
	End for each
	return $rows

Function refresh($v : cs.VenueEntity; $from : Date; $to : Date) : Object
	var $f : cs.Fmt:=cs.Fmt.me
	var $basis; $url; $daily : Text
	var $res : Object
	var $rows : Collection
	$daily:="&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_sum,wind_speed_10m_max&timezone=auto"
	If (($from>=Current date) && ($to<=(Current date+15)))
		$basis:="forecast"
		$url:="https://api.open-meteo.com/v1/forecast?latitude="+$f.n($v.latitude)+"&longitude="+$f.n($v.longitude)+$daily+"&start_date="+$f.iso($from)+"&end_date="+$f.iso($to)
	Else
		$basis:="a year earlier"
		$url:="https://archive-api.open-meteo.com/v1/archive?latitude="+$f.n($v.latitude)+"&longitude="+$f.n($v.longitude)+$daily+"&start_date="+$f.iso(Add to date($from; -1; 0; 0))+"&end_date="+$f.iso(Add to date($to; -1; 0; 0))
	End if
	$res:=cs.Http.new().getJSON("Open-Meteo"; $url)
	If (Not($res.success))
		return $res
	End if
	Try
		$rows:=This.parse($res.body)
	Catch
		return {success: False; message: Last errors[0].message}
	End try
	If ($basis#"forecast")
		$rows:=This.shiftYear($rows)
	End if
	return cs.Db.me.atomic(This; This.store; [$v.ID; $rows; $basis; $res.fetchedAt])

Function store($venueID : Integer; $rows : Collection; $basis : Text; $stamp : Text) : Object
	var $r : Object
	var $e : 4D.Entity
	For each ($r; $rows)
		$e:=ds.WeatherDay.query("venueID = :1 and onDate = :2"; $venueID; $r.onDate).first()
		If ($e=Null)
			$e:=ds.WeatherDay.new()
			$e.venueID:=$venueID
			$e.onDate:=$r.onDate
		End if
		$e.basis:=$basis
		$e.code:=$r.code
		$e.tMin:=$r.tMin
		$e.tMax:=$r.tMax
		$e.rain:=$r.rain
		$e.wind:=$r.wind
		$e.fetchedAt:=$stamp
		cs.Db.me.save($e)
	End for each
	return {count: $rows.length; basis: $basis; message: "Open-Meteo, "+$basis+", "+String($rows.length)+" days"}
