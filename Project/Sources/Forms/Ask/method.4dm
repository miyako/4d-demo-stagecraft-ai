// All behaviour lives in cs.AskDialog; this form method only forwards events.
If (FORM Event.code=On Load)
	Form.ctl:=cs.AskDialog.new()
End if
Form.ctl.handle(FORM Event)
