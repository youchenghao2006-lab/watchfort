extends RefCounted

const Foes = preload("res://foes.gd")
const Orders = preload("res://target_orders.gd")
const Folio = preload("res://folio_art.gd")
const FLAME = preload("res://art/towers/lamp_flame.png")
const CONTACT = preload("res://tide_patterns.gd").LAMP_CONTACT
const AFTERGLOW := .82

var last_cast: Dictionary = {}

func record(board, site: int, shots: Array[Dictionary], party: Dictionary, to_shield:bool=false) -> void:
	var order: int = board.towers[site].get("order",0)
	var front := shots[0]
	var reason := "领头"
	if to_shield:
		reason="应盾"
	elif order==1 and front.heavy:
		reason="重墨"
	elif order==2 and not party.is_empty() and Orders.blocks(front,party):
		reason="护函" if board.mode=="reed_mail" else "护送"
	elif order==2 and Orders.obstructs_convoy(front,board.caravan):
		reason="让路"
	last_cast[site] = {"time":board.elapsed,"order":order,"reason":reason,"shots":shots}

func visible_cast(board) -> Dictionary:
	if board.phase!="running" or board.coverage_suspended: return {}
	var cast: Dictionary = last_cast.get(board.selected,{})
	if cast.is_empty(): return {}
	var tower: Dictionary = board.towers[board.selected]
	var age: float = board.elapsed-float(cast.time)
	if tower.get("kind",-1)!=0 or tower.get("order",0)!=cast.order or age<CONTACT or age>=AFTERGLOW: return {}
	return cast

func paint(board) -> void:
	var cast := visible_cast(board)
	if cast.is_empty(): return
	var shots: Array = cast.shots
	var age: float = board.elapsed-float(cast.time)
	for i in shots.size():
		var ink: Dictionary = shots[i]
		var present: bool = board.shadows.has(ink)
		var until := AFTERGLOW if present else .36
		if age>=until: continue
		var opacity := (1.0-smoothstep(until-.19,until,age))*smoothstep(CONTACT,.12,age)
		var foot: Vector2 = ink.p
		var radius := 12.5 if i==0 else 8.0
		var glow := Color("#ffe8ac",opacity)
		for side in [0.0,PI]:
			board.draw_arc(foot+Vector2(0,1),radius,side+.23,side+1.33,12,Color("#5c4033",opacity),3.1,true)
			board.draw_arc(foot+Vector2(0,1),radius,side+.23,side+1.33,12,glow,1.5,true)
		var note := "%s · %s"%[cast.reason,Foes.NAMES[ink.kind]] if i==0 else "副芯"
		var type_size := 15 if i==0 else 14
		var width := ceilf(Folio.TYPE.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,type_size).x)+21
		var high: float = foot.y-Foes.TOP_HEIGHT[ink.kind]*Foes.FIELD_SCALE
		var bounds: Rect2 = board.FIELD
		var right: bool = foot.x+width+15 < bounds.end.x
		if i!=0:
			right = foot.x-width-14 < bounds.position.x
			high = foot.y+1
		var left := clampf(foot.x+11 if right else foot.x-11-width,bounds.position.x+2,bounds.end.x-width-2)
		var y := clampf(high+5 if i!=0 else high-18,bounds.position.y+2,bounds.end.y-24)
		var slip := Rect2(left,y,width,22)
		board.draw_line(Vector2(foot.x,high),Vector2(left if right else slip.end.x,y+15),Color("#ffda8e",opacity),1.3,true)
		board.draw_texture_rect_region(Folio.CLOTH_ART,slip,Rect2(Vector2(180,110),Vector2(260,39)),Color(1,1,1,opacity))
		board.draw_texture_rect(FLAME,Rect2(slip.position+Vector2(3,2),Vector2(12,17)),false,Color(1,1,1,opacity))
		board.draw_string(Folio.TYPE,slip.position+Vector2(17,16),note,HORIZONTAL_ALIGNMENT_LEFT,-1,type_size,glow)
