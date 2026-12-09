extends Control

# Each track ends just above the sloping sill of its own painted pane.
# (glass x, top y, bottom y, seconds between rivulets)
const GLASS := [
	Vector4(523, 9, 66, 8.3), Vector4(571, 5, 74, 10.1),
	Vector4(735, 12, 99, 9.2), Vector4(881, 5, 123, 12.1),
	Vector4(1057, 14, 149, 10.7), Vector4(1175, 19, 166, 13.4),
]
# Draw directly on the original bevel, fold, leaf edge, or cassette window.
const EDGES := {
	"recorder": [Vector2(480,291),Vector2(652,338),Color("ffe1ac"),1.65],
	"chart": [Vector2(853,576),Vector2(895,495),Color("fff1bf"),1.9],
	"notebook": [Vector2(566,532),Vector2(639,518),Color("ffe5b0"),1.55],
	"tape": [Vector2(428,379),Vector2(490,363),Color("fff0c9"),1.65],
}
const GLANCE_TIME := 0.98

var clock := 0.0
var selected := ""
var glance := GLANCE_TIME

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func set_item(id:String) -> void:
	var item := id if EDGES.has(id) else ""
	if selected==item: return
	selected=item
	glance=GLANCE_TIME if item.is_empty() else 0.0
	queue_redraw()

func _process(delta:float) -> void:
	if not is_visible_in_tree(): return
	clock+=delta
	glance=minf(glance+delta,GLANCE_TIME)
	queue_redraw()

func _draw() -> void:
	for i in GLASS.size():
		var track:Vector4=GLASS[i]
		var phase:=fposmod(clock/track.w+0.16+float(i)*0.39,1.0)
		if phase>=0.68: continue
		var t:=phase/0.68
		var fade:=smoothstep(0,0.12,t)*(1.0-smoothstep(0.83,1.0,t))
		var lead:=Vector2(track.x+sin(t*9.0+i)*0.75,lerpf(track.y,track.z,t*t*(1.8-0.8*t)))
		var tail:=minf(lead.y-track.y,7.0+4.0*t)
		var shoulder:=lead-Vector2(0.4,tail*0.42)
		draw_line(lead-Vector2(-0.2,tail),shoulder,Color(.71,.84,.92,.24*fade),1,true)
		draw_line(shoulder,lead,Color(.8,.9,.94,.49*fade),1.25,true)
		draw_circle(lead+Vector2(.4,.6),1.4,Color(.09,.17,.23,.54*fade),true,-1,true)
		draw_circle(lead,1.05,Color(.84,.91,.92,.73*fade),true,-1,true)
	if selected.is_empty() or glance>=GLANCE_TIME: return
	var edge:Array=EDGES[selected]
	var start:Vector2=edge[0]
	var end:Vector2=edge[1]
	var color:Color=edge[2]
	var t:=glance/GLANCE_TIME
	var center:=lerpf(0.10,0.90,smoothstep(0,1,t))
	var span:=minf(21.0/start.distance_to(end),0.18)
	var strength:=sin(t*PI)*0.84
	var points:=PackedVector2Array()
	var colors:=PackedColorArray()
	for n in range(-3,4):
		var u:=float(n)/3.0
		points.append(start.lerp(end,clampf(center+u*span,0,1)))
		colors.append(Color(color,strength*(1.0-u*u)))
	draw_polyline_colors(points,colors,edge[3],true)
