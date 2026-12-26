// A line of equipment the company owns. Which shows carry it is edited with the production.
shared singleton Class constructor()

Function table() : Text
	return "Asset"

Function categories() : Collection
	return [{name: "Scenery"; stem: "SC-"}; {name: "Costume"; stem: "CO-"}; {name: "Lighting"; stem: "LX-"}; {name: "Sound"; stem: "SN-"}; {name: "Props"; stem: "PR-"}]

Function blank() : Object
	return {code: ""; name: ""; category: "Scenery"; qtyOwned: 1; qtyRepair: 0; weightKg: 0; volumeM3: 0; hirePounds: 0}

Function entity($id : Integer) : 4D.Entity
	return ds.Asset.get($id)

Function draft($e : 4D.Entity) : Object
	var $d : Object:=$e.toObject(["code"; "name"; "category"; "qtyOwned"; "qtyRepair"; "weightKg"; "volumeM3"])
	$d.hirePounds:=$e.hireDay/100
	return $d

Function rows($id : Integer) : Collection
	return [ds.Asset.query("ID = :1"; $id)]

Function label($e : 4D.Entity) : Text
	return $e.name

Function isRetired($e : 4D.Entity) : Boolean
	return $e.retired

Function setRetired($e : 4D.Entity; $on : Boolean)
	$e.retired:=$on

Function tidy($d : Object)
	var $f : cs.Fmt:=cs.Fmt.me
	var $k : Text
	var $c : Object
	For each ($k; ["code"; "name"; "category"])
		$d[$k]:=$f.text($d[$k])
	End for each
	For each ($k; ["weightKg"; "volumeM3"; "hirePounds"])
		$d[$k]:=$f.real($d[$k])
	End for each
	$d.qtyOwned:=Round($f.real($d.qtyOwned); 0)
	$d.qtyRepair:=Round($f.real($d.qtyRepair); 0)
	$d.code:=Uppercase($d.code)
	$c:=This.categories().query("name = :1"; $d.category).first()
	If (($d.code="") && ($d.ID=0) && ($c#Null))
		$d.code:=cs.RecordService.me.freeCode("Asset"; $c.stem; "00")
	End if

// Pieces on trucks that are loaded for a booking still running or to come
Function onTrucks($assetID : Integer) : Integer
	return Num(ds.PackingLine.query("assetID = :1 and packingList.status = :2 and packingList.booking.status = :3"; $assetID; "loaded"; "confirmed").max("qtyAllocated"))

Function problems($d : Object; $e : 4D.Entity) : Collection
	var $r : cs.RecordService:=cs.RecordService.me
	var $out : Collection:=[]
	$out.push($r.codeProblem("Asset"; $d; $e))
	If ($d.name="")
		$out.push("Give the item a name.")
	End if
	If (This.categories().query("name = :1"; $d.category).length=0)
		$out.push("Choose a department.")
	End if
	$r.between($out; $d.qtyOwned; 0; 9999; "The number owned")
	If (($d.qtyRepair<0) || ($d.qtyRepair>$d.qtyOwned))
		$out.push("The number in repair must be between 0 and the "+String($d.qtyOwned)+" owned.")
	End if
	$r.between($out; $d.weightKg; 0.01; 2000; "The weight of one piece, in kg,")
	$r.between($out; $d.volumeM3; 0.001; 40; "The space for one piece, in m³,")
	$r.between($out; $d.hirePounds; 0; 5000; "The daily hire price")
	If (($e#Null) && ($d.qtyOwned<This.onTrucks($e.ID)))
		$out.push(String(This.onTrucks($e.ID))+" pieces are on a loaded truck; the number owned cannot be lower.")
	End if
	return $out.filter(Formula($1.value#""))

Function scope($d : Object; $e : 4D.Entity) : Collection
	return cs.ImpactService.me.ofAsset($e.ID)

Function write($d : Object; $e : 4D.Entity) : Object
	var $changed : Collection:=[]
	var $list : 4D.Entity
	var $k : Text
	If ($e=Null)
		$e:=ds.Asset.new()
	Else
		For each ($list; ds.PackingList.query("lines.assetID = :1 and status in :2"; $e.ID; ["loaded"; "returned"]))
			cs.PackingService.me.freeze($list)
		End for each
	End if
	For each ($k; ["code"; "name"; "category"; "qtyOwned"; "qtyRepair"; "weightKg"; "volumeM3"])
		cs.Db.me.assign($e; $k; $d[$k]; $changed)
	End for each
	cs.Db.me.assign($e; "hireDay"; Round($d.hirePounds*100; 0); $changed)
	cs.Db.me.save($e)
	If (($d.ID#0) && (($changed.indexOf("qtyOwned")>=0) || ($changed.indexOf("qtyRepair")>=0)))
		cs.PackingService.me.recount($e.ID)
	End if
	return {id: $e.ID; label: $e.name; changed: $changed; notes: []}

Function uses($e : 4D.Entity) : Collection
	var $out : Collection:=This.busy($e)
	var $n : Integer
	If ($out.length=0)
		$out:=This._carried(ds.ManifestLine.query("assetID = :1"; $e.ID))
	End if
	$n:=ds.PackingLine.query("assetID = :1"; $e.ID).length
	If ($n>0)
		$out.push(cs.Fmt.me.plural($n; "packing list names"; "packing lists name")+" it")
	End if
	return $out

// A show that is still touring, or a truck that is still out
Function busy($e : 4D.Entity) : Collection
	var $out : Collection
	$out:=This._carried(ds.ManifestLine.query("assetID = :1 and production.retired = false and production.closesOn >= :2"; $e.ID; cs.Fmt.me.today()))
	If (($out.length=0) && (ds.PackingLine.query("assetID = :1 and packingList.booking.status = :2"; $e.ID; "confirmed").length>0))
		$out.push("a confirmed booking has it on its packing list")
	End if
	return $out

Function _carried($lines : 4D.EntitySelection) : Collection
	var $titles : Collection:=$lines.toCollection("production.title").extract("production.title")
	return $titles.length=0 ? [] : [cs.Fmt.me.list($titles)+($titles.length=1 ? " carries it" : " carry it")]

Function erase($e : 4D.Entity)
	cs.Db.me.drop(ds.Asset.query("ID = :1"; $e.ID))
