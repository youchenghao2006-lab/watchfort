extends RefCounted
signal shoes_tried
## A trial belongs to the second real household, at the north road's bench.
## Crossing each of three paving joints plants one foot. Towers never award steps.
const Roads=preload("res://route_network.gd")
const PARTY:=1
const FIRST_STONE:=Vector2(175,432)
const JOINTS:=[Vector2(167,433),Vector2(158,434),Vector2(150,433)]
const WATCH_LENGTH:=52.0
const PACE:=8.3
const LOWER_TIME:=.82
const RETURN_TIME:=.72
const MAX_STOP:=12.0

var status:="waiting"
var steps:=0
var interrupted:=false
var held:=false
var close_ink:=false
var started:=0.0
var finished_at:=0.0
var lower:=0.0
var returning:=0.0
var sole:=FIRST_STONE
var returned_from:=FIRST_STONE
var landed:PackedVector2Array=PackedVector2Array()

func snapshot() -> Dictionary:
	return {"party_id":PARTY,"status":status,"steps":steps,"interrupted":interrupted}

func enter(board,carrier:Dictionary,before:float) -> void:
	if status!="waiting" or carrier.id!=PARTY or carrier.lane!=Roads.SHOE_BENCH_LANE: return
	if before>Roads.SHOE_BENCH_AT or carrier.s<Roads.SHOE_BENCH_AT: return
	if board.remaining==0:
		status="missed"
	else:
		carrier.s=Roads.SHOE_BENCH_AT
		carrier.waiting=true
		started=board.elapsed
		status="trying"
		held=true
	board.changed.emit()

func hold(board,dt:float) -> void:
	if not held: return
	if status!="trying":
		returning+=dt
		if returning>=RETURN_TIME: held=false
		return
	var live:=false
	var ink_here:=false
	for ink:Dictionary in board.shadows:
		if ink.hp<=0.0: continue
		live=true
		if ink.lane==Roads.SHOE_BENCH_LANE and not ink.get("flying",false) and absf(ink.s-Roads.SHOE_BENCH_AT)<=WATCH_LENGTH:
			ink_here=true
			break
	if board.elapsed-started>=MAX_STOP or board.remaining==0:
		_depart(board,"missed")
		return
	if close_ink!=ink_here:
		close_ink=ink_here
		if close_ink and lower>=LOWER_TIME: interrupted=true
		board.changed.emit()
	var lowering:=minf(dt,LOWER_TIME-lower)
	lower+=lowering
	if ink_here and lower>=LOWER_TIME: interrupted=true
	if lower<LOWER_TIME or not live or ink_here: return
	var walk:=PACE*(dt-lowering)
	while steps<JOINTS.size() and walk>0.00001:
		var joint:Vector2=JOINTS[steps]
		var stride:=sole.distance_to(joint)
		sole=sole.move_toward(joint,walk)
		if walk<stride: break
		walk-=stride
		landed.append(sole)
		steps+=1
		if steps==JOINTS.size(): _depart(board,"fitted")
		else: board.changed.emit()

func _depart(board,outcome:String) -> void:
	status=outcome
	finished_at=board.elapsed
	close_ink=false
	returned_from=sole
	board.changed.emit()
	if status=="fitted": shoes_tried.emit()

func settle(id:int,inside:bool) -> void:
	if id!=PARTY: return
	if not inside and status in ["waiting","trying"]: status="missed"
	held=false

func note(clock:float) -> String:
	match status:
		"waiting": return "阿禾　／　我在北边平桥的鞋凳旁等第二户。守住凳前这段路，让阿满的妹妹自己走几步。"
		"trying":
			if close_ink: return "阿满　／　先站稳，桥头有墨过来了。等它走开，再把那只脚放下。"
			if steps==0: return "阿禾　／　来，扶着你哥的袖口，试着走到凳子那头。"
			return "阿禾　／　慢慢走。我看见了，左脚迈出去，你右边的鞋跟就往上抬。"
		"fitted":
			if clock-finished_at>6.0: return "阿禾　／　右脚的纸样上有了记号。前头还有一路人没走完。"
			var words:Array=preload("res://shoe_lane_story.gd").SHOE_LINES.fit_field
			return "%s　／　%s"%[words[0],words[1]]
	return "阿禾　／　先送人进门。我把这双鞋搁在凳子底下，下回再让她走给我看。"
