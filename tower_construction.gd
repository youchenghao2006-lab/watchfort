extends RefCounted

const Plate=preload("res://painted_towers.gd")
const TIMBER=preload("res://art/field/timber_bridge.png")
const FRAME=preload("res://art/field/build_frame.png")
const DURATION:=.96
# Where the working part meets its stand, measured on each painted plate.
const JOINT:=[.66,.255,.344,.747,.57,.705,.40,.397]
const TILT:=[.19,.04,-.04,-.44,.12,-1.02,.0,.045]
const HAUL:=[Vector2(-8,-9),Vector2(1,-15),Vector2(2,-15),Vector2(13,-4),
	Vector2(-12,-8),Vector2.ZERO,Vector2(14,-7),Vector2(-2,-16)]

static func _slice(pen:CanvasItem,texture:Texture2D,rect:Rect2,uv:Rect2,tint:=Color.WHITE) -> void:
	if uv.size.x<=0.001 or uv.size.y<=0.001: return
	var size:=texture.get_size()
	pen.draw_texture_rect_region(texture,Rect2(rect.position+uv.position*rect.size,uv.size*rect.size),
		Rect2(uv.position*size,uv.size*size),tint)

static func _delivery(pen:CanvasItem,foot:Vector2,rect:Rect2,t:float) -> void:
	if t>=.52: return
	var fade:=1.0-smoothstep(.34,.52,t)
	var grain:=Rect2(22,11,106,16)
	for i in 3:
		var arrival:=smoothstep(i*.045,.16+i*.045,t)
		var across:=Vector2(rect.size.x*(.43+.052*i),-2.5+i*.2)
		var start:=foot+Vector2(-rect.size.x*.55-i,4.5+i*2)+Vector2(-13,4)*(1-arrival)
		var beam:=Rect2(Vector2.ZERO,Vector2(across.length(),2.4))
		pen.draw_set_transform(start,across.angle()-.12*(1-arrival),Vector2.ONE)
		pen.draw_texture_rect_region(TIMBER,beam,grain,Color(.91,.85,.71,fade))
	pen.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

static func _scaffold(pen:CanvasItem,foot:Vector2,rect:Rect2,t:float) -> void:
	var rise:=smoothstep(.05,.36,t)
	var withdraw:=smoothstep(.76,1.0,t)
	var aspect:=FRAME.get_width()/float(FRAME.get_height())
	var width:=maxf(rect.size.x+11,rect.size.y*.92*aspect)
	var size:=Vector2(width,width/aspect)
	var bounds:=Rect2(foot+Vector2(-size.x*.5,5-size.y),size)
	# The rear uprights come up in place. At the end the two trestles are
	# rolled away from the finished work on opposite sides of the site.
	var fade:=Color(1,1,1,1-withdraw)
	for side in 2:
		var lift:=clampf(rise*(1.1 if side==0 else 1.0),0,1)
		var uv:=Rect2(.5*side,1-lift,.5,lift)
		var shifted:=Rect2(bounds.position+Vector2((side*2-1)*withdraw*8,withdraw*2),bounds.size)
		_slice(pen,FRAME,shifted,uv,fade)

static func _load_in(t:float) -> float:
	# A short rebound lets the weight settle on the crossbeam.
	if t<.80: return 1-pow(1-t/.80,2)
	return 1.0+.085*sin((t-.80)/.20*PI)

static func _wind_wheel(pen:CanvasItem,rect:Rect2,clock:float,alternate:bool,t:float) -> void:
	var hub:=rect.position+Vector2(.50,.399)*rect.size
	var rack:=Plate._texture(6)
	var rack_size:=rack.get_size()*(.658*rect.size.y/rack.get_height())
	var stand:=Rect2(hub-Vector2(.478,.084)*rack_size,rack_size)
	var raised:=smoothstep(.13,.53,t)
	_slice(pen,rack,stand,Rect2(0,1-raised,1,raised))
	if t<.48: return
	var fixed:=_load_in(clampf((t-.48)/.38,0,1))
	var angle:=clock*(1.0 if alternate else .77)
	if alternate: angle=-angle
	angle-=(1.0-fixed)*.60
	var uv:=PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
	var points:=PackedVector2Array()
	for corner:Vector2 in uv:
		var offset:=((corner-Vector2(.496,.503))*Vector2(.983,1)*rect.size.x*.94).rotated(angle)
		points.append(hub+Vector2(offset.x*.95,offset.y)+HAUL[6]*(1-fixed))
	var pigment:=Color(1,1,1,smoothstep(.48,.55,t))
	pen.draw_polygon(points,PackedColorArray([pigment]),uv,Plate.FAN_ROTOR)

static func paint(pen:CanvasItem,foot:Vector2,tower:Dictionary,t:float,clock:float) -> void:
	var kind:int=tower.kind
	var rect:=Plate._rect(foot,kind,tower.level)
	_delivery(pen,foot,rect,t)
	if kind==6:
		_wind_wheel(pen,rect,clock,tower.get("alternate",false),t)
	else:
		var image:=Plate._texture(kind)
		var joint:float=JOINT[kind]
		var height:float=(1-joint)*smoothstep(.13,.53,t)
		_slice(pen,image,rect,Rect2(0,1-height,1,height))
		if t>=.48:
			var placed:=_load_in(clampf((t-.48)/.38,0,1))
			var hinge:=rect.position+rect.size*Vector2(.5,joint)
			pen.draw_set_transform(hinge+HAUL[kind]*(1-placed),TILT[kind]*(1-placed),Vector2.ONE)
			var part:=Rect2(rect.position-hinge,rect.size)
			_slice(pen,image,part,Rect2(0,0,1,joint),Color(1,1,1,smoothstep(.48,.55,t)))
			pen.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	_scaffold(pen,foot,rect,t)
