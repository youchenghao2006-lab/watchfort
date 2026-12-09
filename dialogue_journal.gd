extends RefCounted

const ROWS:=4

var entries:Array[Dictionary]=[]
var last_choice:Button

func note(voice:String,words:String) -> void:
	entries.append({"voice":voice,"words":words})

func remember_choice(slip:Button) -> void:
	last_choice=slip

func attach(host,quiet:bool=false) -> void:
	var tab:Button
	if quiet: tab=host.reading_link("前文",213,63,open.bind(host))
	else: tab=host.button(host.page,"前文",739,29,97,40,open.bind(host),false,18)
	tab.tooltip_text="回看本更已经读过的对白（H）"
	tab.shortcut=_shortcut(KEY_H)

func open(host) -> void:
	if host.screen!="story" or is_instance_valid(host.overlay) or is_instance_valid(host.page_turn): return
	# The last entry is still on the cloth. Only transcribe the ink the player
	# could see before opening the book, including in the middle of a question.
	var seen:=entries.duplicate()
	var count:int=host.line.visible_characters
	if host.line.modulate.a<.01: count=0
	if count>=0 and not seen.is_empty():
		var current:Dictionary=seen.pop_back()
		if count>0:
			seen.append({"voice":current.voice,"words":str(current.words).left(count)})
	host.open_overlay("本更前文")
	if host.read_button.visible:
		host.old_focus=host.read_button
	elif is_instance_valid(last_choice) and last_choice.is_visible_in_tree() and not last_choice.disabled:
		host.old_focus=last_choice
	var last_page:=maxi(0,ceili(float(seen.size())/ROWS)-1)
	_draw_page(host,seen,last_page,last_page)

static func _shortcut(code:Key) -> Shortcut:
	var key:=InputEventKey.new()
	key.keycode=code
	var shortcut:=Shortcut.new()
	shortcut.events=[key]
	return shortcut

func _draw_page(host,seen:Array,page:int,last_page:int,step:int=0) -> void:
	var sheet:Control=host.overlay
	var section:Label=host.label(sheet,host.chapter_name(),581,97,449,43,21,host.MUTED)
	section.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	# Anchor at the newest entry so the first view always includes its context.
	var end:=seen.size()-(last_page-page)*ROWS
	var start:=maxi(0,end-ROWS)
	for i in range(start,end):
		var row:Dictionary=seen[i]
		var y:=177+(i-start)*91
		host.label(sheet,row.voice,231,y,142,80,20,host.RED,true)
		host.label(sheet,row.words,387,y,643,80,22,host.INK)
		if i+1<end: host.panel(sheet,230,y+83,803,1,Color("#b39a745e"))
	if seen.is_empty():
		host.label(sheet,"读过的对白会记在这里。",233,200,794,66,24,host.MUTED)
	var next_focus:Button
	if last_page>0:
		var prev:Button=host.button(sheet,"上一页",230,561,131,46,_turn.bind(host,seen,page,-1,last_page),false,19)
		var next:Button=host.button(sheet,"下一页",472,561,131,46,_turn.bind(host,seen,page,1,last_page),false,19)
		prev.disabled=page==0
		next.disabled=page==last_page
		prev.shortcut=_shortcut(KEY_PAGEUP)
		next.shortcut=_shortcut(KEY_PAGEDOWN)
		var number:Label=host.label(sheet,"%d / %d"%[page+1,last_page+1],365,561,102,46,19,host.MUTED)
		number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		if step<0 and not prev.disabled: next_focus=prev
		if step>0 and not next.disabled: next_focus=next
	var caption:="回到选择" if is_instance_valid(host.option_layer) and not host.read_button.visible else "接着读"
	var resume:Button=host.button(sheet,caption,847,557,182,53,host.close_overlay,true,22)
	if next_focus: next_focus.grab_focus()
	else: resume.grab_focus()

func _turn(host,seen:Array,previous:int,step:int,last_page:int) -> void:
	var page:=previous+step
	if page<0 or page>last_page or host.overlay_heading!="本更前文": return
	host.open_overlay("本更前文")
	_draw_page(host,seen,page,last_page,step)
