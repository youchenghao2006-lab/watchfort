extends RefCounted

const Roads:=preload("res://route_network.gd")
const Foes:=preload("res://foes.gd")

# The final entry is the little drop shed by a broken ink cluster.
const RETRY_LINES:=[
	"沿这条路的弯处架一盏照灯，叫它先照领头的。墨影拐弯时还在灯圈里。",
	"把鸣钟架在照灯旁。疾墨脚下一慢，灯就能多照一回。",
	"把这条路上的照灯调到「重墨优先」，远远瞧见那道厚影就照住它。",
	"纸鸢从钟声上头飞过去。下回把飞梭坊架在这条路边，梭子够得着它。",
	"聚墨团散开会落下两滴。在它往堡门去的路上架座潮鼓台，一圈鼓波能扫到两滴。",
	"缮墨客总贴着别的墨影补墨。让潮鼓台的鼓圈罩住它们挤在一起的那段路。",
	"先用鸣钟震开墨魁的壳，再叫照灯盯住它。它到半血就要加快脚步。",
	"是聚墨团散下的小墨滴。下回给路的后半程留座潮鼓台，趁两滴挨得近时一起震。",
]

static func lines(record:Variant,wave:int) -> PackedStringArray:
	if not record is Dictionary or int(record.get("wave",-1))!=wave: return []
	var lane:=int(record.get("lane",-1))
	var kind:=int(record.get("kind",-1))
	var count:=int(record.get("breaches",0))
	if lane<0 or lane>=Roads.NAMES[wave].size() or kind<0 or kind>Foes.DROP or count<1: return []
	var road:String=Roads.NAMES[wave][lane]
	var foe:String="小墨滴" if kind==Foes.DROP else Foes.NAMES[kind]
	var witness:="从%s来的墨影，伤了堡门 %d 次。最后闯进来的是%s。"%[road,count,foe]
	return PackedStringArray([witness,RETRY_LINES[kind]])
