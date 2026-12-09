extends Control

const QUAY=preload("res://art/contract/empty_quay.webp")
const STEPS=preload("res://art/contract/return_steps.webp")
const ROOM=preload("res://art/contract/dawn.webp")
const FAMILY=preload("res://art/contract/last_household.webp")
const REGISTER=preload("res://art/contract/last_register.webp")
const Roll=preload("res://gate_roll.gd")
const Register=preload("res://final_register.gd")

var current:TextureRect
var outgoing:TextureRect
var crossfade:Tween
var recorded_route:=""

static func attested_take(progress:Dictionary) -> String:
	var result=progress.get("result",{})
	if not result is Dictionary: return ""
	var take=result.get("gate_recording")
	if not take is String or take not in ["homes","books"] or not is_same(result.get("route"),take): return ""
	if not result.has("final_party") or not result.get("gate_roll") is Array: return ""
	var entries:=Roll.filed(progress)
	return take if not entries.is_empty() and entries.back()=="arrived" else ""

func gate_caption(speaker:String,words:String) -> String:
	if recorded_route.is_empty(): return ""
	var question:Array=Register.VOICES[recorded_route+"_question"]
	if speaker!=question[0] or words!=question[1]: return ""
	return "冬生敲灯耳　·　嗒，嗒……嗒" if recorded_route=="homes" else "冬生把油纸铺开　·　两半红印相合"

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	outgoing=plate()
	current=plate()

func plate() -> TextureRect:
	var shot:=TextureRect.new()
	shot.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	shot.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	shot.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(shot)
	shot.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	return shot

func follow(cursor:int,visible_words:String,memory:Texture2D=null) -> bool:
	var texture:=QUAY
	if memory!=null: texture=memory
	elif cursor>=4: texture=ROOM
	elif cursor>=3 or (cursor==2 and visible_words.contains("鞋尖")): texture=STEPS
	if current.texture==texture: return false
	var had_picture:=current.texture!=null
	outgoing.texture=current.texture
	current.texture=texture
	if crossfade: crossfade.kill()
	if had_picture:
		current.modulate.a=0
		crossfade=create_tween().set_trans(Tween.TRANS_SINE)
		crossfade.tween_property(current,"modulate:a",1.0,.58)
	return had_picture and texture==STEPS
