extends Control

signal turned

const PAGE_SIZE := Vector2(490,430)
const DURATION := 0.9
const STAMP := Vector2(89,326)
const LEAF := preload("res://art/contract/rewind_leaf.webp")
const FADED := Color("#a09370")
const LINE := Color("#666d5c")
const INK := Color("#263c3c")
const RED := Color("#aa4e3f")

var river := Curve2D.new()
var elapsed := 0.0
var painted_at := 0.0
var rewind_time := -1.0
var finished := false

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	clip_contents=true
	river.bake_interval=4
	river.add_point(STAMP,Vector2.ZERO,Vector2(48,-4))
	river.add_point(Vector2(170,285),Vector2(-52,12),Vector2(62,-14))
	river.add_point(Vector2(234,213),Vector2(39,37),Vector2(-30,-32))
	river.add_point(Vector2(309,160),Vector2(-61,20),Vector2(58,-18))
	river.add_point(Vector2(369,102),Vector2(-9,29),Vector2(9,-30))
	river.add_point(Vector2(430,60),Vector2(-24,1))

func turn_back() -> void:
	if rewind_time>=0.0: return
	rewind_time=0.0
	queue_redraw()

func _process(delta:float) -> void:
	if not is_visible_in_tree() or finished: return
	elapsed+=delta
	if rewind_time<0.0 and elapsed-painted_at<1.0/20.0: return
	painted_at=elapsed
	if rewind_time>=0.0:
		rewind_time=minf(DURATION,rewind_time+delta)
		if rewind_time>=DURATION:
			finished=true
			queue_redraw()
			turned.emit()
			return
	queue_redraw()

func _draw() -> void:
	if not is_node_ready() or size.x<1 or size.y<1: return
	draw_set_transform(Vector2.ZERO,0,size/PAGE_SIZE)
	var retreat:=smoothstep(0.0,DURATION,rewind_time)
	var paper:=Rect2(11,15,467,398)
	draw_texture_rect(LEAF,Rect2(paper.position+Vector2(2,5),paper.size),false,Color("#182a2a75"))
	draw_texture_rect(LEAF,paper,false)
	draw_river(retreat)
	draw_stamp(retreat)

func draw_river(retreat:float) -> void:
	var length:=river.get_baked_length()
	var ink_end:=length*(1.0-retreat)
	var previous:=river.sample_baked(0)
	var previous_offset:=Vector2(0,6)
	for i in range(1,106):
		var s:=length*i/105.0
		var pos:=river.sample_baked(s,true)
		var bank:=(pos-previous).normalized().orthogonal()*(5.8+1.4*sin(s*.043))
		draw_line(previous+previous_offset,pos+bank,FADED,1.1,true)
		draw_line(previous-previous_offset,pos-bank,LINE,1.2,true)
		if s<ink_end:
			draw_line(previous,pos,INK,3.8+1.3*sin(s*.062),true)
		previous=pos
		previous_offset=bank
	if rewind_time>=0.0 and ink_end>2.0:
		var nib:=river.sample_baked(ink_end,true)
		draw_circle(nib,4.6,INK,true,-1.0,true)
		draw_arc(nib,9.0,0,TAU,28,Color("#82755299"),1.1,true)
	for i in 9:
		var distance:=fposmod(i*47.0+elapsed*4.0-retreat*210.0,length)
		if distance>ink_end: continue
		var a:=river.sample_baked(distance,true)
		var b:=river.sample_baked(minf(distance+4.2,length),true)
		draw_line(a,b,Color("#d6bf80"),1.3,true)

func draw_stamp(retreat:float) -> void:
	# The open, eccentric ridges read as a thumbprint even when motion is paused.
	var tone:=RED.lightened(retreat*.09)
	for i in range(1,13):
		var ridge:=PackedVector2Array()
		var start:=-1.22+0.10*sin(i*.6)
		var span:=TAU-.6-.2*sin(i)
		for j in 56:
			var ang:=start+span*j/55.0
			var shell:=1.0+.065*sin(3*ang+.3*i)
			var p:=Vector2(cos(ang)*i*1.8*shell,sin(ang)*i*2.5*shell)
			p.x+=2.2*sin(ang)+1.5*sin(ang+i*.25)
			ridge.append(STAMP+p.rotated(-.33))
		draw_polyline(ridge,tone,1.45,true)
	if rewind_time>=0:
		draw_arc(STAMP,29.0+30.0*retreat,0,TAU,64,Color(0.65,0.29,0.20,.45*(1.0-retreat)),1.4,true)
