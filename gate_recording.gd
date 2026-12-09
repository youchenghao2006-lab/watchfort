extends RefCounted

const Roster:=preload("res://gate_roll_words.gd")
const Words:=preload("res://gate_message_words.gd")
const ROOM:=preload("res://art/contract/dawn.webp")

static func populate(host,route:String,id:int,transcript:String) -> void:
	var sheet:Control=host.overlay
	var entry:=Roster.entry(route,id)
	var photo:=TextureRect.new()
	photo.texture=ROOM
	photo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	photo.mouse_filter=Control.MOUSE_FILTER_IGNORE
	photo.position=Vector2(229,186)
	photo.size=Vector2(344,234)
	sheet.add_child(photo)
	host.label(sheet,"闻溪的录音桌",230,425,344,42,25,host.INK,true)
	host.label(sheet,"温州上河　·　2026 年，清晨",230,470,345,35,18,host.MUTED)
	host.label(sheet,entry.number+"　·　"+entry.name,602,182,437,45,26,host.INK,true)
	host.label(sheet,Roster.messenger(route,id)+"　·　启程前的口信",603,240,432,31,18,host.RED)
	host.label(sheet,"「"+Words.line(route,id)+"」",602,273,434,69,22,host.INK)
	host.panel(sheet,603,352,432,1,host.Folio.RULE)
	host.label(sheet,"闻溪录下的话",603,366,432,32,18,host.RED)
	var note:Label=host.label(sheet,transcript,602,406,436,130,23,host.INK)
	note.name="TapeTranscript"
	note.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	host.button(sheet,"收起手记",857,558,185,45,host.close_overlay,false,19).grab_focus()
