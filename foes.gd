extends RefCounted

const NAMES := ["常墨","疾墨","重墨","纸鸢","聚墨团","缮墨客","墨魁","小墨滴","折甲墨","长脚墨"]
const DESCRIPTIONS := [
	"沿路前行，漏进城门扣一点城防。",
	"轻快而脆，容易冲出单台射程；地面钟声可把它留在火力区。",
	"厚重缓行，漏门扣两点城防。末更披壳，钟声能先碎壳。",
	"沿路上空掠过。地面钟、鼓和风扇碰不到它；用照灯、飞梭或引雷拦截。",
	"被打散后分成两只小墨滴，沿同一路继续奔袭。留一座群攻塔或在下游补防。",
	"给附近受伤同伴补墨，每只最多缮补三次。不会给自己或其他缮墨客补墨。",
	"末队压阵，带壳迫门。墨量降到一半就提速，漏门扣两点城防。",
	"由聚墨团分出，脚步快，经不起一次重击。让鼓波或跳雷接住两滴。",
	"赶路时收紧折甲，灯、鼓、梭与跳雷只留六成伤。卫兵贴身或钟声拖慢它时会露出甲缝。穿甲的蓄雷也打得进去。",
	"长脚贴地疾行，收腿后会连续跨步约一秒。营兵能截住它，鸣钟可打断这次跨步。",
]
const COLORS := [Color("#493b54"),Color("#645775"),Color("#574762"),Color("#846077"),
	Color("#775568"),Color("#526271"),Color("#823f53"),Color("#597172"),Color("#66546a"),Color("#3e6265")]
const DROP:=7
const FOLD_SHELL:=8
const REED_STRIDER:=9
const FoldArmour=preload("res://fold_armour.gd")
const FOLD_ATTACKS:=["light","drum","shuttle","chain"]
const NEW_FIGURES:={REED_STRIDER:"res://art/field/reed_strider.png"}
static var illustrated_figures:Dictionary={}
const STORY := [
	[0,0,1,0,2,0,1,3,0,2,1,0,3],
	[0,1,1,0,2,4,0,3,1,2,4,5,0,3,2,1,4,0],
	[0,1,1,3,2,0,4,5,3,2,1,0,4,3,2,5,1,4,0,2,3,5,1,6],
]
const RUSH := [1,1,0,3,1,1,3,4,1,0,1,3,4,1,5,1,3,4,1,1,2,3,1,1]
const SIEGE := [0,1,4,0,2,5,3,1,4,2,0,3,5,2,4,1,3,5,2,4,0,2,3,4,5,2,1,4,2,6]
const DIKE_POST := [8,0,1,8,0,2,8,1,0,4,8,2,0,1,8,4,2,8]
const SHOE_LANE := [0,0,1,1,4,3,0,1,4,3,0,1,4,3,4,0,3,4]
const REED_MAIL := [9,0,3,8,1,9,4,3,9,2,5,8,9,3,1,8,4,9,2,3,5,9,8,3,4,9,6]

static func formation(wave:int,mode:String) -> Array:
	match mode:
		"rush": return RUSH
		"siege": return SIEGE
		"dike_post": return DIKE_POST
		"shoe_lane": return SHOE_LANE
		"reed_mail": return REED_MAIL
	return STORY[clampi(wave,0,2)]

static func kind_at(wave:int,index:int,mode:String="story") -> int:
	var line:=formation(wave,mode)
	return line[posmod(index,line.size())]

static func make(wave:int,kind:int,serial:int) -> Dictionary:
	var bulk:float=[1.0,.80,1.65,.74,1.05,1.08,3.6,.30,1.35,.94][kind]
	var pace:float=[1.0,1.3,.84,1.15,.85,.83,.90,1.20,.78,.90][kind]
	var health:float=[3.0,4.8,7.4][wave]*bulk
	var ink:={"kind":kind,"id":serial,"s":0.0,"p":Vector2.ZERO,"speed":[33.0,38.0,42.0][wave]*pace,
		"hp":health,"max_hp":health,"heavy":kind in [2,6],"swift":kind==1,"flying":kind==3,
		"slow":0.0,"hit":0.0,"shell":wave==2 and kind in [2,6]}
	if kind==5:
		ink.mend_left=3
		ink.mend_cooldown=1.0
	elif kind==REED_STRIDER:
		ink.step_speed=ink.speed
		ink.stride_clock=fmod(float(serial)*.43,2.0)
	return ink

static func can_hit(ink:Dictionary,style:String) -> bool:
	return not ink.get("flying",false) or style not in ["bell","drum","wind","guard"]

static func fold_closed(ink:Dictionary) -> bool:
	return ink.get("kind",-1)==FOLD_SHELL and not ink.get("guard_held",false) and ink.get("slow",0.0)<=0.0

const HIT_TIME:=.30

static func impact_axis(ink:Dictionary,source:Vector2) -> Vector2:
	if source.is_finite():
		var away:=source.direction_to(aim_point(ink))
		if not away.is_zero_approx(): return away
	return Vector2(-float(ink.get("facing",1)),0)

static func break_shell(board,ink:Dictionary,source:Vector2,visual_delay:float=0.0) -> void:
	ink.shell=false
	var at:=aim_point(ink)
	var crack:Dictionary=board._aimed_effect("crack",at,ink,.49+visual_delay,visual_delay)
	crack["delay"]=visual_delay
	crack["axis"]=impact_axis(ink,source)
	crack["foe"]=int(ink.get("kind",2))
	ink["shell_until"]=board.elapsed+visual_delay

static func hurt(board,ink:Dictionary,amount:float,style:String="light",source:Vector2=Vector2.INF,visual_delay:float=0.0,site:int=-1,guard:int=-1) -> bool:
	if amount<=0 or ink.hp<=0 or not can_hit(ink,style): return false
	visual_delay=maxf(visual_delay,float(ink.get("unfold_at",-1.0))-board.elapsed)
	var axis:=impact_axis(ink,source)
	var armored:bool=ink.get("shell",false)
	if not ink.has("strokes"): ink.strokes=[]
	var stroke:={"at":board.elapsed+visual_delay,"axis":axis,"damage":0.0}
	ink.strokes.append(stroke)
	ink.hit=maxf(ink.hit,HIT_TIME+visual_delay)
	if armored:
		break_shell(board,ink,source,visual_delay)
		if style!="pierce": return false
	if ink.get("kind",-1)==FOLD_SHELL:
		if style in FOLD_ATTACKS:
			var closed:=fold_closed(ink)
			if closed: amount*=.60
			var cue:="fold_skid" if closed else "fold_core"
			FoldArmour.mark(board,ink,cue,axis,visual_delay)
			board.fold_contact(cue,visual_delay)
		elif style=="pierce":
			FoldArmour.mark(board,ink,"fold_pierce",axis,visual_delay)
	stroke.damage=minf(amount,ink.hp)
	ink.hp-=amount
	if ink.hp>0:
		if ink.get("kind",0)==6 and not ink.get("raging",false) and ink.hp<=ink.max_hp*.50:
			ink.raging=true
			ink.speed*=1.55
			ink["rage_at"]=board.elapsed+visual_delay
			board._effect("surge_rings",ink.p,ink.p,.7,visual_delay)
		return false
	board.shadows.erase(ink)
	board.remaining-=1
	board.dispersed+=1
	if board.dispersed%3==0: board.change_oil(1,"击散三道墨")
	var split:bool=ink.get("kind",0)==4
	var at:=aim_point(ink)
	var remains:Dictionary=board._effect("unravel" if split else "wash",at,at,.47+visual_delay)
	remains["delay"]=visual_delay
	remains["axis"]=axis
	remains["foe"]=int(ink.get("kind",0))
	remains["facing"]=float(ink.get("facing",1.0))
	remains["step"]=walk_phase(ink,board.elapsed)
	remains["armored_until"]=maxf(0,float(ink.get("shell_until",-1.0))-board.elapsed)
	remains["raging"]=ink.get("raging",false)
	remains["born_after"]=float(ink.get("unfold_at",-1.0))-board.elapsed
	if ink.kind==FOLD_SHELL: remains.fold_open=ink.get("fold_open",0.0)
	if ink.kind==DROP:
		remains.drop_branch=ink.get("drop_branch",int(ink.id)%2 if int(ink.id)>=1000 else -1)
		var tower_kind:int=board.towers[site].get("kind",-1) if site>=0 and site<board.towers.size() else -1
		board._split_ledger.settle(ink,"dispersed",site if tower_kind>=0 else -1,tower_kind,guard if tower_kind==7 else -1)
	if split:
		for branch in 2:
			var drop:=make(board.wave,DROP,1000+int(ink.id)*2+branch)
			drop.parent_id=int(ink.id)
			drop.lane=ink.get("lane",0)
			drop.drop_branch=branch
			drop.s=maxf(0,float(ink.s)-float(branch)*13.0)
			drop["unfold_at"]=board.elapsed+visual_delay
			board.place_on_lane(drop)
			board.shadows.append(drop)
			board._split_ledger.born(ink,drop)
		board.remaining+=2
	board.changed.emit()
	return true

static func update_special(board,ink:Dictionary,dt:float) -> void:
	if ink.get("kind",0)==FOLD_SHELL:
		var opening:=not fold_closed(ink)
		ink.fold_open=move_toward(float(ink.get("fold_open",0)),1.0 if opening else 0.0,dt*(5.2 if opening else 7.5))
		return
	if ink.get("kind",0)==REED_STRIDER:
		if ink.get("guard_held",false) or ink.slow>0.0:
			ink.stride_clock=0.0
		else:
			ink.stride_clock=fmod(float(ink.stride_clock)+dt,4.4)
		ink.striding=ink.stride_clock>=3.35
		ink.speed=ink.step_speed*(2.05 if ink.striding else 1.0)
		return
	if ink.get("kind",0)!=5 or int(ink.mend_left)<=0: return
	ink.mend_cooldown=maxf(0.0,ink.mend_cooldown-dt)
	if ink.mend_cooldown>0: return
	var patient:Dictionary={}
	var missing:=0.0
	for other:Dictionary in board.shadows:
		if other.get("kind",0)==5 or other.hp<=0 or Vector2(ink.p).distance_squared_to(other.p)>95.0*95.0: continue
		var wound:float=other.max_hp-other.hp
		if wound>missing:
			missing=wound
			patient=other
	if patient.is_empty():
		ink.mend_cooldown=.30
		return
	patient.hp=minf(patient.max_hp,patient.hp+1.5)
	ink.mend_left-=1
	ink.mend_cooldown=3.2
	ink.mend_until=board.elapsed+.62
	board._effect("mend",aim_point(ink),aim_point(patient),.62)

# Each drawing has a local origin at the feet. Centres also anchor tower hits.
const Walkers = preload("res://ink_walkers.gd")
const Rituals = preload("res://ink_rituals.gd")
const BoundInk = preload("res://bound_ink_art.gd")
const FIELD_SCALE := 1.22
const CENTER_HEIGHT := [12.5,14.0,13.5,23.0,14.0,14.0,17.5,6.5,13.0,17.0]
const TOP_HEIGHT := [26.0,31.0,28.0,38.0,29.0,35.0,39.0,15.0,28.0,36.0]
const FOOTPRINT := [8.5,10.0,11.5,7.0,12.0,8.0,14.5,4.5,13.5,9.0]

static func aim_point(ink:Dictionary) -> Vector2:
	var kind:int=ink.get("kind",0)
	return Vector2(ink.p)-Vector2(0,CENTER_HEIGHT[kind]*FIELD_SCALE)

static func walk_phase(ink:Dictionary,moment:float) -> float:
	if ink.kind==3: return moment*6.5+float(ink.id)
	return float(ink.s)*(.23 if ink.kind==1 else .16)+float(ink.id)*1.81

static func entrance_scale(distance:float) -> float:
	# A loaded nib touches the ground before its figure stands up in the wet mark.
	return lerpf(.59,1.0,smoothstep(0.0,17.0,distance))+.045*sin(PI*smoothstep(10.0,23.0,distance))

static func draw_wake(pen:CanvasItem,kind:int,foot:Vector2,heel:Vector2,tail:Vector2,phase:float) -> void:
	var back:=foot.direction_to(tail)
	if back.is_zero_approx(): return
	var across:=back.orthogonal()
	var breadth:=clampf(FOOTPRINT[kind]*.30,1.4,4.3)
	var curl:=sin(phase*.63)*breadth*.37
	var tip:=tail+across*curl
	if kind==3:
		# The kite sheds dry strokes in the air, with clear daylight underneath.
		var rise:=Vector2.UP*(float(CENTER_HEIGHT[kind])-.8)*FIELD_SCALE
		pen.draw_line(heel+rise,tip+rise+Vector2(0,2),Color("#382d45bd"),1.7,true)
		pen.draw_line(tip+rise+back*2,tip+rise+back*5+Vector2(0,1),Color("#4c3b5092"),.95,true)
		return
	# A curved nib-cut follows the actual roadway even when the front rounds
	# a bend. The two narrow gaps are the dry hairs of the same brush.
	pen.draw_colored_polygon(PackedVector2Array([
		foot+across*breadth*.8,heel+across*breadth,tip+back*2+across*1.1,
		heel+across*.15,tip+back*4-across*1.2,heel-across*breadth*.8,
		foot-across*breadth*.8]),Color("#35283ed4"))
	pen.draw_line(foot+across*.5,heel.lerp(tip,.53)+across*.6,Color("#b5a1adba"),.90,true)
	pen.draw_line(tip+back*4+across*1.1,tip+back*7+across*1.4,Color("#43334bb5"),1.1,true)

static func draw_icon(pen:CanvasItem,kind:int,at:Vector2,k:float=1.0,flash:float=0.0,
		phase:float=0.0,facing:float=1.0,armored:bool=false,enraged:bool=false,mending:float=0.0,
		axis:Vector2=Vector2.ZERO,kick:float=0.0,fold_open:float=-1.0,drop_branch:int=-1) -> void:
	var foot:=at+Vector2(0,CENTER_HEIGHT[kind]*k)
	var hit:=clampf(flash,0.0,1.0)
	var amplitude:=4.8 if kind==3 else (1.45 if kind in [2,6] else 2.8)
	foot+=axis*kick*amplitude*k
	var roll:=axis.x*kick*(.115 if kind==3 else (.035 if kind in [2,6] else .07))
	var press:=maxf(kick,0.0)*(.075 if kind in [2,6] else .035)
	pen.draw_set_transform(foot,roll,Vector2(k*facing*(1+press*.5),k*(1-press)))
	if kind==FOLD_SHELL:
		FoldArmour.body(pen,phase,clampf(fold_open,0,1))
	elif kind==4 or kind==DROP:
		BoundInk.body(pen,kind==4,drop_branch,phase)
	elif kind in NEW_FIGURES:
		_draw_painted_figure(pen,kind,phase,enraged)
	elif kind in [3,5,6]:
		Rituals.draw_figure(pen,kind,phase,armored,enraged,mending)
	else:
		Walkers.draw_figure(pen,kind,phase,armored)
	pen.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	if hit>.12:
		var glint:=at-axis*float(FOOTPRINT[kind])*.62*k
		var tangent:=axis.orthogonal()
		var reach:=(1.2+hit*2.2)*k
		pen.draw_polyline(PackedVector2Array([glint-tangent*reach-axis*k,glint,glint+tangent*reach]),Color("#fff1c8",hit),1.7*k,true)
		# A blow knocks two drops off the far side of the mask along its own
		# contact axis. Their pale cut edge still reads over a dark roof.
		if not axis.is_zero_approx():
			var spread:=(1.0-hit)*4.2
			for side:float in [-1.0,1.0]:
				var end:=at+(axis*(float(FOOTPRINT[kind])*.85+4+spread)+tangent*side*(2.8+spread*.5))*k
				var start:=end-(axis+tangent*side*.35)*(2.5+hit)*k
				pen.draw_line(start,end,Color("#e4dce1",hit*.80),2.75*k,true)
				pen.draw_line(start,end,Color("#38283e",hit),1.45*k,true)

static func _draw_painted_figure(pen:CanvasItem,kind:int,phase:float,striding:bool) -> void:
	if not illustrated_figures.has(kind):
		illustrated_figures[kind]=load(NEW_FIGURES[kind])
	var image:Texture2D=illustrated_figures[kind]
	if image==null: return
	var stride:=sin(phase)
	var size:=Vector2(43.0,37.0)
	var lift:=absf(stride)*(3.5 if striding else 1.6)
	if striding: size*=Vector2(1.10,.94)
	var scale:=minf(size.x/image.get_width(),size.y/image.get_height())
	size=image.get_size()*scale
	if striding:
		pen.draw_texture_rect(image,Rect2(Vector2(-size.x*.50-3,-size.y-lift+1),size),false,Color(0.46,0.38,0.52,.25))
	var foot:=Vector2(stride*1.10,-lift)
	pen.draw_texture_rect(image,Rect2(foot-Vector2(size.x*.50,size.y),size),false)

# At the instant a projectile is launched, the simulation already knows it
# was lethal. Keep its figure on the map until the painted stroke reaches it.
static func draw_remains(pen:CanvasItem,e:Dictionary) -> void:
	var delay:=float(e.get("delay",0.0))
	var age:=float(e.age)-delay
	var kind:int=e.get("foe",2 if e.kind=="crack" else 0)
	var at:=Vector2(e.a)
	var axis:Vector2=e.get("axis",Vector2.RIGHT)
	if e.kind=="crack":
		if age>=0: _draw_shell_chips(pen,e.b,axis,kind,age/(float(e.duration)-delay))
		return
	if age<0:
		if float(e.age)>=float(e.get("born_after",-1.0)):
			draw_icon(pen,kind,at,FIELD_SCALE,0.0,float(e.get("step",0)),float(e.get("facing",1)),
				float(e.get("armored_until",0))>float(e.age),e.get("raging",false),0.0,Vector2.ZERO,0.0,e.get("fold_open",-1.0),e.get("drop_branch",-1))
		return
	var t:=clampf(age/(float(e.duration)-delay),0,1)
	var ground:=at+Vector2.DOWN*float(CENTER_HEIGHT[kind])*FIELD_SCALE
	if e.kind=="unravel":
		BoundInk.release(pen,ground,float(e.get("facing",1)),FIELD_SCALE,float(e.get("step",0)),t)
		return
	# The coloured paper loses its folds, falls into ink and wicks out.
	if t<.20:
		var crease:=smoothstep(0.0,.20,t)
		var k:=FIELD_SCALE*lerpf(1.0,.25,crease)
		var anchor:=ground+Vector2.UP*float(CENTER_HEIGHT[kind])*k+axis*2.2*crease
		draw_icon(pen,kind,anchor,k,1.0-crease,float(e.get("step",0)),float(e.get("facing",1)),
			false,e.get("raging",false),0.0,axis,.7*(1.0-crease),e.get("fold_open",-1.0),e.get("drop_branch",-1))
	var puddle:=ground+axis*2.0
	var spread:=smoothstep(.18,.83,t)
	var stain:=spread*(1.0-smoothstep(.60,1.0,t))
	if stain>.01:
		var flat:=float(FOOTPRINT[kind])*(.30+.65*spread)
		pen.draw_ellipse(puddle,flat,flat*.25,Color("#334641",.69*stain),true,-1,true)
		pen.draw_line(puddle+Vector2(flat*.35,0),puddle+Vector2(flat*1.48,-.8),Color("#4b5c54",.54*stain),1.2,true)
	var dye:Color=COLORS[kind]
	var facing:float=e.get("facing",1)
	for i in 3:
		var side:=float(i-1)*facing
		var trim:=Vector2(side*(2.7+t*8),-sin(PI*t)*(3+i)+float(i-1)*1.8)
		var pos:=at.lerp(puddle,t*t)+trim+axis*(2+3*t)
		var angle:=side*(.42+t*1.8)+float(i)*1.34
		var fold:=Vector2.from_angle(angle)*(3.1-1.1*t)
		var cross:=fold.orthogonal()*.55
		var opacity:=1.0-smoothstep(.48,.94,t)
		pen.draw_colored_polygon(PackedVector2Array([pos-fold,pos+cross,pos+fold*1.55,pos-cross]),Color(dye,opacity))
		pen.draw_line(pos-fold,pos+fold*.9,Color("#e4c99e",opacity*.86),1.0,true)

static func _draw_shell_chips(pen:CanvasItem,at:Vector2,axis:Vector2,kind:int,t:float) -> void:
	var armor:=Color("#b58958") if kind==6 else Color("#827386")
	var rim:=Color("#efd68a") if kind==6 else Color("#cfbfd2")
	var opacity:=1.0-smoothstep(.55,1.0,t)
	for i in 3:
		var side:=float(i-1)
		var drift:=Vector2(side*(5+10*t),-4-(7+i)*sin(t*PI)+11*t*t)+axis*(2+5*t)
		var chip:=at+drift
		var face:=Vector2.from_angle(side*.72+side*t*2.7+i*.22)*(3.2-t*.9)
		var normal:=face.orthogonal()*.56
		var plate:=PackedVector2Array([chip-face-normal*.3,chip-face*.4+normal,chip+face,chip+face*.6-normal])
		pen.draw_colored_polygon(plate,Color(armor,opacity))
		pen.draw_polyline(PackedVector2Array([plate[0],plate[1],plate[2]]),Color(rim,opacity),1.25,true)
