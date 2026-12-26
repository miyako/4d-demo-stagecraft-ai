// A member of the company and their contracts. Who plays what is edited with the production.
shared singleton Class constructor()

Function table() : Text
	return "Person"

Function departments() : Collection
	return ["Cast"; "Crew"]

Function licences() : Collection
	return [""; "HGV class 1"; "HGV class 2"]

Function fields() : Collection
	return ["code"; "name"; "kind"; "skills"; "homeTown"; "email"; "phone"; "licence"]

Function blank() : Object
	return {code: ""; name: ""; department: "Cast"; skills: ""; homeTown: ""; email: ""; phone: ""; licence: ""; contracts: []}

Function entity($id : Integer) : 4D.Entity
	return ds.Person.get($id)

// "kind" of the draft says what sort of record it is, so the person's own kind is its department
Function draft($e : 4D.Entity) : Object
	var $d : Object:=$e.toObject(["code"; "name"; "skills"; "homeTown"; "email"; "phone"; "licence"])
	var $k : 4D.Entity
	$d.department:=$e.kind
	$d.contracts:=[]
	For each ($k; ds.Contract.query("personID = :1 and status = :2 order by startsOn"; $e.ID; "signed"))
		$d.contracts.push({ID: $k.ID; number: $k.number; productionID: $k.productionID; startsOn: $k.startsOn; endsOn: $k.endsOn; weekPounds: $k.weeklyFee/100; dayPounds: $k.perDiem/100})
	End for each
	return $d

Function rows($id : Integer) : Collection
	return [ds.Person.query("ID = :1"; $id); ds.Contract.query("personID = :1"; $id)]

Function label($e : 4D.Entity) : Text
	return $e.name

Function isRetired($e : 4D.Entity) : Boolean
	return Not($e.active)

Function setRetired($e : 4D.Entity; $on : Boolean)
	$e.active:=Not($on)

Function tidy($d : Object)
	var $f : cs.Fmt:=cs.Fmt.me
	var $k : Text
	var $c : Object
	For each ($k; ["code"; "name"; "department"; "skills"; "homeTown"; "email"; "phone"; "licence"])
		$d[$k]:=$f.text($d[$k])
	End for each
	$d.code:=Uppercase($d.code)
	If (($d.code="") && ($d.ID=0))
		$d.code:=cs.RecordService.me.freeCode("Person"; "P"; "00")
	End if
	For each ($c; $d.contracts)
		$c.ID:=$f.real($c.ID)
		$c.productionID:=$f.real($c.productionID)
		$c.startsOn:=$f.date($c.startsOn)
		$c.endsOn:=$f.date($c.endsOn)
		$c.weekPounds:=$f.real($c.weekPounds)
		$c.dayPounds:=$f.real($c.dayPounds)
	End for each

Function problems($d : Object; $e : 4D.Entity) : Collection
	var $out : Collection:=[]
	var $c; $o : Object
	var $p; $old : 4D.Entity
	var $what : Text
	var $r : cs.RecordService:=cs.RecordService.me
	var $f : cs.Fmt:=cs.Fmt.me
	$out.push($r.codeProblem("Person"; $d; $e))
	If (Length($d.name)<3)
		$out.push("Give the person a name.")
	End if
	If (This.departments().indexOf($d.department)<0)
		$out.push("Choose cast or crew.")
	End if
	If (($d.email#"") && Not(Match regex("[^@ ]+@[^@ ]+\\.[^@ ]+"; $d.email; 1)))
		$out.push("The e-mail address is not complete.")
	End if
	If (This.licences().indexOf($d.licence)<0)
		$out.push("Choose a licence from the list.")
	End if
	For each ($c; $d.contracts)
		$p:=ds.Production.get($c.productionID)
		$old:=$c.ID=0 ? Null : ds.Contract.get($c.ID)
		$what:="The contract for "+($p=Null ? "…" : $p.title)
		Case of
			: ($p=Null)
				$out.push("Choose the production of every contract.")
			: (($c.ID#0) && (($old=Null) || ($old.personID#$d.ID)))
				$out.push("A contract in the list does not belong to this person.")
			: (($c.startsOn=!00-00-00!) || ($c.endsOn<$c.startsOn))
				$out.push($what+" must end on or after the day it starts.")
			: ($p.retired && ($old=Null))
				$out.push($p.title+" is retired.")
			: (($c.weekPounds<=0) || ($c.weekPounds>20000) || ($c.dayPounds<0) || ($c.dayPounds>1000))
				$out.push($what+" needs a weekly fee, and a daily allowance of 0 or more.")
			Else
				For each ($o; $d.contracts)
					If (($d.contracts.indexOf($o)>$d.contracts.indexOf($c)) && ($o.productionID=$c.productionID) && ($o.startsOn<=$c.endsOn) && ($o.endsOn>=$c.startsOn))
						$out.push("Two contracts for "+$p.title+" overlap.")
					End if
				End for each
		End case
	End for each
	If (($out.filter(Formula($1.value#"")).length=0) && ($e#Null))
		$out:=This._history($d; $e)
	End if
	If (($e#Null) && Not($e.active) && ($d.contracts.query("endsOn >= :1"; $f.today()).length>0))
		$out.push($e.name+" is retired. Bring them back before signing a contract.")
	End if
	return $out.filter(Formula($1.value#""))

// What the person cost in a period, in pounds
Function _pay($contracts : Collection; $b : cs.BookingEntity) : Real
	var $c : Object
	var $from; $to : Date
	var $sum : Real
	For each ($c; $contracts)
		If (($c.productionID=$b.productionID) && ($c.startsOn<=$b.endsOn) && ($c.endsOn>=$b.startsOn))
			$from:=$c.startsOn>$b.startsOn ? $c.startsOn : $b.startsOn
			$to:=$c.endsOn<$b.endsOn ? $c.endsOn : $b.endsOn
			$sum+=($to-$from+1)*(($c.weekPounds/7)+$c.dayPounds)
		End if
	End for each
	return $sum

// Contracts may not change what a played or settled week cost, nor deny an appearance
Function _history($d : Object; $e : 4D.Entity) : Collection
	var $was : Collection:=This.draft($e).contracts
	var $b : cs.BookingEntity
	var $call : 4D.Entity
	var $f : cs.Fmt:=cs.Fmt.me
	For each ($b; ds.Booking.query("status in :1 and productionID in :2 order by startsOn desc"; ["played"; "settled"]; $was.concat($d.contracts).extract("productionID").distinct()))
		If (Abs(This._pay($was; $b)-This._pay($d.contracts; $b))>0.004)
			return ["This would change the wages of "+$b.number+" ("+$b.venue.city+", "+$b.dates+"), which is "+$b.status+". Leave that contract as it was up to "+$f.day($b.endsOn)+", and add a new one from a later day."]
		End if
	End for each
	For each ($call; ds.CastCall.query("personID = :1 and performance.booking.status = :2 and performance.onDate < :3"; $e.ID; "confirmed"; $f.today()))
		If ($d.contracts.query("productionID = :1 and startsOn <= :2 and endsOn >= :2"; $call.performance.booking.productionID; $call.performance.onDate).length=0)
			return [$e.name+" appeared on "+$f.dow($call.performance.onDate)+". The contract must cover that day."]
		End if
	End for each
	return []

Function scope($d : Object; $e : 4D.Entity) : Collection
	return cs.ImpactService.me.ofProductions(This._productions($d; $e))

Function _productions($d : Object; $e : 4D.Entity) : Collection
	return ds.Contract.query("personID = :1"; $e.ID).toCollection("productionID").extract("productionID").concat($d.contracts.extract("productionID")).distinct()

Function write($d : Object; $e : 4D.Entity) : Object
	var $changed : Collection:=[]
	var $terms : Collection:=[]
	var $touched : Collection:=[]
	var $c : Object
	var $k : 4D.Entity
	var $name : Text
	var $id : Integer
	If ($e=Null)
		$e:=ds.Person.new()
		$e.active:=True
	End if
	For each ($name; This.fields())
		cs.Db.me.assign($e; $name; $name="kind" ? $d.department : $d[$name]; $changed)
	End for each
	cs.Db.me.save($e)
	For each ($k; ds.Contract.query("personID = :1 and status = :2"; $e.ID; "signed"))
		If ($d.contracts.query("ID = :1"; $k.ID).length=0)
			$touched.push($k.productionID)
			$changed.push("contract "+$k.number+" removed")
			cs.Db.me.drop(ds.Contract.query("ID = :1"; $k.ID))
		End if
	End for each
	For each ($c; $d.contracts)
		$terms:=[]
		$k:=$c.ID=0 ? Null : ds.Contract.get($c.ID)
		$id:=$c.productionID
		If ($k=Null)
			$k:=ds.Contract.new()
			$k.personID:=$e.ID
			$k.number:=cs.RecordService.me.freeNumber("Contract"; "contract"; "CT")
			$k.status:="signed"
		Else
			$id:=$k.productionID
		End if
		cs.Db.me.assign($k; "productionID"; $c.productionID; $terms)
		cs.Db.me.assign($k; "startsOn"; $c.startsOn; $terms)
		cs.Db.me.assign($k; "endsOn"; $c.endsOn; $terms)
		cs.Db.me.assign($k; "weeklyFee"; Round($c.weekPounds*100; 0); $terms)
		cs.Db.me.assign($k; "perDiem"; Round($c.dayPounds*100; 0); $terms)
		If ($terms.length>0)
			cs.Db.me.save($k)
			$touched.push($id; $c.productionID)
			$changed.push("contract "+$k.number)
		End if
	End for each
	For each ($id; $touched.distinct())
		cs.CompanyService.me.recastProduction($id)
	End for each
	If (($d.ID#0) && (($touched.length>0) || ($changed.indexOf("licence")>=0)))
		This._releaseWheel($e)
	End if
	return {id: $e.ID; label: $e.name; changed: $changed; notes: []}

// Journeys to come need a driver with a licence and a contract
Function _releaseWheel($e : 4D.Entity)
	var $j : 4D.Entity
	For each ($j; ds.Journey.query("driverID = :1 and status = :2 and booking.status = :3 and booking.startsOn > :4"; $e.ID; "planned"; "confirmed"; cs.Fmt.me.today()))
		If (($e.licence="") || Not(cs.CompanyService.me.isContracted($e.ID; $j.booking.productionID; $j.booking.startsOn)))
			$j.driverID:=Null
			cs.Db.me.save($j)
		End if
	End for each

Function uses($e : 4D.Entity) : Collection
	var $f : cs.Fmt:=cs.Fmt.me
	var $out : Collection:=[]
	var $n : Integer
	var $roles : Collection
	$n:=ds.CastCall.query("personID = :1 or originalPersonID = :1"; $e.ID).length
	If ($n>0)
		$out.push($f.plural($n; "call names"; "calls name")+" them")
	End if
	$n:=ds.Contract.query("personID = :1"; $e.ID).length
	If ($n>0)
		$out.push("they have "+$f.plural($n; "contract"; "contracts"))
	End if
	$roles:=ds.Casting.query("personID = :1"; $e.ID).toCollection("role.name").extract("role.name")
	If ($roles.length>0)
		$out.push("they are cast as "+$f.list($roles))
	End if
	If (ds.Journey.query("driverID = :1"; $e.ID).length>0)
		$out.push("they drove a truck")
	End if
	If (ds.Absence.query("personID = :1"; $e.ID).length>0)
		$out.push("an absence is on record")
	End if
	return $out

Function busy($e : 4D.Entity) : Collection
	var $k : 4D.Entity
	var $out : Collection:=[]
	For each ($k; ds.Contract.query("personID = :1 and status = :2 and endsOn >= :3"; $e.ID; "signed"; cs.Fmt.me.today()))
		$out.push("the contract for "+$k.production.title+" runs until "+cs.Fmt.me.day($k.endsOn))
	End for each
	return $out

Function erase($e : 4D.Entity)
	cs.Db.me.drop(ds.Person.query("ID = :1"; $e.ID))
