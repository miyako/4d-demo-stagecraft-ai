// User preferences live in the user's folder, never in the business data.
property file : 4D.File
property current : Object

Class constructor($file : 4D.File)
	Case of
		: ($file#Null)
			This.file:=$file
		: ((Storage.paths#Null) && (Storage.paths.prefs#Null))
			This.file:=File(Storage.paths.prefs)  // evidence runs never touch the real preferences
		Else
			This.file:=Folder(fk user preferences folder).folder("Stagecraft").file("preferences.json")
	End case
	This.load()

Function defaults() : Object
	return {family: "velvet"; appearance: "system"; accent: "footlight"; density: "comfortable"; landing: 1; savedSearches: []; history: []; recent: []; showWeather: True}

Function load()
	var $stored : Object
	var $k : Text
	This.current:=This.defaults()
	If (This.file.exists)
		Try
			$stored:=JSON Parse(This.file.getText(); Is object)
			For each ($k; This.defaults())
				If ($stored[$k]#Null)
					This.current[$k]:=$stored[$k]
				End if
			End for each
		Catch
			// a damaged preference file must not stop the application; the defaults apply
			This.current:=This.defaults()
		End try
	End if

Function save()
	This.file.parent.create()
	This.file.setText(JSON Stringify(This.current; *))

Function remember($listName : Text; $item : Object; $max : Integer)
	var $kept : Collection
	var $o : Object
	$kept:=[$item]
	For each ($o; This.current[$listName])
		If (($o.label#$item.label) && ($kept.length<$max))
			$kept.push($o)
		End if
	End for each
	This.current[$listName]:=$kept
	This.save()

Function keepSearch($name : Text; $criteria : Object) : Object
	If ($name="")
		return {success: False; message: "Give the search a name."}
	End if
	This.remember("savedSearches"; {label: $name; criteria: $criteria}; 20)
	return {success: True}
