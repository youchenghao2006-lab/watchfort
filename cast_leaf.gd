extends RefCounted
## A place-indexed contact book inside the existing folio overlay.

const Records := preload("res://cast_records.gd")
const Portrait := preload("res://ledger_portrait.gd")
const FieldNotes := preload("res://cast_field_notes.gd")
const ShoeMemory := preload("res://shoe_pattern_memory.gd")
const PAGE_SIZE := 7
const WALL := "res://art/contract/wall_still.webp"
const SHOP := "res://art/river_oil_lamp.png"

static func populate(host) -> void:
	var leaf := Leaf.new()
	leaf.name = "CastLeaf"
	host.overlay.add_child(leaf)
	leaf.setup(host)

class Leaf extends Control:
	var book
	var groups: Array[Button] = []
	var rows: Array[Button] = []
	var page_previous: Button
	var page_next: Button
	var page_number: Label
	var close_book: Button
	var detail: Control
	var person: Label
	var role: Label
	var origin: Label
	var body: Label
	var mark: Label
	var mark_title: Label
	var picture: TextureRect
	var caption: Label
	var mat: ColorRect
	var partner_card: Control
	var partner_tab: Button
	var partner_image: TextureRect
	var contact_prints: Dictionary = {}
	var shoe_pattern: Dictionary = {}
	var witnessed := "first"
	var turn: Tween
	var group_index := 0
	var page_index := 0
	var selected_row := -1

	func setup(host) -> void:
		book = host
		shoe_pattern = ShoeMemory.read(book.archive_path)
		witnessed = FieldNotes.leaf_key(book.progress if book.drill.is_empty() else book.bookmarked_campaign)
		if book.drill.is_empty() and book.screen == "story" and book.progress.get("stage") == "coda" and book.progress.get("contract_edition") == 1 and book.line_index == 4:
			if is_instance_valid(book.line) and (book.line.visible_characters < 0 or book.line.visible_characters >= book.line.text.length()):
				witnessed = "homecoming"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for index in Records.GROUPS.size():
			var section := book.button(self, Records.GROUPS[index].title, 227 + index * 118, 173,
				112, 38, _open_group.bind(index), false, 18) as Button
			section.name = "CastGroup%d" % index
			groups.append(section)
		for index in PAGE_SIZE:
			var item := book.button(self, "", 227, 235 + index * 42, 213, 38,
				_read_row.bind(index), false, 19) as Button
			item.name = "CastRow%d" % index
			item.focus_entered.connect(_read_row.bind(index))
			rows.append(item)
		page_previous = book.button(self, "上一页", 227, 544, 64, 32, _move_page.bind(-1), false, 15)
		page_previous.name = "CastPrev"
		page_number = book.label(self, "", 293, 544, 80, 32, 15, book.MUTED)
		page_number.name = "CastPage"
		page_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		page_next = book.button(self, "下一页", 375, 544, 65, 32, _move_page.bind(1), false, 15)
		page_next.name = "CastNext"
		book.panel(self, 458, 235, 1, 343, Color("#b39a7488"))
		detail = book.layer(self)
		person = book.label(detail, "", 479, 230, 308, 54, 35, book.INK, true)
		person.name = "CastName"
		role = book.label(detail, "", 481, 291, 317, 35, 20, book.INK)
		role.name = "CastRole"
		origin = book.label(detail, "", 481, 333, 325, 40, 17, book.MUTED)
		origin.name = "CastOrigin"
		mat = book.panel(detail, 831, 227, 207, 115, Color("#ac9470"))
		picture = TextureRect.new()
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		picture.name = "CastIllustration"
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		detail.add_child(picture)
		caption = book.label(detail, "", 819, 345, 226, 28, 15, book.MUTED)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		book.panel(detail, 479, 379, 559, 1, Color("#b39a7488"))
		body = book.label(detail, "", 479, 388, 560, 101, 21, book.INK)
		body.name = "CastBody"
		body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		mark_title = book.label(detail, "页边记", 480, 491, 558, 27, 17, book.RED)
		mark = book.label(detail, "", 479, 522, 560, 63, 19, book.INK)
		mark.name = "CastMark"
		mark.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		close_book = book.button(self, "合上手记", 894, 591, 146, 37, book.close_overlay, false, 19)
		close_book.name = "CastBack"
		partner_card = book.layer(self)
		partner_card.name = "CastPartnerCard"
		partner_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		book.panel(partner_card, 228, 424, 211, 73, Color("#9c865f"))
		partner_image = TextureRect.new()
		partner_image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		partner_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		partner_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		partner_image.position = Vector2(230, 426)
		partner_image.size = Vector2(207, 69)
		partner_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		partner_card.add_child(partner_image)
		partner_tab = book.button(partner_card, "", 228, 502, 211, 40, _turn_to_partner, false, 18)
		partner_tab.name = "CastPartner"
		_open_group(0)
		groups[0].grab_focus()

	func _open_group(index: int) -> void:
		group_index = index
		page_index = 0
		for i in groups.size():
			groups[i].theme_type_variation = &"SealAction" if i == group_index else &"FolioAction"
		_refresh_page()

	func _move_page(step: int) -> void:
		page_index += step
		_refresh_page()
		rows[0].grab_focus()

	func _refresh_page() -> void:
		var names: Array = Records.GROUPS[group_index].names
		var pages := ceili(float(names.size()) / PAGE_SIZE)
		page_index = clampi(page_index, 0, pages - 1)
		selected_row = -1
		var visible_rows := mini(PAGE_SIZE, names.size() - page_index * PAGE_SIZE)
		for i in rows.size():
			rows[i].visible = i < visible_rows
			if rows[i].visible:
				rows[i].text = names[page_index * PAGE_SIZE + i]
		page_previous.visible = pages > 1
		page_next.visible = pages > 1
		page_number.visible = pages > 1
		page_previous.disabled = page_index == 0
		page_next.disabled = page_index + 1 == pages
		page_number.text = "%d / %d" % [page_index + 1, pages]
		var footer := close_book
		if pages > 1:
			footer = page_next if page_previous.disabled else page_previous
		for i in groups.size():
			groups[i].focus_neighbor_left = groups[i].get_path_to(groups[posmod(i - 1, groups.size())])
			groups[i].focus_neighbor_right = groups[i].get_path_to(groups[(i + 1) % groups.size()])
			groups[i].focus_neighbor_bottom = groups[i].get_path_to(rows[0])
		for i in visible_rows:
			var above := groups[group_index] if i == 0 else rows[i - 1]
			var below := footer if i + 1 == visible_rows else rows[i + 1]
			rows[i].focus_neighbor_top = rows[i].get_path_to(above)
			rows[i].focus_neighbor_bottom = rows[i].get_path_to(below)
			rows[i].focus_neighbor_right = rows[i].get_path_to(close_book)
		page_next.focus_neighbor_top = page_next.get_path_to(rows[visible_rows - 1])
		page_previous.focus_neighbor_top = page_previous.get_path_to(rows[visible_rows - 1])
		close_book.focus_neighbor_top = close_book.get_path_to(rows[visible_rows - 1])
		_read_row(0)

	func _read_row(index: int) -> void:
		if index == selected_row or not rows[index].visible:
			return
		selected_row = index
		for i in rows.size():
			rows[i].theme_type_variation = &"SealAction" if i == index else &"FolioAction"
		var person_name := rows[index].text
		var record: Dictionary = Records.PEOPLE[person_name]
		person.text = person_name
		role.text = record.role
		origin.text = record.where
		body.text = record.body
		mark.text = record.mark
		mark_title.text = "页边记"
		partner_card.visible = FieldNotes.NOTES.first.has(person_name)
		if partner_card.visible:
			_set_field_note(person_name)
		else:
			var shoe := Records.shoe_note(person_name,shoe_pattern)
			if not shoe.is_empty():
				mark_title.text = shoe.heading
				mark.text = shoe.words
				_show_print(shoe.art,shoe.region,shoe.caption)
			elif witnessed == "first" and person_name == "外婆":
				body.text = "讲渡口时，她常常讲到一半就改口，问小溪的鞋底滑不滑。拐弯处有树根，有一级石阶要抬高脚。闻溪后来走过好些埠头，记得最牢的还是她那一声小名。"
				mark.text = "那盘带子收在闻溪的抽屉里。乔宁收好桥头的话筒，就要回来听。"
			if shoe.is_empty(): _set_illustration(person_name)
		if turn:
			turn.kill()
		detail.modulate.a = 0.4
		turn = create_tween()
		turn.tween_property(detail, "modulate:a", 1.0, 0.16)

	func _set_field_note(person_name: String) -> void:
		var entry: Array = FieldNotes.NOTES[witnessed][person_name]
		mark_title.text = entry[0]
		if not entry[1].is_empty(): mark.text = entry[1]
		_show_print(entry[2],entry[3],entry[4])
		var other := "乔宁" if person_name == "闻溪" else "闻溪"
		partner_tab.text = "翻看%s的那一页　›" % other
		var morning := witnessed == "homecoming"
		partner_image.texture = _contact_print(FieldNotes.DAWN if morning else FieldNotes.STUDIO, FieldNotes.MORNING_TAPE if morning else FieldNotes.RECORDER, Vector2i(414, 138))
		partner_tab.focus_neighbor_top = partner_tab.get_path_to(rows[selected_row])
		partner_tab.focus_neighbor_right = partner_tab.get_path_to(close_book)
		rows[selected_row].focus_neighbor_right = rows[selected_row].get_path_to(partner_tab)

	func _show_print(path: String, region: Rect2, title: String) -> void:
		picture.texture = _contact_print(path,region,Vector2i(494,236))
		picture.position = Vector2(790,224)
		picture.size = Vector2(247,118)
		mat.position = picture.position - Vector2(2,2)
		mat.size = picture.size + Vector2(4,4)
		caption.position = Vector2(790,345)
		caption.size.x = 247
		caption.text = title

	func _contact_print(path: String, region: Rect2, print_size: Vector2i) -> Texture2D:
		var cache_key := [path, region, print_size]
		if contact_prints.has(cache_key): return contact_prints[cache_key]
		var original: Texture2D = load(path)
		var image := original.get_image()
		if region.has_area(): image = image.get_region(Rect2i(region))
		# These scene paintings have no mipmaps. Resample the two-inch paper
		# prints once so ink, roof tiles and woven cloth stay legible at 720p.
		var scale_factor := maxf(float(print_size.x)/image.get_width(), float(print_size.y)/image.get_height())
		image.resize(roundi(image.get_width()*scale_factor), roundi(image.get_height()*scale_factor), Image.INTERPOLATE_LANCZOS)
		image = image.get_region(Rect2i((image.get_size()-print_size)/2, print_size))
		image.generate_mipmaps()
		var thumbnail := ImageTexture.create_from_image(image)
		contact_prints[cache_key] = thumbnail
		return thumbnail

	func _turn_to_partner() -> void:
		var next := Records.GROUPS[0].names.find("乔宁" if person.text == "闻溪" else "闻溪")
		rows[next].grab_focus()

	func _set_illustration(person_name: String) -> void:
		caption.position = Vector2(819, 345)
		caption.size.x = 226
		var portrait_index: int = Portrait.ROLES.get(person_name, -1)
		if portrait_index in Portrait.CROPS:
			var crop := AtlasTexture.new()
			crop.atlas = Portrait.WENXI if portrait_index == 7 else (Portrait.FACES if portrait_index < 3 else Portrait.GUILDS)
			crop.region = Portrait.CROPS[portrait_index]
			crop.filter_clip = true
			picture.texture = crop
			picture.position = Vector2(887, 225)
			picture.size = Vector2(94, 114)
			caption.text = "%s小像" % person_name
		else:
			var group: Dictionary = Records.GROUPS[group_index]
			var path: String = group.art
			caption.text = group.caption
			match person_name:
				"阿禾", "阿满", "阿满的妹妹":
					path = "res://art/shoe_lane/bench.webp"
					caption.text = "北桥鞋巷的矮凳"
				"城墙旁的渡妇", "送石灰的人":
					path = WALL
					caption.text = "旧城的墙基"
				"阿棠的师父", "冬生娘":
					path = SHOP
					caption.text = "案上一盏油灯"
				"卖糕人":
					path = "res://art/menders_room.png"
					caption.text = "惜字书社的补书房"
			picture.texture = load(path)
			picture.position = Vector2(832, 229)
			picture.size = Vector2(204, 111)
		mat.position = picture.position - Vector2(2, 2)
		mat.size = picture.size + Vector2(4, 4)
