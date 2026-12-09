extends Control

enum Shot { RIVER, TABLE, CHEST }
enum Actor { AYAN, AYING, TAO, ZHOU }
enum Block { LANDING, REGISTER, RECOGNITION, INK, PLANK, HOME, BOOKS, FROM_THE_BOAT }

const FRAME := Vector2(1280, 720)
const GROUND := preload("res://art/prologue/quay.webp")
const POSES := [
	[preload("res://art/prologue/ayan.png"), preload("res://art/prologue/ayan_reply.png")],
	[preload("res://art/prologue/aying.png"), preload("res://art/prologue/aying_reply.png")],
	[preload("res://art/prologue/tao.png"), preload("res://art/prologue/tao_reply.png")],
	[preload("res://art/prologue/zhou.png"), preload("res://art/prologue/zhou_reply.png")],
]
const TURNED_POSES := {
	Actor.AYING: [preload("res://art/prologue/aying_right.png"), preload("res://art/prologue/aying_right_reply.png")],
	Actor.TAO: [preload("res://art/prologue/tao_right.png"), preload("res://art/prologue/tao_right_reply.png")],
}
const TILE := preload("res://art/quay_register.webp")
const RUBBING := preload("res://art/quay_rubbing.webp")
const PROP_REGIONS := [Rect2(487, 359, 602, 339), Rect2(552, 392, 700, 394)]
const FIGURE_HEIGHT := [358.0, 380.0, 334.0, 374.0]

class Performer:
	var base: Texture2D
	var alternate: Texture2D
	var position := Vector2.ZERO
	var destination := Vector2.ZERO
	var scale := 1.0
	var target_scale := 1.0
	var visibility := 0.0
	var onstage := false
	var reply := false
	var pose_mix := 0.0
	var mirrored := false
	var target_mirror := false
	var turn_visibility := 1.0
	var attention := 0.0
	var gesture_time := 4.0
	var gesture_strength := 0.0

var cast: Array[Performer] = []
var shot := -1
var speaking := -1
var clock := 0.0
var camera := Vector2.ZERO
var camera_target := Vector2.ZERO
var camera_zoom := 1.0
var zoom_target := 1.0
var insert := -1
var insert_time := 0.0
var insert_alpha := 0.0
var insert_releasing := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for pair: Array in POSES:
		var actor := Performer.new()
		actor.base = pair[0]
		actor.alternate = pair[1]
		cast.append(actor)
	var dusk := preload("res://atmosphere.gd").new()
	dusk.kind = "story"
	add_child(dusk)

func establish() -> void:
	_stage(Block.PLANK, Actor.AYING, 31, false, "")

func follow(index: int, chosen: bool, route: String, voice: String = "") -> void:
	var block: int
	if chosen:
		block = Block.BOOKS if route == "books" else Block.HOME
	elif index < 5:
		block = Block.LANDING
	elif index < 17:
		block = Block.REGISTER
	elif index < 26:
		block = Block.RECOGNITION
	elif index < 30:
		block = Block.INK
	elif index >= 32:
		block = Block.FROM_THE_BOAT
	else:
		block = Block.PLANK
	_stage(block, _actor_id(voice), index, chosen, route)

func _actor_id(voice: String) -> int:
	match voice:
		"阿砚": return Actor.AYAN
		"船娘阿缨", "阿缨": return Actor.AYING
		"陶婆婆", "小杏", "陶小杏": return Actor.TAO
		"周叔", "老周": return Actor.ZHOU
	return -1

func _stage(block: int, voice: int, index: int, chosen: bool, route: String) -> void:
	if cast.is_empty():
		return
	var first := shot < 0
	var previous: Array[bool] = []
	for actor in cast:
		previous.append(actor.onstage)
		actor.onstage = false
	shot = Shot.RIVER
	camera_target = Vector2.ZERO
	zoom_target = 1.0
	match block:
		Block.LANDING:
			_place(Actor.AYAN, 297, 542, 0.90, false)
			_place(Actor.AYING, 900, 554, 0.91, index >= 1 and index <= 3)
		Block.REGISTER:
			shot = Shot.TABLE
			camera_target = Vector2(38, 0)
			zoom_target = 1.08 if index >= 10 else 1.015
			_place(Actor.AYAN, 305, 549, 0.97, index in [9, 10] or index >= 14)
			_place(Actor.TAO, 884, 545, 1.0, index >= 6 and index <= 8)
		Block.RECOGNITION:
			shot = Shot.CHEST
			camera_target = Vector2(322, 3)
			zoom_target = 1.035
			_place(Actor.TAO, 884, 543, 0.98, false, true)
			_place(Actor.ZHOU, 1300, 551, 0.95, index < 19 or index >= 23)
		Block.INK:
			camera_target = Vector2(16, -2)
			if index == 29:
				_place(Actor.TAO, 363, 548, 0.94, false, true)
			else:
				_place(Actor.AYAN, 308, 548, 0.94, true)
			_place(Actor.AYING, 903, 551, 0.98, index >= 27)
		Block.PLANK:
			camera_target = Vector2(3, 0)
			_place(Actor.AYING, 977, 548, 0.92, false)
			if index == 30:
				_place(Actor.TAO, 363, 548, 0.94, false, true)
		Block.FROM_THE_BOAT:
			# Follow Wenxi onto the lower deck. Xiao Xing points back at her door.
			var at_bow := index > 32
			camera_target = Vector2(103, 16) if at_bow else Vector2(26, 6)
			zoom_target = 1.055 if at_bow else 1.02
			_place(Actor.AYAN, 381, 548, 0.91, at_bow)
			_place(Actor.TAO, 903, 543, 0.96, at_bow, true)
		Block.HOME:
			camera_target = Vector2(48, 1)
			if index < 3 or index >= 6:
				_place(Actor.TAO, 461, 550, 0.97, false, true)
				_place(Actor.AYING, 902, 554, 0.91, index < 3)
			else:
				camera_target.x = 172
				_place(Actor.TAO, 674, 549, 0.96, false, true)
				_place(Actor.ZHOU, 1164, 552, 0.94, true)
		Block.BOOKS:
			if index < 3:
				shot = Shot.CHEST
			camera_target = Vector2(142, 1)
			if index < 4:
				_place(Actor.TAO, 565, 548, 0.98, false, true)
				_place(Actor.ZHOU, 1096, 551, 0.98, index >= 2)
			else:
				_place(Actor.AYING, 576, 553, 0.92, index < 6, true)
				_place(Actor.ZHOU, 1070, 551, 0.96, true)
	for id in cast.size():
		var actor := cast[id]
		var entrance := -1.0 if actor.destination.x - camera_target.x < FRAME.x * 0.5 else 1.0
		if actor.onstage and not previous[id] and actor.visibility < 0.01:
			actor.position = actor.destination + Vector2(38.0 * entrance, 4)
			actor.scale = actor.target_scale
			actor.pose_mix = float(actor.reply)
			actor.mirrored = actor.target_mirror
			actor.turn_visibility = 1.0
		elif not actor.onstage and previous[id]:
			actor.destination = actor.position + Vector2(37.0 * entrance, 3)
		if first:
			actor.visibility = float(actor.onstage)
			actor.position = actor.destination
			actor.attention = float(id == voice)
		if voice != speaking and voice == id:
			_gesture(id, 1.6)
	if first:
		camera = camera_target
		camera_zoom = zoom_target
	speaking = voice
	if not chosen:
		if index == 10 or index == 16:
			_gesture(Actor.TAO, 3.8)
		elif index == 17:
			_gesture(Actor.ZHOU, 3.4)
	elif index == 4:
		_gesture(Actor.TAO if route == "books" else Actor.ZHOU, 3.2)
	var next_insert := -1
	if not chosen and block == Block.REGISTER and index == 6:
		next_insert = 0
	elif not chosen and block == Block.RECOGNITION and index == 20:
		next_insert = 1
	if next_insert >= 0:
		insert = next_insert
		insert_time = 0.0
		insert_alpha = 0.0
		insert_releasing = false
	else:
		insert_releasing = true
	queue_redraw()

func _place(id: int, x: float, y: float, framing: float, alternate: bool, mirror: bool = false) -> void:
	var actor := cast[id]
	actor.onstage = true
	actor.destination = Vector2(x, y)
	actor.target_scale = framing
	actor.reply = alternate
	actor.target_mirror = mirror

func _gesture(id: int, amount: float) -> void:
	cast[id].gesture_time = 0.0
	cast[id].gesture_strength = amount

func _process(delta: float) -> void:
	clock += delta
	var glide := 1.0 - exp(-delta * 4.1)
	camera = camera.lerp(camera_target, glide)
	camera_zoom = lerpf(camera_zoom, zoom_target, glide)
	for id in cast.size():
		var actor := cast[id]
		actor.visibility = move_toward(actor.visibility, float(actor.onstage), delta * 2.55)
		actor.position = actor.position.lerp(actor.destination, 1.0 - exp(-delta * 5.4))
		actor.scale = lerpf(actor.scale, actor.target_scale, glide)
		actor.attention = move_toward(actor.attention, float(id == speaking), delta * 2.8)
		actor.pose_mix = move_toward(actor.pose_mix, float(actor.reply), delta * 3.7)
		if actor.mirrored != actor.target_mirror:
			actor.turn_visibility = move_toward(actor.turn_visibility, 0.0, delta * 6.5)
			if actor.turn_visibility == 0.0:
				actor.mirrored = actor.target_mirror
		else:
			actor.turn_visibility = move_toward(actor.turn_visibility, 1.0, delta * 4.8)
		actor.gesture_time += delta
	if insert >= 0:
		insert_time += delta
		if insert_releasing:
			insert_alpha = move_toward(insert_alpha, 0.0, delta * 3.5)
		else:
			insert_alpha = smoothstep(0.0, 0.52, insert_time) * (1.0 - smoothstep(2.10, 2.75, insert_time))
		if insert_alpha <= 0.0001 and (insert_releasing or insert_time > 2.75):
			insert = -1
	queue_redraw()

func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_set_transform(Vector2.ZERO, 0, size / FRAME)
	var extent := FRAME * (1.115 + (camera_zoom - 1.0) * 0.5)
	var offset := (FRAME - extent) * 0.5 - camera * Vector2(0.22, 0.25)
	draw_texture_rect(GROUND, Rect2(offset, extent), false)
	for id in cast.size():
		var actor := cast[id]
		if actor.visibility <= 0.001 or actor.base == null:
			continue
		_draw_actor(id, actor)
	if insert >= 0 and insert_alpha > 0.001:
		draw_set_transform(Vector2.ZERO, 0, size / FRAME)
		var texture := TILE if insert == 0 else RUBBING
		var region: Rect2 = PROP_REGIONS[insert]
		var plane := FRAME * (1.0 + 0.012 * minf(insert_time, 2.5))
		draw_texture_rect_region(texture, Rect2((FRAME - plane) * 0.5, plane), region, Color(1, 1, 1, insert_alpha))

func _draw_actor(id: int, actor: Performer) -> void:
	var breathe := sin(clock * (1.47 + id * 0.13) + id * 2.0)
	var nod := 0.0
	if actor.gesture_time < 0.78:
		nod = sin(actor.gesture_time * PI / 0.78) * actor.gesture_strength
	var anchor := (actor.position - camera - FRAME * 0.5) * camera_zoom + FRAME * 0.5
	var height: float = FIGURE_HEIGHT[id] * actor.scale * camera_zoom
	height += breathe * 1.25 - nod
	var light := lerpf(0.90, 1.0, smoothstep(0, 1, actor.attention))
	var tint := Color(light, light, light, smoothstep(0, 1, actor.visibility) * actor.turn_visibility)
	var mix := smoothstep(0, 1, actor.pose_mix) if actor.alternate else 0.0
	var unit := size / FRAME
	var toward_partner := 1.0 if id == Actor.AYAN or actor.mirrored else -1.0
	var portraits:Array=TURNED_POSES[id] if actor.mirrored and TURNED_POSES.has(id) else POSES[id]
	draw_set_transform(anchor * unit, toward_partner * nod * 0.003, unit)
	if mix < 1.0:
		_draw_pose(portraits[0], height, tint, 1.0 - mix)
	if mix > 0.0:
		_draw_pose(portraits[1], height, tint, mix)

func _draw_pose(texture: Texture2D, height: float, tint: Color, opacity: float) -> void:
	var extent := texture.get_size() * (height / texture.get_height())
	tint.a *= opacity
	draw_texture_rect(texture, Rect2(Vector2(-extent.x * 0.5, -extent.y), extent), false, tint)
