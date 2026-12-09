extends RefCounted

const Listen := preload("res://crossing_listen.gd")

static func carrier(value:Variant,route:String) -> int:
	var count:=6 if route=="homes" else 3
	if route not in ["homes","books"] or typeof(value) not in [TYPE_INT,TYPE_FLOAT]: return -1
	if not is_finite(value) or value<0 or value>=count or value!=int(value): return -1
	return int(value)

static func _map(progress:Dictionary,field:String) -> Dictionary:
	var entries=progress.get(field)
	return entries if entries is Dictionary else {}

static func confirmed(progress:Dictionary,index:int,route:String) -> int:
	if Listen.key_for(index,route).is_empty(): return -1
	var plans=progress.get("plans",[])
	if not plans is Array or (index<plans.size() and plans[index]!=route): return -1
	if index==progress.get("wave") and progress.get("route","") not in ["",route]: return -1
	var receipt=_map(progress,"watch_counts").get(str(index))
	if not receipt is Dictionary or receipt.get("route")!=route: return -1
	var id:=carrier(receipt.get("crossing_id"),route)
	if id<0: return -1
	if not _supports_arrival(receipt,index,route,id): return -1
	if index==progress.get("wave") and progress.has("result"):
		var result=progress.result
		if not result is Dictionary or result.get("wave",index)!=index or result.get("phase","won")!="won" or result.get("route",route)!=route: return -1
		if receipt.has("saved") and result.has("saved") and receipt.saved!=result.saved: return -1
		if not _supports_arrival(result,index,route,id): return -1
	return id

static func _supports_arrival(receipt:Dictionary,index:int,route:String,id:int) -> bool:
	var total:=6 if route=="homes" else 3
	if receipt.get("route_total",total)!=total: return false
	if receipt.has("saved"):
		var saved=receipt.saved
		if typeof(saved) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(saved) or saved<=0 or saved>total or saved!=int(saved): return false
		if receipt.has("missed") and receipt.missed!=total-saved: return false
	if receipt.has("final_party"):
		var party=receipt.final_party
		return party is Dictionary and index==2 and id==total-1 and party.get("id")==id and party.get("status")=="arrived"
	return true

# The integer in crossing_seals stays readable by previous editions. Alongside
# that first manual seal we keep only its provenance and the current signed reply.
# A carrier number can recur after a rewind; the live or completed watch must
# supply its own arrival independently of either impression.
static func page(progress:Dictionary,index:int,route:String,arrival:int) -> Dictionary:
	var result:={"memory_id":-1,"memory_kind":"none","current_id":-1,"current_inked":false}
	var key:=Listen.key_for(index,route)
	if key.is_empty(): return result
	result.current_id=carrier(arrival,route)
	var first:=carrier(_map(progress,"crossing_seals").get(key),route)
	if first<0: return result
	var marks=_map(progress,"crossing_imprints").get(key)
	var origin:="undated"
	if marks is Dictionary and marks.get("prior") in ["none","earlier","undated"]:
		origin=marks.prior
		var fresh:=carrier(marks.get("current_id"),route)
		result.current_inked=fresh>=0 and fresh==result.current_id
		if origin=="none" and (not result.current_inked or fresh!=first):
			origin="undated"
			result.current_inked=false
	if origin!="none":
		result.memory_id=first
		result.memory_kind=origin
	return result

static func stamp(progress:Dictionary,index:int,route:String,arrival:int,signer:int) -> bool:
	var page_now:=page(progress,index,route,arrival)
	if signer<0 or page_now.current_id!=signer or page_now.current_inked: return false
	var key:=Listen.key_for(index,route)
	var first_marks:=_map(progress,"crossing_seals")
	if page_now.memory_id<0: first_marks[key]=signer
	progress.crossing_seals=first_marks
	var marks:=_map(progress,"crossing_imprints")
	marks[key]={"prior":page_now.memory_kind,"current_id":signer}
	progress.crossing_imprints=marks
	return true

static func retire(progress:Dictionary,index:int,route:String) -> bool:
	var key:=Listen.key_for(index,route)
	var marks=_map(progress,"crossing_imprints").get(key)
	if key.is_empty() or not marks is Dictionary or carrier(marks.get("current_id"),route)<0: return false
	if carrier(_map(progress,"crossing_seals").get(key),route)<0: return false
	if marks.get("prior")=="none": marks.prior="earlier"
	marks.current_id=-1
	return true
