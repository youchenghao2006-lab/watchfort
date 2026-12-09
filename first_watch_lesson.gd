extends RefCounted

const TUTORIAL_VOICE := {
	"homes": [
		"瞧渡桥西头。在三号台架盏照灯，等小杏走过桥，这一段都照得着。",
		"五号台，两条路在这儿碰头。挂一口鸣钟吧。墨影的脚步一慢，桥头那盏灯就能多照几回。",
		"瞧堡门前那个弯，在七号台再架一盏照灯。天上飞来的纸鸢，也交给它。"
	],
	"books": [
		"书箱走桑陌。看土路口的九号台，把第一盏照灯架在那儿，先照着老周进弯。",
		"往两条路中间看，三号台能挂鸣钟。地上的墨影走到钟底下，两边都得慢脚。",
		"书箱得从这儿拐回大路。在五号台补一盏照灯，让老周过了这个弯还有灯接着。"
	]
}

const HOMES := [
	{"site":2, "kind":0, "place":"渡桥西头", "why":"人家要过桥。这盏灯能从桥前一路照到桥面。"},
	{"site":4, "kind":1, "place":"两路会合处", "why":"钟声能拖慢地上的墨影。挨着钟的照灯打它们更疼。"},
	{"site":6, "kind":0, "place":"堡门前的弯道", "why":"补一盏灯照住最后一道弯，也能截下飞过钟圈的纸鸢。"},
]
const BOOKS := [
	{"site":8, "kind":0, "place":"桑陌入口", "why":"书箱要拐上桑陌。让第一盏灯照住这段绕行的土路。"},
	{"site":2, "kind":1, "place":"两路之间", "why":"钟圈罩住土路和渡桥道，两边的地面墨影都会慢下来。"},
	{"site":4, "kind":0, "place":"两路会合处", "why":"书箱回到大路时，这盏灯能接着打，也照得见空中的纸鸢。"},
]

static func plan(route:String) -> Array:
	return BOOKS if route=="books" else HOMES

# Read the same towers the player sees. Loading a save or reclaiming a tower
# should immediately give the same suggestion as a newly opened board.
static func next_step(board) -> Dictionary:
	var result := {"status":"inactive", "step":0, "site":-1, "kind":-1, "place":"", "why":"", "cost":0, "done":0}
	if not is_instance_valid(board) or board.mode!="story" or board.wave!=0 or board.phase!="prep":
		return result
	var steps:=plan(board.route)
	for i in steps.size():
		var step:Dictionary=steps[i]
		var tower:Dictionary=board.towers[step.site]
		if tower.get("kind",-1)==step.kind:
			result.done+=1
		elif tower.is_empty() and result.site<0:
			result.merge(step,true)
			result.step=i+1
			result.cost=board.build_cost(step.kind)
	if result.site>=0:
		result.status="build" if board.oil>=result.cost else "low_oil"
		if result.status=="low_oil":
			result.why="这座塔还差%d油。可以按现有布防启程。"%(result.cost-board.oil)
	else:
		result.step=steps.size()
		if result.done==steps.size():
			result.status="complete"
			result.why="钟和两盏灯都就位了。请队伍启程，留意钟圈里的地面墨影。"
		else:
			result.status="custom"
			result.why="这些台址已经布好。可以照自己的摆法启程。"
	return result
