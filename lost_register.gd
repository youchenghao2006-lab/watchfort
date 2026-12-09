extends Control

const WET_PAGE:=preload("res://art/contract/wet_register.webp")

const VOICES := {
	"first":[
		["阿砚","纸都湿透了，偏这一个指印还热。你摸，开更时我按下去，拇指就是这么歪的。"],
		["闻溪","我摸到了。手别挪，我跟你一块按。水退回开更的时候，你替我举着图，我把刚才漏墨的地方指给你。"],
	],
	"again":[
		["阿砚","手还认得这枚印。这回我扶住簿子，你按。"],
		["闻溪","好。等水退回去，咱们先看看门边那段路。"],
	],
}

static func all_lines() -> Array:
	return VOICES.first+VOICES.again

var host
var lines:Array

func setup(game,repeated:bool) -> void:
	host=game
	name="LostRegister"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	lines=VOICES.again if repeated else VOICES.first
	for i in lines.size():
		var y:=198+122*i
		var actor:Label=host.label(self,lines[i][0],64,y,402,32,23,host.GOLD,true)
		var words:Label=host.label(self,lines[i][1],65,y+35,440,89,23,host.PAPER)
		words.vertical_alignment=VERTICAL_ALIGNMENT_TOP
		for element:Label in [actor,words]:
			element.add_theme_constant_override("outline_size",3)
			element.add_theme_color_override("font_outline_color",Color("#192a2bd9"))

