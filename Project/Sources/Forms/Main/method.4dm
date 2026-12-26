// All behaviour lives in cs.MainController; this form method only forwards events.
If (FORM Event.code=On Load)
	Form.ctl:=cs.MainController.new()
End if
Form.ctl.handle(FORM Event)
