extends RefCounted

const Board:=preload("res://defense.gd")
const Foes:=preload("res://foes.gd")

const VOICES := {
	-1: [
		["闻溪","盾声怎么跑到来路那头去了？我还把话筒冲着营门，等转过手，那声响已经过去了。"],
		["阿砚","我瞧见了。举盾的人把脚跟往泥里一钉，新来的墨就顿在那儿。你看我袖口，伸手指给你时，蹭了图边一点朱。"],
	],
	1: [
		["阿砚","你把这段再放一下。我在靠门的新哨瞧见守卒接住一道墨，怎么里头还有人扫地的动静？"],
		["闻溪","八成是我的袖口。盾声贴着门边过来，我一下把话筒往怀里缩了。你听，第二声软得多。"],
	],
	0: [
		["阿砚","守卒回到原哨，架盾接住一道墨。我提笔一记，又点在旧墨眼里了。过会儿谁还知道他们走过这一圈？"],
		["闻溪","你从这里画出去，再折回来。嗯，就留着这道弯吧。我替你按着纸角，等墨干。"],
	],
}

static func all_lines() -> Array:
	return VOICES[-1]+VOICES[1]+VOICES[0]

static func passage(progress:Dictionary) -> Array:
	if progress.get("contract_edition")!=1 or progress.get("wave")!=2 or progress.get("stage")!="story": return []
	var record=progress.get("base")
	var routes=progress.get("plans")
	if not record is Dictionary or record.get("phase")!="won" or record.get("wave")!=1: return []
	if not routes is Array or routes.size()!=2 or routes[1] not in ["homes","books"] or record.get("route")!=routes[1]: return []
	var witness=record.get("watch_answer")
	if not witness is Dictionary: return []
	var site=witness.get("site")
	var bearing=witness.get("bearing")
	var kind=witness.get("kind")
	if not _whole(site) or site<0 or site>=Board.SITES.size(): return []
	if not _whole(bearing) or not VOICES.has(int(bearing)): return []
	if not _whole(kind) or kind==3 or (kind!=Foes.DROP and int(kind) not in Foes.STORY[1]): return []
	return VOICES[int(bearing)]

static func _whole(value:Variant) -> bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and value==int(value)
