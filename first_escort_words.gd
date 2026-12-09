extends RefCounted

const VOICES := {
	"homes_call": ["船娘阿缨","那面黄幡停了！把船并过来，叫他们扶稳船沿。"],
	"books_call": ["船娘阿缨","那只拓箱挪不动了！把船并过来，搭把手！"],
	"homes_arrived": ["船娘阿缨","并船那阵，有个人把我袖口攥成一股绳。他们一家进了门，他还回头喊，阿缨，你那只袖子拧一拧！"],
	"homes_scattered": ["船娘阿缨","并船时，那家人扶着我的桨，稳稳当当走过一段。收更去门口一问，他们家还没应名。"],
	"books_arrived": ["阿砚","阿缨回桨去接的那只箱，角上缠了截湿绳。等箱子抬进门，她弯腰把绳解下来，水从她指缝里淌了一地。"],
	"books_scattered": ["船娘阿缨","我并过去的时候，给箱角缠了截绳。收了桨再去檐下看，那只缠绳的箱子还没送到。"],
}

static func callout(route:String) -> String:
	if route not in ["homes","books"]: return ""
	return VOICES[route+"_call"][1]

# A-Ying's six seconds of help can reach more than one boat. The account
# names only the party for which the board signed an actual assisted passage.
static func record(progress:Dictionary,route:String) -> Dictionary:
	if progress.get("contract_edition")!=1 or route not in ["homes","books"]: return {}
	var ledgers=progress.get("watch_counts",{})
	if not ledgers is Dictionary: return {}
	var chapter=ledgers.get("0",{})
	var full
	var plans=progress.get("plans",[])
	if not plans is Array: return {}
	if progress.get("wave")==0 and progress.get("stage")=="report" and progress.get("route")==route and plans.is_empty():
		full=progress.get("result",{})
	elif progress.get("wave")==1 and progress.get("stage")=="story" and plans.size()==1 and plans[0]==route:
		full=progress.get("base",{})
	else: return {}
	if not full is Dictionary or not chapter is Dictionary: return {}
	var total:=6 if route=="homes" else 3
	var known:={}
	for page:Dictionary in [full,chapter]:
		if page.is_empty(): continue
		if is_same(page,full) and (page.get("wave")!=0 or page.get("phase")!="won"): return {}
		if page.get("faction","ferry")!="ferry" or not is_same(page.get("skill_used",true),true): return {}
		if page.get("wave",0)!=0 or page.get("phase","won")!="won" or page.get("route")!=route or page.get("route_total",total)!=total: return {}
		var saved=page.get("saved")
		var missed=page.get("missed")
		if not _count(saved,total) or not _count(missed,total) or saved+missed!=total: return {}
		var escort=page.get("first_escort")
		if not escort is Dictionary or not _count(escort.get("id"),0): return {}
		var first=escort.get("status")
		var other=escort.get("help_status")
		var id=escort.get("help_id")
		if first not in ["arrived","scattered"] or other not in ["arrived","scattered"] or not _count(id,total-1): return {}
		if not is_same(escort.get("helped"),id==0) or (id==0 and first!=other): return {}
		var named_arrivals:=int(first=="arrived")+int(id!=0 and other=="arrived")
		var named_missing:=int(first=="scattered")+int(id!=0 and other=="scattered")
		if named_arrivals>saved or named_missing>missed: return {}
		var fact:={"saved":int(saved),"first":first,"id":int(id),"status":other}
		if not known.is_empty() and known!=fact: return {}
		known=fact
	return known

static func _count(value:Variant,upper:int) -> bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and value>=0 and value<=upper and value==int(value)

static func report_note(progress:Dictionary,route:String) -> String:
	var fact:=record(progress,route)
	if fact.is_empty(): return ""
	var head:="小杏这户" if route=="homes" else "周叔的头箱"
	if fact.id==0: return head+"借过船，"+("已进门。" if fact.status=="arrived" else "收更未到。")
	var place:String="第"+str(["一","二","三","四","五","六"][fact.id])+("户" if route=="homes" else "箱")
	var head_end:="已进门。" if fact.first=="arrived" else "收更未到。"
	var boat_end:="已进门。" if fact.status=="arrived" else "收更未到。"
	return head+head_end+place+"借过船，"+boat_end

static func memory(progress:Dictionary,route:String) -> Array:
	var fact:=record(progress,route)
	if fact.is_empty(): return []
	return VOICES[route+"_"+str(fact.status)].duplicate()
