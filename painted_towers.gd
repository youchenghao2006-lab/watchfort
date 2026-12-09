extends RefCounted
## The silhouette, joinery and pigments all come from the same painted plate at
## map and handbook scale. Small meshes bend the pigment around a moving part
## without cutting rectangular patches out of the illustration.
const NAMES := ["lamp","bell","archive","drum","shuttle","mast","fan","garrison"]
const LIMITS := [
	Vector2(49,52), Vector2(54,54), Vector2(57,50), Vector2(55,48),
	Vector2(57,47), Vector2(40,58), Vector2(52,54), Vector2(68,57)
]
const FAN_ROTOR:=preload("res://art/towers/fan_rotor.png")
const SECOND_WICK:=preload("res://art/towers/lamp_flame.png")
const SHUTTLE:=preload("res://art/towers/shuttle_piece.png")
const WEAVE:=preload("res://art/towers/shuttle_under.png")
const MALLET:=preload("res://art/towers/drum_mallet.png")
const RACK:=preload("res://art/towers/drum_under.png")
const RACK_UV:=Rect2(.75166,.39844,.19124,.35714)
const MALLET_UV:=Rect2(.76760,.41183,.15936,.33036)
const CLOTH_UV:=Rect2(.27679,.48306,.31585,.10289)
const SHUTTLE_UV:=Rect2(.28795,.49561,.29353,.07779)
const FLAME_UV:=Vector2(.37,.46)
const SECOND_WICK_UV:=Vector2(.59,.475)
const BELL_PIN:=Vector2(.473,.248)
const BELL_BODY_UV:=Rect2(.221402,.248884,.476015,.551339)
const BRONZE:=preload("res://art/towers/bell_body.png")
const BELL_FRAME:=preload("res://art/towers/bell_frame.png")
const COLS:=16
const ROWS:=18
static var _images:Array[Texture2D]=[]
static var _uv:=PackedVector2Array()
static var _triangles:=PackedInt32Array()
static var _wick_weights:=PackedFloat32Array()
static var _glow:GradientTexture2D

static func _texture(kind:int) -> Texture2D:
	if _images.is_empty(): _images.resize(NAMES.size())
	if _images[kind]==null:
		_images[kind]=load("res://art/towers/"+NAMES[kind]+".png") as Texture2D
	return _images[kind]

static func _fit(kind:int,box:Vector2) -> Vector2:
	var natural:=Vector2(1,1.22) if kind==6 else _texture(kind).get_size()
	return natural*minf(box.x/natural.x,box.y/natural.y)

static func _rect(foot:Vector2,kind:int,tier:int) -> Rect2:
	var size:=_fit(kind,LIMITS[kind])*(1.0 if tier>=2 else .88)
	return Rect2(foot+Vector2(-size.x*.5,4-size.y),size)

static func lamp_wick(foot:Vector2,tier:int,second:bool) -> Vector2:
	var rect:=_rect(foot,0,tier)
	return rect.position+(SECOND_WICK_UV if second else FLAME_UV)*rect.size

static func mast_crown(foot:Vector2,tier:int) -> Vector2:
	var rect:=_rect(foot,5,tier)
	return rect.position+Vector2(.53,.052)*rect.size

static func shuttle_center(foot:Vector2,tier:int) -> Vector2:
	return _subrect(_rect(foot,4,tier),SHUTTLE_UV).get_center()

static func illustration(pen:CanvasItem,area:Rect2,kind:int) -> void:
	var size:=_fit(kind,area.size)
	var rect:=Rect2(area.get_center()-size*.5,size)
	_draw_still(pen,rect,kind,Color.WHITE)

static func ghost(pen:CanvasItem,foot:Vector2,kind:int) -> void:
	_draw_still(pen,_rect(foot,kind,1),kind,Color(.89,1,.94,.62))

static func _draw_still(pen:CanvasItem,rect:Rect2,kind:int,tint:Color) -> void:
	if kind==6:
		_windmill(pen,rect,0,tint)
	else:
		pen.draw_texture_rect(_texture(kind),rect,false,tint)

static func paint(pen:CanvasItem,foot:Vector2,kind:int,tier:int,alternate:bool,
		clock:float,age:float,aim:Vector2,boosted:bool,ready:=Vector3.ZERO) -> void:
	var rect:=_rect(foot,kind,tier)
	var image:=_texture(kind)
	var gather:=ready.z
	var toward:=Vector2(ready.x,ready.y)
	match kind:
		0:
			var flare:=(1.0-smoothstep(.04,.39,age))*smoothstep(0,.04,age)
			var flicker:=Vector2(.35*sin(clock*7+foot.x),-flare*2.1)+toward*3.0*gather
			_draw_lamp(pen,rect,image,flicker)
			_light(pen,rect,clock,age,alternate,boosted,gather)
			if gather>0:
				var glint:=Vector2(.53,.32)+toward*Vector2(.18,.10)*gather
				_shine(pen,rect,glint,Vector2(.35,.19),Color(1,.86,.46,.9*gather))
		1:
			if age<1.4 or gather>0:
				var swing:=sin(age*(24 if alternate else 15)-.80)*exp(-age*3.5)-.72*gather
				_ring_bell(pen,rect,swing*(.18 if alternate else .23))
			else: pen.draw_texture_rect(image,rect,false)
		2:
			pen.draw_texture_rect(image,rect,false)
			if age<.86 or gather>0: _turn_leaf(pen,rect,image,age,gather)
		3: _drum(pen,rect,image,age,alternate,gather)
		4: _loom(pen,rect,image,age,alternate,aim,toward,gather)
		5:
			pen.draw_texture_rect(image,rect,false)
			_charge(pen,rect,age,alternate)
			if gather>0:
				# Pick up light on the lower porcelain first, then on the crown.
				_shine(pen,rect,Vector2(.63,.50),Vector2(.60,.22),Color(.57,.81,.81,.73*sin(gather*PI)))
				_shine(pen,rect,Vector2(.56,.29),Vector2(.70,.26),Color(.74,.91,.89,gather*.78))
				_shine(pen,rect,Vector2(.53,.065)+toward*.035,Vector2(.74,.32),Color(.90,.97,1,gather*gather*.90))
		6:
			var phase:=clampf(age/.78,0,1)
			var turn:=clock*(1.0 if alternate else .77)+TAU*(1.0-pow(1.0-phase,2))
			turn+=.62*(gather+1.0-smoothstep(0,.70,age))
			_windmill(pen,rect,-turn if alternate else turn,Color.WHITE)
		7:
			pen.draw_texture_rect(image,rect,false)

static func _draw_lamp(pen:CanvasItem,rect:Rect2,image:Texture2D,flicker:Vector2) -> void:
	if _uv.is_empty():
		# Leave the stand anchored and warp the brushwork around the flame.
		var flame:=Rect2(.27,.22,.34,.33)
		for y in ROWS+1:
			for x in COLS+1:
				var uv:=Vector2(x/float(COLS),y/float(ROWS))
				_uv.append(uv)
				var dist:=((uv-flame.get_center())/(flame.size*.5)).length()
				_wick_weights.append(1.0-smoothstep(.40,1.0,dist))
				if x==COLS or y==ROWS: continue
				var i:=x+y*(COLS+1)
				_triangles.append_array(PackedInt32Array([i,i+1,i+COLS+2,i,i+COLS+2,i+COLS+1]))
	var points:=PackedVector2Array()
	points.resize(_uv.size())
	for i in points.size():
		points[i]=rect.position+_uv[i]*rect.size+flicker*_wick_weights[i]
	RenderingServer.canvas_item_add_triangle_array(pen.get_canvas_item(),_triangles,points,
		PackedColorArray([Color.WHITE]),_uv,PackedInt32Array(),PackedFloat32Array(),image.get_rid())

static func _shine(pen:CanvasItem,rect:Rect2,uv:Vector2,extent:Vector2,tint:Color) -> void:
	if _glow==null:
		var wash:=Gradient.new()
		wash.offsets=PackedFloat32Array([0,.24,.53,1])
		wash.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.57),Color(1,1,1,.2),Color(1,1,1,0)])
		_glow=GradientTexture2D.new()
		_glow.width=96
		_glow.height=96
		_glow.gradient=wash
		_glow.fill=GradientTexture2D.FILL_RADIAL
		_glow.fill_from=Vector2(.5,.5)
		_glow.fill_to=Vector2(1,.5)
	var size:=extent*rect.size
	pen.draw_texture_rect(_glow,Rect2(rect.position+uv*rect.size-size*.5,size),false,tint)

static func _light(pen:CanvasItem,rect:Rect2,clock:float,age:float,split:bool,boosted:bool,gather:float) -> void:
	var glow:=.32+.13*sin(clock*5.4)+.08*sin(clock*10.1)
	glow+=.68*(1.0-smoothstep(.04,.35,age))+.54*gather
	if boosted: glow+=.15
	_shine(pen,rect,FLAME_UV,Vector2(.44,.40),Color(1,.72,.26,glow))
	if split:
		var h:=.17+.012*sin(clock*6)+.035*(1.0-smoothstep(.04,.35,age))
		var wick_size:=Vector2(.61*h,h)*rect.size
		var root:=rect.position+Vector2(.59,.498)*rect.size
		pen.draw_texture_rect(SECOND_WICK,Rect2(root-Vector2(.24,1)*wick_size,wick_size),false)
		_shine(pen,rect,SECOND_WICK_UV,Vector2(.25,.27),Color(1,.83,.34,.22+glow*.47))

static func _turn_leaf(pen:CanvasItem,rect:Rect2,image:Texture2D,age:float,gather:float) -> void:
	var progress:=.20*gather if gather>0 else lerpf(.20,1.0,smoothstep(0,.78,age))
	if progress<=0.0 or progress>=1.0: return
	var spine:=Vector2(.495,.509)
	var edge:=Vector2(.103,-.003)
	var depth:=Vector2(-.037,.089)
	var corners:=PackedVector2Array([spine,spine+edge,spine+edge+depth,spine+depth])
	var pts:=PackedVector2Array()
	var tilt:=progress*PI
	var lift:=Vector2(edge.x*cos(tilt),edge.y*cos(tilt)-.167*sin(tilt))
	for uv:Vector2 in [spine,spine+lift,spine+lift+depth,spine+depth]:
		pts.append(rect.position+uv*rect.size)
	if absf(lift.cross(depth))<.0002: return
	var shade:=Color.WHITE.lerp(Color("#b9aa83"),.45*sin(tilt))
	pen.draw_polygon(pts,PackedColorArray([shade]),corners,image)
	pen.draw_line(pts[1],pts[2],Color(.99,.92,.73,.74*sin(tilt)),1,true)

static func _charge(pen:CanvasItem,rect:Rect2,age:float,concentrated:bool) -> void:
	if age>=.58: return
	var glow:=1.0-smoothstep(.025,.42,age)
	var color:=Color(.73,.91,1) if not concentrated else Color(.97,.87,.64)
	color.a=glow*.94
	_shine(pen,rect,Vector2(.52,.065),Vector2(.64,.26),color)
	for n in 2:
		var crest:=maxf(0.0,1.0-absf(age-.075-n*.075)/.10)
		if crest>0:
			color.a=crest*.8
			_shine(pen,rect,Vector2(.663,.28+.141*n),Vector2(.45,.13),color)

static func _subrect(rect:Rect2,uv:Rect2) -> Rect2:
	return Rect2(rect.position+uv.position*rect.size,rect.size*uv.size)

static func _source(pen:CanvasItem,rect:Rect2,image:Texture2D,uv:Rect2) -> void:
	pen.draw_texture_rect_region(image,_subrect(rect,uv),Rect2(uv.position*image.get_size(),uv.size*image.get_size()))

static func _ring_bell(pen:CanvasItem,rect:Rect2,angle:float) -> void:
	var hook:=rect.position+BELL_PIN*rect.size
	var sprite:=_subrect(rect,BELL_BODY_UV)
	pen.draw_set_transform(hook,angle,Vector2.ONE)
	pen.draw_texture_rect(BRONZE,Rect2(sprite.position-hook,sprite.size),false)
	pen.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	pen.draw_texture_rect(BELL_FRAME,rect,false)

static func _drum(pen:CanvasItem,rect:Rect2,image:Texture2D,age:float,heavy:bool,gather:float) -> void:
	if age>=.85 and gather<=0:
		pen.draw_texture_rect(image,rect,false)
		return
	# One beater leaves the keeper while its red-tied partner stays in the
	# rack. The small restoration behind it is sampled from the painted drum.
	var r:=RACK_UV
	_source(pen,rect,image,Rect2(0,0,1,r.position.y))
	_source(pen,rect,image,Rect2(0,r.end.y,1,1-r.end.y))
	_source(pen,rect,image,Rect2(0,r.position.y,r.position.x,r.size.y))
	_source(pen,rect,image,Rect2(r.end.x,r.position.y,1-r.end.x,r.size.y))
	pen.draw_texture_rect(RACK,_subrect(rect,r),false)
	var beat:=(1.0-smoothstep(.045,.55,age))*(.76+.24*cos(age*21))
	if not heavy: beat+=.46*smoothstep(.2,.29,age)*(1.0-smoothstep(.29,.68,age))
	beat*=smoothstep(0,.055,age)
	var raised:=maxf(gather,1.0-smoothstep(0,.054,age))
	var swing:=.47*raised-(1.24 if heavy else .99)*beat
	var hand:=rect.position+Vector2(.78,.728)*rect.size
	var pivot_motion:=(Vector2(-.14,-.21)*beat+Vector2(-.045,-.16)*raised)*rect.size
	var sprite:=_subrect(rect,MALLET_UV)
	pen.draw_set_transform(hand+pivot_motion,swing,Vector2.ONE)
	pen.draw_texture_rect(MALLET,Rect2(sprite.position-hand,sprite.size),false)
	pen.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	var pulse:=1.0-smoothstep(.025,.34,age)
	_shine(pen,rect,Vector2(.40,.40),Vector2(.41,.37),Color(1,.87,.60,pulse*.42))

static func _loom(pen:CanvasItem,rect:Rect2,image:Texture2D,age:float,quick:bool,aim:Vector2,toward:Vector2,gather:float) -> void:
	pen.draw_texture_rect(image,rect,false)
	if age>=.55 and gather<=0: return
	pen.draw_texture_rect(WEAVE,_subrect(rect,CLOTH_UV),false)
	var reload:=smoothstep(.09,.32 if quick else .48,age)
	var sprite:=_subrect(rect,SHUTTLE_UV)
	sprite.position-=aim*rect.size.x*.23*(1.0-reload)
	sprite.position-=toward*rect.size.x*.12*gather
	var settle:=sin(reload*PI)
	sprite.position.y-=rect.size.y*.035*settle
	pen.draw_texture_rect(SHUTTLE,sprite,false,Color(1,1,1,smoothstep(.045,.14,age)))

static func _windmill(pen:CanvasItem,rect:Rect2,angle:float,tint:Color) -> void:
	var hub:=rect.position+Vector2(.50,.399)*rect.size
	var rack:=_texture(6)
	var rack_size:=rack.get_size()*(.658*rect.size.y/rack.get_height())
	pen.draw_texture_rect(rack,Rect2(hub-Vector2(.478,.084)*rack_size,rack_size),false,tint)
	# The rotor turns in its own plane, slightly foreshortened in the view.
	var span:=rect.size.x*.94
	var corners:=PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
	var pts:=PackedVector2Array()
	for uv:Vector2 in corners:
		var point:=((uv-Vector2(.496,.503))*Vector2(.983,1)*span).rotated(angle)
		pts.append(hub+Vector2(point.x*.95,point.y))
	pen.draw_polygon(pts,PackedColorArray([tint]),corners,FAN_ROTOR)
