// The register: productions, venues, people and stock. One way to open, save, retire and delete all
// four; what differs per kind lives in ProductionRecord, VenueRecord, PersonRecord and StockRecord.
// A draft is a plain object with the record and its related rows. Money in a draft is in pounds.
shared singleton Class constructor()

Function kinds() : Collection
	return ["production"; "venue"; "person"; "stock"]

Function of($kind : Text) : Object
	Case of
		: ($kind="production")
			return cs.ProductionRecord.me
		: ($kind="venue")
			return cs.VenueRecord.me
		: ($kind="person")
			return cs.PersonRecord.me
		: ($kind="stock")
			return cs.StockRecord.me
	End case
	cs.Db.me.fail("Unknown kind of record: "+$kind)

// ------------------------------------------------------------- open
// A draft to edit. ID 0 gives an empty one.
Function open($kind : Text; $id : Integer) : Object
	var $h : Object:=This.of($kind)
	var $e : 4D.Entity
	var $d : Object
	If ($id#0)
		$e:=$h.entity($id)
	End if
	$d:=$e=Null ? $h.blank() : $h.draft($e)
	$d.kind:=$kind
	$d.ID:=$e=Null ? 0 : $e.ID
	$d.version:=$e=Null ? "" : This.version($kind; $e.ID)
	$d.retired:=($e#Null) && $h.isRetired($e)
	$d.consent:=""
	return $d

// Fingerprint of the record and everything edited with it: any save elsewhere, any added or
// removed row gives another text.
Function version($kind : Text; $id : Integer) : Text
	var $sel : 4D.EntitySelection
	var $e : 4D.Entity
	var $parts : Collection:=[]
	For each ($sel; This.of($kind).rows($id))
		For each ($e; $sel.orderBy("ID"))
			$parts.push(String($e.ID)+"."+String($e.getStamp()))
		End for each
		$parts.push("/")
	End for each
	return $parts.join(" ")

// ------------------------------------------------------------- save
// {success; id; label; created; changed; effects} or {success: False; message} with
// conflict: True when somebody else saved first, or consent: True and the effects on confirmed
// bookings. To go ahead, put the same effects, joined by line ends, in the draft's consent.
Function save($d : Object) : Object
	return This._run(This._save; $d)

Function _run($work : 4D.Function; $d : Object) : Object
	var $r : Object
	var $flags : Object:={}
	var $key : Text
	$r:=cs.Db.me.atomic(This; $work; [$d; $flags])
	If (Not($r.success))
		For each ($key; $flags)
			$r[$key]:=$flags[$key]
		End for each
	End if
	return $r

Function _current($d : Object; $flags : Object) : 4D.Entity
	var $h : Object:=This.of($d.kind)
	var $e : 4D.Entity
	$e:=$h.entity($d.ID)
	If ($e=Null)
		$flags.conflict:=True
		cs.Db.me.fail("This record has been deleted since you opened it.")
	End if
	If (This.version($d.kind; $d.ID)#$d.version)
		$flags.conflict:=True
		cs.Db.me.fail("Somebody else changed this record since you opened it. Nothing was saved. Open the current version and make your change there.")
	End if
	return $e

Function _save($d : Object; $flags : Object) : Object
	var $h : Object:=This.of($d.kind)
	var $e : 4D.Entity
	var $isNew : Boolean:=($d.ID=0)
	var $problems; $scope; $before; $effects : Collection
	var $r : Object
	If (Not($isNew))
		$e:=This._current($d; $flags)
	End if
	$h.tidy($d)
	$problems:=$h.problems($d; $e)
	cs.Db.me.require($problems.length=0; $problems.join("\n"))
	$scope:=$isNew ? [] : $h.scope($d; $e)
	$before:=cs.ImpactService.me.picture($scope)
	$r:=$h.write($d; $e)
	$effects:=cs.ImpactService.me.compare($before; cs.ImpactService.me.picture($scope)).concat($r.notes)
	If (($effects.length>0) && ($effects.join("\n")#String($d.consent)))
		$flags.consent:=True
		$flags.effects:=$effects
		cs.Db.me.fail("This changes confirmed bookings. Read what happens to them, then save again.")
	End if
	If ($r.changed.length>0)
		cs.Db.me.audit($h.table(); $r.id; $isNew ? "created" : "edited"; ""; ""; $r.label+($isNew ? "" : (": "+$r.changed.distinct().join(", "))))
	End if
	return {id: $r.id; label: $r.label; created: $isNew; changed: $r.changed; effects: $effects}

// ------------------------------------------------------------- retire, restore, delete
Function retire($d : Object) : Object
	return This._run(This._retire; $d)

Function _retire($d : Object; $flags : Object) : Object
	var $h : Object:=This.of($d.kind)
	var $e : 4D.Entity:=This._current($d; $flags)
	var $why : Collection
	cs.Db.me.require(Not($h.isRetired($e)); $h.label($e)+" is already retired.")
	$why:=$h.busy($e)
	cs.Db.me.require($why.length=0; $h.label($e)+" cannot be retired yet: "+cs.Fmt.me.list($why)+".")
	$h.setRetired($e; True)
	cs.Db.me.save($e)
	cs.Db.me.audit($h.table(); $e.ID; "retired"; "in use"; "retired"; $h.label($e))
	return {id: $e.ID; label: $h.label($e)}

Function restore($d : Object) : Object
	return This._run(This._restore; $d)

Function _restore($d : Object; $flags : Object) : Object
	var $h : Object:=This.of($d.kind)
	var $e : 4D.Entity:=This._current($d; $flags)
	cs.Db.me.require($h.isRetired($e); $h.label($e)+" is not retired.")
	$h.setRetired($e; False)
	cs.Db.me.save($e)
	cs.Db.me.audit($h.table(); $e.ID; "brought back"; "retired"; "in use"; $h.label($e))
	return {id: $e.ID; label: $h.label($e)}

// Only a record nothing refers to can go. Otherwise the answer says what holds it, and whether
// it could be retired instead.
Function remove($d : Object) : Object
	return This._run(This._remove; $d)

Function _remove($d : Object; $flags : Object) : Object
	var $h : Object:=This.of($d.kind)
	var $e : 4D.Entity:=This._current($d; $flags)
	var $uses : Collection
	var $label; $advice : Text
	var $id : Integer:=$e.ID
	$label:=$h.label($e)
	$uses:=$h.uses($e)
	If ($uses.length>0)
		$flags.inUse:=True
		$flags.canRetire:=(Not($h.isRetired($e)) && ($h.busy($e).length=0))
		$advice:=$flags.canRetire ? " Retire it instead: it stays in the records and is no longer offered." : ""
		cs.Db.me.fail($label+" cannot be deleted: "+cs.Fmt.me.list($uses)+"."+$advice)
	End if
	$h.erase($e)
	cs.Db.me.audit($h.table(); $id; "deleted"; ""; "deleted"; $label)
	return {id: $id; label: $label}

// ------------------------------------------------------------- helpers for the four kinds
// Codes are printed on papers, so they are given once and never change
Function codeProblem($table : Text; $d : Object; $e : 4D.Entity) : Text
	Case of
		: ($e#Null)
			return Compare strings($d.code; $e.code; sk char codes)=0 ? "" : "The code "+$e.code+" is on issued papers and cannot be changed."
		: ($d.code="")
			return "Give the record a code, or a name to make one from."
		: (Not(Match regex("[A-Z0-9][A-Z0-9-]{1,11}"; $d.code; 1)))
			return "The code needs 2 to 12 capital letters, digits or dashes."
		: (ds[$table].query("code = :1"; $d.code).length>0)
			return "The code "+$d.code+" is already taken."
	End case
	return ""

// The first free code: P28, SC-12, or the start of a name with a number when it is taken
Function freeCode($table : Text; $stem : Text; $format : Text) : Text
	var $n : Integer
	var $code : Text
	$n:=ds[$table].query("code = :1"; $stem+"@").length
	Repeat
		$n+=1
		$code:=$stem+String($n; $format)
	Until (ds[$table].query("code = :1"; $code).length=0)
	return $code

Function between($out : Collection; $value : Real; $min : Real; $max : Real; $what : Text)
	If (($value<$min) || ($value>$max))
		$out.push($what+" must be between "+String($min)+" and "+String($max)+".")
	End if

// The next number of a series that no existing record carries
Function freeNumber($table : Text; $series : Text; $prefix : Text) : Text
	var $n : Text
	Repeat
		$n:=cs.Db.me.nextNumber($series; $prefix)
	Until (ds[$table].query("number = :1"; $n).length=0)
	return $n
