// Documents: what was issued, a faithful preview, PDF and reprint.
property main : cs.MainController
property documentID : Integer
property sheet : Integer

Class constructor($main : cs.MainController)
	This.main:=$main
	This.documentID:=0
	This.sheet:=0
	Form.docs:=[]
	Form.dd_docKind:={values: ["Tour book"; "Packing list"; "Daily call sheet"; "Venue settlement"]; index: 0}

Function load()
	var $d : 4D.Entity
	var $f : cs.Fmt:=cs.Fmt.me
	Form.docs:=[]
	For each ($d; ds.IssuedDocument.all().orderBy("issuedOn desc, ID desc"))
		Form.docs.push({ID: $d.ID; number: $d.number; kind: $d.kind; title: $d.booking=Null ? $d.production.title : ($d.booking.venue.city+", "+$d.production.title); version: $d.version; issued: $f.day($d.issuedOn); status: $d.status; meta: {stroke: $d.status="current" ? This.main.theme.c.text : This.main.theme.c.muted}})
	End for each
	If ((ds.IssuedDocument.get(This.documentID)=Null) && (Form.docs.length>0))
		This.documentID:=Form.docs[0].ID
		This.sheet:=0
	End if
	This.preview()

Function preview()
	var $d : cs.IssuedDocumentEntity:=ds.IssuedDocument.get(This.documentID)
	var $s : cs.Scenic:=This.main.scenic
	var $pages : Collection
	If ($d=Null)
		Form.docNote:="Nothing has been issued yet."
		return 
	End if
	$pages:=cs.PdfRenderer.new().paginate($d.snapshot.blocks)
	This.sheet:=cs.Fmt.me.most(0; cs.Fmt.me.least(This.sheet; $pages.length-1))
	Form.docNote:=$d.number+" v"+String($d.version)+", page "+String(This.sheet+1)+" of "+String($pages.length)
	Form.docPic:=$s.picture($s.preview({number: $d.number; version: $d.version; title: $d.snapshot.title; subtitle: $d.snapshot.subtitle}; $pages[This.sheet]; This.sheet+1; $pages.length; 608; 552))

Function open($documentID : Integer)
	This.documentID:=$documentID
	This.sheet:=0

Function handle($n : Text; $e : Object)
	var $d : cs.IssuedDocumentEntity
	Case of
		: ($n="lb_docs") && ($e.code=On Selection Change) && (Form.docs_item#Null)
			This.open(Form.docs_item.ID)
			This.preview()
		: ($n="btn_pgPrev") || ($n="btn_pgNext")
			This.sheet+=$n="btn_pgPrev" ? -1 : 1
			This.preview()
		: ($n="btn_docIssue")
			This.issue(Form.dd_docKind.values[Form.dd_docKind.index])
		: ($n="btn_docPdf") || (($n="lb_docs") && ($e.code=On Double Clicked))
			This.save()
		: ($n="btn_docCheck")
			$d:=ds.IssuedDocument.get(This.documentID)
			If ($d#Null)
				This.main.say(cs.DocumentService.me.verify($d) ? ($d.number+" is exactly as it was issued.") : ($d.number+" no longer matches its checksum."); Not(cs.DocumentService.me.verify($d)))
			End if
	End case

Function save() : Object
	var $r : Object
	$r:=ds.IssuedDocument.get(This.documentID)=Null ? {success: False; message: "Choose a document first."} : This.main.pdf(This.documentID)
	This.main.say($r.message; Not($r.success))
	return $r

Function issue($kind : Text) : Object
	var $r : Object
	var $b : cs.BookingEntity:=This.main.booking
	Case of
		: ($kind="Venue settlement")
			$r:=cs.SettlementService.me.issue($b.ID; "")
		: ($kind="Tour book")
			$r:=cs.DocumentService.me.issue($kind; $b.productionID; {})
		Else
			$r:=cs.DocumentService.me.issue($kind; $b.ID; {date: This.main.day})
	End case
	If ($r.success)
		This.open($r.documentID)
	End if
	This.main.done($r; $r.success ? ($r.existing ? "Nothing changed since it was issued: showing the existing document." : ($kind+" issued.")) : "")
	return $r
