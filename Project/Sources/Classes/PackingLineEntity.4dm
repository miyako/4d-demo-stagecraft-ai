Class extends Entity

Function get shortfall() : Integer
	var $n : Integer:=This.qtyRequired-(This.qtyAllocated+This.qtyHired)
	return $n>0 ? $n : 0

// Weight and volume of one piece. A loaded truck keeps the figures it was loaded with.
Function get isFrozen() : Boolean
	return (This.unitWeight#0) || (This.unitVolume#0)

Function get weightEach() : Real
	return This.isFrozen ? This.unitWeight : This.asset.weightKg

Function get volumeEach() : Real
	return This.isFrozen ? This.unitVolume : This.asset.volumeM3
