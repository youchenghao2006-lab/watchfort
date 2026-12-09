extends RefCounted

const NAMES := ["领头优先", "重墨优先", "护送优先"]

static func blocks(ink:Dictionary, carrier:Dictionary,ignore_guard:bool=false) -> bool:
	if ink.get("flying",false) or (ink.get("guard_held",false) and not ignore_guard): return false
	var gap:=float(ink.s)-float(carrier.s)
	if ink.get("lane",0)!=carrier.get("lane",0):
		if not ink.has("edge") or not carrier.has("edge"): return false
		if ink.edge==carrier.edge: gap=float(ink.edge_s)-float(carrier.edge_s)
		elif ink.edge==carrier.next_edge: gap=float(carrier.edge_left)+float(ink.edge_s)
		elif ink.next_edge==carrier.edge: gap=-float(ink.edge_left)-float(carrier.edge_s)
		else: return false
	return gap>=-1.0 and gap<=26.0

static func ahead(candidate:Dictionary,current:Dictionary) -> bool:
	if candidate.has("road_left") and current.has("road_left") and candidate.get("lane",0)!=current.get("lane",0):
		return candidate.road_left<current.road_left
	return candidate.s>current.s

static func obstructs_convoy(ink:Dictionary, caravan:Array) -> bool:
	for carrier:Dictionary in caravan:
		if blocks(ink,carrier): return true
	return false

static func prefer(candidate:Dictionary, current:Dictionary, mode:int, caravan:Array, named_party:Dictionary={}) -> bool:
	if current.is_empty(): return true
	match mode:
		1:
			if candidate.heavy!=current.heavy: return candidate.heavy
		2:
			if not named_party.is_empty():
				var blocks_named:=blocks(candidate,named_party)
				if blocks_named!=blocks(current,named_party): return blocks_named
			var candidate_blocks:=obstructs_convoy(candidate,caravan)
			if candidate_blocks!=obstructs_convoy(current,caravan): return candidate_blocks
	return ahead(candidate,current)
