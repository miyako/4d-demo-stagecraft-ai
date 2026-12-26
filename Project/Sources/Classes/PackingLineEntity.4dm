Class extends Entity

Function get shortfall() : Integer
	var $n : Integer:=This.qtyRequired-(This.qtyAllocated+This.qtyHired)
	return $n>0 ? $n : 0
