extends Node2D

const OUTLINE:=Color("#41463c")
const SHOES:=Color("#4b443c")
const SKIN:=Color("#e8c18c")
const CLOTH:=Color("#9c523d")
const STRING:=Color("#e5cd99")
const PENNON:=preload("res://art/field/escort_pennon.png")
const ReedChest=preload("res://reed_chest_art.gd")
const Gait=preload("res://homeward_gait.gd")
const FLAG_U:=[0.0,.28,.53,.77,1.0]

var party:Dictionary
var carrying_books:=false
var doorway:Vector2
var heading:Vector2
var arrival_time:=0.0
var last_distance:=0.0

# Once a household has been counted, its last two steps continue into the
# shaded gateway. It has no presence in the simulation from this point on.
func enter(item:Dictionary,books:bool,direction:Vector2,clock:float) -> void:
	party=item.duplicate()
	carrying_books=books
	heading=direction
	doorway=Vector2(item.p)+roadside(direction)
	position=doorway
	last_distance=party.s
	arrival_time=clock

func _process(_delta:float) -> void:
	var clock:float=get_parent().elapsed
	var age:=clock-arrival_time
	if age<0 or age>=.52:
		hide()
		queue_free()
		return
	var distance:=age*30
	position=doorway+heading*distance
	party.s=last_distance+distance
	scale=Vector2.ONE*lerpf(1.0,.76,smoothstep(0,.52,age))
	modulate.a=1.0-smoothstep(.12,.52,age)
	queue_redraw()

func _draw() -> void:
	paint(self,Vector2.ZERO,heading,party,carrying_books,get_parent().elapsed)
	standard(self,Vector2.ZERO,heading,party,carrying_books,get_parent().elapsed)

static func roadside(along:Vector2) -> Vector2:
	# Travellers hug the near shoulder. At a blockade both parties can occupy
	# the same route distance while their painted feet are still distinguishable.
	return Vector2(-5.0-absf(along.y)*5.0,14.0+absf(along.x)*5.0)

static func _half_span(along:Vector2,marked:bool) -> Vector2:
	if marked: return Vector2(along.x*11.6+4.9*absf(along.y),along.y*7.9)
	return Vector2(along.x*8.4+2.8*absf(along.y),along.y*6.7)

# The sign is tied to the leading traveller's grip. Its free end catches the
# wind even when the people below have stopped walking.
static func standard(pen:CanvasItem,foot:Vector2,along:Vector2,item:Dictionary,books:bool,time:float) -> void:
	var brace:=float(item.get("brace",0))
	var step:=sin(Gait.phase(item.s,item.id))*(1.0-brace)
	var lead:=_half_span(along,item.has("reed_letter"))
	if not books: lead*=.71
	var face:=float(item.get("facing",1))
	var grip:=foot+lead+Vector2(face*2,-10.1-absf(step)*.85+brace*2.2)
	pen.draw_set_transform(grip,-face*(.075*step+.45*brace),Vector2(-face,1))
	pennon(pen,Vector2(-2,-23),Vector2(20,28),time*4.3+item.id)
	pen.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

static func pennon(pen:CanvasItem,corner:Vector2,extent:Vector2,phase:float,tint:=Color.WHITE) -> void:
	# Deform adjacent strips along their shared edge; the bound side stays put.
	for i in FLAG_U.size()-1:
		var a:float=FLAG_U[i]
		var b:float=FLAG_U[i+1]
		var left:=Vector2(a*extent.x,sin(phase-a*3.2)*a*extent.y*.068)
		var right:=Vector2(b*extent.x,sin(phase-b*3.2)*b*extent.y*.068)
		var down:=Vector2(0,extent.y)
		var points:=PackedVector2Array([corner+left,corner+right,corner+right+down,corner+left+down])
		var uv:=PackedVector2Array([Vector2(a,0),Vector2(b,0),Vector2(b,1),Vector2(a,1)])
		pen.draw_polygon(points,PackedColorArray([tint]),uv,PENNON)

# The feet on the ground follow distance travelled. Breathing and cloth keep
# their own quiet movement when a convoy has to stop.
static func paint(pen:CanvasItem,foot:Vector2,along:Vector2,item:Dictionary,books:bool,time:float) -> void:
	var pause:=smoothstep(0,1,float(item.get("brace",0)))
	var face:=float(item.get("facing",1.0))
	var beat:=Gait.phase(item.s,item.id)
	var breath:=sin(time*2.8+float(item.id))*.42
	# When seen end-on, each porter leans out on their own side of the load.
	var spacing:=_half_span(along,item.has("reed_letter"))
	var front:=foot+spacing
	var back:=foot-spacing
	var sway:=sin(beat)*(1.0-pause)
	if books:
		var a:=back+Vector2(0,-11.6+breath+pause*2.4-absf(sway)*.65)
		var b:=front+Vector2(0,-12.1+breath+pause*2.4-absf(sin(beat+.5))*(1.0-pause)*.65)
		var sag:=1.25+sway*.45
		var middle:=(a+b)*.5+Vector2(0,sag)
		if front.y<=back.y:
			_person(pen,front,face,beat+.5,pause,breath,Color("#708b83"),1.12,true)
		else:
			_person(pen,back,face,beat,pause,breath,Color("#b78d60"),1.10,true)
		if item.has("reed_letter"):
			ReedChest.draw(pen,middle,face,sway,item.reed_letter)
		elif not item.get("lowering_chest",false):
			_book_chest(pen,middle,face,sway)
		if front.y<=back.y:
			_person(pen,back,face,beat,pause,breath,Color("#b78d60"),1.10,true)
		else:
			_person(pen,front,face,beat+.5,pause,breath,Color("#708b83"),1.12,true)
		var overhang:=(b-a).normalized()*3.0
		pen.draw_polyline(PackedVector2Array([a-overhang,a,middle,b,b+overhang]),Color("#67533e"),2.0,true)
		pen.draw_line(a,middle,Color("#e1bb82"),.8,true)
	else:
		# The child takes shorter steps and holds the adult's trailing hand.
		var child:=back.lerp(foot,.29)
		var adult:=front.lerp(foot,.29)
		var joined:=(child+adult)*.5+Vector2(0,-8.7+pause*1.0+breath)
		if child.y<adult.y:
			_person(pen,child,face,beat*1.32+.6,pause,breath,CLOTH,.90,false)
		_person(pen,adult,face,beat,pause,breath,Color("#e0bd7e"),1.22,false)
		if child.y>=adult.y:
			_person(pen,child,face,beat*1.32+.6,pause,breath,CLOTH,.90,false)
		pen.draw_polyline(PackedVector2Array([adult+Vector2(-face,-11+breath),joined,child+Vector2(face,-9+breath)]),SKIN,1.6,true)

static func _person(pen:CanvasItem,foot:Vector2,face:float,phase:float,pause:float,breath:float,coat:Color,k:float,porter:bool) -> void:
	pen.draw_ellipse(foot+Vector2(0,.4),4.8*k,1.45*k,Color("#3d43353c"),true,-1,true)
	pen.draw_set_transform(foot,0,Vector2(face*k,k))
	var stride:=sin(phase)*(1.0-pause)
	var lift:=absf(stride)*.85
	var crouch:=pause*(2.6 if porter else 1.6)+breath-lift
	for side:float in [-1.0,1.0]:
		var ankle:=Vector2(side*(1.1+2.7*stride),-maxf(0,-cos(phase)*side)*(1.0-pause)*1.65)
		var knee:=Vector2(side*(1.35+1.1*stride)+pause*1.3,-3.1+crouch*.5)
		pen.draw_polyline(PackedVector2Array([Vector2(.3,-6+crouch),knee,ankle]),SHOES,1.55,true)
		pen.draw_line(ankle-Vector2(.6,0),ankle+Vector2(1.7,0),OUTLINE,1.45,true)
	var body:=Vector2(.8+pause*.55,-10+crouch)
	var jacket:=PackedVector2Array([body+Vector2(-2.1,-2.1),body+Vector2(1.6,-2.5),
		body+Vector2(2.5,.5),body+Vector2(1.8,3.2),body+Vector2(3.1,5.1),
		body+Vector2(-3.8,5.2),body+Vector2(-2.85,1)])
	pen.draw_colored_polygon(jacket,coat)
	pen.draw_line(body+Vector2(-2.6,3.2),body+Vector2(2.1,2.8),coat.darkened(.36),1.1,true)
	var head:=body+Vector2(.3,-4.3)
	pen.draw_circle(head,2.65,SKIN,true,-1,true)
	pen.draw_circle(head+Vector2(2.05,.2),.8,SKIN,true,-1,true)
	pen.draw_arc(head+Vector2(-.3,-.55),2.35,PI*.83,TAU-.05,8,OUTLINE,1.7,true)
	pen.draw_circle(head+Vector2(-2.3,-1.75),1.2,OUTLINE,true,-1,true)
	if porter:
		pen.draw_polyline(PackedVector2Array([body+Vector2(1,-1),body+Vector2(3.7,1.3),body+Vector2(4,-1.6)]),SKIN,1.4,true)
		pen.draw_line(head+Vector2(-2.6,-.35),head+Vector2(1.5,-1.65),STRING,.9,true)
	else:
		pen.draw_line(body+Vector2(-1.8,-1.2),body+Vector2(1.8,3.1),coat.darkened(.40),1.1,true)
		pen.draw_line(body+Vector2(1.4,-.9),body+Vector2(2.2+stride*1.75,2.5),SKIN,1.4,true)
	pen.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

static func _book_chest(pen:CanvasItem,beam:Vector2,face:float,sway:float) -> void:
	var load:=beam+Vector2(-face*sway*.65,4.8)
	for side:float in [-1.0,1.0]:
		pen.draw_line(beam+Vector2(side*2.1,0),load+Vector2(side*5.7,1),OUTLINE,1.25,true)
	pen.draw_colored_polygon(PackedVector2Array([load+Vector2(-6,-.3),load+Vector2(3.8,-.3),
		load+Vector2(6.2,-2.0),load+Vector2(6.2,3.1),load+Vector2(3.8,5),load+Vector2(-6,5)]),Color("#745c42"))
	pen.draw_rect(Rect2(load+Vector2(-5.4,.2),Vector2(9,3.8)),Color("#a78352"))
	pen.draw_colored_polygon(PackedVector2Array([load+Vector2(-6,0),load+Vector2(-3.6,-2.1),
		load+Vector2(6.2,-2.1),load+Vector2(3.7,0)]),Color("#54766c"))
	pen.draw_line(load+Vector2(-1.8,-1.3),load+Vector2(-1.8,4.5),STRING,1.2,true)
	pen.draw_line(load+Vector2(-1.8,.3),load+Vector2(-3.1-.6*sway,1.9),STRING,.85,true)
