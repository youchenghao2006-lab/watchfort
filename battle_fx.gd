extends RefCounted

const HONEY:=Color("#e5b567")
const WICK:=Color("#fff1c4")
const BRONZE:=Color("#926645")
const JADE:=Color("#52867f")
const MINT:=Color("#cfebe0")
const INDIGO:=Color("#625876")
const WAVE_TRAVEL:=.52
const WICK_FLAME:=preload("res://art/towers/lamp_flame.png")
const PAINTED_SHUTTLE:=preload("res://art/towers/shuttle_piece.png")

static func wave_delay(distance:float,reach:float,duration:float) -> float:
	return duration*WAVE_TRAVEL*clampf(inverse_lerp(4.0,reach,distance),0,1)

static func draw(pen:CanvasItem,e:Dictionary,field:Rect2) -> void:
	if e.age<0: return
	var age:float=e.age
	var t:=clampf(age/float(e.duration),0,1)
	var a:Vector2=e.a
	var b:Vector2=e.b
	match e.kind:
		"ray": _ray(pen,a,b,age,t)
		"shuttle": _shuttle(pen,a,b,t,e.get("through",false),e.get("follow_through",false))
		"arcflash","surge": _lightning(pen,a,b,age,t,e.kind=="surge")
		"bell","drumwave","windring":
			if e.get("rebound",false): _drum_rebound(pen,a,b.x,t,field)
			else: _wave(pen,e.kind,a,b.x,t,field,e.get("alternate",false))

static func _ray(pen:CanvasItem,source:Vector2,target:Vector2,age:float,t:float) -> void:
	var aim:=source.direction_to(target)
	if aim==Vector2.ZERO: return
	var side:=aim.orthogonal()
	var tip:=source.lerp(target,minf(1.0,age/.045))
	var tail:=source.lerp(target,.72*smoothstep(.32,1.0,t))
	var ink:=1.0-smoothstep(.24,1.0,t)
	if tail.distance_squared_to(tip)>1:
		var rays:=PackedVector2Array([tail+side*2.2,tip+side*.7,tip-side*.8,tail-side*2.2])
		pen.draw_colored_polygon(rays,Color(HONEY,.58*ink))
		pen.draw_line(tail,tip,Color(WICK,ink),1.5,true)
	if t<.84:
		# A detached tongue of the lamp's own painted fire leans into its shot.
		# The transparent skirt and fine tip come from the map illustration.
		var flame_size:=Vector2(5.2,8.8)*(1.0+.24*sin(PI*t))
		pen.draw_set_transform(source,aim.angle()+PI*.5,Vector2.ONE)
		pen.draw_texture_rect(WICK_FLAME,Rect2(-Vector2(.24,.90)*flame_size,flame_size),false,Color(1,1,1,1.0-smoothstep(.30,.84,t)))
		pen.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	if age<.08: pen.draw_circle(tip,1.9,Color(WICK,ink),true,-1,true)
	if age>.045 and t<.83:
		var cooling:=inverse_lerp(.045,.175,age)
		var light:=Color(WICK,.8*(1.0-clampf(cooling,0,1)))
		for hand:float in [-1.0,1.0]:
			var edge:=target+side*hand*(1.7+4*cooling)
			pen.draw_line(edge,edge+side*hand*(2.3-cooling),light,1.0,true)

static func _flight(source:Vector2,target:Vector2,lift:float,u:float) -> Vector2:
	return source.lerp(target,u)-Vector2(0,4.0*lift*u*(1.0-u))

static func _shuttle(pen:CanvasItem,source:Vector2,target:Vector2,t:float,through:bool,follow_through:bool) -> void:
	var lift:=0.0 if follow_through else minf(12,source.distance_to(target)*.065)
	var u:=minf(1,t*2)
	var head:=_flight(source,target,lift,u)
	var along:=(target-source-Vector2(0,4*lift*(1-2*u))).normalized()
	if along==Vector2.ZERO: return
	var cross:=along.orthogonal()
	var tail_u:=clampf(t*2-.22,0,1)
	if tail_u<u:
		var tail:=_flight(source,target,lift,tail_u)
		var mid:=_flight(source,target,lift,(u+tail_u)*.5)
		pen.draw_polyline(PackedVector2Array([tail,mid,head]),Color(HONEY,.69),1.4,true)
	if t<.52:
		# This is the same carved and threaded shuttle that just left the loom.
		pen.draw_set_transform(head,along.angle()-.11,Vector2.ONE)
		pen.draw_texture_rect(PAINTED_SHUTTLE,Rect2(-16,-2.7,16,4.8),false)
		pen.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	elif through and t<.84:
		var ink:=1.0-inverse_lerp(.50,.84,t)
		for hand:float in [-1.0,1.0]:
			var pinch:=target+cross*hand*(2.0+4.0*(1.0-ink))
			pen.draw_line(pinch,pinch+along*6+cross*hand*2,Color(WICK,ink),1.15,true)
	elif not through and t<.95:
		var spent:=inverse_lerp(.5,.95,t)
		for hand:float in [-1.0,1.0]:
			var strand:=(-along+cross*hand*.8).normalized()
			var start:=target+strand*(2+spent*6)
			pen.draw_line(start,start+strand*(4-2*spent),Color(HONEY,1-spent),1.4,true)

static func _lightning(pen:CanvasItem,source:Vector2,target:Vector2,age:float,t:float,charged:bool) -> void:
	var distance:=source.distance_to(target)
	if distance<.75: return
	var side:=source.direction_to(target).orthogonal()
	var pieces:=clampi(ceili(distance/16),2,9)
	var travel:=minf(1,age/(.075 if charged else .052))
	var nodes:=PackedVector2Array([source])
	var seed:=source.x*.091+target.y*.123
	for i in range(1,pieces+1):
		var f:=float(i)/pieces
		var offset:=sin(3.3*i+seed)*sin(f*PI)*minf(distance*.08,7.2 if charged else 4.8)
		var point:=source.lerp(target,f)+side*offset
		if f>=travel:
			nodes.append(nodes[-1].lerp(point,clampf(travel*pieces-(i-1),0,1)))
			break
		nodes.append(point)
	var glow:=1.0-smoothstep(.22,1.0,t)
	pen.draw_polyline(nodes,Color(INDIGO,.88*glow),4.3 if charged else 3.1,true)
	pen.draw_polyline(nodes,Color(MINT,glow),1.7 if charged else 1.2,true)
	if age<.085: pen.draw_circle(nodes[-1],2.4 if charged else 1.5,Color(WICK,glow),true,-1,true)
	if charged and nodes.size()>3 and t<.66:
		var kink:=nodes[2]
		var spur:=kink+side*5.2
		pen.draw_polyline(PackedVector2Array([kink,spur,spur+source.direction_to(target)*4+side*2]),
			Color(MINT,.7*(1.0-t/.66)),1.2,true)

static func _drum_rebound(pen:CanvasItem,center:Vector2,reach:float,t:float,field:Rect2) -> void:
	var front:=clampf(t/WAVE_TRAVEL,0.0,1.0)
	var ink:=1.0-smoothstep(.50,1.0,t)
	var radius:=lerpf(4.0,reach,front)
	for i in 6:
		var angle:=i*TAU/6-.48
		_arc(pen,center,radius,angle,.82,field,Color(BRONZE,ink),2.7)
		_arc(pen,center,radius-1.3,angle+.06,.61,field,Color(WICK,ink*.85),1.1)
		var ray:=Vector2.from_angle(angle+.43)
		var dust:=center+ray*(radius*.83)-Vector2(0,6.0*sin(front*PI))
		if field.grow(-6).has_point(dust):
			pen.draw_line(dust,dust+ray*4.0,Color(BRONZE,ink),1.1,true)

static func _wave(pen:CanvasItem,kind:String,center:Vector2,reach:float,t:float,field:Rect2,alternate:bool) -> void:
	var is_bell:=kind=="bell"
	var windy:=kind=="windring"
	if is_bell and t<.28:
		var collar:=center-Vector2(0,20)
		var ring:=13+16*t
		for edge:float in [-.48,PI-.48]:
			_arc(pen,collar,ring,edge,.96,field,Color(WICK,(1-t/.28)*.8),1.4)
	# The leading edge and the enemy reaction use the same travel time.
	# The second impression is lighter and trails the first across the ground.
	for beat in 2:
		var delay:=.14 if is_bell and alternate else .21
		var u:float=(t-delay*beat)/WAVE_TRAVEL
		if u<0 or u>=1.0: continue
		var radius:=lerpf(4.0,reach,u)
		var strength:=(1.0-smoothstep(.68,1.0,u))*(1.0 if beat==0 else .48)
		if is_bell:
			var span:=TAU if beat==0 else PI*.73
			_arc(pen,center,radius,-2.38,span,field,Color(JADE,.8*strength),2.6-beat*.8)
			_arc(pen,center,radius-.9,-2.38,span,field,Color(MINT,.84*strength),1.0)
			if beat==1: _arc(pen,center,radius,.85,span,field,Color(JADE,strength),1.3)
		elif windy:
			var turn:=-1.0 if alternate else 1.0
			for i in 3:
				var theta:=i*TAU/3+turn*(u*1.3+.45*beat)
				# Curved blades of air leave a fine inward-turning tail.
				var curve:=PackedVector2Array()
				for k in 9:
					var f:=k/8.0
					var point:=center+Vector2.from_angle(theta+turn*.92*f)*(radius*(.76+.24*f))
					if field.has_point(point): curve.append(point)
					elif curve.size()>0: break
				if curve.size()>1:
					pen.draw_polyline(curve,Color(JADE,strength*.83),3.1,true)
					var bright_from:=mini(curve.size()/2,curve.size()-2)
					pen.draw_polyline(curve.slice(bright_from),Color(MINT,strength*.88),1.15,true)
					if beat==0 and u>.2 and u<.82:
						var leaf:=curve[-1]
						var vein:=curve[-2].direction_to(leaf)
						if field.grow(-7).has_point(leaf) and vein!=Vector2.ZERO:
							var across:=vein.orthogonal()
							pen.draw_colored_polygon(PackedVector2Array([leaf-vein*3,leaf+across*1.2,
								leaf+vein*4.2,leaf-across*1.3]),Color("#a49062",strength))
		else:
			for i in 4:
				var theta:=i*PI*.5+beat*.48
				_arc(pen,center,radius,theta,1.26,field,Color(BRONZE,.86*strength),3.0 if alternate and beat==0 else 2.2)
				_arc(pen,center,radius-.9,theta+.14,.80,field,Color(WICK,.85*strength),1.15)
				if beat==0 and u>.12 and u<.84:
					var outward:=Vector2.from_angle(theta+.36)
					var dust:=center+outward*(radius+3.0+3.0*sin(PI*u))-Vector2(0,3.6*sin(PI*u))
					if field.grow(-5).has_point(dust):
						pen.draw_line(dust,dust+outward*(2.4+1.8*u),Color(BRONZE,strength*.74),1.4,true)

# Preserve the ragged breaks in the strokes at the map's paper border.
static func _arc(pen:CanvasItem,center:Vector2,r:float,start:float,sweep:float,field:Rect2,ink:Color,width:float) -> void:
	var steps:=maxi(5,ceili(sweep*r/9.0))
	var bounds:=Rect2(center-Vector2.ONE*(r+2),Vector2.ONE*(2*r+4))
	if field.encloses(bounds):
		pen.draw_arc(center,r,start,start+sweep,steps+1,ink,width,true)
		return
	var strip:=PackedVector2Array()
	for i in range(steps+1):
		var pt:=center+Vector2.from_angle(start+sweep*i/steps)*r
		if field.has_point(pt): strip.append(pt)
		elif strip.size()>0:
			if strip.size()>1: pen.draw_polyline(strip,ink,width,true)
			strip.clear()
	if strip.size()>1: pen.draw_polyline(strip,ink,width,true)
