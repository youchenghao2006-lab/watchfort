extends RefCounted

const FinalRegister:=preload("res://final_register.gd")

static func filed(progress:Dictionary) -> Array:
	if progress.get("contract_edition")!=1: return []
	# The final register checks the route, the current chapter and stage, and
	# reconciles total arrivals and the last party across both receipt sources.
	var summary:=FinalRegister.record(progress)
	if summary.is_empty(): return []
	var roll:Array=[]
	var result:Dictionary=progress.get("result",{})
	var chapter:Dictionary=progress.get("watch_counts",{}).get("2",{})
	for receipt:Dictionary in [result,chapter]:
		if receipt.is_empty(): continue
		if receipt.get("wave",2)!=2 or receipt.get("phase","won")!="won": return []
		if not receipt.has("gate_roll"): continue
		var entries=receipt.gate_roll
		if not entries is Array or entries.size()!=summary.saved+summary.missed: return []
		if entries.count("arrived")!=summary.saved or entries.count("scattered")!=summary.missed: return []
		var party=receipt.get("final_party")
		if not party is Dictionary or entries.back()!=party.get("status"): return []
		if is_same(receipt,result) and receipt.get("phase")!="won": return []
		if not roll.is_empty() and roll!=entries: return []
		roll=entries
	return roll.duplicate()
