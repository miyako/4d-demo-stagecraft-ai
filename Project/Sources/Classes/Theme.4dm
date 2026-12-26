// Every screen colour comes from here. Printed documents use Scenic's fixed ink palette instead.
property name : Text
property dark : Boolean
property c : Object

Class constructor($family : Text; $appearance : Text; $accent : Text)
	Case of
		: ($appearance="dark")
			This.dark:=True
		: ($appearance="light")
			This.dark:=False
		Else
			This.dark:=(Get Application color scheme="dark")
	End case
	This.c:=This.palette($family; This.dark)
	This.name:=This.c.name
	This.c.accent:=This.accentColor($accent; This.dark)

Function families() : Collection
	return ["velvet"; "harbour"; "ghostlight"]

Function accents() : Collection
	return ["footlight"; "rose"; "steel"; "green"]

Function palette($family : Text; $dark : Boolean) : Object
	Case of
		: ($family="harbour")
			If ($dark)
				return {name: "Night boat"; bg: "#0D1518"; bar: "#071D22"; barText: "#EAF4F3"; barMuted: "#8FB0B1"; strip: "#0A1113"; card: "#152124"; line: "#2A3C40"; text: "#E7F1F0"; muted: "#90A7A8"; alt: "#19282B"; good: "#5CCB97"; warn: "#F0BC55"; bad: "#FF7F73"; land: "#21353A"; sea: "#0A1215"}
			End if
			return {name: "Matinee"; bg: "#EEF3F2"; bar: "#0E3F46"; barText: "#F4FAF9"; barMuted: "#A5C6C7"; strip: "#E2EAE9"; card: "#FFFFFF"; line: "#CFDCDB"; text: "#12282B"; muted: "#5A7072"; alt: "#F5F9F8"; good: "#1F7F58"; warn: "#925B05"; bad: "#B8382E"; land: "#D3E0D3"; sea: "#EDF4F6"}
		: ($family="ghostlight")
			If ($dark)
				return {name: "Ghostlight"; bg: "#111214"; bar: "#08090A"; barText: "#F1F1EE"; barMuted: "#9C9D9B"; strip: "#0C0D0E"; card: "#1B1C1F"; line: "#34363A"; text: "#EFEFEB"; muted: "#A0A19E"; alt: "#212226"; good: "#69C98F"; warn: "#F1C15C"; bad: "#FF8073"; land: "#2B2D30"; sea: "#101113"}
			End if
			return {name: "Rehearsal room"; bg: "#F2F2EF"; bar: "#2A2C2F"; barText: "#F7F7F4"; barMuted: "#B4B5B1"; strip: "#E6E6E1"; card: "#FFFFFF"; line: "#D8D8D2"; text: "#1E1F21"; muted: "#666763"; alt: "#F7F7F4"; good: "#2B7D50"; warn: "#8F5C08"; bad: "#B53A2E"; land: "#DDDDD2"; sea: "#F0F2F3"}
	End case
	If ($dark)
		return {name: "Blackout"; bg: "#141012"; bar: "#2B0A13"; barText: "#FBF1EA"; barMuted: "#C39A9C"; strip: "#0E0B0C"; card: "#1F191B"; line: "#3C3134"; text: "#F5ECE6"; muted: "#A99794"; alt: "#271F22"; good: "#63C98F"; warn: "#F3BC55"; bad: "#FF7E72"; land: "#362A2A"; sea: "#110E10"}
	End if
	return {name: "House lights"; bg: "#F4EDE3"; bar: "#561325"; barText: "#FFF6EC"; barMuted: "#D9A9AC"; strip: "#EADFD1"; card: "#FFFCF7"; line: "#E0D3C2"; text: "#2B1A1D"; muted: "#786560"; alt: "#FAF4EA"; good: "#2F7D54"; warn: "#935A07"; bad: "#B4352B"; land: "#E3D6BF"; sea: "#F3F1EC"}

Function accentColor($accent : Text; $dark : Boolean) : Text
	Case of
		: ($accent="rose")
			return $dark ? "#FF8399" : "#B93456"
		: ($accent="steel")
			return $dark ? "#7DB8EE" : "#2B69A0"
		: ($accent="green")
			return $dark ? "#6CCB9B" : "#2B7552"
	End case
	return $dark ? "#F6B34E" : "#C2761A"

Function rgb($hex : Text) : Integer
	var $i; $v : Integer
	For ($i; 2; 7)
		$v:=($v*16)+(Position($hex[[$i]]; "0123456789ABCDEF")-1)
	End for
	return $v

// Object names carry their role: bg_, bar_, strip_, card_ (panels), t_ (text), m_ (muted), a_ (accent),
// s_ (text on the bar), in_ (inputs), box_ (the box around an input), lb_ (list boxes).
Function apply()
	ARRAY TEXT($names; 0)
	var $i : Integer
	var $n; $role : Text
	var $none : Integer
	$none:=Background color none
	FORM GET OBJECTS($names; Form all pages)
	For ($i; 1; Size of array($names))
		$n:=$names{$i}
		$role:=Substring($n; 1; Position("_"; $n))
		Case of
			: ($role="bg_")
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.bg); This.rgb(This.c.bg))
			: ($role="bar_")
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.bar); This.rgb(This.c.bar))
			: ($role="strip_")
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.strip); This.rgb(This.c.strip))
			: ($role="card_")
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.line); This.rgb(This.c.card))
			: ($role="t_")
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.text); $none)
			: ($role="m_")
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.muted); $none)
			: ($role="a_")
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.accent); $none)
			: ($role="s_")
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.barText); $none)
			: ($role="in_")
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.text); This.rgb(This.c.card))
			: ($role="box_")
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.muted); This.rgb(This.c.card))
			: ($role="lb_")
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.text); This.rgb(This.c.card); This.rgb(This.c.alt))
		End case
	End for
