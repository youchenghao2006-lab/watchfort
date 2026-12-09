extends Control

const Book=preload("res://chronicle.gd")
const WALL=preload("res://art/contract/wall_still.webp")
const ROOM=preload("res://art/contract/answer_still.webp")

var scene:=""
var picture:TextureRect
var outgoing:TextureRect
var dissolve:Tween

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outgoing=plate()
	picture=plate()

func plate() -> TextureRect:
	var shot:=TextureRect.new()
	shot.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shot.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	shot.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(shot)
	shot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return shot

func present(words:String) -> void:
	var next:=""
	var wall_lines:Array=Book.CONTRACT_PASSAGES.unfinished_wall
	for i in wall_lines.size():
		if wall_lines[i][1]==words:
			next="wall" if i<wall_lines.size()-1 else "room"
			break
	if next.is_empty():
		for entry:Array in Book.CONTRACT_PASSAGES.own_voice+Book.CONTRACT_PASSAGES.admission:
			if entry[1]==words:
				next="room"
				break
	if next==scene: return
	scene=next
	if dissolve: dissolve.kill()
	if scene.is_empty():
		outgoing.hide()
		dissolve=create_tween()
		dissolve.tween_property(picture,"modulate:a",0.,.25)
		return
	outgoing.texture=picture.texture
	outgoing.modulate.a=picture.modulate.a
	outgoing.visible=outgoing.texture!=null
	picture.texture=WALL if scene=="wall" else ROOM
	picture.modulate.a=0.
	dissolve=create_tween().set_trans(Tween.TRANS_SINE)
	dissolve.tween_property(picture,"modulate:a",1.,.25)
	dissolve.tween_callback(outgoing.hide)
