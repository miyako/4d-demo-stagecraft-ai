// Seeds an empty data file once (never one that holds records), then opens the application.
// --user-param "evidence" or "verify" runs the self-driving acceptance of Scripts/evidence.sh.
var $mode; $out : Text
var $unused : Real
var $r : Object
$unused:=Get database parameter(User param value; $mode)
If (($mode="evidence") || ($mode="verify") || ($mode="look"))
	$out:="/PACKAGE/out/gui"
	Use (Storage)
		Storage.paths:=New shared object("prefs"; $out+"/preferences.json"; "exports"; $out+"/exports"; "mode"; $mode)
	End use
End if
$r:=cs.SeedData.new().ensure()
If (Not($r.success))
	ALERT("The demonstration season could not be built.\n\n"+$r.message)
End if
App_Open
