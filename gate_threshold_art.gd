extends Node2D
## The bearer has crossed. His lamp ear, or the trunk put down by the porters,
## lives at the threshold for its last movement, outside the convoy simulation.
const Cart=preload("res://convoy_art.gd")
const STRIKES:=[.011,.178,.749]
const COPPER:=preload("res://art/field/brass_lamp_ear.webp")
var route:=""
var start:=0.0
var paper_after:=0.0
var direction:=Vector2.RIGHT
var facing:=1.0
var sway:=0.0

func place(arrival:Node2D,road:String) -> void:
	route=road
	start=arrival.arrival_time
	direction=arrival.heading
	facing=float(arrival.party.get("facing",1))
	sway=sin(float(arrival.party.s)*.23+float(arrival.party.id)*1.7+.5)
	if road=="homes":
		paper_after=.776
		position=arrival.doorway+Vector2(7,-24)
	else:
		paper_after=.47
		position=arrival.doorway+Vector2(0,-12)
		arrival.party.lowering_chest=true

func age() -> float:
	return maxf(0.0,get_parent().elapsed-start)

func _process(_delta:float) -> void:
	var t:=age()
	if t>=paper_after+.26:
		hide()
		queue_free()
		return
	modulate.a=1.0-smoothstep(paper_after+.04,paper_after+.26,t)
	queue_redraw()

func _draw() -> void:
	var t:=age()
	if route=="homes":
		var tilt:=0.0
		for at:float in STRIKES:
			var dt:=t-at
			if dt>=0.0: tilt+=sin(dt*42.0)*exp(-dt*12.0)*.49
		draw_set_transform(Vector2.ZERO,tilt,Vector2.ONE)
		var height:=20.0
		var width:=height*float(COPPER.get_width())/float(COPPER.get_height())
		draw_texture_rect(COPPER,Rect2(-width*.5,-height*.10,width,height),false)
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	else:
		var lowering:=smoothstep(0,.16,t)
		var foot:=direction*lowering*6.0+Vector2(0,lowering*3.2)
		draw_set_transform(foot,0,Vector2.ONE)
		Cart._book_chest(self,Vector2.ZERO,facing,sway*(1.0-lowering))
		var load:=Vector2(-facing*sway*(1.0-lowering)*.65,4.8)
		# The slat props the lid open; only its exposed tip springs back.
		var spring:=0.0
		for at:float in [.157,.362,.42]:
			var dt:=t-at
			if dt>=0: spring+=sin(dt*60.0)*exp(-dt*17.0)
		var inner:=load+Vector2(-.6,-.5)
		var tip:=load+Vector2(8.3,-2.7-spring*1.7)
		draw_line(inner+Vector2(0,.7),tip+Vector2(0,.7),Color("#47392e"),2.6,true)
		draw_line(inner,tip,Color("#e3bf80"),1.45,true)
		draw_line(inner+Vector2(1,-.6),inner+Vector2(2.2,1.4),Color("#916849"),.95,true)
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
