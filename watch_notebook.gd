extends RefCounted

const Chronicle:=preload("res://chronicle.gd")
const Keepsake:=preload("res://branch_keepsake.gd")
const FinalRegister:=preload("res://final_register.gd")
const WATCHES:=["第一更","第二更","第三更"]
const ROUTES:=["homes","books"]

# The current watch is only appended to plans when the player leaves its report.
static func show_page(host,selected:int=-1,return_to_crossing:bool=false) -> void:
	if selected>=0 and is_instance_valid(host.overlay) and host.overlay.get_meta("notebook_watch",-1)==selected: return
	var progress:Dictionary=host.progress
	var latest:=clampi(int(progress.get("wave",0)),0,2)
	var plans=progress.get("plans",[])
	if not plans is Array: plans=[]
	var entries:Dictionary={}
	for i in range(latest+1):
		var route:=str(plans[i]) if i<plans.size() else ""
		if route not in ROUTES: route=""
		if i==latest and progress.get("stage","") in ["report","end"] and progress.get("route","") in ROUTES:
			route=progress.route
		var details:=_record(progress,i,route)
		if i==2 and progress.get("contract_edition",0)==1:
			details=FinalRegister.record(progress)
		elif i==2 and route=="books":
			details=third_book_record(progress)
		if route not in ROUTES: route=details.get("route","")
		if route in ROUTES: entries[i]={"route":route,"details":details}

	host.open_overlay("三更手记")
	var sheet:Control=host.overlay
	if entries.is_empty():
		host.label(sheet,"这一卷尚未记下归路。",236,286,797,69,24,host.INK)
		host.button(sheet,"合上手记",856,558,180,49,host.close_overlay).grab_focus()
		return
	if not entries.has(selected): selected=int(entries.keys().back())
	sheet.set_meta("notebook_watch",selected)
	var current:Button
	var group:=ButtonGroup.new()
	var index:=0
	for i:int in entries:
		var title:String=WATCHES[i]+" · "+Chronicle.CHAPTERS[i].title
		var tab:Button=host.button(sheet,title,231+index*270,183,256,49,show_page.bind(host,i),false,21)
		tab.toggle_mode=true
		tab.button_group=group
		tab.button_pressed=i==selected
		if i==selected: current=tab
		index+=1

	var choice:String=entries[selected].route
	var note:Array=Chronicle.KEEPSAKES[selected][choice]
	var record:Dictionary=entries[selected].details
	host.folio(sheet,236,272,291,236,"dialogue")
	var object:=Keepsake.new()
	sheet.add_child(object)
	object.setup(selected,choice)
	object.position=Vector2(262,298)
	object.scale=Vector2.ONE*1.67
	host.label(sheet,Chronicle.CHAPTERS[selected][choice],567,254,458,39,20,host.RED)
	host.label(sheet,note[0],563,303,453,59,36,host.INK,true)
	var words:String=FinalRegister.keepsake_words(record,choice) if selected==2 and progress.get("contract_edition",0)==1 else keepsake_words(selected,choice,record)
	host.label(sheet,words,568,374,450,111,23,host.INK)
	if record.has("saved"):
		var unit:="户" if choice=="homes" else "箱"
		var count_text:="入堡 %d %s"%[int(record.saved),unit]
		if record.has("missed"): count_text+="　·　未至 %d %s"%[int(record.missed),unit]
		host.panel(sheet,567,497,452,1,host.Folio.RULE)
		host.label(sheet,count_text,568,506,450,36,18,host.MUTED)
		var account:=_record(progress,selected,choice)
		var margin:=waystone_entry(account,choice)
		if not margin.is_empty(): host.label(sheet,margin,568,541,451,29,17,host.MUTED)
		var shelter:=post_entry(progress,selected,choice,account,record)
		if not shelter.is_empty(): host.label(sheet,shelter,568,569,280,29,17,host.MUTED)
	var focus_target:=current
	if host.crossing_id_in_book(selected,choice)>=0:
		var only_memory:bool=host.crossing_page_state(selected,choice).current_id<0
		var crossing:Button=host.button(sheet,"翻看旧印" if only_memory else "隔岸应名",234,558,184,49,host.open_crossing.bind(selected,choice,true))
		if return_to_crossing: focus_target=crossing
	host.button(sheet,"合上手记",856,558,180,49,host.close_overlay)
	if selected==2 and not preload("res://gate_roll.gd").filed(progress).is_empty():
		var roll:Button=host.button(sheet,"门边点名簿",424,558,136,49,host.open_gate_roll,false,17)
		roll.name="OpenGateRoll"
	focus_target.grab_focus()

static func _record(progress:Dictionary,index:int,route:String) -> Dictionary:
	var records=progress.get("watch_counts",{})
	var record=records.get(str(index),{}) if records is Dictionary else {}
	if record is Dictionary and record.get("route","") in ROUTES and (route.is_empty() or record.route==route):
		return record
	for key in ["result","base"]:
		var snapshot=progress.get(key,{})
		if not snapshot is Dictionary or snapshot.get("wave",-1)!=index or not snapshot.has("saved"): continue
		if snapshot.has("phase") and snapshot.phase!="won": continue
		if snapshot.get("route","") in ROUTES and (route.is_empty() or snapshot.route==route):
			return snapshot
	return {}

static func keepsake_words(index:int,route:String,record:Dictionary) -> String:
	if index!=2 or route!="books" or int(record.get("saved",-1))==3:
		return str(Chronicle.KEEPSAKES[index][route][1])
	if record.is_empty():
		return "冬生给娘留的那行，我还认得。这一页没有记全三只书箱的去处。"
	if int(record.saved)==0:
		return "冬生递来的纸角很轻。我托着它，只看见半枚红印，折痕朝着他的那一边。"
	return "有纸在檐下晾着。冬生把怀里的油纸掏出来看了一眼，又沿旧折收好。"

static func waystone_entry(record:Dictionary,route:String) -> String:
	if not record.has("waystone_lane") or not record.has("waystone_passed"): return ""
	var branch=record.waystone_lane
	var passed=record.waystone_passed
	var total:=3 if route=="books" else 6
	if typeof(branch) not in [TYPE_INT,TYPE_FLOAT] or branch!=int(branch) or int(branch) not in [0,1]: return ""
	if typeof(passed) not in [TYPE_INT,TYPE_FLOAT] or passed!=int(passed) or passed<0 or passed>total: return ""
	var road:String=preload("res://defense.gd").WAYSTONE_BRANCH_NAMES[int(branch)]
	if passed==0: return "纹石压在%s。这一更，黄幡没到岔口。"%road
	return "阿砚在%s数过了 %d %s。"%[road,int(passed),"箱书" if route=="books" else "户人家"]

static func shelter_entry(record:Dictionary,route:String) -> String:
	if record.get("waystone_lane")!=1: return ""
	var party=record.get("waystone_sheltered_id")
	var total:=3 if route=="books" else 6
	if typeof(party) not in [TYPE_INT,TYPE_FLOAT] or party!=int(party) or party<0 or party>=total: return ""
	return "十一台接住了险些走散的第 %d %s。"%[int(party)+1,"箱" if route=="books" else "户"]

static func post_entry(progress:Dictionary,index:int,route:String,account:Dictionary,arrivals:Dictionary) -> String:
	if index!=2: return shelter_entry(account,route)
	var filed=progress.get("watch_counts",{})
	var chapter=filed.get("2",{}) if filed is Dictionary else {}
	var result=progress.get("result",{})
	var marked:=false
	for entry in [account,chapter,result]:
		if entry is Dictionary and (entry.has("pennon_reserved") or entry.has("pennon_collected")): marked=true
	if not marked:
		if progress.get("contract_edition")!=1: return shelter_entry(account,route)
		if arrivals.get("route")!=route or not (chapter is Dictionary and result is Dictionary): return ""
		var ordinary:=shelter_entry(account,route)
		if ordinary.is_empty(): return ""
		for entry:Dictionary in [result,chapter]:
			if entry.is_empty(): continue
			if shelter_entry(entry,route)!=ordinary or waystone_entry(entry,route).is_empty(): return ""
			if entry.waystone_passed<1 or not is_same(entry.get("waystone_sheltered",not is_same(entry,result)),true): return ""
		return ordinary
	if progress.get("contract_edition")!=1 or route not in ROUTES or arrivals.get("route")!=route: return ""
	if arrivals.get("identity") not in ["arrived","missing"] or not (chapter is Dictionary and result is Dictionary): return ""
	var total:=6 if route=="homes" else 3
	var state:=""
	var passed:=-1
	for entry:Dictionary in [result,chapter]:
		if entry.is_empty(): continue
		var fact:=_pennon_fact(entry,total,is_same(entry,result))
		if fact.is_empty() or (not state.is_empty() and fact!=state): return ""
		if passed>=0 and passed!=entry.waystone_passed: return ""
		passed=int(entry.waystone_passed)
		state=fact
	match state:
		"reserved":
			return "留给冬生娘的旗还在十一台。" if route=="homes" else "留给归人簿的旗还在十一台。"
		"collected":
			return "冬生娘领了旗，这一更没用上。" if route=="homes" else "抬簿人领了旗，这一更没用上。"
		"spent":
			if arrivals.identity=="missing":
				return "旗挡过一回，冬生娘仍走散了。" if route=="homes" else "旗挡过一回，归人簿仍未进门。"
			return "旗挡过一回，冬生娘进了门。" if route=="homes" else "旗挡过一回，归人簿送到了。"
	return ""

static func _pennon_fact(entry:Dictionary,total:int,snapshot:bool) -> String:
	if not is_same(entry.get("pennon_reserved"),true) or entry.get("waystone_lane")!=1: return ""
	if entry.get("wave",2)!=2 or entry.get("phase","won")!="won": return ""
	if waystone_entry(entry,str(entry.get("route",""))).is_empty(): return ""
	if entry.waystone_passed<entry.saved: return ""
	var party=entry.get("final_party")
	if not party is Dictionary or party.get("id")!=total-1: return ""
	var collected=entry.get("pennon_collected",false)
	if not collected is bool or (collected and entry.waystone_passed<1): return ""
	var rescued=entry.has("waystone_sheltered_id")
	# The short chapter account keeps the sheltered id. The full snapshot also
	# carries the board's explicit confirmation that the pennon was spent.
	if not is_same(entry.get("waystone_sheltered",false if snapshot else rescued),rescued): return ""
	if rescued:
		if not collected or entry.waystone_sheltered_id!=total-1: return ""
		return "spent"
	# A reserved pennon stays with its bearer until the first breach that
	# would scatter them. Contradictory records cannot certify an unused flag.
	if collected and party.get("status")!="arrived": return ""
	if not collected and party.get("status")!="scattered": return ""
	return "collected" if collected else "reserved"

# The route has exactly three chests. A cumulative books total or a voice at
# the gate cannot tell us that the register reached the eaves this watch.
static func third_book_record(progress:Dictionary) -> Dictionary:
	if int(progress.get("wave",-1))!=2 or progress.get("stage","") not in ["report","end"]: return {}
	var route:String=str(progress.get("route",""))
	var plans=progress.get("plans",[])
	if route.is_empty() and progress.stage=="end" and plans is Array and plans.size()==3: route=str(plans[2])
	if route!="books": return {}
	var records=progress.get("watch_counts",{})
	var chapter=records.get("2",{}) if records is Dictionary else {}
	var result=progress.get("result",{})
	var filed:Dictionary={}
	var final_page:Dictionary={}
	if chapter is Dictionary and chapter.get("route","")=="books":
		filed=_three_chests(chapter)
	if result is Dictionary and result.get("wave",-1)==2 and result.get("route","")=="books" and result.get("phase","won")=="won":
		final_page=_three_chests(result)
	if not filed.is_empty() and not final_page.is_empty() and filed!=final_page: return {}
	return final_page if filed.is_empty() else filed

static func _three_chests(entry:Dictionary) -> Dictionary:
	if entry.get("route_total",3)!=3: return {}
	for key in ["saved","missed"]:
		var count=entry.get(key)
		if typeof(count) not in [TYPE_INT,TYPE_FLOAT] or count!=int(count) or count<0 or count>3: return {}
	if entry.saved+entry.missed!=3: return {}
	return {"route":"books","saved":int(entry.saved),"missed":int(entry.missed)}
