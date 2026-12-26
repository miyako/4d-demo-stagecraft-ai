// Nager.Date public holidays, cached per country and year.
Class constructor()

Function parse($country : Text; $json : Collection) : Collection
	var $out : Collection:=[]
	var $h : Object
	cs.Db.me.require($json#Null; "Unexpected answer from Nager.Date.")
	For each ($h; $json)
		If (($h.date#Null) && ($h.name#Null))
			$out.push({country: $country; onDate: Value type($h.date)=Is date ? $h.date : cs.Fmt.me.fromIso(String($h.date)); name: String($h.name); localName: String($h.localName); national: Bool($h.global); regions: $h.counties=Null ? "" : Substring($h.counties.join(", "); 1; 250)})
		End if
	End for each
	return $out

Function refresh($country : Text; $year : Integer) : Object
	var $res : Object
	var $rows : Collection
	$res:=cs.Http.new().getJSON("Nager.Date"; "https://date.nager.at/api/v3/PublicHolidays/"+String($year)+"/"+$country)
	If (Not($res.success))
		return $res
	End if
	Try
		$rows:=This.parse($country; $res.body)
	Catch
		return {success: False; message: Last errors[0].message}
	End try
	return cs.Db.me.atomic(This; This.store; [$country; $year; $rows; $res.fetchedAt])

// Replaces the cached year only after a complete answer has been parsed
Function store($country : Text; $year : Integer; $rows : Collection; $stamp : Text) : Object
	var $r : Object
	var $e : 4D.Entity
	cs.Db.me.drop(ds.PublicHoliday.query("country = :1 and onDate >= :2 and onDate <= :3"; $country; Add to date(!00-00-00!; $year; 1; 1); Add to date(!00-00-00!; $year; 12; 31)))
	For each ($r; $rows)
		$e:=ds.PublicHoliday.new()
		$e.country:=$country
		$e.onDate:=$r.onDate
		$e.name:=$r.name
		$e.localName:=$r.localName
		$e.national:=$r.national
		$e.regions:=$r.regions
		$e.fetchedAt:=$stamp
		cs.Db.me.save($e)
	End for each
	return {count: $rows.length; message: String($rows.length)+" holidays for "+$country+" "+String($year)}
