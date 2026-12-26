// OpenStreetMap: Nominatim finds an address, Overpass finds beds near the stage door.
Class constructor()

Function parsePlaces($json : Collection) : Collection
	var $out : Collection:=[]
	var $o : Object
	cs.Db.me.require($json#Null; "Unexpected answer from Nominatim.")
	For each ($o; $json)
		If (($o.lat#Null) && ($o.lon#Null))
			$out.push({label: String($o.display_name); latitude: Num(String($o.lat); "."); longitude: Num(String($o.lon); ".")})
		End if
	End for each
	return $out

Function locate($venueID : Integer; $query : Text) : Object
	var $res : Object
	var $hits : Collection
	If (Length($query)<4)
		return {success: False; message: "Type an address first."}
	End if
	$res:=cs.Http.new().getJSON("Nominatim"; "https://nominatim.openstreetmap.org/search?format=jsonv2&limit=3&countrycodes=gb,ie,nl&q="+cs.Http.new().encode($query))
	If (Not($res.success))
		return $res
	End if
	Try
		$hits:=This.parsePlaces($res.body)
	Catch
		return {success: False; message: Last errors[0].message}
	End try
	If ($hits.length=0)
		return {success: False; message: "OpenStreetMap does not know “"+$query+"”."}
	End if
	return cs.Db.me.atomic(This; This.storeLocation; [$venueID; $hits[0]; $res.fetchedAt])

Function storeLocation($venueID : Integer; $hit : Object; $stamp : Text) : Object
	var $v : cs.VenueEntity:=ds.Venue.get($venueID)
	cs.Db.me.require($v#Null; "Choose a venue first.")
	$v.latitude:=$hit.latitude
	$v.longitude:=$hit.longitude
	$v.geoSource:="OpenStreetMap Nominatim"
	$v.geocodedAt:=$stamp
	cs.Db.me.save($v)
	return {message: "Located: "+$hit.label; label: $hit.label}

Function parseNearby($json : Object; $lat : Real; $lon : Real) : Collection
	var $out : Collection:=[]
	var $e; $at : Object
	cs.Db.me.require(($json#Null) && ($json.elements#Null); "Unexpected answer from Overpass.")
	For each ($e; $json.elements)
		$at:=$e.center=Null ? $e : $e.center
		If (($e.tags#Null) && ($e.tags.name#Null) && ($at.lat#Null))
			$out.push({osmRef: String($e.type)+"/"+String($e.id); name: Substring(String($e.tags.name); 1; 250); kind: Replace string(String($e.tags.tourism); "_"; " "); latitude: $at.lat; longitude: $at.lon; distanceM: Round(cs.LogisticsService.me.crow($lat; $lon; $at.lat; $at.lon)*1000; 0)})
		End if
	End for each
	return $out.orderBy("distanceM asc").slice(0; 12)

Function bedsNear($v : cs.VenueEntity) : Object
	var $f : cs.Fmt:=cs.Fmt.me
	var $q : Text
	var $res : Object
	var $rows : Collection
	$q:="[out:json][timeout:20];nwr[\"tourism\"~\"^(hotel|guest_house|hostel|apartment)$\"](around:900,"+$f.n($v.latitude)+","+$f.n($v.longitude)+");out center 60;"
	$res:=cs.Http.new().getJSON("Overpass"; "https://overpass-api.de/api/interpreter?data="+cs.Http.new().encode($q))
	If (Not($res.success))
		return $res
	End if
	Try
		$rows:=This.parseNearby($res.body; $v.latitude; $v.longitude)
	Catch
		return {success: False; message: Last errors[0].message}
	End try
	return cs.Db.me.atomic(This; This.storeNearby; [$v.ID; $rows; $res.fetchedAt])

Function storeNearby($venueID : Integer; $rows : Collection; $stamp : Text) : Object
	var $r : Object
	var $e : 4D.Entity
	cs.Db.me.drop(ds.NearbyPlace.query("venueID = :1"; $venueID))
	For each ($r; $rows)
		$e:=ds.NearbyPlace.new()
		$e.venueID:=$venueID
		$e.osmRef:=$r.osmRef
		$e.name:=$r.name
		$e.kind:=$r.kind
		$e.distanceM:=$r.distanceM
		$e.latitude:=$r.latitude
		$e.longitude:=$r.longitude
		$e.fetchedAt:=$stamp
		cs.Db.me.save($e)
	End for each
	return {count: $rows.length; message: $rows.length=0 ? "OpenStreetMap lists no beds within 900 m." : (String($rows.length)+" places to stay within 900 m, from OpenStreetMap")}
