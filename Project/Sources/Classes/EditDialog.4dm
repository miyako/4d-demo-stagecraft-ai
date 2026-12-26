// The record editor: title, messages, saving, retiring and deleting. What is on the page of each kind
// belongs to ProductionEditor, VenueEditor, PersonEditor and StockEditor; the rules belong to
// cs.RecordService. Nothing is stored before Save, and a refused save keeps everything that was typed.
property theme : cs.Theme
property scenic : cs.Scenic
property editor : Object
property s : cs.RecordService
property armed : Boolean
property dirty : Boolean  // something was typed and not saved
property leaving : Boolean

Class constructor()
	var $ui : Object
	This.s:=cs.RecordService.me
	$ui:=Storage.ui=Null ? {family: "velvet"; appearance: "system"; accent: "footlight"} : Storage.ui
	This.theme:=cs.Theme.new($ui.family; $ui.appearance; $ui.accent)
	This.scenic:=cs.Scenic.new(This.theme.c)
	This.theme.apply()
	OBJECT SET RGB COLORS(*; "note_err"; This.theme.rgb(This.theme.c.bad); Background color none)
	Case of
		: (Form.kind="production")
			This.editor:=cs.ProductionEditor.new(This)
		: (Form.kind="venue")
			This.editor:=cs.VenueEditor.new(This)
		: (Form.kind="person")
			This.editor:=cs.PersonEditor.new(This)
		Else
			This.editor:=cs.StockEditor.new(This)
	End case
	FORM GOTO PAGE(This.s.kinds().indexOf(Form.kind)+1)
	This.open(Form.id)

Function words() : Object
	var $o : Object:={production: "production"; venue: "venue"; person: "person"; stock: "item of stock"}
	return {one: $o[Form.kind]}

// Reads the record again from the data file
Function open($id : Integer)
	var $code : Text
	Form.d:=This.s.open(Form.kind; $id)
	Form.id:=Form.d.ID
	$code:=Form.kind="production" ? "in_pCode" : (Form.kind="venue" ? "in_vCode" : (Form.kind="person" ? "in_wCode" : "in_aCode"))
	OBJECT SET ENTERABLE(*; $code; Form.d.ID=0)
	This.editor.load()
	This.frame()
	This.touched()
	This.dirty:=False

Function frame()
	Form.title:=Form.d.ID=0 ? ("New "+This.words().one) : (Form.kind="production" ? Form.d.title : Form.d.name)
	Form.state:=Form.d.ID=0 ? "Not saved yet" : (Form.d.code+(Form.d.retired ? " · retired" : ""))
	OBJECT SET VISIBLE(*; "btn_delete"; Form.d.ID#0)
	OBJECT SET VISIBLE(*; "btn_retire"; Form.d.ID#0)
	OBJECT SET VISIBLE(*; "btn_reload"; False)
	OBJECT SET TITLE(*; "btn_retire"; Form.d.retired ? "Bring back" : "Retire")

// Something was typed: earlier answers and consent no longer hold
Function touched()
	Form.d.consent:=""
	This.dirty:=True
	This.calm()
	OBJECT SET TITLE(*; "btn_ok"; "Save")
	This.show(""; ""; This.editor.hint())

// Takes back a pending question
Function calm()
	This.armed:=False
	This.leaving:=False
	OBJECT SET TITLE(*; "btn_delete"; "Delete…")
	OBJECT SET TITLE(*; "btn_no"; "Close")

// Closing asks once when something would be lost. True when the window may go.
Function close() : Boolean
	If (Not(This.dirty) || This.leaving)
		return True
	End if
	This.calm()
	This.leaving:=True
	OBJECT SET TITLE(*; "btn_no"; "Discard")
	This.show("What you typed is not saved. Close again to discard it."; ""; "")
	return False

// One message at a time: what happens to bookings, what is wrong, or a hint
Function show($effects : Text; $error : Text; $hint : Text)
	Form.effects:=$effects
	Form.error:=$error
	Form.hint:=$hint

// ------------------------------------------------------------- actions
Function save() : Object
	var $r : Object
	This.calm()
	This.editor.gather()
	$r:=This.s.save(Form.d)
	Case of
		: ($r.success)
			Form.result:=$r
		: (Bool($r.consent))
			Form.d.consent:=$r.effects.join("\n")
			This.show("Confirmed bookings change. Save again to go ahead.\n"+This.shorten($r.effects); ""; "")
			OBJECT SET TITLE(*; "btn_ok"; "Save with these effects")
		Else
			This.refused($r)
	End case
	return $r

// The panel holds four bookings; the rest are counted
Function shorten($effects : Collection) : Text
	If ($effects.length<=4)
		return $effects.join("\n")
	End if
	return $effects.slice(0; 3).join("\n")+"\nand "+String($effects.length-3)+" more bookings: "+$effects.slice(3).map(Formula(Split string($1.value; ",")[0])).join(", ")

Function refused($r : Object)
	Form.d.consent:=""
	OBJECT SET TITLE(*; "btn_ok"; "Save")
	OBJECT SET VISIBLE(*; "btn_reload"; Bool($r.conflict) && (This.s.of(Form.kind).entity(Form.d.ID)#Null))
	This.show(""; $r.message; "")

// The first click asks, the second deletes
Function delete() : Object
	var $r : Object
	If (Not(This.armed))
		This.calm()
		This.armed:=True
		OBJECT SET TITLE(*; "btn_delete"; "Yes, delete")
		This.show("Delete "+Form.title+" for good? Click again to go ahead. Only a record that nothing refers to can be deleted."; ""; "")
		return {success: False; asked: True; message: ""}
	End if
	This.calm()
	$r:=This.s.remove(Form.d)
	If ($r.success)
		$r.deleted:=True
		Form.result:=$r
	Else
		This.refused($r)
	End if
	return $r

Function retire() : Object
	var $r : Object
	This.calm()
	If (This.dirty)
		This.show(""; "Save what you typed first, or close and open the record again."; "")
		return {success: False; message: Form.error}
	End if
	$r:=Form.d.retired ? This.s.restore(Form.d) : This.s.retire(Form.d)
	If ($r.success)
		$r.retired:=Not(Form.d.retired)
		$r.restored:=Form.d.retired
		Form.result:=$r
	Else
		This.refused($r)
	End if
	return $r

// ------------------------------------------------------------- events
Function handle($e : Object)
	var $n : Text:=String($e.objectName)
	Case of
		: ($e.code=On Load)
			If ((Storage.paths#Null) && (Storage.paths.mode#Null))
				SET TIMER(40)
			End if
		: ($e.code=On Timer)
			SET TIMER(0)
			cs.Evidence.me.editStep(This)
		: ($n="")
			// clicks on the background
		: ($n="btn_ok")
			If (This.save().success)
				ACCEPT
			End if
		: ($n="btn_no")
			If (This.close())
				CANCEL
			End if
		: ($n="btn_delete")
			If (This.delete().success)
				ACCEPT
			End if
		: ($n="btn_retire")
			If (This.retire().success)
				ACCEPT
			End if
		: ($n="btn_reload")
			This.open(Form.d.ID)
		Else
			If (This.editor.handle($n; $e))
				This.touched()
			End if
	End case

// ------------------------------------------------------------- helpers for the editors
// {values; ids; index} for a drop-down, set on the row that holds $id
Function choices($values : Collection; $ids : Collection; $id : Variant) : Object
	return {values: $values; ids: $ids; index: $ids.indexOf($id)}

Function chosen($dd : Object) : Variant
	return ($dd.index>=0) && ($dd.index<$dd.ids.length) ? $dd.ids[$dd.index] : Null
