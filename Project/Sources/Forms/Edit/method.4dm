// All behaviour lives in cs.EditDialog; this form method only forwards events.
If (FORM Event.code=On Load)
	Form.ctl:=cs.EditDialog.new()
End if
Form.ctl.handle(FORM Event)
