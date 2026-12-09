extends Control
## A cloth order at the outer bend. The record changes when the rear party
## actually reaches the post, even if it later scatters before the gate.

const Field:=preload("res://defense.gd")
const Convoy:=preload("res://convoy_art.gd")

var board:Field
var heading:Label
var detail:Label
var action:Button
var flag:TextureRect
var received:=false

func setup(host,field:Field) -> void:
	board=field
	position=Vector2(45,587)
	size=Vector2(401,59)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var cloth:Control=host.folio(self,0,0,401,59,"cloth")
	flag=TextureRect.new()
	flag.texture=Convoy.PENNON
	flag.self_modulate=Field.POST_FLAG_TINT
	flag.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	flag.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	flag.position=Vector2(11,8)
	flag.size=Vector2(37,40)
	flag.pivot_offset=Vector2(5,34)
	flag.mouse_filter=Control.MOUSE_FILTER_IGNORE
	cloth.add_child(flag)
	heading=host.label(cloth,"",55,3,190,27,19,host.GOLD,true)
	detail=host.label(cloth,"",55,29,190,23,16,host.PAPER)
	action=host.button(cloth,"",245,9,143,40,host.plan_pennon,false,17)
	action.name="OrderButton"
	board.changed.connect(refresh)
	refresh()

func refresh() -> void:
	var preparing:=board.phase=="prep"
	visible=board.waystone_lane==1 and (preparing or (board.phase=="running" and board.pennon_reserved))
	if not visible: return
	var homes:=board.route=="homes"
	action.visible=preparing
	detail.size.x=190 if preparing else 336
	if preparing:
		if not board.waystone_post_ready():
			heading.text="外湾 · 十一号台"
			detail.text="台上有了人，才能递旗"
			action.text="定位十一号台"
			action.tooltip_text="选中图上的十一号台，再到守城簿选塔。"
		elif board.pennon_reserved:
			heading.text="旗留冬生娘" if homes else "旗留归人簿"
			detail.text="让前队先过，等末队来"
			action.text="改为沿途接应"
			action.tooltip_text="沿途过台的队伍都可领旗，先替遇险的持旗队挡一次走散。"
		else:
			heading.text="外湾 · 沿途接应"
			detail.text="先护遇险的持旗队"
			action.text="留旗给冬生娘" if homes else "留旗给簿箱"
			var ahead:="第四户的阿禾也要空手过台。" if homes else "装水痕册的第二箱也要先过去。"
			action.tooltip_text=ahead+"只有末队走到十一号台，才能领旗抵一次走散。"
		return
	heading.text="十一号台 · 留旗"
	var who:="冬生娘" if homes else "抬簿箱的人"
	if board.waystone_sheltered:
		match board.final_party_status:
			"arrived": detail.text="旗护过"+who+"一次，人已进门。"
			"scattered": detail.text="旗护过一次，后来还是走散了。"
			_: detail.text="旗已护过一次，门外这段还得自己走。"
	elif board.pennon_collected:
		detail.text=who+"带着旗进了门。" if board.final_party_status=="arrived" else who+"已领旗，正往堡门走。"
	elif board.final_party_status=="scattered":
		detail.text="旗还在台上，等的人已在路上走散。"
	else:
		detail.text="旗在台上，等"+who+"过外湾。"
	if board.pennon_collected and not received:
		received=true
		flag.rotation=-0.24
		create_tween().tween_property(flag,"rotation",0.0,0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
