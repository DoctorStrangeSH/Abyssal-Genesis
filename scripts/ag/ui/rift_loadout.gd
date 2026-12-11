extends RefCounted
## A small, selectable portrait of the floor the player actually built.
const Expedition = preload("res://scripts/ag/run/expedition.gd")
const MapArt = preload("res://scripts/ag/ui/rift_map_art.gd")
const Mini = preload("res://scripts/ag/ui/minimap.gd")
const Kit = preload("res://scripts/ag/ui/hud_kit.gd")
const UI = preload("res://scripts/ui/ui_style.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const Reg = preload("res://scripts/ag/core/registry.gd")
const Resources = preload("res://scripts/ag/ui/resource_bar.gd")
const MAP_SIZE := Vector2(258, 152)
const TIERS := ["", "I", "II", "III", "IV"]
const SUPPLY_USE := {
	"resource.biomass": "Build and summon",
	"resource.ore": "Upgrade buildings and forge runes",
	"resource.genome": "Evolve and summon",
}


static func halls(parent: Control, sp, on_select: Callable) -> void:
	var area := Control.new()
	area.name = "RiftHallMap"
	area.custom_minimum_size = MAP_SIZE
	parent.add_child(area)
	var g = sp.state.grid
	var fitted: Rect2 = Mini.fit_map(Vector2i(g.w, g.h), Rect2(Vector2(6, 6), MAP_SIZE - Vector2(12, 12)))
	var zoom: Vector2 = fitted.size / Vector2(g.w, g.h)
	var selected: int = Expedition.pending_hall(sp)
	var choices := Expedition.room_options(sp)
	var board := TextureRect.new()
	board.name = "RiftFloorRelief"
	board.texture = ImageTexture.create_from_image(MapArt.plate(g, Vector2i(MAP_SIZE), str(sp.state.biome_id), choices))
	board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.size = MAP_SIZE
	area.add_child(board)
	if g.heart_room >= 0:
		var heart := TextureRect.new()
		heart.name = "RiftCorePin"
		heart.texture = Kit.tex("organ.heart")
		heart.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		heart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
		heart.size = Vector2(26, 26)
		heart.position = (fitted.position + (Vector2(g.room_center(g.heart_room)) + Vector2(0.5, 0.5)) * zoom - heart.size / 2.0).round()
		area.add_child(heart)
	var ids := choices.keys()
	ids.sort()
	var group := ButtonGroup.new()
	var notes := UI.label(_hall_text(sp, selected), 13, Kit.CYAN)
	notes.name = "RiftHallPreview"
	notes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for hall in ids:
		var footprint: Rect2i = g.rooms[hall]
		var buildings := _hall_buildings(sp, hall)
		var button := _pick("", group, hall == selected)
		button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		button.add_theme_stylebox_override("hover", Kit.box(Color(0.10, 0.53, 0.51, 0.25), Kit.CYAN, 3, 3))
		button.add_theme_stylebox_override("pressed", Kit.box(Color(0.43, 0.26, 0.12, 0.48), Kit.GOLD, 3, 3, 2))
		button.name = "RiftHall_%d" % hall
		button.icon = Kit.tex(str(buildings[0]["def"]))
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		button.add_theme_constant_override("icon_max_width", 18)
		var target := (Vector2(footprint.size) * zoom).round()
		button.custom_minimum_size = Vector2.ZERO
		button.size = Vector2(maxf(target.x, 25), maxf(target.y, 23))
		button.position = (fitted.position + (Vector2(footprint.position) + Vector2(footprint.size) * 0.5) * zoom - button.size * 0.5).round()
		var machine: Dictionary = Reg.get_def(str(buildings[0]["def"]))
		button.accessibility_name = _hall_text(sp, hall)
		button.tooltip_text = button.accessibility_name + "\n" + Loc.t(str(machine.get("desc", "")))
		area.add_child(button)
		button.pressed.connect(func():
			notes.text = _hall_text(sp, hall)
			on_select.call(hall))
	var core := _pick(Loc.t("Core only"), group, selected < 0)
	core.name = "RiftHall_core"
	core.tooltip_text = Loc.t("Survivors travel even without a hall.")
	core.pressed.connect(func():
		notes.text = _hall_text(sp, -1)
		on_select.call(-1))
	parent.add_child(core)
	parent.add_child(notes)


static func supplies(parent: Control, s, on_select: Callable) -> void:
	var group := ButtonGroup.new()
	var selected := Expedition.pending_cargo(s)
	for kind in Expedition.CARGO:
		var amount := minf(float(s.resources.get(kind, 0.0)), float(Expedition.CARGO[kind]))
		var title := Loc.t(str(Defs.RESOURCES[kind]["name"]))
		var amount_text := str(floori(amount))
		if amount > 0.0 and amount < 1.0:
			amount_text = "<1"
		var count := Loc.t("Out of stock") if amount <= 0.0 else "+" + amount_text
		var b := _pick(title + "   " + count + "\n" + Loc.t(SUPPLY_USE[kind]), group, kind == selected)
		b.name = "RiftSupply_" + kind.get_slice(".", 1)
		b.custom_minimum_size.y = 49
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		b.disabled = amount <= 0.0 and kind != selected
		b.tooltip_text = Loc.t(str(Defs.RESOURCES[kind]["desc"]))
		var emblem := AtlasTexture.new()
		emblem.atlas = Resources.RESOURCE_ART
		emblem.region = Rect2(Resources.SLOTS.find(kind) * Resources.ICON_SIDE, 0, Resources.ICON_SIDE, Resources.ICON_SIDE)
		b.icon = emblem
		b.add_theme_constant_override("h_separation", 8)
		b.pressed.connect(func(): on_select.call(kind))
		parent.add_child(b)


static func _pick(title: String, group: ButtonGroup, selected: bool) -> Button:
	var b := Kit.small_button(title, 0, 27)
	b.add_theme_stylebox_override("normal", Kit.box(Color("#19212b"), Color("#627984"), 5, 6))
	b.add_theme_stylebox_override("hover", Kit.box(Color("#253b45"), Kit.CYAN, 5, 6))
	b.add_theme_stylebox_override("pressed", Kit.box(Color("#41352a"), Kit.GOLD, 5, 6, 2))
	b.focus_mode = Control.FOCUS_ALL
	b.toggle_mode = true
	b.button_group = group
	b.set_pressed_no_signal(selected)
	return b


static func _hall_buildings(sp, hall: int) -> Array:
	var result := []
	for uid in sp.state.organs:
		if int(uid) != sp.organs.heart_uid() and Expedition.room_of(sp, int(uid)) == hall:
			result.append(sp.state.organs[uid])
	result.sort_custom(func(a, b): return int(a.get("level", 1)) > int(b.get("level", 1)))
	return result


static func _hall_text(sp, hall: int) -> String:
	if hall < 0:
		return Loc.t("Survivors travel even without a hall.")
	var buildings := _hall_buildings(sp, hall)
	var carried := PackedStringArray()
	for i in mini(2, buildings.size()):
		var piece: Dictionary = buildings[i]
		var level := clampi(int(piece.get("level", 1)), 1, TIERS.size() - 1)
		carried.append("%s %s" % [Loc.t(str(Reg.get_def(str(piece["def"]))["name"])), TIERS[level]])
	if buildings.size() > carried.size():
		carried.append(Loc.t("and %d more") % (buildings.size() - carried.size()))
	return " · ".join(carried)
