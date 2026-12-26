// Headless entry point: seeds a fresh data file, runs every check and writes Evidence/tests.txt.
var $r : Object
var $lines : Collection
var $ms : Integer
$ms:=Milliseconds
$r:=cs.SeedData.new().ensure()
If ($r.success)
	$lines:=cs.TestSuite.new().run()
Else
	$lines:=["FAIL seed: "+$r.message]
End if
$lines.push("Finished in "+String(Round((Milliseconds-$ms)/1000; 1))+" s, "+Timestamp+", 4D "+Application version(*))
Folder("/PACKAGE/Evidence").create()
File("/PACKAGE/Evidence/tests.txt").setText($lines.join("\n")+"\n")
QUIT 4D
