extends RefCounted
## One brief request to a neighboring lamp; the wick keeps its own firing time.

var _ticket:Dictionary={}
var _last:Dictionary={}
const CONTACT:=preload("res://tide_patterns.gd").LAMP_CONTACT
const RIM_TIME:=.36

func rim_phase(board,site:int,ordinal:int) -> float:
	var receipt:Dictionary=_last.get(Vector2i(site,ordinal),{})
	if receipt.is_empty(): return -1.0
	var age:float=board.elapsed-float(receipt.time)-CONTACT
	return age/RIM_TIME if age>=0.0 and age<RIM_TIME else -1.0

func reset() -> void:
	_ticket.clear()
	_last.clear()

func _lamp_ready(board,site:int,lamp:int,ink:Dictionary) -> bool:
	if lamp not in board.neighbors[site]: return false
	var tower:Dictionary=board.towers[lamp]
	return tower.get("kind",-1)==0 and tower.get("order",0)!=2 and board.construction_progress(lamp)>=1.0 and Vector2(board.slots[lamp]).distance_squared_to(ink.p)<=pow(board.reach_at(lamp),2)

func _live_ticket(board) -> Dictionary:
	if _ticket.is_empty(): return {}
	var ink:Dictionary=board.garrison.held_target(board,_ticket.site,_ticket.ordinal)
	if ink.is_empty() or ink.id!=_ticket.enemy_id: return {}
	return ink if _lamp_ready(board,_ticket.site,_ticket.lamp,ink) else {}

func release_invalid(board) -> void:
	if not _ticket.is_empty() and _live_ticket(board).is_empty():
		_ticket={}
		board.changed.emit()

func offer(board,site:int,ordinal:int) -> Dictionary:
	var last:Dictionary=_last.get(Vector2i(site,ordinal),{})
	var result:={"can_request":false,"pending":false,"lamp":-1,"reason":"","last":last.duplicate()}
	if board.phase!="running":
		result.reason="等开更，守卒接住来墨时可借灯。"
		return result
	if not _ticket.is_empty() and not _live_ticket(board).is_empty():
		result.pending=_ticket.site==site and _ticket.ordinal==ordinal
		result.lamp=_ticket.lamp
		result.reason="第%d台已领签，等主芯下一照。" % (_ticket.lamp+1) if result.pending else "另一名守卒的灯签还在等应。"
		return result
	var ink:Dictionary=board.garrison.held_target(board,site,ordinal)
	if ink.is_empty():
		result.reason="等这名守卒接稳盾前的墨影。"
		return result
	var nearest:=INF
	var has_lamp:=false
	var complete:=false
	var unreserved:=false
	for lamp:int in board.neighbors[site]:
		var tower:Dictionary=board.towers[lamp]
		if tower.get("kind",-1)!=0: continue
		has_lamp=true
		if board.construction_progress(lamp)<1.0: continue
		complete=true
		if tower.get("order",0)==2: continue
		unreserved=true
		if not _lamp_ready(board,site,lamp,ink): continue
		var distance:=Vector2(board.slots[lamp]).distance_squared_to(ink.p)
		# Neighbor lists follow site number, so a tie keeps the lower number.
		if distance<nearest:
			nearest=distance
			result.lamp=lamp
	if result.lamp>=0:
		result.can_request=true
		result.reason="可借第%d台主芯照这道墨。" % (result.lamp+1)
	elif not has_lamp: result.reason="兵营的邻台还没有照灯。"
	elif not complete: result.reason="邻台照灯仍在搭建。"
	elif not unreserved: result.reason="邻灯正奉护送令，须留灯照队。"
	else: result.reason="盾前这道墨在邻灯射程外。"
	return result

func request(board,site:int,ordinal:int) -> bool:
	var option:=offer(board,site,ordinal)
	if not option.can_request: return false
	var ink:Dictionary=board.garrison.held_target(board,site,ordinal)
	_ticket={"site":site,"ordinal":ordinal,"lamp":option.lamp,"enemy_id":ink.id}
	board.changed.emit()
	return true

func cancel(board,site:int,ordinal:int) -> bool:
	if _ticket.is_empty() or _ticket.site!=site or _ticket.ordinal!=ordinal: return false
	_ticket={}
	board.changed.emit()
	return true

# Called only when this particular wick is already due to fire. Leave the
# main lamp routine in charge of damage, visual contact and its second wick.
func take(board,lamp:int) -> Dictionary:
	if _ticket.is_empty() or _ticket.lamp!=lamp: return {}
	var ink:=_live_ticket(board)
	var ticket:=_ticket
	_ticket={}
	if not ink.is_empty():
		ticket.merge({"enemy_kind":ink.kind,"enemy_lane":ink.lane,"time":board.elapsed})
		_last[Vector2i(ticket.site,ticket.ordinal)]=ticket
	return ink
