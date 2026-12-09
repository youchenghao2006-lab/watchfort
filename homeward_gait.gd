extends RefCounted

const FAR:=240.0
const NEAR:=90.0

static func phase(distance:float,id:int) -> float:
	return distance*.23+id*1.7

static func rearmost(caravan:Array) -> Dictionary:
	var tail:Dictionary={}
	for party:Dictionary in caravan:
		if tail.is_empty() or party.road_left>tail.road_left or (party.road_left==tail.road_left and party.id>tail.id):
			tail=party
	return tail

static func planted_side(before:float,party:Dictionary,hurry:bool) -> int:
	var left:=float(party.road_left)
	if left>=FAR or left<=0.0 or before>=float(party.s): return -1
	# The painted ankle settles when its cosine crosses zero. Leave space
	# between audible contacts; odd strides keep alternating the planted shoe.
	var now:=phase(party.s,party.id)
	var mark:=floori((now-PI*.5)/PI)
	if mark%(7 if hurry else 3)!=0: return -1
	var contact:=mark*PI+PI*.5
	if phase(before,party.id)>=contact or left+(now-contact)/.23>=FAR: return -1
	return posmod(mark,2)

static func strength(road_left:float) -> float:
	return 1.0-smoothstep(NEAR,FAR,road_left)
