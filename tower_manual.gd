extends Control

const Arsenal = preload("res://arsenal.gd")
const TideBook = preload("res://tide_book.gd")
# One practical pairing per entry, indexed into the same register as the forecast.
const PREFERRED_LINK := [0, 0, 1, 4, 3, 5, 4, 6]

var host
var choices: Array[Button] = []
var illustration := TideBook.TowerEmblem.new()
var tower_name: Label
var role: Label
var targets: Label
var effect: Label
var placement: Label
var pairing: Label

static func open(game, kind: int = -1) -> void:
	if game.screen != "battle" or not is_instance_valid(game.board):
		return
	if kind < 0 and game.board.selected >= 0:
		kind = int(game.board.towers[game.board.selected].get("kind", -1))
	game.open_overlay("守城手册")
	var page := new()
	game.overlay.add_child(page)
	page.setup(game, clampi(kind, 0, Arsenal.NAMES.size() - 1))

func setup(game, initial: int) -> void:
	host = game
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

	var group := ButtonGroup.new()
	for kind in Arsenal.NAMES.size():
		var caption: String = "%s　%s" % [Arsenal.NAMES[kind], Arsenal.ROLES[kind]]
		var tab: Button = host.button(self, caption, 232, 178 + 48 * kind, 218, 42, show_kind.bind(kind), false, 20)
		tab.toggle_mode = true
		tab.button_group = group
		tab.gui_input.connect(_browse.bind(kind))
		choices.append(tab)

	host.panel(self, 471, 182, 1, 375, host.Folio.RULE)
	illustration.position = Vector2(491, 179)
	illustration.size = Vector2(222, 192)
	add_child(illustration)
	tower_name = host.label(self, "", 738, 183, 304, 55, 39, host.INK, true)
	role = host.label(self, "", 741, 243, 304, 32, 20, host.RED, true)
	targets = host.label(self, "", 741, 277, 306, 32, 19, host.MUTED)
	effect = host.label(self, "", 739, 316, 308, 65, 20, host.INK)

	host.panel(self, 499, 394, 546, 1, host.Folio.RULE)
	host.label(self, "选址", 502, 407, 78, 36, 23, host.RED, true)
	placement = host.label(self, "", 586, 407, 458, 70, 20, host.INK)
	placement.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	host.panel(self, 499, 492, 546, 1, host.Folio.RULE)
	host.label(self, "配塔", 502, 505, 78, 36, 23, host.RED, true)
	pairing = host.label(self, "", 586, 505, 458, 61, 19, host.INK)
	pairing.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	host.button(self, "回到城图", 862, 576, 183, 43, host.close_overlay, false, 21)
	show_kind(initial)
	choices[initial].grab_focus()

func show_kind(kind: int) -> void:
	choices[kind].button_pressed = true
	illustration.kind = kind
	illustration.queue_redraw()
	tower_name.text = Arsenal.NAMES[kind]
	role.text = "%s　·　%d 油建台" % [Arsenal.ROLES[kind], host.board.build_cost(kind)]
	targets.text = "目标　" + str(Arsenal.TARGETS[kind])
	effect.text = Arsenal.HELP[kind]
	placement.text = Arsenal.SITING[kind]
	var pair: Array = Arsenal.LINK_DEFS[PREFERRED_LINK[kind]]
	var neighbor: int = pair[0] if pair[1] == kind else pair[1]
	pairing.text = "邻近%s可成「%s」。%s" % [Arsenal.NAMES[neighbor], pair[2], TideBook.LINKS[PREFERRED_LINK[kind]][2]]

func _browse(event: InputEvent, kind: int) -> void:
	if event is InputEventKey and event.pressed and event.keycode in [KEY_UP, KEY_DOWN]:
		var next := posmod(kind + (1 if event.keycode == KEY_DOWN else -1), choices.size())
		choices[next].grab_focus()
		show_kind(next)
		accept_event()
