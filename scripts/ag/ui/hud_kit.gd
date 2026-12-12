extends RefCounted
## Small building blocks for the run HUD (UI pass 29.11.2026): icon buttons with a key badge,
## compact dark panels, the top strip. Palette from docs/ART_BIBLE.md.

const UI = preload("res://scripts/ui/ui_style.gd")

const INK := Color(0.055, 0.06, 0.11, 0.94)
const INK_SOFT := Color("101c28f5")
const EDGE := Color("456274")
const MAGIC := Color("8969d1")
const CYAN := Color("51c8d6")
const GOLD := Color("e7b85f")
const PAPER := Color("ddd5c5")

static func run_waves(cleared: int, total: int, training: bool) -> String:
	var progress := Loc.t("Waves cleared: %d of %d") % [cleared, total]
	return Loc.t("Training run") + " · " + progress if training else progress


static func run_live_time(seconds: float) -> String:
	if seconds <= 0.0:
		return Loc.t("Live play time was not measured.")
	var whole := floori(seconds)
	return Loc.t("Preparation and combat: %d:%02d") % [floori(whole / 60.0), whole % 60]


const ObsidianArt = preload("res://scripts/ag/ui/obsidian_art.gd")

static var _tex := {}
const FACES := [
	"species.skull", "species.bone_crawler", "species.puffcap", "species.devourer",
	"species.crystal_guard", "species.salamander", "species.lantern", "species.reaper",
	"enemy.raider", "enemy.knight", "enemy.zealot", "enemy.sapper",
	"boss.iron_executioner", "boss.plague_mother", "boss.guardian", "boss.void_king",
]


const CHIME_ATLAS := preload("res://art/ag/obsidian/chime.png")
const RAIDERS := preload("res://art/ag/obsidian/chapel_raiders.png")
const FORMS := preload("res://art/ag/obsidian/chapel_forms.png")
const ORDER := preload("res://art/ag/obsidian/chapel_order.png")
const BOSS_SHEET := preload("res://art/ag/obsidian/chapel_bosses.png")
const FIRST_BOSSES := [ObsidianArt.KASSIAN, ObsidianArt.BARE, ObsidianArt.HUNGER, ObsidianArt.MOTHER]
const DEPTHS := [ObsidianArt.KEEPER, ObsidianArt.COLLECTOR, ObsidianArt.COLOSSUS, ObsidianArt.GUARDIAN]
const HEIGHTS := [ObsidianArt.CHORUS, ObsidianArt.DRILL, ObsidianArt.ARCHON, ObsidianArt.VOSS]
const COURT := [ObsidianArt.VOID_KING, ObsidianArt.SENTINEL, ObsidianArt.ARCHIVIST, ObsidianArt.BROOD]
const CHAPEL_BOSSES := FIRST_BOSSES + DEPTHS + HEIGHTS + [ObsidianArt.VOID_KING]
const CHIME_SHEETS := [
	CHIME_ATLAS, RAIDERS, FORMS, ORDER, BOSS_SHEET,
	preload("res://art/ag/obsidian/depths.png"),
	preload("res://art/ag/obsidian/heights.png"),
	preload("res://art/ag/obsidian/court.png"),
]
const CHIME_GROUPS := [
	["species.zero", "species.bone_crawler", "species.blood_tick", "chime.shadow"],
	["enemy.knight", "enemy.sapper"],
	["form.threshold_keeper", "form.broken_vigil", "form.rampart_golem", "form.faultline_golem"],
	["enemy.pilgrim", "enemy.raider", "enemy.burner", "enemy.zealot"],
	FIRST_BOSSES, DEPTHS, HEIGHTS, COURT,
]
const CHIME_ROWS := CHIME_GROUPS[0] + CHIME_GROUPS[1] + CHIME_GROUPS[2] + CHIME_GROUPS[3] + FIRST_BOSSES + DEPTHS + HEIGHTS + COURT


static func chime_tile(row: int, frame := 0) -> Texture2D:
	var key := "chime/%d/%d" % [row, frame]
	if not _tex.has(key):
		var tile := AtlasTexture.new()
		var local_row := row
		for i in CHIME_GROUPS.size():
			if local_row < CHIME_GROUPS[i].size():
				tile.atlas = CHIME_SHEETS[i]
				break
			local_row -= CHIME_GROUPS[i].size()
		tile.region = Rect2(frame * 64, local_row * 64, 64, 64)
		tile.filter_clip = true
		_tex[key] = tile
	return _tex[key]


static func face(id: String) -> Texture2D:
	if id in CHIME_ROWS:
		return chime_tile(CHIME_ROWS.find(id))
	var i := FACES.find(id)
	if i < 0:
		return tex(id)
	var key := "face/" + id
	if not _tex.has(key):
		var tile := AtlasTexture.new()
		tile.atlas = preload("res://art/ag/ui/bell_faces.png")
		var side := tile.atlas.get_width() / 4
		tile.region = Rect2((i % 4) * side + 3, (i / 4) * side + 3, side - 6, side - 6)
		tile.filter_clip = true
		_tex[key] = tile
	return _tex[key]


const CHAPEL := preload("res://art/ag/ui/chapel.png")
const SEALS := ["organ.heart", "organ.incubator", "organ.ore_drill", "organ.guard_post",
	"chapel.flame", "chapel.candles", "chapel.column", "chapel.herbs"]
const SIGILS := preload("res://art/ag/ui/sigils.png")
const HALLS := preload("res://art/ag/ui/halls.png")
const TOWERS := preload("res://art/ag/ui/towers.png")
const RUNE_IDS := [
	"rune.fire", "rune.ice", "rune.lightning", "rune.might", "rune.haste", "rune.ward",
	"rune.mending", "rune.summon", "rune.rebirth", "rune.sacrifice", "rune.accumulation", "rune.spread",
	"rune.resonance", "rune.transmute", "rune.mirror", "rune.abundance", "rune.thrift", "rune.vigil",
]
const HALL_IDS := [
	"organ.stomach", "organ.hunter_nest", "organ.bone_cradle", "organ.sacrifice_altar",
	"organ.parasite_heart", "organ.fungal_womb", "organ.gene_chamber", "organ.soul_well",
	"organ.spore_harvester", "organ.alchemy_furnace", "organ.thorn_wall", "organ.symbiont",
]
const TOWER_IDS := [
	"organ.void_engine", "organ.fusion_chamber", "organ.bone_turret", "organ.nerve_node",
	"organ.sensor", "organ.voss_shard", "organ.mana_crystal", "organ.rune_forge",
	"organ.regen_tissue", "tier.1", "tier.2", "tier.3",
]


static func _slice(sheet: Texture2D, index: int, columns: int, size: int) -> AtlasTexture:
	var tile := AtlasTexture.new()
	tile.atlas = sheet
	tile.region = Rect2((index % columns) * size, floori(float(index) / columns) * size, size, size)
	tile.filter_clip = true
	return tile


static func tex(id: String) -> Texture2D:
	if _tex.has(id):
		return _tex[id]
	if id.begins_with("icon.rune.") and id.substr(5) in RUNE_IDS:
		_tex[id] = _slice(SIGILS, RUNE_IDS.find(id.substr(5)), 6, 32)
	elif id in HALL_IDS:
		_tex[id] = _slice(HALLS, HALL_IDS.find(id), 4, 48)
	elif id in TOWER_IDS:
		_tex[id] = _slice(TOWERS, TOWER_IDS.find(id), 4, 48)
	elif id in SEALS:
		_tex[id] = _slice(CHAPEL, SEALS.find(id), 4, 48)
	if not _tex.has(id):
		if id in ObsidianArt.FORM_ART:
			var portrait := AtlasTexture.new()
			portrait.atlas = load(ObsidianArt.path(id + ".atlas"))
			portrait.region = Rect2(0, 0, 32, 32)
			_tex[id] = portrait
			return portrait
		var p := ObsidianArt.path(id) if id in ObsidianArt.CAST or id in ObsidianArt.MACHINES or id in [ObsidianArt.KASSIAN, ObsidianArt.HUNGER, ObsidianArt.MOTHER, ObsidianArt.KEEPER, ObsidianArt.COLLECTOR, ObsidianArt.COLOSSUS, ObsidianArt.GUARDIAN, ObsidianArt.CHORUS, ObsidianArt.DRILL, ObsidianArt.ARCHON, ObsidianArt.VOSS, ObsidianArt.VOID_KING] else "res://art/ag/%s.png" % id
		_tex[id] = load(p) if ResourceLoader.exists(p) else null
	return _tex[id]


## The same 16 px artwork is used on its equipment card and when it drops.
static func gear_icon(item_id: String) -> Texture2D:
	return tex("ui/icon." + item_id)


const OUTLINE := Color("080f19")
const BRASS := Color("eabf77")
const SLATE := Color("162634")
const VERDIGRIS := Color("79d9c6")
const STEEL := Color("456274")
const PARCHMENT := Color("f5e8d1")
static var _boxes := {}
static var _font: FontFile = null


## A nine-slice carved at native resolution. Only the plain centre stretches.
## A single light source above the plate: pale shoulders, a recessed foot.
static func box(bg: Color, border: Color, radius: int = 6, margin: int = 6, width: int = 1) -> StyleBox:
	if border.a <= 0.0:
		return flat(bg, border, radius, margin, width)
	var key := "%s|%s|%d" % [bg.to_html(), border.to_html(), width]
	var tx: Texture2D = _boxes.get(key)
	if tx == null:
		var img := Image.create(18, 18, false, Image.FORMAT_RGBA8)
		var edge := Color(bg.lerp(Color(border, 1.0), border.a), maxf(bg.a, 0.92))
		for y in 18:
			for x in 18:
				var u := mini(x, 17 - x)
				var v := mini(y, 17 - y)
				var depth := mini(mini(u, v), u + v - 4)
				if depth < 0:
					continue
				var col := bg
				if depth == 0:
					col = OUTLINE
				elif depth == 1:
					col = edge.darkened(0.35) if y > 13 else edge
				elif depth == 2:
					col = edge if width >= 2 else OUTLINE
				elif y == 3:
					col = bg.lerp(edge, 0.28)
				elif y >= 13:
					col = bg.darkened(0.25)
				if u + v == 5 and u > 1 and v > 1:
					col = edge.lightened(0.25)
				img.set_pixel(x, y, col)
		tx = ImageTexture.create_from_image(img)
		_boxes[key] = tx
	var s := StyleBoxTexture.new()
	s.texture = tx
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		s.set_texture_margin(side, 7)
		s.set_content_margin(side, margin if side == SIDE_LEFT or side == SIDE_RIGHT else margin - 1)
	return s


## Focus is an inkless overlay: never paint a solid plate over a selected tab.
static func focus_inlay() -> StyleBoxFlat:
	var frame := flat(Color.TRANSPARENT, VERDIGRIS, 2, 0, 1)
	frame.draw_center = false
	frame.set_expand_margin_all(1)
	return frame


## Design 6.8: an ornate frame for the big windows (rewards, the end, How to play, pause, scenes): the pixel box
## with a thin gold inner line and a gem in each corner.
static func ornate(bg: Color, border: Color, margin: int = 14) -> StyleBox:
	var key := "orn|%s|%s" % [bg.to_html(), border.to_html()]
	var tx: Texture2D = _boxes.get(key)
	if tx == null:
		var img := Image.create(24, 24, false, Image.FORMAT_RGBA8)
		var edge := Color(bg.lerp(Color(border, 1.0), border.a), maxf(bg.a, 0.92))
		for ay in 12:
			for ax in 12:
				var dx := mini(ax, 11 - ax)
				var dy := mini(ay, 11 - ay)
				var ring := mini(dx, dy)
				var col := bg
				if dx == 0 and dy == 0:
					col = Color(0, 0, 0, 0)
				elif ring == 0:
					col = Color(OUTLINE, maxf(bg.a, 0.9))
				elif ring == 1:
					col = edge if ay < 10 else Color(edge.darkened(0.35), edge.a)
				elif ring == 2:
					col = Color(OUTLINE, maxf(bg.a, 0.9) * 0.8)
				elif ring == 3:
					col = Color(bg.lerp(GOLD, 0.45), bg.a)
				var gem := absi(dx - 2) + absi(dy - 2)
				if gem == 0:
					col = Color("fff3c4")
				elif gem == 1:
					col = GOLD
				elif gem == 2 and dx <= 3 and dy <= 3:
					col = Color(OUTLINE, 1.0)
				img.fill_rect(Rect2i(ax * 2, ay * 2, 2, 2), col)
		tx = ImageTexture.create_from_image(img)
		_boxes[key] = tx
	var s := StyleBoxTexture.new()
	s.texture = tx
	s.texture_margin_left = 10
	s.texture_margin_right = 10
	s.texture_margin_top = 10
	s.texture_margin_bottom = 10
	s.content_margin_left = margin
	s.content_margin_right = margin
	s.content_margin_top = margin
	s.content_margin_bottom = margin
	return s


static func ornate_panel(margin: int = 16) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ornate(Color("101c28"), STEEL, margin))
	animate_open(p)
	return p


## Pixel font (Tiny5, OFL; 8 px grid: use sizes 8, 16, 24, 32, 48 so it stays crisp).
static func pixel_font() -> Font:
	if _font == null:
		_font = load("res://fonts/Tiny5.ttf")
		_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		_font.hinting = TextServer.HINTING_NONE
		_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		_font.fallbacks = [ThemeDB.fallback_font]
	return _font


## Puts a control's text in the pixel font at a crisp size (rounded to the 8 px grid).
static func pixel(c: Control, size: int = 16) -> Control:
	c.add_theme_font_override("font", pixel_font())
	c.add_theme_font_size_override("font_size", maxi(8, int(round(size / 8.0)) * 8))
	return c


## Menu buttons in the pixel frame.
static func button(text: String, min_size: Vector2 = Vector2(220, 44), primary: bool = false) -> Button:
	var b := UI.button(text, min_size)
	refine_hud_button(b, primary, 10)
	pixel(b, 24 if min_size.y >= 44 else 16)
	return b


static func primary(text: String, min_size: Vector2 = Vector2(260, 52)) -> Button:
	return button(text, min_size, true)


static func title(text: String, size: int = 32, centered: bool = false) -> VBoxContainer:
	var v := UI.title(text.to_upper() if size >= 40 else text, size, centered)
	pixel(v.get_child(0), size)
	return v


static func big_panel(margin: int = 14) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ornate(Color("101c28"), STEEL, margin))
	return p


static func flat(bg: Color, border: Color, radius: int = 6, margin: int = 6, width: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = margin
	s.content_margin_right = margin
	s.content_margin_top = margin - 1
	s.content_margin_bottom = margin - 1
	return s


static func panel(margin: int = 8) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(INK_SOFT, EDGE, 8, margin))
	animate_open(p)
	return p


## Design 4.7 UI pass: a panel fades in (and rises 6 px) whenever it becomes visible.
static func animate_open(c: CanvasItem) -> void:
	c.visibility_changed.connect(func():
		if not c.visible or not c.is_inside_tree():
			return
		c.modulate.a = 0.0
		var tw := c.create_tween()
		tw.tween_property(c, "modulate:a", 1.0, 0.14))


## A panel header: pixel font in gold over a thin gold rule (one look for every panel).
static func header(text: String, size: int = 16) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	var l := UI.label(text, size, GOLD)
	pixel(l, size)
	v.add_child(l)
	var rule := ColorRect.new()
	rule.color = Color(GOLD, 0.35)
	rule.custom_minimum_size = Vector2(0, 2)
	v.add_child(rule)
	return v


## A square button with a pixel icon, a key letter in the corner and an optional small caption below.
static func icon_button(icon_id: String, key: String, side: int = 46) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(side, side)
	b.focus_mode = Control.FOCUS_NONE
	var t := tex(icon_id)
	if t != null:
		b.icon = t
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		# whole-number scale keeps the pixels crisp
		var native := maxi(t.get_width(), t.get_height())
		var k := maxi(1, int(float(side - 12) / float(native)))
		b.add_theme_constant_override("icon_max_width", native * k * t.get_width() / native)
	b.add_theme_stylebox_override("normal", box(Color(0.09, 0.08, 0.16), EDGE, 6, 6))
	b.add_theme_stylebox_override("hover", box(Color(0.14, 0.11, 0.24), MAGIC, 6, 6))
	b.add_theme_stylebox_override("pressed", box(Color(0.24, 0.16, 0.36), GOLD, 6, 6, 2))
	b.add_theme_stylebox_override("hover_pressed", box(Color(0.26, 0.18, 0.40), GOLD, 6, 6, 2))
	b.add_theme_stylebox_override("disabled", box(Color(0.06, 0.06, 0.10), Color(0.18, 0.16, 0.26), 6, 6))
	b.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.35))
	if key != "":
		var k := UI.label(key, 10, Color(0.85, 0.8, 0.95, 0.85))
		pixel(k, 8)
		k.position = Vector2(4, 1)
		k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(k)
	var sub := UI.label("", 10, PAPER)
	sub.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.06))
	sub.add_theme_constant_override("outline_size", 3)
	sub.size = Vector2(side - 4, 12)
	sub.position = Vector2(2, side - 14)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(sub)
	b.set_meta("sub", sub)
	return b


## One decision per construction card: an original machine sprite, a name and a base price.
static func build_card(icon_id: String, key: String, title: String, price: String) -> Button:
	var b := refine_hud_button(icon_button(icon_id, key, 56))
	b.custom_minimum_size = Vector2(181, 59)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_constant_override("icon_max_width", 30)
	b.focus_mode = Control.FOCUS_ALL
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var name_label := UI.label(title, 12, PAPER)
	name_label.name = "MachineTitle"
	name_label.position = Vector2(43, 4)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.max_lines_visible = 2
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.size = Vector2(132, 31)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(name_label)
	var cost := UI.label(price, 11, HUD_AMBER)
	cost.name = "MachinePrice"
	cost.set_meta("base_price", price)
	cost.position = Vector2(43, 35)
	cost.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cost.size = Vector2(132, 17)
	cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(cost)
	return b


static func build_card_lock(b: Button, locked: bool) -> void:
	var title := b.get_node_or_null("MachineTitle") as Label
	var cost := b.get_node_or_null("MachinePrice") as Label
	if title == null or cost == null:
		b.modulate = Color(0.55, 0.53, 0.60) if locked else Color.WHITE
		return
	title.add_theme_color_override("font_color", Color("9a9297") if locked else PAPER)
	cost.add_theme_color_override("font_color", Color("8c8389") if locked else HUD_AMBER)
	cost.text = Loc.t("Unavailable") if locked else str(cost.get_meta("base_price"))


static func set_sub(b: Button, text: String, color: Color = PAPER) -> void:
	var l: Label = b.get_meta("sub")
	l.text = text
	l.add_theme_color_override("font_color", color)


static func small_button(text: String, w: int = 0, h: int = 26) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, h)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 12)
	return refine_hud_button(b, false, 6)


## A rune stone icon at a whole-number scale.
static func rune_icon(rune_id: String, scale: int = 2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex("icon." + rune_id)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.custom_minimum_size = Vector2(12 * scale, 12 * scale)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Puts a rune stone icon on a button (2x).
static func rune_on_button(b: Button, rune_id: String) -> void:
	var t := tex("icon." + rune_id)
	if t == null:
		return
	b.icon = t
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", 24)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT


static func separator(h: int = 34) -> Control:
	var c := ColorRect.new()
	c.color = Color(EDGE, 0.8)
	c.custom_minimum_size = Vector2(1, h)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c


## Run chrome stays quieter than reward and story frames. Gold means action;
## teal marks interactive, informational elements and selected tools.
const HUD_INK := Color("10181e")
const HUD_EDGE := STEEL
const HUD_TEAL := VERDIGRIS
const HUD_AMBER := BRASS


const COMMAND_FRAME := preload("res://art/ag/ui/command_frame.png")


## The fixed-size pixel corners stay intact on short strips, the dock and both map sizes.
static func hud_frame(margin: int = 7) -> StyleBoxTexture:
	var frame := StyleBoxTexture.new()
	frame.texture = COMMAND_FRAME
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		frame.set_texture_margin(side, 7.0)
		frame.set_content_margin(side, margin if side == SIDE_LEFT or side == SIDE_RIGHT else maxi(margin - 1, 0))
	return frame


static func refine_hud_button(b: Button, primary: bool = false, inset: int = 7) -> Button:
	var base := Color("19453f") if primary else Color("191b2d")
	var rim := BRASS if primary else STEEL
	b.add_theme_stylebox_override("normal", box(base, rim, 6, inset))
	b.add_theme_stylebox_override("hover", box(Color("235852") if primary else Color("193a42"), BRASS if primary else VERDIGRIS, 6, inset))
	b.add_theme_stylebox_override("pressed", box(Color("37291d"), BRASS, 6, inset, 2))
	b.add_theme_stylebox_override("hover_pressed", box(Color("493524"), BRASS.lightened(0.15), 6, inset, 2))
	b.add_theme_stylebox_override("disabled", box(Color("101821"), Color("283743"), 6, inset))
	b.add_theme_stylebox_override("focus", focus_inlay())
	b.add_theme_color_override("font_color", Color("ffe4ab") if primary else PARCHMENT)
	b.add_theme_color_override("font_hover_color", Color("fff3dc") if primary else Color("beffef"))
	b.add_theme_color_override("font_pressed_color", Color("ffe4ab"))
	b.add_theme_color_override("font_hover_pressed_color", Color("fff3dc"))
	b.add_theme_color_override("font_disabled_color", Color("93a2af"))
	return b


## Compact shortcut hint inside an existing action. It never intercepts pointer input.
static func hud_keycap(text: String) -> PanelContainer:
	var cap := PanelContainer.new()
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cap.add_theme_stylebox_override("panel", box(Color("202b31"), HUD_EDGE, 2, 4))
	var label := UI.label(text, 10, Color("a8c1c0"))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.add_child(label)
	return cap


const MENU_MARKS := preload("res://art/ag/ui/command_menu.png")
const MENU_ACTIONS := ["continue", "new", "echoes", "sleep", "archive", "settings", "exit"]


static func command_title(text: String, centered := false) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	var label := UI.label(text, 24, Color("f1e4ce"))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(label)
	var rule := ColorRect.new()
	rule.color = Color("7c634d")
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.custom_minimum_size = Vector2(192, 1)
	col.add_child(rule)
	return col


static func menu_button(text: String, action: String, primary: bool) -> Button:
	var b := refine_hud_button(UI.button(text, Vector2(346, 50 if primary else 42)), primary)
	b.name = "Menu_" + action
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_ALL
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.add_theme_font_size_override("font_size", 19 if primary else 17)
	b.add_theme_constant_override("h_separation", 16)
	b.add_theme_stylebox_override("normal", box(Color("18413e") if primary else Color("171826ed"), BRASS if primary else Color("51465a"), 6, 12, 2 if primary else 1))
	b.add_theme_stylebox_override("hover", box(Color("235854") if primary else Color("292638"), BRASS, 6, 12, 2))
	b.add_theme_stylebox_override("pressed", box(Color("403024"), BRASS, 6, 12, 2))
	b.add_theme_stylebox_override("focus", focus_inlay())
	b.mouse_entered.connect(func(): b.grab_focus())
	b.add_theme_constant_override("icon_max_width", 16)
	b.add_theme_constant_override("outline_size", 2)
	b.add_theme_color_override("font_outline_color", OUTLINE)
	var mark := AtlasTexture.new()
	mark.atlas = MENU_MARKS
	mark.region = Rect2(MENU_ACTIONS.find(action) * 16, 0, 16, 16)
	b.icon = mark
	return b
