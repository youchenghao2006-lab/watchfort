extends RefCounted

const ART=preload("res://art/field/fold_shell.png")
# Trace the existing lower edges of the two broad plates in the painted sprite.
const SEAM:=[Vector2(0,.548),Vector2(.068,.558),Vector2(.142,.507),Vector2(.219,.55),
	Vector2(.289,.652),Vector2(.316,.561),Vector2(.415,.558),Vector2(.478,.484),
	Vector2(.525,.454),Vector2(.571,.443),Vector2(.628,.461),Vector2(.696,.367),
	Vector2(.737,.354),Vector2(.792,.413),Vector2(.849,.452),Vector2(.907,.51),Vector2(1,.63)]
const JOINT:=6
const RIDGE:=[Vector2(.606,0),Vector2(.581,.079),Vector2(.551,.149),Vector2(.511,.213),
	Vector2(.459,.366),Vector2(.438,.461),Vector2(.415,.558)]
const SIZE:=Vector2(40.89,27.0)

static func _edge(uv:Vector2,foot:Vector2) -> Vector2:
	return foot+(uv-Vector2(.5,1))*SIZE

static func _lift(uv:Vector2,lead:bool,open:float,foot:Vector2) -> Vector2:
	var amount:=open*smoothstep(.08,.32,uv.x)*(1.0-smoothstep(.78,.92,uv.x))
	var p:=_edge(uv,foot)
	var joint:=_edge(Vector2(.73,.50) if lead else Vector2(.28,.56),foot)
	return joint+(p-joint).rotated((.105 if lead else -.13)*amount)+Vector2(1.2 if lead else -1.6,-2.8 if lead else -3.8)*amount

static func _upper(pen:CanvasItem,first:int,last:int,lead:bool,open:float,foot:Vector2) -> void:
	var uv:=PackedVector2Array()
	if lead:
		uv.append(RIDGE[0])
		uv.append(Vector2(1,0))
		for i in range(last,first-1,-1): uv.append(SEAM[i])
		for i in range(RIDGE.size()-2,0,-1): uv.append(RIDGE[i])
	else:
		uv.append(Vector2.ZERO)
		uv.append_array(PackedVector2Array(RIDGE))
		for i in range(last-1,first-1,-1): uv.append(SEAM[i])
	var vertices:=PackedVector2Array()
	for point:Vector2 in uv: vertices.append(_lift(point,lead,open,foot))
	pen.draw_polygon(vertices,PackedColorArray([Color.WHITE]),uv,ART)

static func _lining(pen:CanvasItem,first:int,last:int,lead:bool,open:float,foot:Vector2) -> void:
	for i in range(first,last):
		var a:=_edge(SEAM[i],foot)
		var b:=_edge(SEAM[i+1],foot)
		var up_a:=_lift(SEAM[i],lead,open,foot)
		var up_b:=_lift(SEAM[i+1],lead,open,foot)
		if absf((b-a).cross(up_a-a))+absf((b-a).cross(up_b-b))<.015: continue
		# Crumpled shadow and paper fibres are sampled from the shoulder of the
		# same animal. A narrow warm lip faces the light below the two plates.
		var top:=Vector2(.34+SEAM[i].x*.29,.33)
		var width:float=(SEAM[i+1].x-SEAM[i].x)*.29
		var uv:=PackedVector2Array([top,top+Vector2(width,0),top+Vector2(width,.13),top+Vector2(0,.13)])
		var shade:=Color(.84,.68,.56)
		var warm:=Color(2.05,1.44,.84)
		pen.draw_polygon(PackedVector2Array([up_a,up_b,b,a]),PackedColorArray([shade,shade,warm,warm]),uv,ART)
		if up_a.distance_to(a)>1.4:
			pen.draw_line(a,a.lerp(b,.78),Color("#ca9a68",open*.72),.55,true)

static func body(pen:CanvasItem,phase:float,open:float) -> void:
	var foot:=Vector2(sin(phase)*.46,-absf(sin(phase))*.65)
	var origin:=foot-SIZE*Vector2(.5,1)
	if open<=.008:
		pen.draw_texture_rect(ART,Rect2(origin,SIZE),false)
		return
	# The low shell, head and feet remain underneath the articulated plates.
	# Paper seen between the shoulders stays opaque as the creature turns.
	pen.draw_texture_rect(ART,Rect2(origin,SIZE),false)
	_lining(pen,2,JOINT,false,open,foot)
	_lining(pen,JOINT,14,true,open,foot)
	_upper(pen,0,JOINT,false,open,foot)
	_upper(pen,JOINT,SEAM.size()-1,true,open,foot)

static func mark(board,ink:Dictionary,kind:String,axis:Vector2,delay:float) -> void:
	var effect:Dictionary=board._effect(kind,ink.p,ink.p,.32 if kind=="fold_pierce" else .36,delay)
	effect.target=ink
	effect.axis=axis

static func _brush(pen:CanvasItem,from:Vector2,to:Vector2,weight:float,pigment:Color) -> void:
	if from.distance_squared_to(to)<.02: return
	var edge:=from.direction_to(to).orthogonal()*weight
	pen.draw_colored_polygon(PackedVector2Array([from,from.lerp(to,.29)+edge,to,from.lerp(to,.62)-edge*.55]),pigment)

static func paint_effect(pen:CanvasItem,e:Dictionary) -> void:
	var t:=clampf(float(e.age)/float(e.duration),0,1)
	var light:=(1.0-smoothstep(.47,1.0,t))*smoothstep(0,.07,t)
	if light<=0: return
	var target:Dictionary=e.target
	var direction:Vector2=e.axis
	var face:=float(target.get("facing",1.0))
	var center:=Vector2(target.p)+Vector2(0,-15.7)
	var ink:=Color("#6c4939",light)
	if e.kind=="fold_skid":
		# One bent streak skims across and leaves the outside corner of the shell.
		var side:=-1.0 if direction.x>.12 else (1.0 if direction.x<-.12 else -face)
		var start:=center-direction*5.0+Vector2(0,-5.3)
		var lip:=start+Vector2(side*8,-7.0)
		var tip:=lip+Vector2(side*(5+8*t),-3-3*t)
		var tail:=start.lerp(lip,smoothstep(.38,.88,t))
		var head:=lip.lerp(tip,smoothstep(.05,.38,t))
		_brush(pen,tail,lip,1.8,ink)
		_brush(pen,tail,lip,.9,Color("#f4dcaa",light))
		_brush(pen,lip,head,1.3,ink)
		_brush(pen,lip,head,.7,Color("#ecd2a1",light))
		var chip:=tip+Vector2(side*2,-1)
		_brush(pen,chip,chip+Vector2(side*3,-2),.8,Color("#d1ab78",light))
	elif e.kind=="fold_core":
		# Short opposing strokes illuminate the crease from within the two plates.
		for side:float in [-1.0,1.0]:
			var knee:=center+Vector2(side*5,-3.5)
			var far:=center+Vector2(side*(7.0+6*smoothstep(.04,.52,t)),-1.8)
			_brush(pen,center,knee,2.5,Color("#9b5034",light))
			_brush(pen,knee,far,1.9,Color("#a65e3e",light))
			_brush(pen,center,knee,1.65,Color("#fff1b4",light))
			_brush(pen,knee,far,1.05,Color("#ffc776",light))
	else:
		# A piercing bolt continues in its incoming direction, even through shut armour.
		var exit_point:=center+direction*8
		var tip:=exit_point+direction*(4+15*smoothstep(0,.62,t))
		_brush(pen,exit_point,tip,2.2,Color("#66557b",light))
		_brush(pen,exit_point,tip,1.1,Color("#e0d8ff",light))
