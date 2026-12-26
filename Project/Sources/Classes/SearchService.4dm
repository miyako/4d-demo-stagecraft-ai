// Global search over persisted records, with combined criteria and facets.
// Criteria: {kind; text; status; from; to; minSeats}
shared singleton Class constructor()

Function kinds() : Collection
	return ["Everything"; "Bookings"; "Productions"; "Venues"; "People"; "Performances"; "Equipment"; "Documents"]

Function run($c : Object) : Collection
	var $out : Collection:=[]
	var $kind; $like : Text
	var $e : 4D.Entity
	var $sel : 4D.EntitySelection
	var $f : cs.Fmt:=cs.Fmt.me
	var $status : Text:=String($c.status)
	var $dated; $register : Boolean
	var $all : Boolean
	// records without a life cycle answer only to "any state" and "retired"
	$register:=($status="") || ($status="retired")
	$dated:=($c.from#!00-00-00!) || ($c.to#!00-00-00!)
	$kind:=$c.kind="" ? "Everything" : $c.kind
	$all:=($kind="Everything")
	$like:="@"+Replace string(String($c.text); "@"; "")+"@"
	If ($all || ($kind="Bookings"))
		$sel:=ds.Booking.query("number = :1 or venue.name = :1 or venue.city = :1 or production.title = :1 or notes = :1"; $like)
		If ($c.from#!00-00-00!)
			$sel:=$sel.query("endsOn >= :1"; $c.from)
		End if
		If ($c.to#!00-00-00!)
			$sel:=$sel.query("startsOn <= :1"; $c.to)
		End if
		If (Num($c.minSeats)>0)
			$sel:=$sel.query("venue.capacity >= :1"; $c.minSeats)
		End if
		If ($status#"")
			$sel:=$sel.query("status = :1"; $status)
		End if
		For each ($e; $sel.orderBy("startsOn"))
			$out.push({kind: "Booking"; ID: $e.ID; bookingID: $e.ID; ref: $e.number; title: $e.venue.place; detail: $e.production.title+" · "+$e.dealText; status: $e.status; date: $f.iso($e.startsOn)})
		End for each
	End if
	If (($all || ($kind="Productions")) && Not($dated) && $register && (Num($c.minSeats)=0))
		For each ($e; This.register(ds.Production.query("title = :1 or code = :1 or author = :1 or strapline = :1 or roles.name = :1"; $like); $status).orderBy("title"))
			$out.push({kind: "Production"; ID: $e.ID; bookingID: 0; ref: $e.code; title: $e.title; detail: $e.author+" · "+$f.range($e.openedOn; $e.closesOn); status: $e.retired ? "retired" : ""; date: ""})
		End for each
	End if
	If (($all || ($kind="Venues")) && Not($dated) && $register)
		$sel:=ds.Venue.query("(name = :1 or city = :1 or loading = :1 or notes = :1) and code # :2 and capacity >= :3"; $like; "BASE"; Num($c.minSeats))
		For each ($e; This.register($sel; $status).orderBy("name"))
			$out.push({kind: "Venue"; ID: $e.ID; bookingID: 0; ref: $e.code; title: $e.place; detail: String($e.capacity)+" seats · stage "+$f.dec($e.stageW)+" × "+$f.dec($e.stageD)+" m · "+$e.loading; status: $e.retired ? "retired" : ""; date: ""})
		End for each
	End if
	If (($all || ($kind="People")) && Not($dated) && $register && (Num($c.minSeats)=0))
		For each ($e; ds.Person.query("name = :1 or skills = :1 or homeTown = :1 or castings.role.name = :1"; $like).query($status="retired" ? "active = false" : "ID > 0").orderBy("name"))
			$out.push({kind: "Person"; ID: $e.ID; bookingID: 0; ref: $e.code; title: $e.name; detail: $e.kind+" · "+$e.skills+" · "+$e.homeTown; status: $e.active ? "active" : "retired"; date: ""})
		End for each
	End if
	If (($kind="Performances") || ($all && ($c.text#"") && $dated))
		$sel:=ds.Performance.query("kind = :1 or booking.venue.name = :1 or booking.venue.city = :1 or booking.production.title = :1"; $like)
		If ($c.from#!00-00-00!)
			$sel:=$sel.query("onDate >= :1"; $c.from)
		End if
		If ($c.to#!00-00-00!)
			$sel:=$sel.query("onDate <= :1"; $c.to)
		End if
		If ($status#"")
			$sel:=$sel.query("status = :1"; $status)
		End if
		For each ($e; $sel.orderBy("onDate, startMin"))
			$out.push({kind: "Performance"; ID: $e.ID; bookingID: $e.bookingID; ref: $e.booking.number; title: $e.kind+", "+$e.startText+", "+$e.booking.venue.city; detail: $e.booking.production.title+(($e.gross>0) ? (" · "+String($e.ticketsSold)+" sold · "+$f.pounds($e.gross)) : ""); status: $e.status; date: $f.iso($e.onDate)})
		End for each
	End if
	If (($all || ($kind="Equipment")) && Not($dated) && $register && (Num($c.minSeats)=0))
		For each ($e; This.register(ds.Asset.query("name = :1 or code = :1 or category = :1"; $like); $status).orderBy("name"))
			$out.push({kind: "Equipment"; ID: $e.ID; bookingID: 0; ref: $e.code; title: $e.name; detail: $e.category+" · "+String($e.qtyOwned)+" owned, "+String($e.qtyRepair)+" in repair · "+$f.dec($e.weightKg)+" kg each"; status: $e.retired ? "retired" : ($e.qtyRepair>0 ? "repair" : ""); date: ""})
		End for each
	End if
	If ($all || ($kind="Documents"))
		$sel:=ds.IssuedDocument.query("number = :1 or title = :1 or kind = :1"; $like)
		If ($c.from#!00-00-00!)
			$sel:=$sel.query("issuedOn >= :1"; $c.from)
		End if
		If ($c.to#!00-00-00!)
			$sel:=$sel.query("issuedOn <= :1"; $c.to)
		End if
		If ($status#"")
			$sel:=$sel.query("status = :1"; $status)
		End if
		If (Num($c.minSeats)=0)
			For each ($e; $sel.orderBy("issuedOn desc"))
				$out.push({kind: "Document"; ID: $e.ID; bookingID: $f.ref($e.bookingID); ref: $e.number; title: $e.title; detail: $e.kind+" · version "+String($e.version); status: $e.status; date: $f.iso($e.issuedOn)})
			End for each
		End if
	End if
	return $out

// Everything, or only what has been retired
Function register($sel : 4D.EntitySelection; $status : Text) : 4D.EntitySelection
	return $status="retired" ? $sel.query("retired = true") : $sel

// [{label; count}] for the filter strip
Function facets($rows : Collection; $key : Text) : Collection
	var $out : Collection:=[]
	var $v : Text
	For each ($v; $rows.distinct($key))
		If ($v#"")
			$out.push({label: $v; count: $rows.query($key+" = :1"; $v).length})
		End if
	End for each
	return $out.orderBy("count desc")

Function csv($rows : Collection) : Text
	var $lines : Collection:=["Kind,Reference,Title,Detail,Status,Date"]
	var $r : Object
	For each ($r; $rows)
		$lines.push([$r.kind; $r.ref; $r.title; $r.detail; $r.status; $r.date].map(Formula("\""+Replace string($1.value; "\""; "\"\"")+"\"")).join(","))
	End for each
	return $lines.join("\r\n")+"\r\n"
