// Company: the availability matrix, one person's calls, absences and reliefs.
property main : cs.MainController
property from : Date
property personID : Integer

Class constructor($main : cs.MainController)
	This.main:=$main
	This.from:=!00-00-00!
	This.personID:=0
	Form.calls:=[]
	Form.absences:=[]
	Form.pp:={name: ""; info: ""}

Function load()
	var $b : cs.BookingEntity:=This.main.booking
	var $s : cs.Scenic:=This.main.scenic
	var $rows : Collection
	If ($b=Null)
		return 
	End if
	If ((This.from=!00-00-00!) || ($b.startsOn<This.from) || ($b.startsOn>=(This.from+28)))
		This.from:=cs.Fmt.me.monday($b.startsOn)
	End if
	$rows:=cs.CompanyService.me.matrix($b.productionID; This.from; 28)
	If ($rows.query("personID = :1"; This.personID).length=0)
		This.personID:=$rows.length=0 ? 0 : $rows[0].personID
	End if
	Form.mxTitle:=$b.production.title+", "+cs.Fmt.me.range(This.from; This.from+27)+" (click a name)"
	Form.matrixPic:=$s.picture($s.matrix($rows; This.from; 28; This.personID; 900; cs.Fmt.me.least(36; Int(464/cs.Fmt.me.most(1; $rows.length)))))
	Form.mxKey:="Green: called, with the number of shows when there are two · accent: covering for somebody · red: away · outline: free · grey: not under contract"
	This.person()

Function person()
	var $p; $c; $a : 4D.Entity
	var $f : cs.Fmt:=cs.Fmt.me
	var $k : 4D.Entity
	var $c2 : Object:=This.main.theme.c
	$p:=ds.Person.get(This.personID)
	Form.calls:=[]
	Form.absences:=[]
	If ($p=Null)
		return 
	End if
	$k:=$p.contracts.orderBy("startsOn desc").first()
	Form.pp:={name: $p.name; info: $p.skills+", "+$p.homeTown+(($p.licence#"") ? (", "+$p.licence) : "")+"\n"+$p.phone+" · "+$p.email+"\n"+($k=Null ? "" : ("Contract "+$k.number+", "+$f.range($k.startsOn; $k.endsOn)+", "+$f.pounds($k.weeklyFee)+" a week"))}
	For each ($c; ds.CastCall.query("personID = :1 and performance.onDate >= :2 and performance.status = :3 order by performance.onDate, performance.startMin"; $p.ID; $f.today(); "scheduled").slice(0; 24))
		Form.calls.push({when: $f.dow($c.performance.onDate)+" "+$c.performance.startText; role: $c.role.name+", "+$c.performance.booking.venue.city; meta: {stroke: $c.status="covering" ? $c2.accent : $c2.text}})
	End for each
	For each ($a; $p.absences.orderBy("fromOn desc"))
		Form.absences.push({ID: $a.ID; dates: $f.range($a.fromOn; $a.toOn); reason: $a.reason; status: $a.status})
	End for each

Function handle($n : Text; $e : Object)
	var $id : Text
	var $r : Object
	Case of
		: ($n="pic_matrix") && ($e.code=On Clicked)
			$id:=SVG Find element ID by coordinates(*; "pic_matrix"; MouseX; MouseY)
			If ($id="p-@")
				This.personID:=Num(Substring($id; 3))
				This.load()
			End if
		: ($n="btn_mxPrev") || ($n="btn_mxNext")
			This.shift($n="btn_mxPrev" ? -1 : 1)
		: ($n="btn_perNew")
			This.main.edit("person"; 0)
		: ($n="btn_perEdit")
			If (This.personID#0)
				This.main.edit("person"; This.personID)
			End if
		: ($n="btn_absence")
			$r:=This.main.ask(This.absenceSpec())
			If ($r#Null)
				This.main.done($r; This.absenceText($r))
			End if
		: ($n="btn_withdraw")
			This.main.done(cs.CompanyService.me.withdrawAbsence(Form.absences_item=Null ? 0 : Form.absences_item.ID); "The absence is withdrawn and the original cast is back.")
		: ($n="btn_relief")
			This.relief()
	End case

// Moves the window to the next or previous booking of the production
Function shift($by : Integer)
	var $b; $o : cs.BookingEntity
	$b:=This.main.booking
	If ($b=Null)
		return 
	End if
	If ($by>0)
		$o:=ds.Booking.query("productionID = :1 and status in :2 and startsOn > :3 order by startsOn"; $b.productionID; cs.BookingService.me.live(); $b.startsOn).first()
	Else
		$o:=ds.Booking.query("productionID = :1 and status in :2 and startsOn < :3 order by startsOn desc"; $b.productionID; cs.BookingService.me.live(); $b.startsOn).first()
	End if
	If ($o#Null)
		This.main.select($o.ID)
		This.from:=cs.Fmt.me.monday($o.startsOn)
		This.main.refresh()
	End if

Function absenceText($r : Object) : Text
	If (Not($r.success))
		return ""
	End if
	return "Absence recorded: "+cs.Fmt.me.plural($r.changes; "call"; "calls")+" recast"+($r.gaps>0 ? (", "+cs.Fmt.me.plural($r.gaps; "gap"; "gaps")+" left without cover.") : ", every part is covered.")

Function absenceSpec() : Object
	var $p : 4D.Entity:=ds.Person.get(This.personID)
	var $from : Date:=cs.Fmt.me.today()+1
	return {title: "Absence of "+$p.name; intro: "The cast is rearranged at once: a free understudy first, then a chain where one colleague moves up."; ok: "Record absence"; id: $p.ID; \
		fields: [{key: "from"; label: "First day away"; kind: "date"; value: $from}; {key: "to"; label: "Last day away"; kind: "date"; value: $from+2}; {key: "reason"; label: "Reason"; kind: "text"; value: ""}]; \
		preview: Formula(cs.CompanyService.me.planText($1.id; $2.from; $2.to)); action: Formula(cs.CompanyService.me.recordAbsence($1.id; $2.from; $2.to; $2.reason))}

Function reliefSpec() : Object
	var $b : cs.BookingEntity:=This.main.booking
	var $calls : 4D.EntitySelection
	var $roles : Collection
	$calls:=ds.CastCall.query("performance.bookingID = :1 and status = :2"; $b.ID; "uncovered")
	If ($calls.length=0)
		return Null
	End if
	$roles:=ds.Role.query("ID in :1"; $calls.toCollection("roleID").extract("roleID").distinct()).toCollection("ID,name")
	return {title: "Engage a relief"; intro: "A short contract for these dates only. The new colleague takes every uncovered call of the part."; ok: "Engage"; id: $b.ID; \
		fields: [{key: "roleID"; label: "Part or post"; kind: "choice"; values: $roles.extract("name"); ids: $roles.extract("ID"); value: 0}; {key: "name"; label: "Name"; kind: "text"; value: ""}; {key: "fee"; label: "Weekly fee, £"; kind: "number"; value: 620}]; \
		action: Formula(cs.CompanyService.me.engageRelief($1.id; $2.roleID; $2.name; Round($2.fee*100; 0)))}

Function relief()
	var $spec; $r : Object
	$spec:=This.reliefSpec()
	If ($spec=Null)
		This.main.say("Every part is covered for "+This.main.booking.venue.city+"."; False)
		return 
	End if
	$r:=This.main.ask($spec)
	If ($r#Null)
		This.main.done($r; $r.success ? ($r.name+" takes "+cs.Fmt.me.plural($r.covered; "call"; "calls")+".") : "")
	End if
