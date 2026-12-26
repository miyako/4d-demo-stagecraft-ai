// One dialog for every question. The spec lists up to six fields, an optional live preview and the
// action. A refused action keeps the dialog open with the reason and everything that was typed.
property spec : Object
property theme : cs.Theme

Class constructor()
	var $i; $n; $y : Integer
	var $fld; $ui : Object
	var $k; $s : Text
	This.spec:=Form.spec
	$ui:=Storage.ui=Null ? {family: "velvet"; appearance: "system"; accent: "footlight"} : Storage.ui
	This.theme:=cs.Theme.new($ui.family; $ui.appearance; $ui.accent)
	This.theme.apply()
	OBJECT SET RGB COLORS(*; "note_err"; This.theme.rgb(This.theme.c.bad); Background color none)
	Form.error:=""
	Form.preview:=""
	$n:=This.spec.fields.length
	For ($i; 0; 5)
		$s:=String($i)
		OBJECT SET VISIBLE(*; "in_@"+$s; False)
		OBJECT SET VISIBLE(*; "box_@"+$s; False)
		OBJECT SET VISIBLE(*; "dd_c"+$s; False)
		If ($i<$n)
			$fld:=This.spec.fields[$i]
			Form["label"+$s]:=$fld.label
			Case of
				: ($fld.kind="choice")
					Form["c"+$s]:={values: $fld.values; index: $fld.value}
					OBJECT SET VISIBLE(*; "dd_c"+$s; True)
				Else
					$k:=Substring($fld.kind; 1; 1)  // t, d or n
					Form[$k+$s]:=$fld.value
					OBJECT SET VISIBLE(*; "in_"+$k+$s; True)
					OBJECT SET VISIBLE(*; "box_"+$k+$s; True)
			End case
		End if
	End for
	// close up the space of unused rows; cs.MainController.ask has opened the window at this height
	$y:=(6-$n)*34
	If ($y>0)
		For each ($k; ["t_preview"; "note_err"; "btn_ok"; "btn_no"])
			OBJECT MOVE(*; $k; 0; -$y)
		End for each
	End if
	OBJECT SET TITLE(*; "btn_ok"; This.spec.ok)
	This.preview()

Function values() : Object
	var $o : Object:={}
	var $i : Integer
	var $fld; $dd : Object
	var $key; $s : Text
	For ($i; 0; This.spec.fields.length-1)
		$fld:=This.spec.fields[$i]
		$key:=$fld.key
		$s:=String($i)
		If ($fld.kind="choice")
			$dd:=Form["c"+$s]
			$o[$key]:=$fld.ids[$dd.index<0 ? 0 : $dd.index]
		Else
			$o[$key]:=Form[Substring($fld.kind; 1; 1)+$s]
		End if
	End for
	return $o

Function preview()
	Form.error:=""
	If (This.spec.preview#Null)
		Form.preview:=This.spec.preview.call(Null; This.spec; This.values())
	End if

Function submit() : Object
	var $r : Object
	$r:=This.spec.action.call(Null; This.spec; This.values())
	If ($r.success)
		Form.result:=$r
	Else
		Form.preview:=""
		Form.error:=$r.message
	End if
	return $r

Function handle($e : Object)
	var $n : Text:=String($e.objectName)
	Case of
		: ($e.code=On Load)
			If ((Storage.paths#Null) && (Storage.paths.mode#Null))
				SET TIMER(40)
			End if
		: ($e.code=On Timer)
			SET TIMER(0)
			cs.Evidence.me.dialogStep(This)
		: ($n="btn_ok")
			If (This.submit().success)
				ACCEPT
			End if
		: ($n="btn_no")
			CANCEL
		: ($e.code=On Data Change)
			This.preview()
	End case
