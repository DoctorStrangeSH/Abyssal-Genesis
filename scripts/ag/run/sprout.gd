extends Node
## Root of one sprout (AG-01): owns SproutState and the system nodes, runs the fixed 10 Hz clock.
## View and HUD read `state` and call methods here or on the systems.

const Sprout = preload("res://scripts/ag/run/sprout_state.gd")
const Reg = preload("res://scripts/ag/core/registry.gd")
const TaskSystem = preload("res://scripts/ag/systems/task_system.gd")
const MapGen = preload("res://scripts/ag/systems/map_gen.gd")
const OrganSystem = preload("res://scripts/ag/systems/organ_system.gd")
const EconomySystem = preload("res://scripts/ag/systems/economy_system.gd")
const CreatureSystem = preload("res://scripts/ag/systems/creature_system.gd")
const GeneticsSystem = preload("res://scripts/ag/systems/genetics_system.gd")
const EvolutionSystem = preload("res://scripts/ag/systems/evolution_system.gd")
const CommandSystem = preload("res://scripts/ag/systems/command_system.gd")
const MindSystem = preload("res://scripts/ag/systems/mind_system.gd")
const RuneSystem = preload("res://scripts/ag/systems/rune_system.gd")
const InvasionSystem = preload("res://scripts/ag/systems/invasion_system.gd")
const BossSystem = preload("res://scripts/ag/systems/boss_system.gd")
const StorySystem = preload("res://scripts/ag/systems/story_system.gd")
const RootSystem = preload("res://scripts/ag/systems/root_system.gd")
const SporeSystem = preload("res://scripts/ag/systems/spore_system.gd")
const WaterSystem = preload("res://scripts/ag/systems/water_system.gd")
const QuarantineSystem = preload("res://scripts/ag/systems/quarantine_system.gd")
const FireSpread = preload("res://scripts/ag/systems/fire_spread.gd")
const ResonanceSystem = preload("res://scripts/ag/systems/resonance_system.gd")
const ChorusSystem = preload("res://scripts/ag/systems/chorus_system.gd")
const DrillSystem = preload("res://scripts/ag/systems/drill_system.gd")
const RootSong = preload("res://scripts/ag/systems/root_song.gd")
const HallSystem = preload("res://scripts/ag/systems/hall_system.gd")
const RelicSystem = preload("res://scripts/ag/systems/relic_system.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")

const TICK := 0.1

signal started
signal before_live_step

var state = null
var organs: OrganSystem
var economy: EconomySystem
var creatures: CreatureSystem
var genetics: GeneticsSystem
var evolution: EvolutionSystem
var commands: CommandSystem
var minds: MindSystem
var runes: RuneSystem
var invasions: InvasionSystem
var bosses: BossSystem
var story: StorySystem
var roots: RootSystem
var spores: SporeSystem
var tasks   # Design 6.7: TaskSystem
var slowmo := 1.0   # Design 6.8: the run scene slows time for a beat when a boss falls
var water: WaterSystem
var quarantine: QuarantineSystem
var fire: FireSpread
var resonance: ResonanceSystem
var chorus: ChorusSystem
var drill: DrillSystem
var root_song: RootSong
var halls: HallSystem
var relics: RelicSystem
var campaign = null         # CampaignState: decisions and story flags (a fresh one when none is given)
var speed := 1.0
var _acc := 0.0
var dawn_requested := false


func frame_progress() -> float:
	return clampf(_acc / TICK, 0.0, 1.0)


func _init() -> void:
	organs = OrganSystem.new()
	organs.name = "Organs"
	add_child(organs)
	economy = EconomySystem.new()
	economy.name = "Economy"
	add_child(economy)
	creatures = CreatureSystem.new()
	creatures.name = "Creatures"
	add_child(creatures)
	genetics = GeneticsSystem.new()
	genetics.name = "Genetics"
	add_child(genetics)
	evolution = EvolutionSystem.new()
	evolution.name = "Evolution"
	add_child(evolution)
	commands = CommandSystem.new()
	commands.name = "Commands"
	add_child(commands)
	minds = MindSystem.new()
	minds.name = "Minds"
	add_child(minds)
	runes = RuneSystem.new()
	runes.name = "Runes"
	add_child(runes)
	invasions = InvasionSystem.new()
	invasions.name = "Invasions"
	add_child(invasions)
	bosses = BossSystem.new()
	bosses.name = "Bosses"
	add_child(bosses)
	spores = SporeSystem.new()
	spores.name = "Spores"
	add_child(spores)
	tasks = TaskSystem.new()
	tasks.name = "Tasks"
	add_child(tasks)
	relics = RelicSystem.new()
	relics.name = "Relics"
	add_child(relics)
	halls = HallSystem.new()
	halls.name = "Halls"
	add_child(halls)
	root_song = RootSong.new()
	root_song.name = "RootSong"
	add_child(root_song)
	drill = DrillSystem.new()
	drill.name = "Drill"
	add_child(drill)
	chorus = ChorusSystem.new()
	chorus.name = "Chorus"
	add_child(chorus)
	resonance = ResonanceSystem.new()
	resonance.name = "Resonance"
	add_child(resonance)
	fire = FireSpread.new()
	fire.name = "Fire"
	add_child(fire)
	quarantine = QuarantineSystem.new()
	quarantine.name = "Quarantine"
	add_child(quarantine)
	water = WaterSystem.new()
	water.name = "Water"
	add_child(water)
	roots = RootSystem.new()
	roots.name = "Roots"
	add_child(roots)
	story = StorySystem.new()
	story.name = "Story"
	add_child(story)


## New sprout: generate the map and grow the Heart Bud in the middle of its hall.
func start(seed_value: int, biome_id: String = "biome.catacombs", campaign_in = null, expedition_data: Dictionary = {}, annex_size := Vector2i.ZERO) -> void:
	if campaign_in != null:
		campaign = campaign_in
	if campaign == null:
		campaign = Campaign.new()
	state = Sprout.new(seed_value, biome_id)
	state.expedition = expedition_data
	state.grid = MapGen.generate(state.rng, biome_id)
	if annex_size != Vector2i.ZERO:
		var rift = load("res://scripts/ag/run/expedition.gd")
		state.expedition["annex"] = rift.attach_annex(state.grid, annex_size)
	_wire()
	var c: Vector2i = state.grid.room_center(state.grid.heart_room) - Vector2i(1, 1)
	var uid := organs.place("organ.heart", c)
	assert(uid >= 0, "Heart room must fit the Heart")
	for r in Defs.ECONOMY["start"]:
		state.resources[r] = 0.0
		economy.apply(str(r), float(Defs.ECONOMY["start"][r]), "Sprout start")
	started.emit()


## Continue a loaded sprout.
func resume(loaded, campaign_in = null) -> void:
	if campaign_in != null:
		campaign = campaign_in
	if campaign == null:
		campaign = Campaign.new()
	state = loaded
	for u in state.units.values():
		GeneticsSystem.restore_regeneration(u)
	_open_expedition_outposts()
	_wire()
	organs.recompute(true)
	started.emit()


## A real run: waves of the Order with rewards between them (the sandbox stays without waves).
func start_run(seed_value: int, biome_id: String = "biome.catacombs", campaign_in = null, echo: int = 0, expedition_data: Dictionary = {}) -> void:
	start(seed_value, biome_id, campaign_in, expedition_data)
	_apply_gifts()
	if echo > 0:
		_apply_echo(echo)
	relics.roll_omen(int(campaign.sprouts))
	spores.seed_patches()
	invasions.begin()
	_first_gate()
	load("res://scripts/ag/run/expedition_legacy.gd").apply_opening(self)
	story.begin()


## Stage the next act off-screen so an invalid placement cannot destroy the old act.
func start_rift_arrival(seed_value: int, manifest: Dictionary) -> void:
	var rift = load("res://scripts/ag/run/expedition.gd")
	var exp: Dictionary = manifest["expedition"].duplicate(true)
	exp["act"] = int(exp["act"]) + 1
	# These describe the leg just left; even a Core-only landing needs fresh markers.
	for key in ["ready", "landing", "annex_room", "annex_footprint", "rift_destination", "rift_hall", "rift_cargo"]:
		exp.erase(key)
	start(seed_value, str(manifest["destination"]), manifest["campaign"], exp, manifest["size"])
	_apply_gifts()
	_open_expedition_outposts()
	# Gifts may create a starter rune or Ren in an ordinary run, but not a second copy here.
	state.units.clear()
	state.runes.clear()
	state.organs[organs.heart_uid()]["runes"] = []
	state.stats.clear()
	var annex: Dictionary = exp.get("annex", {})
	exp.erase("annex")
	state.phase = "prep"
	if not rift.restore(self, manifest, annex):
		return
	var has_gate := false
	for o in state.organs.values():
		if str(o["def"]) == "organ.incubator":
			has_gate = true
	if not has_gate:
		_first_gate()
	relics.roll_omen(int(campaign.sprouts))
	invasions.begin_arrival()
	story.begin()
	exp["profile"] = campaign.to_dict()
	exp["ready"] = true


## On arrival the expedition always offers a counterweight to the weaker Core cannon.
## This does not unlock a blueprint in the ordinary campaign or consume a loadout slot.
func _open_expedition_outposts() -> void:
	if int(state.expedition.get("version", 0)) != 1 or int(state.expedition.get("act", 0)) < 1:
		return
	for key in ["closed", "benched"]:
		if state.mods.has(key):
			(state.mods[key] as Array).erase("organ.guard_post")


## Design 6.3: Gates may not stand in the Core's hall, so every run opens with one Summoning Gate already built,
## free, in the nearest hall the Order must cross, joined to the Core by a channel.
var give_first_gate := true   # tests of an empty dungeon turn it off


func _first_gate() -> void:
	if organs.heart_uid() < 0 or not give_first_gate:
		return
	var road: Array = creatures.route_halls()
	var hc := Vector2(organs.cells_of(organs.heart_uid())[0])
	road.sort_custom(func(a, b): return Vector2(state.grid.room_center(a)).distance_to(hc) < Vector2(state.grid.room_center(b)).distance_to(hc))
	for ri in road:
		var mid: Vector2i = state.grid.room_center(ri)
		var spots: Array = []
		var r: Rect2i = state.grid.rooms[ri]
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				spots.append(Vector2i(x, y))
		spots.sort_custom(func(a, b): return Vector2(a).distance_to(hc) < Vector2(b).distance_to(hc))
		for c in spots:
			if not bool(organs.can_place("organ.incubator", c)["ok"]):
				continue
			var info: Dictionary = organs.join_info("organ.incubator", c)
			if not bool(info["reachable"]) and not bool(info["joined"]):
				continue
			var free: Dictionary = (Reg.get_def("organ.incubator").get("cost", {}) as Dictionary).duplicate()
			var rc: Dictionary = organs.route_cost(info["route"])
			for res in rc:
				free[res] = float(free.get(res, 0.0)) + float(rc[res])
			for res in free:
				economy.apply(str(res), float(free[res]), "The first Gate")
			if organs.place_joined("organ.incubator", c) >= 0:
				return


## Echoes of Genesis: every distortion up to `depth` (Defs.ECHO). Kept in s.mods, so a saved echo stays an echo.
func _apply_echo(depth: int) -> void:
	var ds: Array = Defs.ECHO["distortions"]
	depth = clampi(depth, 1, ds.size())
	state.mods["echo"] = depth
	for i in depth:
		var m: Dictionary = ds[i]["mods"]
		for k in m:
			state.mods[k] = int(state.mods.get(k, 0)) + int(m[k])
	var core_pct := int(state.mods.get("echo_core_pct", 0))
	if core_pct != 0:
		var h: Dictionary = state.organs[organs.heart_uid()]
		h["max_hp"] = float(h["max_hp"]) * (1.0 + float(core_pct) / 100.0)
		h["hp"] = float(h["max_hp"])


## Gifts of the Sleep bought with memory (Defs.SLEEP).
func _apply_gifts() -> void:
	# creatures opened by rooted biomes
	var opened: Array = []
	for sid in Defs.SPECIES:
		var unlock := str(Defs.SPECIES[sid].get("unlock", ""))
		if unlock != "" and campaign.rooted.has(unlock):
			opened.append(str(sid))
	state.mods["species"] = opened
	for sid in campaign.bestiary:   # Design 6.9: Bestiary ranks of each line
		state.mods["best." + str(sid)] = int(campaign.bestiary[sid])
	state.mods["closed"] = campaign.closed_ids()
	# Design 5.5: open machines left out of this sprout's set wait as blueprints
	var benched: Array = []
	var kit: Array = campaign.active_loadout()
	for id in campaign.loadout_choices():
		if not kit.has(id):
			benched.append(id)
			(state.mods["closed"] as Array).append(id)
	state.mods["benched"] = benched
	# A loss doesn't unlock the regular kit. Keep the starter pair and gentler waves until the first root.
	if campaign.flags.has("gated") and int(campaign.sprouts_rooted) == 0 and campaign.rooted.is_empty():
		state.mods["tutorial"] = 1
	state.mods["relic_pool"] = campaign.relic_pool()   # Design 4.5: Grimoire relics only once bought   # Design 4.2: not yet opened in this campaign
	var g: Dictionary = Defs.SLEEP["gifts"]
	var lv: int = campaign.gift_level("sleep.deep_roots")
	if lv > 0:
		economy.apply("resource.biomass", float(g["sleep.deep_roots"]["essence"]) * lv, "Gift: Deep Roots")
	if campaign.gift_level("sleep.old_rune") > 0:
		state.mods["first_rune_level"] = 2
	if campaign.gift_level("sleep.wide_choice") > 0:
		state.mods["reward_extra"] = 1
	lv = campaign.gift_level("sleep.thick_core")
	if lv > 0:
		var h: Dictionary = state.organs[organs.heart_uid()]
		var mult := 1.0 + float(g["sleep.thick_core"]["hp"]) * lv
		h["max_hp"] = float(h["max_hp"]) * mult
		h["hp"] = float(h["max_hp"])
		h["gift_hp"] = mult
	lv = campaign.gift_level("sleep.mana_well")
	if lv > 0:
		state.mods["mana_bonus_x10"] = int(round(float(g["sleep.mana_well"]["mana"]) * lv * 10.0))
	lv = campaign.gift_level("sleep.iron_bark")
	if lv > 0:
		state.mods["structure_hp_pct"] = int(round(float(g["sleep.iron_bark"]["hp"]) * lv * 100.0))
		for o in state.organs:
			organs.apply_gift_hp(int(o))
	if campaign.gift_level("sleep.core_socket") > 0:
		state.mods["core_socket"] = 1
	lv = campaign.gift_level("sleep.quick_gates")
	if lv > 0:
		state.mods["breed_time_pct"] = int(round(float(g["sleep.quick_gates"]["time"]) * lv * 100.0))
	lv = campaign.gift_level("sleep.hardy_lines")
	if lv > 0:
		state.mods["creature_hp_pct"] = int(round(float(g["sleep.hardy_lines"]["hp"]) * lv * 100.0))
	lv = campaign.gift_level("sleep.rune_memory")
	if lv > 0:
		var pool: Array = Defs.RUNES.keys()
		pool.sort()
		var rr: RandomNumberGenerator = state.rng.get_rng("breeding")
		for i in lv:
			runes.add_rune(str(pool[rr.randi_range(0, pool.size() - 1)]), 1)
	if campaign.gift_level("sleep.early_ren") > 0:
		var uid: int = creatures.spawn_creature("species.zero", creatures.spawn_cell_near(organs.heart_uid()))
		if uid >= 0:
			state.fx.emit("zero_embodied", uid, 0.0)


func _wire() -> void:
	_acc = 0.0
	dawn_requested = false
	organs.setup(state)
	organs.economy = economy
	economy.setup(state, organs)
	economy.creatures = creatures
	creatures.setup(state, organs, economy)
	genetics.setup(state, organs, economy)
	evolution.setup(state, genetics, creatures)
	organs.genetics = genetics
	organs.evolution = evolution
	creatures.genetics = genetics
	creatures.evolution = evolution
	commands.setup(state, organs, economy, creatures)
	minds.setup(state, economy, creatures)
	creatures.minds = minds
	runes.setup(state, organs, economy, creatures)
	creatures.runes = runes
	economy.runes = runes
	organs.runes = runes
	invasions.setup(state, organs, creatures, runes, economy)
	bosses.setup(state, organs, creatures)
	invasions.bosses = bosses
	roots.setup(state, organs, creatures)
	invasions.roots = roots
	spores.setup(state, organs, creatures, economy)
	tasks.setup(state, economy, runes, organs)
	invasions.spores = spores
	bosses.spores = spores
	creatures.spores = spores
	water.setup(state, organs, creatures)
	quarantine.setup(state, organs)
	fire.setup(state, organs, creatures, economy)
	resonance.setup(state, organs, creatures)
	resonance.runes = runes
	bosses.resonance = resonance
	chorus.setup(state, organs, creatures, economy)
	creatures.chorus = chorus
	bosses.chorus = chorus
	drill.setup(state, organs, creatures, economy)
	invasions.drill = drill
	bosses.drill = drill
	root_song.setup(state, creatures)
	creatures.root_song = root_song
	halls.setup(state, organs, creatures, runes)
	relics.setup(state, organs, creatures)
	halls.relics = relics
	halls.invasions = invasions
	organs.relics = relics
	invasions.relics = relics
	creatures.relics = relics
	economy.relics = relics
	economy.halls = halls
	fire.runes = runes
	creatures.fire = fire
	bosses.fire = fire
	invasions.quarantine = quarantine
	bosses.quarantine = quarantine
	invasions.water = water
	bosses.water = water
	creatures.water = water
	runes.water = water
	runes.bosses = bosses
	story.setup(state, campaign, organs, creatures, economy, bosses)
	creatures.story = story


var night_scale := 1.0   # Design 6.2: the playable run sets Defs.WAVES.night_scale


func _process(delta: float) -> void:
	if dawn_requested:
		# Spend a bounded slice of each frame on the remaining night.
		var deadline := Time.get_ticks_usec() + 3000
		for i in 24:
			if not _can_advance_night() or Time.get_ticks_usec() >= deadline:
				break
			step()
		dawn_requested = _can_advance_night()
		return
	if state == null or state.time_stopped() or state.lost:
		return
	if state.live_seconds >= 0.0 and str(state.phase) in ["prep", "wave"]:
		state.live_seconds += delta
	_acc += delta * speed * slowmo * (night_scale if state.phase == "prep" else 1.0)
	while _acc >= TICK:
		_acc -= TICK
		before_live_step.emit()
		step()
		if state.time_stopped() or state.lost:
			_acc = 0.0
			break


func _can_advance_night() -> bool:
	return state != null and state.phase == "prep" and not state.lost and not story.active()


func request_dawn() -> void:
	dawn_requested = _can_advance_night()


## Real seconds left until dawn at the current speed.
func night_left() -> float:
	return float(state.phase_t) / maxf(0.01, night_scale * speed)


## One fixed simulation tick (also called directly by tests).
func step() -> void:
	var was_prep: bool = state.phase == "prep"
	state.tick += 1
	organs.tick(TICK)
	economy.tick(TICK)
	commands.tick(TICK)
	runes.tick(TICK)
	if state.phase != "sandbox":
		invasions.tick(TICK)
	bosses.tick(TICK)
	# Give peaceful prep actions a real-time budget without changing any other
	# system's clock or applying prep pacing on the transition into combat.
	var prep_dt := TICK / maxf(0.01, night_scale) if was_prep and state.phase == "prep" else TICK
	creatures.tick(TICK, prep_dt)
	evolution.tick(TICK)
	minds.tick(TICK)
	spores.tick(TICK)
	tasks.tick(TICK)
	water.tick(TICK)
	quarantine.tick(TICK)
	fire.tick(TICK)
	resonance.tick(TICK)
	chorus.tick(TICK)
	drill.tick(TICK)
	root_song.tick(TICK)
	halls.tick(TICK)
	if state.phase != "sandbox":
		story.tick(TICK)
