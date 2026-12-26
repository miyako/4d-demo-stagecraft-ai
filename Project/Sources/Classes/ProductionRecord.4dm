// A production with its parts and posts, who plays them, its kit list and its budget.
shared singleton Class constructor()

Function table() : Text
	return "Production"

// How often it plays; cs.BookingService.schedule turns this into performances
Function patterns() : Collection
	return [{code: "evening"; name: "Evenings, Saturday matinee"}; {code: "family"; name: "Schools and family daytimes"}; {code: "studio"; name: "Evenings only"}]

// Colours that carry white lettering on the tour strip, in every theme
Function colors() : Collection
	return [{hex: "#A33A4E"; name: "Madder"}; {hex: "#2C7A78"; name: "Teal"}; {hex: "#3E6B8A"; name: "Slate blue"}; {hex: "#7A4E8C"; name: "Heather"}; {hex: "#4F7436"; name: "Moss"}; {hex: "#9A5B1E"; name: "Copper"}; {hex: "#5B5F97"; name: "Dusk"}; {hex: "#8A4B6B"; name: "Mulberry"}]

Function fields() : Collection
	return ["code"; "title"; "strapline"; "author"; "pattern"; "runMinutes"; "intervalMinutes"; "stageW"; "stageD"; "flyH"; "powerA"; "getInHours"; "getOutHours"; "color"; "openedOn"; "closesOn"]

Function blank() : Object
	var $d : Object
	var $hex : Text
	var $c : Object
	$hex:=This.colors()[0].hex
	For each ($c; This.colors()) Until (ds.Production.query("color = :1"; $hex).length=0)
		$hex:=$c.hex
	End for each
	$d:={code: ""; title: ""; strapline: ""; author: ""; pattern: "evening"; runMinutes: 120; intervalMinutes: 20; stageW: 8; stageD: 6; flyH: 5; powerA: 125; getInHours: 8; getOutHours: 3; color: $hex; openedOn: !00-00-00!; closesOn: !00-00-00!; roles: []; kit: []; budget: []}
	$d.budget:=cs.SettlementService.me.categories().map(Formula({category: $1.value; pounds: 0}))
	return $d

Function entity($id : Integer) : 4D.Entity
	return ds.Production.get($id)

Function draft($e : 4D.Entity) : Object
	var $d : Object:=$e.toObject(This.fields())
	var $x : 4D.Entity
	var $cat : Text
	$d.roles:=[]
	For each ($x; ds.Role.query("productionID = :1 and retired = false order by sortOrder"; $e.ID))
		$d.roles.push({ID: $x.ID; name: $x.name; department: $x.department; required: $x.required; cast: This.castOf($x.ID)})
	End for each
	$d.kit:=[]
	For each ($x; ds.ManifestLine.query("productionID = :1 order by loadOrder"; $e.ID))
		$d.kit.push({ID: $x.ID; assetID: $x.assetID; name: $x.asset.name; qty: $x.qty})
	End for each
	$d.budget:=[]
	For each ($cat; cs.SettlementService.me.categories())
		$x:=ds.BudgetLine.query("productionID = :1 and category = :2"; $e.ID; $cat).first()
		$d.budget.push({category: $cat; pounds: $x=Null ? 0 : ($x.planned/100)})
	End for each
	return $d

// Person IDs in order: the principal, then the understudies
Function castOf($roleID : Integer) : Collection
	return ds.Casting.query("roleID = :1 order by priority, ID"; $roleID).toCollection("personID").extract("personID")

Function rows($id : Integer) : Collection
	return [ds.Production.query("ID = :1"; $id); ds.Role.query("productionID = :1"; $id); ds.Casting.query("role.productionID = :1"; $id); ds.ManifestLine.query("productionID = :1"; $id); ds.BudgetLine.query("productionID = :1"; $id)]

Function label($e : 4D.Entity) : Text
	return $e.title

Function isRetired($e : 4D.Entity) : Boolean
	return $e.retired

Function setRetired($e : 4D.Entity; $on : Boolean)
	$e.retired:=$on
	$e.status:=$on ? "retired" : This.statusFor($e.openedOn; $e.closesOn)

Function statusFor($opens : Date; $closes : Date) : Text
	var $today : Date:=cs.Fmt.me.today()
	If ($closes<$today)
		return "closed"
	End if
	return $opens>$today ? "planned" : "touring"

Function tidy($d : Object)
	var $f : cs.Fmt:=cs.Fmt.me
	var $k : Text
	var $o : Object
	For each ($k; ["code"; "title"; "strapline"; "author"; "pattern"; "color"])
		$d[$k]:=$f.text($d[$k])
	End for each
	For each ($k; ["stageW"; "stageD"; "flyH"])
		$d[$k]:=$f.real($d[$k])
	End for each
	For each ($k; ["runMinutes"; "intervalMinutes"; "powerA"; "getInHours"; "getOutHours"])
		$d[$k]:=Round($f.real($d[$k]); 0)
	End for each
	$d.openedOn:=$f.date($d.openedOn)
	$d.closesOn:=$f.date($d.closesOn)
	$d.code:=Uppercase($d.code)
	If (($d.code="") && ($d.ID=0) && ($d.title#""))
		$d.code:=This.codeFor($d.title)
	End if
	For each ($o; $d.roles)
		$o.ID:=$f.real($o.ID)
		$o.name:=$f.text($o.name)
		$o.department:=$f.text($o.department)
		$o.required:=Bool($o.required)
	End for each
	For each ($o; $d.kit)
		$o.ID:=$f.real($o.ID)
		$o.qty:=Round($f.real($o.qty); 0)
	End for each
	For each ($o; $d.budget)
		$o.pounds:=$f.real($o.pounds)
	End for each

// The first letters of the last word that has some: ROAD for The Salt Road
Function codeFor($title : Text) : Text
	var $w; $stem : Text
	var $i : Integer
	For each ($w; Split string(Uppercase($title); " "; sk ignore empty strings))
		If (["THE"; "A"; "AN"; "OF"; "AND"].indexOf($w)<0) && (Length($stem)=0)
			For ($i; 1; Length($w))
				If ((Length($stem)<4) && Match regex("[A-Z0-9]"; $w[[$i]]; 1))
					$stem+=$w[[$i]]
				End if
			End for
		End if
	End for each
	If ((Length($stem)>1) && (ds.Production.query("code = :1"; $stem).length=0))
		return $stem
	End if
	return cs.RecordService.me.freeCode("Production"; Substring($stem+"SHOW"; 1; 3); "0")

Function problems($d : Object; $e : 4D.Entity) : Collection
	var $r : cs.RecordService:=cs.RecordService.me
	var $out : Collection:=[]
	var $o : Object
	var $b : cs.BookingEntity
	$out.push($r.codeProblem("Production"; $d; $e))
	If ($d.title="")
		$out.push("Give the production a title.")
	End if
	If (This.patterns().query("code = :1"; $d.pattern).length=0)
		$out.push("Choose how often it plays.")
	End if
	If ((This.colors().query("hex = :1"; $d.color).length=0) && (($e=Null) || ($e.color#$d.color)))
		$out.push("Choose a colour from the list.")
	End if
	$r.between($out; $d.runMinutes; 10; 480; "The running time")
	$r.between($out; $d.intervalMinutes; 0; 60; "The interval")
	$r.between($out; $d.stageW; 1; 40; "The stage width it needs")
	$r.between($out; $d.stageD; 1; 40; "The stage depth it needs")
	$r.between($out; $d.flyH; 0; 40; "The flying height it needs")
	$r.between($out; $d.powerA; 0; 2000; "The power it needs")
	$r.between($out; $d.getInHours; 1; 14; "The get-in")
	$r.between($out; $d.getOutHours; 1; 12; "The get-out")
	If (($d.openedOn=!00-00-00!) || ($d.closesOn<$d.openedOn))
		$out.push("The tour needs a first day, and a last day on or after it.")
	Else
		If (($e#Null) && (($e.openedOn#$d.openedOn) || ($e.closesOn#$d.closesOn)))
			$b:=ds.Booking.query("productionID = :1 and status # :2 and (startsOn < :3 or endsOn > :4) order by startsOn"; $e.ID; "cancelled"; $d.openedOn; $d.closesOn).first()
			If ($b#Null)
				$out.push($b.number+" in "+$b.venue.city+" ("+$b.dates+") lies outside the tour dates.")
			End if
		End if
	End if
	This._roleProblems($d; $e; $out)
	This._kitProblems($d; $e; $out)
	For each ($o; $d.budget)
		If (($o.pounds<0) || ($o.pounds>9999999) || (cs.SettlementService.me.categories().indexOf($o.category)<0))
			$out.push("The budget for "+String($o.category)+" must be 0 or more.")
		End if
	End for each
	return $out.filter(Formula($1.value#""))

Function _roleProblems($d : Object; $e : 4D.Entity; $out : Collection)
	var $o : Object
	var $id : Integer
	var $p; $old : 4D.Entity
	var $names : Collection:=[]
	var $was : Collection
	For each ($o; $d.roles)
		$old:=$o.ID=0 ? Null : ds.Role.get($o.ID)
		$was:=$old=Null ? [] : This.castOf($old.ID)
		Case of
			: (($o.ID#0) && (($old=Null) || ($old.productionID#$d.ID)))
				$out.push("A part in the list does not belong to this production.")
			: ($o.name="")
				$out.push("Every part or post needs a name.")
			: ($names.indexOf($o.name)>=0)
				$out.push("There are two parts called "+$o.name+".")
			: (cs.PersonRecord.me.departments().indexOf($o.department)<0)
				$out.push("Choose cast or crew for "+$o.name+".")
			: ($o.cast.distinct().length#$o.cast.length)
				$out.push("Somebody is named twice for "+$o.name+".")
		End case
		$names.push($o.name)
		For each ($id; $o.cast)
			$p:=ds.Person.get($id)
			Case of
				: ($p=Null)
					$out.push("Somebody cast as "+$o.name+" is no longer in the register.")
				: (Not($p.active) && ($was.indexOf($id)<0))
					$out.push($p.name+" is retired and cannot be cast as "+$o.name+".")
			End case
		End for each
	End for each

Function _kitProblems($d : Object; $e : 4D.Entity; $out : Collection)
	var $o : Object
	var $a : 4D.Entity
	var $ids : Collection:=[]
	For each ($o; $d.kit)
		$a:=ds.Asset.get($o.assetID)
		Case of
			: ($a=Null)
				$out.push("An item of the kit list is no longer in stock records.")
			: ($ids.indexOf($o.assetID)>=0)
				$out.push($a.name+" is on the kit list twice.")
			: (($o.qty<1) || ($o.qty>9999))
				$out.push($a.name+" needs a number of pieces, 1 or more.")
			: ($a.retired && ($o.ID=0))
				$out.push($a.name+" is retired and cannot join a kit list.")
		End case
		$ids.push($o.assetID)
	End for each

Function scope($d : Object; $e : 4D.Entity) : Collection
	return cs.ImpactService.me.ofProductions([$e.ID])

Function write($d : Object; $e : 4D.Entity) : Object
	var $changed : Collection:=[]
	var $notes : Collection:=[]
	var $k : Text
	var $n : Integer
	var $kit : Collection
	If ($e=Null)
		$e:=ds.Production.new()
	Else
		cs.BookingService.me.freeze(ds.Booking.query("productionID = :1"; $e.ID))
	End if
	For each ($k; This.fields())
		cs.Db.me.assign($e; $k; $d[$k]; $changed)
	End for each
	If (Not($e.retired))
		$e.status:=This.statusFor($e.openedOn; $e.closesOn)
	End if
	cs.Db.me.save($e)
	If (This._writeRoles($d; $e.ID; $changed))
		cs.CompanyService.me.recastProduction($e.ID)
	End if
	$kit:=This._writeKit($d; $e.ID; $changed)
	If ($kit.length>0)
		$n:=cs.PackingService.me.syncKit($e.ID; $kit)
		If ($n>0)
			$notes.push(cs.Fmt.me.plural($n; "loaded truck keeps its load"; "loaded trucks keep their load")+": the new kit list applies from the next one")
		End if
	End if
	This._writeBudget($d; $e.ID; $changed)
	$n:=ds.Booking.query("productionID = :1 and status = :2"; $e.ID; "confirmed").length
	If (($d.ID#0) && ($n>0) && ($changed.indexOf("pattern")>=0))
		$notes.push(cs.Fmt.me.plural($n; "confirmed booking keeps"; "confirmed bookings keep")+" the performances already announced; the new pattern applies to later bookings")
	End if
	return {id: $e.ID; label: $e.title; changed: $changed; notes: $notes}

// True when the cast has to be worked out again
Function _writeRoles($d : Object; $productionID : Integer; $changed : Collection) : Boolean
	var $x : 4D.Entity
	var $o : Object
	var $recast : Boolean
	var $log : Collection
	var $order; $i : Integer
	For each ($x; ds.Role.query("productionID = :1 and retired = false"; $productionID))
		If ($d.roles.query("ID = :1"; $x.ID).length=0)
			$changed.push("part "+$x.name+" removed")
			This._dropRole($x)
			$recast:=True
		End if
	End for each
	$order:=Num(ds.Role.query("productionID = :1"; $productionID).max("sortOrder"))
	For each ($o; $d.roles)
		$log:=[]
		$x:=$o.ID=0 ? Null : ds.Role.get($o.ID)
		If ($x=Null)
			$order+=1
			$x:=ds.Role.new()
			$x.productionID:=$productionID
			$x.sortOrder:=$order
			$recast:=True
		End if
		cs.Db.me.assign($x; "name"; $o.name; $log)
		cs.Db.me.assign($x; "department"; $o.department; $log)
		cs.Db.me.assign($x; "required"; $o.required; $log)
		If (($log.length>0) || $x.isNew())
			cs.Db.me.save($x)
			$changed.push("part "+$o.name)
		End if
		If (This.castOf($x.ID).join(" ")#$o.cast.join(" "))
			cs.Db.me.drop(ds.Casting.query("roleID = :1"; $x.ID))
			For ($i; 0; $o.cast.length-1)
				This._cast($x.ID; $o.cast[$i]; $i+1)
			End for
			$changed.push("cast of "+$o.name)
			$recast:=True
		End if
	End for each
	return $recast

Function _cast($roleID : Integer; $personID : Integer; $priority : Integer)
	var $c : 4D.Entity:=ds.Casting.new()
	$c.roleID:=$roleID
	$c.personID:=$personID
	$c.priority:=$priority
	cs.Db.me.save($c)

// Calls still to come disappear. A part that has been played stays in the records, out of use.
Function _dropRole($role : 4D.Entity)
	cs.Db.me.drop(ds.CastCall.query("roleID = :1 and performance.status = :2 and performance.onDate >= :3"; $role.ID; "scheduled"; cs.Fmt.me.today()))
	cs.Db.me.drop(ds.Casting.query("roleID = :1"; $role.ID))
	If (ds.CastCall.query("roleID = :1"; $role.ID).length=0)
		cs.Db.me.drop(ds.Role.query("ID = :1"; $role.ID))
	Else
		$role.retired:=True
		cs.Db.me.save($role)
	End if

// IDs of the equipment whose number changed
Function _writeKit($d : Object; $productionID : Integer; $changed : Collection) : Collection
	var $x : 4D.Entity
	var $o : Object
	var $out : Collection:=[]
	var $order : Integer
	For each ($x; ds.ManifestLine.query("productionID = :1"; $productionID))
		If ($d.kit.query("assetID = :1"; $x.assetID).length=0)
			$out.push($x.assetID)
			$changed.push("kit: "+$x.asset.name+" removed")
			cs.Db.me.drop(ds.ManifestLine.query("ID = :1"; $x.ID))
		End if
	End for each
	$order:=Num(ds.ManifestLine.query("productionID = :1"; $productionID).max("loadOrder"))
	For each ($o; $d.kit)
		$x:=ds.ManifestLine.query("productionID = :1 and assetID = :2"; $productionID; $o.assetID).first()
		If ($x=Null)
			$order+=1
			$x:=ds.ManifestLine.new()
			$x.productionID:=$productionID
			$x.assetID:=$o.assetID
			$x.loadOrder:=$order
		End if
		If ($x.qty#$o.qty)
			$x.qty:=$o.qty
			cs.Db.me.save($x)
			$out.push($o.assetID)
			$changed.push("kit: "+$x.asset.name)
		End if
	End for each
	return $out

Function _writeBudget($d : Object; $productionID : Integer; $changed : Collection)
	var $o : Object
	var $x : 4D.Entity
	For each ($o; $d.budget)
		$x:=ds.BudgetLine.query("productionID = :1 and category = :2"; $productionID; $o.category).first()
		If ($x=Null)
			$x:=ds.BudgetLine.new()
			$x.productionID:=$productionID
			$x.category:=$o.category
		End if
		If ($x.planned#Round($o.pounds*100; 0))
			$x.planned:=Round($o.pounds*100; 0)
			cs.Db.me.save($x)
			$changed.push("budget for "+$o.category)
		End if
	End for each

Function uses($e : 4D.Entity) : Collection
	var $f : cs.Fmt:=cs.Fmt.me
	var $out : Collection:=[]
	var $n : Integer
	$n:=ds.Booking.query("productionID = :1"; $e.ID).length
	If ($n>0)
		$out.push($f.plural($n; "booking refers"; "bookings refer")+" to it")
	End if
	$n:=ds.IssuedDocument.query("productionID = :1"; $e.ID).length
	If ($n>0)
		$out.push($f.plural($n; "paper was"; "papers were")+" issued for it")
	End if
	$n:=ds.Contract.query("productionID = :1"; $e.ID).length
	If ($n>0)
		$out.push($f.plural($n; "person has"; "people have")+" a contract for it")
	End if
	return $out

Function busy($e : 4D.Entity) : Collection
	var $b : cs.BookingEntity
	var $out : Collection:=[]
	For each ($b; ds.Booking.query("productionID = :1 and status in :2 order by startsOn"; $e.ID; ["pencilled"; "confirmed"; "played"]).slice(0; 3))
		$out.push($b.number+" ("+$b.venue.city+", "+$b.dates+") is "+($b.status="played" ? "not settled" : $b.status))
	End for each
	return $out

Function erase($e : 4D.Entity)
	cs.Db.me.drop(ds.Casting.query("role.productionID = :1"; $e.ID))
	cs.Db.me.drop(ds.Role.query("productionID = :1"; $e.ID))
	cs.Db.me.drop(ds.ManifestLine.query("productionID = :1"; $e.ID))
	cs.Db.me.drop(ds.BudgetLine.query("productionID = :1"; $e.ID))
	cs.Db.me.drop(ds.Production.query("ID = :1"; $e.ID))
