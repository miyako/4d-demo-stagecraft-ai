// Headless entry point: builds the demonstration season and reports how it went.
var $r : Object
var $ms : Integer
$ms:=Milliseconds
$r:=cs.SeedData.new().ensure()
$r.milliseconds:=Milliseconds-$ms
LOG EVENT(Into system standard outputs; JSON Stringify($r; *)+"\n")
QUIT 4D
