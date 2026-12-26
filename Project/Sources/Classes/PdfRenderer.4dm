// Lays a document snapshot out on A4 with the Doc_* print forms and writes a PDF.
// Block kinds: cover, h, kv, p, kpi, chart, head, row, total, sign, break.
property bodyHeight : Integer

Class constructor()
	This.bodyHeight:=660

// Column plan of a table layout. The same numbers are used by Scripts/build_print_forms.py.
Function layout($name : Text) : Collection
	Case of
		: ($name="show")
			return [{x: 0; w: 120; right: False}; {x: 120; w: 50; right: False}; {x: 170; w: 120; right: False}; {x: 290; w: 60; right: True}; {x: 350; w: 60; right: True}; {x: 410; w: 110; right: True}]
		: ($name="money")
			return [{x: 0; w: 390; right: False}; {x: 390; w: 130; right: True}]
		: ($name="pack")
			return [{x: 0; w: 72; right: False}; {x: 72; w: 215; right: False}; {x: 287; w: 60; right: True}; {x: 347; w: 60; right: True}; {x: 407; w: 80; right: True}; {x: 494; w: 26; right: False}]
		: ($name="route")
			return [{x: 0; w: 118; right: False}; {x: 118; w: 170; right: False}; {x: 288; w: 95; right: False}; {x: 383; w: 45; right: True}; {x: 428; w: 42; right: True}; {x: 470; w: 50; right: True}]
	End case
	return [{x: 0; w: 60; right: False}; {x: 60; w: 175; right: False}; {x: 235; w: 165; right: False}; {x: 400; w: 120; right: False}]

Function height($b : Object) : Integer
	Case of
		: ($b.t="cover")
			return 640
		: ($b.t="h")
			return 30
		: ($b.t="p")
			return 34
		: ($b.t="kpi")
			return 62
		: ($b.t="chart")
			return $b.h
		: ($b.t="sign")
			return 68
		: ($b.t="head")
			return 21
		: ($b.t="break")
			return 0
	End case
	return 18

Function formName($b : Object) : Text
	var $map : Object:={cover: "Doc_Cover"; h: "Doc_H"; kv: "Doc_KV"; p: "Doc_Text"; kpi: "Doc_KPI"; sign: "Doc_Sign"}
	Case of
		: ($b.t="head")
			return "Doc_Head_"+$b.layout
		: ($b.t="row")
			return "Doc_Row_"+$b.layout
		: ($b.t="total")
			return "Doc_Total_"+$b.layout
	End case
	If ($b.t="chart")
		return "Doc_Chart_"+String($b.h)
	End if
	return $map[$b.t]

Function formData($b : Object) : Object
	var $d : Object:={}
	var $i : Integer
	var $scenic : cs.Scenic
	Case of
		: (($b.t="row") || ($b.t="head") || ($b.t="total"))
			For ($i; 0; $b.c.length-1)
				$d["c"+String($i)]:=String($b.c[$i])
			End for
		: ($b.t="kpi")
			For ($i; 0; 3)
				$d["l"+String($i)]:=$b.items[$i].label
				$d["v"+String($i)]:=$b.items[$i].value
			End for
		: (($b.t="chart") || ($b.t="cover"))
			$d:=OB Copy($b)
			$scenic:=cs.Scenic.new({})
			$d.pic:=$scenic.picture($b.svg)
		Else
			$d:=OB Copy($b)
	End case
	return $d

// Splits blocks into pages. A heading stays with what follows it; a table repeats its column titles.
Function paginate($blocks : Collection) : Collection
	var $pages : Collection:=[]
	var $page : Collection:=[]
	var $used; $h; $need; $i : Integer
	var $b; $head : Object
	For ($i; 0; $blocks.length-1)
		$b:=$blocks[$i]
		$h:=This.height($b)
		$need:=$h
		If (($b.t="h") && ($i<($blocks.length-1)))
			$need:=$h+This.height($blocks[$i+1])+18
		End if
		If ((($used+$need)>This.bodyHeight) || ($b.t="break")) && ($page.length>0)
			$pages.push($page)
			$page:=[]
			$used:=0
			If ((($b.t="row") || ($b.t="total")) && ($head#Null))
				$page.push($head)
				$used:=This.height($head)
			End if
		End if
		If ($b.t="head")
			$head:=$b
		End if
		If ($b.t="h")
			$head:=Null
		End if
		If ($b.t#"break")
			$page.push($b)
			$used+=$h
		End if
	End for
	If ($page.length>0)
		$pages.push($page)
	End if
	return $pages

Function render($doc : 4D.Entity; $file : 4D.File) : Object
	var $pages; $page : Collection
	var $b; $snap; $head; $foot : Object
	var $n; $used; $printed : Integer
	var $f : cs.Fmt:=cs.Fmt.me
	$snap:=$doc.snapshot
	$file.parent.create()
	If ($file.exists)
		$file.delete()
	End if
	SET PRINT OPTION(Paper option; "A4")
	SET PRINT OPTION(Destination option; 3; $file.platformPath)
	OPEN PRINTING JOB
	If (OK=0)
		return {success: False; message: "Printing could not be started."}
	End if
	$pages:=This.paginate($snap.blocks)
	$head:={title: $snap.title; subtitle: $snap.subtitle; number: $doc.number+" · version "+String($doc.version); issued: "Issued "+$f.day($doc.issuedOn)}
	For ($n; 0; $pages.length-1)
		$page:=$pages[$n]
		$printed:=Print form("Doc_Header"; $head; Form detail)
		$used:=0
		For each ($b; $page)
			$printed:=Print form(This.formName($b); This.formData($b); Form detail)
			$used+=This.height($b)
		End for each
		If ($used<This.bodyHeight)
			$printed:=Print form("Doc_Spacer"; {}; 0; This.bodyHeight-$used)
		End if
		$foot:={left: "Lantern Lane Theatre Company · demonstration data, all names and figures are invented"; right: "Page "+String($n+1)+" of "+String($pages.length)}
		$printed:=Print form("Doc_Footer"; $foot; Form detail)
		If ($n<($pages.length-1))
			PAGE BREAK(>)
		End if
	End for
	CLOSE PRINTING JOB
	return {success: $file.exists; pages: $pages.length; path: $file.path; message: $file.exists ? ("Saved "+$file.fullName+", "+$f.plural($pages.length; "page"; "pages")) : "The PDF was not written."}
