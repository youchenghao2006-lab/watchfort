extends RefCounted

# Reports only contain plain save data. The living ink references never leave
# this watch and let a reader inspect the actual position between two blows.
var _groups:Dictionary={}
var _active:Dictionary={}

func reset() -> void:
	_groups.clear()
	_active.clear()

func born(parent:Dictionary,ink:Dictionary) -> void:
	if not _groups.has(parent.id):
		_groups[parent.id]={"parent_id":int(parent.id),"lane":int(parent.get("lane",0)),"s":float(parent.s),"drops":[]}
	var child:={"id":int(ink.id),"lane":int(ink.lane),"s":float(ink.s),"status":"traveling","site":-1,"tower_kind":-1,"guard":-1}
	_groups[parent.id].drops.append(child)
	_active[ink.id]={"ink":ink,"entry":child}

func settle(ink:Dictionary,status:String,site:int=-1,kind:int=-1,guard:int=-1,at_s:float=-1.0) -> void:
	var tracked:Dictionary=_active.get(ink.get("id",-1),{})
	if tracked.is_empty() or not is_same(tracked.ink,ink): return
	var child:Dictionary=tracked.entry
	child.status=status
	child.lane=int(ink.lane)
	child.s=at_s if at_s>=0.0 else float(ink.s)
	child.site=site
	child.tower_kind=kind
	child.guard=guard
	_active.erase(ink.id)

func close_watch() -> void:
	for remaining:Dictionary in _active.values():
		settle(remaining.ink,"unfinished")

func report(parent_id:int) -> Dictionary:
	if not _groups.has(parent_id): return {}
	var result:Dictionary=_groups[parent_id].duplicate(true)
	for child:Dictionary in result.drops:
		if _active.has(child.id):
			var live:Dictionary=_active[child.id].ink
			child.lane=int(live.lane)
			child.s=float(live.s)
	return result

func reports() -> Array[Dictionary]:
	var result:Array[Dictionary]=[]
	for parent_id:int in _groups: result.append(report(parent_id))
	return result
