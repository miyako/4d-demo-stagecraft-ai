// Who can play what, on which night. One algorithm casts every performance: principals first,
// then free understudies, then a one-step cascade (an understudy leaves a smaller part that
// somebody free can take over).
shared singleton Class constructor()

Function isAbsent($personID : Integer; $d : Date) : Boolean
	return ds.Absence.query("personID = :1 and fromOn <= :2 and toOn >= :2 and status = :3"; $personID; $d; "recorded").length>0

Function isContracted($personID : Integer; $productionID : Integer; $d : Date) : Boolean
	return ds.Contract.query("personID = :1 and productionID = :2 and startsOn <= :3 and endsOn >= :3 and status = :4"; $personID; $productionID; $d; "signed").length>0

// IDs of the people who may be called for this production on this day
Function availableIDs($productionID : Integer; $d : Date; $except : Collection) : Collection
	var $ids; $out; $busy : Collection
	var $id : Integer
	$ids:=ds.Contract.query("productionID = :1 and startsOn <= :2 and endsOn >= :2 and status = :3"; $productionID; $d; "signed").toCollection("personID").extract("personID").distinct()
	$out:=[]
	$busy:=ds.CastCall.query("performance.onDate = :1 and performance.status # :2 and performance.booking.productionID # :3 and personID in :4"; $d; "cancelled"; $productionID; $ids).toCollection("personID").extract("personID")
	For each ($id; $ids)
		If (($except.indexOf($id)<0) && ($busy.indexOf($id)<0) && Not(This.isAbsent($id; $d)))
			$out.push($id)
		End if
	End for each
	return $out

// {role ID as text: person ID, 0 when nobody can cover}
Function assignment($productionID : Integer; $d : Date; $except : Collection) : Object
	var $available; $roles; $cands; $taken; $r2cands : Collection
	var $out : Object:={}
	var $r; $r2; $c; $c2 : Object
	var $key; $key2 : Text
	var $done : Boolean
	$available:=This.availableIDs($productionID; $d; $except)
	$roles:=ds.Role.query("productionID = :1 and retired = false order by sortOrder"; $productionID).toCollection("ID,name")
	$cands:=ds.Casting.query("role.productionID = :1 order by priority"; $productionID).toCollection("roleID,personID,priority")
	$taken:=[]
	For each ($r; $roles)
		$key:=String($r.ID)
		$out[$key]:=0
		$c:=$cands.query("roleID = :1 and priority = 1"; $r.ID).first()
		If (($c#Null) && ($available.indexOf($c.personID)>=0) && ($taken.indexOf($c.personID)<0))
			$out[$key]:=$c.personID
			$taken.push($c.personID)
		End if
	End for each
	For each ($r; $roles)
		$key:=String($r.ID)
		If ($out[$key]=0)
			$done:=False
			// somebody who has nothing else to do tonight
			For each ($c; $cands.query("roleID = :1"; $r.ID)) Until ($done)
				If (($available.indexOf($c.personID)>=0) && ($taken.indexOf($c.personID)<0))
					$out[$key]:=$c.personID
					$taken.push($c.personID)
					$done:=True
				End if
			End for each
			// or an understudy whose own part a free colleague can take
			If (Not($done))
				For each ($c; $cands.query("roleID = :1"; $r.ID)) Until ($done)
					If ($available.indexOf($c.personID)>=0)
						For each ($r2; $roles) Until ($done)
							$key2:=String($r2.ID)
							If ($out[$key2]=$c.personID)
								$r2cands:=$cands.query("roleID = :1"; $r2.ID)
								For each ($c2; $r2cands) Until ($done)
									If (($available.indexOf($c2.personID)>=0) && ($taken.indexOf($c2.personID)<0))
										$out[$key]:=$c.personID
										$out[$key2]:=$c2.personID
										$taken.push($c2.personID)
										$done:=True
									End if
								End for each
							End if
						End for each
					End if
				End for each
			End if
		End if
	End for each
	return $out

// Writes the calls of a performance from an assignment
Function applyCast($p : cs.PerformanceEntity; $map : Object)
	var $key : Text
	var $call : 4D.Entity
	var $roleID; $personID; $first : Integer
	For each ($key; $map)
		$roleID:=Num($key)
		$personID:=$map[$key]
		$call:=ds.CastCall.query("performanceID = :1 and roleID = :2"; $p.ID; $roleID).first()
		If ($call=Null)
			$call:=ds.CastCall.new()
			$call.performanceID:=$p.ID
			$call.roleID:=$roleID
			$first:=This.principalID($roleID)
			$call.originalPersonID:=$first
		End if
		If ($personID=0)
			$call.personID:=Null
			$call.status:="uncovered"
		Else
			$call.personID:=$personID
			$call.status:=$personID=$call.originalPersonID ? "called" : "covering"
		End if
		cs.Db.me.save($call)
	End for each

Function principalID($roleID : Integer) : Integer
	var $c : 4D.Entity
	$c:=ds.Casting.query("roleID = :1 and priority = 1"; $roleID).first()
	return $c=Null ? 0 : $c.personID

Function castPerformance($p : cs.PerformanceEntity)
	This.applyCast($p; This.assignment($p.booking.productionID; $p.onDate; []))

// ------------------------------------------------------------- absence
// What would change if this person were away: [{performanceID; onDate; when; role; from; to; ok}]
Function coverPlan($personID : Integer; $from : Date; $to : Date) : Collection
	var $out : Collection:=[]
	var $perfs : 4D.EntitySelection
	var $p : cs.PerformanceEntity
	var $map : Object
	var $key : Text
	var $call; $new : 4D.Entity
	var $lastKey : Text
	$perfs:=ds.Performance.query("onDate >= :1 and onDate <= :2 and status = :3 and calls.personID = :4 order by onDate, startMin"; $from; $to; "scheduled"; $personID)
	For each ($p; $perfs)
		If ($lastKey#(String($p.booking.productionID)+cs.Fmt.me.iso($p.onDate)))
			$map:=This.assignment($p.booking.productionID; $p.onDate; [$personID])
			$lastKey:=String($p.booking.productionID)+cs.Fmt.me.iso($p.onDate)
		End if
		For each ($key; $map)
			$call:=ds.CastCall.query("performanceID = :1 and roleID = :2"; $p.ID; Num($key)).first()
			If (($call#Null) && (cs.Fmt.me.ref($call.personID)#$map[$key]))
				$new:=ds.Person.get($map[$key])
				$out.push({performanceID: $p.ID; onDate: $p.onDate; when: cs.Fmt.me.dow($p.onDate)+" "+$p.startText; role: $call.role.name; from: $call.person=Null ? "—" : $call.person.name; to: $new=Null ? "NO COVER" : $new.name; ok: ($new#Null) || Not($call.role.required)})
			End if
		End for each
	End for each
	return $out

Function recordAbsence($personID : Integer; $from : Date; $to : Date; $reason : Text) : Object
	return cs.Db.me.atomic(This; This._recordAbsence; [$personID; $from; $to; $reason])

Function _recordAbsence($personID : Integer; $from : Date; $to : Date; $reason : Text) : Object
	var $p; $a : 4D.Entity
	var $plan : Collection
	$p:=ds.Person.get($personID)
	cs.Db.me.require($p#Null; "Choose a person first.")
	cs.Db.me.require(($from#!00-00-00!) && ($to>=$from); "The absence must end on or after the day it starts.")
	cs.Db.me.require($reason#""; "Give a reason for the absence.")
	cs.Db.me.require(ds.Performance.query("onDate >= :1 and onDate <= :2 and status = :3 and calls.personID = :4"; $from; $to; "played"; $personID).length=0; $p.name+" already appeared in a performance in that period.")
	cs.Db.me.require(ds.Absence.query("personID = :1 and status = :2 and fromOn <= :3 and toOn >= :4"; $personID; "recorded"; $to; $from).length=0; $p.name+" already has an absence recorded in that period.")
	$plan:=This.coverPlan($personID; $from; $to)
	$a:=ds.Absence.new()
	$a.person:=$p
	$a.fromOn:=$from
	$a.toOn:=$to
	$a.reason:=$reason
	$a.status:="recorded"
	$a.recordedOn:=cs.Fmt.me.today()
	cs.Db.me.save($a)
	This.recast($personID; $from; $to)
	cs.Db.me.audit("Person"; $p.ID; "absence recorded"; ""; "recorded"; $p.name+", "+cs.Fmt.me.range($from; $to)+": "+$reason)
	return {absenceID: $a.ID; changes: $plan.length; gaps: $plan.query("ok = false").length; plan: $plan}

Function withdrawAbsence($absenceID : Integer) : Object
	return cs.Db.me.atomic(This; This._withdrawAbsence; [$absenceID])

Function _withdrawAbsence($absenceID : Integer) : Object
	var $a : 4D.Entity:=ds.Absence.get($absenceID)
	cs.Db.me.require($a#Null; "Choose an absence first.")
	cs.Db.me.require($a.status="recorded"; "That absence has already been withdrawn.")
	$a.status:="withdrawn"
	cs.Db.me.save($a)
	This.recast($a.personID; $a.fromOn; $a.toOn)
	cs.Db.me.audit("Person"; $a.personID; "absence withdrawn"; "recorded"; "withdrawn"; $a.person.name+", "+cs.Fmt.me.range($a.fromOn; $a.toOn))
	return {absenceID: $a.ID}

// Recasts every scheduled performance of the person's productions in the period
Function recast($personID : Integer; $from : Date; $to : Date)
	var $prods : Collection
	var $p : cs.PerformanceEntity
	$prods:=ds.Contract.query("personID = :1"; $personID).toCollection("productionID").extract("productionID").distinct()
	For each ($p; ds.Performance.query("booking.productionID in :1 and onDate >= :2 and onDate <= :3 and status = :4"; $prods; $from; $to; "scheduled"))
		This.castPerformance($p)
	End for each

// After an edit of the cast, the parts or a contract: every performance still to come is cast again.
// Performances up to yesterday keep the people who were there.
Function recastProduction($productionID : Integer)
	var $p : cs.PerformanceEntity
	var $call : 4D.Entity
	var $map : Object
	var $day : Date
	For each ($p; ds.Performance.query("booking.productionID = :1 and booking.status = :2 and status = :3 and onDate >= :4 order by onDate, startMin"; $productionID; "confirmed"; "scheduled"; cs.Fmt.me.today()))
		If ($p.onDate#$day)
			$day:=$p.onDate
			$map:=This.assignment($productionID; $day; [])
		End if
		For each ($call; $p.calls)
			If ($call.originalPersonID#This.principalID($call.roleID))
				$call.originalPersonID:=This.principalID($call.roleID)
				cs.Db.me.save($call)
			End if
		End for each
		This.applyCast($p; $map)
	End for each

// ------------------------------------------------------------- matrix
// People x days. Cell states: play, cover, away, free, out
Function matrix($productionID : Integer; $from : Date; $days : Integer) : Collection
	var $out : Collection:=[]
	var $k : 4D.Entity
	var $calls; $abs : Collection
	var $row; $cell; $hit : Object
	var $i : Integer
	var $d : Date
	var $castRoles : Collection
	$calls:=ds.CastCall.query("performance.onDate >= :1 and performance.onDate < :2 and performance.status # :3 and performance.booking.productionID = :4 and personID # null"; $from; $from+$days; "cancelled"; $productionID).toCollection("personID,status,performance.onDate")
	For each ($k; ds.Contract.query("productionID = :1 and endsOn >= :2 and startsOn < :3 and status = :4"; $productionID; $from; $from+$days; "signed"))
		$castRoles:=$k.person.castings.query("role.productionID = :1 order by priority"; $productionID).toCollection("priority,role.name,role.department,role.sortOrder")
		$row:={personID: $k.personID; name: $k.person.name; kind: $k.person.kind; role: $castRoles.length=0 ? "Company" : $castRoles[0].role.name; sort: $castRoles.length=0 ? 99 : (($castRoles[0].priority=1 ? 0 : 50)+$castRoles[0].role.sortOrder); cells: []}
		If (($castRoles.length>0) && ($castRoles[0].priority#1))
			$row.role:=$k.person.kind="Cast" ? "Understudy" : "Cover"
		End if
		$abs:=$k.person.absences.query("status = :1"; "recorded").toCollection("fromOn,toOn,reason")
		For ($i; 0; $days-1)
			$d:=$from+$i
			$cell:={state: "free"; shows: 0}
			$cell.shows:=$calls.query("personID = :1 and performance.onDate = :2"; $k.personID; $d).length
			Case of
				: ($abs.query("fromOn <= :1 and toOn >= :1"; $d).length>0)
					$cell.state:="away"
				: (($d<$k.startsOn) || ($d>$k.endsOn))
					$cell.state:="out"
				: ($cell.shows>0)
					$hit:=$calls.query("personID = :1 and performance.onDate = :2 and status = :3"; $k.personID; $d; "covering").first()
					$cell.state:=$hit#Null ? "cover" : "play"
			End case
			$row.cells.push($cell)
		End for
		$out.push($row)
	End for each
	return $out.orderBy("sort asc, name asc")

// The consequences of an absence in words, for the dialog
Function planText($personID : Integer; $from : Date; $to : Date) : Text
	var $plan : Collection
	var $o : Object
	var $lines : Collection:=[]
	If (($from=!00-00-00!) || ($to<$from) || (($to-$from)>120))
		return "Choose the first and last day away."
	End if
	$plan:=This.coverPlan($personID; $from; $to)
	If ($plan.length=0)
		return "No performance is affected in this period."
	End if
	For each ($o; $plan.slice(0; 4))
		$lines.push($o.when+"  "+$o.role+": "+$o.to)
	End for each
	If ($plan.length>4)
		$lines.push("and "+String($plan.length-4)+" more")
	End if
	return $lines.join("\n")

// ------------------------------------------------------------- relief
// A short contract for somebody new, who takes the uncovered calls of one part in one booking.
Function engageRelief($bookingID : Integer; $roleID : Integer; $name : Text; $weeklyFee : Integer) : Object
	return cs.Db.me.atomic(This; This._engageRelief; [$bookingID; $roleID; $name; $weeklyFee])

Function _engageRelief($bookingID : Integer; $roleID : Integer; $name : Text; $weeklyFee : Integer) : Object
	var $b : cs.BookingEntity:=ds.Booking.get($bookingID)
	var $r : 4D.Entity:=ds.Role.get($roleID)
	var $p; $k; $c : 4D.Entity
	var $gaps : 4D.EntitySelection
	var $before : Integer
	var $perf : cs.PerformanceEntity
	cs.Db.me.require(($b#Null) && ($r#Null); "Choose a part first.")
	cs.Db.me.require($b.status="confirmed"; "Reliefs are engaged for confirmed bookings only.")
	cs.Db.me.require(Length($name)>2; "Who is it? Give a name.")
	cs.Db.me.require($weeklyFee>0; "Agree a weekly fee first.")
	$gaps:=ds.CastCall.query("performance.bookingID = :1 and roleID = :2 and status = :3 and performance.status = :4"; $b.ID; $r.ID; "uncovered"; "scheduled")
	$before:=$gaps.length
	cs.Db.me.require($before>0; $r.name+" is already covered.")
	$p:=ds.Person.new()
	$p.code:=cs.Db.me.nextNumber("relief"; "R")
	$p.name:=$name
	$p.kind:=$r.department
	$p.skills:="relief, "+Lowercase($r.name)
	$p.active:=True
	cs.Db.me.save($p)
	$k:=ds.Contract.new()
	$k.number:=cs.Db.me.nextNumber("reliefContract"; "CR")
	$k.person:=$p
	$k.productionID:=$b.productionID
	$k.startsOn:=$b.startsOn
	$k.endsOn:=$b.endsOn
	$k.weeklyFee:=$weeklyFee
	$k.perDiem:=2600
	$k.status:="signed"
	cs.Db.me.save($k)
	$c:=ds.Casting.new()
	$c.role:=$r
	$c.person:=$p
	$c.priority:=1+$r.castings.length
	cs.Db.me.save($c)
	For each ($perf; $b.performances.query("status = :1"; "scheduled"))
		This.castPerformance($perf)
	End for each
	$gaps:=ds.CastCall.query("performance.bookingID = :1 and roleID = :2 and status = :3"; $b.ID; $r.ID; "uncovered")
	cs.Db.me.audit("Booking"; $b.ID; "relief engaged"; ""; ""; $name+" as "+$r.name)
	return {personID: $p.ID; name: $name; covered: $before-$gaps.length}
