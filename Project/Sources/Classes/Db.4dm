// Persistence helpers: atomic units of work, checked saves, numbering and audit.
shared singleton Class constructor()

// Runs $work (a function of $owner) inside a transaction. Any thrown error or refused save
// rolls everything back; the caller gets {success; message; ...}.
Function atomic($owner : Object; $work : 4D.Function; $args : Collection) : Object
	var $r : Object
	ds.startTransaction()
	Try
		$r:=$work.apply($owner; $args)
		$r.success:=True
		ds.validateTransaction()
	Catch
		$r:={success: False; message: Last errors[0].message; expected: Last errors[0].errCode=1001; trace: Last errors.map(Formula(String($1.value.errCode)+" "+String($1.value.message))).join(" / ")+" @ "+Call chain.slice(0; 4).map(Formula(String($1.value.name)+":"+String($1.value.line))).join(" < ")}
		ds.cancelTransaction()
	End try
	return $r

Function fail($message : Text)
	throw({errCode: 1001; message: $message})

Function require($condition : Boolean; $message : Text)
	If (Not($condition))
		This.fail($message)
	End if

Function save($e : 4D.Entity)
	var $status : Object
	$status:=$e.save()
	If (Not($status.success))
		This.fail("Someone else changed this record ("+$e.getDataClass().getInfo().name+"). Refresh and try again. "+String($status.statusText))
	End if

// Writes a value only when it differs, and notes the field name. Text is compared exactly.
Function assign($e : 4D.Entity; $name : Text; $value : Variant; $changed : Collection)
	var $same : Boolean
	If (Value type($value)=Is text)
		$same:=(Compare strings(String($e[$name]); $value; sk char codes)=0)
	Else
		$same:=($e[$name]=$value)
	End if
	If (Not($same) || $e.isNew())
		$e[$name]:=$value
	End if
	If (Not($same))
		$changed.push($name)
	End if

Function drop($sel : 4D.EntitySelection)
	var $left : 4D.EntitySelection
	$left:=$sel.drop()
	This.require($left.length=0; "Some related records could not be removed.")

Function nextNumber($name : Text; $prefix : Text) : Text
	var $c : 4D.Entity
	$c:=ds.Counter.query("name = :1"; $name).first()
	If ($c=Null)
		$c:=ds.Counter.new()
		$c.name:=$name
		$c.current:=0
	End if
	$c.current:=$c.current+1
	This.save($c)
	return $prefix+"-"+String($c.current; "0000")

Function audit($entity : Text; $id : Integer; $action : Text; $from : Text; $to : Text; $detail : Text)
	var $a : 4D.Entity
	$a:=ds.AuditEntry.new()
	$a.atTime:=cs.Fmt.me.iso(cs.Fmt.me.today())+" "+String(Current time; HH MM SS)
	$a.entity:=$entity
	$a.entityID:=$id
	$a.action:=$action
	$a.fromState:=$from
	$a.toState:=$to
	$a.detail:=Substring($detail; 1; 250)
	This.save($a)
