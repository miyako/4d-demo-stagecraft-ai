// All drawings: SVG built from data. Element ids carry the record a click should open.
property c : Object
property f : cs.Fmt

Class constructor($colors : Object)
	This.c:=$colors
	This.f:=cs.Fmt.me

// Fixed palette for paper
Function ink() : Object
	return {bg: "#FFFFFF"; card: "#FFFFFF"; line: "#D9CFC3"; text: "#2B1A1D"; muted: "#786560"; alt: "#F7F2EA"; good: "#2F7D54"; warn: "#A9690B"; bad: "#B4352B"; land: "#EFE6D6"; sea: "#FFFFFF"; accent: "#8C1D38"; strip: "#F7F2EA"; bar: "#561325"; barText: "#FFFFFF"; barMuted: "#D9A9AC"}

Function picture($svg : Text) : Picture
	var $pic : Picture
	var $blob : Blob
	TEXT TO BLOB($svg; $blob; UTF8 text without length)
	BLOB TO PICTURE($blob; $pic; ".svg")
	return $pic

// ------------------------------------------------------------- primitives
Function open($w : Real; $h : Real) : Text
	return "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\""+This.f.n($w)+"\" height=\""+This.f.n($h)+"\" viewBox=\"0 0 "+This.f.n($w)+" "+This.f.n($h)+"\" font-family=\"Helvetica Neue, Helvetica, Arial\">"

Function rect($x : Real; $y : Real; $w : Real; $h : Real; $fill : Text; $extra : Text) : Text
	return "<rect x=\""+This.f.n($x)+"\" y=\""+This.f.n($y)+"\" width=\""+This.f.n(This.f.most(0; $w))+"\" height=\""+This.f.n(This.f.most(0; $h))+"\" fill=\""+$fill+"\" "+$extra+"/>"

Function label($x : Real; $y : Real; $text : Text; $size : Real; $fill : Text; $extra : Text) : Text
	return "<text x=\""+This.f.n($x)+"\" y=\""+This.f.n($y)+"\" font-size=\""+This.f.n($size)+"\" fill=\""+$fill+"\" "+$extra+">"+This.f.xml($text)+"</text>"

Function line($x1 : Real; $y1 : Real; $x2 : Real; $y2 : Real; $stroke : Text; $extra : Text) : Text
	return "<line x1=\""+This.f.n($x1)+"\" y1=\""+This.f.n($y1)+"\" x2=\""+This.f.n($x2)+"\" y2=\""+This.f.n($y2)+"\" stroke=\""+$stroke+"\" "+$extra+"/>"

Function circle($x : Real; $y : Real; $r : Real; $fill : Text; $extra : Text) : Text
	return "<circle cx=\""+This.f.n($x)+"\" cy=\""+This.f.n($y)+"\" r=\""+This.f.n($r)+"\" fill=\""+$fill+"\" "+$extra+"/>"

// Invisible click target. 4D ignores fully transparent shapes in hit tests; 1% is found and not seen.
Function hot($x : Real; $y : Real; $w : Real; $h : Real; $id : Text) : Text
	return This.rect($x; $y; $w; $h; "#000000"; "fill-opacity=\"0.01\" id=\""+$id+"\"")

Function tone($state : Text) : Text
	Case of
		: (($state="go") || ($state="ok"))
			return This.c.good
		: (($state="standby") || ($state="warn"))
			return This.c.warn
		: (($state="stop") || ($state="block"))
			return This.c.bad
	End case
	return This.c.line

// ------------------------------------------------------------- shell
Function nav($names : Collection; $active : Integer; $w : Integer; $h : Integer) : Text
	var $s; $fill : Text
	var $i : Integer
	var $x; $cw : Real
	$s:=This.open($w; $h)
	$cw:=$w/$names.length
	For ($i; 0; $names.length-1)
		$x:=$i*$cw
		$fill:=This.c.barMuted
		If (($i+1)=$active)
			$fill:=This.c.barText
			$s+=This.rect($x+8; $h-4; $cw-16; 4; This.c.accent; "")
		End if
		$s+=This.label($x+($cw/2); ($h/2)+5; $names[$i]; 13; $fill; "text-anchor=\"middle\""+((($i+1)=$active) ? " font-weight=\"bold\"" : ""))
		$s+=This.hot($x; 0; $cw; $h; "nav-"+String($i+1))
	End for
	return $s+"</svg>"

// The tour strip: every booking of every production on one ribbon, with the working day as a cue line.
Function strip($from : Date; $days : Integer; $selectedID : Integer; $w : Integer; $h : Integer) : Text
	var $s; $fill; $style; $name : Text
	var $left; $cw; $x; $y; $bw; $laneH : Real
	var $i; $n; $id; $more : Integer
	var $gap : Real
	var $shows : Collection
	var $d; $today : Date
	var $p : 4D.Entity
	var $b : cs.BookingEntity
	$today:=This.f.today()
	$left:=132
	$laneH:=32
	$cw:=($w-$left-14)/$days
	$s:=This.open($w; $h)
	For ($i; 0; $days-1)
		$d:=$from+$i
		$x:=$left+($i*$cw)
		If (Day number($d)=2)
			$s+=This.line($x; 14; $x; $h-6; This.c.line; "stroke-width=\"1\"")
			$s+=This.label($x+3; 23; String(Day of($d)); 9; This.c.muted; "")
		End if
		If ((Day of($d)=1) || ($i=0))
			$s+=This.label($x+3; 11; This.f.monthName(Month of($d))+(((Month of($d)=1) || ($i=0)) ? (" "+String(Year of($d))) : ""); 10; This.c.text; "font-weight=\"bold\"")
		End if
	End for
	$shows:=This.lanes($from; $from+$days; $selectedID)
	$gap:=$shows.length>2 ? 3 : 6
	$laneH:=$shows.length>2 ? ((($h-28)/$shows.length)-$gap) : 32
	$more:=ds.Production.query("openedOn <= :1 and closesOn >= :2"; $from+$days; $from).length-$shows.length
	If ($more>0)
		$s+=This.label($w-16; 11; "+"+This.f.plural($more; "more show"; "more shows"); 10; This.c.muted; "text-anchor=\"end\"")
	End if
	For each ($id; $shows)
		$p:=ds.Production.get($id)
		$y:=28+($n*($laneH+$gap))
		$s+=This.rect($left; $y; $w-$left-14; $laneH; This.c.card; "rx=\"4\" opacity=\"0.55\"")
		$s+=This.label(16; $y+14; $p.title; 11.5; This.c.text; "font-weight=\"bold\"")
		If ($laneH>30)
			$s+=This.label(16; $y+27; This.f.clip($p.strapline; 24); 9; This.c.muted; "")
		End if
		For each ($b; $p.bookings.query("status # :1 and startsOn < :2 and endsOn >= :3"; "cancelled"; $from+$days; $from))
			$x:=$left+(($b.startsOn-$from)*$cw)
			$bw:=($b.endsOn-$b.startsOn+1)*$cw
			If ($x<$left)
				$bw:=$bw-($left-$x)
				$x:=$left
			End if
			$fill:=$p.color
			$style:="rx=\"3\""
			$name:="#FFFFFF"
			Case of
				: ($b.status="pencilled")
					$fill:=This.c.card
					$name:=This.c.text
					$style:="rx=\"3\" stroke=\""+$p.color+"\" stroke-width=\"1.5\" stroke-dasharray=\"4 3\""
				: ($b.status="settled")
					$style:="rx=\"3\" opacity=\"0.62\""
			End case
			$s+=This.rect($x+0.5; $y+3; $bw-1; $laneH-6; $fill; $style)
			$s+=This.label($x+5; $y+($laneH/2)+4; This.f.clip($b.venue.city; Int(($bw-6)/5.4)); 9.5; $name; "")
			If ($b.ID=$selectedID)
				$s+=This.rect($x-1; $y+1; $bw+2; $laneH-2; "none"; "rx=\"5\" stroke=\""+This.c.accent+"\" stroke-width=\"3\"")
			End if
			$s+=This.hot($x; $y; $bw; $laneH; "bk-"+String($b.ID))
		End for each
		$n+=1
	End for each
	$s+=This.label(16; 18; "‹ earlier"; 10.5; This.c.muted; "")+This.hot(8; 2; 54; 24; "strip-back")
	$s+=This.label(82; 18; "later ›"; 10.5; This.c.muted; "")+This.hot(72; 2; 54; 24; "strip-on")
	If (($today>=$from) && ($today<($from+$days)))
		$x:=$left+(($today-$from)*$cw)+($cw/2)
		$s+=This.line($x; 14; $x; $h-4; This.c.accent; "stroke-width=\"2\"")
		$s+="<path d=\"M"+This.f.n($x-6)+" 14 L"+This.f.n($x+6)+" 14 L"+This.f.n($x)+" 22 Z\" fill=\""+This.c.accent+"\"/>"
	End if
	return $s+"</svg>"

// Up to four productions with dates in the period; the one of the selected booking is always there
Function lanes($from : Date; $to : Date; $selectedID : Integer) : Collection
	var $ids : Collection
	var $b : cs.BookingEntity:=ds.Booking.get($selectedID)
	$ids:=ds.Production.query("openedOn <= :1 and closesOn >= :2 order by openedOn, ID"; $to; $from).toCollection("ID").extract("ID")
	If (($b#Null) && ($ids.indexOf($b.productionID)<0) && ($b.startsOn<$to) && ($b.endsOn>=$from))
		$ids.push($b.productionID)
	End if
	If (($ids.length>4) && ($b#Null) && ($ids.indexOf($b.productionID)>3))
		$ids:=$ids.slice(0; 3).push($b.productionID)
	End if
	return $ids.slice(0; 4)

// ------------------------------------------------------------- call board
Function lifecycle($status : Text; $w : Integer; $h : Integer) : Text
	var $s; $color : Text
	var $steps : Collection:=["pencilled"; "confirmed"; "played"; "settled"]
	var $i; $at : Integer
	var $x; $gap : Real
	$s:=This.open($w; $h)
	If ($status="cancelled")
		return $s+This.label(4; 24; "Cancelled"; 14; This.c.bad; "font-weight=\"bold\"")+"</svg>"
	End if
	$at:=$steps.indexOf($status)
	$gap:=($w-60)/3
	$s+=This.line(30; 14; $w-30; 14; This.c.line; "stroke-width=\"3\"")
	If ($at>0)
		$s+=This.line(30; 14; 30+($at*$gap); 14; This.c.good; "stroke-width=\"3\"")
	End if
	For ($i; 0; 3)
		$x:=30+($i*$gap)
		$color:=$i<$at ? This.c.good : ($i=$at ? This.c.accent : This.c.line)
		$s+=This.circle($x; 14; $i=$at ? 9 : 7; $color; "")
		If ($i<$at)
			$s+="<path d=\"M"+This.f.n($x-3.5)+" 14 l2.5 3 l5 -6\" fill=\"none\" stroke=\"#FFFFFF\" stroke-width=\"1.8\"/>"
		End if
		$s+=This.label($x; 38; Uppercase(Substring($steps[$i]; 1; 1))+Substring($steps[$i]; 2); 10.5; $i=$at ? This.c.text : This.c.muted; "text-anchor=\"middle\""+(($i=$at) ? " font-weight=\"bold\"" : ""))
	End for
	return $s+"</svg>"

// Cue lights as on a stage manager's desk: green go, amber standby, red stop.
Function cueLights($lights : Collection; $w : Integer; $h : Integer) : Text
	var $s; $color : Text
	var $i : Integer
	var $o : Object
	var $x; $cw : Real
	$s:=This.open($w; $h)
	If ($lights.length=0)
		return $s+"</svg>"
	End if
	$cw:=$w/$lights.length
	For ($i; 0; $lights.length-1)
		$o:=$lights[$i]
		$x:=($i*$cw)+($cw/2)
		$color:=This.tone($o.state)
		$s+=This.rect($x-28; 6; 56; 88; This.c.bar; "rx=\"8\"")
		$s+=This.circle($x; 30; 14; $o.state="stop" ? This.c.bad : ($o.state="standby" ? This.c.warn : "#3A2A2E"); "stroke=\"#000000\" stroke-opacity=\"0.35\" stroke-width=\"2\"")
		$s+=This.circle($x; 68; 14; $o.state="go" ? This.c.good : "#3A2A2E"; "stroke=\"#000000\" stroke-opacity=\"0.35\" stroke-width=\"2\"")
		If ($o.state#"off")
			$s+=This.circle($x-4; ($o.state="go" ? 64 : 26); 4; "#FFFFFF"; "opacity=\"0.55\"")
		End if
		$s+=This.label($x; 114; $o.label; 12.5; This.c.text; "text-anchor=\"middle\" font-weight=\"bold\"")
		$s+=This.wrap($x; 130; $o.text; 13; 10.5; $o.state="stop" ? This.c.bad : This.c.muted; "text-anchor=\"middle\"")
		$s+=This.hot($x-($cw/2); 0; $cw; $h; "cue-"+String($o.page))
	End for
	return $s+"</svg>"

// Breaks a short text over lines of about $max characters
Function wrap($x : Real; $y : Real; $text : Text; $max : Integer; $size : Real; $fill : Text; $extra : Text) : Text
	var $s; $row; $word : Text
	For each ($word; Split string($text; " "))
		If (($row#"") && ((Length($row)+Length($word)+1)>$max))
			$s+=This.label($x; $y; $row; $size; $fill; $extra)
			$y+=$size+3
			$row:=$word
		Else
			$row:=$row="" ? $word : ($row+" "+$word)
		End if
	End for each
	return $s+This.label($x; $y; $row; $size; $fill; $extra)

// The day drawn to scale from 07:00 to 03:00
Function dayLine($items : Collection; $color : Text; $w : Integer; $h : Integer) : Text
	var $s; $fill; $txt : Text
	var $i; $n : Integer
	var $k; $y; $bh : Real
	var $o : Object
	$s:=This.open($w; $h)
	$k:=($h-16)/1200
	For ($i; 0; 20)
		$y:=8+($i*60*$k)
		$s+=This.line(46; $y; $w; $y; This.c.line; "stroke-width=\"0.8\""+(($i%2=1) ? " stroke-dasharray=\"2 5\"" : ""))
		If ($i%2=0)
			$s+=This.label(38; $y+3.5; This.f.clock(420+($i*60)); 10; This.c.muted; "text-anchor=\"end\"")
		End if
	End for
	For each ($o; $items)
		$y:=8+(($o.from-420)*$k)
		$bh:=This.f.most(18; ($o.to-$o.from)*$k)
		$fill:=$o.kind="show" ? $color : This.c.alt
		$txt:=$o.kind="show" ? "#FFFFFF" : This.c.text
		$s+=This.rect(54; $y+1; $w-62; $bh-2; $fill; "rx=\"6\""+(($o.kind="show") ? "" : (" stroke=\""+This.c.line+"\"")))
		$s+=This.rect(54; $y+1; 5; $bh-2; $o.kind="show" ? This.c.accent : This.c.muted; "rx=\"2\"")
		$s+=This.label(70; $y+17; $o.title; 12.5; $txt; "font-weight=\"bold\"")
		If ($o.kind#"show")
			$s+=This.label($w-18; $y+17; This.f.clock($o.from)+"–"+This.f.clock($o.to); 10.5; This.c.muted; "text-anchor=\"end\"")
		End if
		For ($n; 0; $o.lines.length-1)
			If ((31+($n*13))<($bh-1))
				$s+=This.label(70; $y+32+($n*13); $o.lines[$n]; 10.5; $txt; "opacity=\"0.88\"")
			End if
		End for
		If (Num($o.gaps)>0)
			$s+=This.rect($w-124; $y+7; 106; 18; This.c.bad; "rx=\"9\"")
			$s+=This.label($w-71; $y+20; This.f.plural($o.gaps; "part"; "parts")+" uncovered"; 9.5; "#FFFFFF"; "text-anchor=\"middle\" font-weight=\"bold\"")
		End if
	End for each
	If ($items.length=0)
		$s+=This.label(($w+46)/2; $h/2; "Nothing is scheduled at this venue on this day."; 12; This.c.muted; "text-anchor=\"middle\"")
	End if
	return $s+"</svg>"

// ------------------------------------------------------------- route
Function month($first : Date; $selectedID : Integer; $w : Integer; $h : Integer) : Text
	var $s; $txt : Text
	var $names : Collection:=["Mon"; "Tue"; "Wed"; "Thu"; "Fri"; "Sat"; "Sun"]
	var $start; $d; $today : Date
	var $i; $col; $row; $lane; $rows : Integer
	var $cw; $ch; $x; $y; $bw; $by : Real
	var $b : cs.BookingEntity
	var $hol; $perfs : Collection
	var $shows : Integer
	var $o : Object
	var $times : Collection
	var $lanes : Collection:=[]
	var $n : Integer
	var $bookings : cs.BookingSelection
	$today:=This.f.today()
	$start:=This.f.monday($first)
	$rows:=((Add to date($first; 0; 1; 0)-1-$start)\7)+1
	$cw:=$w/7
	$ch:=($h-22)/$rows
	$s:=This.open($w; $h)
	For ($i; 0; 6)
		$s+=This.label(($i*$cw)+8; 14; $names[$i]; 10.5; This.c.muted; "font-weight=\"bold\"")
	End for
	$hol:=ds.PublicHoliday.query("onDate >= :1 and onDate < :2 and national = true"; $start; $start+($rows*7)).toCollection("onDate,name,country")
	$perfs:=ds.Performance.query("onDate >= :1 and onDate < :2 and status # :3"; $start; $start+($rows*7); "cancelled").toCollection("onDate,startMin,bookingID")
	For ($i; 0; ($rows*7)-1)
		$d:=$start+$i
		$col:=$i%7
		$row:=$i\7
		$x:=$col*$cw
		$y:=22+($row*$ch)
		$s+=This.rect($x+1; $y+1; $cw-2; $ch-2; Month of($d)=Month of($first) ? This.c.card : This.c.alt; "rx=\"4\" stroke=\""+($d=$today ? This.c.accent : This.c.line)+"\" stroke-width=\""+($d=$today ? "2" : "0.8")+"\"")
		$s+=This.label($x+8; $y+16; String(Day of($d)); 12; Month of($d)=Month of($first) ? This.c.text : This.c.muted; "font-weight=\"bold\"")
		$o:=$hol.query("onDate = :1"; $d).first()
		If ($o#Null)
			$s+=This.label($x+$cw-7; $y+15; This.f.clip($o.name; 14)+" "+$o.country; 8.5; This.c.bad; "text-anchor=\"end\"")
		End if
	End for
	$bookings:=ds.Booking.query("status # :1 and startsOn < :2 and endsOn >= :3 order by production.openedOn, productionID, startsOn"; "cancelled"; $start+($rows*7); $start)
	// every show with dates this month has its own row; with one or two shows the rows are tall
	For each ($b; $bookings)
		If ($lanes.indexOf($b.productionID)<0)
			$lanes.push($b.productionID)
		End if
	End for each
	$n:=This.f.most(2; $lanes.length)
	For each ($b; $bookings)
		$lane:=$lanes.indexOf($b.productionID)
		For ($i; 0; $b.endsOn-$b.startsOn)
			$d:=$b.startsOn+$i
			If (($d>=$start) && ($d<($start+($rows*7))))
				$col:=($d-$start)%7
				$row:=($d-$start)\7
				$x:=$col*$cw
				$by:=22+($row*$ch)+22+($lane*(($ch-26)/$n))
				$bw:=(($ch-26)/$n)-3
				$shows:=$perfs.query("bookingID = :1 and onDate = :2"; $b.ID; $d).length
				$times:=$perfs.query("bookingID = :1 and onDate = :2"; $b.ID; $d).orderBy("startMin").extract("startMin")
				If ($b.status="pencilled")
					$s+=This.rect($x+($i=0 ? 5 : 0); $by; $cw-(($i=0) ? 5 : 0)-(($d=$b.endsOn) ? 5 : 0); $bw; This.c.card; "stroke=\""+$b.production.color+"\" stroke-width=\"1.4\" stroke-dasharray=\"4 3\"")
					$txt:=This.c.text
				Else
					$s+=This.rect($x+($i=0 ? 5 : 0); $by; $cw-(($i=0) ? 5 : 0)-(($d=$b.endsOn) ? 5 : 0); $bw; $b.production.color; $b.status="settled" ? "opacity=\"0.62\"" : "")
					$txt:="#FFFFFF"
				End if
				If (($i=0) || ($col=0))
					$s+=This.label($x+10; $by+13; This.f.clip($b.venue.city; 17); 10.5; $txt; "font-weight=\"bold\"")
				Else
					If ($shows>0)
						$s+=This.label($x+10; $by+13; $times.map(Formula(cs.Fmt.me.clock($1.value))).join("  "); 9.5; $txt; "")
					End if
				End if
				If ((($i=0) || ($col=0)) && ($bw>=26))
					$s+=This.label($x+10; $by+25; $b.status="pencilled" ? "pencil" : ($shows=0 ? "get-in" : $times.map(Formula(cs.Fmt.me.clock($1.value))).join("  ")); 9.5; $txt; "opacity=\"0.9\"")
				End if
				If ($b.ID=$selectedID)
					$s+=This.rect($x+($i=0 ? 5 : 0); $by+$bw-3; $cw-(($i=0) ? 5 : 0)-(($d=$b.endsOn) ? 5 : 0); 3; This.c.accent; "")
				End if
				$s+=This.hot($x; $by; $cw; $bw; "bk-"+String($b.ID)+"-"+This.f.iso($d))
			End if
		End for
	End for each
	return $s+"</svg>"

// Simplified coastlines, drawn by hand from longitude/latitude pairs
Function coasts() : Collection
	return [[-5.7; 50.06; -5.2; 49.96; -4.2; 50.33; -3.65; 50.22; -3.5; 50.55; -2.95; 50.71; -2.45; 50.52; -1.95; 50.6; -1.3; 50.77; -0.8; 50.72; 0.25; 50.74; 0.97; 50.91; 1.38; 51.15; 1.44; 51.38; 0.75; 51.47; 0.9; 51.74; 1.3; 51.95; 1.75; 52.48; 1.3; 52.93; 0.5; 52.97; 0.3; 52.81; 0.05; 52.92; 0.34; 53.15; 0.1; 53.55; -0.3; 53.7; 0.1; 53.65; -0.2; 54.1; -0.6; 54.5; -1.2; 54.65; -1.5; 55.1; -1.65; 55.6; -2.1; 55.85; -2.9; 56.05; -3.3; 56; -2.6; 56.28; -2.9; 56.45; -2.2; 56.85; -2.05; 57.2; -1.8; 57.55; -2.1; 57.7; -3.3; 57.72; -4.1; 57.55; -3.8; 57.87; -3.1; 58.4; -3.05; 58.65; -4; 58.57; -5; 58.62; -5.3; 58.1; -5.7; 57.7; -5.6; 57.25; -6.2; 56.75; -5.4; 56.45; -5.6; 56; -5.75; 55.35; -5.35; 55.7; -4.9; 55.9; -4.65; 55.5; -5.1; 54.95; -4.9; 54.65; -4; 54.77; -3.1; 54.95; -3.6; 54.5; -3.2; 54.1; -2.85; 54.15; -3.05; 53.8; -3.1; 53.3; -4.2; 53.25; -4.6; 53.35; -4.4; 53.05; -4.7; 52.8; -4.1; 52.9; -4.1; 52.4; -4.7; 52.1; -5.25; 51.85; -5; 51.6; -4.3; 51.6; -3.9; 51.58; -3.2; 51.4; -2.7; 51.55; -3; 51.25; -3.8; 51.22; -4.25; 51.15; -4.55; 50.95; -5.05; 50.4]; \
		[-6.35; 52.2; -6.2; 52.7; -6.05; 53.2; -6.1; 53.6; -6.35; 54; -5.9; 54.2; -5.45; 54.4; -5.7; 54.7; -6.05; 55.2; -6.9; 55.2; -7.4; 55.35; -8.3; 55.1; -8.7; 54.65; -8.2; 54.5; -8.6; 54.25; -9.9; 54.25; -10.05; 53.9; -9.6; 53.85; -10.15; 53.45; -9; 53.2; -9.5; 52.9; -9.7; 52.55; -9.9; 52.2; -10.4; 52.1; -10.1; 51.7; -9.5; 51.5; -8.5; 51.65; -7.9; 51.85; -7; 52.1]; \
		[7.6; 53.65; 7; 53.4; 6.2; 53.4; 5.4; 53.2; 4.8; 52.95; 4.55; 52.45; 4; 52; 3.5; 51.5; 2.6; 51.15; 1.85; 50.95; 1.6; 50.7; 1.55; 50.2; 0.2; 49.7; 0.2; 49.2; 7.6; 49.2]]

Function project($lon : Real; $lat : Real; $w : Real; $h : Real) : Object
	var $k : Real
	$k:=This.f.least($w/10.6; $h/9.3)
	return {x: ($w/2)+(($lon+1.7)*$k*0.588); y: ($h/2)-(($lat-54.15)*$k)}

// $stops: ordered [{ID; city; latitude; longitude; status; color; date}]
Function routeMap($stops : Collection; $selectedID : Integer; $w : Integer; $h : Integer) : Text
	var $s; $path; $fill : Text
	var $coast; $placed : Collection
	var $i : Integer
	var $p; $o; $prev : Object
	$s:=This.open($w; $h)+This.rect(0; 0; $w; $h; This.c.sea; "rx=\"8\"")
	For each ($coast; This.coasts())
		$path:=""
		For ($i; 0; $coast.length-2; 2)
			$p:=This.project($coast[$i]; $coast[$i+1]; $w; $h)
			$path+=($path="" ? "M" : "L")+This.f.n($p.x)+" "+This.f.n($p.y)
		End for
		$s+="<path d=\""+$path+"Z\" fill=\""+This.c.land+"\" stroke=\""+This.c.line+"\" stroke-width=\"1\" stroke-linejoin=\"round\"/>"
	End for each
	For each ($o; $stops)
		$p:=This.project($o.longitude; $o.latitude; $w; $h)
		If ($prev#Null)
			$s+="<path d=\"M"+This.f.n($prev.x)+" "+This.f.n($prev.y)+" Q"+This.f.n((($prev.x+$p.x)/2)+(($p.y-$prev.y)*0.12))+" "+This.f.n((($prev.y+$p.y)/2)-(($p.x-$prev.x)*0.12))+" "+This.f.n($p.x)+" "+This.f.n($p.y)+"\" fill=\"none\" stroke=\""+$o.color+"\" stroke-width=\"2\""+(($o.status="pencilled") ? " stroke-dasharray=\"4 4\"" : "")+" opacity=\""+(($o.past) ? "0.35" : "0.9")+"\"/>"
		End if
		$prev:=$p
	End for each
	// every stop keeps its own spot free of names
	$placed:=[]
	For each ($o; $stops)
		$p:=This.project($o.longitude; $o.latitude; $w; $h)
		$placed.push({x: $p.x-9; y: $p.y-9; w: 18; h: 18})
	End for each
	For ($i; 0; $stops.length-1)
		$o:=$stops[$i]
		$p:=This.project($o.longitude; $o.latitude; $w; $h)
		$fill:=$o.status="pencilled" ? This.c.card : $o.color
		If ($o.ID=$selectedID)
			$s+=This.circle($p.x; $p.y; 13; "none"; "stroke=\""+This.c.accent+"\" stroke-width=\"3\"")
		End if
		$s+=This.circle($p.x; $p.y; 8; $fill; "stroke=\""+($o.status="pencilled" ? $o.color : This.c.card)+"\" stroke-width=\"1.5\"")
		$s+=This.label($p.x; $p.y+3.2; String($i+1); 8.5; $o.status="pencilled" ? This.c.text : "#FFFFFF"; "text-anchor=\"middle\" font-weight=\"bold\"")
		$s+=This.place($o.city; $p.x; $p.y; $placed)
		$s+=This.hot($p.x-12; $p.y-12; 24; 24; "bk-"+String($o.ID))
	End for
	return $s+"</svg>"

// Writes a name beside its stop in the first position that is still free: right, left, below, above
Function place($city : Text; $x : Real; $y : Real; $placed : Collection) : Text
	var $tries : Collection
	var $t; $q; $best : Object
	var $tw : Real
	var $free : Boolean
	$tw:=Length($city)*5.6
	$tries:=[{x: $x+12; y: $y-6}; {x: $x-12-$tw; y: $y-6}; {x: $x-($tw/2); y: $y+10}; {x: $x-($tw/2); y: $y-22}; {x: $x+10; y: $y+7}; {x: $x+10; y: $y-19}]
	For each ($t; $tries) Until ($best#Null)
		$free:=True
		For each ($q; $placed)
			If (($t.x<($q.x+$q.w)) && (($t.x+$tw)>$q.x) && ($t.y<($q.y+$q.h)) && (($t.y+12)>$q.y))
				$free:=False
			End if
		End for each
		If ($free)
			$best:=$t
		End if
	End for each
	$best:=$best=Null ? $tries[0] : $best
	$placed.push({x: $best.x; y: $best.y; w: $tw; h: 12})
	return This.label($best.x; $best.y+9.5; $city; 10; This.c.text; "")

// ------------------------------------------------------------- company
Function matrix($rows : Collection; $from : Date; $days : Integer; $selectedID : Integer; $w : Integer; $rowH : Integer) : Text
	var $s; $fill : Text
	var $left; $cw; $x; $y : Real
	var $i; $r : Integer
	var $row; $cell : Object
	var $d; $today : Date
	$today:=This.f.today()
	$left:=214
	$cw:=($w-$left)/$days
	$s:=This.open($w; 34+($rows.length*$rowH))
	For ($i; 0; $days-1)
		$d:=$from+$i
		$x:=$left+($i*$cw)
		If (Day number($d)=1)
			$s+=This.rect($x; 0; $cw; 34+($rows.length*$rowH); This.c.alt; "")
		End if
		If ($d=$today)
			$s+=This.rect($x; 0; $cw; 34+($rows.length*$rowH); This.c.accent; "opacity=\"0.14\"")
		End if
		$s+=This.label($x+($cw/2); 27; String(Day of($d)); 10; $d=$today ? This.c.accent : This.c.text; "text-anchor=\"middle\""+(($d=$today) ? " font-weight=\"bold\"" : ""))
		If ((Day number($d)=2) || ($i=0))
			$s+=This.label($x+3; 12; This.f.dow($d); 9; This.c.muted; "")
		End if
	End for
	For ($r; 0; $rows.length-1)
		$row:=$rows[$r]
		$y:=34+($r*$rowH)
		If ($row.personID=$selectedID)
			$s+=This.rect(0; $y; $w; $rowH; This.c.accent; "opacity=\"0.16\" rx=\"4\"")
		End if
		$s+=This.line(0; $y; $w; $y; This.c.line; "stroke-width=\"0.7\"")
		$s+=This.label(6; $y+($rowH/2)-1; $row.name; 11.5; This.c.text; "font-weight=\"bold\"")
		$s+=This.label(6; $y+($rowH/2)+11; $row.role; 9.5; This.c.muted; "")
		For ($i; 0; $days-1)
			$cell:=$row.cells[$i]
			$x:=$left+($i*$cw)
			Case of
				: ($cell.state="play")
					$s+=This.rect($x+2; $y+5; $cw-4; $rowH-10; This.c.good; "rx=\"3\"")
				: ($cell.state="cover")
					$s+=This.rect($x+2; $y+5; $cw-4; $rowH-10; This.c.accent; "rx=\"3\"")
				: ($cell.state="away")
					$s+=This.rect($x+2; $y+5; $cw-4; $rowH-10; This.c.bad; "rx=\"3\" opacity=\"0.9\"")
					$s+=This.label($x+($cw/2); $y+($rowH/2)+4; "✕"; 10; "#FFFFFF"; "text-anchor=\"middle\"")
				: ($cell.state="out")
					$s+=This.rect($x+2; $y+5; $cw-4; $rowH-10; This.c.line; "rx=\"3\" opacity=\"0.45\"")
				Else
					$s+=This.rect($x+2.5; $y+5.5; $cw-5; $rowH-11; "none"; "rx=\"3\" stroke=\""+This.c.line+"\"")
			End case
			If ($cell.shows>1)
				$s+=This.label($x+($cw/2); $y+($rowH/2)+4; String($cell.shows); 10; "#FFFFFF"; "text-anchor=\"middle\" font-weight=\"bold\"")
			End if
		End for
		$s+=This.hot(0; $y; $w; $rowH; "p-"+String($row.personID))
	End for
	return $s+"</svg>"

// ------------------------------------------------------------- load
Function categoryColor($category : Text) : Text
	var $map : Object:={Scenery: "#8A5A3B"; Costume: "#A8476B"; Lighting: "#C78B1E"; Sound: "#3C7A8C"; Props: "#6C7F3A"}
	return $map[$category]=Null ? This.c.muted : $map[$category]

// Truck from the side. The body is as long as its volume; each department takes the space it needs.
Function truck($t : Object; $v : 4D.Entity; $status : Text; $w : Integer; $h : Integer) : Text
	var $s : Text
	var $x; $bodyW; $cw; $scale; $gy; $bw; $pct; $full : Real
	var $o : Object
	var $i : Integer
	var $overV; $overW : Boolean
	$s:=This.open($w; $h)
	If ($v=Null)
		return $s+This.label($w/2; $h/2; "Choose a truck to see how the load fits."; 12; This.c.muted; "text-anchor=\"middle\"")+"</svg>"
	End if
	$bodyW:=$w-150
	$full:=This.f.most($v.volumeM3; $t.volume)
	$scale:=$full=0 ? 0 : ($bodyW/$full)
	$overV:=($t.volume>$v.volumeM3)
	$overW:=($t.weight>$v.payloadKg)
	// cab and chassis
	$s+=This.rect(20; 158; $w-60; 9; This.c.muted; "rx=\"3\"")
	$s+="<path d=\"M"+This.f.n($bodyW+30)+" 158 V74 h48 q10 0 15 11 l15 34 q4 8 4 16 V158 Z\" fill=\""+This.c.bar+"\"/>"
	$s+="<path d=\"M"+This.f.n($bodyW+62)+" 84 h14 q8 0 11 8 l9 24 h-34 Z\" fill=\""+This.c.sea+"\"/>"
	$s+=This.rect(20; 30; $v.volumeM3*$scale; 128; This.c.alt; "stroke=\""+This.c.text+"\" stroke-width=\"2\" rx=\"3\"")
	$x:=20
	For each ($o; $t.byCategory.orderBy("weight desc"))
		$cw:=$o.volume*$scale
		$s+=This.rect($x+1; 32; $cw-2; 124; This.categoryColor($o.category); "rx=\"2\"")
		For ($i; 1; 3)
			$s+=This.line($x+3; 32+($i*31); $x+$cw-3; 32+($i*31); "#FFFFFF"; "opacity=\"0.25\"")
		End for
		If ($cw>46)
			$s+=This.label($x+7; 49; This.f.clip($o.category; Int(($cw-8)/7)); 11; "#FFFFFF"; "font-weight=\"bold\"")
			$s+=This.label($x+7; 63; This.f.dec($o.volume)+" m³"; 9.5; "#FFFFFF"; "opacity=\"0.9\"")
			$s+=This.label($x+7; 149; This.f.num($o.weight)+" kg"; 9.5; "#FFFFFF"; "opacity=\"0.9\"")
		End if
		$x+=$cw
	End for each
	If ($status="loaded")
		$s+=This.rect(20; 30; $v.volumeM3*$scale; 128; This.c.bar; "opacity=\"0.18\"")
	End if
	For each ($i; [70; 104; $w-190; $w-82])
		$s+=This.circle($i; 170; 15; This.c.text; "")
		$s+=This.circle($i; 170; 6; This.c.card; "")
	End for each
	// gauges
	$gy:=212
	$bw:=$w-210
	$pct:=$v.payloadKg=0 ? 0 : ($t.weight/$v.payloadKg)
	$s+=This.label(20; $gy+10; "Weight"; 11.5; This.c.text; "font-weight=\"bold\"")
	$s+=This.rect(76; $gy; $bw; 13; This.c.line; "rx=\"6\"")
	$s+=This.rect(76; $gy; $bw*This.f.least(1; $pct); 13; $overW ? This.c.bad : This.c.good; "rx=\"6\"")
	$s+=This.label($w-4; $gy+10; This.f.num($t.weight)+" / "+This.f.num($v.payloadKg)+" kg"; 10.5; $overW ? This.c.bad : This.c.muted; "text-anchor=\"end\"")
	$pct:=$v.volumeM3=0 ? 0 : ($t.volume/$v.volumeM3)
	$s+=This.label(20; $gy+34; "Space"; 11.5; This.c.text; "font-weight=\"bold\"")
	$s+=This.rect(76; $gy+24; $bw; 13; This.c.line; "rx=\"6\"")
	$s+=This.rect(76; $gy+24; $bw*This.f.least(1; $pct); 13; $overV ? This.c.bad : This.c.good; "rx=\"6\"")
	$s+=This.label($w-4; $gy+34; This.f.dec($t.volume)+" / "+This.f.dec($v.volumeM3)+" m³"; 10.5; $overV ? This.c.bad : This.c.muted; "text-anchor=\"end\"")
	return $s+"</svg>"

// ------------------------------------------------------------- venues
// Up to three stages drawn to one scale, with the production's footprint on each.
Function stagePlans($p : 4D.Entity; $rows : Collection; $w : Integer; $h : Integer) : Text
	return This.stageColumns($p; $rows; $w; $h; 3)

// The same drawing for one stage across the whole width, for the venue editor
Function stageAlone($p : 4D.Entity; $o : Object; $w : Integer; $h : Integer) : Text
	return This.stageColumns($p; [$o]; $w; $h; 1)

Function stageColumns($p : 4D.Entity; $rows : Collection; $w : Integer; $h : Integer; $cols : Integer) : Text
	var $s; $edge : Text
	var $i; $n : Integer
	var $o; $c : Object
	var $cw; $k; $cx; $top; $sw; $sd; $fy : Real
	$s:=This.open($w; $h)
	If ($rows.length=0)
		return $s+This.label($w/2; $h/2; "Tick up to three venues to compare their stages."; 13; This.c.muted; "text-anchor=\"middle\"")+"</svg>"
	End if
	$n:=$rows.length
	$cw:=$w/$cols
	$s+="<g transform=\"translate("+This.f.n(($cols-$n)*$cw/2)+" 0)\">"  // one or two stages stand in the middle
	$k:=This.f.least(($cw-34)/This.f.most(16; This.f.most($p.stageW; $rows.max("stageW"))); ($h-206)/This.f.most(11; This.f.most($p.stageD; $rows.max("stageD"))))
	For ($i; 0; $n-1)
		$o:=$rows[$i]
		$cx:=($i*$cw)+($cw/2)
		$sw:=$o.stageW*$k
		$sd:=$o.stageD*$k
		$top:=52+This.f.most(0; ($p.stageD*$k)-$sd)  // a set deeper than the stage stays clear of the heading
		If ($i>0)
			$s+=This.line($i*$cw; 8; $i*$cw; $h-8; This.c.line; "")
		End if
		$s+=This.label($cx; 20; This.f.clip($o.name; 30); 13.5; This.c.text; "text-anchor=\"middle\" font-weight=\"bold\"")
		$s+=This.label($cx; 36; $o.city+" · "+String($o.capacity)+" seats"; 10.5; This.c.muted; "text-anchor=\"middle\"")
		// stage, back wall at the top, audience below
		$s+=This.rect($cx-($sw/2); $top; $sw; $sd; This.c.alt; "stroke=\""+This.c.text+"\" stroke-width=\"2\"")
		$edge:=$o.level="block" ? This.c.bad : $p.color
		$fy:=$top+$sd-($p.stageD*$k)
		$s+=This.rect($cx-($p.stageW*$k/2); $fy; $p.stageW*$k; $p.stageD*$k; $edge; "fill-opacity=\"0.35\" stroke=\""+$edge+"\" stroke-width=\"2\" stroke-dasharray=\"6 4\"")
		$s+=This.label($cx; $fy+($p.stageD*$k/2)+4; This.f.dec($p.stageW)+" × "+This.f.dec($p.stageD)+" m set"; 10.5; This.c.text; "text-anchor=\"middle\" font-weight=\"bold\"")
		$s+=This.label($cx; $top+$sd+15; This.f.dec($o.stageW)+" × "+This.f.dec($o.stageD)+" m stage"; 10; This.c.muted; "text-anchor=\"middle\"")
		$fy:=$top+$sd+24
		$s+="<path d=\"M"+This.f.n($cx-($sw*0.42))+" "+This.f.n($fy)+" Q"+This.f.n($cx)+" "+This.f.n($fy+16)+" "+This.f.n($cx+($sw*0.42))+" "+This.f.n($fy)+" M"+This.f.n($cx-($sw*0.46))+" "+This.f.n($fy+8)+" Q"+This.f.n($cx)+" "+This.f.n($fy+26)+" "+This.f.n($cx+($sw*0.46))+" "+This.f.n($fy+8)+"\" fill=\"none\" stroke=\""+This.c.muted+"\" stroke-width=\"2\"/>"
		$fy:=$h-94
		For each ($c; $o.checks)
			$s+=This.circle(($i*$cw)+20; $fy-4; 4.5; This.tone($c.level); "")
			$s+=This.label(($i*$cw)+32; $fy; $c.label; 10.5; This.c.text; "")
			$s+=This.label((($i+1)*$cw)-14; $fy; $c.has+" / "+$c.need; 10.5; $c.level="ok" ? This.c.muted : This.tone($c.level); "text-anchor=\"end\"")
			$fy+=17
		End for each
		$s+=This.label($cx; $h-10; $o.taken ? "Already booked on these dates" : ($o.level="block" ? "The show does not fit" : ($o.level="warn" ? "Fits with adjustments" : "Fits")); 12; $o.taken ? This.c.bad : This.tone($o.level); "text-anchor=\"middle\" font-weight=\"bold\"")
	End for
	return $s+"</g></svg>"

// One stage beside its measurements, for the tour book
Function stageCard($p : 4D.Entity; $o : Object; $w : Integer; $h : Integer) : Text
	var $s : Text
	var $k; $sw; $sd; $cx; $y : Real
	var $c : Object
	$s:=This.open($w; $h)
	$k:=This.f.least(230/$o.stageW; ($h-46)/$o.stageD)
	$sw:=$o.stageW*$k
	$sd:=$o.stageD*$k
	$cx:=130
	$s+=This.rect($cx-($sw/2); 6; $sw; $sd; This.c.alt; "stroke=\""+This.c.text+"\" stroke-width=\"1.6\"")
	$s+=This.rect($cx-($p.stageW*$k/2); 6+$sd-($p.stageD*$k); $p.stageW*$k; $p.stageD*$k; $p.color; "fill-opacity=\"0.3\" stroke=\""+$p.color+"\" stroke-width=\"1.6\" stroke-dasharray=\"6 4\"")
	$s+=This.label($cx; 6+$sd-($p.stageD*$k/2)+3; "Set "+This.f.dec($p.stageW)+" × "+This.f.dec($p.stageD)+" m"; 9.5; This.c.text; "text-anchor=\"middle\" font-weight=\"bold\"")
	$s+=This.label($cx; $sd+20; "Audience"; 8.5; This.c.muted; "text-anchor=\"middle\"")
	$s+=This.label(290; 24; "Does the show fit?"; 10.5; This.c.text; "font-weight=\"bold\"")
	$y:=46
	For each ($c; $o.checks)
		$s+=This.circle(295; $y-3; 4; This.tone($c.level); "")
		$s+=This.label(306; $y; $c.label; 9.5; This.c.text; "")
		$s+=This.label($w-2; $y; $c.has+", needs "+$c.need; 9.5; $c.level="ok" ? This.c.muted : This.tone($c.level); "text-anchor=\"end\"")
		$y+=18
	End for each
	return $s+"</svg>"

// ------------------------------------------------------------- money
Function budget($rows : Collection; $w : Integer; $h : Integer) : Text
	var $s; $fill : Text
	var $max; $y; $k; $rowH; $total : Real
	var $r : Object
	$s:=This.open($w; $h)
	$max:=1
	For each ($r; $rows)
		$max:=This.f.most($max; This.f.most($r.planned; $r.actual+$r.committed))
	End for each
	$k:=($w-16)/$max
	$rowH:=($h-24)/$rows.length
	For each ($r; $rows)
		$total:=$r.actual+$r.committed
		$fill:=$total>$r.planned ? This.c.bad : This.c.good
		$s+=This.label(8; $y+15; $r.category; 11.5; This.c.text; "font-weight=\"bold\"")
		$s+=This.label($w-8; $y+15; This.f.pounds($total)+" of "+This.f.pounds($r.planned); 10.5; $total>$r.planned ? This.c.bad : This.c.muted; "text-anchor=\"end\"")
		$s+=This.rect(8; $y+22; $r.planned*$k; 14; This.c.alt; "stroke=\""+This.c.muted+"\" stroke-width=\"0.8\" rx=\"2\"")
		$s+=This.rect(8; $y+24; $r.actual*$k; 10; $fill; "rx=\"2\"")
		$s+=This.rect(8+($r.actual*$k); $y+24; $r.committed*$k; 10; $fill; "opacity=\"0.4\" rx=\"2\"")
		$s+=This.hot(0; $y; $w; $rowH; "cat-"+$r.category)
		$y+=$rowH
	End for each
	$s+=This.label(8; $h-6; "Solid: spent · pale: committed · outline: budget"; 9.5; This.c.muted; "")
	return $s+"</svg>"

// From takings to the amount due
Function waterfall($o : Object; $w : Integer; $h : Integer) : Text
	var $s; $fill : Text
	var $rows : Collection
	var $r : Object
	var $max; $k; $y; $rowH; $x : Real
	$s:=This.open($w; $h)
	If ($o.gross<=0)
		return $s+This.label($w/2; $h/2; "No performances on these dates."; 12; This.c.muted; "text-anchor=\"middle\"")+"</svg>"
	End if
	$rows:=[{l: "Box office takings"; v: $o.gross; from: 0; c: This.c.muted}; \
		{l: "Less VAT"; v: -$o.vat; from: $o.gross-$o.vat; c: This.c.bad}; \
		{l: "Less off the top"; v: -$o.offTop; from: $o.net; c: This.c.bad}; \
		{l: "Net box office"; v: $o.net; from: 0; c: This.c.muted}; \
		{l: "Company share ("+$o.basis+")"; v: $o.share; from: 0; c: This.c.good}; \
		{l: "Recharges and credits"; v: $o.credits-$o.recharges; from: $o.due; c: This.c.bad}; \
		{l: "Due to the company"; v: $o.due; from: 0; c: This.c.accent}]
	$max:=This.f.most($o.gross; $o.share)
	$k:=($w-24)/$max
	$rowH:=$h/$rows.length
	For each ($r; $rows)
		$x:=8+(This.f.most(0; $r.from)*$k)
		$s+=This.label(8; $y+15; $r.l; 11.5; This.c.text; $r.l="Due@" ? "font-weight=\"bold\"" : "")
		$s+=This.label($w-8; $y+15; This.f.money($r.v); $r.l="Due@" ? 14 : 11.5; $r.v<0 ? This.c.bad : This.c.text; "text-anchor=\"end\" font-weight=\"bold\"")
		$s+=This.rect($x; $y+22; This.f.most(1.5; Abs($r.v)*$k); $rowH-31; $r.c; "rx=\"3\""+(($r.v<0) ? " opacity=\"0.75\"" : ""))
		$y+=$rowH
	End for each
	return $s+"</svg>"

// ------------------------------------------------------------- document preview
// The first pages of a snapshot, laid out like the printed forms but drawn for the screen.
Function preview($doc : Object; $page : Collection; $n : Integer; $count : Integer; $w : Integer; $h : Integer) : Text
	var $s; $ink; $mute; $red : Text
	var $k; $x; $y; $pw; $ph; $cx : Real
	var $b; $it : Object
	var $i : Integer
	var $cols : Collection
	$ink:="#2B1A1D"
	$mute:="#786560"
	$red:="#8C1D38"
	$k:=($h-12)/842
	$pw:=595*$k
	$ph:=842*$k
	$s:=This.open($w; $h)
	$s+=This.rect((($w-$pw)/2)+4; 8; $pw; $ph; "#000000"; "opacity=\"0.18\"")
	$s+="<g transform=\"translate("+This.f.n(($w-$pw)/2)+" 4) scale("+Replace string(String(Round($k; 4); "&xml"); ","; ".")+")\">"
	$s+=This.rect(0; 0; 595; 842; "#FFFFFF"; "")
	$s+="<g transform=\"translate(36 28)\">"
	$s+=This.rect(0; 0; 523; 4; $red; "")+This.label(0; 24; "STAGECRAFT"; 11; $red; "letter-spacing=\"2\" font-weight=\"bold\"")
	$s+=This.label(523; 24; $doc.number+" · version "+String($doc.version); 9; $ink; "text-anchor=\"end\"")
	$s+=This.label(0; 52; $doc.title; 19; $ink; "font-family=\"Georgia\" font-weight=\"bold\"")+This.label(0; 70; $doc.subtitle; 10; $mute; "")
	$y:=92
	For each ($b; $page)
		Case of
			: ($b.t="h")
				$s+=This.label(0; $y+20; $b.text; 12; $red; "font-family=\"Georgia\" font-weight=\"bold\"")
			: ($b.t="kv")
				$s+=This.label(0; $y+12; $b.label; 9; $mute; "")+This.label(130; $y+12; This.f.clip($b.value; 84); 9; $ink; "")
			: ($b.t="p")
				$s+=This.wrap(0; $y+12; $b.text; 110; 9; $ink; "")
			: ($b.t="kpi")
				For ($i; 0; 3)
					$it:=$b.items[$i]
					$s+=This.rect($i*132; $y+4; 127; 50; "#F7F2EA"; "rx=\"4\"")+This.label(($i*132)+8; $y+18; $it.label; 8; $mute; "")+This.label(($i*132)+8; $y+42; $it.value; 14; $ink; "font-weight=\"bold\"")
				End for
			: (($b.t="head") || ($b.t="row") || ($b.t="total"))
				If ($b.t="head")
					$s+=This.rect(0; $y+1; 523; 18; "#F7F2EA"; "")
				End if
				If ($b.t="total")
					$s+=This.line(0; $y+1; 523; $y+1; $ink; "stroke-width=\"1.2\"")
				End if
				$cols:=cs.PdfRenderer.new().layout($b.layout)
				For ($i; 0; $cols.length-1)
					$cx:=$cols[$i].right ? ($cols[$i].x+$cols[$i].w) : $cols[$i].x
					$s+=This.label($cx+(($cols[$i].right) ? 0 : 3); $y+13; This.f.clip(String($b.c[$i]); Int($cols[$i].w/4.6)); $b.t="head" ? 8 : 9; $b.t="head" ? $mute : $ink; ($cols[$i].right ? "text-anchor=\"end\"" : "")+(($b.t="row") ? "" : " font-weight=\"bold\""))
				End for
			: ($b.t="chart")
				$s+=This.nest($b.svg; 0; $y+4; 523; $b.h-8)
			: ($b.t="cover")
				$s+=This.nest($b.svg; 0; $y+10; 523; 330)
				$s+=This.label(262; $y+400; $b.title; 34; $ink; "font-family=\"Georgia\" font-weight=\"bold\" text-anchor=\"middle\"")
				$s+=This.label(262; $y+428; $b.strapline; 13; $mute; "text-anchor=\"middle\"")+This.label(262; $y+470; $b.dates; 13; $red; "text-anchor=\"middle\"")
			: ($b.t="sign")
				$s+=This.line(0; $y+46; 230; $y+46; $ink; "")+This.line(293; $y+46; 523; $y+46; $ink; "")+This.label(0; $y+59; $b.left; 8; $mute; "")+This.label(293; $y+59; $b.right; 8; $mute; "")
		End case
		$y+=cs.PdfRenderer.new().height($b)
	End for each
	$s+=This.label(523; 778; "Page "+String($n)+" of "+String($count); 7.5; $mute; "text-anchor=\"end\"")
	return $s+"</g></g></svg>"

// Places one drawing inside another, centred in the given box
Function nest($svg : Text; $x : Real; $y : Real; $w : Real; $h : Real) : Text
	var $sw; $sh; $k : Real
	var $inner : Text
	$sw:=Num(Substring($svg; Position("width=\""; $svg)+7; 8); ".")
	$sh:=Num(Substring($svg; Position("height=\""; $svg)+8; 8); ".")
	If (($sw<=0) || ($sh<=0))
		return ""
	End if
	$k:=This.f.least($w/$sw; $h/$sh)
	$inner:=Substring($svg; Position(">"; $svg)+1)
	$inner:=Substring($inner; 1; Length($inner)-6)
	return "<g transform=\"translate("+This.f.n($x+(($w-($sw*$k))/2))+" "+This.f.n($y+(($h-($sh*$k))/2))+") scale("+Replace string(String(Round($k; 4); "&xml"); ","; ".")+")\">"+$inner+"</g>"

// Title-page artwork: a lit stage seen from the back of the stalls
Function proscenium($color : Text) : Text
	var $s : Text
	var $i : Integer
	$s:=This.open(523; 330)
	$s+=This.rect(0; 0; 523; 330; "#2B0A13"; "")
	$s+=This.rect(96; 60; 331; 206; "#130609"; "")
	$s+="<path d=\"M190 60 L130 262 H300 Z\" fill=\"#F6B34E\" opacity=\"0.22\"/><path d=\"M335 60 L230 262 H400 Z\" fill=\"#F8D9A0\" opacity=\"0.2\"/>"
	$s+="<ellipse cx=\"262\" cy=\"256\" rx=\"112\" ry=\"13\" fill=\"#F6B34E\" opacity=\"0.55\"/>"
	$s+="<path d=\"M236 254 V168 h52 V254 M228 168 L262 138 L296 168 Z\" fill=\""+$color+"\" stroke=\"#F8D9A0\" stroke-width=\"2\"/>"
	For ($i; 0; 5)
		$s+="<path d=\"M"+String(60+($i*9))+" 44 Q"+String(68+($i*7))+" 160 "+String(56+($i*7))+" 282\" fill=\"none\" stroke=\"#8C1D38\" stroke-width=\"9\"/>"
		$s+="<path d=\"M"+String(463-($i*9))+" 44 Q"+String(455-($i*7))+" 160 "+String(467-($i*7))+" 282\" fill=\"none\" stroke=\"#8C1D38\" stroke-width=\"9\"/>"
	End for
	For ($i; 0; 6)
		$s+="<path d=\"M"+String(52+($i*60))+" 38 q30 52 60 0 Z\" fill=\"#A82A48\"/>"
	End for
	$s+=This.rect(40; 26; 443; 14; "#C2761A"; "rx=\"3\"")+This.rect(40; 266; 443; 10; "#C2761A"; "rx=\"3\"")
	For ($i; 0; 11)
		$s+=This.circle(66+($i*35.5); 284; 4; "#F8D9A0"; "")
	End for
	For ($i; 0; 13)
		$s+=This.circle(24+($i*36.5); 322; 15; "#150508"; "")
	End for
	return $s+"</svg>"

// ------------------------------------------------------------- small parts
// Clickable filter chips
Function chips($items : Collection; $active : Object; $w : Integer; $h : Integer) : Text
	var $s; $t : Text
	var $o : Object
	var $x; $y; $cw : Real
	var $on : Boolean
	$s:=This.open($w; $h)
	For each ($o; $items)
		$t:=$o.label+"  "+String($o.count)
		$cw:=(Length($t)*6.1)+18
		If (($x+$cw)>$w)
			$x:=0
			$y+=28
		End if
		$on:=($active#Null) && ($active.label=$o.label)
		$s+=This.rect($x+1; $y+1; $cw-2; 22; $on ? This.c.accent : This.c.alt; "rx=\"11\" stroke=\""+This.c.line+"\"")
		$s+=This.label($x+($cw/2); $y+16; $t; 11; $on ? This.c.card : This.c.text; "text-anchor=\"middle\"")
		$s+=This.hot($x; $y; $cw; 24; "fc-"+$o.key+"-"+$o.label)
		$x+=$cw+6
	End for each
	return $s+"</svg>"

// The current theme at a glance, light and dark
Function palette($theme : cs.Theme; $w : Integer; $h : Integer) : Text
	var $s; $family; $name : Text
	var $p : Object
	var $i; $r : Integer
	var $x; $y : Real
	var $dark : Boolean
	$s:=This.open($w; $h)
	For each ($family; $theme.families())
		For each ($dark; [False; True])
			$p:=$theme.palette($family; $dark)
			$x:=$dark ? 200 : 0
			$y:=$r*60
			$s+=This.rect($x+1; $y+1; 190; 52; $p.bg; "rx=\"6\" stroke=\""+($p.name=$theme.name ? This.c.accent : This.c.line)+"\" stroke-width=\""+($p.name=$theme.name ? "3" : "1")+"\"")
			$s+=This.rect($x+8; $y+8; 176; 12; $p.bar; "rx=\"3\"")
			$s+=This.label($x+10; $y+42; $p.name; 11.5; $p.text; "font-weight=\"bold\"")
			$i:=0
			For each ($name; ["good"; "warn"; "bad"])
				$s+=This.circle($x+140+($i*16); $y+38; 5.5; $p[$name]; "")
				$i+=1
			End for each
		End for each
		$r+=1
	End for each
	return $s+"</svg>"
