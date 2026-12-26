Class extends Entity

Function get startText() : Text
	return cs.Fmt.me.clock(This.startMin)

Function get uncovered() : cs.CastCallSelection
	return This.calls.query("status = :1"; "uncovered")
