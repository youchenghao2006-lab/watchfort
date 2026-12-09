extends Node2D

var kind := "cover"
var elapsed := 0.0
var last_draw := 0.0

func _process(delta:float) -> void:
	if kind=="register":
		set_process(false)
		return
	if not is_visible_in_tree(): return
	elapsed += delta
	if elapsed-last_draw > 0.05:
		last_draw = elapsed
		queue_redraw()

func wash(rect:Rect2,c1:Color,c2:Color,horizontal:bool) -> void:
	var corners := PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])
	draw_polygon(corners,PackedColorArray([c1,c2,c2,c1] if horizontal else [c1,c1,c2,c2]))

func _draw() -> void:
	if kind=="register": return
	if kind=="desk":
		for i in 6:
			var p:=Vector2(703+i*31+sin(elapsed*.7+i)*1.5,291-(i%3)*7)
			var shine:=.095+.065*sin(elapsed*1.15+i*1.4)
			draw_line(p,p+Vector2(4+2*sin(elapsed*.5+i),0),Color(.98,.75,.44,shine),1,true)
		return
	if kind=="cover":
		wash(Rect2(0,0,950,720),Color("#102a2df5"),Color("#182a2a00"),true)
		wash(Rect2(0,532,1280,188),Color("#10252600"),Color("#122426ba"),false)
	else:
		wash(Rect2(0,0,1280,170),Color("#14292bdc"),Color("#1a282800"),false)
		wash(Rect2(0,430,1280,290),Color("#17252600"),Color("#112327ed"),false)
	if kind=="bindery":
		# The wick and the window are anchored to the painted workbench.
		var flicker:=.5+.5*sin(elapsed*5.7+.35*sin(elapsed*3.3))
		var wick:=Vector2(390,292)
		for i in 4:
			draw_circle(wick,9+i*10,Color(1,.67,.22,(.014+.009*flicker)*(1.0-i*.18)),true,-1,true)
		draw_line(wick,wick+Vector2(sin(elapsed*6.9),-4-flicker*3),Color(1,.9,.68,.62),1.7,true)
		for i in 23:
			var rain:=Vector2(117+fmod(i*51.7,355),42+fmod(elapsed*(55+i%7)+i*31.2,158))
			draw_line(rain,rain+Vector2(-1.6,6),Color(.72,.86,.84,.17),1,true)
		return
	# Moving reflected light on the water, or a few motes catching doorway light.
	for i in 14:
		var alpha := 0.085+0.07*sin(elapsed*0.83+i)
		if kind=="cover" or kind=="quay":
			var p := Vector2(376+(i*53)%362+sin(elapsed*0.78+i)*2,478+(i*19)%92)
			draw_line(p,p+Vector2(5+3*sin(i+elapsed),0),Color(0.91,0.78,0.56,alpha),1.0,true)
		else:
			var p := Vector2(745+fmod(i*51+elapsed*(1+i%3),330.0),180+fmod(i*31-elapsed*2.4+2000,177.0))
			draw_circle(p,1.35,Color(0.95,0.87,0.65,alpha))
