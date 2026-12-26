// Distances, driving time, journeys between venues and company accommodation.
shared singleton Class constructor()

// Great-circle distance in km
Function crow($lat1 : Real; $lon1 : Real; $lat2 : Real; $lon2 : Real) : Real
	var $r; $a; $dLat; $dLon : Real
	$r:=Pi/180
	$dLat:=($lat2-$lat1)*$r
	$dLon:=($lon2-$lon1)*$r
	$a:=(Sin($dLat/2)^2)+(Cos($lat1*$r)*Cos($lat2*$r)*(Sin($dLon/2)^2))
	If ($a>=1)
		return Pi*6371
	End if
	return 2*6371*Arctan(Square root($a)/Square root(1-$a))

Function landmass($country : Text) : Text
	return ["GB"; "IE"].indexOf($country)>=0 ? $country : "EU"

// Road estimate: 25% over the great circle, trucks average 65 km/h, a sea crossing adds 7 hours,
// and drivers rest 11 hours after every 9 at the wheel.
Function leg($from : cs.VenueEntity; $to : cs.VenueEntity) : Object
	var $o : Object:={km: 0; hours: 0; crossing: False; elapsed: 0}
	If (($from=Null) || ($to=Null))
		return $o
	End if
	$o.km:=Round(This.crow($from.latitude; $from.longitude; $to.latitude; $to.longitude)*1.25; 0)
	$o.hours:=Round($o.km/65; 1)
	$o.crossing:=(This.landmass($from.country)#This.landmass($to.country))
	$o.elapsed:=$o.hours+($o.crossing ? 7 : 0)+(Int(($o.hours-0.01)/9)*11)
	return $o

// The live booking of the same production on either side of a date range
Function neighbour($productionID : Integer; $startsOn : Date; $endsOn : Date; $before : Boolean; $exceptID : Integer) : cs.BookingEntity
	var $live : Collection:=["confirmed"; "played"; "settled"]
	If ($before)
		return ds.Booking.query("productionID = :1 and status in :2 and endsOn < :3 and ID # :4 order by endsOn desc"; $productionID; $live; $startsOn; $exceptID).first()
	End if
	return ds.Booking.query("productionID = :1 and status in :2 and startsOn > :3 and ID # :4 order by startsOn asc"; $productionID; $live; $endsOn; $exceptID).first()

// Can the trucks leave one venue after the last show and make the next get-in?
Function feasible($fromVenue : cs.VenueEntity; $fromEnds : Date; $getOut : Integer; $toVenue : cs.VenueEntity; $toStarts : Date) : Object
	var $o : Object:=This.leg($fromVenue; $toVenue)
	$o.gap:=(($toStarts-$fromEnds)*24)+$toVenue.getInFrom-(22.5+$getOut)
	$o.ok:=($o.elapsed<=$o.gap)
	return $o

// Creates or refreshes the inbound journey of a booking
Function planJourney($b : cs.BookingEntity) : cs.JourneyEntity
	var $prev : cs.BookingEntity
	var $j : cs.JourneyEntity
	var $leg : Object
	var $base : cs.VenueEntity
	var $start : Real
	var $days : Integer
	$prev:=This.neighbour($b.productionID; $b.startsOn; $b.endsOn; True; $b.ID)
	$j:=$b.journey
	If ($j=Null)
		$j:=ds.Journey.new()
		$j.booking:=$b
		$j.status:="planned"
	End if
	If (["departed"; "arrived"].indexOf($j.status)>=0)
		return $j
	End if
	$base:=ds.Venue.query("code = :1"; "BASE").first()
	If ($prev#Null)
		$base:=$prev.venue
	End if
	$leg:=This.leg($base; $b.venue)
	$j.fromPlace:=$base.city
	$j.toPlace:=$b.venue.city
	$j.distanceKm:=$leg.km
	$j.driveHours:=$leg.hours
	$j.crossing:=$leg.crossing
	// leave as late as the get-in allows, on the hour
	$start:=$b.venue.getInFrom-$leg.elapsed
	$days:=0
	While ($start<0)
		$start+=24
		$days+=1
	End while
	$j.departOn:=$b.startsOn-$days
	$j.departHour:=Int($start)
	cs.Db.me.save($j)
	return $j

// Trucks follow the tour, so a change of route moves the next booking's journey too.
Function replanAround($b : cs.BookingEntity)
	var $next : cs.BookingEntity
	$next:=This.neighbour($b.productionID; $b.startsOn; $b.endsOn; False; $b.ID)
	If ($next#Null)
		This.planJourney($next)
	End if

Function assignDriver($journeyID : Integer; $personID : Integer) : Object
	return cs.Db.me.atomic(This; This._assignDriver; [$journeyID; $personID])

Function _assignDriver($journeyID : Integer; $personID : Integer) : Object
	var $j : cs.JourneyEntity:=ds.Journey.get($journeyID)
	var $p : 4D.Entity:=ds.Person.get($personID)
	cs.Db.me.require(($j#Null) && ($p#Null); "Choose a journey and a driver.")
	cs.Db.me.require($p.licence#""; $p.name+" does not hold an HGV licence.")
	cs.Db.me.require(Not(cs.CompanyService.me.isAbsent($p.ID; $j.departOn)); $p.name+" is absent on "+cs.Fmt.me.shortDay($j.departOn)+".")
	cs.Db.me.require(ds.Journey.query("driverID = :1 and departOn = :2 and ID # :3 and status # :4"; $p.ID; $j.departOn; $j.ID; "cancelled").length=0; $p.name+" already drives another truck that day.")
	$j.driver:=$p
	cs.Db.me.save($j)
	return {journeyID: $j.ID}

// ------------------------------------------------------------- accommodation
Function headcount($b : cs.BookingEntity) : Integer
	return ds.Contract.query("productionID = :1 and startsOn <= :2 and endsOn >= :3 and status = :4"; $b.productionID; $b.endsOn; $b.startsOn; "signed").length

Function roomNightsNeeded($b : cs.BookingEntity) : Integer
	return This.headcount($b)*($b.endsOn-$b.startsOn+1)

Function roomNightsBooked($b : cs.BookingEntity) : Integer
	var $s : 4D.Entity
	var $n : Integer
	For each ($s; $b.stays.query("status # :1"; "cancelled"))
		$n+=$s.rooms*$s.nights
	End for each
	return $n

Function bookStay($bookingID : Integer; $hotel : Text; $rooms : Integer; $rate : Integer; $source : Text; $osmRef : Text) : Object
	return cs.Db.me.atomic(This; This._bookStay; [$bookingID; $hotel; $rooms; $rate; $source; $osmRef])

Function _bookStay($bookingID : Integer; $hotel : Text; $rooms : Integer; $rate : Integer; $source : Text; $osmRef : Text) : Object
	var $b : cs.BookingEntity:=ds.Booking.get($bookingID)
	var $s; $c : 4D.Entity
	var $need : Integer
	cs.Db.me.require($b#Null; "Choose a booking first.")
	cs.Db.me.require($b.status="confirmed"; "Rooms can be booked once the booking is confirmed.")
	cs.Db.me.require(($hotel#"") && ($rooms>0) && ($rate>0); "Give a hotel, a number of rooms and a nightly rate.")
	$need:=This.roomNightsNeeded($b)-This.roomNightsBooked($b)
	cs.Db.me.require(($rooms*($b.endsOn-$b.startsOn+1))<=$need; "Only "+String($need\($b.endsOn-$b.startsOn+1))+" more rooms are needed for "+$b.venue.city+".")
	$s:=ds.Stay.new()
	$s.booking:=$b
	$s.hotel:=$hotel
	$s.rooms:=$rooms
	$s.nights:=$b.endsOn-$b.startsOn+1
	$s.rate:=$rate
	$s.checkIn:=$b.startsOn
	$s.checkOut:=$b.endsOn+1
	$s.status:="booked"
	$s.source:=$source
	$s.osmRef:=$osmRef
	cs.Db.me.save($s)
	$c:=ds.Cost.new()
	$c.booking:=$b
	$c.category:="Accommodation"
	$c.description:=String($rooms)+" rooms, "+String($s.nights)+" nights, "+$hotel
	$c.amount:=$rooms*$s.nights*$rate
	$c.onDate:=cs.Fmt.me.today()
	$c.dedupeKey:="stay-"+String($s.ID)
	cs.Db.me.save($c)
	cs.Db.me.audit("Booking"; $b.ID; "rooms booked"; ""; ""; $c.description)
	return {stayID: $s.ID}
