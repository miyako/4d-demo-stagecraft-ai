// Headless entry point: compiles the project and writes the result as JSON (Scripts/test.sh).
var $r : Object
var $param : Text
var $n : Real
$n:=Get database parameter(User param value; $param)
$r:=Compile project({targets: ["arm64_macOS_lib"; "x86_64_generic"]})
Folder(Folder(fk database folder).platformPath; fk platform path).folder("Evidence").create()
Folder(Folder(fk database folder).platformPath; fk platform path).file("Evidence/compile.json").setText(JSON Stringify({success: $r.success; compiledAt: Timestamp; version: Application version(*); errors: $r.errors}; *))
QUIT 4D
