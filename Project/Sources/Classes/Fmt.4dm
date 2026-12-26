// Central formatting, date and money helpers. Money is always integer pence.
shared singleton Class constructor()

// The company calendar's "today", stored with the data so the seeded season stays meaningful.
Function today() : Date
	var $m : 4D.Entity
	$m:=ds.AppMeta.query("metaKey = :1"; "workingDate").first()
	return $m#Null ? Date($m.metaValue+"T00:00:00") : Current date

Function iso($d : Date) : Text
	return Substring(String($d; ISO date); 1; 10)

Function fromIso($t : Text) : Date
	return Date(Substring($t; 1; 10)+"T00:00:00")

Function monthName($m : Integer) : Text
	var $names : Collection
	$names:=["January"; "February"; "March"; "April"; "May"; "June"; "July"; "August"; "September"; "October"; "November"; "December"]
	return $names[($m-1)]

Function weekday($d : Date) : Text
	var $names : Collection
	$names:=["Sunday"; "Monday"; "Tuesday"; "Wednesday"; "Thursday"; "Friday"; "Saturday"]
	return $names[(Day number($d)-1)]

// Monday of the week that holds $d
Function monday($d : Date) : Date
	var $n : Integer:=Day number($d)
	return $d-(($n+5)%7)

Function day($d : Date) : Text
	If ($d=!00-00-00!)
		return "—"
	End if
	return String(Day of($d))+" "+Substring(This.monthName(Month of($d)); 1; 3)+" "+String(Year of($d))

Function shortDay($d : Date) : Text
	If ($d=!00-00-00!)
		return "—"
	End if
	return String(Day of($d))+" "+Substring(This.monthName(Month of($d)); 1; 3)

Function dow($d : Date) : Text
	return Substring(This.weekday($d); 1; 3)+" "+This.shortDay($d)

Function longDay($d : Date) : Text
	return This.weekday($d)+" "+String(Day of($d))+" "+This.monthName(Month of($d))+" "+String(Year of($d))

Function range($a : Date; $b : Date) : Text
	If ($a=$b)
		return This.day($a)
	End if
	If ((Month of($a)=Month of($b)) && (Year of($a)=Year of($b)))
		return String(Day of($a))+"–"+This.day($b)
	End if
	return This.shortDay($a)+" – "+This.day($b)

// Minutes since midnight as 19:30
Function clock($minutes : Real) : Text
	var $m : Integer:=Round($minutes; 0)
	$m:=($m+2880)%1440
	return String($m\60; "00")+":"+String($m%60; "00")

Function num($n : Real) : Text
	return String(Round($n; 0); "###,###,###,##0")

Function dec($n : Real) : Text
	return String(Round($n; 1); "###,###,##0.0")

Function money($pence : Real) : Text
	return ($pence<0 ? "−" : "")+"£"+String(Round(Abs($pence)/100; 2); "###,###,##0.00")

// Whole pounds, for tight places
Function pounds($pence : Real) : Text
	return ($pence<0 ? "−" : "")+"£"+String(Round(Abs($pence)/100; 0); "###,###,##0")

Function pct($n : Real) : Text
	return String(Round($n; 0); "##0")+"%"

Function plural($n : Integer; $one : Text; $many : Text) : Text
	return String($n)+" "+($n=1 ? $one : $many)

Function xml($t : Text) : Text
	$t:=Replace string($t; "&"; "&amp;")
	$t:=Replace string($t; "<"; "&lt;")
	$t:=Replace string($t; ">"; "&gt;")
	return Replace string($t; "\""; "&quot;")

// SVG and JSON numbers need a dot whatever the system locale.
Function n($r : Real) : Text
	return Replace string(String(Round($r; 2); "&xml"); ","; ".")

// Values typed into a form may arrive empty or with stray spaces
Function real($v : Variant) : Real
	If (Value type($v)=Is text)
		return Num($v)
	End if
	return ((Value type($v)=Is real) || (Value type($v)=Is longint)) ? $v : 0

Function text($v : Variant) : Text
	return Value type($v)=Is text ? Trim($v) : ""

Function date($v : Variant) : Date
	Case of
		: (Value type($v)=Is date)
			return $v
		: (Value type($v)=Is text) && (Length($v)>=10)
			return This.fromIso($v)
	End case
	return !00-00-00!

// "a, b and c"
Function list($items : Collection) : Text
	If ($items.length<2)
		return $items.join("")
	End if
	return $items.slice(0; $items.length-1).join(", ")+" and "+String($items[$items.length-1])

// A nullable link as a number: Num(Null) is an error for database values
Function ref($v : Variant) : Integer
	return ((Value type($v)=Is real) || (Value type($v)=Is longint)) ? $v : 0

Function least($a : Real; $b : Real) : Real
	return $a<$b ? $a : $b

Function most($a : Real; $b : Real) : Real
	return $a>$b ? $a : $b

// Shortens text for fixed-width drawings
Function clip($t : Text; $max : Integer) : Text
	return Length($t)>$max ? (Substring($t; 1; $max-1)+"…") : $t
