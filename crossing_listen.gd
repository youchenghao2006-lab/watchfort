extends RefCounted

const Calls = preload("res://crossing_calls.gd")

var _field:WeakRef
var _wave := -1
var _route := ""
var _carriers:Array[int] = []
var _departed:Dictionary = {}
var _current := -1
var _arrived := false
var _called := false
var _answered := false
var _silent := false

var carrier_id:int:
	get: return _current

static func key_for(wave:int,route:String) -> String:
	if wave<0 or wave>=Calls.CHAPTERS.size() or not Calls.CHAPTERS[wave].has(route): return ""
	return "%d:%s"%[wave,route]

func bind_board(board:Control) -> void:
	var previous:Control = _field.get_ref() if _field else null
	if previous==board and board!=null and _wave==board.wave and _route==board.route: return
	if previous:
		previous.carrier_crossed.disconnect(_on_crossed)
		previous.carrier_departed.disconnect(_on_departed)
	_field = null
	_wave = -1
	_route = ""
	_carriers.clear()
	_departed.clear()
	_current = -1
	_arrived = false
	_called = false
	_answered = false
	_silent = false
	if board==null or board.mode!="story" or key_for(board.wave,board.route).is_empty(): return
	_field = weakref(board)
	_wave = board.wave
	_route = board.route
	board.carrier_crossed.connect(_on_crossed)
	board.carrier_departed.connect(_on_departed)
	# Listening can start mid-crossing. Only voices still on this map can
	# supply a new exchange, even when earlier households are already safe.
	for party:Dictionary in board.caravan:
		var length:float = board.roadnet.distances[int(party.get("lane",0))][-1]
		if party.s>=length*board.LISTEN_MARK: _on_crossed(int(party.id))

func _on_crossed(id:int) -> void:
	if id<0 or _silent or _arrived or _departed.has(id) or _carriers.has(id): return
	var board:Control=_field.get_ref() if _field else null
	if board and board.final_party_id>=0 and board.final_party_id!=id: return
	if board and board.first_escort_tracked and id!=0: return
	_carriers.append(id)
	if _current<0: _current = id

func _on_departed(id:int,inside:bool) -> void:
	if id<0 or _silent or _arrived or _departed.has(id): return
	_departed[id] = true
	_carriers.erase(id)
	if id!=_current: return
	if inside:
		_arrived = true
		return
	_current = -1
	if _called:
		# The player heard a particular person called. The next household
		# cannot answer in their place.
		_silent = true
	elif not _carriers.is_empty():
		_current = _carriers.front()

func take_cue(channel_free:bool) -> Dictionary:
	if not channel_free or _silent or _current<0: return {}
	var line:Dictionary = Calls.CHAPTERS[_wave][_route]
	if not _called:
		_called = true
		return {"kind":"call","carrier_id":_current,"speaker":line.caller,"words":line.call}
	if _arrived and not _answered:
		_answered = true
		return {"kind":"reply","carrier_id":_current,"speaker":line.respondent,"words":line.reply}
	return {}

# Only this receipt belongs in a completed watch's save. A running watch
# reloads from preparation, with fresh groups and a fresh listener.
func record() -> Dictionary:
	if not _arrived: return {}
	var line:Dictionary = Calls.CHAPTERS[_wave][_route]
	return {"wave":_wave,"route":_route,"tag":key_for(_wave,_route),"carrier_id":_current,
		"call_speaker":line.caller,"call":line.call,"reply_speaker":line.respondent,"reply":line.reply,"note":line.note}
