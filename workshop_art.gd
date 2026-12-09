extends RefCounted

const REST_AXIS:=Vector2(.89442719,-.44721360)
const TowerPlate=preload("res://painted_towers.gd")
const Orders=preload("res://target_orders.gd")
const Foes=preload("res://foes.gd")
const ACTIONS:=["lamp","bell","","drum","shuttle","chain","wind"]
const WINDUP:=.30

# Only inspect the board in the last fraction of a reload. The projection is
# used solely by the artist. Casting still selects its target at the actual beat.
static func preparation(board,index:int) -> Vector3:
	var remaining:float=board.tower_timers[index]
	if remaining<=0.0 or remaining>WINDUP: return Vector3.ZERO
	var tower:Dictionary=board.towers[index]
	var kind:int=tower.kind
	if kind==7: return Vector3.ZERO
	var amount:=1.0-smoothstep(0.0,WINDUP,remaining)
	if kind==2: return Vector3(0,0,amount)
	var stand:Vector2=board.slots[index]
	var reach:float=board.reach_at(index)
	var front:Dictionary={}
	var order:int=tower.get("order",0) if kind==0 else 0
	for ink:Dictionary in board.shadows:
		if stand.distance_squared_to(ink.p)>reach*reach: continue
		if not Foes.can_hit(ink,ACTIONS[kind]): continue
		if kind in [1,3,6]: return Vector3(0,0,amount)
		if Orders.prefer(ink,front,order,board.caravan): front=ink
	if front.is_empty(): return Vector3.ZERO
	var axis:=(stand-Vector2(0,20)).direction_to(Foes.aim_point(front))
	return Vector3(axis.x,axis.y,amount)

static func shuttle_axis(stand:Vector2,aim:Vector2,tier:int) -> Vector2:
	var direction:=TowerPlate.shuttle_center(stand,tier).direction_to(aim)
	return REST_AXIS if direction.is_zero_approx() else direction

static func shuttle_tip(stand:Vector2,axis:Vector2,tier:int) -> Vector2:
	return TowerPlate.shuttle_center(stand,tier)+axis*(4.5 if tier==2 else 4.0)

static func mast_tip(stand:Vector2,tier:int) -> Vector2:
	return TowerPlate.mast_crown(stand,tier)

static func draw_effect(pen:CanvasItem,e:Dictionary,field:Rect2) -> void:
	preload("res://battle_fx.gd").draw(pen,e,field)
