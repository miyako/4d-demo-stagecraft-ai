// Opens the main window or brings it back. Also the File > Open Stagecraft menu item.
var $window : Integer
If ((Storage.main#Null) && (Window kind(Storage.main.window)#0))
	BRING TO FRONT(Window process(Storage.main.window))
Else
	SET MENU BAR(1)
	$window:=Open form window("Main"; Plain form window; Horizontally centered; Vertically centered)
	Use (Storage)
		Storage.main:=New shared object("window"; $window)
	End use
	DIALOG("Main"; {}; *)
	If ((Storage.paths#Null) && (Storage.paths.mode#Null))
		CALL FORM($window; Formula(SET TIMER(90)))
	End if
End if
