extends Control
## Abyssal Genesis main menu and the Sleep between sprouts (ROADMAP stage 11).
## Main: continue / new sprout / the Sleep / Archive / settings / exit.
## The Sleep: summary of the ended sprout, "while you slept" lines, gifts bought with memory.

const Chime = preload("res://scripts/ag/systems/second_chime.gd")
const UI = preload("res://scripts/ui/ui_style.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const ExpeditionLegacy = preload("res://scripts/ag/run/expedition_legacy.gd")
const Story = preload("res://scripts/ag/data/story.gd")
const Narrative = preload("res://scripts/ag/story/narrative_rules.gd")
const ArchiveText = preload("res://scripts/ag/ui/archive_text.gd")
const Kit = preload("res://scripts/ag/ui/hud_kit.gd")
const Catalog = preload("res://scripts/ag/ui/catalog.gd")
const Obsidian = preload("res://scripts/ag/ui/obsidian_art.gd")

const BG := Color("0d1927")
const MAGIC := Kit.VERDIGRIS
const CYAN := Color("51c8d6")
const PAPER := Color("ddd5c5")

var pending_loadout: Array = []
var replacement_open := false
var leaving := false
var picking := false        # Design 5.5: the build screen was passed
var sleep_tab := "gifts"   # Design 4.5: "gifts" or "grimoire"
var campaign
var screen: Control
var t := 0.0
var core_tex: Texture2D
var logo_tex: Texture2D
var title_hall: Texture2D
var tiles := {}   # Design 6.8: the Core's hall behind the main menu (pack tiles when present, our own otherwise)
var hall_seed: Array = []
var motes: Array = []
var sleep_lines: Array = []
var settings_open: Control = null
var shot_path := ""


## Training temporarily owns the save namespace. Restore even when the real profile
## itself is read-only (e.g. playtests). Never consume its ironman checkpoint.
func _start_practice() -> void:
	if leaving or replacement_open or settings_open != null:
		return
	var profile := [Saves.dir, Saves.disabled, Achievements.disabled, Saves.next_biome, Saves.next_echo]
	_go("chapel", "biome.catacombs")
	if leaving:
		Saves.set_meta("practice_profile", profile)
		Saves.dir = "user://chapel-preview/"
		Saves.disabled = true
		Achievements.disabled = true


func _ready() -> void:
	if Saves.has_meta("practice_profile"):
		var profile: Array = Saves.get_meta("practice_profile")
		Saves.remove_meta("practice_profile")
		Saves.dir = profile[0]
		Saves.disabled = profile[1]
		Achievements.disabled = profile[2]
		Saves.next_biome = profile[3]
		Saves.next_echo = profile[4]
		Saves.next_screen = ""
	for a in OS.get_cmdline_user_args():
		if a == "--chapel" and not Saves.has_meta("chapel_demo"):
			Saves.set_meta("chapel_demo", true)
			_start_practice.call_deferred()
		elif a == "--feud-demo" and not Saves.has_meta("feud_demo"):
			Saves.set_meta("feud_demo", true)
			Saves.dir = "user://feud-demo/"
			Saves.disabled = true
			Achievements.disabled = true
			_go.call_deferred("feud", "biome.catacombs")
		elif a.begins_with("--shot="):
			shot_path = a.substr(7)
		elif a == "--sleep":
			Saves.next_screen = "sleep"
			Saves.last_summary = {"won": true, "waves": 7, "total": 7, "kills": 74, "born": 41, "lost": 12, "fusions": 3, "live_seconds": 1440.0, "memory": 11, "opened": ["species.skull"]}
		elif a == "--nosave":
			Saves.disabled = true
			Achievements.disabled = true
		elif a == "--biomes":
			Saves.next_screen = "biomes"
		elif a == "--loadout":   # screenshot: the build screen of a campaign that has opened every machine
			Saves.next_screen = "loadout"
		elif a == "--bestiary":   # screenshot: the Bestiary page of a campaign with some kills
			sleep_tab = "bestiary"
		elif a == "--grimoire":   # screenshot: the Grimoire page of a new campaign
			sleep_tab = "grimoire"
		elif a == "--keys":   # screenshot: the key rebinding panel
			Saves.next_screen = "keys"
		elif a == "--echoes":   # screenshot: Echoes of Genesis of a finished campaign
			Saves.next_screen = "echoes"
		elif a.begins_with("--catalog="):   # screenshot: the Archive tab "machines" / "creatures"
			Saves.next_screen = "catalog"
			archive_tab = a.substr(10)
	campaign = Saves.load_campaign()
	if not Saves.disabled:
		Achievements.check(campaign)
	if Saves.disabled and Saves.next_screen == "sleep":
		campaign.memory = 11
		campaign.sprouts = 1
		campaign.sprouts_rooted = 1
		campaign.sprouts_rooted = 1
		campaign.decisions = {"Z1": "let_speak", "E2": "archive"}
		if sleep_tab == "bestiary":
			campaign.memory = 24
			campaign.rooted = ["biome.catacombs", "biome.roots"]
			campaign.line_kills = {"species.devourer": 52, "species.bone_crawler": 18, "species.blood_tick": 6, "species.skull": 3, "species.lymphatic": 9}
			campaign.bestiary = {"species.devourer": 3, "species.bone_crawler": 1}
		if sleep_tab == "grimoire":
			campaign.flags["gated"] = true
			campaign.unlock("grim.devourer")
			campaign.unlock("species.devourer")
	var p := Obsidian.path("organ.heart")
	if ResourceLoader.exists(p):
		core_tex = load(p)
	if ResourceLoader.exists(Obsidian.path("title-logo")):
		logo_tex = load(Obsidian.path("title-logo"))
	title_hall = preload("res://art/ag/ui/bell_hall.png")
	var hr := RandomNumberGenerator.new()
	hr.seed = 11
	for i in 400:
		hall_seed.append(hr.randi())
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for i in 46:
		motes.append([Vector2(r.randf() * 1280.0, r.randf() * 720.0), r.randf_range(6.0, 22.0), r.randf() * TAU, r.randi() % 3])
	Music.set_suite("ag")
	Sfx.ambience("")
	Music.play("menu")
	if Saves.next_screen == "biomes":
		Saves.next_screen = ""
		if Saves.disabled:
			campaign.rooted = ["biome.catacombs", "biome.roots"]
		_show_biomes()
	elif Saves.next_screen == "loadout":
		Saves.next_screen = ""
		campaign.flags["gated"] = true
		campaign.sprouts = 5
		campaign.sprouts_rooted = 5
		campaign.rooted = ["biome.catacombs", "biome.roots"]
		_show_loadout("biome.catacombs")
	elif Saves.next_screen == "expedition_legacy":
		Saves.next_screen = ""
		_show_expedition_legacy()
	elif Saves.next_screen == "sleep":
		Saves.next_screen = ""
		_show_sleep(Saves.last_summary)
	elif Saves.next_screen == "keys":
		Saves.next_screen = ""
		_show_main()
		_open_settings()
		settings_open._open_keys()
	elif Saves.next_screen == "echoes":
		Saves.next_screen = ""
		campaign.flags["ending"] = "lullaby"
		campaign.endings_seen = ["lullaby", "last_humanity"]
		campaign.canon_ending = "lullaby"
		campaign.echo_depth_max = 3
		campaign.rooted = ["biome.catacombs", "biome.roots", "biome.fungal", "biome.mines", "biome.labs", "biome.core"]
		echo_depth = 4
		_show_echoes()
	elif Saves.next_screen == "catalog":
		Saves.next_screen = ""
		campaign.flags["gated"] = true
		campaign.sprouts = 3
		campaign.sprouts_rooted = 3
		campaign.rooted = ["biome.catacombs", "biome.roots"]
		_show_archive()
	else:
		_show_main()
	if shot_path != "":
		await get_tree().create_timer(0.8).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_path)
		print("SHOT ", shot_path)
		get_tree().quit()


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _tex(id: String) -> Texture2D:
	if tiles.has(id):
		return tiles[id]
	var tx: Texture2D = null
	for base in ["res://art/ag/ext/", "res://art/ag/"]:
		if ResourceLoader.exists(base + id + ".png"):
			tx = load(base + id + ".png")
			break
	tiles[id] = tx
	return tx


func _tile(id: String, r: Rect2, mod := Color.WHITE) -> void:
	var tx := _tex(id)
	if tx != null:
		draw_texture_rect(tx, r, false, mod)


const HS := 48.0   # hall tiles at 3x
const WALL_Y := 2  # the back wall row


## Design 6.8: a slice of the Core's hall, dim and warm: the back wall with torches and banners, slab floor,
## the Core on its rune ring; the menu column sits in the shadow on the left.
func _draw_hall() -> void:
	var cols := ceili(1280.0 / HS)
	var rows := ceili(720.0 / HS)
	var dim := Color(0.62, 0.6, 0.72)
	for y in rows:
		for x in cols:
			var r := Rect2(x * HS, y * HS, HS, HS)
			var h := int(hall_seed[(x * 7 + y * 13) % hall_seed.size()])
			if y < WALL_Y:
				_tile("tile.stone.void", r, dim)
			elif y == WALL_Y:
				_tile("tile.stone.wall_topdec%d" % (h % 4) if h % 5 == 0 else "tile.stone.wall_top%d" % (h % 4), r, dim)
			elif y == WALL_Y + 1:
				_tile("tile.stone.wall_bottom%d" % (h % 4), r, dim)
			elif y == WALL_Y + 2:
				_tile("tile.stone.floor_n%d" % (h % 2), r, dim)
			else:
				var sx := x / 2
				var sy := (y - WALL_Y - 3) / 2
				var off := (sy % 2)
				sx = (x + off) / 2
				var v := int(hall_seed[(sx * 5 + sy * 11) % hall_seed.size()]) % 2
				_tile("tile.stone.floorslab%d_%d%d" % [v, (x + off) % 2, (y - WALL_Y) % 2], r, dim)
	# torches and banners on the back wall
	var fr := int(t * 8.0) % 6
	for i in 5:
		var tx := 192.0 + i * 216.0
		var ty := WALL_Y * HS + 10.0
		if i % 2 == 1:
			_tile("deco.banner_b" if i == 1 else "deco.banner_r", Rect2(tx - 24, WALL_Y * HS + 24, 48, 48), dim)
			continue
		var tt := _tex("deco.torch%d" % ((fr + i) % 6))
		if tt != null:
			draw_texture_rect(tt, Rect2(tx - 24, ty, 48, 84), false)
		var fl := 0.8 + 0.2 * sin(t * 9.0 + i * 1.7) * sin(t * 5.3 + i)
		for k in 4:
			draw_circle(Vector2(tx, ty + 18), (110.0 - k * 24.0) * fl, Color(1.0, 0.62, 0.25, 0.025 + k * 0.012))
	# shadow over the menu column and the edges
	for i in 32:
		var k := float(i) / 32.0
		draw_rect(Rect2(i * 20.0, 0, 20, 720), Color(0.03, 0.03, 0.07, 0.62 * (1.0 - k) * (1.0 - k)))
	for i in 10:
		var a := 0.07 * (10 - i) / 10.0
		draw_rect(Rect2(0, 720 - (i + 1) * 14.0, 1280, 14), Color(0.02, 0.02, 0.05, a * 4.0))
		draw_rect(Rect2(0, i * 10.0, 1280, 10), Color(0.02, 0.02, 0.05, a * 3.0))


func _draw_title_hall() -> void:
	draw_texture_rect(title_hall, Rect2(0, 0, 1280, 720), false)
	var halo_texture := preload("res://art/ag/atmosphere/glow.png")
	var breath := 0.5 + 0.5 * sin(t * 1.8)
	draw_texture_rect(halo_texture, Rect2(790, 184, 332, 332), false, Color(Kit.VERDIGRIS, breath * 0.16))
	for i in 3:
		var ripple := fmod(t * 0.35 + i / 3.0, 1.0)
		var width := 10.0 + ripple * 53.0
		draw_set_transform(Vector2(955, 603), 0, Vector2(1.0, 0.12))
		draw_arc(Vector2.ZERO, width, 0, TAU, 28, Color(Kit.VERDIGRIS, 0.6 * (1 - ripple)), 7.0)
		draw_set_transform(Vector2.ZERO)
	for fire in [Vector2(545, 382), Vector2(568, 545), Vector2(610, 593), Vector2(1145, 650)]:
		var intensity := 0.18 + 0.06 * sin(t * 5.3 + fire.x) + 0.04 * cos(t * 9.0)
		draw_texture_rect(halo_texture, Rect2(fire - Vector2.ONE * 43, Vector2.ONE * 86), false, Color("ffac53", intensity))
	# Sparse, slow-moving motes above the altar; nothing competes with the menu.
	for i in 12:
		var cycle := fposmod(t * (0.13 + 0.006 * i) + i * 0.39, 1.0)
		var xx := 928.0 + sin(float(i) * 2.4 + t * 0.42) * (28.0 + i * 6.0)
		var yy := 460.0 - 306.0 * cycle
		var strength := sin(cycle * PI) * (0.26 if i % 3 == 0 else 0.54)
		var pos := (Vector2(xx, yy) / 2.0).floor() * 2.0
		draw_rect(Rect2(pos, Vector2(2, 2)), Color(Color("b7faed"), strength))
	for i in 4:
		var pos: Vector2 = [Vector2(927, 436), Vector2(1028, 448), Vector2(1096, 432), Vector2(994, 422)][i]
		var glow := maxf(0.0, sin(t * 1.5 + float(i) * 0.75))
		draw_rect(Rect2(pos, Vector2(4, 2)), Color(Color("b7fff1"), 0.65 * glow))


func _draw() -> void:
	if on_main and title_hall != null:
		_draw_title_hall()
		return
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	if on_main:
		_draw_hall()
	for i in 12:
		var k := float(i) / 12.0
		draw_rect(Rect2(0, 720.0 * k, 1280, 60), Color(MAGIC, 0.018 * (1.0 - k)))
	for m in motes:
		var pos: Vector2 = m[0] + Vector2(sin(t * 0.3 + float(m[2])) * 14.0, -fmod(t * float(m[1]), 760.0))
		pos.y = fposmod(pos.y, 760.0) - 20.0
		var col: Color = [MAGIC, CYAN, Color("e7b85f")][int(m[3])]
		var a := 0.35 + 0.35 * sin(t * 2.0 + float(m[2]))
		draw_rect(Rect2(pos.floor(), Vector2(2, 2)), Color(col, a))
	if hide_core:
		return
	var c := Vector2(930, 400)
	# rune ring on the floor
	var ring := Vector2(c.x, c.y + 96)
	for i in (36 if on_main else 0):
		var ang := TAU * float(i) / 36.0 + t * 0.15
		var q := ring + Vector2(cos(ang) * 170.0, sin(ang) * 46.0)
		var lit := 0.5 + 0.5 * sin(t * 2.0 + float(i) * 0.7)
		draw_rect(Rect2(q.floor() - Vector2(3, 3), Vector2(6, 6)), Color(Color("e7b85f"), 0.25 + 0.45 * lit))
	for i in 5:
		draw_circle(c, 150.0 - i * 24.0 + sin(t * 1.4) * 4.0, Color(MAGIC, 0.035 + i * 0.012))
	if core_tex != null:
		var sz := core_tex.get_size() * 7.0
		draw_texture_rect(core_tex, Rect2((c - sz * 0.5 + Vector2(0, sin(t * 1.4) * 4.0)).floor(), sz), false)
	# a slow pulse of light rising off the crystal
	var pulse := fmod(t * 0.5, 1.0)
	draw_arc(c + Vector2(0, -20), 40.0 + pulse * 200.0, 0.0, TAU, 48, Color(Color("c9a8ff"), 0.35 * (1.0 - pulse)), 3.0)


var hide_core := false
var on_main := false   # the Core's hall is drawn only behind the main menu


func _clear() -> void:
	replacement_open = false
	hide_core = false
	on_main = false
	if screen != null:
		screen.hide()
		screen.queue_free()
	screen = Control.new()
	screen.size = Vector2(1280, 720)
	add_child(screen)


func _show_main() -> void:
	picking = false
	pending_loadout.clear()
	_clear()
	on_main = true
	var v := VBoxContainer.new()
	v.name = "CommandColumn"
	v.position = Vector2(64, 74)
	v.custom_minimum_size.x = 440
	v.add_theme_constant_override("separation", 9)
	screen.add_child(v)
	if logo_tex != null:
		var lg := TextureRect.new()
		lg.texture = logo_tex
		lg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		lg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lg.custom_minimum_size = logo_tex.get_size() * 3.0
		lg.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		v.add_child(lg)
	else:
		v.add_child(Kit.title("Abyssal Genesis", 46))
	var theme_line := UI.label(Loc.t("BELL OF THE DEEP"), 16, Kit.BRASS)
	theme_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(theme_line)
	if not campaign.last_fallen.is_empty() and not Saves.has_sprout():
		var memory := Loc.t("Second Chime") + " · " + Loc.t(campaign.last_fallen.name)
		if int(campaign.last_fallen.get("rank", 0)) > 0:
			memory = Loc.t("Blood feud") + " · " + Loc.t(campaign.last_fallen.name) + " × " + Loc.t(Chime.wolf(campaign.last_fallen))
		v.add_child(UI.label(memory, 17, Kit.VERDIGRIS))
	else:
		var hint := UI.label(Loc.t("Double a rune. Choose who joins the boss."), 16, Kit.PARCHMENT)
		hint.name = "ActionHint"
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(hint)
	v.add_child(_gap(8))
	if Saves.has_sprout():
		var cb := _title_button(Loc.t("Continue the sprout"), "continue", true)
		cb.pressed.connect(_start.bind("continue"))
		v.add_child(cb)
		cb.grab_focus()
	var nb := _title_button(Loc.t("Grow a new sprout"), "new", not Saves.has_sprout())
	nb.pressed.connect(_start.bind("new"))
	v.add_child(nb)
	if not Saves.has_sprout():
		nb.grab_focus()
	if not Saves.has_sprout() and not OS.has_feature("ag_demo"):
		var expedition := _title_button(Loc.t("Wandering Core · three-act expedition"), "new", false)
		expedition.name = "Expedition"
		expedition.icon = Kit.tex("organ.heart")
		expedition.add_theme_constant_override("icon_max_width", 22)
		expedition.pressed.connect(_show_expedition_legacy)
		v.add_child(expedition)
	if Saves.has_sprout():
		var detail := Saves.resume_caption()
		v.add_child(UI.label(detail, 15, Kit.VERDIGRIS))
	if campaign.flags.has("ending"):   # Echoes of Genesis opens after any ending
		var eb := _title_button(Loc.t("Echoes of Genesis"), "echoes", false)
		eb.pressed.connect(_show_echoes)
		v.add_child(eb)
	v.add_child(_gap(10))
	var shelf := _title_shelf(v)
	var sb := _title_button(Loc.t("The Sleep · memory %d") % campaign.memory, "sleep", false, true)
	sb.pressed.connect(_show_sleep.bind({}))
	shelf.add_child(sb)
	var ab := _title_button(Loc.t("Memory Archive"), "archive", false, true)
	ab.pressed.connect(_show_archive)
	shelf.add_child(ab)
	var stb := _title_button(Loc.t("Settings"), "settings", false, true)
	stb.pressed.connect(_open_settings)
	shelf.add_child(stb)
	var qb := _title_button(Loc.t("Exit"), "exit", false, true)
	qb.pressed.connect(func(): get_tree().quit())
	shelf.add_child(qb)
	_practice_card()
	if Saves.last_notice != "":
		v.add_child(UI.label(Loc.t(Saves.last_notice), 13, Color(1.0, 0.7, 0.5)))
	if Saves.expedition_notice != "":
		var notice := UI.label(Saves.expedition_notice, 13, Kit.CYAN)
		notice.custom_minimum_size.x = 390
		notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(notice)
	var credit := " · " + Loc.t("Dungeon art: pixel_poem") if ResourceLoader.exists("res://art/ag/ext/tile.stone.wall_top0.png") else ""
	var ver := UI.label(Loc.t("Arrows · select     Enter · confirm     Esc · back") + credit, 14, UI.MUTED)
	ver.position = Vector2(64, 666)
	screen.add_child(ver)


func _practice_card() -> void:
	var panel := PanelContainer.new()
	panel.name = "PracticeCard"
	panel.position = Vector2(706, 612)
	panel.custom_minimum_size = Vector2(524, 84)
	panel.add_theme_stylebox_override("panel", Kit.hud_frame(10))
	screen.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	for actor in ["species.zero", "enemy.knight"]:
		var art := TextureRect.new()
		art.texture = Kit.face(actor)
		art.custom_minimum_size = Vector2(56, 56)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		row.add_child(art)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(copy)
	copy.add_child(UI.label(Loc.t("Chapel duel"), 18, Kit.BRASS))
	copy.add_child(UI.label(Loc.t("Practice · no saves"), 14, Kit.PARCHMENT))
	var start := Kit.refine_hud_button(Kit.small_button(Loc.t("Practice"), 134, 44), true)
	start.name = "PracticeDuel"
	start.focus_mode = Control.FOCUS_ALL
	start.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	start.add_theme_font_size_override("font_size", 16)
	start.pressed.connect(_start_practice)
	row.add_child(start)


## Keep entry actions full width, with non-run actions in a compact shelf below.
func _title_button(text: String, key: String, primary: bool, utility := false) -> Button:
	var b := Kit.menu_button(text, key, primary)
	b.custom_minimum_size.x = 214 if utility else 440
	if utility:
		b.custom_minimum_size.y = 40
		b.add_theme_font_size_override("font_size", 16)
	var hint := screen.find_child("ActionHint", true, false) as Label
	if hint != null:
		b.focus_entered.connect(func():
			var guides := {"new": "Double a rune. Choose who joins the boss.", "continue": "Resume your last defence.",
				"archive": "Study enemies, runes and discoveries.", "settings": "Adjust controls, sound and display.",
				"sleep": "Spend memory on permanent upgrades.", "exit": "Close the game.", "echoes": "Revisit a conquered dungeon."}
			hint.text = Loc.t("Carry one hall through three acts." if b.name == "Expedition" else guides[key]))
	return b


func _title_shelf(parent: VBoxContainer) -> GridContainer:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	var title := UI.label(Loc.t("Between runs").to_upper(), 14, Kit.HUD_TEAL)
	header.add_child(title)
	var rule := ColorRect.new()
	rule.color = Color(Kit.STEEL, 0.75)
	rule.custom_minimum_size.y = 1
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(rule)
	parent.add_child(header)
	var shelf := GridContainer.new()
	shelf.name = "CommandShelf"
	shelf.columns = 2
	shelf.add_theme_constant_override("h_separation", 12)
	shelf.add_theme_constant_override("v_separation", 6)
	parent.add_child(shelf)
	return shelf


func _show_expedition_legacy() -> void:
	_clear()
	hide_core = true
	var unlocked := Saves.expedition_inheritances()
	var panel := VBoxContainer.new()
	panel.position = Vector2(108, 72)
	panel.custom_minimum_size.x = 1030
	panel.add_theme_constant_override("separation", 13)
	screen.add_child(panel)
	panel.add_child(Kit.title(Loc.t("Expedition inheritances"), 34))
	panel.add_child(UI.label(Loc.t("Take one kit. Deeds unlock more options, not stronger stats."), 16, Kit.CYAN))
	if Saves.expedition_notice != "":
		panel.add_child(UI.label(Saves.expedition_notice, 14, Kit.GOLD))
		Saves.expedition_notice = ""
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	panel.add_child(grid)
	for id in ExpeditionLegacy.PACKS:
		var info: Dictionary = ExpeditionLegacy.PACKS[id]
		var available: bool = id == "standard" or unlocked.has(id)
		var card := Kit.panel(10)
		card.custom_minimum_size = Vector2(503, 146)
		var body := VBoxContainer.new()
		body.add_theme_constant_override("separation", 5)
		card.add_child(body)
		var header := HBoxContainer.new()
		header.add_theme_constant_override("separation", 7)
		var art := TextureRect.new()
		art.texture = Kit.tex(str(info["texture"]))
		art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.custom_minimum_size = Vector2(28, 28)
		header.add_child(art)
		header.add_child(UI.label(Loc.t(str(info["name"])), 18, Kit.GOLD if available else UI.MUTED))
		body.add_child(header)
		var detail := UI.label(Loc.t(str(info["detail"])), 14, PAPER)
		detail.custom_minimum_size = Vector2(465, 42)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(detail)
		if not available:
			var goal := UI.label(Loc.t(str(info["goal"])), 14, Kit.CYAN)
			goal.custom_minimum_size.x = 465
			goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			body.add_child(goal)
		else:
			var choice := Kit.small_button(Loc.t("Take this kit and begin"), 240, 32)
			choice.name = "ExpeditionPack_" + str(id)
			choice.pressed.connect(_begin_expedition.bind(str(id)))
			body.add_child(choice)
		grid.add_child(card)
	var back := Kit.small_button(Loc.t("Back"), 200, 36)
	back.pressed.connect(_show_main)
	panel.add_child(back)


func _begin_expedition(pack: String) -> void:
	if Saves.has_sprout():
		_show_main()
		return
	Saves.next_expedition_pack = ExpeditionLegacy.valid_pack(pack, Saves.expedition_inheritances())
	_go("expedition", "biome.catacombs")


func _gap(h: float) -> Control:
	var g := Control.new()
	g.custom_minimum_size = Vector2(0, h)
	return g


## Biomes the next sprout may grow into: the first one, and any whose "requires" biome has taken root.
func unlocked_biomes() -> Array:
	var out: Array = []
	for id in Defs.BIOMES:
		if OS.has_feature("ag_demo") and not DEMO_BIOMES.has(str(id)):
			continue   # stage 14: the demo build plays the first three biomes
		var need := str(Defs.BIOMES[id].get("requires", ""))
		var ok := need == ""
		for n in need.split("|", false):   # "a|b": either biome rooted opens it
			ok = ok or campaign.rooted.has(n)
		if ok:
			out.append(str(id))
	return out


func _start(mode: String) -> void:
	if mode == "new" and unlocked_biomes().size() > 1:
		_show_biomes()
		return
	_go(mode, "biome.catacombs")


func _go(mode: String, biome: String, echo := 0) -> void:
	if leaving or replacement_open:
		return
	if mode == "new" and echo == 0 and not picking and campaign.loadout_choices().size() > campaign.loadout_slots():
		_show_loadout(biome)   # Design 5.5: choose the machines first
		return
	if mode == "new" and Saves.has_sprout():
		_show_replace_run(biome, echo)
		return
	_enter_run(mode, biome, false, echo)


## Until the explicit replacement button is pressed, this screen never writes or
## deletes a checkpoint. Return goes back to the menu with Continue still available.
func _show_replace_run(biome: String, echo: int) -> void:
	_clear()
	replacement_open = true
	on_main = true
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(center)
	var panel := Kit.big_panel(24)
	panel.name = "ReplaceRunConfirmation"
	panel.custom_minimum_size.x = 560
	center.add_child(panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	panel.add_child(body)
	body.add_child(Kit.title(Loc.t("Replace the saved run?"), 32))
	var explanation := UI.label(Loc.t("Starting a new run will erase your current checkpoint. Your permanent unlocks will stay."), 16, PAPER)
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(explanation)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	body.add_child(actions)
	var keep := Kit.primary(Loc.t("Keep saved run"), Vector2(230, 44))
	keep.name = "ReplaceRunKeep"
	keep.pressed.connect(_show_main)
	actions.add_child(keep)
	var replace := Kit.button(Loc.t("Erase and start new"), Vector2(250, 44))
	replace.name = "ReplaceRunErase"
	replace.pressed.connect(func():
		if replacement_open:
			_enter_run("new", biome, true, echo))
	actions.add_child(replace)
	for choice in [keep, replace]:
		choice.focus_mode = Control.FOCUS_ALL
		choice.add_theme_stylebox_override("focus", Kit.flat(Color.TRANSPARENT, Kit.GOLD, 2, 0, 1))
	keep.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if (replacement_open or not on_main) and not leaving and settings_open == null and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_show_main()


func _enter_run(mode: String, biome: String, replace_saved: bool, echo: int) -> void:
	if leaving:
		return
	leaving = true
	# Scene creation is deferred. Do not lose the old file if loading the scene fails.
	if get_tree().change_scene_to_file("res://scenes/ag/run.tscn") != OK:
		leaving = false
		return
	Saves.next_biome = biome
	Saves.next_run = mode
	Saves.next_echo = echo
	if picking and echo == 0:
		campaign.loadout = pending_loadout.duplicate()
		Saves.save_campaign(campaign)
	if replace_saved:
		Saves.discard_sprout()


## Design 5.5: which machines this sprout takes. The base kit always comes; of the rest only `slots`.
func _show_loadout(biome: String) -> void:
	_clear()
	hide_core = true
	var chosen: Array = campaign.active_loadout()
	var v := VBoxContainer.new()
	v.position = Vector2(76, 28)
	v.add_theme_constant_override("separation", 10)
	screen.add_child(v)
	v.add_child(Kit.title(Loc.t("What will the sprout take with it?"), 32))
	var base_names: Array = []
	for id in Defs.LOADOUT["base"]:
		base_names.append(Loc.t(str(Defs.ORGANS[id]["name"])))
	var head := UI.label(Loc.t("Always at hand: %s. Choose %d more machines; the rest may turn up as blueprints among the rewards.") % [", ".join(base_names), campaign.loadout_slots()], 14, PAPER)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.custom_minimum_size = Vector2(1120, 0)
	v.add_child(head)
	if biome == "biome.roots":
		var clue := UI.label(Loc.t("Root Passages: corridors can shift at dawn. Keep defenders mobile or protect a key cell with a rune channel."), 14, CYAN)
		clue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		clue.custom_minimum_size = Vector2(1120, 0)
		v.add_child(clue)
	var count_l := UI.label("", 16, UI.GOLD)
	v.add_child(count_l)
	var grid := GridContainer.new()
	grid.columns = 5   # Design 5.12: 21 machines in the pool, five to a row
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)
	var cards := {}
	var refresh := func():
		count_l.text = Loc.t("Chosen: %d of %d") % [chosen.size(), campaign.loadout_slots()]
		for cid in cards:
			var on: bool = chosen.has(cid)
			(cards[cid] as PanelContainer).add_theme_stylebox_override("panel", Kit.box(Kit.SLATE if on else Kit.HUD_INK, Color(Kit.GOLD, 0.9) if on else Kit.STEEL, 0, 10))
			(cards[cid] as PanelContainer).modulate = Color.WHITE if on else Color(0.78, 0.76, 0.84)
	for id in campaign.loadout_choices():
		var d: Dictionary = Defs.ORGANS[id]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(218, 84)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(row)
		var ic := TextureRect.new()
		ic.texture = Kit.tex(id)
		ic.custom_minimum_size = Vector2(40, 28) if (d["footprint"] as Array).size() > 1 else Vector2(32, 32)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(ic)
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", 2)
		row.add_child(col)
		var nl := UI.label(Loc.t(str(d["name"])), 13, UI.GOLD)
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(nl)
		var dl := UI.label(Loc.t(str(d["desc"])), 11, PAPER)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.custom_minimum_size = Vector2(150, 0)
		dl.max_lines_visible = 3   # the full text is in the card's tooltip
		dl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		card.tooltip_text = Loc.t(str(d["name"])) + "\n" + Loc.t(str(d["desc"]))
		dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(dl)
		var cid: String = id
		card.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				if chosen.has(cid):
					chosen.erase(cid)
				elif chosen.size() < campaign.loadout_slots():
					chosen.append(cid)
				refresh.call())
		cards[id] = card
		grid.add_child(card)
	refresh.call()
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 12)
	v.add_child(row2)
	var back := Kit.button(Loc.t("Back"), Vector2(200, 44))
	back.pressed.connect(_show_main)
	row2.add_child(back)
	var go := Kit.primary(Loc.t("Descend"), Vector2(260, 44))
	go.pressed.connect(func():
		pending_loadout = chosen.duplicate()
		picking = true
		_go("new", biome))
	row2.add_child(go)


## Where to grow: every biome as a card with its boss; locked ones say what opens them.
func _show_biomes() -> void:
	_clear()
	hide_core = true
	var v := VBoxContainer.new()
	v.position = Vector2(76, 28)
	v.add_theme_constant_override("separation", 10)
	screen.add_child(v)
	v.add_child(Kit.title(Loc.t("Where will the sprout grow?"), 32))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 10)
	v.add_child(grid)
	var open := unlocked_biomes()
	# by act, keeping the order of the data within an act
	var order: Array = []
	for a in range(1, 6):
		for bid0 in Defs.BIOMES:
			if int(Defs.BIOMES[bid0]["act"]) == a:
				order.append(bid0)
	for id in order:
		var b: Dictionary = Defs.BIOMES[id]
		var unlocked: bool = open.has(id)
		var rooted: bool = campaign.rooted.has(id)
		var card := PanelContainer.new()
		var rim := Color(Kit.GOLD, 0.5) if unlocked and not rooted else (Color(0.42, 0.36, 0.52) if unlocked else Color(0.22, 0.2, 0.28))
		card.add_theme_stylebox_override("panel", Kit.box(Kit.HUD_INK, rim, 0, 12))
		card.custom_minimum_size = Vector2(271, 0)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)
		# the boss of the biome, as its face
		var boss_id := str(b.get("boss_id", ""))
		var face := TextureRect.new()
		var ft := Kit.face(boss_id)
		face.texture = ft
		face.custom_minimum_size = Vector2(48, 48)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		face.modulate = Color.WHITE if unlocked else Color(0.15, 0.13, 0.2)
		row.add_child(face)
		var col := VBoxContainer.new()
		col.custom_minimum_size = Vector2(190, 0)
		col.add_theme_constant_override("separation", 4)
		row.add_child(col)
		var name_l := UI.label(Loc.t(str(b["name"])), 17, UI.GOLD if unlocked else UI.MUTED)
		col.add_child(name_l)
		var status := Loc.t("taken root") if rooted else (Loc.t("new") if unlocked else Loc.t("locked"))
		col.add_child(UI.label(Loc.t("Act %d") % int(b["act"]) + "  ·  " + status, 12, UI.MUTED))
		var need_names: Array = []
		for n in str(b.get("requires", "")).split("|", false):
			need_names.append(Loc.t(str(Defs.BIOMES[n]["name"])))
		var lock_text := Loc.t("Opens when the sprout takes root in: %s") % (" " + Loc.t("or") + " ").join(need_names)
		if OS.has_feature("ag_demo") and not DEMO_BIOMES.has(str(id)):
			lock_text = Loc.t("In the full game.")
		var d := UI.label(Loc.t(str(b["desc"])) if unlocked else lock_text, 12, PAPER if unlocked else UI.MUTED)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(190, 0)
		col.add_child(d)
		if unlocked:
			var boss: Dictionary = Defs.BOSSES.get(boss_id, {})
			if not boss.is_empty():
				col.add_child(UI.label(Loc.t("Boss: %s") % Loc.t(str(boss["name"])), 12, Color(1.0, 0.7, 0.55)))
			var go := Kit.primary(Loc.t("Grow here"), Vector2(190, 32))
			var bid: String = id
			go.pressed.connect(func(): _go("new", bid))
			col.add_child(go)
		grid.add_child(card)
	var back := Kit.button(Loc.t("Back"), Vector2(200, 40))
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(_show_main)
	v.add_child(back)


func _open_settings() -> void:
	if settings_open != null:
		return
	settings_open = load("res://scripts/ui/settings_panel.gd").new()
	add_child(settings_open)
	settings_open.closed.connect(func():
		var changed: bool = settings_open.language_changed
		settings_open.queue_free()
		settings_open = null
		if changed:
			_show_main()
		var back := screen.find_child("Menu_settings", true, false) as Button
		if back != null:
			back.grab_focus())


var archive_tab := "story"   # Design 5.14: "story" | "machines" | "creatures"


func _show_archive() -> void:
	_clear()
	var p := PanelContainer.new()
	p.name = "CommandArchive"
	p.add_theme_stylebox_override("panel", Kit.hud_frame(14))
	p.position = Vector2(60, 40)
	p.custom_minimum_size = Vector2(1160, 640)
	screen.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	v.add_child(Kit.command_title(Loc.t("Memory Archive")))
	v.add_child(top)
	for tab in [["story", "Story"], ["machines", "Machines"], ["creatures", "Creatures"], ["achievements", "Achievements"]]:
		var current_tab := archive_tab == str(tab[0])
		var tb := Kit.refine_hud_button(UI.button(Loc.t(str(tab[1])), Vector2(150, 32)), current_tab)
		tb.toggle_mode = true
		tb.set_pressed_no_signal(current_tab)
		var tid := str(tab[0])
		tb.pressed.connect(func():
			archive_tab = tid
			_show_archive())
		top.add_child(tb)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	if archive_tab == "achievements":
		var ag := GridContainer.new()
		ag.columns = 3
		ag.add_theme_constant_override("h_separation", 8)
		ag.add_theme_constant_override("v_separation", 8)
		scroll.add_child(ag)
		for id in Achievements.LIST:
			var on: bool = Achievements.has(str(id))
			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", Kit.box(Kit.SLATE if on else Kit.HUD_INK, Color(Kit.GOLD, 0.8) if on else Kit.STEEL, 0, 8))
			card.custom_minimum_size = Vector2(366, 64)
			var col := VBoxContainer.new()
			card.add_child(col)
			col.add_child(UI.label(("★ " if on else "☆ ") + Loc.t(str(Achievements.LIST[id]["name"])), 14, UI.GOLD if on else UI.MUTED))
			var dl := UI.label(Loc.t(str(Achievements.LIST[id]["desc"])), 12, PAPER if on else UI.MUTED)
			dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			dl.custom_minimum_size = Vector2(340, 0)
			col.add_child(dl)
			ag.add_child(card)
	elif archive_tab == "story":
		var l := UI.label(ArchiveText.build(campaign), 15, PAPER)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(1080, 0)
		scroll.add_child(l)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		scroll.add_child(grid)
		for card in (Catalog.machines(campaign, 366) if archive_tab == "machines" else Catalog.creatures(campaign, 366)):
			grid.add_child(card)
	var back := Kit.refine_hud_button(UI.button(Loc.t("Back"), Vector2(156, 36)))
	back.pressed.connect(_show_main)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(back)


var echo_depth := 1
var echo_biome := ""


## Echoes of Genesis (Narrative Bible 19.2): depth, its distortions, any rooted biome, and the Book of Outcomes.
func _show_echoes() -> void:
	_clear()
	hide_core = true
	var top_depth: int = mini(int(campaign.echo_depth_max) + 1, (Defs.ECHO["distortions"] as Array).size())
	echo_depth = clampi(echo_depth, 1, top_depth)
	if echo_biome == "" or not campaign.rooted.has(echo_biome):
		echo_biome = str(campaign.rooted[0]) if not campaign.rooted.is_empty() else "biome.catacombs"
	var v := VBoxContainer.new()
	v.position = Vector2(76, 28)
	v.add_theme_constant_override("separation", 10)
	screen.add_child(v)
	v.add_child(Kit.title(Loc.t("Echoes of Genesis"), 32))
	var intro := UI.label(Loc.t("After the end the Root dreams. Each echo relives a memory with distortions. Take root at a depth to open the next one; deeper echoes give more memory."), 14, PAPER)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.custom_minimum_size = Vector2(1120, 0)
	v.add_child(intro)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 30)
	v.add_child(cols)
	# depth and its distortions
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	left.custom_minimum_size = Vector2(520, 0)
	cols.add_child(left)
	left.add_child(Kit.header(Loc.t("Depth")))
	var drow := HBoxContainer.new()
	drow.add_theme_constant_override("separation", 4)
	left.add_child(drow)
	for i in range(1, (Defs.ECHO["distortions"] as Array).size() + 1):
		var db := Kit.small_button(ROMAN_DEPTH[i - 1], 44, 32)
		db.disabled = i > top_depth
		if i == echo_depth:
			_mark_chosen(db)
		var di := i
		db.pressed.connect(func():
			echo_depth = di
			_show_echoes())
		drow.add_child(db)
	for i in echo_depth:
		var dd: Dictionary = Defs.ECHO["distortions"][i]
		var dl := UI.label("%s · %s — %s" % [ROMAN_DEPTH[i], Loc.t(str(dd["name"])), Loc.t(str(dd["desc"]))], 13, Color(1.0, 0.78, 0.6) if i == echo_depth - 1 else PAPER)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.custom_minimum_size = Vector2(520, 0)
		left.add_child(dl)
	left.add_child(UI.label(Loc.t("Taking root here: +%d memory.") % (int(Defs.ECHO["memory_per_depth"]) * echo_depth), 13, CYAN))
	# biome and the Book of Outcomes
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	cols.add_child(right)
	right.add_child(Kit.header(Loc.t("Which memory")))
	var bgrid := GridContainer.new()
	bgrid.columns = 2
	bgrid.add_theme_constant_override("h_separation", 6)
	bgrid.add_theme_constant_override("v_separation", 6)
	right.add_child(bgrid)
	for bid in Defs.BIOMES:
		if not campaign.rooted.has(str(bid)):
			continue
		var bb := Kit.small_button(Loc.t(str(Defs.BIOMES[bid]["name"])), 250, 30)
		if str(bid) == echo_biome:
			_mark_chosen(bb)
		var b_id := str(bid)
		bb.pressed.connect(func():
			echo_biome = b_id
			_show_echoes())
		bgrid.add_child(bb)
	right.add_child(_gap(8))
	right.add_child(Kit.header(Loc.t("The Book of Outcomes")))
	var fin: Dictionary = {}
	for sc_id in Story.SCENES:
		if str(Story.SCENES[sc_id].get("decision", "")) == "END":
			for ch in Story.SCENES[sc_id]["choices"]:
				fin[str(ch["option"])] = str(ch["label"])
	for opt in fin:
		var seen: bool = campaign.endings_seen.has(opt)
		var mark := "★ " if opt == campaign.canon_ending else ("✓ " if seen else "· ")
		right.add_child(UI.label(mark + (Loc.t(fin[opt]) if seen else "? ? ?"), 13, UI.GOLD if seen else UI.MUTED))
	right.add_child(UI.label(Loc.t("★ the canon of this campaign. An echo of the Primordial Core lets you choose at the Heart again."), 11, UI.MUTED))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	var back := Kit.button(Loc.t("Back"), Vector2(200, 44))
	back.pressed.connect(func():
		hide_core = false
		_show_main())
	row.add_child(back)
	var go := Kit.primary(Loc.t("Descend into the echo"), Vector2(300, 48))
	go.pressed.connect(func(): _go("new", echo_biome, echo_depth))
	row.add_child(go)


func _mark_chosen(b: Button) -> void:
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, Kit.box(Color(0.16, 0.12, 0.08, 0.98), Color(Kit.GOLD, 0.95), 0, 4))
	b.add_theme_color_override("font_color", UI.GOLD)
	b.add_theme_color_override("font_hover_color", UI.GOLD)


const DEMO_BIOMES := ["biome.catacombs", "biome.roots", "biome.fungal"]
const ROMAN_DEPTH := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]


## The Sleep: what the sprout brought, what happened while you slept, gifts for the next sprout.
## Design 4.5: the Grimoire page of the Sleep. Every card opens something now instead of later.
func _grimoire_board(summary: Dictionary) -> Control:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	var ids: Array = Defs.GRIMOIRE.keys()
	for id in ids:
		var g: Dictionary = Defs.GRIMOIRE[id]
		var st: String = campaign.grimoire_state(str(id))
		var first := str(g["opens"][0])
		var names: Array = []
		for oid in g["opens"]:
			var od: Dictionary = Defs.RELICS.get(str(oid), Defs.ORGANS.get(str(oid), Defs.SPECIES.get(str(oid), {})))
			names.append(Loc.t(str(od.get("name", oid))))
		var title: String = Loc.t(str(g["name"])) if g.has("name") else names[0]
		var card := PanelContainer.new()
		var done := st == "bought" or st == "open"
		card.add_theme_stylebox_override("panel", Kit.box(Kit.HUD_INK, Color(Kit.GOLD, 0.55) if done else Kit.STEEL, 0, 8))
		card.custom_minimum_size = Vector2(228, 0)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 3)
		card.add_child(cv)
		var hr := HBoxContainer.new()
		hr.add_theme_constant_override("separation", 6)
		var ic := TextureRect.new()
		ic.texture = Kit.tex(str(Defs.RELICS[first]["icon"]) if first.begins_with("relic.") else first)
		ic.custom_minimum_size = Vector2(32, 32)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		hr.add_child(ic)
		var tl := UI.label(title, 14, UI.GOLD if done else PAPER)
		tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hr.add_child(tl)
		cv.add_child(hr)
		var what: String
		if first.begins_with("relic."):
			what = Loc.t("Relics that can turn up in sprouts: %s") % ", ".join(names)
		else:
			var dd: Dictionary = Defs.ORGANS.get(first, Defs.SPECIES.get(first, {}))
			what = Loc.t(str(dd.get("desc", "")))
		var dl := UI.label(what, 12, Color(0.85, 0.82, 0.95))
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.custom_minimum_size = Vector2(210, 48)
		cv.add_child(dl)
		var label := Loc.t("%d memory") % int(g["cost"])
		if st == "bought":
			label = Loc.t("Opened")
		elif st == "open":
			label = Loc.t("Already opened")
		var b := Kit.button(label, Vector2(210, 30))
		b.disabled = st != "can"
		var gid: String = str(id)
		b.pressed.connect(func():
			if campaign.buy_grimoire(gid):
				Saves.save_campaign(campaign)
				Sfx.play("level")
				_show_sleep(summary))
		cv.add_child(b)
		grid.add_child(card)
	return grid


const ROMAN := ["", "I", "II", "III"]


## Design 6.9: the Bestiary. One card per line: its kills over the campaign, its rank pips and the next rank.
func _bestiary_board(summary: Dictionary) -> Control:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	var ranks: Array = Defs.BESTIARY["ranks"]
	for sid in Defs.SPECIES:
		var d: Dictionary = Defs.SPECIES[sid]
		var known: bool = str(d.get("unlock", "")) == "" or campaign.rooted.has(str(d.get("unlock", "")))
		if campaign.flags.has("gated") and not campaign.is_open(str(sid)) and str(d.get("unlock", "")) == "":
			known = false
		var rk: int = campaign.rank_of(str(sid))
		var kills := int(campaign.line_kills.get(str(sid), 0))
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", Kit.box(Kit.HUD_INK, Color(Kit.GOLD, 0.6) if rk >= 3 else Kit.STEEL, 0, 6))
		card.custom_minimum_size = Vector2(236, 0)
		var hr := HBoxContainer.new()
		hr.add_theme_constant_override("separation", 6)
		card.add_child(hr)
		var ic := TextureRect.new()
		ic.texture = Kit.face(str(sid))
		ic.custom_minimum_size = Vector2(40, 40)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if not known:
			ic.modulate = Color(0, 0, 0, 0.7)
		elif rk >= 3:
			ic.modulate = Color(1.25, 1.12, 0.8)
		hr.add_child(ic)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 1)
		hr.add_child(cv)
		var pips := ""
		for i in ranks.size():
			pips += "◆" if i < rk else "◇"
		var nl := UI.label((Loc.t(str(d["name"])) if known else "???") + "  " + pips, 13, UI.GOLD if rk >= 3 else PAPER)
		nl.clip_text = true
		nl.custom_minimum_size = Vector2(180, 0)
		cv.add_child(nl)
		if not known:
			var why := Loc.t("Opens when %s takes root") % Loc.t(str(Defs.BIOMES.get(str(d.get("unlock", "")), {}).get("name", "?"))) if str(d.get("unlock", "")) != "" else Loc.t("Not opened yet")
			var wl := UI.label(why, 11, UI.MUTED)
			wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			wl.custom_minimum_size = Vector2(180, 0)
			cv.add_child(wl)
			grid.add_child(card)
			continue
		if rk >= ranks.size():
			cv.add_child(UI.label(Loc.t("Kills: %d · fully awakened") % kills, 11, Color(0.85, 0.82, 0.95)))
			grid.add_child(card)
			continue
		var nx: Dictionary = ranks[rk]
		cv.add_child(UI.label(Loc.t("Kills: %d / %d") % [mini(kills, int(nx["kills"])), int(nx["kills"])], 11, Color(0.85, 0.82, 0.95)))
		var b := Kit.small_button(Loc.t("%s %s · %d memory") % [Loc.t(str(nx["name"])), ROMAN[rk + 1], int(nx["cost"])], 180, 24)
		var chk: Dictionary = campaign.can_rank(str(sid))
		b.disabled = not bool(chk["ok"])
		var tip := Loc.t(str(nx["desc"]))
		if not bool(chk["ok"]):
			var reason := Loc.t(str(chk["reason"]))
			if chk.has("arg"):
				reason = reason % int(chk["arg"])
			tip += "\n" + reason
		b.tooltip_text = tip
		var sidv: String = str(sid)
		b.pressed.connect(func():
			if campaign.buy_rank(sidv):
				Saves.save_campaign(campaign)
				Sfx.play("level")
				_show_sleep(summary))
		cv.add_child(b)
		grid.add_child(card)
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 6)
	var ex := UI.label(Loc.t("Lines that kill learn: ranks stay forever") + ". " + Loc.t("Ranks: I +15% health · II +15% attack · III the ability recharges 30% faster and a gilded look."), 12, UI.MUTED)
	ex.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ex.custom_minimum_size = Vector2(740, 0)
	wrap.add_child(ex)
	wrap.add_child(grid)
	return wrap


func _show_sleep(summary: Dictionary) -> void:
	_clear()
	if not summary.is_empty() and sleep_lines.is_empty():
		sleep_lines = ArchiveText.sleep_lines(campaign, bool(summary.get("won", false)))
		Saves.save_campaign(campaign)
	var left := VBoxContainer.new()
	left.position = Vector2(50, 50)
	left.custom_minimum_size = Vector2(420, 0)
	left.add_theme_constant_override("separation", 8)
	screen.add_child(left)
	left.add_child(Kit.title(Loc.t("The Sleep"), 34))
	if not summary.is_empty():
		var won := bool(summary.get("won", false))
		left.add_child(UI.label(Loc.t("The sprout has taken root") if won else Loc.t("The Core has shattered"), 20, UI.GOLD if won else Color(1.0, 0.6, 0.5)))
		for line in [
			Kit.run_waves(int(summary["waves"]), int(summary["total"]), bool(summary.get("training", false))),
			Loc.t("Invaders defeated: %d") % int(summary["kills"]),
			Loc.t("Creatures summoned: %d · fallen: %d") % [int(summary["born"]), int(summary["lost"])],
			Loc.t("Fusions discovered: %d") % int(summary["fusions"]),
			Kit.run_live_time(float(summary.get("live_seconds", -1.0))),
		]:
			left.add_child(UI.label(line, 14, PAPER))
		left.add_child(UI.label(Loc.t("Memory gained: +%d") % int(summary.get("memory", 0)), 16, CYAN))
		var mp: Array = summary.get("memory_parts", [])
		if mp.size() >= 4:   # Design 6.9: where the memory came from
			var parts: Array = []
			for pair in [[0, "days %d"], [1, "rooting %d"], [2, "tasks %d"], [3, "bosses %d"]]:
				if int(mp[int(pair[0])]) > 0:
					parts.append(Loc.t(str(pair[1])) % int(mp[int(pair[0])]))
			if not parts.is_empty():
				left.add_child(UI.label("  " + " · ".join(parts), 12, UI.MUTED))
		for sid in summary.get("opened", []):   # rooting a biome opens a creature for the Gates
			var orow := HBoxContainer.new()
			orow.add_theme_constant_override("separation", 8)
			var ic := TextureRect.new()
			ic.texture = Kit.face(str(sid))
			ic.custom_minimum_size = Vector2(32, 32)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			orow.add_child(ic)
			var is_org := str(sid).begins_with("organ.")
			var nm := str((Defs.ORGANS if is_org else Defs.SPECIES)[str(sid)]["name"])
			var ol := UI.label((Loc.t("New structure: %s") if is_org else Loc.t("New creature for your Gates: %s")) % Loc.t(nm), 15, UI.GOLD)
			ol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			orow.add_child(ol)
			left.add_child(orow)
		left.add_child(_gap(8))
		left.add_child(UI.header(Loc.t("While you slept")))
		for s in sleep_lines:
			var l := UI.label(str(s), 15, Color(0.9, 0.87, 1.0))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(420, 0)
			left.add_child(l)
	else:
		var l := UI.label(Loc.t("Between sprouts the Abyss sleeps. What a sprout remembers becomes memory, and memory becomes gifts for the next one."), 15, PAPER)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(420, 0)
		left.add_child(l)
	var right := Kit.big_panel()
	right.position = Vector2(484, 24)
	screen.add_child(right)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right.add_child(rv)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.add_child(UI.label(Loc.t("Memory: %d") % campaign.memory, 20, CYAN))
	var tabs: Array = [["gifts", Loc.t("Gifts")], ["bestiary", Loc.t("Bestiary")]]
	if campaign.flags.has("gated"):   # Design 4.5: the Grimoire page
		tabs.insert(1, ["grimoire", Loc.t("Grimoire")])
	if true:   # Design 6.9: the Bestiary page is always there
		for tab in tabs:
			var tb := Kit.button(str(tab[1]), Vector2(130, 32))
			tb.disabled = sleep_tab == str(tab[0])
			var tid: String = str(tab[0])
			tb.pressed.connect(func():
				sleep_tab = tid
				_show_sleep(summary))
			head.add_child(tb)
	var sub_text := Loc.t("Gifts for every next sprout")
	if sleep_tab == "grimoire":
		sub_text = Loc.t("Open things early")
	elif sleep_tab == "bestiary":
		sub_text = ""
	var sub := UI.label(sub_text, 13, UI.MUTED)
	sub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(sub)
	rv.add_child(head)
	if sleep_tab == "grimoire" and campaign.flags.has("gated"):
		rv.add_child(_grimoire_board(summary))
		_sleep_footer(rv, summary)
		return
	if sleep_tab == "bestiary":
		rv.add_child(_bestiary_board(summary))
		_sleep_footer(rv, summary)
		return
	var board := HBoxContainer.new()
	board.add_theme_constant_override("separation", 10)
	rv.add_child(board)
	var gifts: Dictionary = Defs.SLEEP["gifts"]
	for br in Defs.SLEEP["branches"]:
		var colb := VBoxContainer.new()
		colb.add_theme_constant_override("separation", 6)
		colb.custom_minimum_size = Vector2(236, 0)
		board.add_child(colb)
		colb.add_child(UI.header(Loc.t(str(Defs.SLEEP["branch_names"][br]))))
		for id in gifts:
			var g: Dictionary = gifts[id]
			if str(g.get("branch", "")) != str(br):
				continue
			var lv: int = campaign.gift_level(id)
			var card := PanelContainer.new()
			var owned := lv > 0
			card.add_theme_stylebox_override("panel", Kit.box(Kit.HUD_INK, Color(Kit.GOLD, 0.55) if owned else Kit.STEEL, 0, 8))
			var cv := VBoxContainer.new()
			cv.add_theme_constant_override("separation", 3)
			card.add_child(cv)
			# compact card (Design 5.6, 13 gifts): name and price on one row, the description under them
			cv.add_child(UI.label("%s  %d/%d" % [Loc.t(str(g["name"])), lv, int(g["max"])], 13, UI.GOLD if owned else PAPER))
			var top := HBoxContainer.new()
			top.add_theme_constant_override("separation", 6)
			cv.add_child(top)
			var dsc := UI.label(Loc.t(str(g["desc"])), 11, Color(0.85, 0.82, 0.95))
			dsc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			dsc.custom_minimum_size = Vector2(132, 0)
			dsc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			top.add_child(dsc)
			var chk: Dictionary = campaign.can_buy_gift(id)
			var b := Kit.small_button(Loc.t("Max") if lv >= int(g["max"]) else Loc.t("%d memory") % campaign.gift_cost(id), 86, 24)
			b.add_theme_font_size_override("font_size", 11)
			b.size_flags_vertical = Control.SIZE_SHRINK_END
			b.disabled = not chk["ok"]
			b.tooltip_text = "" if chk["ok"] else Loc.t(str(chk["reason"]))
			b.pressed.connect(func():
				if campaign.buy_gift(id):
					Saves.save_campaign(campaign)
					Sfx.play("level")
					_show_sleep(summary))
			top.add_child(b)
			colb.add_child(card)
	_sleep_footer(rv, summary)


func _sleep_footer(rv: Control, summary: Dictionary) -> void:
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	rv.add_child(foot)
	var go := Kit.primary(Loc.t("Grow a new sprout"), Vector2(400, 48))
	go.pressed.connect(_start.bind("new"))
	foot.add_child(go)
	var back := Kit.button(Loc.t("Main menu"), Vector2(250, 48))
	back.pressed.connect(func():
		sleep_lines = []
		_show_main())
	foot.add_child(back)
