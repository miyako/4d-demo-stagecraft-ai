// The single door to the network. Every request leaves a provenance row in ApiLog.
Class constructor()

Function encode($t : Text) : Text
	var $out; $hex; $c : Text
	var $blob : Blob
	var $bytes : 4D.Blob
	var $i; $v; $size : Integer
	var $safe : Text:="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.~"
	$hex:="0123456789ABCDEF"
	TEXT TO BLOB($t; $blob; UTF8 text without length)
	$bytes:=4D.Blob.new($blob)
	$size:=$bytes.size
	For ($i; 0; $size-1)
		$v:=$bytes[$i]
		$c:=Char($v)
		If (($v<128) && (Position($c; $safe; *)>0))
			$out+=$c
		Else
			$out+="%"+$hex[[($v\16)+1]]+$hex[[($v%16)+1]]
		End if
	End for
	return $out

Function getJSON($service : Text; $url : Text) : Object
	var $request : 4D.HTTPRequest
	var $status : Integer
	var $body : Variant
	var $why; $stamp : Text
	var $log : 4D.Entity
	// Nominatim allows one request a second; the same pause suits the others.
	If (Storage.net#Null)
		If ((Milliseconds-Storage.net.last)<1100)
			DELAY PROCESS(Current process; 66)
		End if
	End if
	Try
		$request:=4D.HTTPRequest.new($url; {timeout: 25; headers: New object("User-Agent"; "Stagecraft-Demo/1.0 (4D desktop sample application)"; "Accept"; "application/json")})
		$request.wait(28)
		If ($request.response#Null)
			$status:=$request.response.status
			$body:=$request.response.body
			If (Value type($body)=Is text)
				$body:=JSON Parse($body)
			End if
		End if
		Case of
			: ($request.response=Null)
				$why:="No answer from "+$service+". Check the network connection."
			: ($status#200)
				$why:=$service+" answered HTTP "+String($status)+"."
		End case
	Catch
		$why:="Could not contact "+$service+": "+Last errors[0].message
	End try
	Use (Storage)
		Storage.net:=New shared object("last"; Milliseconds)
	End use
	$stamp:=Timestamp
	$log:=ds.ApiLog.new()
	$log.service:=$service
	$log.url:=Substring($url; 1; 900)
	$log.fetchedAt:=$stamp
	$log.httpStatus:=$status
	$log.success:=($why="")
	$log.detail:=Substring($why; 1; 250)
	If ($why="")
		$log.payload:=JSON Stringify($body)
	End if
	$log.save()
	return {success: $why=""; message: $why; status: $status; body: $body; fetchedAt: $stamp}
