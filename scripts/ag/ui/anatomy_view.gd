extends Node2D

const FirstDawnGuide = preload("res://scripts/ag/ui/first_steps.gd")
## Draws a sprout from SproutState only, in the Art Bible 2.0 style (docs/ART_BIBLE.md):
## 16 px pixel-art tiles and sprites from art/ag/ (tools/ag_sprites.py), integer camera zoom,
## walls with a front face (3/4 view), glowing rune channels, magic light.
## cell_center()/cell_at() are the single mapping between world and grid.

const Reg = preload("res://scripts/ag/core/registry.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const Kit = preload("res://scripts/ag/ui/hud_kit.gd")
const Atmosphere = preload("res://scripts/ag/ui/dungeon_atmosphere.gd")

const RootSigns = preload("res://scripts/ag/ui/root_signs.gd")
const ChorusArt = preload("res://scripts/ag/ui/chorus_art.gd")
const NerveArt = preload("res://scripts/ag/ui/nerve_art.gd")
const DawnDrillArt = preload("res://scripts/ag/ui/dawn_drill_art.gd")
const AlliedArt = preload("res://scripts/ag/ui/allied_roles_art.gd")
const SeekerArt = preload("res://scripts/ag/ui/seeker_art.gd")
const SecretArt = preload("res://scripts/ag/ui/secret_boss_art.gd")
const PrimordialArt = preload("res://scripts/ag/ui/primordial_art.gd")
const PRIMORDIAL_ATLAS = preload("res://art/ag/obsidian/primordial.atlas.png")
const DAWN_DRILL_ATLAS = preload("res://art/ag/obsidian/dawn_drill.atlas.png")
const NERVE_ATLAS = preload("res://art/ag/obsidian/nerve.atlas.png")
const GuardianArt = preload("res://scripts/ag/ui/guardian_art.gd")
const CrystalArt = preload("res://scripts/ag/ui/crystal_art.gd")
const CRYSTAL_ATLAS = preload("res://art/ag/obsidian/crystal_caves.atlas.png")
const CRYSTAL_PROPS = preload("res://art/ag/obsidian/crystal_caves.singing.png")
const AshArt = preload("res://scripts/ag/ui/ash_art.gd")
const ASH_ATLAS = preload("res://art/ag/obsidian/ash.atlas.png")
const CollectorArt = preload("res://scripts/ag/ui/collector_art.gd")
const LabsArt = preload("res://scripts/ag/ui/labs_art.gd")
const LABS_PROPS = preload("res://art/ag/obsidian/white_labs.props.png")
const LABS_ATLAS = preload("res://art/ag/obsidian/white_labs.atlas.png")
const KeeperArt = preload("res://scripts/ag/ui/keeper_art.gd")
const MinesArt = preload("res://scripts/ag/ui/mines_art.gd")
const MINES_ATLAS = preload("res://art/ag/obsidian/mines.atlas.png")
const FungalArt = preload("res://scripts/ag/ui/fungal_art.gd")
const FUNGAL_ATLAS = preload("res://art/ag/obsidian/fungal.atlas.png")
const CORE_FRACTURES := preload("res://art/ag/obsidian/organ.heart-fractures.png")
const CATACOMB_RELIEFS := preload("res://art/ag/ui/bell_walls.png")
const CATACOMB_WALLS := preload("res://art/ag/obsidian/catacombs.joined-walls.png")
const CATACOMB_SIGNS := preload("res://art/ag/obsidian/catacombs.floor-signs.png")
const CATACOMB_SHRINE := preload("res://art/ag/obsidian/catacombs.shrine-inlay.png")
const BIOME_WALLS := preload("res://art/ag/obsidian/biomes.joined-walls.png")
const BIOME_WALL_SETS := ["roots", "fungal", "mines", "labs", "ash", "crystal", "nerve", "dawn_drill", "primordial"]
const BIOME_VOIDS := ["181c1d", "151825", "141c2b", "182633", "1d1922", "1b2034", "1e192c", "231e29", "211a2b"]
const CATACOMB_VOID := Color("151b26")
const GALLERY := preload("res://art/ag/obsidian/catacombs.gallery.png")
const FLAGSTONES := preload("res://art/ag/obsidian/catacombs.flagstones.png")
enum Facade { PLAIN, PIER, WINDOW, BANNER }
const CATACOMB_WALL_NEIGHBORS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT,
	Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1)]
const CATACOMB_SIGN_FRAMES := {"vein": 0, "crypt": 1, "shrine": 2, "trap": 3, "vault": 4}
const RELIEF_ROOM := {"core": 0, "crypt": 1, "shrine": 2, "vault": 3}
const ROOT_ATLAS = preload("res://art/ag/obsidian/roots.atlas.png")
const Obsidian = preload("res://scripts/ag/ui/obsidian_art.gd")

const RitualMotion = preload("res://scripts/ag/ui/ritual_motion.gd")

const CS := 16.0
const ORIGIN := Vector2(0, 0)
const ART := "res://art/ag/%s.png"
const DAIS := preload("res://art/ag/obsidian/catacombs.dais.png")
const CORE_INLAY_SIZE := Vector2(64, 48)
const OOZE := "species.blood_tick"
const SOUL_WISP := "species.lymphatic"
const OOZE_CYCLE_PX := 10.0
const STONE_GOLEM := "species.bone_crawler"
const GOLEM_STEP_PX := 7.0
const GOLEM_DUST_TIME := 0.24

# Art Bible palette
const ABYSS := Color("171b2e")
const STONE := Color("303a56")
const STONE_L := Color("45527a")
const MAGIC := Color("8969d1")
const SOULS := Color("51c8d6")
const FLOOR_ROOM := Color("302c42")
const FLOOR_PASSAGE := Color("232331")
const FLOOR_CORE := Color("d2a464")
const FLOOR_ROUTE := Color("dc795d")
const TREASURE := Color("e7b85f")
const NATURE := Color("73b98a")
const FIRE := Color("e47b51")
const ANCIENT := Color("ddd5c5")

var rift_room_capture := false  # cinematic plate only: the crystal is animated separately
var sp   # sprout root (scripts/ag/run/sprout.gd)
var t := 0.0
var ghost_def := ""          # structure id being placed, "channel" or "seal"
var cut_cell := Vector2i(-1, -1)
var ghost_cell := Vector2i(-1, -1)
var ghost_ok := false
var show_network := false   # Design 5.8: [N] the network, what each machine makes, who sleeps
var show_reach := false     # a structure tool is in hand: show where it would join the network
var ghost_route: Array = []
var drill_sites := {}
var hover_uid := -1
var selected_uid := -1
var lesson_gate := -1
var lesson_ally := -1
var lesson_preview_hall := -1
var ritual_motion := RitualMotion.new()
var floaters: Array = []     # {"p", "text", "col", "age"}
const DAMAGE_MERGE_TIME := 0.17
const DAMAGE_FLOATER_TIME := 0.72
var sparks: Array = []       # {"p", "col", "age", "v"}
var flash := {}              # uid -> seconds of white hit flash
var shake := 0.0             # Design 6.8: screen shake strength in screen pixels; the run scene shakes the camera by it
var pillars: Array = []      # Design 6.8: {"p", "col", "age", "len"}: light columns for summons and level-ups
var rings: Array = []        # Design 6.8: {"p", "col", "age", "r"}: shock rings on heavy blows and deaths
var facing := {}             # uid -> -1 / 1
var last_pos := {}
var _ooze_stride := {}      # uid -> distance through a compress-and-glide cycle
var _golem_stride := {}     # uid -> visual distance along the left/right step cycle
var _golem_dust: Array[Dictionary] = []
var previous_unit_positions := {}
var _visual_separation := {}
var previous_unit_tick := -1
var draw_zoom := 1.0
var last_art := {}           # last visual variant, including Kassian without his helmet
const GUARD_ATLAS := preload("res://art/ag/obsidian/bell.guard.png")
const GUARD_ROWS := preload("res://scripts/ag/systems/invasion_system.gd").BELL_GUARDS
var guard_stride := {}
var chime_motion := {}
const BOSS_SIDE := 36.0
var _cast_impacts := {}
var last_def := {}           # uid -> def id (kept after death for the corpse)
var recoils := {}
var strike_trails := {}   # One short-lived contact per attacker, including killing blows.
var acts := {}               # uid -> {"k": "attack"|"hurt", "t0"}: one-shot animations
var discarded_helms: Array[Dictionary] = []
var _brann_bows: Array[Dictionary] = []
var _role_beats := {}
var _support_beats := {}
var _gear_beats := {}
const GEAR_SHOW := 0.48
const GEAR_REPEAT := {
	"item.bone_buckler": 0.85, "item.executioner_axe": 0.85, "item.healing_moss": 2.4,
}
const GEAR_TINT := {
	"item.bone_buckler": Color("a6cdd1"), "item.executioner_axe": Color("e9bf76"), "item.healing_moss": Color("9bc97c"),
}
const SUPPORT_MARKS = preload("res://art/ag/obsidian/fx.support_marks.png")
const SUPPORT_MARK_TIME := 0.65
var corpses: Array = []      # {"def", "p", "face", "t0"}: death animations
var _anim = null
var _ash_map := {}
var _crystal_map := {}
var _nerve_map := {}
var _nerve_grid := -1
var _nerve_version := -1
var _nerve_threads := []
var _guardians := {}
var _eruptions := {}
var _labs_map := {"doors": {}, "terminals": {}}
var _labs_geometry_key := Vector2i(-1, -1)
var _labs_doors := {}
var _labs_terminals := []
var _keeper_casts := {}
var _rune_flights: Array[Dictionary] = []
var _charged := {}           # water cells about to carry current (Flooded Mines telegraph)
var machine_recoil := {}   # turret UID → last actual shot, presentation only
var shots: Array = []        # {"a", "b", "age"}: bolts of ranged creatures
var _chorus_bosses := {}
var _echo_links: Array[Dictionary] = []
var _tex := {}
var bolts: Array = []        # lightning: {"p", "age"}
var lightning_links: Array = []

const RUNE_COL := {
	"rune.fire": Color("e47b51"), "rune.ice": Color("9fe8ff"), "rune.lightning": Color("f2e46b"), "rune.might": Color("ff9a6a"),
	"rune.haste": Color("c9f6fb"), "rune.ward": Color("8fa2d8"), "rune.mending": Color("73b98a"), "rune.summon": Color("ddd5c5"),
	"rune.abundance": Color("ffd262"), "rune.thrift": Color("a3ed67"), "rune.vigil": Color("ff9f4e"),
	"rune.rebirth": Color("ffcc46"), "rune.sacrifice": Color("ff7a8a"), "rune.accumulation": Color("539aff"), "rune.spread": Color("9aec49"),
	"rune.resonance": Color("8969d1"), "rune.transmute": Color("ffd2f2"), "rune.mirror": Color("e4d8ff"),
}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.before_live_step.connect(_capture_unit_positions)
	sp.started.connect(_reset_unit_positions)


## Original replacements first, licensed pack second, legacy art as a fallback.
func tex(id: String) -> Texture2D:
	if not _tex.has(id):
		var original := Obsidian.path(id)
		if ResourceLoader.exists(original):
			_tex[id] = load(original)
			return _tex[id]
		var ext := "res://art/ag/ext/%s.png" % id
		var path := ART % id
		_tex[id] = load(ext) if ResourceLoader.exists(ext) else (load(path) if ResourceLoader.exists(path) else null)
	return _tex[id]


func anim_info(def_id: String) -> Dictionary:
	var original := Obsidian.clip(def_id)
	if not original.is_empty():
		return original
	if _anim == null:
		_anim = {}
		var f := FileAccess.open("res://art/ag/ext/anim.json", FileAccess.READ)
		if f != null:
			var d = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				_anim = d
	return _anim.get(def_id, {})


func _snap_sprite(p: Vector2) -> Vector2:
	return (p * draw_zoom).round() / draw_zoom


## Draws a frame anchored at the same spot in every pose.
func _draw_anim(def_id: String, state: String, frame: int, p: Vector2, face: int, mod: Color) -> bool:
	var info := anim_info(def_id)
	if info.is_empty() or not (info["states"] as Dictionary).has(state):
		return false
	var atlas := str(info.get("atlas", ""))
	var tx := tex(atlas if atlas != "" else "anim.%s.%s" % [def_id, state])
	if tx == null:
		return false
	var n := int(info["states"][state]["frames"])
	var size := float(info.get("size", 32))
	var y := float(Obsidian.ATLAS_ROWS.get(state, 0)) * size if atlas != "" else 0.0
	var src := Rect2(clampi(frame, 0, n - 1) * size, y, size, size)
	var top := p.y + 4.0 - float(info["foot"])
	if face < 0:   # mirrored around the feet (negative rect sizes are not drawn for regions)
		draw_set_transform(_snap_sprite(Vector2(p.x + 1.0, 0.0)), 0.0, Vector2(-1, 1))
		draw_texture_rect_region(tx, Rect2(_snap_sprite(Vector2(-float(info["cx"]), top)), Vector2(size, size)), src, mod)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_texture_rect_region(tx, Rect2(_snap_sprite(Vector2(p.x - float(info["cx"]), top)), Vector2(size, size)), src, mod)
	return true


## Foley by what a creature is made of (sounds from tools/ag_sfx.py, played on the map by Sfx.play_at).
const MATERIAL := {
	"species.devourer": "bone", "species.bone_crawler": "stone", "species.blood_tick": "slime", "species.lymphatic": "wisp",
	"species.nerve_stalker": "wood", "species.zero": "body", "enemy.knight": "metal", "enemy.brann": "metal",
	"enemy.offshoot": "wood", "enemy.spore_child": "slime", "enemy.spore_bearer": "slime",
	"boss.iron_executioner": "metal", "boss.first_hunger": "wood", "boss.plague_mother": "slime",
	"enemy.sentinel": "metal", "boss.keeper": "metal", "enemy.archivist": "body", "boss.tessen": "metal", "enemy.brood": "stone", "boss.colossus": "stone", "enemy.zealot": "body", "enemy.note": "wisp", "boss.guardian": "wisp", "enemy.echo": "wisp", "boss.chorus": "wisp", "boss.drill": "metal", "boss.archon": "body", "boss.void_king": "wisp", "boss.voss_reborn": "body", "species.skull": "bone", "species.reaper": "bone", "species.thrall": "metal", "species.puffcap": "slime", "species.lantern": "wisp", "species.salamander": "body", "species.crystal_guard": "stone", "species.echo_kin": "wisp",
}
const SWING := {
	"species.bone_crawler": "swing_heavy", "enemy.knight": "swing_heavy", "enemy.brann": "swing_heavy",
	"boss.iron_executioner": "swing_heavy", "boss.first_hunger": "swing_heavy", "boss.plague_mother": "swing_magic",
	"species.lymphatic": "swing_magic", "enemy.burner": "swing_magic", "enemy.sentinel": "swing_heavy", "boss.keeper": "swing_heavy",
	"species.skull": "swing_magic", "species.reaper": "swing_heavy", "species.thrall": "swing_heavy", "species.puffcap": "bite", "species.lantern": "swing_magic", "species.salamander": "bite", "species.crystal_guard": "swing_heavy", "species.echo_kin": "swing_light",
	"enemy.brood": "bite", "boss.colossus": "swing_heavy", "enemy.zealot": "swing_light", "boss.guardian": "swing_magic", "enemy.echo": "swing_light", "boss.chorus": "swing_magic", "boss.drill": "swing_heavy", "boss.archon": "swing_magic", "boss.void_king": "swing_heavy", "boss.voss_reborn": "swing_magic",
	"species.blood_tick": "bite", "species.nerve_stalker": "bite", "enemy.offshoot": "bite", "enemy.spore_child": "bite", "enemy.spore_bearer": "bite",
}
var _steps := {}             # uid -> last step phase


func _foley(kind: String, def_id: String, p: Vector2) -> void:
	var m := str(MATERIAL.get(def_id, "body"))
	var boss := def_id.begins_with("boss.")
	match kind:
		"swing":
			Sfx.play_at("ag/" + str(SWING.get(def_id, "swing_light")), p, 2.0 if boss else -4.0, 0.06)
		"hit":
			Sfx.play_at("ag/hit_" + m, p, -2.0 if boss else -5.0, 0.05)
		"death":
			Sfx.play_at("ag/death_" + m, p, 2.0 if boss else -2.0, 0.08)
		"step":
			Sfx.play_at("ag/step_metal" if m == "metal" else "ag/step", p, -16.0, 0.07)


const PROC_LEN := {"attack": 0.32, "hurt": 0.22, "death": 0.4}


func _anim_len(def_id: String, state: String) -> float:
	var info := anim_info(def_id)
	if info.is_empty() or not (info["states"] as Dictionary).has(state):
		return float(PROC_LEN.get(state, 0.0))   # hand-made sprites animate procedurally
	return float(info["states"][state]["frames"]) / float(info["states"][state]["fps"])


## Snapshot both ends before damage can remove the target or redirect the attacker.
func _begin_strike(event: Dictionary, structure: bool) -> void:
	var uid := int(event.uid)
	var victim := int(event.target)
	var units: Dictionary = sp.state.units
	if not units.has(uid) or not (sp.state.organs if structure else units).has(victim):
		return
	var u: Dictionary = units[uid]
	var origin := unit_screen_pos(u)
	var aim := organ_rect(victim).get_center() if structure else unit_screen_pos(units[victim])
	var axis := (aim - origin).normalized()
	var face := int(facing.get(uid, -1 if u.team == "order" else 1))
	if absf(axis.x) > 0.1:
		face = 1 if axis.x > 0 else -1
	facing[uid] = face
	if axis == Vector2.ZERO:
		axis = Vector2(face, 0)
	var style := str(SWING.get(u.def, "swing_light"))
	if event.ranged:
		style = "shot"
	var duration := _anim_len(u.def, "attack")
	strike_trails[uid] = {"t0": t, "duration": duration, "axis": axis, "style": style,
		"at": origin + Vector2.UP * (9 if u.get("boss", false) else 5),
		"reach": clampf(origin.distance_to(aim) * 0.65, 6, 14),
		"color": CAST_COLORS.get(u.def, Kit.VERDIGRIS if u.team == "abyss" else Color("ffac68"))}
	acts[uid] = {"k": "attack", "t0": t}
	_foley("swing", u.def, origin)


func _attack_shift(uid: int, k: float, face: int) -> Vector2:
	var beat: Dictionary = strike_trails.get(uid, {})
	var axis: Vector2 = beat.get("axis", Vector2(face, 0))
	var style: String = beat.get("style", "swing_light")
	var heavy := style == "swing_heavy"
	var contact := 0.33 if heavy else 0.22
	if style == "shot":
		return -axis * maxf(0, 2.0 - k * 4.0)
	if style == "swing_magic":
		return Vector2.UP * sin(PI * k) * 2.0
	if k < contact:
		return -axis * (2 if heavy else 1)
	var recovery := clampf((1 - k) / (0.50 if heavy else 0.62), 0, 1)
	var thrust := 4.0 if heavy or style == "bite" else 3.0
	return axis * thrust * recovery * recovery


## Rasterise short tapered trails on the world pixel grid, beneath warnings and HP.
func _draw_strikes(bounds: Rect2) -> void:
	for beat in strike_trails.values():
		var at: Vector2 = beat.at
		if not bounds.has_point(at):
			continue
		var k := (t - float(beat.t0)) / maxf(0.01, beat.duration)
		var style: String = beat.style
		var heavy := style == "swing_heavy"
		var start := 0.33 if heavy else (0.0 if style == "shot" else 0.22)
		var phase := (k - start) / (0.42 if heavy else 0.34)
		if phase < 0 or phase >= 1:
			continue
		var axis: Vector2 = beat.axis
		var side := axis.orthogonal()
		var tint: Color = beat.color
		var tip := at + axis * float(beat.reach)
		if style == "shot" or style == "swing_magic":
			var center := at + axis * 7
			for ray in [axis, side, -axis, -side]:
				var dot: Vector2 = center + ray * (1 + 4 * phase)
				draw_rect(Rect2(dot.round(), Vector2.ONE * (2 if phase < 0.5 else 1)), tint)
			continue
		if style == "bite":
			for sign_y in [-1, 1]:
				for i in 3:
					var tooth: Vector2 = tip + axis * (i * 2 - 2) + side * sign_y * (1 + absf(phase - 0.55) * 7 + absi(i - 1))
					draw_rect(Rect2(tooth.round(), Vector2(1, 2)), tint.lightened(0.45))
			continue
		var radius := 8 if heavy else 6
		var head := minf(1, phase * 1.7)
		for i in range(-radius, radius + 1):
			var along := float(i + radius) / (2 * radius)
			if along > head or along < phase - 0.36:
				continue
			var dot := tip + side * i - axis * (0.065 * i * i)
			var width := 2 if heavy and head - along < 0.38 else 1
			var col := tint.lightened(0.65) if head - along < 0.22 else tint
			draw_rect(Rect2(dot.round(), Vector2.ONE * width), col)


func _draw_role_impacts() -> void:
	for beat in _role_beats.values():
		var at := ORIGIN + (Vector2(beat["at"]) + Vector2(0.5, 0.5)) * CS
		var source := ORIGIN + (Vector2(beat["from"]) + Vector2(0.5, 0.5)) * CS
		var k := clampf((t - float(beat["t0"])) / AlliedArt.LENGTH, 0.0, 1.0)
		var arc := PackedVector2Array()
		for p in beat.get("arc_points", PackedVector2Array()):
			arc.append(ORIGIN + (Vector2(p) + Vector2(0.5, 0.5)) * CS)
		AlliedArt.draw_impact(self, at, source, float(beat["radius"]) * CS, str(beat["kind"]), k, arc)


func _draw_support_marks(world: Rect2) -> void:
	for uid in _support_beats:
		var u: Dictionary = sp.state.units.get(uid, {})
		if u.is_empty():
			continue
		var point := unit_screen_pos(u)
		if not world.grow(20.0).has_point(point):
			continue
		var beats: Dictionary = _support_beats[uid]
		for kind in beats:
			var mend: bool = kind == "support_mend"
			var age := t - float(beats[kind])
			var k := clampf(age / SUPPORT_MARK_TIME, 0.0, 1.0)
			# The two pixel silhouettes flank the damage numbers instead of adding another floater.
			var anchor := (point + Vector2(-14 if mend else 4, -15.0 - 6.0 * k)).round()
			var frame := Rect2(0 if mend else 11, 0, 11, 11)
			var alpha := 1.0 - smoothstep(0.52, 1.0, k)
			draw_texture_rect_region(SUPPORT_MARKS, Rect2(anchor, frame.size), frame, Color(1.0, 1.0, 1.0, alpha))


## Equipment gives way to silhouettes, real hit numbers and mineral contacts.
## Keep a lane while it's free; don't force a badge over somebody in a packed tile.
func _gear_clearance(world: Rect2) -> Array[Rect2]:
	var claims: Array[Rect2] = []
	var heart: int = sp.organs.heart_uid()
	if heart >= 0:
		claims.append(organ_rect(heart).grow_individual(3.0, 5.0, 3.0, 2.0))
	for unit in sp.state.units.values():
		var p := unit_screen_pos(unit).round()
		if world.grow(20.0).has_point(p):
			if unit.has("bell_slot"):
				claims.append(Rect2(p - Vector2(12, 25), Vector2(24, 30)))
			else:
				claims.append(Rect2(p - Vector2(7, 15), Vector2(14, 19)))
	var font := Kit.pixel_font()
	for floater in floaters:
		if floater.has("damage_uid"):
			claims.append(_damage_rect(font, floater).grow(2.0))
	for impact in _role_beats.values():
		var kind := str(impact["kind"])
		var k := (t - float(impact["t0"])) / AlliedArt.LENGTH
		if kind == "corrosive_bite":
			var p := _gear_cast_point(impact["at"])
			claims.append(Rect2(p - Vector2(12, 10), Vector2(24, 19)))
		elif kind == "storm_arc":
			var arc: PackedVector2Array = impact["arc_points"]
			for i in range(1, arc.size()):
				var cel := AlliedArt.mineral_hop_cel(k, i - 1)
				if cel < 0:
					continue
				var p := _gear_cast_point(arc[i])
				claims.append(Rect2(p - Vector2(10, 11), Vector2(20, 17)))
				if cel < 4:
					var src := _gear_cast_point(arc[i - 1])
					# Reserve the connector's pixel knots without excluding a whole room.
					for bend in [0.30, 0.51, 0.70]:
						claims.append(Rect2(src.lerp(p, bend) - Vector2(6, 6), Vector2(12, 12)))
	return claims


func _mineral_caption_crowded(caster: Dictionary) -> bool:
	var point: Vector2 = sp.creatures.pos_of(caster)
	var nearby := 0
	for unit in sp.state.units.values():
		if point.distance_squared_to(sp.creatures.pos_of(unit)) <= 9.0:
			nearby += 1
			if nearby >= 5:
				return true
	return false


func _gear_cast_point(at: Vector2) -> Vector2:
	return (ORIGIN + (at + Vector2(0.5, 0.5)) * CS + Vector2(0, 2)).round()


func _gear_layout(world: Rect2) -> Array[Dictionary]:
	var placed: Array[Dictionary] = []
	var uids: Array = []
	for uid in _gear_beats:
		if t - float(_gear_beats[uid]["t0"]) < GEAR_SHOW and sp.state.units.has(uid):
			uids.append(uid)
	if uids.is_empty():
		return placed
	# Combat actions have first choice of space; repeatable regeneration comes last.
	uids.sort_custom(func(a, b):
		var moss_a: bool = _gear_beats[a]["item"] == "item.healing_moss"
		var moss_b: bool = _gear_beats[b]["item"] == "item.healing_moss"
		return not moss_a if moss_a != moss_b else int(a) < int(b))
	var claims := _gear_clearance(world)
	for uid in uids:
		var beat: Dictionary = _gear_beats[uid]
		var point := unit_screen_pos(sp.state.units[uid]).round()
		if not world.grow(20.0).has_point(point):
			continue
		var side := -1.0 if beat["item"] == "item.bone_buckler" else 1.0
		var lanes := [Vector2(12 * side, 12), Vector2(-12 * side, 12), Vector2(0, 17),
			Vector2(15 * side, 19), Vector2(-15 * side, 19), Vector2(0, 26),
			Vector2(24 * side, 11), Vector2(-24 * side, 11), Vector2(16 * side, -6), Vector2(-16 * side, -6), Vector2(0, -25)]
		if beat.has("lane"):
			lanes.push_front(beat["lane"])
		for lane in lanes:
			var rect := Rect2(point + lane - Vector2(8, 9), Vector2(16, 18))
			if not world.encloses(rect) or claims.any(func(other): return other.intersects(rect)):
				continue
			beat["lane"] = lane
			placed.append({"uid": uid, "rect": rect, "item": beat["item"], "age": t - float(beat["t0"])})
			claims.append(rect.grow(1.0))
			break
	return placed


func _draw_gear_marks(world: Rect2) -> void:
	for mark in _gear_layout(world):
		var item := str(mark["item"])
		var icon := Kit.gear_icon(item)
		if icon == null:
			continue
		var alpha := 1.0 - smoothstep(0.22, GEAR_SHOW, float(mark["age"]))
		var origin: Vector2 = mark["rect"].position + Vector2.DOWN
		var tint: Color = GEAR_TINT[item]
		_draw_gear_sprite(icon, origin, alpha)
		draw_rect(Rect2(origin + Vector2(6, 16), Vector2(4, 1)), Color(tint, alpha * 0.72))


# Texture alpha makes the outline follow each illustration, not its canvas.
# Reuse it for drops and combat on both bright and dark floor tiles.
func _draw_gear_sprite(icon: Texture2D, origin: Vector2, alpha: float) -> void:
	var ink := Color(0.23, 0.28, 0.36, alpha * 0.92)
	for edge in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_texture(icon, origin + edge, ink)
	draw_texture(icon, origin, Color(1.0, 1.0, 1.0, alpha))


func _draw_brann_bows() -> void:
	for bow in _brann_bows:
		var age := t - float(bow["t0"])
		var alpha := 1.0 - smoothstep(1.05, SeekerArt.YIELD_TIME, age)
		var frame := clampi(int(age * 12.0), 0, 5)
		var p: Vector2 = bow["p"]
		_draw_anim(Obsidian.BRANN, "yield_pose", frame, p, int(bow["face"]), Color(1, 1, 1, alpha))
		SeekerArt.yield_mark(self, (p + Vector2(0, -35)).round(), alpha)


func _draw_corpses() -> void:
	for c in corpses:
		var age := t - float(c["t0"])
		var d := str(c["def"])
		if c.has("chime_row") or c.get("guard", false) or anim_info(d).is_empty():
			_draw_fall(c, age)
			continue
		var n := int(anim_info(d)["states"]["death"]["frames"])
		var fr := int(age * float(anim_info(d)["states"]["death"]["fps"]))
		var hold := age - _anim_len(d, "death")
		var a := 1.0 if hold <= 0.0 else clampf(1.0 - hold / 1.5, 0.0, 1.0)
		_draw_anim(d, "death", mini(fr, n - 1), c["p"], int(c["face"]), Color(1, 1, 1, a))


## Rune / fusion glow: a flat ring of light on the floor under the feet (never over other units).
func _feet_glow(p: Vector2, col: Color, a: float) -> void:
	draw_set_transform(p + Vector2(0, 4), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 8.0, Color(col, a * 0.5))
	draw_arc(Vector2.ZERO, 8.0, 0.0, TAU, 20, Color(col, a), 1.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Hand-made sprites die by toppling over (pivot at the feet), then sink into the floor and fade.
func _draw_fall(c: Dictionary, age: float) -> void:
	var tx := tex(str(c["def"]))
	if tx == null and not c.has("chime_row"):
		return
	var sz := 24.0 if str(c["def"]).begins_with("boss.") else 16.0
	if c.has("chime_row"):
		tx = Kit.chime_tile(int(c.chime_row))
		sz = BOSS_SIDE if c["def"] in Kit.CHAPEL_BOSSES else (18.0 if int(c.chime_row) == 2 else 24.0)
	elif c.get("guard", false):
		var portrait := AtlasTexture.new()
		portrait.atlas = GUARD_ATLAS
		portrait.region = Rect2(0, GUARD_ROWS.find(str(c["def"])) * 64, 64, 64)
		tx = portrait
		sz = 24.0
	var face := float(c["face"])
	var k := clampf(age / 0.3, 0.0, 1.0)
	var ang := face * (PI * 0.5) * (k * k)          # accelerating fall, then rest
	var bounce := 1.0 if age > 0.3 and age < 0.38 else 0.0
	var hold := age - 0.4
	var a := 1.0 if hold <= 0.0 else clampf(1.0 - hold / 1.5, 0.0, 1.0)
	var sink := 0.0 if hold <= 0.0 else floorf(hold * 3.0)
	var feet: Vector2 = (c["p"] as Vector2) + Vector2(0, 5)
	draw_set_transform(feet + Vector2(0, -bounce + sink), ang, Vector2.ONE)
	var mod := Color(0.75, 0.72, 0.8, a) if age > 0.3 else Color(1, 1, 1, a)
	if face < 0.0:
		draw_texture_rect(tx, Rect2(Vector2(sz * 0.5, -sz), Vector2(-sz, sz)), false, mod)
	else:
		draw_texture_rect(tx, Rect2(Vector2(-sz * 0.5, -sz), Vector2(sz, sz)), false, mod)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if age < 0.45 and age > 0.28:   # dust where it lands
		for i in 4:
			var dx := (float(i) - 1.5) * 3.0 + face * 6.0
			draw_rect(Rect2((feet + Vector2(dx, -1.0 - (age - 0.28) * 20.0 * float(i % 2 + 1))).floor(), Vector2(1, 1)), Color(STONE_L, 0.8))


func cell_center(c: Vector2i) -> Vector2:
	return ORIGIN + (Vector2(c) + Vector2(0.5, 0.5)) * CS


func cell_at(p: Vector2) -> Vector2i:
	var q := (p - ORIGIN) / CS
	return Vector2i(floori(q.x), floori(q.y))


func world_size() -> Vector2:
	if sp == null or sp.state == null or sp.state.grid == null:
		return Vector2(896, 480)
	return Vector2(sp.state.grid.w, sp.state.grid.h) * CS


func organ_rect(uid: int) -> Rect2:
	var cells: Array = sp.organs.cells_of(uid)
	var r := Rect2(ORIGIN + Vector2(cells[0]) * CS, Vector2(CS, CS))
	for c in cells:
		r = r.merge(Rect2(ORIGIN + Vector2(c) * CS, Vector2(CS, CS)))
	return r


func _reset_unit_positions() -> void:
	acts.clear()
	facing.clear()
	strike_trails.clear()
	recoils.clear()
	_role_beats.clear()
	_support_beats.clear()
	_gear_beats.clear()
	_brann_bows.clear()
	_chorus_bosses.clear()
	_echo_links.clear()
	last_art.clear()
	guard_stride.clear()
	chime_motion.clear()
	_cast_impacts.clear()
	phase_changes.clear()
	discarded_helms.clear()
	machine_recoil.clear()
	previous_unit_positions.clear()
	_visual_separation.clear()
	_ooze_stride.clear()
	_golem_stride.clear()
	_golem_dust.clear()
	last_pos.clear()
	previous_unit_tick = -1
	_clear_route_cache()


func _capture_unit_positions() -> void:
	previous_unit_positions.clear()
	previous_unit_tick = sp.state.tick
	for uid in sp.state.units:
		previous_unit_positions[uid] = _unit_world_pos(sp.state.units[uid])


func _unit_world_pos(u: Dictionary) -> Vector2:
	return ORIGIN + (Vector2(float(u["pos"][0]), float(u["pos"][1])) + Vector2(0.5, 0.5)) * CS


func unit_motion_pos(u: Dictionary) -> Vector2:
	var now := _unit_world_pos(u)
	if previous_unit_tick + 1 != sp.state.tick or sp.state.time_stopped():
		return now
	var before: Vector2 = previous_unit_positions.get(int(u["uid"]), now)
	# A pushed or teleported unit should appear at its new location immediately.
	return before.lerp(now, sp.frame_progress()) if before.distance_squared_to(now) <= CS * CS else now


## Pixel-only spacing. The simulation, paths and steps keep the true coordinates.
func unit_screen_pos(u: Dictionary) -> Vector2:
	var raw := unit_motion_pos(u)
	var offset: Vector2 = _visual_separation.get(int(u["uid"]), Vector2.ZERO)
	if offset != Vector2.ZERO and not sp.state.grid.walkable(cell_at(raw + offset)):
		return raw
	return raw + offset


func _advance_visual_separation(delta: float) -> void:
	var centers := {}
	var pockets := {}
	for uid in sp.state.units:
		var u: Dictionary = sp.state.units[uid]
		# Bosses reserve their space but keep fixed anchors for telegraphs.
		if bool(u.get("hidden", false)):
			continue
		var point := unit_motion_pos(u)
		var pocket := cell_at(point)
		centers[uid] = point
		if not pockets.has(pocket):
			pockets[pocket] = []
		pockets[pocket].append(uid)
	for uid in centers:
		var u: Dictionary = sp.state.units[uid]
		var point: Vector2 = centers[uid]
		var pocket := cell_at(point)
		var shift := Vector2.ZERO
		if not bool(u.get("boss", false)) and not bool(u.get("rooted", false)):
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					for other in pockets.get(pocket + Vector2i(dx, dy), []):
						if other == uid:
							continue
						var d: Vector2 = (point - centers[other]) / Vector2(16.0, 11.0)
						var gap := d.length()
						if gap >= 1.0:
							continue
						# Identical positions otherwise have no direction. Reverse the pair
						# deterministically without any RNG draws or facing changes.
						var v := d / gap if gap > 0.035 else Vector2(-1 if int(uid) < int(other) else 1,
							0.4 if (int(uid) + int(other)) % 2 == 0 else -0.4).normalized()
						if gap <= 0.035 and int(uid) > int(other):
							v.y = -v.y
						shift += v * (1.0 - gap)
		var target := (shift.limit_length(1.0) * Vector2(7.5, 5.0))
		if not sp.state.grid.walkable(cell_at(point + target)):
			target = Vector2(target.x, 0.0) if sp.state.grid.walkable(cell_at(point + Vector2(target.x, 0.0))) else Vector2.ZERO
		var old: Vector2 = _visual_separation.get(uid, Vector2.ZERO)
		var next := old.lerp(target, 1.0 - exp(-delta * 14.0))
		if next.length_squared() > 0.04:
			_visual_separation[uid] = next
		else:
			_visual_separation.erase(uid)
	for uid in _visual_separation.keys():
		if not centers.has(uid):
			_visual_separation.erase(uid)


## Visible feedback for state.fx events.
func add_fx(kind: String, target, amount: float) -> void:
	if kind == "hit_direction":
		var units: Dictionary = sp.state.units
		if amount > 0.0 and units.has(target.victim) and units.has(target.source):
			var victim: Dictionary = units[target.victim]
			var axis := unit_screen_pos(victim).direction_to(unit_screen_pos(units[target.source]))
			var push := 1.0 if victim.get("boss", false) else 2.0
			recoils[target.victim] = {"t0": t, "shift": -axis * push}
		return
	if kind in ["strike_unit", "strike_structure"]:
		_begin_strike(target, kind == "strike_structure")
		return
	if kind == "chapel_impact":
		_cast_impacts[target] = int(sp.state.tick)
		return
	if kind == "gear_effect":
		var uid := int(target["uid"])
		var item := str(target["item"])
		if amount > 0.0 and sp.state.units.has(uid) and GEAR_REPEAT.has(item):
			var beat: Dictionary = _gear_beats.get(uid, {})
			var played: Dictionary = beat.get("played", {})
			var busy := t - float(beat.get("t0", -100.0)) < GEAR_SHOW
			var combat_priority: bool = item != "item.healing_moss" and beat.get("item") == "item.healing_moss"
			if t - float(played.get(item, -100.0)) >= float(GEAR_REPEAT[item]) and (not busy or combat_priority):
				played[item] = t
				_gear_beats[uid] = {"item": item, "t0": t, "played": played}
		return
	if kind in ["support_mend", "support_ward"]:
		if amount > 0.0 and sp.state.units.has(target):
			var marks: Dictionary = _support_beats.get(target, {})
			if not marks.has(kind):
				marks[kind] = t
				_support_beats[target] = marks
		return
	if kind == "role_skill_impact":
		var beat: Dictionary = target.duplicate()
		beat["t0"] = t
		_role_beats[int(beat["uid"])] = beat
		return
	if kind == "brann_yield":
		if target is int and sp.state.units.has(target):
			_brann_bows.append({"p": unit_screen_pos(sp.state.units[target]),
				"face": int(facing.get(target, 1)), "t0": t})
		return
	if kind == "echo_haunt":
		_echo_links.append({"from": target["from"], "to": int(target["to"]), "age": 0.0})
		if _echo_links.size() > 32:
			_echo_links.pop_front()
		return
	if kind == "lightning_link":
		var a: Vector2 = (target["from"] + Vector2(0.5, 0.5)) * CS + Vector2(0, -5)
		var b: Vector2 = (target["to"] + Vector2(0.5, 0.5)) * CS + Vector2(0, -5)
		var normal := (b - a).orthogonal().normalized()
		var points := PackedVector2Array([a, a.lerp(b, 0.28) + normal * 3.0, a.lerp(b, 0.55) - normal * 4.0, a.lerp(b, 0.78) + normal * 2.0, b])
		var recipe := str(target["recipe"])
		var col := Color(Defs.RECIPES[recipe]["glow"]) if recipe != "" else Color("f2e46b")
		lightning_links.append({"points": points, "age": 0.0, "color": col})
		if lightning_links.size() > 40:
			lightning_links.pop_front()
		return
	var p := Vector2(-1, -1)
	if target is int and sp.state.units.has(target):
		p = unit_screen_pos(sp.state.units[target])
	elif target is int and kind == "unit_died" and last_pos.has(target):
		p = last_pos[target] + _visual_separation.get(target, Vector2.ZERO)   # already gone from the state
	elif target is int and sp.state.organs.has(target):
		p = organ_rect(target).get_center()
	elif target is Vector2i:
		p = cell_center(target)
	if p.x < 0.0:
		return
	match kind:
		"chime_return", "chime_won", "chime_strike":
			var col := FIRE if kind == "chime_strike" else Kit.VERDIGRIS
			_burst(p, col, 14)
			rings.append({"p": p, "col": col, "age": 0.0, "r": 19.0})
		"unit_hit", "organ_hit":
			if amount <= 0.0:
				return  # A fully absorbed hit must not look like a wound.
			if target is int:
				flash[target] = 0.12
				if kind == "unit_hit" and not (acts.has(target) and str(acts[target]["k"]) == "attack"):
					acts[target] = {"k": "hurt", "t0": t}
				if kind == "unit_hit" and sp.state.units.has(target):
					_foley("hit", str(sp.state.units[target]["def"]), p)
				elif kind == "organ_hit":
					Sfx.play_at("ag/hit_stone", p, -7.0, 0.08)
			var hcol: Color = ANCIENT if kind == "unit_hit" else FIRE
			var big := false
			if kind == "unit_hit" and target is int and sp.state.units.has(target):
				var hu: Dictionary = sp.state.units[target]
				if str(hu.get("team", "")) == "abyss":
					hcol = Color("ff8a7a")   # your creature is hurt
				big = amount >= 18.0 or amount >= 0.3 * float(hu.get("max_hp", 999.0))
				if bool(hu.get("boss", false)) and amount >= 10.0:
					big = true
			elif kind == "organ_hit" and target is int and sp.state.organs.has(target) and str(sp.state.organs[target]["def"]) == "organ.heart":
				add_shake(1.5)   # the Core itself is struck
				big = amount >= 10.0
			var cut := str(sp.state.biome_id) == "biome.catacombs"
			if amount >= 1.0:
				_damage_tag(target, p, amount, hcol, big)
			_burst(p, hcol, 4 if big and cut else (6 if big else 3))
			if big:
				if not cut:
					ritual_motion.add(p, t, hcol)
					rings.append({"p": p, "col": hcol, "age": 0.0, "r": 10.0})
				add_shake(1.0)
		"zero_level":
			floaters.append({"p": p + Vector2(0, -14), "text": "LV %d" % int(amount), "col": SOULS, "age": 0.0})
			_burst(p, SOULS, 10)
		"creature_born", "zero_embodied":
			ritual_motion.add(p, t, Color("b99cff"), true)
		"bone_storm":
			_burst(p, ANCIENT, 16)
		"mind_digest":
			floaters.append({"p": p, "text": "+", "col": MAGIC, "age": 0.0})
			_burst(p, MAGIC, 8)
		"mind_archive", "mind_zero":
			_burst(p, SOULS, 8)
		"mutation", "organ_grow":
			if target is int:
				_burst(p, MAGIC, 8)
		"unit_died", "organ_destroyed":
			_burst(p, STONE_L, 10)
			if kind == "organ_destroyed":
				add_shake(3.0)
				rings.append({"p": p, "col": FIRE, "age": 0.0, "r": 22.0})
			if kind == "unit_died" and target is int and last_def.has(target):
				_foley("death", str(last_def[target]), p)
			if kind == "unit_died" and target is int and last_def.has(target) and _anim_len(str(last_def[target]), "death") > 0.0:
				corpses.append({"guard": guard_stride.has(target), "def": last_art.get(target, last_def[target]), "p": p, "face": int(facing.get(target, 1)), "t0": t})
				_cast_impacts.erase(target)
				guard_stride.erase(target)
				if chime_motion.has(target):
					corpses.back()["chime_row"] = chime_motion[target].row
					chime_motion.erase(target)
		"cmd_seal", "unsealed":
			_burst(p, STONE_L, 10)
		"cmd_regen":
			for uid in sp.state.organs:
				_burst(organ_rect(int(uid)).get_center(), NATURE, 5)
		"lightning":
			bolts.append({"p": p, "age": 0.0})
			_burst(p, Color("f2e46b"), 5)
		"rebirth":
			_burst(p, SOULS, 14)
			floaters.append({"p": p + Vector2(0, -14), "text": "+", "col": SOULS, "age": 0.0})
		"phoenix", "wildfire":
			_burst(p, FIRE, 18)
		"sacrifice":
			_burst(p, Color("ff7a8a"), 14)
		"recipe_discovered":
			_burst(p, TREASURE, 16)
			floaters.append({"p": p + Vector2(0, -16), "text": "*", "col": TREASURE, "age": 0.0})
		"rune_socketed":
			var sockets: Array = sp.state.organs.get(target, {}).get("runes", [])
			if not sockets.is_empty():
				var rune: String = sp.state.runes[sockets.back()].rune
				var hue: Color = RUNE_COL.get(rune, MAGIC)
				_burst(p, hue, 10)
				rings.append({"p": p, "col": hue, "age": 0.0, "r": 16.0, "icon": "icon." + rune})
		"organ_upgraded":
			_burst(p, TREASURE, 12)
			rings.append({"p": p, "col": TREASURE, "age": 0.0, "r": 20.0, "icon": "tier." + str(int(amount))})
		"brand_hit":
			_burst(p, FIRE, 20)
			rings.append({"p": p, "col": Kit.BRASS, "age": 0.0, "r": 17.0})
		"cloud_hit":
			_burst(p, Color("71edba"), 14)
			rings.append({"p": p, "col": Color("71edba"), "age": 0.0, "r": 15.0})
		"offshoots":
			if sp.state.units.has(target) and str(sp.state.units[target]["def"]) == Obsidian.HUNGER:
				_burst(p, Color("f1c182"), 15)
				rings.append({"p": p, "col": Color("c4e882"), "age": 0.0, "r": 19.0})
		"spore_burst":
			_burst(p, Color("9fd46a"), 16)
		"branch_taken":
			_burst(p, TREASURE, 12)
			pillars.append({"p": p, "col": TREASURE, "age": 0.0, "len": 0.9})
		"boss_arrives":
			add_shake(6.0)
			rings.append({"p": p, "col": FIRE, "age": 0.0, "r": 40.0})
		"boss_slain":
			add_shake(8.0)
			_burst(p, TREASURE, 30)
			rings.append({"p": p, "col": Color("fff3c4"), "age": 0.0, "r": 60.0})
			pillars.append({"p": p, "col": Color("fff3c4"), "age": 0.0, "len": 1.4})
		"creature_level":
			_burst(p, Color("e7b85f") if amount < 5.0 else Color("c79be8"), 18)
			pillars.append({"p": p, "col": Color("ffd27a"), "age": 0.0, "len": 0.9})
			floaters.append({"p": p + Vector2(0, -20), "text": Loc.t("Level %d") % int(amount), "col": Color("ffd27a"), "age": 0.0})
		"loot":
			var ids: Array = Defs.ITEMS.keys()
			var iid: String = str(ids[int(amount)]) if int(amount) >= 0 and int(amount) < ids.size() else ""
			if iid != "":
				var rc: Color = RARITY_COL.get(str(Defs.ITEMS[iid]["rarity"]), Color.WHITE)
				_burst(p, rc, 16)
				var drop := {"p": p + Vector2(0, -14), "text": "+ " + Loc.t(str(Defs.ITEMS[iid]["name"])), "col": rc, "age": 0.0}
				var icon := Kit.gear_icon(iid)
				if icon != null:
					drop["loot_icon"] = icon
				floaters.append(drop)
		"equip":
			_burst(p, Color("e7b85f"), 8)
		"skill":   # Design 6.4: a line's ability fires — its name rises over the creature
			if target is int and sp.state.units.has(target):
				var caster: Dictionary = sp.state.units[target]
				var sk: Dictionary = sp.creatures.skill_of(caster)
				if str(sp.state.phase) == "wave" and str(caster["team"]) == "abyss" and sk.get("kind") in ["mend", "ward"]:
					return   # The marks on the actual recipients are more useful than overlapping cast names.
				if not sk.is_empty():
					var col: Color = SKILL_COL.get(str(sk["kind"]), TREASURE)
					if sk["kind"] in ["frost_lock", "ember_splash"]:
						col = Color("a6e8f4") if sk["kind"] == "frost_lock" else Color("f6ae66")
					if sk["kind"] not in ["ember_splash", "frost_lock", "corrosive_bite", "storm_arc", "mimic_lure", "mimic_snap", "wisp_vigil", "wisp_clear", "skull_far_toll", "skull_break_press", "reaper_gather", "reaper_hook", "thrall_anchor", "thrall_flood", "puff_clear", "puff_bloom", "lamp_shutter", "lamp_shutter_hit", "lamp_crossfire", "sal_quench", "sal_dart", "crystal_stitch", "crystal_shatter", "echo_courier", "echo_rank", "ren_guard", "ren_sentence"]:  # Painted clips carry their own debris.
						_burst(p, col, 14)
					if sk["kind"] in ["corrosive_bite", "storm_arc"] and _mineral_caption_crowded(caster):
						return  # Impact and damage numbers already identify the targets.
					var label_y := -34.0 if _role_beats.has(target) else -18.0
					floaters.append({"p": p + Vector2(0, label_y), "text": Loc.t(str(sk["name"])), "col": col, "age": 0.0})
		"fusion":
			_burst(p, MAGIC, 22)
			floaters.append({"p": p + Vector2(0, -16), "text": "+", "col": MAGIC, "age": 0.0})
		"void_pull":
			_burst(p, Color("8a5cff"), 20)
		"symbiont_bite":
			_burst(p, Color("7fd18b"), 8)
		"gene_boost":
			_burst(p, TREASURE, 10)
			floaters.append({"p": p + Vector2(0, -14), "text": "+", "col": TREASURE, "age": 0.0})
		"sabotage":
			_burst(p, FIRE, 14)
			floaters.append({"p": p + Vector2(0, -12), "text": "!", "col": FIRE, "age": 0.0})
			Sfx.play_at("ag/hit_stone", p, -2.0, 0.1)
		"turret_shot":
			if target is Vector2i:
				var gun: int = sp.state.grid.organ_at(target)
				if gun >= 0:
					machine_recoil[gun] = t
			if sp.state.units.has(int(amount)):
				shots.append({"a": p + Vector2(0, -8), "b": unit_screen_pos(sp.state.units[int(amount)]) + Vector2(0, -5), "age": 0.0})
				Sfx.play_at("ag/swing_light", p, -8.0, 0.15)
		"shot":
			var to_uid := int(amount)
			if sp.state.units.has(to_uid):
				shots.append({"a": p + Vector2(0, -6), "b": unit_screen_pos(sp.state.units[to_uid]) + Vector2(0, -5), "age": 0.0})
		"water_pulse":
			bolts.append({"p": p, "age": 0.0})
			_burst(p, Color("c9f6fb"), 14)
			Sfx.play_at("ag/zap", p, -3.0, 0.1)
		"flooded":
			_burst(p, SOULS, 12)
			Sfx.play_at("ag/splash", p, -3.0, 0.1)
		"surge_warn", "false_order":
			_burst(p, Color("c9f6fb"), 10)
			Sfx.play_at("ag/zap", p, -8.0, 0.1)
		"rune_carried":
			var origin := int(amount)
			if sp.state.organs.has(origin) and sp.state.units.has(target):
				var at := organ_rect(origin).get_center()
				_rune_flights.append({"from": at, "to": int(target), "age": 0.0})
		"rune_stolen", "sample_hit":
			_burst(p, MAGIC, 14)
			floaters.append({"p": p + Vector2(0, -14), "text": "-", "col": MAGIC, "age": 0.0})
			Sfx.play_at("ag/hit_metal", p, -6.0, 0.1)
		"rune_escaped":
			_burst(p, Color("f1a381"), 10)
		"rune_back":
			_burst(p, MAGIC, 12)
			floaters.append({"p": p + Vector2(0, -14), "text": "+", "col": MAGIC, "age": 0.0})
		"lockdown":
			_burst(p, FIRE, 12)
		"song":
			_burst(p, SOULS, 18)
			Sfx.play_at("ag/hit_wisp", p if p.x >= 0.0 else cell_center(sp.organs.cells_of(sp.organs.heart_uid())[0]), 0.0, 0.3)
		"vault":
			_burst(p, Color("e8c86a"), 26)
			floaters.append({"p": p + Vector2(0, -14), "text": "!", "col": Color("ff8a5a"), "age": 0.0})
			Sfx.play_at("ag/hit_metal", p, 2.0, 0.2)
		"shrine":
			_burst(p, Color("b48cff"), 22)
			floaters.append({"p": p + Vector2(0, -14), "text": "+1", "col": Color("b48cff"), "age": 0.0})
			Sfx.play_at("ag/hit_wisp", p, 0.0, 0.2)
		"trap":
			_burst(p, Color("ff9a4a"), 6)
			Sfx.play_at("ag/hit_metal", p, -6.0, 0.15)
		"sunburst":
			_burst(p, Color("fff4c8"), 26)
			Sfx.play_at("ag/hit_wisp", p, 2.0, 0.2)
		"rewrite_warn":
			_burst(p, SecretArt.REWRITE, 10)
		"rewrite":
			_burst(p, SecretArt.INFECT, 22)
			rings.append({"p": p, "col": SecretArt.REWRITE, "age": 0.0, "r": float(Defs.BOSSES[Obsidian.VOSS]["rewrite"]["radius"]) * CS / 1.3})
			Sfx.play_at("ag/death_slime", p, -2.0, 0.2)
		"mirrored":
			_burst(p, SecretArt.COPY, 16)
			rings.append({"p": p, "col": SecretArt.COPY, "age": 0.0, "r": 19.0})
			Sfx.play_at("ag/death_wisp", p, -2.0, 0.2)
		"drill_breach", "drill_bore":
			_burst(p, FIRE, 20)
			Sfx.play_at("ag/death_stone", p, 0.0, 0.2)
		"drill_jammed":
			_burst(p, Color("ffe6a0"), 20)
			Sfx.play_at("ag/hit_metal", p, 0.0, 0.2)
		"drill_warn", "dawn_warn":
			_burst(p, Color("ffe6a0"), 10)
		"dawnlight":
			_burst(p, Color("fff4c8"), 26)
			Sfx.play_at("ag/hit_wisp", p, 0.0, 0.2)
		"chorus_hold":
			_burst(p, MAGIC, 12)
		"seized":
			_burst(p, MAGIC, 14)
			Sfx.play_at("ag/death_wisp", p, -6.0, 0.15)
		"named":
			_burst(p, Color("f0e4ff"), 16)
			floaters.append({"p": p + Vector2(0, -14), "text": "+", "col": Color("f0e4ff"), "age": 0.0})
			Sfx.play_at("ag/hit_wisp", p, -2.0, 0.1)
		"released":
			_burst(p, MAGIC, 6)
		"mass_seize", "echoes":
			_burst(p, MAGIC, 20)
			Sfx.play_at("ag/death_wisp", p, -2.0, 0.3)
		"note_taken", "notes_ring":
			_burst(p, SOULS, 12)
			Sfx.play_at("ag/death_wisp", p, -2.0, 0.2)
		"quenched":
			_burst(p, SOULS, 12)
			Sfx.play_at("ag/splash", p, -6.0, 0.1)
		"vent_flare", "eruption":
			_burst(p, FIRE, 16)
			Sfx.play_at("ag/death_stone", p, -8.0, 0.2)
		"erupt_warn":
			_burst(p, FIRE, 10)
		"pump_seized":
			_burst(p, SOULS, 16)
			floaters.append({"p": p + Vector2(0, -14), "text": "+", "col": SOULS, "age": 0.0})
		"boss_phase":
			if sp.state.units.has(target):
				phase_changes[target] = t
				_burst(p, CAST_COLORS.get(sp.state.units[target].def, Kit.BRASS), 12)
			if amount == 3.0 and target is int and sp.state.units.has(target) and str(sp.state.units[target]["def"]) == Obsidian.KASSIAN:
				discarded_helms.append({"p": p, "dir": -int(facing.get(target, 1)), "t0": t})
		"boss_arrives":
			_burst(p, TREASURE, 24)
	if floaters.size() > 60:
		floaters.pop_front()


func add_shake(amount: float) -> void:
	shake = minf(10.0, maxf(shake, amount) + amount * 0.25)


func _burst(p: Vector2, col: Color, n: int) -> void:
	for i in n:
		var a := TAU * float(i) / float(n) + t
		sparks.append({"p": p, "col": col, "age": 0.0, "v": Vector2.from_angle(a) * (14.0 + float(i % 3) * 6.0)})
	if sparks.size() > 240:
		sparks = sparks.slice(sparks.size() - 240)


## Advance from rendered travel, not the clock: a blocked golem doesn't tread or stomp in place.
func _advance_golem_stride(u: Dictionary, p: Vector2, before: Vector2) -> void:
	var uid := int(u["uid"])
	var travel := p.distance_to(before)
	if sp.state.time_stopped():
		return
	if (u["path"] as Array).is_empty() or acts.has(uid) or travel > CS:
		_golem_stride.erase(uid)
		return
	if travel <= 0.0001:
		return
	var from := float(_golem_stride.get(uid, 0.0))
	var to := from + travel
	var next_contact := (floorf(from / GOLEM_STEP_PX) + 1.0) * GOLEM_STEP_PX
	if to >= next_contact:
		var side := -1 if int(next_contact / GOLEM_STEP_PX) % 2 == 1 else 1
		var contact := before.lerp(p, (next_contact - from) / travel)
		_golem_dust.append({"uid": uid, "p": contact + Vector2(side * 4.0 * int(facing.get(uid, 1)), 5), "t0": t})
		Sfx.play_at("ag/step", p, -8.0, 0.08)
	_golem_stride[uid] = fposmod(to, 2.0 * GOLEM_STEP_PX)


func _advance_ooze_stride(u: Dictionary, travel: float) -> void:
	var uid := int(u["uid"])
	if sp.state.time_stopped():
		return
	if (u["path"] as Array).is_empty() or acts.has(uid) or travel > CS:
		_ooze_stride.erase(uid)
	elif travel > 0.0001:
		_ooze_stride[uid] = fposmod(float(_ooze_stride.get(uid, 0.0)) + travel, OOZE_CYCLE_PX)


func _ooze_frame(uid: int) -> int:
	if not _ooze_stride.has(uid):
		return 0
	var phase := float(_ooze_stride[uid]) / OOZE_CYCLE_PX
	# Gather, push, stretch forward along the ground, then settle.
	if phase < 0.32:
		return 1
	if phase < 0.45:
		return 0
	return 3 if phase < 0.83 else 2


static func _wisp_hover(clock: float, uid: int, moving: bool) -> float:
	# The silhouette stays off the ground in both loops, with a steadier glide in travel.
	var wave := sin(clock * 4.2 + float(uid) * 0.63)
	return -4.0 + wave * (0.8 if moving else 1.55)


func _draw_golem_dust(visible_world: Rect2) -> void:
	for dust in _golem_dust:
		var p: Vector2 = dust["p"]
		if not visible_world.has_point(p):
			continue
		var k := clampf((t - float(dust["t0"])) / GOLEM_DUST_TIME, 0.0, 1.0)
		for i in [-1, 0, 1]:
			var drift := Vector2(float(i) * (1.0 + 3.0 * k), -k * (1.0 if i != 0 else 2.0))
			draw_rect(Rect2(_snap_sprite(p + drift), Vector2.ONE), Color("aa9680", 0.68 * (1.0 - k)))


func _process(delta: float) -> void:
	t += delta
	for uid in phase_changes.keys():
		if not sp.state.units.has(uid) or t - float(phase_changes[uid]) >= PHASE_TIME:
			phase_changes.erase(uid)
	for uid in recoils.keys():
		if t - float(recoils[uid].t0) >= 0.14:
			recoils.erase(uid)
	for uid in strike_trails.keys():
		if t - float(strike_trails[uid].t0) >= float(strike_trails[uid].duration):
			strike_trails.erase(uid)
	for uid in _role_beats.keys():
		if t - float(_role_beats[uid]["t0"]) >= AlliedArt.LENGTH:
			_role_beats.erase(uid)
	for uid in _support_beats.keys():
		var marks: Dictionary = _support_beats[uid]
		for kind in marks.keys():
			if t - float(marks[kind]) >= SUPPORT_MARK_TIME:
				marks.erase(kind)
		if marks.is_empty() or not sp.state.units.has(uid):
			_support_beats.erase(uid)
	for uid in _gear_beats.keys():
		if not sp.state.units.has(uid) or t - float(_gear_beats[uid]["t0"]) > 2.5:
			_gear_beats.erase(uid)
	for flight in _rune_flights:
		flight["age"] = float(flight["age"]) + delta
	_brann_bows = _brann_bows.filter(func(b): return t - float(b["t0"]) < SeekerArt.YIELD_TIME)
	_rune_flights = _rune_flights.filter(func(f): return float(f["age"]) < 0.36)
	ritual_motion.advance(t)
	if not _golem_dust.is_empty():
		_golem_dust = _golem_dust.filter(func(d): return t - float(d["t0"]) < GOLEM_DUST_TIME)
	for f in floaters:
		f["age"] = float(f["age"]) + delta
	floaters = floaters.filter(func(f): return float(f["age"]) < (DAMAGE_FLOATER_TIME if f.has("damage_uid") else 1.0))
	for pl in pillars:
		pl["age"] = float(pl["age"]) + delta
	pillars = pillars.filter(func(pl): return float(pl["age"]) < float(pl["len"]))
	for rg in rings:
		rg["age"] = float(rg["age"]) + delta
	rings = rings.filter(func(rg): return float(rg["age"]) < 0.4)
	shake = maxf(0.0, shake - delta * maxf(6.0, shake * 4.0))
	for s in sparks:
		s["age"] = float(s["age"]) + delta
		s["p"] = (s["p"] as Vector2) + (s["v"] as Vector2) * delta
	sparks = sparks.filter(func(s): return float(s["age"]) < 0.45)
	for sh in shots:
		sh["age"] = float(sh["age"]) + delta
	shots = shots.filter(func(sh): return float(sh["age"]) < 0.2)
	for gun in machine_recoil.keys():
		if t - float(machine_recoil[gun]) >= 0.25:
			machine_recoil.erase(gun)
	for b in bolts:
		b["age"] = float(b["age"]) + delta
	bolts = bolts.filter(func(b): return float(b["age"]) < 0.2)
	for link in lightning_links:
		link["age"] += delta
	lightning_links = lightning_links.filter(func(link): return float(link["age"]) < 0.24)
	for link in _echo_links:
		link["age"] += delta
	_echo_links = _echo_links.filter(func(link): return float(link["age"]) < 0.55)
	for k in flash.keys():
		flash[k] = float(flash[k]) - delta
		if float(flash[k]) <= 0.0:
			flash.erase(k)
	if sp != null and sp.state != null:
		_charged = MinesArt.charge(sp)
		_refresh_labs_map()
		_ash_map = AshArt.snapshot(sp)
		_crystal_map = CrystalArt.snapshot(sp)
		_refresh_nerve()
		_chorus_bosses = ChorusArt.snapshot(sp)
		_guardians.clear()
		for gu in sp.bosses.bosses():
			var u: Dictionary = sp.state.units[gu]
			if str(u["def"]) == Obsidian.GUARDIAN:
				_guardians[gu] = {"notes": sp.bosses.notes_of(gu), "cast": GuardianArt.cast(u)}
		_eruptions.clear()
		for boss_id in sp.bosses.bosses():
			var eruption := AshArt.eruption(sp, sp.state.units[boss_id])
			if not eruption.is_empty():
				_eruptions[boss_id] = eruption
		_keeper_casts.clear()
		if sp.water.active():
			for boss_id in sp.bosses.bosses():
				var cast: Dictionary = sp.bosses.keeper_warnings(sp.state.units[boss_id])
				if not cast.is_empty():
					_keeper_casts[boss_id] = cast
		_advance_visual_separation(delta)
		for uid in sp.state.units:
			var p := unit_motion_pos(sp.state.units[uid])
			if last_pos.has(uid):
				var dx: float = p.x - float(last_pos[uid].x)
				if absf(dx) > 0.05 and not strike_trails.has(uid):
					facing[uid] = -1 if dx < 0.0 else 1
			var before: Vector2 = last_pos.get(uid, p)
			last_pos[uid] = p
			var u: Dictionary = sp.state.units[uid]
			last_def[uid] = str(u["def"])
			last_art[uid] = Obsidian.form_art(u)
			if last_def[uid] == Obsidian.KASSIAN:
				last_art[uid] = Obsidian.BARE if bool(u.get("unhelmed", false)) else Obsidian.KASSIAN
			var chime_row := 3 if u.get("chime_shadow", false) or u.has("wolf_rank") else Kit.CHIME_ROWS.find(last_art[uid])
			if SecretArt.child(u) or u.has("bell_slot") or (last_art[uid] in Kit.CHIME_GROUPS[1] and sp.state.biome_id != "biome.catacombs"):
				chime_row = -1
			if chime_row >= 0:
				if not chime_motion.has(uid):
					chime_motion[uid] = {"row": chime_row, "distance": 0.0}
				chime_motion[uid].row = chime_row
				chime_motion[uid].distance = fposmod(float(chime_motion[uid].distance) + before.distance_to(p), 16.0)
			else:
				chime_motion.erase(uid)
			if u.has("bell_slot"):
				guard_stride[uid] = fposmod(float(guard_stride.get(uid, 0.0)) + before.distance_to(p), 16.0)
			if str(u["def"]) == STONE_GOLEM:
				_advance_golem_stride(u, p, before)
			elif str(u["def"]) == OOZE:
				_advance_ooze_stride(u, p.distance_to(before))
			elif not (u["path"] as Array).is_empty() and MATERIAL.get(str(u["def"]), "") not in ["slime", "wisp"]:
				var ph := int(t * 3.0 + float(uid) * 0.5)   # a footstep every ~1/3 s while walking
				if ph != int(_steps.get(uid, ph)):
					_foley("step", str(u["def"]), p)
				_steps[uid] = ph
		for uid in _ooze_stride.keys():
			if not sp.state.units.has(uid):
				_ooze_stride.erase(uid)
		for uid in _golem_stride.keys():
			if not sp.state.units.has(uid):
				_golem_stride.erase(uid)
		for uid in acts.keys():
			if not sp.state.units.has(uid) or t - float(acts[uid]["t0"]) > _anim_len(str(last_def.get(uid, "")), str(acts[uid]["k"])):
				acts.erase(uid)
		corpses = corpses.filter(func(c): return t - float(c["t0"]) < _anim_len(str(c["def"]), "death") + 1.5)
		if last_def.size() > 400:   # forget long-dead units
			for uid in last_def.keys():
				if not sp.state.units.has(uid):
					chime_motion.erase(uid)
					last_def.erase(uid)
					last_art.erase(uid)
					last_pos.erase(uid)
	discarded_helms = discarded_helms.filter(func(h): return t - float(h["t0"]) < 1.15)
	queue_redraw()


static func _shade(c: Vector2i) -> int:
	return abs(hash(c)) % 1000


# ------------------------------------------------------------------ drawing

## Brass dowels and dark seams are part of the relocated hall, not UI marks.
func _draw_rift_annex(g) -> void:
	var ri := int(sp.state.expedition.get("annex_room", -1))
	if ri < 0 or ri >= g.rooms.size():
		return
	var receiving: Rect2i = g.rooms[ri]
	var room: Rect2i = sp.state.expedition.get("annex_footprint", receiving)
	for edge in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var horizontal: bool = edge.y != 0
		for i in range(room.size.x if horizontal else room.size.y):
			var c := room.position
			c += Vector2i(i, 0 if edge.y < 0 else room.size.y - 1) if horizontal else Vector2i(0 if edge.x < 0 else room.size.x - 1, i)
			if not g.is_floor(c):
				continue
			# The stone joint is inside the transferred slab. A walkway around it
			# must not erase the joint or look like a new enclosing wall.
			var mid := cell_center(c) + Vector2(edge) * 6.0
			var along := Vector2(1, 0) if horizontal else Vector2(0, 1)
			draw_line(mid - along * 7.0, mid + along * 7.0, Color("211921"), 3)
			draw_line(mid - along * 6.0, mid + along * 6.0, Color("96704a"), 1)
			draw_rect(Rect2(mid - Vector2.ONE, Vector2(2, 2)), Color("d2ac70"))


var _lit_windows: Array[Vector2i] = []


func _draw() -> void:
	_lit_windows.clear()
	if sp == null or sp.state == null or sp.state.grid == null:
		return
	var g = sp.state.grid
	var camera := get_viewport().get_camera_2d()
	draw_zoom = camera.zoom.x if camera != null else 1.0
	var world_bounds := (get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()).grow(CS * 3.0)
	# Paint to the screen edge, not to the rectangular limits of the generator.
	draw_rect(world_bounds, biome_void(_pack_set()))
	var first := cell_at(world_bounds.position).clamp(Vector2i.ZERO, Vector2i(g.w, g.h))
	var last := (cell_at(world_bounds.end) + Vector2i.ONE).clamp(Vector2i.ZERO, Vector2i(g.w, g.h))
	for y in range(first.y, last.y):
		for x in range(first.x, last.x):
			_draw_cell(g, Vector2i(x, y))
	if _pack_set() == "":
		for y in range(first.y, last.y):
			for x in range(first.x, last.x):
				_draw_wall_face(g, Vector2i(x, y))
	Atmosphere.paint(self, g, str(sp.state.biome_id), world_bounds, CS, t, draw_zoom, show_network or show_reach)
	for window in _lit_windows:
		var face := Rect2(ORIGIN + Vector2(window) * CS, Vector2(CS, CS))
		Atmosphere.wall_lamp(self, g, window, face, Color("57e3d6"), 0.28, show_network or show_reach)
	_draw_decor(g, first, last)
	_draw_halls(g)
	_draw_rift_annex(g)
	_draw_channels(g)
	for e in g.entrances:
		_draw_entrance(e)
	_draw_route()
	_draw_roots_plan()
	_draw_spores_plan()
	_draw_water_plan()
	_draw_keeper_zones()
	_draw_quarantine()
	_draw_drill_plan()
	_draw_boss_warnings()
	_draw_starlight()
	_draw_song_marks()
	_draw_fire()
	_draw_crystal_range()
	_draw_guardian_links()
	_draw_chorus_links()
	# structures and units sorted by depth so lower ones overlap upper ones (3/4 view)
	_draw_corpses()
	_draw_golem_dust(world_bounds)
	var items: Array = []
	for uid in sp.state.organs:
		items.append([organ_rect(int(uid)).end.y, 0, int(uid)])
	for uid in sp.state.units:
		items.append([unit_screen_pos(sp.state.units[uid]).y + 6.0, 1, int(uid)])
	items.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[2] < b[2]))
	_plates.clear()
	for it in items:
		if it[1] == 0:
			_draw_organ(int(it[2]))
		else:
			_draw_unit(sp.state.units[it[2]])
	_draw_strikes(world_bounds)
	_draw_phase_changes(world_bounds)
	_draw_marks()
	_draw_discarded_helms()
	for uid in sp.bosses.bosses():
		var boss: Dictionary = sp.state.units[uid]
		if str(boss["def"]) == Obsidian.KASSIAN:
			_draw_executioner_warning(boss)
		elif str(boss["def"]) == Obsidian.HUNGER:
			_draw_hunger_warning(boss)
		elif str(boss["def"]) == Obsidian.MOTHER:
			_draw_cloud_warning(boss)
	_draw_garrisons(g)
	_draw_lesson_target()
	if str(sp.state.biome_id) == "biome.labs":   # old lamps: now and then the whole hall blinks
		var fl := fmod(t * 0.37, 7.0)
		if fl < 0.08 or (fl > 0.16 and fl < 0.2):
			draw_rect(Rect2(Vector2(-4000, -4000), Vector2(8000, 8000)), Color(0.0, 0.0, 0.02, 0.22))
	for sh in shots:   # a bolt of cold light with a short trail
		var k := clampf(float(sh["age"]) / 0.18, 0.0, 1.0)
		var a: Vector2 = sh["a"]
		var b: Vector2 = sh["b"]
		var head := a.lerp(b, k)
		var tail := a.lerp(b, maxf(0.0, k - 0.25))
		draw_line(tail.floor(), head.floor(), Color(SOULS, 0.55), 1.0)
		draw_rect(Rect2(head.floor() - Vector2(1, 1), Vector2(2, 2)), Color("e8fbff"))
	_draw_minds()
	_draw_network(g)
	if show_network and cut_cell.x >= 0:
		var target := Rect2(cell_center(cut_cell) - Vector2(8, 8), Vector2(16, 16)).grow(-1)
		draw_rect(target, Color("ff8273", 0.25))
		draw_rect(target, Color("ff9b87"), false, 1.4)
		draw_line(target.position, target.end, Color("ff9b87"), 1.0)
	_draw_reach(g)
	_draw_drill_sites(world_bounds)
	_draw_ghost(g)
	for link in lightning_links:
		var alpha: float = 1.0 - link["age"] / 0.24
		draw_polyline(link["points"], Color(link["color"], alpha * 0.55), 4.0)
		draw_polyline(link["points"], Color(link["color"].lightened(0.65), alpha), 1.5)
	for b in bolts:
		var bp: Vector2 = (b["p"] as Vector2).floor()
		var pts := PackedVector2Array([bp + Vector2(0, -24), bp + Vector2(3, -16), bp + Vector2(-2, -10), bp + Vector2(2, -4), bp])
		draw_polyline(pts, Color("fff6b0", 1.0 - float(b["age"]) * 5.0), 1.0)
	for s in sparks:
		var c: Color = s["col"]
		c.a = 1.0 - float(s["age"]) / 0.45
		draw_rect(Rect2((s["p"] as Vector2).floor(), Vector2(1, 1)), c)
	for uid in _keeper_casts:
		_draw_keeper_badges(int(uid))
	_draw_rune_tracking()
	_draw_vent_badges()
	_draw_eruption_badges()
	_draw_crystal_signs()
	_draw_guardian_signs()
	_draw_nerve_signs()
	_draw_chorus_signs()
	_draw_jam_structures()
	_draw_sunburst_signs()
	_draw_role_impacts()
	_draw_support_marks(world_bounds)
	_draw_gear_marks(world_bounds.grow(-CS * 3.0))
	_draw_rewrite_signs()
	_draw_brann_bows()
	_draw_health_plates()
	var font := Kit.pixel_font()   # 8 px grid: crisp at any integer zoom
	for rg in rings:
		var k := float(rg["age"]) / 0.4
		var rc: Color = rg["col"]
		if rg.has("icon"):
			var at := (Vector2(rg.p) - Vector2(8, 24 + 14 * k)).round()
			draw_texture_rect(Kit.tex(rg.icon), Rect2(at, Vector2(16, 16)), false, Color(1, 1, 1, minf(1, 3 * (1 - k))))
		draw_arc(rg["p"], float(rg["r"]) * (0.3 + k), 0.0, TAU, 24, Color(rc, 0.8 * (1.0 - k)), 1.5 if float(rg["r"]) < 30.0 else 3.0)
	for pl in pillars:
		var k := float(pl["age"]) / float(pl["len"])
		var pc: Color = pl["col"]
		var hgt := 40.0 * minf(1.0, k * 4.0)
		var wid := 6.0 * (1.0 - k) + 1.0
		var base: Vector2 = (pl["p"] as Vector2) + Vector2(0, 6)
		draw_rect(Rect2(base.x - wid, base.y - hgt, wid * 2.0, hgt), Color(pc, 0.35 * (1.0 - k)))
		draw_rect(Rect2(base.x - wid * 0.4, base.y - hgt, wid * 0.8, hgt), Color(Color.WHITE, 0.5 * (1.0 - k)))
		draw_arc(base, 8.0 + k * 6.0, 0.0, TAU, 20, Color(pc, 0.7 * (1.0 - k)), 1.0)
	ritual_motion.draw(self, t, world_bounds)
	for f in floaters:
		var col: Color = f["col"]
		col.a = 1.0 - float(f["age"])
		if f.has("damage_uid"):
			col.a = 1.0 - smoothstep(0.35, DAMAGE_FLOATER_TIME, float(f["age"]))
			_draw_damage_tag(font, f, col)
			continue
		var big := bool(f.get("big", false))
		var fsz := 8
		if big:
			fsz = 16 if float(f["age"]) > 0.08 else 24   # pops in large, settles
		var rise := 14.0 * float(f["age"]) if not big else 8.0 * float(f["age"])
		var fp: Vector2 = ((f["p"] as Vector2) + Vector2(-4 - (4 if big else 0), -rise)).floor()
		if f.has("loot_icon"):
			# Native pixel size; don't tint the illustration with the rarity colour.
			_draw_gear_sprite(f["loot_icon"], fp + Vector2(-18, -12), col.a)
		draw_string(font, fp + Vector2(1, 1), str(f["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0, 0, 0, col.a * 0.8))
		draw_string(font, fp, str(f["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)


## Fold nearby ordinary hits against the same target into one short total.
## Keep a heavy hit prominent and claim an open lane if a neighbour already has a plaque.
func _damage_tag(uid: int, point: Vector2, amount: float, color: Color, big: bool) -> void:
	var font := Kit.pixel_font()
	var left: bool = recoils.has(uid) and float(recoils[uid].t0) == t and recoils[uid].shift.x < -0.25
	var tag := {"damage_uid": uid, "left": left, "p": point + Vector2(0, -8), "text": str(roundi(amount)),
		"amount": amount, "col": color, "age": 0.0, "big": big, "lane": Vector2.ZERO}
	var claims: Array[Rect2] = []
	for i in range(floaters.size() - 1, -1, -1):
		var other: Dictionary = floaters[i]
		if not other.has("damage_uid"):
			continue
		if int(other["damage_uid"]) == uid:
			if not bool(other["big"]) and not big and float(other["age"]) <= DAMAGE_MERGE_TIME:
				other["left"] = left
				other["amount"] = float(other["amount"]) + amount
				other["text"] = str(roundi(float(other["amount"])))
				if not _place_damage_tag(font, other, i):
					floaters.remove_at(i)  # A larger total no longer fits beside the other plaques.
				return
			elif bool(other["big"]) and not big and float(other["age"]) < 0.30:
				return
			floaters.remove_at(i)
		else:
			claims.append(_damage_rect(font, other).grow(1.0))
	if _claim_damage_lane(font, tag, claims) or (big and _make_room_for_major_hit(font, tag)):
		floaters.append(tag)


func _place_damage_tag(font: Font, tag: Dictionary, index: int) -> bool:
	var claims: Array[Rect2] = []
	for i in floaters.size():
		if i != index and floaters[i].has("damage_uid"):
			claims.append(_damage_rect(font, floaters[i]).grow(1.0))
	return _claim_damage_lane(font, tag, claims)


func _claim_damage_lane(font: Font, tag: Dictionary, claims: Array[Rect2]) -> bool:
	var prior: Vector2 = tag["lane"]
	for offset in [prior, Vector2.ZERO, Vector2(0, -13), Vector2(0, 13), Vector2(-24, 0), Vector2(21, 0),
			Vector2(-24, -13), Vector2(21, -13), Vector2(0, -26), Vector2(0, 26)]:
		tag["lane"] = offset
		var candidate := _damage_rect(font, tag)
		if not claims.any(func(rect): return rect.intersects(candidate)):
			return true
	tag["lane"] = prior
	return false


## A major blow may reclaim its natural side from minor labels, never from another major hit.
func _make_room_for_major_hit(font: Font, tag: Dictionary) -> bool:
	var rect := _damage_rect(font, tag)
	var discard: Array[int] = []
	for i in range(floaters.size() - 1, -1, -1):
		var other: Dictionary = floaters[i]
		if not other.has("damage_uid") or not rect.intersects(_damage_rect(font, other).grow(1.0)):
			continue
		if bool(other["big"]):
			return false
		discard.append(i)
	for i in discard:
		floaters.remove_at(i)
	return true

func _damage_rect(font: Font, f: Dictionary) -> Rect2:
	var point: Vector2 = f["p"]
	var lane: Vector2 = f["lane"]
	var sz := 10 if bool(f["big"]) else 8
	var width := ceilf(font.get_string_size(f["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x)
	var side := -11.0 - width if f.get("left", false) else 11.0
	var at := (point + lane + Vector2(side, 3.0 - float(f["age"]) * 11.0)).floor()
	return Rect2(at - Vector2(3.0, sz - 1.0), Vector2(width + 6.0, sz + 2.0))


func _draw_damage_tag(font: Font, f: Dictionary, color: Color) -> void:
	var sz := 10 if bool(f["big"]) else 8
	var plaque := _damage_rect(font, f)
	draw_rect(plaque, Color("161821", color.a * 0.93))
	draw_rect(Rect2(plaque.position, Vector2(1.0, plaque.size.y)), Color(color, color.a * 0.8))
	draw_string(font, plaque.position + Vector2(3.0, sz - 1.0), f["text"], HORIZONTAL_ALIGNMENT_LEFT, -1.0, sz, color)


func _impact_color(uid: int, mod: Color) -> Color:
	if not flash.has(uid):
		return mod
	if str(sp.state.biome_id) != "biome.catacombs":
		return Color(2.4, 2.4, 2.4, mod.a)
	# A brief luminance change keeps ink outlines and equipment colors visible.
	var lift := 1.0 + 0.25 * clampf(float(flash[uid]) / 0.12, 0.0, 1.0)
	return Color(mod.r * lift, mod.g * lift, mod.b * lift, mod.a)


func _tile(id: String, r: Rect2, mod := Color.WHITE) -> void:
	var tx := tex(id)
	if tx != null:
		draw_texture_rect(tx, r, false, mod)
	else:
		draw_rect(r, STONE)


## Tile set prefix of the current biome ("" = Catacombs stone, "roots." = Root Passages).
func _tiles() -> String:
	var p := str(Defs.BIOMES.get(str(sp.state.biome_id), {}).get("tiles", ""))
	return "" if p == "" else p + "."


## Pack tile set for this biome ("" when the pack art is not imported).
func _pack_set() -> String:
	var b := str(sp.state.biome_id)
	var name := "stone"
	if b == "biome.catacombs":
		return "obsidian"
	if b == "biome.roots":
		return "roots"
	if b == "biome.fungal":
		return "fungal"
	if b == "biome.mines":
		return "mines"
	if b == "biome.labs":
		return "labs"
	if b == "biome.ash":
		return "ash"
	if b == "biome.crystal":
		return "crystal"
	if b == "biome.nerve":
		return "nerve"
	if b == "biome.drill":
		return "dawn_drill"
	elif b == "biome.core":
		return "primordial"
	return name if tex("tile.%s.wall_top0" % name) != null else ""


func _biome_atlas(tag: String) -> Texture2D:
	match tag:
		"fungal": return FUNGAL_ATLAS
		"mines": return MINES_ATLAS
		"labs": return LABS_ATLAS
		"ash": return ASH_ATLAS
		"crystal": return CRYSTAL_ATLAS
		"nerve": return NERVE_ATLAS
		"dawn_drill": return DAWN_DRILL_ATLAS
		"primordial": return PRIMORDIAL_ATLAS
		_: return ROOT_ATLAS


## Already computed for the world. The minimap uses the same snapshot.
func mine_current() -> Dictionary:
	return _charged if bool(sp.state.water_warn) and str(sp.state.phase) == "wave" else {}


func _biome_tile(atlas: Texture2D, index: int, r: Rect2, mod := Color.WHITE) -> void:
	var source := Rect2(Vector2(index % 8, floori(index / 8.0)) * CS, Vector2(CS, CS))
	draw_texture_rect_region(atlas, r, source, mod)


func _lab_device(index: int, r: Rect2) -> void:
	var dst := Rect2(r.position - Vector2(8, 15), Vector2(32, 32))
	draw_texture_rect_region(LABS_PROPS, dst, Rect2(index * 32, 0, 32, 32))


func _lab_prop(index: int, r: Rect2, fallback: String, set_name: String) -> void:
	if set_name == "labs":
		_biome_tile(LABS_ATLAS, index, r)
	else:
		_tile(fallback, r)


func _solid(g, c: Vector2i) -> bool:
	return not g.in_bounds(c) or not g.is_floor(c)


## Select one two-tile relief in the north wall of each featured Catacombs room.
## Either half verifies both cells, so an open passage never displays a fake wall.
static func catacomb_relief_cell(g: Grid, cell: Vector2i) -> int:
	var below := cell + Vector2i.DOWN
	if not g.is_floor(below) or not g.in_bounds(cell) or g.is_floor(cell):
		return -1
	var ri: int = g.room[g.idx(below)]
	if ri < 0 or ri >= g.rooms.size() or ri >= g.room_kind.size():
		return -1
	var frame: int = RELIEF_ROOM.get(str(g.room_kind[ri]), -1)
	if frame < 0:
		return -1
	var room: Rect2i = g.rooms[ri]
	if room.size.x < 4 or below.y != room.position.y:
		return -1
	var middle := room.position.x + floori(room.size.x * 0.5) - 1
	var wall_y := cell.y
	# A central corridor can divide the wall. In that case move to the closest
	# intact pair, so the relief remains visible in real generated rooms.
	for distance in room.size.x:
		var offsets := [0] if distance == 0 else [-distance, distance]
		for offset in offsets:
			var x: int = middle + offset
			if x < room.position.x or x + 1 >= room.end.x:
				continue
			if not _catacomb_relief_anchor(g, Vector2i(x, wall_y), ri):
				continue
			var half := cell.x - x
			return frame * 2 + half if half >= 0 and half < 2 else -1
	return -1


static func _catacomb_relief_anchor(g: Grid, left: Vector2i, ri: int) -> bool:
	for dx in 2:
		var wall := left + Vector2i(dx, 0)
		var floor_cell := wall + Vector2i.DOWN
		if not g.in_bounds(wall) or g.is_floor(wall) or not g.is_floor(floor_cell) or g.room[g.idx(floor_cell)] != ri:
			return false
	return true


## Include diagonal floor for outer turns, and combine (not prioritize) edges
## for inner turns. Walkable cells are never replaced with a wall.
static func catacomb_wall_mask(g: Grid, c: Vector2i) -> int:
	if g.is_floor(c):
		return 0
	var mask := 0
	for i in CATACOMB_WALL_NEIGHBORS.size():
		if g.is_floor(c + CATACOMB_WALL_NEIGHBORS[i]):
			mask |= 1 << i
	return mask


static func catacomb_wall_frame(mask: int) -> Rect2:
	return Rect2((mask % 16) * 16, (mask >> 4) * 16, 16, 16)


static func biome_void(set_name: String) -> Color:
	if set_name == "obsidian":
		return CATACOMB_VOID
	var index := BIOME_WALL_SETS.find(set_name)
	return Color(BIOME_VOIDS[index]) if index >= 0 else ABYSS.darkened(0.35)


static func themed_wall_frame(set_name: String, mask: int) -> Rect2:
	var frame := catacomb_wall_frame(mask)
	frame.position.y += BIOME_WALL_SETS.find(set_name) * 256
	return frame


## Anchor the entire eight-cell mosaic in world space, including corridors and seams.
static func stone_region(c: Vector2i) -> Rect2:
	return Rect2(posmod(c.x, 8) * 32, posmod(c.y, 8) * 32, 32, 32)


static func gallery_height(g: Grid, c: Vector2i) -> int:
	if not g.in_bounds(c) or g.is_floor(c) or not g.is_floor(c + Vector2i.DOWN):
		return 0
	# A thin partition has to leave the adjacent passage and its south rim clear.
	if c.y < 1 or g.is_floor(c + Vector2i.UP) or g.is_floor(c + Vector2i.UP * 2):
		return 16
	return 24


func _gallery(g: Grid, c: Vector2i, r: Rect2, n: int) -> void:
	var height := gallery_height(g, c)
	var below := c + Vector2i.DOWN
	var ri: int = g.room[g.idx(below)]
	var face := Facade.PLAIN
	var relief := catacomb_relief_cell(g, c)
	var torch := _torch_at(g, c, n)
	if ri >= 0 and not torch and relief < 0:
		var hall: Rect2i = g.rooms[ri]
		var edge := mini(c.x - hall.position.x, hall.end.x - 1 - c.x)
		if ri == g.heart_room and edge == 2:
			face = Facade.BANNER
		elif edge <= 0 or g.is_floor(c + Vector2i.LEFT) or g.is_floor(c + Vector2i.RIGHT):
			face = Facade.PIER
		elif edge == 1 or n % 5 == 0:
			face = Facade.WINDOW
		elif edge == 2 or n % 7 == 0:
			face = Facade.BANNER
	var frame := Rect2((face % 2) * 64, (face / 2) * 64, 64, 64)
	var panel := Rect2(r.position - Vector2(0, height - 16), Vector2(16, height))
	draw_texture_rect_region(GALLERY, panel, frame, Color("dddcef") if ri >= 0 else Color("afa9c7"))
	if relief >= 0:
		# Both halves stay level even when only one half has space above it.
		draw_texture_rect_region(CATACOMB_RELIEFS, r, Rect2((relief % 4) * 64, (relief / 4) * 64, 64, 64))
	draw_rect(Rect2(r.position + Vector2(0, 15), Vector2(16, 1)), Color("110f1dbb"))
	if face == Facade.WINDOW:
		_lit_windows.append(c)


## Preserve the themed faces while sharing the same eight-way topology.
func _draw_pack_rock(g, c: Vector2i, r: Rect2, set_name: String, n: int) -> void:
	var s: bool = g.is_floor(c + Vector2i.DOWN)
	var nn: bool = g.is_floor(c + Vector2i.UP)
	var e: bool = g.is_floor(c + Vector2i.RIGHT)
	var w: bool = g.is_floor(c + Vector2i.LEFT)
	if set_name in BIOME_WALL_SETS:
		var mask := catacomb_wall_mask(g, c)
		if mask != 0:
			draw_texture_rect_region(BIOME_WALLS, r, themed_wall_frame(set_name, mask))
		return
	if set_name == "obsidian":
		if s:
			_gallery(g, c, r, n)
			return
		var mask := catacomb_wall_mask(g, c)
		if mask != 0:
			draw_texture_rect_region(CATACOMB_WALLS, r, catacomb_wall_frame(mask))
			# Narrow coping only on the occupied side of a wall. Keep the corner masks.
			if e or w:
				for side in [1, -1]:
					if (side == 1 and not e) or (side == -1 and not w):
						continue
					var strip := Rect2(r.position + Vector2(10 if side == 1 else 0, 0), Vector2(6, 16))
					draw_texture_rect_region(GALLERY, strip, Rect2(85, 0, 22, 64), Color("aea4c6"))
			if nn:
				draw_texture_rect_region(GALLERY, Rect2(r.position, Vector2(16, 5)), Rect2(0, 0, 64, 18), Color("a99ebe"))
		return
	var id := ""
	if s:
		id = "wall_topdec%d" % (n % 4) if _decorated_wall(n) else "wall_top%d" % (n % 4)
	elif nn:
		id = "wall_bottom%d" % (n % 4)
	elif e:
		id = "wall_left%d" % (n % 3)
	elif w:
		id = "wall_right%d" % (n % 3)
	elif not _solid(g, c + Vector2i(1, 1)):
		id = "corner_tl"
	elif not _solid(g, c + Vector2i(-1, 1)):
		id = "corner_tr"
	elif not _solid(g, c + Vector2i(1, -1)):
		id = "corner_bl"
	elif not _solid(g, c + Vector2i(-1, -1)):
		id = "corner_br"
	else:
		id = "void"
	_tile("tile.%s.%s" % [set_name, id], r)


func _pack_floor(g, c: Vector2i, set_name: String, n: int) -> String:
	if set_name in ["roots", "fungal", "mines", "labs", "ash", "crystal", "nerve", "dawn_drill", "primordial"]:
		return set_name + ".floor"
	if set_name == "obsidian":
		return "catacombs.flagstones"
	var slab := _slab_of(c)
	var q := Vector2i(c.x - (slab.y % 2) - slab.x * 2, c.y - slab.y * 2)
	var v := 1 if absi(hash(slab * 13 + Vector2i(5, 1))) % 7 == 0 else 0
	var id := "tile.%s.floorslab%d_%d%d" % [set_name, v, q.x, q.y]
	if tex(id) != null:
		return id
	# an old import without slabs: the pack's own floors
	if _solid(g, c + Vector2i(0, -1)):
		return "tile.%s.floor_n%d" % [set_name, n % 2]
	return "tile.%s.floor%d" % [set_name, 1 if (n / 7) % 4 else 3]


## Flagstone floor (owner, 30.11: the pack floors tiled into stripes): 2x2-cell slabs, each slab a touch lighter or
## darker, and a soft shadow under the walls to the north and west instead of the pack's framed edge tiles.
## Slabs lie in a running bond: every other row of slabs is shifted by one cell.
static func _slab_of(c: Vector2i) -> Vector2i:
	var row := floori(c.y / 2.0)
	return Vector2i(floori((c.x - (row % 2)) / 2.0), row)


func _floor_light(g, c: Vector2i, r: Rect2) -> void:
	if sp.state.biome_id == "biome.catacombs":
		draw_rect(r, Color("241b3720"))
		if _solid(g, c + Vector2i.RIGHT):
			draw_rect(Rect2(r.end - Vector2(2, 16), Vector2(2, 16)), Color("0d0a1d4d"))
		if _solid(g, c + Vector2i.DOWN):
			draw_rect(Rect2(r.end - Vector2(16, 2), Vector2(16, 2)), Color("100c2144"))
		var room: int = g.room[g.idx(c)]
		if room == g.heart_room and g.tissue_at(c) == Grid.T_FLESH and not g.has_channel(c):
			var hall: Rect2i = g.rooms[room]
			var edge := mini(c.x - hall.position.x, hall.end.x - 1 - c.x)
			var row := mini(c.y - hall.position.y, hall.end.y - 1 - c.y)
			if mini(edge, row) == 0:
				var p := r.position + Vector2(8 if edge > 0 else (3 if c.x == hall.position.x else 13), 8 if row > 0 else (3 if c.y == hall.position.y else 13))
				if edge == 0:
					draw_rect(Rect2(p.x, r.position.y, 1, 16), Color("cda26268"))
				if row == 0:
					draw_rect(Rect2(r.position.x, p.y, 16, 1), Color("cda26268"))
				if edge == row:
					draw_rect(Rect2(p - Vector2.ONE, Vector2(3, 3)), Color("bf9662"))
	var slab := _slab_of(c)
	var k := absi(hash(slab * 7 + Vector2i(2, 9))) % 5
	if k == 0:
		draw_rect(r, Color(1, 1, 1, 0.025))
	elif k >= 3:
		draw_rect(r, Color(0, 0, 0, 0.035 * (k - 2)))
	if _solid(g, c + Vector2i(0, -1)):
		draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), Color(0, 0, 0, 0.30))
		draw_rect(Rect2(r.position + Vector2(0, 3), Vector2(r.size.x, 3)), Color(0, 0, 0, 0.13))
	if _solid(g, c + Vector2i(-1, 0)):
		draw_rect(Rect2(r.position, Vector2(2, r.size.y)), Color(0, 0, 0, 0.22))


func _draw_cell(g, c: Vector2i) -> void:
	var r := Rect2(ORIGIN + Vector2(c) * CS, Vector2(CS, CS))
	var n := _shade(c)
	var ts := _tiles()
	var pk := _pack_set()
	if pk != "" and (not g.is_floor(c)):
		_draw_pack_rock(g, c, r, pk, n)
		if g.tissue_at(c) == Grid.T_ROOT:
			if pk == "roots":
				_biome_tile(ROOT_ATLAS, 13, r)
			else:
				_tile("tile.root_growth", r)
		return
	if pk != "" and g.is_sealed(c):
		if pk in ["roots", "fungal", "mines", "labs", "ash", "crystal", "nerve", "dawn_drill", "primordial"]:
			_biome_tile(_biome_atlas(pk), 4, r)
		else:
			if pk == "obsidian":
				draw_texture_rect_region(FLAGSTONES, r, stone_region(c), Color("aaa7c6ba"))
			else:
				_tile(_pack_floor(g, c, pk, n), r)
		draw_rect(r, Color(MAGIC, 0.55))
		return
	if not g.is_floor(c) or g.is_sealed(c):
		_tile("tile.%srock%d" % [ts, n % 2], r)
		if g.tissue_at(c) == Grid.T_ROOT and not g.is_sealed(c):
			_tile("tile.root_growth", r)
		return
	var room: int = g.room[g.idx(c)]
	var tissue: int = g.tissue_at(c)
	var id := "tile.%sfloor%d" % [ts, n % 4] if room >= 0 else "tile.%scorridor" % ts
	if pk != "":
		id = _pack_floor(g, c, pk, n)
	var floor_id := id
	match tissue:
		Grid.T_BONE: id = "tile.crystal"
		Grid.T_WATER: id = "mines.water" if pk == "mines" else "tile.water"
		Grid.T_RUIN: id = "tile.ruin" if pk == "" or posmod(c.x + c.y * 2, 5) == 0 else _pack_floor(g, c, pk, n)   # a few old plaques among the slabs, not a carpet of them
		Grid.T_VEIN: id = "tile.vein"
		Grid.T_RELIC: id = _pack_floor(g, c, pk, n) if pk != "" else "tile.%sfloor0" % ts
		Grid.T_CAP: id = "tile.cap"
		Grid.T_ORE: id = "tile.ore"
		Grid.T_PUMP, Grid.T_CAPSULE, Grid.T_BATTERY, Grid.T_TERMINAL, Grid.T_PHOTO, Grid.T_ASH, Grid.T_EMBER, Grid.T_LETTER, Grid.T_SING, Grid.T_NOTE, Grid.T_THREAD, Grid.T_NAMES, Grid.T_BORE, Grid.T_DAWN, Grid.T_STAR: id = _pack_floor(g, c, pk, n) if pk != "" else "tile.%sfloor0" % ts
	var ov := ""
	if pk != "" and id in ["tile.crystal", "tile.vein", "tile.cap", "tile.ore"] and tex(id + "_ov") != null:
		ov = id + "_ov"   # pack floor with our deposit on top
		id = _pack_floor(g, c, pk, n)
	if id == floor_id or ov != "":
		# Unify the value of empty stone without flattening deposit art, walls or decorations.
		# Imported slabs already have softer seams; retain more of their original texture.
		draw_rect(r, FLOOR_ROOM if room >= 0 else FLOOR_PASSAGE)
		if pk == "obsidian":
			draw_texture_rect_region(FLAGSTONES, r, stone_region(c), Color("e2d9edc9") if room >= 0 else Color("aaa7c6ba"))
		elif id in ["roots.floor", "fungal.floor", "mines.floor", "labs.floor", "ash.floor", "crystal.floor", "nerve.floor", "dawn_drill.floor", "primordial.floor"]:
			_biome_tile(_biome_atlas(pk), 4 if room < 0 else n % 4, r, Color(1, 1, 1, 0.92))
		else:
			_tile(id, r, Color(1, 1, 1, 0.77 if pk != "" else 0.54))
	elif id == "mines.water":
		_biome_tile(MINES_ATLAS, 16 + (int(t * 3.0) + n / 23) % 4, r)
	else:
		_tile(id, r)
	if pk != "" and (id.contains(".floorslab") or id == "catacombs.flagstones" or id in ["roots.floor", "fungal.floor", "mines.floor", "labs.floor", "ash.floor", "crystal.floor", "nerve.floor", "dawn_drill.floor", "primordial.floor"]):
		_floor_light(g, c, r)
	if ov != "":
		_tile(ov, r)
	if g.spore.size() == g.w * g.h and g.spore[g.idx(c)] == 1:
		if pk == "fungal":
			var tint := FungalArt.spore_tint(sp.state.mods)
			_biome_tile(FUNGAL_ATLAS, 13, r, Color(tint.lerp(Color.WHITE, 0.35), 0.76 + 0.1 * sin(t * 1.5 + n * 0.37)))
			draw_rect(r, Color(tint, 0.11))
			for dir in Grid.DIRS:
				if not sp.spores.on_spore(c + dir):
					var mid := r.get_center() + Vector2(dir) * 7.5
					var cross := Vector2(-dir.y, dir.x) * 7.0
					draw_line(mid - cross, mid + cross, Color(tint, 0.52), 1.0)
		else:
			_tile("tile.spore", r, Color(1, 1, 1, 0.75 + 0.25 * sin(t * 1.5 + n * 0.37)))
			draw_rect(r, Color(SOULS, 0.06))
	if g.tissue_at(c) == Grid.T_RELIC:
		_tile("tile.relic", r)
		draw_circle(r.get_center(), 10.0, Color(SOULS, 0.08 + 0.06 * sin(t * 3.0)))
	elif g.tissue_at(c) == Grid.T_RUIN and id == "tile.ruin" and sp.campaign != null and not sp.campaign.flags.has("find.eden_plaque"):
		draw_rect(r.grow(-2), Color(SOULS, 0.10 + 0.08 * sin(t * 2.0 + n * 0.1)), false, 1.0)
	if g.tissue_at(c) == Grid.T_VEIN:
		draw_circle(r.get_center(), 9.0, Color(TREASURE, 0.07 + 0.04 * sin(t * 2.5 + n)))
	if g.tissue_at(c) == Grid.T_ORE:
		if float(sp.state.ore_left.get("%d,%d" % [c.x, c.y], 1.0)) <= 0.0:
			draw_rect(r, Color(0.1, 0.08, 0.1, 0.55))   # a dry seam
		else:
			draw_circle(r.get_center(), 10.0, Color(FIRE, 0.07 + 0.05 * sin(t * 2.0 + n)))
	if g.tissue_at(c) == Grid.T_WATER:
		if pk == "mines":
			for dir in Grid.DIRS:
				if not sp.water.in_water(c + dir):
					var mid := r.get_center() + Vector2(dir) * 7.5
					var cross := Vector2(-dir.y, dir.x) * 7.5
					draw_line(mid - cross, mid + cross, Color("6295a3", 0.62), 1.0)
			if _charged.has(c):
				var lamp := MinesArt.HOSTILE if bool(_charged[c]) else MinesArt.CAPTURED
				draw_rect(r, Color(lamp, 0.31))
				# Dark/light alternating slashes stay legible without color or flashing.
				var a := r.position + Vector2(3, 12)
				var b := r.position + Vector2(12, 3)
				draw_line(a, b, MinesArt.INK, 2.8)
				draw_line(a, b, lamp, 1.2)
		else:
			var k := int(t * 3.0 + n) % 16
			draw_rect(Rect2(r.position + Vector2(k, (n / 16) % 14 + 1), Vector2(2, 1)), Color(SOULS, 0.8))
	elif g.tissue_at(c) == Grid.T_PUMP:
		var mine: bool = sp.water.seized(c)
		var lamp := MinesArt.CAPTURED if mine else MinesArt.HOSTILE
		var live := str(sp.state.phase) == "wave"
		var warn := live and bool(sp.state.water_warn)
		if pk == "mines":
			_biome_tile(MINES_ATLAS, 22 + int(t * 7.0) % 2 if warn else (21 if live else 20), r)
			draw_rect(Rect2(r.position + Vector2(7, 8), Vector2(2, 2)), Color(lamp, 0.98 if live else 0.62))
		else:
			_tile("tile.pump", r)
		draw_circle(r.get_center() + Vector2(0, 3), 9.0, Color(lamp, 0.10 if not warn else 0.23))
	elif g.tissue_at(c) == Grid.T_SING:
		if pk == "crystal":
			var warning := float(_crystal_map.get("left", 0.0)) > 0.0
			var index := 2 + int(t * 3.0) % 2 if warning else int(t * 1.3 + n * 0.1) % 2
			var dst := Rect2(r.position - Vector2(8, 15), Vector2(32, 32))
			draw_circle(r.get_center(), 17.0, Color(CrystalArt.LIGHT, 0.21 if warning else 0.09))
			draw_texture_rect_region(CRYSTAL_PROPS, dst, Rect2(index * 32, 0, 32, 32))
		else:
			_tile("tile.sing", r)
	elif g.tissue_at(c) == Grid.T_STAR:
		if pk == "primordial":
			_biome_tile(PRIMORDIAL_ATLAS, 13 + (int(t * 3.0) + n) % 4, r)
		else:
			_tile("tile.star", r)
	elif g.tissue_at(c) == Grid.T_BORE:
		_biome_tile(DAWN_DRILL_ATLAS, 16 + (int(t * 3.0) + n) % 4, r)
	elif g.tissue_at(c) == Grid.T_DAWN:
		if pk == "dawn_drill":
			_biome_tile(DAWN_DRILL_ATLAS, 13, r)
		else:
			_tile("tile.dawn", r)
		if sp.campaign != null and not sp.campaign.flags.has("find.dawnstone"):
			draw_circle(r.get_center(), 10.0, Color(TREASURE, 0.10 + 0.07 * sin(t * 2.0 + n)))
	elif g.tissue_at(c) == Grid.T_THREAD:
		_draw_thread(g, c, r, n)
	elif g.tissue_at(c) == Grid.T_NAMES:
		if pk == "nerve":
			_biome_tile(NERVE_ATLAS, 13, r)
		else:
			_tile("tile.names", r)
		if sp.campaign != null and not sp.campaign.flags.has("find.names"):
			draw_circle(r.get_center(), 10.0, Color(MAGIC, 0.10 + 0.06 * sin(t * 2.0 + n)))
	elif g.tissue_at(c) == Grid.T_NOTE:
		if pk == "crystal":
			_biome_tile(CRYSTAL_ATLAS, 13, r)
		else:
			_tile("tile.note", r)
		draw_circle(r.get_center(), 9.0, Color(SOULS, 0.12 + 0.1 * sin(t * 3.0 + n)))
	elif g.tissue_at(c) == Grid.T_ASH:
		if pk == "ash":
			_biome_tile(ASH_ATLAS, 13, r)
		else:
			_tile("tile.ashheap", r)
	elif g.tissue_at(c) == Grid.T_EMBER:
		var soon := float(_ash_map.get("left", 0.0)) > 0.0
		if pk == "ash":
			var frame := 18 + int(t * 7.0) % 2 if soon else 16 + int(t * 2.0) % 2
			_biome_tile(ASH_ATLAS, frame, r)
		else:
			_tile("tile.ember", r)
		draw_circle(r.get_center(), 12.0, Color(AshArt.FLAME, 0.22 if soon else 0.085))
	elif g.tissue_at(c) == Grid.T_LETTER:
		_tile("tile.letter", r)
		if sp.campaign != null and not sp.campaign.flags.has("find.ash_letter"):
			draw_circle(r.get_center(), 10.0, Color(SOULS, 0.08 + 0.06 * sin(t * 2.0 + n)))
	elif g.tissue_at(c) == Grid.T_BATTERY:
		_lab_prop(19, r, "tile.battery", pk)
		draw_circle(r.get_center(), 8.0, Color(MAGIC, 0.07 + 0.04 * sin(t * 2.0 + n)))
	elif g.tissue_at(c) == Grid.T_TERMINAL:
		var tmine: bool = sp.quarantine.seized(c)
		if pk == "labs":
			_lab_device(1 if tmine else 0, r)
			draw_rect(Rect2(r.position + Vector2(12, -2), Vector2(1, 1)), Color(LabsArt.OPEN if tmine else LabsArt.PLANNED, 0.55 + 0.35 * sin(t * 2.8)))
		else:
			_tile("tile.terminal", r)
			draw_rect(Rect2(r.position + Vector2(4, 4), Vector2(8, 3)), Color(SOULS if tmine else Color("ff5a4a"), 0.25 + 0.2 * sin(t * 4.0)))
	elif g.tissue_at(c) == Grid.T_PHOTO:
		_lab_prop(20, r, "tile.photo", pk)
		if sp.campaign != null and not sp.campaign.flags.has("find.staff_photo"):
			draw_circle(r.get_center(), 10.0, Color(SOULS, 0.08 + 0.06 * sin(t * 2.0 + n)))
	elif g.tissue_at(c) == Grid.T_CAPSULE:
		if pk == "labs":
			_lab_device(2, r)
		else:
			_tile("tile.capsule", r)
		if sp.campaign != null and not sp.campaign.flags.has("find.capsules"):
			draw_circle(r.get_center(), 10.0, Color(SOULS, 0.08 + 0.06 * sin(t * 2.0 + n)))
	elif g.tissue_at(c) == Grid.T_BONE:
		draw_circle(r.get_center(), 10.0, Color(SOULS, 0.06 + 0.03 * sin(t * 2.0 + n)))
	var sc: float = g.scar[g.idx(c)]
	if sc > 0.0:
		# cracked stone where a structure fell
		draw_line(r.position + Vector2(3, 4), r.position + Vector2(9, 9), Color(0, 0, 0, 0.6 * sc), 1.0)
		draw_line(r.position + Vector2(9, 9), r.position + Vector2(13, 7), Color(0, 0, 0, 0.6 * sc), 1.0)
		draw_line(r.position + Vector2(9, 9), r.position + Vector2(8, 13), Color(0, 0, 0, 0.6 * sc), 1.0)


## A torch hangs on a plain wall face over a hall: never on a grate or ornament piece (`wall_topdec`), never at a
## corner, never right next to another torch.
func _torch_at(g, c: Vector2i, n: int) -> bool:
	if sp.state.biome_id == "biome.catacombs" and not g.is_floor(c) and g.is_floor(c + Vector2i.DOWN):
		var hall: Rect2i = g.rooms[g.heart_room]
		if c.y == hall.position.y - 1 and c.x in [hall.position.x, hall.end.x - 1]:
			return catacomb_relief_cell(g, c) < 0
	if n % 6 != 0 or str(sp.state.biome_id) == "biome.fungal":
		return false
	if _solid(g, c + Vector2i(0, 1)) or _decorated_wall(n):
		return false
	if str(sp.state.biome_id) == "biome.catacombs" and catacomb_relief_cell(g, c) >= 0:
		return false
	for dx in [-1, 1]:
		var side := c + Vector2i(dx, 0)
		if not _solid(g, side) or not g.in_bounds(side) or _solid(g, side + Vector2i(0, 1)):
			return false   # a corner: the wall turns here
		var sn := _shade(side)
		if sn % 6 == 0 or _decorated_wall(sn):
			return false
	return true


func _decorated_wall(n: int) -> bool:
	return n % 11 == 0 and _pack_set() != "roots"


## Pack decoration (purely visual, never on structures or channels): torches on walls, bones and barrels on floors.
func _draw_decor(g, first: Vector2i, last: Vector2i) -> void:
	if _pack_set() == "":
		return
	var torch_frame := int(t * 8.0) % 6
	var quiet := show_network or show_reach
	var catacombs := str(sp.state.biome_id) == "biome.catacombs"
	var roots := str(sp.state.biome_id) == "biome.roots"
	var fungal := str(sp.state.biome_id) == "biome.fungal"
	var mines := str(sp.state.biome_id) == "biome.mines"
	var labs := str(sp.state.biome_id) == "biome.labs"
	var ash := str(sp.state.biome_id) == "biome.ash"
	var crystal := str(sp.state.biome_id) == "biome.crystal"
	var nerve := str(sp.state.biome_id) == "biome.nerve"
	var dawn_drill := str(sp.state.biome_id) == "biome.drill"
	var primordial := str(sp.state.biome_id) == "biome.core"
	for y in range(first.y, last.y):
		for x in range(first.x, last.x):
			var c := Vector2i(x, y)
			var n := _shade(c)
			var r := Rect2(ORIGIN + Vector2(c) * CS, Vector2(CS, CS))
			if not g.is_floor(c):
				# a torch on every few walls that face a hall
				if roots and n % 9 == 0 and not _solid(g, c + Vector2i.DOWN):
					var phase := 0.5 + 0.5 * sin(t * 1.7 + float(n))
					Atmosphere.wall_lamp(self, g, c, r, Color("a8ca77"), 0.22 + phase * 0.04, quiet)
					_biome_tile(ROOT_ATLAS, 14 + int(phase > 0.55), r)
				elif fungal and n % 6 == 0 and not _solid(g, c + Vector2i.DOWN):
					var light := 0.5 + 0.5 * sin(t * 1.4 + float(n))
					Atmosphere.wall_lamp(self, g, c, r, Color("ab94f0"), 0.24 + light * 0.06, quiet)
					_biome_tile(FUNGAL_ATLAS, 14 + int(light > 0.53), r)
				elif mines and n % 8 == 0 and not _solid(g, c + Vector2i.DOWN):
					var lit := 0.5 + 0.5 * sin(t * 0.7 + float(n))
					Atmosphere.wall_lamp(self, g, c, r, Color("eeb07a"), 0.30 + lit * 0.05, quiet)
					_biome_tile(MINES_ATLAS, 14 + int(lit > 0.35), r)
				elif labs and n % 6 == 0 and not _solid(g, c + Vector2i.DOWN):
					var lit := 0.5 + 0.5 * sin(t * 0.9 + float(n))
					Atmosphere.wall_lamp(self, g, c, r, Color("9cdfec"), 0.24 + lit * 0.035, quiet)
					_biome_tile(LABS_ATLAS, 14 + int(lit > 0.35), r)
				elif ash and n % 7 == 0 and not _solid(g, c + Vector2i.DOWN):
					var lit := 0.5 + 0.5 * sin(t * 0.8 + float(n))
					Atmosphere.wall_lamp(self, g, c, r, Color("f5a273"), 0.26 + lit * 0.045, quiet)
					_biome_tile(ASH_ATLAS, 14 + int(lit > 0.33), r)
				elif crystal and n % 6 == 0 and not _solid(g, c + Vector2i.DOWN):
					var lit := 0.5 + 0.5 * sin(t * 0.8 + float(n))
					Atmosphere.wall_lamp(self, g, c, r, Color("a3d8e8"), 0.24 + lit * 0.05, quiet)
					_biome_tile(CRYSTAL_ATLAS, 14 + int(lit > 0.5), r)
				elif nerve and n % 6 == 0 and not _solid(g, c + Vector2i.DOWN):
					var lit := 0.5 + 0.5 * sin(t * 0.7 + float(n))
					Atmosphere.wall_lamp(self, g, c, r, Color("cda5ef"), 0.21 + lit * 0.045, quiet)
					_biome_tile(NERVE_ATLAS, 14 + int(lit > 0.46), r)
				elif dawn_drill and n % 6 == 0 and not _solid(g, c + Vector2i.DOWN):
					var lit := 0.5 + 0.5 * sin(t * 1.2 + float(n))
					Atmosphere.wall_lamp(self, g, c, r, Color("e6ad82"), 0.27 + lit * 0.045, quiet)
					_biome_tile(DAWN_DRILL_ATLAS, 14 + int(lit > 0.45), r)
				elif primordial and n % 6 == 0 and not _solid(g, c + Vector2i.DOWN):
					var lit := 0.5 + 0.5 * sin(t * 1.2 + float(n))
					Atmosphere.wall_lamp(self, g, c, r, PrimordialArt.LIGHT, 0.21 + lit * 0.05, quiet)
					_biome_tile(PRIMORDIAL_ATLAS, 17 + int(lit > 0.45), r)
				elif not roots and not fungal and not mines and not labs and not ash and not crystal and not nerve and not dawn_drill and not primordial and _torch_at(g, c, n):
					if catacombs:
						var flicker := 0.5 if quiet else 0.5 + 0.35 * sin(t * 7.3 + n) + 0.15 * sin(t * 13.7 + n)
						Atmosphere.wall_lamp(self, g, c, r, Color("ffac53"), 0.38 + 0.09 * flicker, quiet)
						var fire := Rect2(r.position + Vector2(1, -3 if gallery_height(g, c) > 16 else 0), Vector2(14, 15))
						draw_texture_rect(Kit.tex("chapel.flame"), fire, false, Color(1.0, 0.88 + 0.12 * flicker, 0.88))
						if quiet or gallery_height(g, c) == 16:
							continue
						var spark := fire.position + Vector2(7 + roundf(sin(t * 4 + n)), -floorf(fposmod(t * 8 + n, 5)))
						draw_rect(Rect2(spark, Vector2.ONE), Color("ffca6b"))
						continue
					var prefix := "deco.torch"
					var tx := tex("%s%d" % [prefix, (torch_frame + n) % 6])
					if tx != null:
						Atmosphere.wall_lamp(self, g, c, r, Color("ffc081"), 0.32 + 0.055 * sin(t * 5.2 + n), quiet)
						draw_texture_rect(tx, Rect2(r.position + Vector2(0, -12), Vector2(16, 28)), false)
				continue
			if g.organ_at(c) >= 0 or g.has_channel(c) or g.is_entrance(c) or g.tissue_at(c) != Grid.T_FLESH or g.room[g.idx(c)] < 0:
				continue
			var deco := ""
			if labs and n % 29 == 0 and _solid(g, c + Vector2i.UP):
				_biome_tile(LABS_ATLAS, 27 + n % 2, r)
			elif catacombs:
				if _solid(g, c + Vector2i.UP) and (_solid(g, c + Vector2i.LEFT) or _solid(g, c + Vector2i.RIGHT) or n % 8 == 1):
					var prop: String = ["chapel.candles", "chapel.column", "chapel.herbs"][n % 3]
					draw_texture_rect(Kit.tex(prop), Rect2(r.position + Vector2(2, 0), Vector2(12, 12)), false, Color("c4b8cb"))
					if prop == "chapel.candles":
						draw_texture_rect(Atmosphere.GLOW, r.grow(10), false, Color("ffae543b"))
			elif n % 53 == 0 and _solid(g, c + Vector2i(0, -1)):
				deco = "deco.barrel" if n % 3 else "deco.crate"
			if deco != "":
				var dt := tex(deco)
				if dt != null:
					draw_texture_rect(dt, r, false)


## Rock (or a sealed passage) directly above floor shows its front face: the 3/4 depth cue.
func _draw_wall_face(g, c: Vector2i) -> void:
	if _pack_set() != "":
		return   # the pack's top-wall tiles already carry the front face
	var below := c + Vector2i(0, 1)
	var solid: bool = not g.is_floor(c) or g.is_sealed(c)
	if not solid or not g.in_bounds(below) or not g.is_floor(below) or g.is_sealed(below):
		return
	var r := Rect2(ORIGIN + Vector2(c) * CS + Vector2(0, CS - 7), Vector2(CS, 7))
	var face := STONE if not g.is_sealed(c) else Color("4a3a6e")
	draw_rect(r, face)
	draw_rect(Rect2(r.position, Vector2(CS, 1)), STONE_L)
	var off := 0 if c.x % 2 == 0 else 8
	draw_rect(Rect2(r.position + Vector2(0, 3), Vector2(CS, 1)), ABYSS)
	draw_rect(Rect2(r.position + Vector2(off, 1), Vector2(1, 2)), ABYSS)
	draw_rect(Rect2(r.position + Vector2((off + 4) % 16, 4), Vector2(1, 3)), ABYSS)
	draw_rect(Rect2(r.position + Vector2((off + 12) % 16, 4), Vector2(1, 3)), ABYSS)
	if g.is_sealed(c):
		draw_rect(Rect2(r.position + Vector2(6, 1), Vector2(4, 2)), Color(MAGIC, 0.6 + 0.3 * sin(t * 5.0)))


func _draw_entrance(e: Vector2i) -> void:
	var p := cell_center(e)
	var glow := 0.6 + 0.4 * sin(t * 2.0)
	draw_circle(p, 18.0, Color(TREASURE, 0.07 * glow))
	draw_circle(p, 9.0, Color(TREASURE, 0.12 * glow))
	var r := Rect2(p - Vector2(6, 7), Vector2(12, 13))
	draw_rect(Rect2(r.position, Vector2(2, 13)), STONE_L)
	draw_rect(Rect2(r.position + Vector2(10, 0), Vector2(2, 13)), STONE_L)
	draw_rect(Rect2(r.position, Vector2(12, 2)), STONE_L)
	draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(8, 11)), Color(TREASURE, 0.25 + 0.15 * glow))


func _draw_channels(g) -> void:
	var net: Dictionary = sp.state.network
	for i in g.channel.size():
		if g.channel[i] != 1:
			continue
		var c := Vector2i(i % g.w, i / g.w)
		var live := net.has(c)
		var p := cell_center(c).floor()
		var col := SOULS if live else Color("4b5578")
		var pulse := 0.5 + 0.5 * sin(t * 4.0 - (c.x + c.y) * 0.7)
		if live:
			col = col.lerp(Color("c9f6fb"), pulse * 0.5)
		for d in Grid.DIRS:
			var nb: Vector2i = c + d
			if g.has_channel(nb) or g.organ_at(nb) >= 0:
				var q := p + Vector2(d) * CS * 0.5
				if sp.state.biome_id == "biome.catacombs" and not show_network:
					var trench := Rect2(p.min(q), (p - q).abs()).grow(1.5)
					draw_rect(trench, Color("191628"))
					draw_rect(trench.grow(-1), col if live else Color("857384"))
				else:
					draw_line(p, q, Color(col, 0.25), 4.0)
					draw_line(p, q, col, 1.0)
		# a rune mark on every other cell
		if (c.x + c.y) % 2 == 0:
			var rc := MAGIC if live else Color("4b5578")
			if str(sp.state.biome_id) == "biome.catacombs":
				draw_rect(Rect2(p - Vector2(1, 3), Vector2(2, 6)), Color("232235"))
				draw_rect(Rect2(p - Vector2(3, 1), Vector2(6, 2)), Color("232235"))
				draw_rect(Rect2(p - Vector2(1, 2), Vector2(2, 4)), rc)
				draw_rect(Rect2(p - Vector2(2, 1), Vector2(4, 2)), rc)
			else:
				draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color(rc, 0.9))
			draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), Color("e4d8ff") if live else Color("6a7290"))
		else:
			draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), col)


func _state_mod(st: String) -> Color:
	match st:
		"disabled": return Color(0.45, 0.45, 0.55, 0.9)
		"asleep", "dormant": return Color(0.55, 0.6, 0.85)
		"recovering": return Color(1, 1, 1, 0.65 + 0.3 * sin(t * 8.0))
		"critical": return Color(1, 0.6 + 0.4 * sin(t * 10.0), 0.6 + 0.4 * sin(t * 10.0))
		"damaged": return Color(1, 0.88, 0.85)
	return Color.WHITE


## Visual readiness never starts a job. Follow the actual queue, stock and state.
func machine_in_motion(uid: int) -> bool:
	if not sp.state.organs.has(uid) or not sp.economy.is_working(uid):
		return false
	var id := str(sp.state.organs[uid]["def"])
	match id:
		"organ.incubator", "organ.hunter_nest", "organ.bone_cradle", "organ.fungal_womb":
			var queue: Array = sp.state.breeding.get(uid, {}).get("queue", [])
			return not queue.is_empty() and sp.creatures.breed_progress(uid) < 1.0
		"organ.ore_drill":
			return sp.economy.seam_left(uid) > 0.0
		"organ.rune_forge":
			return sp.economy.can_afford(Defs.ORE["forge_cost"])
		"organ.stomach":
			# Digestion allocates one body per powered Cauldron in ascending UID order.
			var ahead := 0
			for other in sp.state.organs:
				if int(other) < uid and str(sp.state.organs[other]["def"]) == id and sp.economy.is_working(int(other)):
					ahead += 1
			return ahead < sp.state.bodies.size()
		"organ.bone_turret":
			return machine_recoil.has(uid) and t - float(machine_recoil[uid]) < 0.25
	return id in Obsidian.MOTION_MACHINES


## Use the same state as the rest of the HUD; a repaired crystal clears right away.
static func core_fracture_frame(state: String) -> int:
	match state:
		"damaged": return 0
		"critical": return 1
	return -1


func structure_art(id: String) -> Texture2D:
	if id in Kit.HALL_IDS or id in Kit.TOWER_IDS or (sp.state.biome_id == "biome.catacombs" and id in Kit.SEALS):
		return Kit.tex(id)
	return tex(id)


static func building_rect(id: String, footprint: Rect2) -> Rect2:
	var side := 18.0 if footprint.size.x <= 16 else 30.0
	if id == "organ.heart":
		side = 36.0
	elif id == "organ.incubator":
		side = 28.0
	return Rect2(Vector2(footprint.get_center().x - side / 2, footprint.end.y - side), Vector2.ONE * side)


const MACHINE_LIGHT := {
	"organ.alchemy_furnace": Color("ff9c43"), "organ.rune_forge": Color("ffd461"),
	"organ.stomach": Color("3bffd9"), "organ.mana_crystal": Color("69cfff"),
	"organ.nerve_node": Color("d893ff"), "organ.sensor": Color("74ebff"),
	"organ.soul_well": Color("76ffeb"), "organ.spore_harvester": Color("abed52"),
	"organ.void_engine": Color("c475ff"), "organ.regen_tissue": Color("78ff83"),
}


func _draw_working_machine(uid: int, id: String, place: Rect2, light: Color) -> void:
	var phase := fposmod(t * 1.6 + uid * 0.37, 1.0)
	var center := place.get_center()
	var side := place.size.x
	draw_texture_rect(Atmosphere.GLOW, place, false, Color(light, 0.23 + 0.12 * sin(TAU * phase)))
	match id:
		"organ.nerve_node", "organ.sensor":
			var origin := center - Vector2(0, side * 0.22)
			draw_arc(origin, side * (0.18 + phase * 0.42), 0, TAU, 20, Color(light, 0.72 * (1 - phase)), 1.0)
		"organ.void_engine", "organ.parasite_heart", "organ.gene_chamber", "organ.fusion_chamber":
			for i in 4:
				var k := fposmod(phase + 0.25 * i, 1.0)
				var offset := Vector2.from_angle(k * TAU + t) * (1 - k) * side * 0.48
				draw_rect(Rect2((center + offset).round(), Vector2.ONE), Color(light, sin(PI * k)))
		"organ.alchemy_furnace", "organ.rune_forge", "organ.bone_turret":
			for i in 4:
				var step := fposmod(phase + 0.25 * i, 1.0)
				var offset := Vector2((i - 1.5) * 0.2 * step, step * (step - 1.25)) * side
				draw_rect(Rect2((center + offset).round(), Vector2.ONE), Color(light, 1 - step))
		_:
			for i in 3:
				var step := fposmod(phase + float(i) / 3, 1.0)
				var offset := Vector2(sin(TAU * step + i) * 0.24, 0.14 - step * 0.68) * side
				draw_rect(Rect2((center + offset).round(), Vector2.ONE), Color(light, sin(step * PI)))


func _draw_organ(uid: int) -> void:
	var o: Dictionary = sp.state.organs[uid]
	var def_id := str(o["def"])
	var r := organ_rect(uid)
	var st := str(o["state"])
	var mod := _state_mod(st)
	if str(sp.state.biome_id) == "biome.catacombs":
		mod = _impact_color(uid, mod)
	elif flash.has(uid):
		mod = Color(2.2, 2.2, 2.2)
	var tx := structure_art(def_id)
	var gate := tex("field.gate") if def_id == "organ.incubator" else null
	var workshop := def_id in Kit.HALL_IDS or def_id in Kit.TOWER_IDS
	# soft magic light under working structures
	if st != "disabled" and st != "asleep" and st != "dormant" and def_id not in ["organ.heart", "organ.incubator", "organ.ore_drill"]:
		var lc := MAGIC
		match def_id:
			"organ.sensor": lc = SOULS
			"organ.regen_tissue": lc = NATURE
		draw_circle(r.get_center(), r.size.x * 0.9, Color(lc, 0.06 + 0.03 * sin(t * 2.0 + uid)))
	if workshop or (sp.state.biome_id == "biome.catacombs" and def_id in Kit.SEALS):
		var place := building_rect(def_id, r)
		var size := place.size.x
		var base := Vector2(r.get_center().x, r.end.y)
		var working := workshop and machine_in_motion(uid)
		if working and def_id == "organ.bone_turret":
			place.position.y += roundf(2.0 * (1.0 - clampf((t - float(machine_recoil[uid])) / 0.25, 0.0, 1.0)))
		var hot := st not in ["disabled", "asleep", "dormant"]
		var light: Color = MACHINE_LIGHT.get(def_id, Kit.VERDIGRIS if size > 20 else Kit.BRASS)
		if def_id == "organ.heart" and core_fracture_frame(st) >= 0:
			light = Color("ff6c48")
			mod *= Color("ffae94")
		if hot:
			draw_texture_rect(Atmosphere.GLOW, place.grow(12), false, Color(light, 0.28 + 0.06 * sin(t * 2.8)))
		if not rift_room_capture or def_id != "organ.heart":
			draw_texture_rect(tx, place, false, mod)
			if working:
				_draw_working_machine(uid, def_id, place, light)
			if hot and size > 20 and not workshop:
				var center := base - Vector2(0, size * 0.34)
				draw_texture_rect(Atmosphere.GLOW, Rect2(center - Vector2.ONE * 9, Vector2.ONE * 18), false, Color(light, 0.26 + 0.16 * sin(t * 3)))
				if gate != null:
					var spin := t * (3.0 if machine_in_motion(uid) else 1.0)
					for i in 3:
						var point := center + Vector2.from_angle(spin + i * TAU / 3) * 4.0
						draw_rect(Rect2(point.round(), Vector2.ONE), Color("e2fff9"))
	elif def_id == "organ.heart" and tx != null:
		# Keep the crystal and its fractures in the same aligned floating layer.
		var fracture := core_fracture_frame(st)
		var pulse := 0.5 + 0.5 * sin(t * 3.4)
		var light := Color("78bfb0") if fracture < 1 else Color("d99568")
		var reflection := Color(light, 0.10 + pulse * 0.035)
		var foot := r.position + Vector2(16, 24)
		draw_colored_polygon(PackedVector2Array([foot + Vector2(-13, 1),
			foot + Vector2(-6, -4), foot + Vector2(6, -4), foot + Vector2(13, 1),
			foot + Vector2(8, 6), foot + Vector2(-8, 6)]), reflection)
		var float_slice := Rect2(r.position + Vector2(0, roundf(sin(t * 1.6) * 1.5) - 4), Vector2(32, 23))
		var core_mod := _impact_color(uid, Color.WHITE) if fracture >= 0 else mod
		if not rift_room_capture:
			draw_texture_rect_region(tx, float_slice, Rect2(0, 0, 32, 23), core_mod)
			if fracture >= 0:
				draw_texture_rect_region(CORE_FRACTURES, float_slice, Rect2(fracture * 32, 0, 32, 23),
					Color(1, 1, 1, 0.92 if fracture == 0 else 0.76 + pulse * 0.24))
		draw_texture_rect_region(tx, Rect2(r.position + Vector2(0, 19), Vector2(32, 9)), Rect2(0, 23, 32, 9), core_mod)
		if rift_room_capture:
			return
		# The amber points stay small; this warning never flashes the whole crystal red.
		for k in 3:
			var a := t * 1.2 + TAU * k / 3.0
			var mp := r.get_center() + Vector2(cos(a) * 15.0, sin(a) * 5.0 - 6.0)
			draw_rect(Rect2(mp.floor(), Vector2.ONE), Color(light, 1.0 if sin(a) > 0.0 else 0.4))
	elif gate != null:
		var frame := 1 + posmod(int(t * 7.0) + uid, 3) if machine_in_motion(uid) else 0
		draw_texture_rect_region(gate, Rect2(r.position + Vector2(0, r.size.y - 24), Vector2(32, 24)), Rect2(frame * 32, 0, 32, 24), mod)
	elif def_id == "organ.ore_drill" and tex("field.drill") != null:
		var frame := 1 + posmod(int(t * 9.0) + uid, 3) if machine_in_motion(uid) else 0
		draw_texture_rect_region(tex("field.drill"), Rect2(r.position + Vector2(0, r.size.y - 24), Vector2(16, 24)), Rect2(frame * 16, 0, 16, 24), mod)
	elif tx != null:
		draw_texture_rect(tx, Rect2(r.position + Vector2(0, r.size.y - tx.get_height()), Vector2(tx.get_width(), tx.get_height())), false, mod)
	else:
		draw_rect(r.grow(-2), Color(MAGIC, mod.a))
	if def_id in ["organ.incubator", "organ.hunter_nest", "organ.bone_cradle", "organ.fungal_womb"]:
		_draw_summon_portal(uid, r)
	if uid == hover_uid or uid == selected_uid:
		draw_rect(r.grow(1), Color(TREASURE, 0.9), false, 1.0)
		if not (o.get("runes", []) as Array).is_empty():
			var rad: float = sp.runes.aura_radius(uid) * CS
			draw_arc(r.get_center(), rad, 0.0, TAU, 64, Color(MAGIC, 0.35), 1.0)
	var sockets: Array = o.get("runes", [])
	var rk := 0
	for rid in sockets:
		if not sp.state.runes.has(rid):
			continue
		var rr: Dictionary = sp.state.runes[rid]
		var rc: Color = RUNE_COL.get(str(rr["rune"]), MAGIC)
		if not bool(rr["active"]) or st == "disabled":
			rc = Color(0.4, 0.42, 0.55)
		var rune_x := r.size.x * 0.5 - 2 + (rk - (sockets.size() - 1) * 0.5) * 6.0
		var rune_y := -14.0 if gate != null else -6.0
		var pp := (r.position + Vector2(rune_x, rune_y + roundf(sin(t * 2.0 + rk)))).floor()
		var seal := "icon." + str(rr.rune)
		if uid in [hover_uid, selected_uid] and rr.rune in Kit.RUNE_IDS:
			var spot := r.position + Vector2(r.size.x * 0.5 + (rk - (sockets.size() - 1) * 0.5) * 12 - 6, rune_y - 10)
			draw_texture_rect(Kit.tex(seal), Rect2(spot, Vector2(12, 12)), false, Color.WHITE if rr.active and st != "disabled" else Color("787986"))
			pp = spot + Vector2(4, 7)
		else:
			draw_rect(Rect2(pp + Vector2(1, 0), Vector2(2, 4)), rc)
			draw_rect(Rect2(pp + Vector2(0, 1), Vector2(4, 2)), rc)
		for l in int(rr["level"]) - 1:
			draw_rect(Rect2(pp + Vector2(l * 2, 5), Vector2(1, 1)), TREASURE)
		rk += 1
	var lv: int = int(o.get("level", 1))
	if lv > 1 or uid in [hover_uid, selected_uid]:
		var origin := Vector2(r.get_center().x - 8, r.end.y - 10)
		draw_texture_rect(Kit.tex("tier." + str(lv)), Rect2(origin, Vector2(16, 16)), false, mod)
	if not bool(o["connected"]) and def_id != "organ.heart":   # standing apart: a pulsing broken-link mark
		var bp := r.get_center() + Vector2(0, -r.size.y * 0.5 - 6)
		var a := 0.55 + 0.45 * sin(t * 4.0)
		draw_circle(bp, 4.0, Color(0, 0, 0, 0.7 * a))
		draw_line(bp + Vector2(-3, -2), bp + Vector2(-1, 0), Color(FIRE, a), 1.0)
		draw_line(bp + Vector2(1, 0), bp + Vector2(3, 2), Color(FIRE, a), 1.0)
	var ratio := float(o["hp"]) / maxf(1.0, float(o["max_hp"]))
	if ratio < 1.0:
		# Core health sits in the pedestal rim instead of cutting through the gem.
		var bar := Rect2(r.position + Vector2(2, -3), Vector2(r.size.x - 4, 2))
		if def_id == "organ.heart":
			bar = Rect2(r.position + Vector2(5, r.size.y - 3), Vector2(r.size.x - 10, 2))
		draw_rect(bar, Color(0, 0, 0, 0.75))
		draw_rect(Rect2(bar.position, Vector2(floorf(bar.size.x * ratio), 2)), MAGIC if ratio > 0.25 else FIRE)
	var om := 0
	for m in o.get("mutations", []):
		draw_rect(Rect2(r.position + Vector2(r.size.x - 3 - om * 3, r.size.y - 3), Vector2(2, 2)), MAGIC)
		om += 1
	var pr := int(o.get("priority", 1))
	if pr != 1:
		draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(2, 2)), TREASURE if pr == 2 else Color("6a7290"))
	if float(o.get("seized_t", 0.0)) > 0.0:   # Nerve Labyrinth: a voice of the Chorus holds this structure
		if not sp.chorus.active():
			_draw_seized(r, float(o["seized_t"]))
	if float(o.get("tuned_t", 0.0)) > 0.0:   # Crystal Caves: the song tunes a runed structure
		draw_rect(r.grow(1), Color(SOULS, 0.35 + 0.3 * sin(t * 8.0)), false, 1.0)
	if st == "asleep" or st == "dormant" or float(o.get("lull_t", 0.0)) > 0.0:
		var zp := r.position + Vector2(r.size.x - 5, 4 - fmod(t * 5.0, 5.0))
		draw_string(Kit.pixel_font(), zp, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.8, 0.85, 1.0, 0.9))
	if st == "disabled":
		var c := r.get_center().floor()
		for k in range(-3, 4):
			draw_rect(Rect2(c + Vector2(k, k), Vector2(1, 1)), ANCIENT)
			draw_rect(Rect2(c + Vector2(k, -k), Vector2(1, 1)), ANCIENT)


## A living thread of memory: a violet strand joining the neighbouring thread cells, with a slow pulse running along it.
func _draw_thread(g, c: Vector2i, r: Rect2, n: int) -> void:
	if sp.chorus.active():
		var mask := 0
		for i in NerveArt.PORTS.size():
			var next: Vector2i = c + NerveArt.PORTS[i]
			if g.in_bounds(next) and g.tissue_at(next) == Grid.T_THREAD:
				mask |= 1 << i
		var shimmer := 0.84 + 0.14 * sin(t * 1.8 - float(c.x + c.y) * 0.7)
		_biome_tile(NERVE_ATLAS, 16 + mask, r, Color(1, 1, 1, shimmer))
		if (n + int(t * 3.0)) % 13 == 0:
			draw_rect(Rect2(r.get_center().floor(), Vector2.ONE), Color("f6dcff", 0.8))
		return
	var ctr := r.get_center()
	var col := Color("ffd2ff")
	var pulse := 0.55 + 0.4 * sin(t * 2.2 - float(c.x + c.y) * 0.6)
	var any := false
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if g.in_bounds(c + d) and g.tissue_at(c + d) == Grid.T_THREAD:
			any = true
			var e := ctr + Vector2(d) * (CS * 0.5)
			var wob := Vector2(d.y, d.x) * sin(t * 1.5 + n) * 1.0
			draw_line(ctr + Vector2(0, 1), e + wob + Vector2(0, 1), Color("1a0f24", 0.6), 3.0)
			draw_line(ctr, e + wob, Color("d06cf0", 0.95), 3.0)
			draw_line(ctr, e + wob, Color(col, pulse), 1.0)
	if not any:
		draw_circle(ctr, 2.0, Color(col, pulse))
	draw_circle(ctr, 7.0, Color("d06cf0", 0.08 + 0.07 * pulse))
	if (n * 7 + int(t * 2.0)) % 11 == 0:
		draw_rect(Rect2(ctr + Vector2(-1, -1), Vector2(2, 2)), Color("f0e4ff", 0.9))


## A seized structure: violet threads wrap it and a pale mask looks out of it.
func _draw_seized(r: Rect2, left: float) -> void:
	var col := Color("c79be8")
	draw_rect(r, Color(MAGIC, 0.18 + 0.08 * sin(t * 4.0)))
	for i in 3:
		var y := r.position.y + 3.0 + float(i) * (r.size.y - 6.0) / 2.0 + sin(t * 3.0 + i) * 1.5
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y + 2.0), Color(col, 0.75), 1.0)
	var m := r.get_center().floor() + Vector2(0, -2)
	draw_rect(Rect2(m + Vector2(-3, -3), Vector2(6, 6)), Color("f0e4ff", 0.85))
	draw_rect(Rect2(m + Vector2(-2, -1), Vector2(1, 1)), Color("2b1a3a"))
	draw_rect(Rect2(m + Vector2(1, -1), Vector2(1, 1)), Color("2b1a3a"))
	draw_rect(Rect2(m + Vector2(-1, 1), Vector2(2, 1)), Color("2b1a3a"))
	draw_string(Kit.pixel_font(), r.position + Vector2(1, r.size.y + 7), "%d" % ceili(left), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col)


func _draw_summon_portal(uid: int, r: Rect2) -> void:
	var queued: int = (sp.state.breeding.get(uid, {}).get("queue", []) as Array).size()
	if queued == 0:
		return
	var bp: float = sp.creatures.breed_progress(uid)
	var c := r.get_center() + Vector2(0, 1)
	var active: bool = sp.economy.is_working(uid) and bp < 1.0
	if str(sp.state.organs[uid]["def"]) == "organ.incubator":
		# Five brass-set cells below the threshold; the arch itself stays readable.
		var base := (r.position + Vector2(5, r.size.y)).floor()
		draw_rect(Rect2(base, Vector2(22, 4)), Color("181923"))
		for i in 5:
			var segment := base + Vector2(2 + 4 * i, 1)
			draw_rect(Rect2(segment, Vector2(2, 2)), Color("65564e"))
			var amount := clampf(bp * 5.0 - i, 0.0, 1.0)
			if amount > 0.0:
				draw_rect(Rect2(segment, Vector2(ceilf(amount * 2.0), 2)),
					Color("a5e5d6") if active else Color("afa1b9"))
	else:
		RitualMotion.charge(self, c, bp, t, active)
	draw_string(Kit.pixel_font(), r.position + Vector2(r.size.x - 4, r.size.y + 4), str(queued), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("e4d8ff"))


## A map counterpart of the currently available shortcut in the first-dawn card.
func _draw_lesson_target() -> void:
	var r := Rect2()
	if sp.state.organs.has(lesson_gate):
		r = organ_rect(lesson_gate).grow(2.0)
	elif sp.state.units.has(lesson_ally):
		var p := unit_screen_pos(sp.state.units[lesson_ally])
		r = Rect2(p - Vector2(9, 17), Vector2(18, 23))
	elif carry_uid >= 0 and lesson_preview_hall >= 0 and lesson_preview_hall < sp.state.grid.rooms.size():
		var hall: Rect2i = sp.state.grid.rooms[lesson_preview_hall]
		r = Rect2(cell_center(hall.position) - Vector2.ONE * (CS * 0.5), Vector2(hall.size) * CS).grow(1.0)
	else:
		return
	var edge := Color(Color("9aeee0"), 0.72 + 0.20 * sin(t * 3.4))
	for x in [-1, 1]:
		for y in [-1, 1]:
			var corner := _snap_sprite(r.get_center() + r.size * Vector2(x, y) * 0.5)
			draw_polyline(PackedVector2Array([corner - Vector2(x * 4, 0), corner, corner - Vector2(0, y * 4)]), edge, 1.0)
	var top := _snap_sprite(Vector2(r.get_center().x, r.position.y - 3.0))
	draw_polyline(PackedVector2Array([top + Vector2(-3, -3), top, top + Vector2(3, -3)]), edge, 1.0)


## Pose signals from the simulation, not new behavior. A sapper only kneels after reaching its target.
static func catacomb_pose(u: Dictionary) -> String:
	if str(u["def"]) == "species.nerve_stalker" and bool(u.get("hidden", false)):
		return "disguise"
	if str(u["def"]) == "enemy.sapper" and str(u.get("state", "")) == "sabotage" and float(u.get("cut_t", 0.0)) > 0.0:
		return "work"
	return ""


## Guard walk contacts follow distance travelled, even when combat speed changes.
static func guard_frame(state: String, travel: float, progress: float) -> int:
	match state:
		"move":
			return [0, 1, 0, 2][posmod(floori(travel / 4.0), 4)]
		"attack", "work":
			return 3 if progress >= 0.22 and progress < 0.82 else 0
	return 0


func _draw_guard(u: Dictionary, state: String, p: Vector2, face: int, elapsed: float, tint: Color) -> void:
	var row := GUARD_ROWS.find(u.def)
	var progress := fposmod(t * 3.0, 1.0) if state == "work" else clampf(elapsed / maxf(0.01, _anim_len(u.def, "attack")), 0.0, 1.0)
	var frame := guard_frame(state, guard_stride.get(u.uid, 0.0), progress)
	var offset := 0.0
	if state == "attack":
		p += _attack_shift(u.uid, progress, face)
	elif state == "work":
		offset = -1.0 if progress < 0.22 else 3.0 * sin(PI * (progress - 0.22) / 0.78)
	var feet := _snap_sprite(p + Vector2(face * offset, 5))
	draw_set_transform(feet, 0.0, Vector2(face, 1))
	draw_texture_rect_region(GUARD_ATLAS, Rect2(-12, -24, 24, 24), Rect2(frame * 64, row * 64, 64, 64), tint)
	draw_set_transform(Vector2.ZERO)


static func chapel_boss_frame(state: String, travel: float, progress: float, impact: bool) -> int:
	if impact:
		return 3
	match state:
		"brand", "swell", "cloud", "bloom", "quarantine", "surge", "sample", "erupt", "lull", "last", "grasp", "boring", "dawn", "flare", "oldflare", "rewrite", "drain", "shard":
			return 2
		"attack":
			return 2 if progress < 0.32 else (3 if progress < 0.82 else 0)
		"move":
			return posmod(floori(travel / 4.0), 2)
	return 0


const CAST_COLORS := {
	Obsidian.HUNGER: Color("beee65"), Obsidian.KASSIAN: Color("ffac43"), Obsidian.MOTHER: Color("71edba"),
	Obsidian.KEEPER: Color("6dcfff"), Obsidian.COLLECTOR: Color("ffc055"),
	Obsidian.COLOSSUS: Color("ff7535"), Obsidian.GUARDIAN: Color("94e6ff"),
	Obsidian.CHORUS: Color("dd99ff"), Obsidian.DRILL: Color("ffa549"),
	Obsidian.ARCHON: Color("ffe99a"), Obsidian.VOSS: Color("5bffe8"),
	Obsidian.VOID_KING: Color("bf76ff"),
}


## Seven-pixel crests. Each row is a bit mask, shared by the health rail and arena.
const CRESTS := {
	Obsidian.KASSIAN: [28, 62, 127, 73, 107, 42, 8],
	Obsidian.HUNGER: [65, 99, 85, 0, 85, 99, 62],
	Obsidian.MOTHER: [8, 28, 54, 127, 8, 42, 28],
	Obsidian.KEEPER: [8, 8, 28, 54, 99, 62, 28],
	Obsidian.COLLECTOR: [62, 34, 28, 8, 28, 54, 62],
	Obsidian.COLOSSUS: [8, 42, 93, 65, 85, 54, 28],
	Obsidian.GUARDIAN: [8, 28, 54, 99, 54, 28, 8],
	Obsidian.CHORUS: [7, 5, 5, 5, 61, 123, 48],
	Obsidian.DRILL: [127, 34, 62, 20, 28, 8, 8],
	Obsidian.ARCHON: [73, 42, 28, 119, 28, 42, 73],
	Obsidian.VOSS: [28, 34, 93, 85, 92, 33, 30],
	Obsidian.VOID_KING: [73, 107, 127, 62, 34, 62, 0],
}
const PHASE_TIME := 0.94
var phase_changes := {}


static func crest(canvas: CanvasItem, id: String, center: Vector2, scale_px: int, color: Color) -> void:
	var rows: Array = CRESTS.get(id, [])
	for y in rows.size():
		for x in 7:
			if int(rows[y]) & (1 << (6 - x)):
				var pixel := center + Vector2(x - 3, y - 3) * scale_px
				canvas.draw_rect(Rect2(pixel.round(), Vector2.ONE * scale_px), color)


func _draw_phase_changes(bounds: Rect2) -> void:
	for uid in phase_changes:
		if not sp.state.units.has(uid):
			continue
		var u: Dictionary = sp.state.units[uid]
		var at := unit_screen_pos(u)
		if not bounds.has_point(at):
			continue
		var k := clampf((t - float(phase_changes[uid])) / PHASE_TIME, 0, 1)
		var hue: Color = CAST_COLORS.get(u.def, Kit.BRASS)
		hue.a = 1.0 - smoothstep(0.65, 1.0, k)
		var center := (at - Vector2(0, 42 + 7 * (1 - pow(1 - k, 3)))).round()
		draw_rect(Rect2(center - Vector2(5, 4), Vector2(11, 9)), Color(Kit.OUTLINE, hue.a))
		draw_rect(Rect2(center - Vector2(4, 5), Vector2(9, 11)), Color(Kit.OUTLINE, hue.a))
		crest(self, u.def, center, 1, hue)
		for side in [-1, 1]:
			for i in int(u.phase):
				var ray := center + Vector2(side * (7 + i * 3 + floorf(k * 3)), -1)
				draw_rect(Rect2(ray, Vector2(1, 3)), hue)


func _draw_chapel_boss(u: Dictionary, state: String, p: Vector2, face: int, elapsed: float, tint: Color, charge: float) -> void:
	var motion: Dictionary = chime_motion[u.uid]
	var since := int(sp.state.tick) - int(_cast_impacts.get(u.uid, -100))
	var fraction := elapsed / maxf(0.01, _anim_len(u.def, "attack"))
	var frame := chapel_boss_frame(state, motion.distance, fraction, since >= 0 and since < 3)
	var shift := Vector2.ZERO
	if state in ["weathered", "overheat", "unstable"]:
		tint *= Color("ffb28e") if state == "overheat" else Color("c2d7ed")
		shift.x = roundf(sin(t * 18.0))
	if frame == 2 and charge >= 0.0:
		shift = Vector2(-face, -roundf(charge * 3.0))
		var hue: Color = CAST_COLORS.get(u.def, Color("beee65"))
		var start := (p + Vector2(-14, -36)).floor()
		draw_rect(Rect2(start - Vector2.ONE, Vector2(30, 4)), Kit.OUTLINE)
		draw_rect(Rect2(start, Vector2(roundf(28 * charge), 2)), hue)
	elif state == "attack" and since >= 3:
		shift = _attack_shift(u.uid, fraction, face)
	elif frame == 3:
		shift = Vector2(2 * face, 1)
	elif frame == 1:
		shift.y = -1
	draw_set_transform(_snap_sprite(p + shift + Vector2(0, 6)), 0.0, Vector2(face, 1))
	draw_texture_rect(Kit.chime_tile(motion.row, frame), Rect2(-BOSS_SIDE / 2, -BOSS_SIDE, BOSS_SIDE, BOSS_SIDE), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_chime_unit(u: Dictionary, state: String, p: Vector2, face: int, elapsed: float, tint: Color) -> void:
	var motion: Dictionary = chime_motion[u.uid]
	var row := int(motion.row)
	var fraction := clampf(elapsed / maxf(0.01, _anim_len(u.def, "attack")), 0.0, 1.0)
	if state == "work":
		fraction = fposmod(t * 3.0, 1.0)
	var frame := guard_frame(state, motion.distance, fraction)
	if u.def in Kit.COURT:
		frame = chapel_boss_frame(state, motion.distance, fraction, false)
	var side := 18.0 if row == 2 else 24.0
	var lift := 0.0
	if state == "move" and row == 2:
		var step := fposmod(float(motion.distance) / OOZE_CYCLE_PX, 1.0)
		frame = [0, 1, 2, 1][floori(step * 4.0)]
		lift = roundf(10.0 * step * (1.0 - step))
	elif state == "attack":
		p += _attack_shift(u.uid, fraction, face)
	if str(u.def).begins_with("enemy.") and row != 3:
		var notch := (p + Vector2(0, 6)).floor()
		draw_rect(Rect2(notch - Vector2(4, 1), Vector2(9, 3)), Kit.OUTLINE)
		for dx in [-3, 0, 3]:
			draw_rect(Rect2(notch + Vector2(dx, -1 if dx else 0), Vector2(2, 2)), Color("ff8265"))
	elif row == 3:
		var allied := u.has("wolf_rank")
		tint *= Color("86ffdf") if allied else Color("ff9db7")
		_feet_glow(p, Kit.VERDIGRIS if allied else Color("f34473"), 0.62)
		var rank := int(u.get("wolf_rank", u.get("rival_rank", 0)))
		if rank > 0:
			side += 4.0
			var start := (p + Vector2(-2 * rank, 7)).round()
			draw_rect(Rect2(start, Vector2(rank * 4 + 1, 5)), Kit.OUTLINE)
			for i in rank:
				draw_rect(Rect2(start + Vector2(i * 4 + 1, 1), Vector2(3, 3)), Kit.VERDIGRIS if allied else Kit.BRASS)
	draw_set_transform(_snap_sprite(p + Vector2(0, 5 - lift)), 0.0, Vector2(face, 1))
	draw_texture_rect(Kit.chime_tile(row, frame), Rect2(-side * 0.5, -side, side, side), false, tint)
	draw_set_transform(Vector2.ZERO)


## Draw once after depth-sorted actors. A later sprite must not erase a wounded ally's bar.
var _plates: Array[Dictionary] = []


static func health_pixels(hp: float, maximum: float) -> int:
	if hp <= 0.0:
		return 0
	if hp >= maximum:
		return 12
	return clampi(roundi(hp * 12.0 / maximum), 1, 11)


static func plate_position(anchor: Vector2, taken: Array[Rect2]) -> Vector2:
	var candidate := Rect2(anchor.floor(), Vector2(14, 6))
	for attempt in taken.size() + 1:
		var blocked := false
		for other in taken:
			if candidate.intersects(other):
				blocked = true
				break
		if not blocked:
			break
		candidate.position.y -= 6
	taken.append(candidate)
	return candidate.position


func _draw_health_plates() -> void:
	var taken: Array[Rect2] = []
	var ink := Color("100f1d")
	for entry in _plates:
		var pos := plate_position(entry.anchor, taken)
		var ally: bool = entry.ally
		var tint := Color("61e2cd") if ally else Color("fa765c")
		var shine := Color("c2fff0") if ally else Color("ffd2a1")
		var width: int = entry.width
		draw_rect(Rect2(pos, Vector2(14, 4)), ink)
		draw_rect(Rect2(pos + Vector2.ONE, Vector2(12, 2)), Color("412b40"))
		draw_rect(Rect2(pos + Vector2.ONE, Vector2(width, 2)), tint)
		draw_rect(Rect2(pos + Vector2.ONE, Vector2(width, 1)), shine if width <= 3 else tint.lightened(0.26))
		if ally:
			# One central tab for the guard, two fangs for an invader.
			draw_rect(Rect2(pos + Vector2(5, 4), Vector2(4, 2)), ink)
			draw_rect(Rect2(pos + Vector2(6, 3), Vector2(2, 2)), shine)
		else:
			for x in [0, 11]:
				draw_rect(Rect2(pos + Vector2(x, 4), Vector2(3, 2)), ink)
				draw_rect(Rect2(pos + Vector2(x + 1, 3), Vector2(1, 2)), tint)
		if entry.shield:
			draw_rect(Rect2(pos + Vector2(1, 0), Vector2(12, 1)), Color("fff0a2"))


func _draw_unit(u: Dictionary) -> void:
	var uid := int(u["uid"])
	var p := unit_screen_pos(u)
	var def_id := str(u["def"])
	var squash := 0.0    # +: wider and lower (wind-up / landing), -: taller
	var art_id := Obsidian.BARE if def_id == Obsidian.KASSIAN and bool(u.get("unhelmed", false)) else Obsidian.form_art(u)
	var custom_boss := def_id in [Obsidian.KASSIAN, Obsidian.HUNGER, Obsidian.MOTHER, Obsidian.KEEPER, Obsidian.COLLECTOR, Obsidian.COLOSSUS, Obsidian.GUARDIAN, Obsidian.CHORUS, Obsidian.DRILL, Obsidian.ARCHON, Obsidian.VOSS, Obsidian.VOID_KING]
	var procedural := anim_info(art_id).is_empty() or (bool(u.get("boss", false)) and not custom_boss)
	var ground := p
	if recoils.has(uid):
		var fade := 1.0 - clampf((t - float(recoils[uid].t0)) / 0.14, 0.0, 1.0)
		p += Vector2(recoils[uid].shift) * fade * fade
	var face := int(facing.get(uid, -1 if u.team == "order" else 1))
	if procedural and not chime_motion.has(uid) and not u.has("bell_slot") and acts.has(uid):
		var a: Dictionary = acts[uid]
		var k := (t - float(a["t0"])) / _anim_len(def_id, str(a["k"]))
		if str(a["k"]) == "attack":
			p += _attack_shift(uid, k, face)
			squash = 1.0 if k < 0.22 else (-1.0 if k < 0.52 else 0.0)
		else:                # hurt: knocked back a step, squashed
			squash = 1.0 if k < 0.5 else 0.0
	var moving := not (u["path"] as Array).is_empty()
	var stone_gait := def_id == STONE_GOLEM and moving and not acts.has(uid)
	var stone_travel := float(_golem_stride.get(uid, 0.0)) if stone_gait else 0.0
	var stone_phase := fposmod(stone_travel, GOLEM_STEP_PX) / GOLEM_STEP_PX
	var bob := 0.0
	if stone_gait:
		# Hold the planted foot, then raise the body during the passing pose.
		bob = -1.0 if stone_phase >= 0.43 and stone_phase < 0.85 else 0.0
	elif def_id in [SOUL_WISP, Obsidian.ECHO, Obsidian.CHORUS, Obsidian.LANTERN]:
		bob = _wisp_hover(t, uid, moving and not acts.has(uid))
	elif moving and def_id != STONE_GOLEM and def_id != OOZE and def_id != "species.skull":
		bob = -1.0 if fmod(t * 6.0 + uid, 2.0) < 1.0 else 0.0
	var hidden := bool(u.get("hidden", false))
	if def_id in [SOUL_WISP, "species.skull", Obsidian.LANTERN]:
		draw_rect(Rect2((ground + Vector2(-4, 5)).floor(), Vector2(8, 1)), Color(0, 0, 0, 0.26))
	else:
		draw_rect(Rect2((p + Vector2(-5, 5)).floor(), Vector2(10, 2)), Color(0, 0, 0, 0.35))
	if def_id == "species.zero":
		draw_circle(p + Vector2(0, -2), 12.0, Color(SOULS, 0.07 + 0.04 * sin(t * 2.0)))
	elif def_id == SOUL_WISP:
		var lift := p + Vector2(0, -4.0 + bob)
		draw_circle(_snap_sprite(lift), 9.0, Color(SOULS, 0.08))
		if moving and not acts.has(uid):
			draw_rect(Rect2(_snap_sprite(lift + Vector2(-face * 6, 4)), Vector2.ONE), Color(SOULS, 0.53))
			draw_rect(Rect2(_snap_sprite(lift + Vector2(-face * 8, 6)), Vector2.ONE), Color(SOULS, 0.24))
	if def_id == Obsidian.LANTERN:
		draw_circle(_snap_sprite(p + Vector2(0, -8 + bob)), 10.0, Color(AlliedArt.FLASH, 0.08))
	elif def_id == Obsidian.THRALL and sp.state.grid.tissue_at(sp.creatures.cell_of(u)) == Grid.T_WATER:
		var radius := 4.0 + fposmod(t * 11.0, 3.0) if moving else 4.5
		draw_arc((p + Vector2(0, 4)).floor(), radius, 0.2, PI - 0.2, 12, Color(AlliedArt.SHOCK, 0.53), 1.05)
	var rn: Dictionary = u.get("runes", {})
	var rcp: Array = u.get("recipes", [])
	if not rcp.is_empty():
		var gc := Color(str(Defs.RECIPES[rcp[0]]["glow"]))
		_feet_glow(p, gc, 0.30 + 0.12 * sin(t * 4.0 + uid))
	elif not rn.is_empty():
		var best := ""
		for k in ["rune.fire", "rune.lightning", "rune.ice"]:
			if rn.has(k):
				best = k
				break
		if best != "":
			_feet_glow(p, RUNE_COL[best], 0.22)
	if float(u.get("shield", 0.0)) > 0.0:
		draw_arc(p + Vector2(0, -3), 9.0, PI * 1.1, PI * 1.9, 8, Color("ffd2f2", 0.8), 1.0)
	if float(u.get("grave_rally_t", 0.0)) > 0.0:
		var pin := (p + Vector2(-7, -4)).floor()
		draw_line(pin, pin + Vector2(0, -5), Color("e5c493", 0.9), 1.0)
		draw_line(pin + Vector2(0, -5), pin + Vector2(4, -4), Color("e5c493", 0.85), 1.0)
	if float(u.get("crypt_parry_t", 0.0)) > 0.0:
		draw_arc(p + Vector2(0, -5), 10.0, 3.6, 5.83, 12, Color("c7e7e0", 0.82), 1.0)
	if float(u.get("prism_t", 0.0)) > 0.0:
		var glint := (p + Vector2(8, -8)).floor()
		draw_polyline(PackedVector2Array([glint + Vector2(0, -3), glint + Vector2(3, 0), glint + Vector2(0, 3),
			glint + Vector2(-3, 0), glint + Vector2(0, -3)]), Color("bde9dc", 0.87), 1.0)
	if float(u.get("jelly_guard_t", 0.0)) > 0.0:
		draw_arc(p + Vector2(0, -4), 10.0, PI * 1.11, PI * 1.89, 8, Color("a6c1ba", 0.80), 1.0)
	if float(u.get("rampart_hp", 0.0)) > 0.0:
		var ward_center := p + Vector2(0, -4)
		var shield_rim := PackedVector2Array([ward_center + Vector2(-9, 3), ward_center + Vector2(-8, -3),
			ward_center + Vector2(0, -8), ward_center + Vector2(8, -3), ward_center + Vector2(9, 3)])
		draw_polyline(shield_rim, Color("b0d7b4", 0.82), 1.0)
	var is_boss := bool(u.get("boss", false))
	if is_boss and not SecretArt.child(u):
		_draw_boss_marks(u, p)
	if custom_boss:
		draw_rect(Rect2((ground + Vector2(-11, 5)).floor(), Vector2(22, 3)), Color(0, 0, 0, 0.35))
	var tx := tex(def_id + (".unhelmed" if bool(u.get("unhelmed", false)) else ""))
	if int(t * 2.0 + uid * 0.37) % 2 == 1:   # pack characters breathe: two idle frames
		var f2 := tex(def_id + ".1")
		if f2 != null:
			tx = f2
	var mod := Color.WHITE
	if hidden and def_id != "species.nerve_stalker":
		mod = Color(1, 1, 1, 0.55)
	mod = _impact_color(uid, mod)
	if str(u["team"]) == "abyss" and bool(sp.state.starving):
		mod = mod * Color(0.8, 0.8, 0.9)
	var mirrored_copy := SecretArt.mirror(u)
	if mirrored_copy:
		mod *= Color("c2a2eb")
		_feet_glow(p, SecretArt.COPY, 0.62)
	var sz := 24.0 if is_boss else 16.0
	var dst := Rect2(_snap_sprite(p + Vector2(-sz * 0.5, -sz + 5.0 + bob)), Vector2(sz, sz))
	var st := "move" if moving else "idle"
	var t0 := float(uid) * 0.37
	if acts.has(uid):
		st = str(acts[uid]["k"])
		t0 = float(acts[uid]["t0"])
	var job := catacomb_pose(u)
	if job != "":
		st = job
	var progress := brand_progress(u) if def_id == Obsidian.KASSIAN else -1.0
	var swell := hunger_progress(u)
	if progress >= 0.0:
		st = "brand"
		var target := int(u["brand"]["target"])
		if sp.state.organs.has(target):
			var dx := organ_rect(target).get_center().x - p.x
			face = -1 if dx < -2.0 else (1 if dx > 2.0 else face)
	if swell >= 0.0:
		st = "swell"
	var cloud := FungalArt.cloud(u)
	if not cloud.is_empty():
		st = "cloud"
	elif def_id == Obsidian.MOTHER and bool(u.get("rooted", false)) and not acts.has(uid):
		st = "bloom"
	var keeper: Dictionary = _keeper_casts.get(uid, {})
	var imminent := ""
	if keeper.has("surge") and (not keeper.has("flood") or float(keeper["surge"]["left"]) <= float(keeper["flood"]["left"])):
		imminent = "surge"
	elif keeper.has("flood"):
		imminent = "flood"
	if imminent != "":
		st = "quarantine" if imminent == "flood" else "surge"
	var essence := SeekerArt.cargo(u)
	if essence > 0.0 and str(u["state"]) == "flee":
		st = "loot_run"
	var sample := CollectorArt.sample(sp, u)
	var carried := CollectorArt.carried(u)
	if not sample.is_empty():
		st = "sample"
		var dist := organ_rect(sample["target"]).get_center().x - p.x
		face = -1 if dist < -1.0 else (1 if dist > 1.0 else face)
	elif def_id == Obsidian.ARCHIVIST and carried > 0 and not acts.has(uid):
		st = "carry"
	elif def_id == Obsidian.COLLECTOR and int(u["phase"]) >= 3 and carried > 0 and not moving and not acts.has(uid):
		st = "shard"
	var eruption: Dictionary = _eruptions.get(uid, {})
	if not eruption.is_empty():
		st = "erupt"
	var prayer := GuardianArt.cast(u)
	if not prayer.is_empty():
		st = str(prayer["kind"])
	var chorus: Dictionary = _chorus_bosses.get(uid, {})
	if not chorus.get("targets", []).is_empty():
		st = "grasp"
	elif not chorus.get("drain", []).is_empty():
		st = "drain"
	var drill_pose := DawnDrillArt.pose(u)
	if not drill_pose.is_empty() and (drill_pose["state"] != "overheat" or not acts.has(uid)):
		st = str(drill_pose["state"])
	var archon := PrimordialArt.pose(u)
	if not archon.is_empty() and (archon["state"] != "weathered" or not acts.has(uid)):
		st = str(archon["state"])
	var secret := SecretArt.pose(u)
	if not secret.is_empty() and (secret["state"] != "unstable" or not acts.has(uid)):
		st = str(secret["state"])
	var role_age := t - float(_role_beats.get(uid, {}).get("t0", -100.0))
	if float(u.get("lamp_shutter_t", 0.0)) > 0.0 and art_id == "form.shutter_lamp" and st in ["idle", "move"]:
		st = "closed_lamp"
	if role_age < AlliedArt.POSE:
		st = "role_skill"
	var info := anim_info(art_id) if not is_boss or custom_boss else {}
	var fr := 0
	if not info.is_empty() and (info["states"] as Dictionary).has(st):
		fr = int((t - t0) * float(info["states"][st]["fps"]))
		if st in ["idle", "move", "bloom", "carry", "shard", "drain", "overheat", "weathered", "unstable", "child", "loot_run"]:
			fr = posmod(fr, int(info["states"][st]["frames"]))
	if st in ["lull", "last"]:
		fr = clampi(int(float(prayer["progress"]) * 6.0), 0, 5)
	elif st == "erupt":
		fr = clampi(int(float(eruption["progress"]) * 6.0), 0, 5)
	elif st == "role_skill":
		fr = clampi(int(role_age * 16.0), 0, 5)
	elif st == "rewrite":
		fr = clampi(int(float(secret["progress"]) * 6.0), 0, 5)
	elif st == "child" and not moving:
		fr = 0 if posmod(int(t * 3.0), 4) < 2 else 4
	elif st in ["flare", "oldflare"]:
		fr = clampi(int(float(archon["progress"]) * 6.0), 0, 5)
	elif st in ["boring", "dawn"]:
		fr = clampi(int(float(drill_pose["progress"]) * 6.0), 0, 5)
	elif st == "grasp":
		fr = clampi(int(float(chorus["progress"]) * 6.0), 0, 5)
	elif st == "sample":
		fr = clampi(int(float(sample["progress"]) * 6.0), 0, 5)
	elif st in ["carry", "loot_run"] and not moving:
		fr = 0
	elif st == "brand":
		fr = mini(5, int(progress * 6.0))
	elif imminent != "":
		var phase := int(u["phase"]) - 1
		var total := float(Defs.BOSSES[Obsidian.KEEPER]["phases"][phase]["telegraph"])
		fr = clampi(int((1.0 - float(keeper[imminent]["left"]) / total) * 6.0), 0, 5)
	elif st == "cloud":
		fr = clampi(int(float(cloud["progress"]) * 6.0), 0, 5)
	elif st == "swell":
		fr = clampi(int(swell * float(info["states"][st]["frames"])), 0, int(info["states"][st]["frames"]) - 1)
	elif st == "work":
		var cut_time := float(Defs.RAIDS["enemy.sapper"]["cut_time"])
		fr = clampi(int(float(u.get("cut_t", 0.0)) / cut_time * 6.0), 0, 5)
	elif st == "disguise":
		fr = 0
	# Keep the heavy gait and slime compression tied to actual travel.
	if st == "move" and def_id == STONE_GOLEM:
		fr = int(stone_travel / (GOLEM_STEP_PX * 2.0) * 8.0) if _golem_stride.has(uid) else 0
	elif st == "move" and def_id == OOZE:
		fr = int(float(_ooze_stride.get(uid, 0.0)) / OOZE_CYCLE_PX * 8.0)
	var anim_p := p + Vector2(0, bob) if def_id == SOUL_WISP else p
	if chime_motion.has(uid) and art_id in Kit.CHAPEL_BOSSES:
		var charge := maxf(maxf(progress, swell), float(cloud.get("progress", -1.0)))
		match st:
			"quarantine", "surge":
				var telegraph := float(Defs.BOSSES[def_id].phases[int(u.phase) - 1].telegraph)
				charge = 1.0 - float(keeper[imminent].left) / maxf(0.01, telegraph)
			"sample": charge = sample.progress
			"erupt": charge = eruption.progress
			"lull", "last": charge = prayer.progress
			"grasp": charge = chorus.progress
			"boring", "dawn": charge = drill_pose.progress
			"flare", "oldflare": charge = archon.progress
			"rewrite": charge = secret.progress
		_draw_chapel_boss(u, st, p, face, t - t0, mod, minf(charge, 1.0))
	elif chime_motion.has(uid) and st == "role_skill" and art_id in Kit.CHIME_GROUPS[2]:
		_draw_chime_unit(u, "attack", p, face, role_age / AlliedArt.POSE * _anim_len(u.def, "attack"), mod)
	elif chime_motion.has(uid) and st in ["idle", "move", "attack", "hurt", "work", "carry"]:
		_draw_chime_unit(u, st, p, face, t - t0, mod)
	elif u.has("bell_slot") and def_id in GUARD_ROWS:
		_draw_guard(u, st, p, face, t - t0, mod)
	elif not info.is_empty() and _draw_anim(art_id, st, fr, anim_p, face, mod):
		pass
	elif tx != null:
		if squash == 0.0 and not moving and def_id != SOUL_WISP and tex(def_id + ".1") == null and fmod(t * 1.6 + float(uid) * 0.53, 2.0) < 1.0:
			squash = 1.0   # breathing: a one-pixel squash every other beat
		if squash != 0.0:
			var w := sz + 2.0 * squash
			var h := sz - squash
			dst = Rect2(_snap_sprite(Vector2(p.x - w * 0.5, dst.end.y - h)), Vector2(w, h))
		var walk := tex("walk." + def_id) if st == "move" else null
		var mirrored := int(facing.get(uid, 1)) < 0
		if walk != null:
			var frame := posmod(int(t * 8.0 + uid), 4)
			if stone_gait:
				# The strip is [standing, left contact, standing, right contact].
				# After impact keep the corresponding foot forward until weight transfers.
				var last_contact := 3 if stone_travel < GOLEM_STEP_PX else 1
				frame = 0 if not _golem_stride.has(uid) or stone_phase >= 0.43 else last_contact
			elif def_id == OOZE:
				frame = _ooze_frame(uid)
			if mirrored:
				draw_set_transform(Vector2(dst.get_center().x, 0), 0.0, Vector2(-1, 1))
				dst.position.x = -dst.size.x / 2.0
			draw_texture_rect_region(walk, dst, Rect2(frame * 16, 0, 16, 16), mod)
			if mirrored:
				draw_set_transform(Vector2.ZERO)
		elif mirrored:
			draw_texture_rect(tx, Rect2(dst.position + Vector2(dst.size.x, 0), Vector2(-dst.size.x, dst.size.y)), false, mod)
		else:
			draw_texture_rect(tx, dst, false, mod)
	else:
		draw_circle(p, 5.0, MAGIC if str(u["team"]) == "abyss" else TREASURE)
	var ratio := float(u["hp"]) / maxf(1.0, float(u["max_hp"]))
	if float(u.get("charmed_t", 0.0)) > 0.0:   # enthralled by the Mother of Plague
		draw_arc((p + Vector2(0, -15 + bob)).floor(), 4.0, 0.0, TAU, 12, Color(SOULS, 0.9), 1.0)
		draw_circle((p + Vector2(0, -15 + bob)).floor(), 1.5, Color("ff7a8a"))
	if essence > 0.0:
		var py := -38.0 if def_id == Obsidian.BRANN else -30.0
		var text := "%d" % ceili(essence)
		var pos := (p + Vector2(-10, py + bob)).round()
		draw_rect(Rect2(pos, Vector2(23, 10)), SeekerArt.INK)
		SeekerArt.bag(self, pos + Vector2(5, 5), 2.7)
		draw_string(Kit.pixel_font(), pos + Vector2(10, 8), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, SeekerArt.ESSENCE)
	if not hidden and not is_boss and ratio > 0.0 and (ratio < 1.0 or sp.state.phase == "wave" or uid in squad):
		var rise := 22 if def_id in Obsidian.CAST else 18
		if def_id in [Obsidian.BRANN, Obsidian.REAPER]:
			rise = 30
		elif def_id == OOZE:
			rise = 15
		elif art_id in Obsidian.FORM_ART:
			rise = 25
		if u.has("chime_name") or CollectorArt.carried(u) > 0:
			rise = 36
		if essence > 0.0:
			rise = 45 if def_id == Obsidian.BRANN else 37
		var anchor := ground - Vector2(7, rise)
		if get_viewport_rect().grow(48).has_point(get_global_transform_with_canvas() * ground):
			_plates.append({"anchor": anchor, "ally": str(u.team) == "abyss",
				"width": health_pixels(float(u.hp), float(u.max_hp)),
				"shield": float(u.get("shield", 0.0)) > 0 or float(u.get("rampart_hp", 0.0)) > 0})
	if str(u["state"]) == "heal" and sp.state.units.has(int(u["target"])):
		var q := unit_screen_pos(sp.state.units[int(u["target"])])
		if q.distance_to(p) <= 2.2 * CS:
			draw_line(p, q, Color(NATURE, 0.4 + 0.3 * sin(t * 8.0)), 1.0)
	var mk := 0
	for m in u.get("mutations", []):
		draw_rect(Rect2((p + Vector2(-6 + mk * 3, 6)).floor(), Vector2(2, 2)), MAGIC)
		mk += 1
	for x in u.get("defects", []):
		draw_rect(Rect2((p + Vector2(-6 + mk * 3, 6)).floor(), Vector2(2, 2)), FIRE)
		mk += 1
	if SecretArt.rewritten(u):
		SecretArt.sigil(self, (p + Vector2(7, -13)).round(), 2.8, SecretArt.INFECT, true)
	elif float(u.get("infect_t", 0.0)) > 0.0:
		draw_rect(Rect2((p + Vector2(5, -12)).floor(), Vector2(2, 2)), NATURE)
	if float(u.get("stun_t", 0.0)) > 0.0:
		var sa := t * 8.0
		draw_rect(Rect2((p + Vector2(cos(sa) * 5.0, -14 + sin(sa) * 2.0)).floor(), Vector2(1, 1)), TREASURE)
		draw_rect(Rect2((p + Vector2(-cos(sa) * 5.0, -14 - sin(sa) * 2.0)).floor(), Vector2(1, 1)), TREASURE)
	if mirrored_copy:
		SecretArt.sigil(self, (p + Vector2(0, -26)).round(), 3.3, SecretArt.COPY)
	var pk := 0
	for k in rn:
		draw_rect(Rect2((p + Vector2(-6 + pk * 3, 9)).floor(), Vector2(2, 1)), RUNE_COL.get(k, MAGIC))
		pk += 1
	if not hidden:
		_draw_condition_marks(u, ground)
	if str(u["state"]) == "retreat" or str(u["state"]) == "recover":
		draw_arc(p, 9.0, 0.0, TAU * fmod(t, 1.0), 10, Color(NATURE, 0.6), 1.0)
	if def_id == "species.zero" and int(u.get("level", 1)) > 1:
		draw_string(Kit.pixel_font(), (p + Vector2(6, -10)).floor(), str(int(u["level"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, SOULS)


## Persistent conditions read distinctly at 1× even without their hue or a looping aura.
## Row order is fixed; two independent sources of burning share one mark.
const CONDITION_ART := [
	[[".#...", ".##..", "##.#.", "####.", ".##.."], Color("ffc483")], # flame
	[["#.#.#", "#####", ".###.", "..#..", "....."], Color("bde7f5")], # hoarfrost
	[["###.#", "##.##", "#..##", ".#.#.", "..#.."], Color("bfdb91")], # cracked shield
]


var _condition_textures: Array[ImageTexture] = []


static func condition_marks(u: Dictionary) -> Array[int]:
	var active: Array[int] = []
	if float(u.get("burn_t", 0.0)) > 0.0 or float(u.get("ember_t", 0.0)) > 0.0:
		active.append(0)
	if float(u.get("slow_t", 0.0)) > 0.0:
		active.append(1)
	if float(u.get("corrosion_t", 0.0)) > 0.0:
		active.append(2)
	return active


func _draw_condition_marks(u: Dictionary, feet: Vector2) -> void:
	var active := condition_marks(u)
	if active.is_empty():
		return
	if _condition_textures.is_empty():
		for art in CONDITION_ART:
			var pixels: Array = art[0]
			var icon := Image.create_empty(7, 7, false, Image.FORMAT_RGBA8)
			var points: Array[Vector2i] = []
			for y in pixels.size():
				for x in pixels[y].length():
					if pixels[y][x] == "#":
						points.append(Vector2i(x + 1, y + 1))
			for point in points:
				icon.fill_rect(Rect2i(point - Vector2i.ONE, Vector2i(3, 3)), Color("1e1b25"))
			for point in points:
				icon.set_pixelv(point, art[1])
			_condition_textures.append(ImageTexture.create_from_image(icon))
	var origin := (feet + Vector2(1 - active.size() * 4, 10)).floor()
	for i in active.size():
		draw_texture(_condition_textures[active[i]], origin + Vector2(i * 8, 0))


## Same live fire and vent footprint for the arena and the tactical map.
func ash_map() -> Dictionary:
	return _ash_map


func _draw_fire() -> void:
	var g = sp.state.grid
	for c in _ash_map.get("burning", []):
		var r := Rect2(ORIGIN + Vector2(c) * CS, Vector2(CS, CS))
		var heat := clampf(float(g.fire[g.idx(c)]) / 4.0, 0.45, 1.0)
		var frame := 20 + (int(t * 8.0) + _shade(c)) % 4
		draw_rect(r.grow(-1), Color(AshArt.FLAME, 0.21 + 0.14 * heat))
		_biome_tile(ASH_ATLAS, frame, r, Color(1, 1, 1, 0.76 + 0.24 * heat))
	for c in _ash_map.get("forecast", {}):
		var r := Rect2(ORIGIN + Vector2(c) * CS, Vector2(CS, CS)).grow(-1)
		draw_rect(r, Color(AshArt.WARN, 0.13))
		for y in [-1, 1]:
			for x in [-1, 1]:
				var p := r.get_center() + r.size * Vector2(x, y) * 0.5
				draw_polyline(PackedVector2Array([p - Vector2(x * 3, 0), p, p - Vector2(0, y * 3)]), AshArt.WARN, 1.2)
		if _ash_map["vents"].has(c):
			AshArt.warn_mark(self, r.get_center(), 3.0)


func eruptions() -> Dictionary:
	return _eruptions


func _draw_eruption_badges() -> void:
	for uid in _eruptions:
		var cast: Dictionary = _eruptions[uid]
		for c in cast["cells"]:
			var center := cell_center(c)
			var r := Rect2(center - Vector2.ONE * 6.0, Vector2.ONE * 12.0)
			draw_rect(r, Color(AshArt.ERUPTION, 0.10))
			draw_line(Vector2(r.position.x + 2.0, r.end.y), Vector2(r.end.x - 2.0, r.end.y), AshArt.ERUPTION, 1.0)
		var center := cell_center(cast["at"])
		if sp.state.units.has(uid):
			center = unit_screen_pos(sp.state.units[uid])
		var p := (center + Vector2(-14, -47)).round()
		draw_rect(Rect2(p, Vector2(28, 10)), AshArt.INK)
		AshArt.eruption_mark(self, p + Vector2(6, 5), 2.8)
		draw_string(Kit.pixel_font(), p + Vector2(12, 8), "%.1f" % float(cast["left"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, AshArt.ERUPTION)


func crystal_map() -> Dictionary:
	return _crystal_map


func _draw_crystal_range() -> void:
	if float(_crystal_map.get("left", 0.0)) <= 0.0:
		return
	var radius := float(_crystal_map["radius"]) * CS
	for c in _crystal_map["crystals"]:
		var at := cell_center(c)
		draw_circle(at, radius, Color(CrystalArt.LIGHT, 0.075))
		for i in 12:
			var angle := TAU * float(i) / 12.0
			draw_arc(at, radius, angle, angle + 0.39, 5, CrystalArt.INK, 3.0)
			draw_arc(at, radius, angle, angle + 0.39, 5, Color(CrystalArt.LIGHT, 0.76), 1.2)


func _draw_crystal_signs() -> void:
	var left := float(_crystal_map.get("left", 0.0))
	if left > 0.0:
		var badges: Array[Rect2] = []
		var world_bounds := get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()
		for c in _crystal_map["crystals"]:
			var p := (cell_center(c) + Vector2(-14, -25)).round()
			var badge := Rect2(p, Vector2(28, 10))
			if not world_bounds.encloses(badge) or badges.any(func(r): return r.intersects(badge.grow(6.0))):
				continue
			badges.append(badge)
			draw_rect(badge, CrystalArt.INK)
			CrystalArt.mark(self, p + Vector2(6, 5), 2.8, "crystal")
			draw_string(Kit.pixel_font(), p + Vector2(12, 8), "%.1f" % left, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, CrystalArt.LIGHT)
	for uid in _crystal_map.get("effects", {}):
		if sp.state.organs.has(uid):
			var r := organ_rect(int(uid))
			CrystalArt.mark(self, (r.get_center() + Vector2(0, -r.size.y * 0.5 - 4.0)).round(), 3.0, _crystal_map["effects"][uid])


func guardian_map() -> Dictionary:
	return _guardians


func _draw_guardian_links() -> void:
	for uid in _guardians:
		if not sp.state.units.has(uid):
			continue
		var u: Dictionary = sp.state.units[uid]
		var at := unit_screen_pos(u)
		var data: Dictionary = _guardians[uid]
		var cast: Dictionary = data["cast"]
		if not cast.is_empty():
			var radius := float(cast["radius"]) * CS
			var col := GuardianArt.MOMENT if cast["kind"] == "last" else GuardianArt.SHIELD
			draw_circle(at, radius, Color(col, 0.045))
			for i in 16:
				var arc := TAU * float(i) / 16.0
				draw_arc(at, radius, arc, arc + 0.23, 5, Color(col, 0.75), 1.4)
		var notes: Array = data["notes"]
		if notes.is_empty():
			continue
		var core := at + Vector2(0, -15.0)
		draw_arc(core, 21.0, 0.0, TAU, 48, Color(GuardianArt.SHIELD, 0.64), 1.3)
		for n in notes:
			if not sp.state.units.has(n):
				continue
			var p := unit_screen_pos(sp.state.units[n]) + Vector2(0, -8.0)
			draw_line(core, p, Color(GuardianArt.INK, 0.8), 3.8)
			draw_line(core, p, Color(GuardianArt.SHIELD, 0.78), 1.1)
			var marker := core.lerp(p, fposmod(t * 0.65 + float(n) * 0.21, 1.0)).round()
			draw_rect(Rect2(marker - Vector2.ONE, Vector2(2, 2)), GuardianArt.SHIELD)


func _draw_guardian_signs() -> void:
	for uid in _guardians:
		if not sp.state.units.has(uid):
			continue
		var data: Dictionary = _guardians[uid]
		var at := unit_screen_pos(sp.state.units[uid])
		var notes: Array = data["notes"]
		for n in notes:
			if sp.state.units.has(n):
				GuardianArt.gem(self, (unit_screen_pos(sp.state.units[n]) + Vector2(0, -25)).round(), 2.8)
		if not notes.is_empty():
			var center := (at + Vector2(0, -47)).round()
			for i in notes.size():
				GuardianArt.gem(self, center + Vector2((i - (notes.size() - 1) * 0.5) * 7.0, 0), 2.5)
		var cast: Dictionary = data["cast"]
		if not cast.is_empty():
			var col := GuardianArt.MOMENT if cast["kind"] == "last" else GuardianArt.SHIELD
			var p := (at + Vector2(-14, -58 if not notes.is_empty() else -49)).round()
			draw_rect(Rect2(p, Vector2(28, 10)), GuardianArt.INK)
			GuardianArt.gem(self, p + Vector2(6, 5), 2.4, col)
			draw_string(Kit.pixel_font(), p + Vector2(12, 8), "%.1f" % float(cast["left"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col)


func chorus_map() -> Dictionary:
	return _chorus_bosses


func _draw_chorus_links() -> void:
	for uid in _chorus_bosses:
		if not sp.state.units.has(uid):
			continue
		var at := unit_screen_pos(sp.state.units[uid]) + Vector2(0, -21)
		var status: Dictionary = _chorus_bosses[uid]
		for target in status["targets"]:
			if sp.state.organs.has(target):
				var to := organ_rect(int(target)).get_center()
				ChorusArt.link(self, at, to, NerveArt.WARN, fposmod(t * 1.5, 1.0))
		for target in status["drain"]:
			if sp.state.organs.has(target):
				var from := organ_rect(int(target)).get_center()
				ChorusArt.link(self, from, at, ChorusArt.DRAIN, fposmod(t * 1.1 + float(target) * 0.19, 1.0))
	for link in _echo_links:
		var target := int(link["to"])
		if sp.state.organs.has(target) and sp.chorus.is_seized(target):
			var from := (Vector2(link["from"]) + Vector2(0.5, 0.5)) * CS + ORIGIN
			var age := float(link["age"])
			ChorusArt.link(self, from, organ_rect(target).get_center(), Color(NerveArt.SEIZED, 1.0 - age / 0.55), age / 0.55)


func _draw_chorus_signs() -> void:
	for uid in _chorus_bosses:
		if not sp.state.units.has(uid):
			continue
		var status: Dictionary = _chorus_bosses[uid]
		var at := unit_screen_pos(sp.state.units[uid])
		var targets: Array = status["targets"]
		var drain: Array = status["drain"]
		var ambient: Dictionary = _nerve_map.get("warning", {})
		if not drain.is_empty():
			var p := (at + Vector2(-12, -51)).round()
			draw_rect(Rect2(p, Vector2(24, 10)), NerveArt.INK)
			draw_string(Kit.pixel_font(), p + Vector2(3, 8), "+%d" % drain.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, ChorusArt.DRAIN)
		for target in targets:
			if not sp.state.organs.has(target):
				continue
			var r := organ_rect(int(target)).grow(2.0)
			for side in [-1, 1]:
				var p := r.get_center() + Vector2(r.size.x * 0.5 * float(side), 0)
				NerveArt.mark(self, p, 2.7, false)
			var py := r.position.y - (21.0 if int(ambient.get("target", -1)) == int(target) else 10.0)
			_nerve_badge(Vector2(r.get_center().x - 14, py).round(), float(status["left"]), false)


func nerve_map() -> Dictionary:
	return _nerve_map


func _refresh_nerve() -> void:
	if not sp.chorus.active():
		_nerve_map = {}
		return
	var key: int = sp.state.grid.get_instance_id()
	var version := int(sp.state.grid_version)
	if key != _nerve_grid or version != _nerve_version:
		_nerve_grid = key
		_nerve_version = version
		_nerve_threads = sp.chorus.threads()
	_nerve_map = NerveArt.status(sp, _nerve_threads)
	_nerve_map["threads"] = _nerve_threads


func _draw_nerve_signs() -> void:
	var warn: Dictionary = _nerve_map.get("warning", {})
	if not warn.is_empty() and sp.state.organs.has(warn["target"]):
		var r := organ_rect(int(warn["target"])).grow(2.0)
		var origin: Vector2i = warn["from"]
		if origin.x >= 0:
			var a := cell_center(origin)
			var b := r.get_center()
			draw_line(a, b, Color(NerveArt.INK, 0.84), 3.1)
			draw_line(a, b, Color(NerveArt.WARN, 0.76), 1.1)
			NerveArt.mark(self, a, 2.8, false)
		for y in [-1, 1]:
			for x in [-1, 1]:
				var p := r.get_center() + r.size * Vector2(x, y) * 0.5
				draw_polyline(PackedVector2Array([p - Vector2(x * 5, 0), p, p - Vector2(0, y * 5)]), NerveArt.WARN, 1.4)
		_nerve_badge((Vector2(r.get_center().x, r.position.y) + Vector2(-14, -10)).round(), float(warn["left"]), false)
	for uid in _nerve_map.get("seized", {}):
		if not sp.state.organs.has(uid):
			continue
		var r := organ_rect(int(uid))
		draw_rect(r.grow(1.0), Color(NerveArt.SEIZED, 0.83), false, 1.2)
		draw_rect(r, Color(NerveArt.SEIZED, 0.18))
		for y in [0.26, 0.67]:
			var a := r.position + Vector2(0, r.size.y * float(y))
			draw_line(a, a + Vector2(r.size.x, 3.0), Color(NerveArt.SEIZED, 0.68), 1.2)
		_nerve_badge((Vector2(r.get_center().x, r.end.y) + Vector2(-14, 3)).round(), float(_nerve_map["seized"][uid]), true)


func _nerve_badge(p: Vector2, left: float, captured: bool) -> void:
	draw_rect(Rect2(p, Vector2(28, 10)), NerveArt.INK)
	NerveArt.mark(self, p + Vector2(6, 5), 2.8, captured)
	var col := NerveArt.SEIZED if captured else NerveArt.WARN
	draw_string(Kit.pixel_font(), p + Vector2(12, 8), "%.1f" % left, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col)


func _draw_vent_badges() -> void:
	if float(_ash_map.get("left", 0.0)) <= 0.0:
		return
	for c in _ash_map["vents"]:
		var p := (cell_center(c) + Vector2(-14, -17)).round()
		draw_rect(Rect2(p, Vector2(28, 10)), AshArt.INK)
		AshArt.warn_mark(self, p + Vector2(6, 5), 2.6)
		draw_string(Kit.pixel_font(), p + Vector2(12, 8), "%.1f" % float(_ash_map["left"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, AshArt.WARN)


## Read-only snapshot for arena and map; the real quarantine controls collisions.
func lab_map() -> Dictionary:
	return _labs_map


func _refresh_labs_map() -> void:
	if not sp.quarantine.active():
		_labs_map = {"doors": {}, "terminals": {}}
		return
	var g = sp.state.grid
	var key := Vector2i(int(g.get_instance_id()), int(sp.state.grid_version))
	if key != _labs_geometry_key:
		_labs_geometry_key = key
		_labs_doors.clear()
		_labs_terminals = sp.quarantine.terminals()
		for ri in g.rooms.size():
			if ri == g.heart_room:
				continue
			for c in sp.quarantine.doors(ri):
				for near in g.neighbors(c):
					if g.room[g.idx(near)] == ri:
						_labs_doors[c] = near.x != c.x
						break
	var prep := str(sp.state.phase) == "prep"
	var planned: Dictionary = sp.quarantine.dawn_doors() if prep else {}
	var term := {}
	for c in _labs_terminals:
		term[c] = sp.quarantine.seized(c)
	var allow_edit := prep and term.values().has(true)
	var marks := {}
	for c in _labs_doors:
		var kind := ""
		if g.bulkhead[g.idx(c)] == 1:
			kind = "closed"
		elif planned.has(c):
			kind = "planned"
		elif allow_edit and g.organ_at(c) < 0:
			kind = "open"
		if kind != "":
			marks[c] = {"kind": kind, "vertical": _labs_doors[c]}
	_labs_map = {"doors": marks, "terminals": term}


func _draw_quarantine() -> void:
	for c in _labs_map["doors"]:
		var mark: Dictionary = _labs_map["doors"][c]
		var kind := str(mark["kind"])
		var r := Rect2(ORIGIN + Vector2(c) * CS, Vector2(CS, CS))
		var tile := 21 if kind == "open" else (22 if kind == "planned" else 23)
		if bool(mark["vertical"]):
			tile += 3
		_biome_tile(LABS_ATLAS, tile, r, Color(1, 1, 1, 0.80 if kind == "open" else 1.0))
		if kind != "open":
			draw_rect(r.grow(-1), Color(LabsArt.color(kind), 0.78), false, 1.0)
			LabsArt.mark(self, r.get_center() + Vector2(0, -6), kind, 2.0)


## Flooded Mines: cells the water takes when the wave starts, and where the Keeper is about to flood.
func _draw_starlight() -> void:
	if not sp.root_song.active():
		return
	var radius: float = sp.root_song.k("light") * CS
	var singing: bool = sp.root_song.singing()
	for c in sp.root_song.stars():
		var at := cell_center(c)
		draw_circle(at, radius, Color(PrimordialArt.LIGHT, 0.11 if singing else 0.055))
		draw_arc(at, radius, 0.0, TAU, 28, Color(PrimordialArt.LIGHT, 0.73 if singing else 0.30), 1.05)


## Primordial Core: while the Root sings, everyone in the dark carries a slow pale ripple under their feet.
func _draw_song_marks() -> void:
	if sp.root_song == null or not sp.root_song.singing():
		return
	for uid in sp.state.units:
		var u: Dictionary = sp.state.units[uid]
		if sp.root_song.mult(u) < 1.0:
			var p := unit_screen_pos(u) + Vector2(0, 6)
			var k := fmod(t * 0.8 + float(uid) * 0.13, 1.0)
			draw_arc(p, 3.0 + 6.0 * k, 0.0, TAU, 16, Color("cfe0ff", 0.6 * (1.0 - k)), 1.0)


const HALL_COL := {"vein": Color("5fd3c8"), "crypt": Color("e8dcc0"), "shrine": Color("b48cff"), "trap": Color("ff9a4a"), "vault": Color("e8c86a")}

## Design 4.3: halls with a kind carry a small plaque in their corner and a faint tint; claimed halls glow.
var _decor_of := -1          # grid instance the hall decor below was laid out for
var _decor: Array = []       # [cell, sprite id, hall index]


## Design 5.9: every hall kind has its own furniture, laid out by fixed rules so it reads at a glance:
## crystals in vein halls, sarcophagi and urns in crypts, a rune circle and candles in shrines,
## spike plates in trap halls, a chest and gold in vaults. Purely visual; never drawn under a structure.
func _layout_decor(g) -> void:
	_decor_of = g.get_instance_id()
	_decor = []
	for ri in g.rooms.size():
		var k: String = sp.halls.kind(ri)
		var rect: Rect2i = g.rooms[ri]
		var north: Array = []   # floor cells under the north wall
		var inner: Array = []
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				var c := Vector2i(x, y)
				if not g.is_floor(c) or g.room[g.idx(c)] != ri or g.tissue_at(c) != Grid.T_FLESH or g.is_entrance(c):
					continue
				if not g.is_floor(c + Vector2i(0, -1)):
					if x >= rect.position.x + 2:   # the hall's plaque sits in the top-left corner
						north.append(c)
				elif x > rect.position.x and x < rect.end.x - 1 and y < rect.end.y - 1:
					inner.append(c)
		var center := rect.position + rect.size / 2
		match k:
			"vein":
				_spaced(north, 3, 4, "decor.vein_crystals", ri)
			"crypt":
				_spaced(north, 2, 4, "decor.sarcophagus", ri)
				for c in inner:
					if (c.x == rect.position.x + 1 or c.x == rect.end.x - 2) and c.y == rect.end.y - 2:
						_decor.append([c, "decor.urn", ri])
			"shrine":
				_spaced(north, 4, 2, "decor.candles", ri)
				_decor.append([center, "circle", ri])
			"trap":
				var n := 0
				for c in inner:
					if posmod(c.x + c.y * 2, 4) == 0 and n < 8 and absi(c.x - center.x) <= 3 and absi(c.y - center.y) <= 2:
						_decor.append([c, "decor.spikes", ri])
						n += 1
			"vault":
				_decor.append([center, "decor.chest", ri])
				for d in [Vector2i(-1, 0), Vector2i(1, 1), Vector2i(1, -1)]:
					if g.is_floor(center + d):
						_decor.append([center + d, "decor.gold", ri])


func _spaced(cells: Array, gap: int, most: int, id: String, ri: int) -> void:
	var last := -99
	var n := 0
	for c in cells:
		if n >= most:
			return
		if c.x - last >= gap:
			_decor.append([c, id, ri])
			last = c.x
			n += 1


func _draw_hall_decor(g) -> void:
	if _decor_of != g.get_instance_id():
		_layout_decor(g)
	for e in _decor:
		var c: Vector2i = e[0]
		var id: String = e[1]
		if id == "circle":
			_draw_shrine_inlay(g, c, int(e[2]))
			continue
		if g.organ_at(c) >= 0:
			continue
		var r := Rect2(ORIGIN + Vector2(c) * CS, Vector2(CS, CS))
		var tx := tex(id)
		if tx == null:
			continue
		var mod := Color.WHITE
		if id == "decor.spikes" and sp.halls.is_claimed(int(e[2])) and str(sp.state.phase) == "wave":
			mod = Color(1.3, 1.1, 1.1) if fmod(t * 1.5 + c.x, 2.0) < 0.3 else Color.WHITE   # the old plates snap now and then
		draw_texture_rect(tx, r, false, mod)


## Keep the inlay on that hall's floor and off barricades, channels, buildings and deposits.
static func catacomb_inlay_spot(g: Grid, center: Vector2i, ri: int, radius: int) -> bool:
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var c := center + Vector2i(dx, dy)
			if not g.is_floor(c) or g.is_sealed(c):
				return false
			var index := g.idx(c)
			if g.bulkhead[index] != 0 or g.room[index] != ri or g.organ_at(c) >= 0 \
					or g.has_channel(c) or g.is_entrance(c) or g.tissue_at(c) != Grid.T_FLESH:
				return false
	return true


## Keep plaques in the north-west margin without crossing a cell seam. If
## builders fill the corner, move to the nearest unoccupied stone in the margin.
static func hall_sign_cell(g: Grid, ri: int, reserved := Vector2i(-1, -1)) -> Vector2i:
	if ri < 0 or ri >= g.rooms.size():
		return Vector2i(-1, -1)
	var room: Rect2i = g.rooms[ri]
	for offset in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i(1, 1),
			Vector2i(2, 0), Vector2i(0, 2), Vector2i(2, 1), Vector2i(1, 2)]:
		var cell: Vector2i = room.position + offset
		if cell != reserved and room.has_point(cell) and catacomb_inlay_spot(g, cell, ri, 0):
			return cell
	return Vector2i(-1, -1)


func _inlay_tint() -> Color:
	var diffuse: Color = Atmosphere.BIOME_LIGHTS.get(str(sp.state.biome_id), Color.WHITE)
	return Color.WHITE.lerp(diffuse, 0.26)


static func shrine_inlay_layout(g: Grid, center: Vector2i, ri: int) -> Rect2i:
	var sign := hall_sign_cell(g, ri, center)
	for offset in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN,
			Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		var candidate: Vector2i = center + offset
		var area := Rect2i(candidate - Vector2i.ONE, Vector2i(3, 3))
		if not area.has_point(sign) and catacomb_inlay_spot(g, candidate, ri, 1):
			return area
	return Rect2i(center, Vector2i.ONE) if catacomb_inlay_spot(g, center, ri, 0) else Rect2i()


func _draw_shrine_inlay(g: Grid, center: Vector2i, ri: int) -> void:
	var layout := shrine_inlay_layout(g, center, ri)
	if not layout.has_area():
		return
	var anchor := layout.get_center()
	var span := 40.0 if layout.size.x == 3 else 16.0
	var p := cell_center(anchor).floor()
	draw_texture_rect(CATACOMB_SHRINE, Rect2(p - Vector2.ONE * (span * 0.5), Vector2.ONE * span), false, _inlay_tint())
	if span >= 32.0 and not sp.state.halls_used.has(str(ri)) and not (show_network or show_reach):
		var j := int(t * 0.8) % 4
		var offset: Vector2 = [Vector2(-1, -15), Vector2(14, -1), Vector2(-1, 14), Vector2(-15, -1)][j]
		var point := p + offset
		draw_rect(Rect2(point, Vector2.ONE), Color("e0c3f1", 0.38 + 0.30 * absf(sin(t * 1.26))))


const RARITY_COL := {"common": Color("ddd5c5"), "rare": Color("6fb7ff"), "legendary": Color("ffb347")}
const SKILL_COL := {"slam": Color("e7b85f"), "acid": Color("9fd46a"), "lunge": Color("ff8a5c"), "double": Color("ff8a5c"),
	"mend": Color("7fe0c8"), "chain": Color("8fc7ff"), "spin": Color("ff8a5c"), "shock": Color("c9f6fb"), "spore": Color("9fd46a"),
	"flash": Color("fff4c8"), "breath": Color("ff7a3a"), "ward": Color("a8d8ff"), "fade": Color("c79be8"), "rampart": Color("b0d7b4"), "faultline": Color("ecc082"), "corrosive_bite": Color("a9d788"), "storm_arc": Color("e6ce91"), "jelly_guard": Color("a9b5b4"), "bloom_bite": Color("e6ad99"), "prism_focus": Color("a9d9cf"), "shade_bite": Color("b3a5db"), "grave_rally": Color("dbb685"), "crypt_parry": Color("b7d4da"), "mimic_lure": Color("dbb478"), "mimic_snap": Color("9dd2c6"), "wisp_vigil": Color("ffe2a0"), "wisp_clear": Color("a6e2d9"), "skull_far_toll": Color("e6cd91"), "skull_break_press": Color("95bbc9"), "reaper_gather": Color("d9a782"), "reaper_hook": Color("9cb6b2"), "thrall_anchor": Color("c2a678"), "thrall_flood": Color("8bcac5"), "puff_clear": Color("a9c7a6"), "puff_bloom": Color("d0a6b0"), "lamp_shutter": Color("dbb588"), "lamp_shutter_hit": Color("e6c6a1"), "lamp_crossfire": Color("a9c5d5"), "sal_quench": Color("db9b74"), "sal_dart": Color("e8c092"), "crystal_stitch": Color("a9bfc4"), "crystal_shatter": Color("c1b2dc"), "echo_courier": Color("a9b8ad"), "echo_rank": Color("b9a2c6"), "ren_guard": Color("dbbd88"), "ren_sentence": Color("c0abc2")}
var squad: Array[int] = []
var extra_pings: Array[Vector2] = []
# Single-select callers and the group order UI share one selection.
var carry_uid: int:
	get:
		return -1 if squad.is_empty() else squad.front()
	set(uid):
		squad.clear()
		if uid >= 0:
			squad.append(uid)
var carry_room := -1
var carry_preview := {}
var order_ping := Vector2.ZERO
var order_ping_t := -10.0
var training_aid := false
var _route_key := ""
var _routes: Array = []
var _route_posts := {}
var _route_coverage := {}
var _route_entries := 0
var _route_reachable := 0
var _route_invaders := 0


func _hall_corners(r: Rect2, col: Color, alpha: float, length: float) -> void:
	# Small stone inlays rather than bright boxes around every room.
	var rect := r.grow(-3)
	for x in [0, 1]:
		for y in [0, 1]:
			var dx := 1.0 if x == 0 else -1.0
			var dy := 1.0 if y == 0 else -1.0
			var p := rect.position + Vector2(x, y) * rect.size
			draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color(col, alpha * 0.75))
			draw_line(p, p + Vector2(dx * length, 0), Color(col, alpha), 1.0)
			draw_line(p, p + Vector2(0, dy * length), Color(col, alpha), 1.0)


func _draw_halls(g) -> void:
	if sp.halls == null:
		return
	# Color zoning goes under hall props and the foreground treatment, not over room sprites.
	var show_posts := _training_posts_visible()
	if show_posts:
		_refresh_routes()
	for ri in g.rooms.size():
		var k: String = sp.halls.kind(ri)
		var rect: Rect2i = g.rooms[ri]
		var rr := Rect2(ORIGIN + Vector2(rect.position) * CS, Vector2(rect.size) * CS)
		if ri == g.heart_room:
			draw_rect(rr, Color(FLOOR_CORE, 0.09))
			_hall_corners(rr, FLOOR_CORE, 0.48, 12.0)
			if str(sp.state.biome_id) == "biome.catacombs":
				_draw_executioner_hall(rr)
		elif HALL_COL.has(k):
			var col: Color = HALL_COL[k]
			var mine: bool = sp.halls.is_claimed(ri)
			draw_rect(rr, Color(col, 0.08 if mine else 0.045))
			if mine or k == "vein" or k == "vault":
				_hall_corners(rr, col, 0.34 if mine else 0.20, 7.0)
		if show_posts and _route_posts.has(ri):
			_hall_corners(rr.grow(-4), FLOOR_ROUTE, 0.5, 7.0)
	_draw_hall_decor(g)
	for ri in g.rooms.size():
		var k: String = sp.halls.kind(ri)
		if not CATACOMB_SIGN_FRAMES.has(k):
			continue
		var cell := hall_sign_cell(g, ri, g.room_center(ri) if k in ["vault", "shrine"] else Vector2i(-1, -1))
		if cell.x < 0:
			continue
		var top_left := ORIGIN + Vector2(cell) * CS
		var frame: int = CATACOMB_SIGN_FRAMES[k]
		var tint := Color(_inlay_tint(), 1.0 if sp.halls.is_claimed(ri) else 0.84)
		draw_texture_rect_region(CATACOMB_SIGNS, Rect2(top_left, Vector2(CS, CS)), Rect2(frame * 16, 0, 16, 16), tint)


func _draw_discarded_helms() -> void:
	if discarded_helms.is_empty():
		return
	var tx := tex("effect.kassian-helm")
	if tx == null:
		return
	for h in discarded_helms:
		var age := t - float(h["t0"])
		var k := clampf(age / 0.62, 0.0, 1.0)
		var side := float(h["dir"])
		var p := (h["p"] as Vector2) + Vector2(26.0 * k * side, -27.0 * (1.0 - k) - 17.0 * sin(k * PI) + 4.0)
		draw_set_transform(_snap_sprite(p), roundf(k * 6.0) * side * PI / 8.0, Vector2.ONE)
		var a := 1.0 - clampf((age - 0.82) / 0.33, 0.0, 1.0)
		draw_texture(tx, -tx.get_size() * 0.5, Color(1, 1, 1, a))
	draw_set_transform(Vector2.ZERO)


## Visual treatment of the existing Core chamber. Changes no tiles, pathing or room rules.
func _draw_executioner_hall(room: Rect2) -> void:
	var core: int = sp.organs.heart_uid()
	if core < 0:
		return
	var ctr := organ_rect(core).get_center().floor()
	var floor_mark := Rect2(ctr - CORE_INLAY_SIZE * 0.5, CORE_INLAY_SIZE)
	floor_mark.position.y += 7
	if not room.encloses(floor_mark):
		return
	draw_texture_rect(DAIS, floor_mark, false)
	var arriving := str(sp.state.next_wave.get("boss", "")) == Obsidian.KASSIAN
	for uid in sp.bosses.bosses():
		if str(sp.state.units[uid]["def"]) == Obsidian.KASSIAN:
			arriving = true
			break
	for i in 4:
		var off: Vector2 = [Vector2(-21, -12), Vector2(21, -12), Vector2(-21, 12), Vector2(21, 12)][i]
		var pulse := 0.58 + 0.22 * sin(t * 2.4 + float(i) * 0.6)
		var col := FIRE if arriving else SOULS
		var point := floor_mark.get_center() + off
		draw_rect(Rect2(point - Vector2.ONE, Vector2(3, 3)), Color(col, pulse))
		draw_rect(Rect2(point, Vector2.ONE), Color("fff3cf" if arriving else "d5fff2", 0.8))


## Negative outside a real warning. Reading the existing timer keeps the pose paused and save-safe.
static func brand_progress(u: Dictionary) -> float:
	var brand: Dictionary = u.get("brand", {})
	if brand.is_empty() or not brand.has("t") or float(brand["t"]) <= 0.0:
		return -1.0
	var phase := clampi(int(u.get("phase", 1)) - 1, 0, 2)
	var total := float(Defs.BOSSES[Obsidian.KASSIAN]["phases"][phase]["telegraph"])
	return clampf(1.0 - float(brand["t"]) / maxf(total, 0.01), 0.0, 1.0)


func _draw_executioner_warning(u: Dictionary) -> void:
	var progress := brand_progress(u)
	if progress < 0.0:
		return
	var target := int(u["brand"]["target"])
	if not sp.state.organs.has(target):
		return
	var r := organ_rect(target)
	var c := r.get_center().floor()
	var radius := maxf(r.size.x, r.size.y) * 0.59 + 3.0
	draw_arc(c, radius, 0, TAU, 30, Color("f6ae79", 0.28), 1.0)
	if progress > 0.0:
		draw_arc(c, radius, -PI * 0.5, -PI * 0.5 + TAU * progress, 30, Color("ffd2a0"), 1.8)
	for dx in [-1, 1]:
		for dy in [-1, 1]:
			var p := c + r.size * Vector2(dx, dy) * 0.5 + Vector2(dx * 2, dy * 2)
			draw_polyline(PackedVector2Array([p - Vector2(dx * 4, 0), p, p - Vector2(0, dy * 4)]), Color("ef9c73"), 1.0)
	var label := "%.1f" % float(u["brand"]["t"])
	var q := (c + Vector2(-9, -radius - 11.0)).floor()
	draw_rect(Rect2(q, Vector2(18, 9)), Color("231a27", 0.95))
	draw_string(Kit.pixel_font(), q + Vector2(3, 8), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("ffe6bc"))


## Highlight the exact live area; the outline stays visible when paused or loaded.
func _draw_boss_warnings() -> void:
	for warn in sp.bosses.warnings():
		var pulse := 0.12 + 0.07 * absf(sin(t * 7.0))
		if warn["kind"] == "bore":
			for p in warn["cells"]:
				var tile := Rect2(ORIGIN + Vector2(p[0], p[1]) * CS, Vector2(CS, CS))
				draw_rect(tile.grow(-1), Color(DawnDrillArt.PLAN, pulse + 0.12))
				draw_rect(tile.grow(-1), DawnDrillArt.PLAN, false, 1.5)
				var mid := tile.get_center()
				draw_line(mid - Vector2(5, 5), mid + Vector2(5, 5), Color(DawnDrillArt.PLAN, 0.65), 1.1)
			continue
		var cc: Vector2 = ORIGIN + (warn["at"] + Vector2(0.5, 0.5)) * CS
		var rad: float = float(warn["radius"]) * CS
		if warn["kind"] == "rewrite":
			draw_circle(cc, rad, Color(SecretArt.REWRITE, 0.10))
			for i in 12:
				var a := TAU * float(i) / 12.0
				draw_arc(cc, rad, a, a + 0.33, 6, SecretArt.REWRITE, 1.45)
			continue
		var col := DawnDrillArt.LIGHT if warn["kind"] == "dawnlight" else PrimordialArt.WARN
		draw_circle(cc, rad, Color(col, pulse))
		draw_arc(cc, rad, 0.0, TAU, 48, Color("d73f38") if warn["kind"] == "dawnlight" else PrimordialArt.INK, 3.2, true)
		draw_arc(cc, rad, 0.0, TAU, 48, col, 1.7, true)


func _draw_rewrite_signs() -> void:
	for warn in sp.bosses.warnings():
		if warn["kind"] != "rewrite":
			continue
		var at: Vector2 = ORIGIN + (warn["at"] + Vector2(0.5, 0.5)) * CS
		var badge := (at + Vector2(-14, -50)).round()
		draw_rect(Rect2(badge, Vector2(28, 10)), SecretArt.INK)
		SecretArt.sigil(self, badge + Vector2(6, 5), 2.7, SecretArt.REWRITE)
		var time := "%.1f" % (ceilf(float(warn["left"]) * 10.0) / 10.0)
		draw_string(Kit.pixel_font(), badge + Vector2(12, 8), time, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, SecretArt.REWRITE)
		for uid in warn["units"]:
			if sp.state.units.has(uid):
				var p := unit_screen_pos(sp.state.units[uid]) + Vector2(0, 5)
				var col := SecretArt.REWRITE
				draw_line(p + Vector2(-7,1), p + Vector2(-3,4), col, 1.2)
				draw_line(p + Vector2(7,1), p + Vector2(3,4), col, 1.2)


func _draw_sunburst_signs() -> void:
	for warn in sp.bosses.warnings():
		if warn["kind"] != "sunburst":
			continue
		var point := cell_center(Vector2i(warn["at"]))
		var badge := (point + Vector2(-14, -25)).round()
		draw_rect(Rect2(badge, Vector2(28, 10)), PrimordialArt.INK)
		PrimordialArt.target(self, badge + Vector2(6, 5), 2.7)
		var time := "%.1f" % (ceilf(float(warn["left"]) * 10.0) / 10.0)
		draw_string(Kit.pixel_font(), badge + Vector2(12, 8), time, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, PrimordialArt.WARN)
		for uid in warn["organs"]:
			if not sp.state.organs.has(uid):
				continue
			var r := organ_rect(int(uid)).grow(2.0)
			for y in [-1, 1]:
				for x in [-1, 1]:
					var p := r.get_center() + r.size * Vector2(x, y) * 0.5
					draw_polyline(PackedVector2Array([p - Vector2(x * 5, 0), p, p - Vector2(0, y * 5)]), PrimordialArt.WARN, 1.35)


## Dawn's Drill: the tunnel the drills will open next wave, and its breach (a structure next to it jams the drill).
func _draw_drill_plan() -> void:
	var plan := DawnDrillArt.route(sp)
	if plan.is_empty():
		return
	var cells: Array = plan["cells"]
	var jammed: bool = not plan["plugs"].is_empty()
	var col := DawnDrillArt.JAM if jammed else DawnDrillArt.PLAN
	for i in cells.size():
		var at := cell_center(cells[i])
		if i + 1 < cells.size():
			draw_line(at, cell_center(cells[i + 1]), Color(col, 0.7), 1.4)
		var pulse := posmod(int(t * 6.0) - i, 6) == 0
		draw_rect(Rect2(at - Vector2.ONE * 7.0, Vector2.ONE * 14.0), Color(col, 0.22 if pulse else 0.09))
		draw_rect(Rect2(at - Vector2.ONE * 6.0, Vector2.ONE * 12.0), Color(col, 0.75), false, 1.0)
	var breach := cell_center(plan["breach"])
	if jammed:
		var stop := cell_center(plan["stop"])
		DawnDrillArt.marker(self, stop, 4.0, col, true)
	else:
		draw_line(cell_center(cells.back()), breach, Color(col, 0.78), 1.4)
		DawnDrillArt.marker(self, breach, 4.0, col)


func _draw_jam_structures() -> void:
	var plan := DawnDrillArt.route(sp)
	for uid in plan.get("plugs", []):
		var r := organ_rect(int(uid))
		draw_rect(r.grow(1.0), DawnDrillArt.JAM, false, 1.2)


func _draw_water_plan() -> void:
	var forecast := MinesArt.spread(sp)
	for kind in ["flood", "dam"]:
		for c in forecast[kind]:
			var r := Rect2(ORIGIN + Vector2(c) * CS, Vector2(CS, CS)).grow(-1)
			var col := MinesArt.FLOOD if kind == "flood" else MinesArt.DAMMED
			draw_rect(r, Color(col, 0.17))
			draw_rect(r, Color(col, 0.7), false, 1.0)
			MinesArt.flood_mark(self, r.get_center(), 3.0, kind == "dam")


## One shared read-only snapshot for arena and minimap.
func keeper_casts() -> Dictionary:
	return _keeper_casts


func _draw_keeper_zones() -> void:
	for warning in _keeper_casts.values():
		for kind in ["flood", "surge"]:
			if not warning.has(kind):
				continue
			var col := KeeperArt.color(kind)
			for c in warning[kind]["cells"]:
				var p := cell_center(c)
				var box := Rect2(p - Vector2.ONE * (CS * 0.5 - 1.0), Vector2.ONE * (CS - 2.0))
				draw_rect(box, Color(col, 0.26 if kind == "surge" else 0.16))
				if kind == "flood":
					draw_rect(box, Color(col, 0.76), false, 1.0)
				KeeperArt.mark(self, p, kind, 2.6)


func _draw_keeper_badges(uid: int) -> void:
	var casts: Dictionary = _keeper_casts.get(uid, {})
	for kind in ["flood", "surge"]:
		if not casts.has(kind):
			continue
		var cast: Dictionary = casts[kind]
		var at := cell_center(cast["at"])
		var p := (at + Vector2(-14, -23 if kind == "flood" else 8)).round()
		draw_rect(Rect2(p, Vector2(28, 10)), KeeperArt.INK)
		KeeperArt.mark(self, p + Vector2(6, 5), kind, 3.2)
		draw_string(Kit.pixel_font(), p + Vector2(12, 8), "%.1f" % float(cast["left"]),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 8, KeeperArt.color(kind))


## Mushroom Depths: cells the spores will take when the wave starts.
func _draw_spores_plan() -> void:
	for c in FungalArt.spread(sp):
		var r := Rect2(ORIGIN + Vector2(c) * CS, Vector2(CS, CS)).grow(-1)
		draw_rect(r, Color(FungalArt.NEXT, 0.14))
		var a := r.position
		var b := r.end
		for i in [2, 7, 12]:
			draw_line(a + Vector2(i, 0), a + Vector2(i + 2, 0), FungalArt.NEXT, 1.0)
			draw_line(Vector2(a.x + i, b.y), Vector2(a.x + i + 2, b.y), FungalArt.NEXT, 1.0)
		FungalArt.forecast_mark(self, r.get_center().floor(), 2.5)


## Overlay only the changes that would actually apply at the next dawn.
func _draw_roots_plan() -> void:
	var forecast: Dictionary = sp.roots.terrain_preview()
	if forecast.is_empty():
		return
	var k := 0.5 + 0.5 * sin(t * 3.2)
	for kind in ["open", "close", "held"]:
		for c in forecast.get(kind, []):
			var r := Rect2(ORIGIN + Vector2(c) * CS, Vector2(CS, CS))
			var col := RootSigns.color(kind)
			if kind == "close":
				_biome_tile(ROOT_ATLAS, 13, r, Color(1, 1, 1, 0.54 + 0.16 * k))
			draw_rect(r.grow(-1), Color(col, 0.13 + 0.05 * k))
			draw_rect(r.grow(-1), Color(col, 0.75), false, 1.0)
			RootSigns.paint(self, r.get_center(), kind, 3.0, 1.4)
	var trial: Dictionary = sp.roots.ore_trial()
	if not trial.is_empty():
		var seam: Array = trial["ore"]
		var ore := cell_center(Vector2i(seam[0], seam[1]))
		draw_arc(ore, CS * 0.66, 0.0, TAU, 22, TREASURE, 1.5, true)


## The boss: Dampening zone (phase 2+) and the Brand warning line to its target.
func _draw_boss_marks(u: Dictionary, p: Vector2) -> void:
	var d: Dictionary = Defs.BOSSES[str(u["def"])]
	if d.has("dampen_radius") and int(u.get("phase", 1)) >= 2:
		var rad := float(d["dampen_radius"]) * CS
		draw_circle(p, rad, Color(0.1, 0.08, 0.2, 0.22))
		draw_arc(p, rad, t, t + TAU, 48, Color(MAGIC, 0.5), 1.0)
	var b: Dictionary = u.get("brand", {})
	if not b.is_empty() and sp.state.organs.has(int(b["target"])):
		var r := organ_rect(int(b["target"]))
		var c := r.get_center()
		var k := 0.5 + 0.5 * sin(t * 14.0)
		draw_line(p + Vector2(0, -6), c, Color(FIRE, 0.35 + 0.3 * k), 1.0)
		if str(u["def"]) != Obsidian.KASSIAN:
			draw_arc(c, r.size.x * 0.6 + 2.0, 0.0, TAU, 24, Color(FIRE, 0.6 + 0.4 * k), 2.0)
		draw_circle(c, r.size.x * 0.5, Color(FIRE, 0.12 + 0.12 * k))
	draw_circle(p, 14.0, Color(FIRE, 0.05 + 0.03 * sin(t * 3.0)))
	var cloud := FungalArt.cloud(u)
	if not cloud.is_empty():
		var at := cell_center(cloud["at"])
		draw_circle(at, float(cloud["radius"]) * CS, Color(FungalArt.DANGER, 0.13))
		draw_line(p + Vector2(0, -18), at, Color(FungalArt.DANGER, 0.28), 1.0)
	if bool(u.get("rooted", false)):
		draw_arc(p + Vector2(0, 4), 13.0, 0.0, TAU, 24, Color(NATURE, 0.7), 2.0)
	var swell := hunger_progress(u)
	if swell >= 0.0:
		var r := 13.0 + 9.0 * swell
		draw_arc(p + Vector2(0, 3), r, 0.0, TAU, 32, Color("263024"), 2.8)
		draw_arc(p + Vector2(0, 3), r, -PI / 2.0, -PI / 2.0 + TAU * swell, 32, Color("c4e882"), 1.3)


## Draw the boundary above units; show the same impact center as the minimap.
func _draw_cloud_warning(u: Dictionary) -> void:
	var cloud := FungalArt.cloud(u)
	if cloud.is_empty():
		return
	var at := cell_center(cloud["at"])
	var r := float(cloud["radius"]) * CS
	var col := FungalArt.DANGER
	for i in 12:
		var start := TAU * float(i) / 12.0
		draw_arc(at, r, start, start + 0.37, 4, FungalArt.INK, 3.0)
		draw_arc(at, r, start, start + 0.37, 4, col, 1.3)
	var end := -PI / 2.0 + TAU * float(cloud["progress"])
	draw_arc(at, r - 3.0, -PI / 2.0, end, 24, col, 1.0)
	var pos := (at + Vector2(-9, -r - 12)).round()
	draw_rect(Rect2(pos, Vector2(18, 10)), FungalArt.INK)
	draw_string(Kit.pixel_font(), pos + Vector2(3, 8), "%.1f" % float(cloud["left"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col)


## Use the combat countdown, not animation time: pause, load, or a phase
## change should never fake a spawn. Returns -1 when there is no cast.
static func hunger_progress(u: Dictionary) -> float:
	var remaining := float(u.get("swell_t", 0.0))
	if str(u.get("def", "")) != Obsidian.HUNGER or remaining <= 0.0:
		return -1.0
	var phase := int(u.get("phase", 1)) - 1
	var phases: Array = Defs.BOSSES[Obsidian.HUNGER]["phases"]
	if phase < 0 or phase >= phases.size() or not phases[phase]["abilities"].has("sprout_offshoots"):
		return -1.0
	return clampf(1.0 - remaining / float(phases[phase]["telegraph"]), 0.0, 1.0)


func _draw_hunger_warning(u: Dictionary) -> void:
	var progress := hunger_progress(u)
	if progress < 0.0:
		return
	var p := (unit_screen_pos(u) + Vector2(0, -39)).round()
	var col := Color("ffe1a0")
	var bar := Rect2(p + Vector2(-14, 6), Vector2(28, 4))
	draw_rect(bar, Color("21191a"))
	draw_rect(bar.grow(-1), Color("866341"))
	draw_rect(Rect2(bar.position + Vector2.ONE, Vector2(floorf(progress * 26.0), 2)), col)
	var count: int = Defs.BOSSES[Obsidian.HUNGER]["offshoots"]["count"]
	for i in count:
		var at := p + Vector2(6.0 * (float(i) - (count - 1) * 0.5), 1)
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -4), at + Vector2(3, 0),
			at + Vector2(0, 4), at + Vector2(-3, 0)]), Color("21191a"))
		draw_line(at + Vector2(0, -2), at + Vector2(0, 2), col if progress >= float(i) / count else Color("866341"), 2.0)


## Freed minds wait as soul lights until the player (or the stance) decides.
func _draw_minds() -> void:
	for m in sp.state.minds:
		var p := cell_center(Vector2i(int(m["cell"][0]), int(m["cell"][1]))) + Vector2(0, -8 + roundf(sin(t * 3.0 + float(m["id"])) * 2.0))
		draw_circle(p, 7.0, Color(SOULS, 0.15))
		draw_rect(Rect2(p.floor() - Vector2(2, 2), Vector2(4, 4)), Color("c9f6fb"))
		draw_rect(Rect2(p.floor() - Vector2(1, 3), Vector2(2, 1)), Color("c9f6fb"))
		draw_arc(p, 6.0, -PI / 2.0, -PI / 2.0 + TAU * float(m["left"]) / 10.0, 16, Color(MAGIC, 0.9), 1.0)


const RES_COL := {"resource.biomass": Color("b9a2f0"), "resource.energy": Color("7fe3ef"), "resource.genome": Color("e7b85f"), "resource.ore": Color("f0a050")}
const RES_SHORT := {"resource.biomass": "ess", "resource.energy": "mana", "resource.genome": "shards", "resource.ore": "ore"}


## Design 5.8: the network view. The dungeon dims, the Core's network glows, every structure says what it
## makes per second, sleeping ones say why, ore seams say what is left.
func _draw_network(g) -> void:
	if not show_network:
		return
	draw_rect(Rect2(ORIGIN - Vector2(64, 64), world_size() + Vector2(128, 128)), Color(0.02, 0.01, 0.05, 0.55))
	var pulse := 0.55 + 0.25 * sin(t * 3.0)
	for c in sp.state.network:
		var r := Rect2(ORIGIN + Vector2(c) * CS, Vector2(CS, CS))
		draw_rect(r.grow(-5), Color(SOULS, 0.35 * pulse))
	for i in g.channel.size():   # cut-off channel pieces (not on the network) show in ember red
		if g.channel[i] != 0:
			var cc := Vector2i(i % g.w, i / g.w)
			if not sp.state.network.has(cc):
				draw_rect(Rect2(ORIGIN + Vector2(cc) * CS, Vector2(CS, CS)).grow(-5), Color(FIRE, 0.7))
	var font := Kit.pixel_font()
	for uid in sp.state.organs:
		var o: Dictionary = sp.state.organs[uid]
		var r2 := organ_rect(int(uid))
		var lines: Array = []
		if not bool(o["connected"]) and str(o["def"]) != "organ.heart":
			lines.append([Loc.t("no link"), FIRE])
		elif not sp.economy.is_working(int(uid)) and str(o["def"]) != "organ.heart":
			lines.append([Loc.t("asleep"), Color("9a90b0")])
		else:
			var out: Dictionary = sp.economy.organ_output(int(uid))
			for res in ["resource.energy", "resource.biomass", "resource.genome", "resource.ore"]:
				if float(out.get(res, 0.0)) > 0.001:
					lines.append(["+%s %s" % [_num(float(out[res])), Loc.t(str(RES_SHORT[res]))], RES_COL[res]])
		var y := r2.position.y - 4.0 - 8.0 * (lines.size() - 1)
		for ln in lines:
			var tw: float = font.get_string_size(str(ln[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			var p := Vector2(r2.get_center().x - tw * 0.5, y).floor()
			draw_rect(Rect2(p + Vector2(-2, -7), Vector2(tw + 4, 9)), Color(0, 0, 0, 0.65))
			draw_string(font, p, str(ln[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, ln[1])
			y += 8.0
	for i in g.tissue.size():   # ore seams: what is left
		if g.tissue[i] == Grid.T_ORE:
			var oc := Vector2i(i % g.w, i / g.w)
			var left: float = float(sp.state.ore_left.get("%d,%d" % [oc.x, oc.y], Defs.ORE["stock"]))
			var p2 := cell_center(oc) + Vector2(-6, 12)
			draw_string(font, p2.floor(), str(int(left)), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("f0a050") if left > 0.0 else Color("7a6a60"))


static func _num(v: float) -> String:
	return str(int(round(v))) if v >= 9.95 else "%.1f" % v


## Building clarity: with a structure in hand, faint rune-light marks every free floor cell next to the Core's
## network (a structure there works at once) and the network itself glows.
func _draw_reach(g) -> void:
	if not show_reach:
		return
	var pulse := 0.10 + 0.04 * sin(t * 3.0)
	var seen := {}
	var hall_full: bool = sp.state.phase != "sandbox" and sp.organs.core_hall_count() >= sp.organs.core_hall_cap()
	for c in sp.state.network:
		draw_rect(Rect2(ORIGIN + Vector2(c) * CS, Vector2(CS, CS)), Color(SOULS, 0.08))
		for n in g.neighbors(c):
			if seen.has(n) or sp.state.network.has(n) or not g.is_floor(n) or g.organ_at(n) >= 0 or g.is_entrance(n):
				continue
			if hall_full and g.room[g.idx(n)] == g.heart_room:
				continue   # the Core's hall has no room left
			seen[n] = true
			var r := Rect2(ORIGIN + Vector2(n) * CS, Vector2(CS, CS)).grow(-2)
			draw_rect(r, Color(NATURE, pulse))
			draw_rect(r, Color(NATURE, pulse + 0.15), false, 1.0)


## Tiny right-angle corner marks stay legible on dark ore without painting the whole floor.
func _draw_drill_sites(world_bounds: Rect2) -> void:
	if ghost_def != "organ.ore_drill":
		return
	for cell in drill_sites:
		var r := Rect2(ORIGIN + Vector2(cell) * CS, Vector2(CS, CS)).grow(-1)
		if not world_bounds.intersects(r):
			continue
		var color := Color("a5e5bb") if bool(drill_sites[cell]) else Color("ebbd74")
		draw_rect(r, Color(color, 0.20))
		for y in range(2):
			for x in range(2):
				var corner := r.position + Vector2(x, y) * (r.size - Vector2.ONE)
				draw_rect(Rect2(corner - Vector2(x * 4, 0), Vector2(5, 1)), color)
				draw_rect(Rect2(corner - Vector2(0, y * 4), Vector2(1, 5)), color)


func _draw_ghost(g) -> void:
	if ghost_def == "" or not g.in_bounds(ghost_cell):
		return
	var col := Color(NATURE, 0.45) if ghost_ok else Color(FIRE, 0.45)
	if ghost_def == "seal":
		draw_rect(Rect2(ORIGIN + Vector2(ghost_cell) * CS, Vector2(CS, CS)).grow(-1), col)
		return
	if ghost_def == "channel":
		for c in ghost_route:
			draw_rect(Rect2(cell_center(c) - Vector2(2, 2), Vector2(4, 4)), Color(SOULS, 0.6))
		draw_rect(Rect2(ORIGIN + Vector2(ghost_cell) * CS, Vector2(CS, CS)), col, false, 1.0)
		return
	for c in ghost_route:   # the channel that placement will carve
		draw_rect(Rect2(cell_center(c) - Vector2(2, 2), Vector2(4, 4)), Color(SOULS, 0.75))
	var cells: Array = sp.organs.footprint_cells(ghost_def, ghost_cell)
	var r := Rect2(ORIGIN + Vector2(cells[0]) * CS, Vector2(CS, CS))
	for c in cells:
		draw_rect(Rect2(ORIGIN + Vector2(c) * CS, Vector2(CS, CS)).grow(-1), col)
		r = r.merge(Rect2(ORIGIN + Vector2(c) * CS, Vector2(CS, CS)))
	var tx := structure_art(ghost_def)
	if tx != null:
		var bounds := building_rect(ghost_def, r) if tx is AtlasTexture else Rect2(r.position + Vector2(0, r.size.y - tx.get_height()), tx.get_size())
		draw_texture_rect(tx, bounds, false, Color(1, 1, 1, 0.6))


## Design 5.13: small marks over creatures: role synergies in effect, hybrids, the evolved, the void-born,
## elite invaders and sapped prey. Read straight from the state, nothing stored.
const MARK_COL := {"pack": Color("ff8a5c"), "shield": Color("8fc7ff"), "sapped": Color("9fd46a"), "hybrid": Color("c79be8"),
	"branch": Color("e7b85f"), "void": Color("8a5cff"), "elite": Color("ffe6a0")}


func _draw_rune_tracking() -> void:
	for flight in _rune_flights:
		var uid := int(flight["to"])
		if sp.state.units.has(uid):
			var u: Dictionary = sp.state.units[uid]
			if CollectorArt.carried(u) > 0:
				var k := clampf(float(flight["age"]) / 0.36, 0.0, 1.0)
				var dest := unit_screen_pos(u) + Vector2(0, -14 if not bool(u.get("boss", false)) else -19)
				var at := (flight["from"] as Vector2).lerp(dest, k) + Vector2(0, -12.0 * sin(k * PI))
				CollectorArt.gem(self, at.round(), 2.4)
	for u in sp.state.units.values():
		var count := CollectorArt.carried(u)
		if count > 0:
			var height := -36.0 if bool(u.get("boss", false)) else -26.0
			var p := (unit_screen_pos(u) + Vector2(0, height)).round()
			CollectorArt.gem(self, p, 3.0)
			if count > 1:
				draw_rect(Rect2(p + Vector2(4, -4), Vector2(8, 8)), CollectorArt.INK)
				draw_string(Kit.pixel_font(), p + Vector2(5, 3), str(count), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, CollectorArt.GOLD)
		var sample := CollectorArt.sample(sp, u)
		if sample.is_empty():
			continue
		var r := organ_rect(sample["target"]).grow(2)
		var col := CollectorArt.GOLD if bool(sample["takes_rune"]) else CollectorArt.EMPTY
		var from := unit_screen_pos(u) + Vector2(0, -17)
		var to := r.get_center()
		draw_line(from, to, Color(col, 0.35), 1.0)
		for y in [-1, 1]:
			for x in [-1, 1]:
				var at := to + r.size * Vector2(x, y) * 0.5
				draw_polyline(PackedVector2Array([at - Vector2(x * 5, 0), at, at - Vector2(0, y * 5)]), col, 1.4)
		var p := (Vector2(r.get_center().x, r.position.y) + Vector2(-14, -9)).round()
		draw_rect(Rect2(p, Vector2(28, 10)), CollectorArt.INK)
		CollectorArt.gem(self, p + Vector2(6, 5), 2.2, col, bool(sample["takes_rune"]))
		draw_string(Kit.pixel_font(), p + Vector2(12, 8), "%.1f" % float(sample["left"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col)


func _draw_marks() -> void:
	for uid in sp.state.units:
		var u: Dictionary = sp.state.units[uid]
		if str(u["team"]) == "abyss" and str(u["def"]) != "species.zero" and int(u.get("level", 1)) >= 3:
			_draw_rank(u)
		if sp.creatures.awakened(u):   # Design 6.9: an Awakened line wears a gilded glow
			var ap := unit_screen_pos(u)
			var k := 0.5 + 0.5 * sin(t * 3.0 + float(int(u["uid"])) * 0.7)
			draw_arc(ap + Vector2(0, 6), 7.5, 0.0, TAU, 24, Color(Color("ffd27a"), 0.3 + 0.35 * k), 1.0)
			for i in 3:
				var a := t * 1.6 + TAU * float(i) / 3.0 + float(int(u["uid"]))
				draw_rect(Rect2((ap + Vector2(cos(a) * 7.0, sin(a) * 3.0 - 4.0 - 3.0 * k)).floor(), Vector2(1, 1)), Color("fff3c4"))
		if u.has("chime_name"):
			var at := (unit_screen_pos(u) + Vector2(0, -25)).round()
			var hue := Kit.BRASS if u.has("chime_power") else Kit.VERDIGRIS
			draw_rect(Rect2(at - Vector2(4, 3), Vector2(9, 6)), Kit.OUTLINE)
			draw_rect(Rect2(at + Vector2(-3, 0), Vector2(7, 2)), hue)
			for dx in [-3, 0, 3]:
				draw_rect(Rect2(at + Vector2(dx, -2), Vector2(1, 2)), hue)
		var marks: Array = sp.creatures.marks(u)
		if u.has("bell_slot"):
			# One to three brass studs link a guard to its button, even for twins.
			var count := clampi(int(u.bell_slot) + 1, 1, 3)
			var left := (unit_screen_pos(u) + Vector2(-2 * count, -25)).floor()
			draw_rect(Rect2(left, Vector2(4 * count + 1, 5)), Kit.OUTLINE)
			for i in count:
				draw_rect(Rect2(left + Vector2(1 + i * 4, 1), Vector2(3, 3)), Kit.BRASS)
			marks.erase("elite")
		if marks.is_empty():
			continue
		var p := unit_screen_pos(u) + Vector2(-float(marks.size() - 1) * 2.5, -15.0)
		for m in marks:
			var c: Color = MARK_COL.get(str(m), Color.WHITE)
			draw_rect(Rect2(p.floor() + Vector2(-1, -1), Vector2(3, 3)), Color(0.05, 0.04, 0.08, 0.85))
			draw_rect(Rect2(p.floor(), Vector2(1, 1)), c)
			draw_rect(Rect2(p.floor() + Vector2(-1, 0), Vector2(3, 1)), Color(c, 0.75))
			draw_rect(Rect2(p.floor() + Vector2(0, -1), Vector2(1, 3)), Color(c, 0.75))
			p.x += 5.0


## Show assigned garrisons and early interception posts during preparation.
func _draw_garrisons(g) -> void:
	if str(sp.state.phase) == "sandbox":
		return
	var counts := {}
	for u in sp.state.units.values():
		var hall := int(u.get("hall", -1))
		if hall >= 0 and u["team"] == "abyss" and u["def"] != "species.zero":
			counts[hall] = int(counts.get(hall, 0)) + 1
	var carried: Dictionary = sp.state.units.get(carry_uid, {})
	var font: Font = Kit.pixel_font()
	var show_posts := _training_posts_visible()
	for ri in g.rooms.size():
		var n := int(counts.get(ri, 0))
		var empty_post := show_posts and n == 0 and _route_posts.has(ri)
		var target: bool = not carried.is_empty() and ri == carry_room
		if n == 0 and not target and not empty_post:
			continue
		var cap: int = sp.creatures.capacity(ri)
		var rect: Rect2i = g.rooms[ri]
		var rr := Rect2(ORIGIN + Vector2(rect.position) * CS, Vector2(rect.size) * CS)
		var col := Color("a9f3e1") if n < cap else Color("9fbfff")
		if empty_post:
			col = FLOOR_ROUTE.lightened(0.23)
		if target:
			var ok := bool(carry_preview.get("ok", false))
			col = Color("a9f3e1") if ok else Color("ff7870")
			draw_rect(rr, Color(col, 0.09))
			draw_rect(rr.grow(-1), Color(col, 0.8), false, 1.5)
		var txt := "%d/%d" % [n, cap]
		var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var badge := Rect2(rr.end.x - w - 21.0, rr.position.y + 3.0, w + 18.0, 12.0)
		draw_rect(badge, Color("15101e", 0.96))
		draw_rect(badge, Color(col, 0.7), false, 1.0)
		draw_texture(tex("field.shield"), badge.position + Vector2(1, 0), col)
		draw_string(font, badge.position + Vector2(14, 9), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col)
	for uid in squad:
		if not sp.state.units.has(uid):
			continue
		var start := unit_screen_pos(sp.state.units[uid])
		var col := Color("ffdb91") if uid == carry_uid else Color("94ffdf")
		draw_arc(start + Vector2(0, 4), 9.0, 0.0, TAU, 24, col, 1.5)
		var post: Dictionary = carry_preview.get("orders", {}).get(uid, {})
		if carry_room < 0 or post.is_empty():
			continue
		var points := PackedVector2Array([start.round()])
		for c in post.route:
			points.append(cell_center(c).round())
		if points.size() > 1:
			draw_polyline(points, Color("101d25", 0.9), 3.5)
			draw_polyline(points, Color(col, 0.86), 1.3)
			for i in range(2, points.size(), 3):
				draw_circle(points[i], 1.65, col)
		_draw_order_pin(cell_center(post.cell), col, 1.0)
	var age := t - order_ping_t
	if age < 1.6:
		var fade := 1.0 - age / 1.6
		draw_arc(order_ping, lerpf(6.0, 17.0, 1.0 - pow(fade, 2.0)), 0.0, TAU, 28, Color("a9f3e1", fade * 0.74), 1.2)
		_draw_order_pin(order_ping, Color("c6ffe9"), fade)
		for at in extra_pings:
			_draw_order_pin(at, Color("c6ffe9"), fade)


func mark_garrison_order(cell: Vector2i) -> void:
	extra_pings.clear()
	order_ping = cell_center(cell)
	order_ping_t = t


func _draw_order_pin(p: Vector2, col: Color, alpha: float) -> void:
	var points := PackedVector2Array([p + Vector2(0, -6), p + Vector2(6, 0), p + Vector2(0, 6), p + Vector2(-6, 0), p + Vector2(0, -6)])
	draw_colored_polygon(points.slice(0, 4), Color("153a39", alpha * 0.85))
	draw_polyline(points, Color(col, alpha), 1.4)
	draw_rect(Rect2(p - Vector2.ONE, Vector2(2, 2)), Color(col, alpha))


## First non-Core hall on each reachable route. Several entrances may share a post.
static func interception_posts(paths: Array, core_hall: int, hall_at: Callable) -> Dictionary:
	var posts := {}
	for path in paths:
		for cell in path:
			var hall := int(hall_at.call(cell))
			if hall == core_hall:
				break
			if hall >= 0:
				posts[hall] = true
				break
	return posts


func _route_visible() -> bool:
	return str(sp.state.phase) == "prep" and not show_network and not show_reach


func _training_posts_visible() -> bool:
	return training_aid and _route_visible() and FirstDawnGuide.training_dawn(sp.state) and str(sp.state.next_wave.get("boss", "")).is_empty()


func is_interception_post(hall: int) -> bool:
	if not _training_posts_visible():
		return false
	_refresh_routes()
	return _route_posts.has(hall)


var _lesson_posts_key := []
var _lesson_posts := {}


## Readable first choices, using the same projected route and legal assignments as the map.
func lesson_posts(uid: int) -> Dictionary:
	if not _training_posts_visible() or not sp.state.units.has(uid):
		return {}
	_refresh_routes()
	var candidates := _route_posts.keys()
	var core: int = sp.state.grid.heart_room
	var load: Array = []
	for ri in candidates + [core]:
		load.append(sp.creatures.garrison(ri).size())
	var unit: Dictionary = sp.state.units[uid]
	var key := [_route_key, uid, sp.creatures.cell_of(unit), unit.get("hall"), unit.get("home"), load]
	if _lesson_posts_key == key:
		return _lesson_posts
	_lesson_posts_key = key
	_lesson_posts = {}
	if sp.creatures.assignment_preview(uid, core).get("ok", false):
		_lesson_posts["core"] = core
	candidates.sort()
	var best := -1
	var paths := 0
	for ri in candidates:
		var covers: int = _route_coverage[ri].x
		if covers > paths and sp.creatures.assignment_preview(uid, ri).get("ok", false):
			best = int(ri)
			paths = covers
	if best >= 0:
		_lesson_posts["front"] = best
	return _lesson_posts


## Use the same route and intercept posts on the dungeon and the tactical map.
func minimap_forecast() -> Dictionary:
	if str(sp.state.phase) != "prep":
		return {}
	_refresh_routes()
	var elite: Vector2i = sp.invasions.dawn_trial_entry() if sp.invasions.dawn_trial_selected() else Vector2i(-1, -1)
	return {"routes": _routes, "posts": _route_posts if _training_posts_visible() else {}, "elite": elite,
		"new_entries": sp.invasions.new_wave_entries(), "root_opening": sp.roots.tactical_opening(), "root_terrain": sp.roots.terrain_preview(), "boss_entry": sp.invasions.boss_approach()}


## Approximate routes towards the Core, not a promise about individual enemy targets.
## A hall contributes once per entrance, even if a path touches its hall twice.
static func route_coverage(paths: Array, weights: Dictionary, hall_at: Callable) -> Dictionary:
	var out := {}
	for path in paths:
		if path.is_empty():
			continue
		var seen := {}
		for cell in path:
			var hall := int(hall_at.call(cell))
			if hall < 0 or seen.has(hall):
				continue
			seen[hall] = true
			var counts: Vector2i = out.get(hall, Vector2i.ZERO)
			out[hall] = counts + Vector2i(1, int(weights.get(path[0], 0)))
	return out


## Shared by the planning tooltip, the order preview and the minimap.
func hall_route_brief(ri: int) -> String:
	if ri < 0 or str(sp.state.phase) != "prep":
		return ""
	var lines := PackedStringArray()
	# The Drill may open another path at dawn; its separate breach forecast is authoritative.
	if not sp.drill.active():
		_refresh_routes()
		if _route_entries > 0:
			var found: Vector2i = _route_coverage.get(ri, Vector2i.ZERO)
			if found.x > 0:
				if sp.invasions.has_detailed_forecast() and _route_reachable == _route_entries:
					lines.append(Loc.t("Expected here: %d / %d invaders") % [found.y, _route_invaders])
				else:
					lines.append(Loc.t("Projected approaches through this hall: %d / %d") % [found.x, _route_entries])
			elif _route_reachable == _route_entries:
				lines.append(Loc.t("Not on the projected attack routes."))
			else:
				lines.append(Loc.t("Some approaches cannot be traced."))
	if sp.invasions.keeper_flank_hall() == ri:
		lines.append(Loc.t("A manually posted defender here delays the rally by up to 8 seconds."))
	if sp.halls.salvage_enabled() and sp.halls.fortification_level(ri, false) >= 2:
		lines.append(_outpost_route_status(ri))
	if sp.fire.active():
		var vents := {}
		for vent in sp.fire.vents():
			for c in sp.fire.ignition_cells(vent, int(sp.fire.k("vent_radius"))):
				if sp.creatures.hall_at(c) == ri:
					vents[c] = true
		if not vents.is_empty():
			lines.append(Loc.t("Vent danger: %d tiles in this hall") % vents.size())
	if sp.water.active():
		var flooded := 0
		for c in MinesArt.spread(sp)["flood"]:
			if sp.creatures.hall_at(c) == ri:
				flooded += 1
		if flooded > 0:
			lines.append(Loc.t("Flooding at dawn: %d tiles in this hall") % flooded)
	return "\n".join(lines)


## Tell the player what's missing now instead of repeating the same rule after an order.
func _outpost_route_status(ri: int) -> String:
	if sp.halls.fortification_level(ri) < 2:
		return Loc.t("Outpost idle: reconnect or power the upgraded Guard Post.")
	var assigned := 0
	var present := 0
	for uid in sp.creatures.team_units("abyss"):
		var u: Dictionary = sp.state.units[uid]
		if not bool(u.get("hall_manual", false)) or int(u.get("hall", -1)) != ri or float(u["hp"]) <= 0.0:
			continue
		if str(u.get("orig_team", u["team"])) != "abyss":
			continue
		assigned += 1
		if sp.creatures._at_home(u):
			present += 1
	if assigned == 0:
		return Loc.t("Outpost salvage: assign a fighter manually to earn ore here.")
	if present == 0:
		return Loc.t("Outpost salvage: fighters on their way (%d assigned).") % assigned
	return Loc.t("Outpost: %d/%d fighters in place · +%d ore per local finish (max %d per wave).") % [
		present, assigned, sp.halls.SALVAGE_PER_INVADER, sp.halls.SALVAGE_PER_WAVE]


func _clear_route_cache() -> void:
	_route_key = ""
	_routes.clear()
	_route_posts.clear()
	_route_coverage.clear()
	_route_entries = 0
	_route_reachable = 0
	_route_invaders = 0


func _refresh_routes() -> void:
	var q: Array = sp.invasions.planned_queue()
	var hu: int = sp.organs.heart_uid()
	if q.is_empty() or hu < 0:
		_clear_route_cache()
		return
	var ents := {}
	for item in q:
		var entry := Vector2i(int(item["cell"][0]), int(item["cell"][1]))
		if sp.state.grid.in_bounds(entry):
			ents[entry] = int(ents.get(entry, 0)) + 1
	var entries := ents.keys()
	entries.sort()
	var weighted := []
	for entry in entries:
		weighted.append([entry, ents[entry]])
	var root_key: String = sp.roots.forecast_key()
	var key := "%d:%d:%d:%d:%s:%s" % [int(sp.state.next_wave.get("number", 0)), int(sp.state.grid_version), hu, q.size(), str(weighted), root_key]
	if key == _route_key:
		return
	_route_key = key
	_routes.clear()
	var reachable: Array = []
	var pathing = sp.roots.forecast_paths(root_key)
	var goal: Array = pathing.stand_cells(sp.organs.cells_of(hu))
	for e in entries:
		var path: Array = pathing.path_to_any(e, goal)
		var can_reach := not path.is_empty() or goal.has(e)
		path.push_front(e)
		_routes.append(path)
		if can_reach:
			reachable.append(path)
	_route_posts = interception_posts(reachable, int(sp.state.grid.heart_room), sp.creatures.hall_at)
	_route_coverage = route_coverage(reachable, ents, sp.creatures.hall_at)
	_route_entries = entries.size()
	_route_reachable = reachable.size()
	_route_invaders = q.size()


## Show the approximate advance from the scheduled entrance towards the Core.
func _draw_route() -> void:
	if not _route_visible():
		return
	_refresh_routes()
	var marked := {}
	var elite_from: Vector2i = sp.invasions.dawn_trial_entry() if sp.invasions.dawn_trial_selected() else Vector2i(-1, -1)
	var entry_icon := tex("field.entry")
	var arrow := tex("field.route")
	for path in _routes:
		var entry := cell_center(path[0])
		var elite_route: bool = path[0] == elite_from
		if entry_icon != null:
			draw_texture(entry_icon, entry + Vector2(-6, -13), Color("ff946c") if elite_route else Color.WHITE)
		if elite_route:
			var mark := entry + Vector2(0, -18)
			draw_rect(Rect2(mark - Vector2(5, 5), Vector2(10, 10)), Color("29171d"))
			draw_string(ThemeDB.fallback_font, mark + Vector2(-2, 3), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("ff9c75"))
		for i in range(path.size() - 1):
			var c: Vector2i = path[i]
			if marked.has(c):
				continue
			marked[c] = true
			var here := cell_center(c)
			var ahead := cell_center(path[i + 1])
			var direction := (ahead - here).normalized()
			var start := here + direction * 3.0
			var stop := ahead - direction * 3.0
			draw_line(start, stop, Color("20151e", 0.88), 3.0)
			draw_line(start, stop, Color("ff946c", 0.87) if elite_route else Color(FLOOR_ROUTE, 0.74), 1.5)
			if i > 0 and i % 4 == 0 and arrow != null:
				draw_set_transform(here, (ahead - here).angle())
				draw_texture(arrow, Vector2(-6, -6))
				draw_set_transform(Vector2.ZERO)


## Design 6.5: a veteran (level 3+) wears a little crown; an elder (level 5) also glows from below.
func _draw_rank(u: Dictionary) -> void:
	var p := unit_screen_pos(u)
	var elder := int(u.get("level", 1)) >= 5
	var col := Color("c79be8") if elder else Color("e7b85f")
	if elder:
		var k := 0.5 + 0.5 * sin(t * 2.5 + float(int(u["uid"])))
		draw_arc(p + Vector2(0, 6), 6.5, 0.0, TAU, 20, Color(col, 0.35 + 0.3 * k), 1.0)
	var c := (p + Vector2(0, -12)).floor()
	draw_rect(Rect2(c + Vector2(-3, 0), Vector2(7, 2)), Color("1a1222"))
	draw_rect(Rect2(c + Vector2(-3, -2), Vector2(1, 2)), col)
	draw_rect(Rect2(c + Vector2(0, -3), Vector2(1, 3)), col)
	draw_rect(Rect2(c + Vector2(3, -2), Vector2(1, 2)), col)
	draw_rect(Rect2(c + Vector2(-3, 0), Vector2(7, 1)), col)
