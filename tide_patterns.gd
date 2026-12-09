extends RefCounted

const TowerPlate=preload("res://painted_towers.gd")
const SPLIT_RADIUS := 55.0
const SPLIT_POWER := 0.72
const LAMP_CONTACT := .045
const Foes = preload("res://foes.gd")

static func gap_after(wave:int, launched:int) -> float:
	if wave==1: return 0.45 if launched%2==1 else 2.35
	return 1.55 if wave==0 else 1.25

static func shine(board, index:int, first:Dictionary, named_party:Dictionary={},to_shield:bool=false) -> void:
	var tower:Dictionary=board.towers[index]
	var split:bool=tower.get("split",false) and int(tower.level)==2
	var origin:Vector2=board.slots[index]
	var shots:Array[Dictionary]=[first]
	if split:
		var reach_squared:float=pow(board.reach_at(index),2)
		var nearest:=SPLIT_RADIUS*SPLIT_RADIUS
		var other:Dictionary={}
		for ink:Dictionary in board.shadows:
			if is_same(ink, first) or origin.distance_squared_to(ink.p)>reach_squared: continue
			var distance:float=Vector2(first.p).distance_squared_to(ink.p)
			if distance<=nearest:
				nearest=distance
				other=ink
		if not other.is_empty(): shots.append(other)
	board.lamp_watch.record(board,index,shots,named_party,to_shield)
	var base:=1.38 if int(tower.level)==1 else 2.05
	if split: base*=SPLIT_POWER
	for n in shots.size():
		var target:=shots[n]
		var damage:=base
		if target.slow>0 and board.has_link(index,1):
			damage+=board.CLOCK_DAMAGE
			board._link_pulse(index,1)
		if board.has_link(index,2) and origin.distance_to(target.p)>board._base_reach(0,int(tower.level)):
			board._link_pulse(index,2)
		var wick:=TowerPlate.lamp_wick(origin,int(tower.level),n==1)
		board._aimed_effect("ray",wick,target,.21,LAMP_CONTACT)
		Foes.hurt(board,target,damage,"light",wick,LAMP_CONTACT,index)
