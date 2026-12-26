// Find: combined criteria, facets, kept searches, history and export.
property main : cs.MainController
property all : Collection
property facet : Object

Class constructor($main : cs.MainController)
	This.main:=$main
	This.all:=[]
	Form.results:=[]
	Form.dd_qKind:={values: cs.SearchService.me.kinds(); index: 0}
	Form.dd_qStatus:={values: ["Any"; "pencilled"; "confirmed"; "played"; "settled"; "cancelled"; "scheduled"; "current"; "superseded"]; index: 0}
	This.clear()

Function clear()
	Form.q:={text: ""; from: !00-00-00!; to: !00-00-00!; minSeats: 0}
	Form.dd_qKind.index:=0
	Form.dd_qStatus.index:=0
	This.facet:=Null

Function criteria() : Object
	return {kind: Form.dd_qKind.values[Form.dd_qKind.index]; text: Form.q.text; status: Form.dd_qStatus.index=0 ? "" : Form.dd_qStatus.values[Form.dd_qStatus.index]; from: Form.q.from; to: Form.q.to; minSeats: Form.q.minSeats}

Function load()
	Form.saved:=This.main.prefs.current.savedSearches
	Form.recent:=This.main.prefs.current.recent
	This.all:=cs.SearchService.me.run(This.criteria())
	This.show()

Function show()
	var $facets : Collection
	Form.results:=This.facet=Null ? This.all : This.all.query(This.facet.key+" = :1"; This.facet.label)
	$facets:=cs.SearchService.me.facets(This.all; "kind").map(Formula({key: "kind"; label: $1.value.label; count: $1.value.count}))
	$facets:=$facets.concat(cs.SearchService.me.facets(This.all; "status").map(Formula({key: "status"; label: $1.value.label; count: $1.value.count})))
	Form.resTitle:=cs.Fmt.me.plural(Form.results.length; "record"; "records")+((This.facet=Null) ? "" : (", only "+This.facet.label+" (of "+String(This.all.length)+")"))
	Form.facetPic:=This.main.scenic.picture(This.main.scenic.chips($facets; This.facet; 332; 134))

Function quick($text : Text)
	If ($text="")
		return 
	End if
	This.clear()
	Form.q.text:=$text
	This.main.prefs.remember("history"; {label: $text}; 10)
	This.main.go(8)

Function handle($n : Text; $e : Object)
	var $id : Text
	var $parts : Collection
	Case of
		: ($n="btn_find") || ($n="in_q@") || ($n="dd_q@")
			This.facet:=Null
			This.load()
		: ($n="btn_clear")
			This.clear()
			This.load()
		: ($n="pic_facets") && ($e.code=On Clicked)
			$id:=SVG Find element ID by coordinates(*; "pic_facets"; MouseX; MouseY)
			If ($id="fc-@")
				$parts:=Split string($id; "-")
				This.narrow($parts[1]; $parts[2])
			End if
		: ($n="btn_save")
			This.keep()
		: ($n="btn_csv")
			This.export()
		: ($n="btn_open") || (($n="lb_res") && ($e.code=On Double Clicked))
			This.open(Form.results_item)
		: ($n="lb_saved") && ($e.code=On Double Clicked) && (Form.saved_item#Null)
			This.recall(Form.saved_item)
		: ($n="lb_recent") && ($e.code=On Double Clicked) && (Form.recent_item#Null)
			This.open(Form.recent_item)
	End case

Function narrow($key : Text; $label : Text)
	This.facet:=((This.facet#Null) && (This.facet.label=$label)) ? Null : {key: $key; label: $label}
	This.show()

Function keepSpec() : Object
	var $c : Object:=This.criteria()
	return {title: "Keep this search"; intro: "Kept searches belong to you and are stored with your preferences, not with the tour's records."; ok: "Keep"; criteria: $c; prefs: This.main.prefs; fields: [{key: "name"; label: "Name"; kind: "text"; value: $c.text}]; action: Formula($1.prefs.keepSearch($2.name; $1.criteria))}

Function keep()
	var $r : Object
	$r:=This.main.ask(This.keepSpec())
	If ($r#Null)
		This.main.done($r; "Search kept.")
	End if

Function recall($o : Object)
	This.clear()
	Form.q:={text: String($o.criteria.text); from: This.asDate($o.criteria.from); to: This.asDate($o.criteria.to); minSeats: Num($o.criteria.minSeats)}
	Form.dd_qKind.index:=cs.Fmt.me.most(0; Form.dd_qKind.values.indexOf(String($o.criteria.kind)))
	Form.dd_qStatus.index:=cs.Fmt.me.most(0; Form.dd_qStatus.values.indexOf(String($o.criteria.status)))
	This.load()

Function asDate($v : Variant) : Date
	Case of
		: (Value type($v)=Is date)
			return $v
		: ((Value type($v)=Is text) && (Length($v)>=10))
			return cs.Fmt.me.fromIso($v)
	End case
	return !00-00-00!

Function export() : 4D.File
	var $file : 4D.File
	$file:=This.main.exports().file("search-results.csv")
	$file.parent.create()
	$file.setText(cs.SearchService.me.csv(Form.results))
	This.main.say("Saved "+cs.Fmt.me.plural(Form.results.length; "row"; "rows")+" to "+$file.fullName+"."; False)
	If (Not(This.main.evidence))
		SHOW ON DISK($file.platformPath)
	End if
	return $file

// Every kind of record has a place where it makes sense
Function open($o : Object)
	var $m : cs.MainController:=This.main
	var $v : cs.VenueEntity
	var $k : 4D.Entity
	If ($o=Null)
		$m.say("Choose a record first."; True)
		return 
	End if
	$m.prefs.remember("recent"; {label: $o.kind+": "+$o.title; kind: $o.kind; ID: $o.ID; bookingID: $o.bookingID; title: $o.title}; 12)
	If (Num($o.bookingID)>0)
		$m.select($o.bookingID)
	End if
	Case of
		: ($o.kind="Booking")
			$m.go(1)
		: ($o.kind="Performance")
			$k:=ds.Performance.get($o.ID)
			If ($k#Null)
				$m.day:=$k.onDate
			End if
			$m.go(1)
		: ($o.kind="Document")
			$m.pages[6].open($o.ID)
			$m.go(7)
		: ($o.kind="Venue")
			$m.pages[4].ticked:=[$o.ID]
			$m.go(5)
		: ($o.kind="Person")
			$m.pages[2].personID:=$o.ID
			$k:=ds.Contract.query("personID = :1 order by startsOn desc"; $o.ID).first()
			If (($k#Null) && ($k.productionID#$m.booking.productionID))
				var $b : cs.BookingEntity
				$b:=ds.Booking.query("productionID = :1 and status in :2 and startsOn <= :3 order by startsOn desc"; $k.productionID; cs.BookingService.me.live(); cs.Fmt.me.today()).first()
				If ($b#Null)
					$m.select($b.ID)
				End if
			End if
			$m.go(3)
		: ($o.kind="Equipment")
			$m.go(4)
	End case
