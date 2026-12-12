extends Node
## Stage 03 anatomy sandbox: generate a sprout, grow organs, lay and cut channels.
## godot res://scenes/ag/sandbox.tscn [-- --seed=N --shot=/path.png]
## Keys: 1-5 organs, C channel (Shift+click: auto-route to the network), X cut, D debug damage,
##       R new map, Space pause, Esc / right click: drop the tool.
##       Over an organ: S sleep/wake, P priority, A reabsorb. B drops a pilgrim's body into the Stomach queue.
##       Click an Incubator (no tool) to breed. Z embody Zero, Q Bone Storm, E send one invader, W send a wave.
##       G over a creature or an organ: genetics of its line. Adaptation offers appear bottom right.

const MinesArt = preload("res://scripts/ag/ui/mines_art.gd")
const FungalArt = preload("res://scripts/ag/ui/fungal_art.gd")
const Expedition = preload("res://scripts/ag/run/expedition.gd")
const ExpeditionLegacy = preload("res://scripts/ag/run/expedition_legacy.gd")
const RiftLoadout = preload("res://scripts/ag/ui/rift_loadout.gd")
const RiftRisks = preload("res://scripts/ag/ui/rift_risks.gd")
const RiftSequence = preload("res://scripts/ag/ui/rift_sequence.gd")
var rift_playing := false
var rift_error := ""
const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const View = preload("res://scripts/ag/ui/anatomy_view.gd")
const Reg = preload("res://scripts/ag/core/registry.gd")
const UI = preload("res://scripts/ui/ui_style.gd")
const ResourceBar = preload("res://scripts/ag/ui/resource_bar.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const CombatLog = preload("res://scripts/ag/systems/combat_log.gd")
const COMMAND_KEYS := {"command.focus": "F", "command.protect": "V", "command.seal": "T", "command.regen": "H"}
const FX_SOUND := {
	"organ_destroyed": "blast", "creature_born": "place",
	"organ_grow": "place", "channel_grow": "click", "zero_embodied": "ability", "bone_storm": "blast", "zero_level": "level",
	"mutation": "combo", "recipe_found": "combo", "adaptation_offered": "ability", "mind_released": "loot", "mind_digest": "devour",
	"mind_archive": "level", "mind_zero": "devour", "cmd_focus": "click", "cmd_protect": "click", "cmd_seal": "quench",
	"cmd_regen": "ability", "spores": "ignite", "invader_arrives": "escape", "zero_fell": "boss", "organ_sleep": "click",
	"boss_arrives": "boss", "boss_phase": "nightfall", "brand_warn": "ignite", "brand_hit": "blast", "boss_slain": "level",
	"loot_stolen": "loot", "loot_back": "combo", "loot_escaped": "escape", "roots_shift": "place", "hunger_swell": "ignite", "offshoots": "devour", "surrender": "combo", "cloud_warn": "ignite", "cloud_hit": "devour", "enthrall": "nightfall", "spores_spread": "place", "spores_burned": "ignite",
	"bulkheads_closed": "quench", "bulkheads_opened": "click", "quarantine_changed": "click", "rune_escaped": "escape",
	"wave_started": "escape", "wave_cleared": "combo", "sprout_rooted": "level", "lightning": "ability", "rebirth": "level",
}

const TOOLS := ["organ.stomach", "organ.incubator", "organ.nerve_node", "organ.sensor", "organ.regen_tissue", "organ.mana_crystal", "organ.ore_drill", "organ.rune_forge", "organ.hunter_nest", "organ.bone_cradle", "organ.bone_turret", "organ.guard_post", "organ.sacrifice_altar", "organ.parasite_heart", "organ.fungal_womb", "organ.gene_chamber", "organ.soul_well", "organ.spore_harvester", "organ.alchemy_furnace", "organ.thorn_wall", "organ.symbiont", "organ.void_engine", "organ.fusion_chamber"]
## Design 5.10: the dock groups machines in families; a family button opens its row above the dock.
const FAMILIES := [
	["economy", "Economy", "organ.stomach", ["organ.stomach", "organ.mana_crystal", "organ.ore_drill", "organ.rune_forge", "organ.soul_well", "organ.spore_harvester", "organ.parasite_heart", "organ.symbiont"]],
	["creatures", "Summoning", "organ.incubator", ["organ.incubator", "organ.hunter_nest", "organ.bone_cradle", "organ.fungal_womb", "organ.gene_chamber", "organ.alchemy_furnace", "organ.sacrifice_altar", "organ.fusion_chamber", "organ.void_engine"]],
	["defense", "Defence and care", "organ.bone_turret", ["organ.nerve_node", "organ.sensor", "organ.bone_turret", "organ.thorn_wall", "organ.guard_post", "organ.regen_tissue"]],
]
var flyouts := {}          # family -> PanelContainer above the dock
var family_buttons := {}   # family -> Button in the dock
var open_family := ""
var family_of := {}        # machine id -> family
## Hotkeys of the dock (Design 5.4: more machines than number keys; the rest have none).
const TOOL_KEYS := {"organ.stomach": "1", "organ.incubator": "2", "organ.nerve_node": "3", "organ.sensor": "4", "organ.regen_tissue": "5",
	"organ.mana_crystal": "6", "organ.ore_drill": "7", "organ.rune_forge": "8", "organ.bone_turret": "9"}
const AutoPlayer = preload("res://scripts/ag/tools/auto_player.gd")
const Story = preload("res://scripts/ag/data/story.gd")
const Kit = preload("res://scripts/ag/ui/hud_kit.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")
const WaveDebrief = preload("res://scripts/ag/ui/wave_debrief.gd")
const FirstSteps = preload("res://scripts/ag/ui/first_steps.gd")
const TaskPanel = preload("res://scripts/ag/ui/task_panel.gd")
const Keys = preload("res://scripts/ag/ui/keys.gd")
const AlertOverlay = preload("res://scripts/ag/ui/alert_overlay.gd")
const Minimap = preload("res://scripts/ag/ui/minimap.gd")
const CMD_ICONS := {"command.focus": "ui.focus", "command.protect": "ui.protect", "command.seal": "ui.seal", "command.regen": "ui.regen"}
const Narrative = preload("res://scripts/ag/story/narrative_rules.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const ArchiveText = preload("res://scripts/ag/ui/archive_text.gd")

## Run mode (scenes/ag/run.tscn): waves, rewards and the end screen; debug keys are off.
@export var run_mode := false
const STATE_NAMES := {
	"normal": "Working", "disabled": "Cut off from the Core", "recovering": "Waking up",
	"damaged": "Damaged", "critical": "Critical", "asleep": "Dormant: not enough mana",
	"dormant": "Put to sleep",
}
const PRIORITY_NAMES := ["Low priority", "Normal priority", "High priority"]
const BREEDABLE := ["species.bone_crawler", "species.blood_tick", "species.devourer", "species.nerve_stalker", "species.lymphatic",
	"species.skull", "species.reaper", "species.thrall", "species.puffcap", "species.lantern", "species.salamander", "species.crystal_guard", "species.echo_kin"]
const INVADERS := ["enemy.pilgrim", "enemy.knight", "enemy.burner"]
const UNIT_STATES := {
	"idle": "Waiting", "engage": "Fighting", "protect": "Guarding a structure", "return": "Returning to its post",
	"retreat": "Retreating to heal", "recover": "Healing", "heal": "Mending an ally",
}

var sp: SproutRoot
var view: View
var tool := ""
var _drill_hint_refresh := 0.0
var info: Label
var tip: Label
var buttons := {}
var seed_value := 1
var painting := false
var shot_path := ""
var hover_at := Vector2(-1, -1)
var shot_tool := ""
var shot_network := false
var shot_howto := false   # --howto: screenshot of the "How to play" window
var shot_hall := ""   # --tool=<organ id>: screenshot with a structure in hand
var clean := false
var bar: ResourceBar
var breed_panel: PanelContainer
var breed_box: VBoxContainer
var summon_eta: Label
var summon_progress: ProgressBar
var summon_row: HBoxContainer
var summon_refund_line: Label
var summon_index := 0
var shown_queue := []
var breed_scroll: ScrollContainer
var roster_pin := -1
var drill_details: Label
var invader_i := 0
var gene_panel: PanelContainer
var gene_box: VBoxContainer
var gene_line := ""
var offer_box: VBoxContainer
var offer_sig := ""
var cmd_buttons := {}
var mind_box: VBoxContainer
var mind_sig := ""
var log_panel: PanelContainer
var log_label: Label
var bag_panel: PanelContainer
var bag_box: VBoxContainer
var bag_sig := ""
var struct_sig := ""
var upgrade_shortfall: Label
var upgrade_cost := {}
var phase_label: Label
var phase_metric: Label
var phase_btn: Button
var dawn_trial_btn: Button
var dawn_trial_focus_btn: Button
var bell_strip: HBoxContainer
var bell_buttons: Array[Button] = []
var forecast_label: Label
var rule_chip: Button        # biome rule status under the top bar (click: jump to the next pump / patch)
var rule_jump := 0
var boss_bar: Control
var boss_warning: Button
var second_warning: Button
var boss_focus: Button
var _grasp_targets := []
var _grasp_index := 0
var boss_label: Label
var banner: Label
const RUN_NOTICE_TIME := 3.5
const RUN_NOTICE_Y := 170.0
var banner_t := 0.0
var modal: PanelContainer
const Chime = preload("res://scripts/ag/systems/second_chime.gd")
var chime_details := false
var chapel_intro := false
const DRILLS := {
	"chapel": ["Chapel duel", "species.zero", "species.bone_crawler"],
	"bastion": ["Bastion", "form.threshold_keeper", "form.rampart_golem"],
	"onslaught": ["Onslaught", "form.broken_vigil", "form.faultline_golem"],
}
# Training health budgets for a three-unit party without campaign upgrades.
const DUEL_HP := {"kassian": 144.0, "hunger": 144.0, "mother": 153.0}
const BOSS_DUELS := {
	"kassian": ["Brother Kassian", "boss.iron_executioner"],
	"hunger": ["First Hunger", "boss.first_hunger"],
	"mother": ["Mother of Plague", "boss.plague_mother"],
}
var drill_mode := ""
var practice := false
var paused_before_menu := false
var wolf_confirm := false
var modal_sig := ""
var modal_dim: ColorRect
var campaign = null
var save_campaign := true
var story_layer: Control
var story_box: VBoxContainer
var story_panel: PanelContainer
var story_sig := ""
var whisper_label: Label
var archive_panel: PanelContainer
var roster_panel: PanelContainer
var roster_box: VBoxContainer
var roster_sig := ""
var roster_card: VBoxContainer
var roster_card_scroll: ScrollContainer
var roster_card_sig := ""
var roster_tab := "overview"
var roster_tabs: Dictionary = {}
var roster_sections: Dictionary = {}
var roster_built_uid := -1
var roster_revision := 0
var roster_awaken_uid := -1
var roster_selected := -1
var roster_gear_index := -1
var roster_gear_id := ""
var archive_label: Label
var autoplay := 0
var until_boss := -1
var until_scene := ""
var seed_given := false
var idle_play := false
var open_def := ""
var until_reward := -1
var biome_arg := ""
var drag_from := Vector2(-1, -1)   # Design 6.1: left-button drag of the map
var dragging := false
var creature_press := Vector2.INF
var creature_gesture := 0
var order_preview_key := []
var order_bar: PanelContainer
var order_title: Label
var order_hint: Label
var order_icon: TextureRect
var order_members := []
var order_hall := -1
var order_until := 0.0
var echo_arg := 0   # --echo=N: an Echoes of Genesis sprout at depth N (screenshots, bots)
var pause_panel: Control
var dock: PanelContainer
var zero_btn: Button
var phase_pill: PanelContainer
var count_label: Button
var roster_count: Label
var roster_keycap: Label
var network_button: Button
var network_actions: PanelContainer
var remove_channel_button: Button
var lay_channel_button: Button
var hud_actions: Panel
var relic_row: HBoxContainer   # Design 4.4: relics and the omen in the top strip
var relic_seen := -1
var mind_more := 0
var first_steps
var task_panel   # Design 6.7: tasks of the day + advisor
var howto: Control   # Design 6.7: "How to play" window
var minimap
var speed_btn: Button
var alert
var autosave_t := 0.0
var music_track := ""
var settings_open: Control = null
var cam: Camera2D
var shot_zoom := 2.0
var ambience_on := false
var shot_frames := 0   # --frames=N: after the shot, N more frames (20 fps, sim at 10 Hz) as <shot>_NNN.png for GIF previews
var panning := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			seed_value = int(a.substr(7))
			seed_given = true
		elif a.begins_with("--frames="):
			shot_frames = int(a.substr(9))
		elif a.begins_with("--shot="):
			shot_path = a.substr(7)
		elif a == "--clean":
			clean = true
		elif a.begins_with("--autoplay="):
			autoplay = int(a.substr(11))
		elif a.begins_with("--until_boss="):
			until_boss = int(a.substr(13))
			autoplay = 30000
		elif a.begins_with("--until_scene="):
			until_scene = a.substr(14)
			autoplay = 30000
		elif a.begins_with("--open="):
			open_def = a.substr(7)
		elif a.begins_with("--until_reward="):
			until_reward = int(a.substr(15))
			autoplay = 30000
		elif a.begins_with("--biome="):
			biome_arg = a.substr(8)
		elif a.begins_with("--echo="):
			echo_arg = int(a.substr(7))
		elif a == "--idle":
			idle_play = true
		elif a == "--run":
			run_mode = true
		elif a.begins_with("--zoom="):
			shot_zoom = float(a.substr(7))
		elif a.begins_with("--look_hall="):   # screenshot: centre on the first hall of this kind
			shot_hall = a.substr(12)
		elif a == "--howto":
			shot_howto = true
		elif a == "--network":   # screenshot: the network view
			shot_network = true
		elif a.begins_with("--tool="):
			shot_tool = a.substr(7)
		elif a.begins_with("--hover="):
			var xy := a.substr(8).split(",")
			hover_at = Vector2(float(xy[0]), float(xy[1]))
	RenderingServer.set_default_clear_color(Color("0e1120"))
	sp = SproutRoot.new()
	add_child(sp)
	view = View.new()
	view.sp = sp
	add_child(view)
	cam = Camera2D.new()
	cam.zoom = Vector2(2, 2)
	add_child(cam)
	cam.make_current()
	if run_mode:
		if Saves.next_run in DRILLS or Saves.next_run in BOSS_DUELS:
			drill_mode = Saves.next_run
			practice = true
			save_campaign = false
			seed_value = 41839
			campaign = Campaign.new()
			campaign.flags["prologue"] = true
		elif Saves.next_run == "feud":
			save_campaign = false
			seed_value = 41839
			campaign = Campaign.new()
			campaign.flags["prologue"] = true
			campaign.last_fallen = Chime.clean({"species": "species.bone_crawler", "name": "Flint", "hunter": "enemy.knight", "rank": 2, "kills": 4, "xp": 12})
			chime_details = true
		elif autoplay > 0 or shot_path != "":
			campaign = Campaign.new()
			if OS.get_cmdline_user_args().has("--unlock"):   # screenshots: every biome rooted, every creature open
				campaign.rooted = Defs.BIOMES.keys()
				campaign.sprouts = 5
				campaign.sprouts_rooted = 5
			if OS.get_cmdline_user_args().has("--gated"):   # screenshots: a brand-new campaign
				campaign.flags["gated"] = true
			save_campaign = false
			Achievements.disabled = true   # screenshots and autoplay never unlock anything
		else:
			campaign = Saves.load_campaign()
		sp.campaign = campaign
		sp.story.campaign_changed.connect(_on_campaign_changed)
		if not seed_given and save_campaign:
			randomize()
			seed_value = randi() % 1000000
	_build_hud()
	var resumed := false
	if run_mode and save_campaign and Saves.next_run == "continue":
		var loaded = Saves.load_sprout()
		if loaded != null:
			if not loaded.expedition.is_empty() and loaded.expedition.has("profile"):
				campaign = Campaign.from_dict(loaded.expedition["profile"])
			sp.resume(loaded, campaign)
			sp.night_scale = float(Defs.WAVES["night_scale"])
			_after_start()
			if not loaded.expedition.is_empty() and str(loaded.expedition.get("run_id", "")).is_empty():
				# Upgrade older in-progress saves before the next checkpoint rollover.
				loaded.expedition["run_id"] = Crypto.new().generate_random_bytes(16).hex_encode()
				_autosave()
			resumed = true
	var chapel := practice
	var expedition_start := Saves.next_run == "expedition"
	Saves.next_run = ""
	if not resumed:
		if expedition_start and run_mode:
			campaign = Campaign.from_dict(campaign.to_dict())
			campaign.flags.erase("gated")
			var expedition := Expedition.new_state(seed_value)
			expedition["run_id"] = Crypto.new().generate_random_bytes(16).hex_encode()
			expedition["pack"] = ExpeditionLegacy.valid_pack(Saves.next_expedition_pack, Saves.expedition_inheritances())
			Saves.next_expedition_pack = "standard"
			sp.start_run(seed_value, Expedition.ROUTE[0], campaign, 0, expedition)
			sp.night_scale = float(Defs.WAVES["night_scale"])
			_after_start()
			_autosave()
		else:
			_new_map(seed_value)
			if chapel:
				_open_chapel()
	if shot_path != "" and run_mode:
		await _autoplay_shot()
		return
	if shot_path != "":
		_demo_layout()
		if clean:
			_clean_scene()
		cam.zoom = Vector2(shot_zoom, shot_zoom)
		cam.position = view.cell_center(sp.organs.cells_of(sp.organs.heart_uid())[0]) + Vector2(24, 8)
		_clamp_cam()
		if hover_at.x >= 0.0:
			var m := InputEventMouseMotion.new()
			m.position = hover_at
			m.global_position = hover_at
			get_viewport().push_input(m)
			Input.warp_mouse(hover_at)
		await get_tree().create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_path)
		print("SHOT ", shot_path)
		get_tree().quit()


## Isolated playable encounter. The ordinary campaign keeps its starting army and draft.
func _open_chapel() -> void:
	sp.story.skip()
	sp.invasions.choose(-1)
	var core: int = sp.organs.heart_uid()
	for rune in ["rune.fire", "rune.lightning"]:
		sp.runes.socket(sp.runes.add_rune(rune), core)
	var gate := int(sp.state.grid.organ_at(Vector2i(19, 14)))
	if gate >= 0:
		for rune in ["rune.ice", "rune.ward"]:
			sp.runes.socket(sp.runes.add_rune(rune), gate)
	var ren: int = sp.creatures.spawn_creature("species.zero", Vector2i(28, 13))
	var golem: int = sp.creatures.spawn_creature("species.bone_crawler", Vector2i(29, 15))
	sp.creatures.spawn_creature("species.blood_tick", Vector2i(28, 17))
	sp.state.next_wave.queue = [{"enemy": "enemy.knight", "cell": [32, 14]}, {"enemy": "enemy.sapper", "cell": [32, 16]}]
	if drill_mode in BOSS_DUELS:
		var foe: String = BOSS_DUELS[drill_mode][1]
		sp.state.next_wave.boss = foe
		sp.state.next_wave.queue = [{"enemy": foe, "cell": [33, 15]}]
		sp.state.units[ren].evolution = "form.broken_vigil"
		sp.state.units[golem].evolution = "form.rampart_golem"
	elif drill_mode != "chapel":
		# Preset forms only in training. Campaign XP and unlocks are untouched.
		sp.state.units[ren].evolution = DRILLS[drill_mode][1]
		sp.state.units[golem].evolution = DRILLS[drill_mode][2]
		sp.state.next_wave.queue = [
			{"enemy": "enemy.pilgrim", "cell": [32, 14]}, {"enemy": "enemy.raider", "cell": [32, 16]},
			{"enemy": "enemy.burner", "cell": [34, 14]}, {"enemy": "enemy.zealot", "cell": [34, 16]}]
	sp.invasions.start_wave()
	var count: int = sp.state.spawn_queue.size()
	for i in count:
		sp.invasions.tick(0.01 if i == 0 else float(sp.invasions.w("spawn_gap")) + 0.01)
	if drill_mode in BOSS_DUELS:
		for uid in sp.bosses.bosses():
			var opponent: Dictionary = sp.state.units[uid]
			opponent.max_hp = DUEL_HP[drill_mode]
			opponent.hp = opponent.max_hp
	sp.state.paused = true
	chapel_intro = true
	cam.zoom = Vector2(4, 4)
	cam.position = view.cell_center(Vector2i(26, 14))
	_clamp_cam()
	cam.force_update_scroll()
	var title := Loc.t(BOSS_DUELS.get(drill_mode, DRILLS.get(drill_mode))[0])
	_show_banner.call_deferred(Loc.t("%s · [%s] start · Esc to switch duels") % [title, Keys.label(Keys.key_of("pause"))])


func _new_map(sd: int) -> void:
	seed_value = sd
	if run_mode:
		var biome := biome_arg if biome_arg != "" else (Saves.next_biome if Saves.next_biome != "" else "biome.catacombs")
		var echo := echo_arg if echo_arg > 0 else Saves.next_echo
		Saves.next_echo = 0
		sp.start_run(sd, biome, campaign, echo)
		if OS.get_cmdline_user_args().has("--ore-tradeoff") and biome == "biome.roots":
			sp.state.mods["ore_tradeoff_trial"] = true
		sp.night_scale = float(Defs.WAVES["night_scale"])   # Design 6.2: long, calm nights in the playable run
		if echo > 0:
			call_deferred("_show_banner", Loc.t("Echo of Genesis · depth %d") % echo)
		if str(sp.state.omen) != "":   # Design 4.4: say what lies over this sprout
			var od: Dictionary = Defs.OMENS[str(sp.state.omen)]
			call_deferred("_show_banner", Loc.t("Omen: %s.") % Loc.t(str(od["name"])) + " " + Loc.t(str(od["desc"])))
		_show_banner(Loc.t(str(Story.STAGES[Narrative.menu_stage(campaign)]["title"])))
	else:
		sp.start(sd)
	_after_start()


func _after_start() -> void:
	order_members.clear()
	_clear_creature_selection()
	if cam != null and sp.organs.heart_uid() >= 0:
		cam.position = view.cell_center(sp.organs.cells_of(sp.organs.heart_uid())[0])
		_clamp_cam()
	bar.economy = sp.economy
	sp.state.fx.connect(_on_fx)
	modal_sig = ""
	if first_steps != null:
		first_steps.campaign = sp.campaign if run_mode else null
	# sandbox: a handful of runes to play with (a run starts with a choice instead)
	if not run_mode:
		for r in ["rune.fire", "rune.lightning", "rune.ice", "rune.ward", "rune.ward", "rune.rebirth"]:
			sp.runes.add_rune(r)
	mind_sig = "-"
	offer_sig = "-"


func _on_fx(kind: String, target, amount: float) -> void:
	if FX_SOUND.has(kind):
		Sfx.play(FX_SOUND[kind])
	view.add_fx(kind, target, amount)
	if kind in ["wave_cleared", "sprout_rooted", "fusion", "branch_taken", "creature_born", "organ_upgraded"]:
		_check_achievements()
	match kind:
		"chime_return", "chime_won":
			Sfx.play("deep_bell", 0.0)
		"boss_slain":
			boss_beat()
		"boss_arrives":
			var bd0: Dictionary = Defs.BOSSES.get(str(sp.state.units.get(int(target), {}).get("def", "")), Defs.BOSSES["boss.iron_executioner"])
			_show_banner(Loc.t("%s descends") % Loc.t(str(bd0["name"])))
		"boss_phase":
			var bd1: Dictionary = Defs.BOSSES.get(str(sp.state.units.get(int(target), {}).get("def", "")), Defs.BOSSES["boss.iron_executioner"])
			var ph: Dictionary = bd1["phases"][int(amount) - 1]
			_show_banner(Loc.t(str(ph["title"])))
		"loot_stolen":
			_show_banner(Loc.t("A Seeker grabbed %d essence and is fleeing toward an entrance.") % int(amount))
		"roots_shift":
			_show_banner(Loc.t("The roots moved: passages changed."))
		"surrender":
			_show_banner(Loc.t("Brann surrenders!"))
		"sabotage":
			_show_banner(Loc.t("A sapper cut a rune channel. Machines beyond it are dormant."))
		"task_done":
			for tk in sp.state.tasks:
				if bool(tk["done"]) and int(tk["day"]) == int(amount) and not bool(tk.get("shown", false)):
					tk["shown"] = true
					_show_banner(Loc.t("Task done: %s") % Loc.t(str(sp.tasks.def_of(tk)["name"])) + " · " + task_panel.reward_text(sp.tasks.def_of(tk).get("reward", {})))
			task_panel.flash()
		"loot":
			if sp.state.items.size() == 1 and int(sp.state.stats.get("items_found", 0)) == 1:
				_show_banner(Loc.t("Loot! Open the creatures [U] and give it to someone."))
		"rally":
			_show_banner(Loc.t("The last day: every garrison leaves its hall and gathers round the Core against the boss."))
		"branch_ready":
			_show_banner(Loc.t("A line of your creatures has earned an evolution branch: choose it on the right."))
		"void_pull":
			_show_banner(Loc.t("The Void Engine pulled a creature out of the void. Elite knights answer it in this wave."))
		"fusion":
			_show_banner(Loc.t("A hybrid is born in the Fusion Chamber."))
		"enthrall":
			_show_banner(Loc.t("%d of your creatures are enthralled!") % int(amount))
		"wave_started":
			if not sp.invasions.is_boss_wave(int(amount)):
				_show_banner(Loc.t("Day %d") % int(amount))


const MARK_TEXT := {"pack": "Hunts as a pack: +15% damage", "shield": "Behind a defender's shield: -15% damage taken",
	"sapped": "Sapped by a parasite: takes +20% damage", "hybrid": "Hybrid", "branch": "Evolved line", "void": "Pulled from the void",
	"elite": "Elite"}


## A hall roster and a focused creature card. Selecting a creature never equips it implicitly.
func _refresh_roster() -> void:
	var ids: Array = sp.creatures.team_units("abyss")
	ids.sort_custom(func(a, b):
		var ha := int(sp.state.units[a].get("hall", -1))
		var hb := int(sp.state.units[b].get("hall", -1))
		return ha > hb if ha != hb else a < b)
	if not ids.has(roster_selected):
		roster_gear_index = -1
		roster_gear_id = ""
		roster_selected = int(ids[0]) if not ids.is_empty() else -1
	if not ids.has(roster_pin):
		roster_pin = -1
	var sig := str([roster_selected, roster_pin])
	for uid in ids:
		var u: Dictionary = sp.state.units[uid]
		sig += "|%d:%d:%d:%d" % [uid, int(u.get("hall", -1)), int(u.get("level", 1)), ceili(float(u.get("hp", 0.0)))]
		sig += ":" + str(u.max_hp) + ":" + str(sp.creatures.evolution_xp(u)) + ":" + str(u.get("evolution", ""))
	if sig != roster_sig:
		roster_sig = sig
		_clear_roster_box(roster_box)
		var last_hall := -999
		for uid in ids:
			var u: Dictionary = sp.state.units[uid]
			var ri := -2 if str(u["def"]) == "species.zero" else int(u.get("hall", -1))
			if ri != last_hall:
				last_hall = ri
				var title := Loc.t("Hero") if ri == -2 else (Loc.t("Reserve") if ri < 0 else _hall_title(ri))
				roster_box.add_child(_roster_label(title, 12, UI.GOLD))
			roster_box.add_child(_roster_row(uid))
	_refresh_creature_card()


static func _clear_roster_box(box: Control) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


func _roster_label(text: String, font_size: int, col: Color) -> Label:
	var label := UI.label(text, font_size, col)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _roster_portrait(id: String, edge: int) -> TextureRect:
	var portrait := TextureRect.new()
	portrait.texture = Kit.face(id)
	portrait.custom_minimum_size = Vector2(edge, edge)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return portrait


func _meter(value: float, maximum: float, color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.step = 0.001
	bar.max_value = maxf(1, maximum)
	bar.value = value
	bar.custom_minimum_size.y = 6
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", Kit.flat(Color("090e17"), Kit.STEEL, 0, 0))
	bar.add_theme_stylebox_override("fill", Kit.flat(color, color, 0, 0))
	return bar


func _roster_row(uid: int) -> Control:
	var u: Dictionary = sp.state.units[uid]
	var panel := Kit.small_button("", 0, 62)
	panel.focus_mode = Control.FOCUS_NONE
	panel.toggle_mode = true
	panel.set_pressed_no_signal(uid == roster_selected)
	if uid == roster_selected:
		panel.add_theme_stylebox_override("pressed", Kit.box(Color("37291d"), Kit.BRASS, 4, 5, 2))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.position = Vector2(6, 3)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_KEEP_SIZE)
	row.offset_left = 6
	row.offset_right = -6
	row.offset_top = 3
	row.offset_bottom = -3
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	row.add_child(_roster_portrait("chime.shadow" if u.has("wolf_rank") else Kit.ObsidianArt.form_art(u), 46))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(words)
	var display_name := Loc.t(str(Reg.get_def(str(u["def"]))["name"]))
	if u.has("chime_name"):
		display_name = Loc.t(u.chime_name) + " · " + (Loc.t("Shadow wolf") if u.has("wolf_rank") else display_name)
	var name_label := UI.label(display_name, 14, Kit.PAPER)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(name_label)
	var spec: Dictionary = sp.creatures.evolution_options(u)
	if not spec.is_empty() and str(u.get("evolution", "")).is_empty() and sp.creatures.evolution_xp(u) >= int(spec["xp"]):
		var ready := UI.label("✦", 14, Kit.HUD_AMBER)
		ready.tooltip_text = Loc.t("Evolution ready")
		ready.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(ready)
	var health := UI.label(Loc.t("Lv. %d · %d / %d HP") % [int(u.get("level", 1)), ceili(float(u["hp"])), ceili(float(u["max_hp"]))], 11, UI.MUTED)
	health.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(health)
	words.add_child(_meter(u.hp, u.max_hp, Kit.VERDIGRIS if u.hp > u.max_hp * 0.3 else Color("fc8268")))
	if uid == roster_pin:
		row.add_child(UI.label("◆", 15, Kit.BRASS))
	panel.pressed.connect(func():
		if roster_selected != uid:
			roster_gear_index = -1
			roster_gear_id = ""
		roster_selected = uid
		roster_card_scroll.scroll_vertical = 0
		roster_sig = "")
	return panel


func _apply_roster_tab() -> void:
	for id in roster_tabs:
		var b: Button = roster_tabs[id]
		b.set_pressed_no_signal(id == roster_tab)
		b.disabled = roster_sections.is_empty()
		if roster_sections.has(id):
			(roster_sections[id] as Control).visible = id == roster_tab


func _select_roster_tab(id: String) -> void:
	if not roster_tabs.has(id):
		return
	var changed := roster_tab != id
	roster_tab = id
	_apply_roster_tab()
	if changed:
		roster_revision += 1
		roster_card_scroll.scroll_vertical = 0


func _restore_roster_scroll(offset: int, revision: int) -> void:
	if roster_revision == revision and is_instance_valid(roster_card_scroll):
		roster_card_scroll.scroll_vertical = offset


func _stats(u: Dictionary) -> Array:
	return [float(u.max_hp), float(u.atk) * float(u.get("rune_atk", 1.0)),
		float(u.armor) + float(u.get("rune_armor", 0.0)), float(u.speed) * float(u.get("rune_speed", 1.0))]


func _roster_stat(label: String, value: String, tint: Color, delta: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", Kit.hud_frame(8))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	panel.add_child(col)
	col.add_child(_roster_label(Loc.t(label), 12, UI.MUTED))
	col.add_child(_roster_label(value, 17, tint))
	if delta != "":
		var diff := _roster_label(delta, 14, Kit.VERDIGRIS if delta.begins_with("+") else (UI.MUTED if delta == "=" else Color("ff937c")))
		diff.name = "Difference"
		col.add_child(diff)
	return panel


func _play_roster_awaken(portrait: TextureRect) -> void:
	var flare := TextureRect.new()
	flare.name = "RosterAwaken"
	flare.position = Vector2(-14, -14)
	flare.size = Vector2(96, 96)
	flare.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	flare.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	flare.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cel := AtlasTexture.new()
	cel.atlas = preload("res://art/ag/obsidian/fx.roster_awaken.png")
	cel.region = Rect2(0, 0, 32, 32)
	flare.texture = cel
	portrait.add_child(flare)
	var motion := flare.create_tween()
	for frame in range(1, 8):
		motion.tween_interval(0.055 if frame < 5 else 0.075)
		motion.tween_callback(func(): cel.region = Rect2(frame * 32, 0, 32, 32))
	motion.tween_interval(0.08)
	motion.tween_callback(flare.queue_free)


func _refresh_creature_card() -> void:
	var u: Dictionary = sp.state.units.get(roster_selected, {})
	var uid := roster_selected
	var sig := "empty"
	if not u.is_empty():
		var line := str(u["def"])
		sig = str([uid, ceili(float(u["hp"])), u["max_hp"], u["atk"], u["armor"], u["speed"],
			u.get("hall"), u.get("hall_manual"), u.get("level"), u.get("xp"), sp.creatures.evolution_xp(u), u.get("evolution"), u.get("items"), u.get("recipes"), u.get("quirks"),
			u.get("rune_atk"), u.get("rune_armor"), u.get("rune_speed"), u.get("runes"),
			int(ceilf(float(u.get("skill_cd", 0.0)))), sp.state.items,
			sp.state.line_kills.get(line, 0), sp.state.branches.get(line, "")])
	var other: Dictionary = sp.state.units.get(roster_pin, {})
	sig += str([roster_pin, _stats(other) if not other.is_empty() else []])
	if sig == roster_card_sig:
		return
	roster_card_sig = sig
	var keep_offset := roster_card_scroll.scroll_vertical if roster_built_uid == uid else 0
	roster_built_uid = uid
	roster_revision += 1
	roster_sections.clear()
	_clear_roster_box(roster_card)
	if u.is_empty():
		roster_card.add_child(Kit.header(Loc.t("No creatures yet")))
		roster_card.add_child(_roster_label(Loc.t("Summon a creature at the Gate. Its stats and gear will appear here."), 15, UI.MUTED))
		_apply_roster_tab()
		return
	var line := str(u["def"])
	var defn := Reg.get_def(line)
	var hero := line == "species.zero"
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	roster_card.add_child(top)
	var portrait_frame := Kit.ornate_panel(8)
	top.add_child(portrait_frame)
	var portrait := _roster_portrait("chime.shadow" if u.has("wolf_rank") else Kit.ObsidianArt.form_art(u), 68)
	portrait_frame.add_child(portrait)
	if roster_awaken_uid == uid:
		roster_awaken_uid = -1
		_play_roster_awaken(portrait)
	var headline := VBoxContainer.new()
	headline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(headline)
	var active_form: Dictionary = sp.creatures.evolution_of(u)
	headline.add_child(Kit.header(Loc.t(u.chime_name) if u.has("chime_name") else Loc.t(str(defn["name"])), 22))
	if u.has("wolf_rank"):
		headline.add_child(_roster_label(Loc.t("Shadow wolf · %d shield each wave") % Chime.ward(u.wolf_rank), 13, Kit.VERDIGRIS))
	elif u.has("chime_name"):
		var talent := Loc.t(Chime.POWERS[u.chime_power]) if u.has("chime_power") else Loc.t("Survive the shadow wave.")
		headline.add_child(_roster_label(Loc.t(str(defn.name)) + " · " + talent, 13, Kit.BRASS))
	if not active_form.is_empty():
		headline.add_child(_roster_label(Loc.t(str(active_form["name"])), 13, Color(str(active_form["color"]))))
	var hall := int(u.get("hall", -1))
	var station := Loc.t("Active ability [%s]") % Keys.label(Keys.key_of("storm")) if hero else (_hall_title(hall) if hall >= 0 else Loc.t("Reserve"))
	if hall >= 0 and bool(u.get("hall_manual", false)):
		station = Loc.t("%s · manually assigned") % station
	var facts := HFlowContainer.new()
	facts.add_theme_constant_override("h_separation", 8)
	facts.add_theme_constant_override("v_separation", 2)
	headline.add_child(facts)
	var role := str(defn.get("role", ""))
	var role_names := {"hunter": "Hunter", "defender": "Defender", "parasite": "Parasite",
		"support": "Support", "ambusher": "Ambusher"}
	if role_names.has(role):
		var badge := PanelContainer.new()
		badge.add_theme_stylebox_override("panel", Kit.box(Color("#241e21"), Color("#836849"), 3, 5))
		badge.mouse_filter = Control.MOUSE_FILTER_STOP
		badge.tooltip_text = _role_text(role)
		badge.name = "RosterRole"
		var badge_label := UI.label(Loc.t(role_names[role]), 12, Kit.GOLD)
		badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(badge_label)
		facts.add_child(badge)
	var roster_station := UI.label(station, 12, Kit.CYAN)
	roster_station.name = "RosterStation"
	facts.add_child(roster_station)
	var locate := Kit.small_button(Loc.t("Find on map"), 0, 25)
	locate.pressed.connect(func():
		if sp.state.units.has(uid):
			cam.position = view.unit_screen_pos(sp.state.units[uid])
			_clamp_cam()
			roster_panel.hide())
	var location_actions := HBoxContainer.new()
	location_actions.add_theme_constant_override("separation", 7)
	headline.add_child(location_actions)
	location_actions.add_child(locate)
	if not hero:
		var assign_post := Kit.small_button(Loc.t("Assign a post"), 0, 25)
		assign_post.name = "AssignPost"
		assign_post.pressed.connect(func():
			if not sp.state.units.has(uid):
				return
			cam.position = view.unit_screen_pos(sp.state.units[uid])
			_clamp_cam()
			roster_panel.hide()
			_clear_creature_selection()
			_select_creature_on_map(uid, Vector2.INF)
		)
		location_actions.add_child(assign_post)
	var pin := Kit.small_button(Loc.t("Unpin" if roster_pin == uid else "Compare"), 0, 25)
	pin.focus_mode = Control.FOCUS_ALL
	pin.name = "CompareUnit"
	pin.pressed.connect(func():
		roster_pin = -1 if roster_pin == uid else uid
		roster_sig = ""
		_select_roster_tab("overview")
		_refresh_roster.call_deferred())
	location_actions.add_child(pin)
	for id in ["overview", "gear", "evolution"]:
		var section := VBoxContainer.new()
		section.name = "RosterSection_" + id
		section.add_theme_constant_override("separation", 9)
		section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		roster_sections[id] = section
		roster_card.add_child(section)
	var overview: VBoxContainer = roster_sections["overview"]
	var metrics := GridContainer.new()
	metrics.columns = 4
	metrics.add_theme_constant_override("h_separation", 7)
	overview.add_child(metrics)
	var values := _stats(u)
	var compare := not other.is_empty() and roster_pin != uid
	var base := _stats(other) if compare else []
	if roster_pin == uid:
		overview.add_child(_roster_label(Loc.t("Pinned · choose another fighter on the left."), 14, Kit.BRASS))
	elif compare:
		var reference := Loc.t(str(other.get("chime_name", Reg.get_def(str(other.def)).name)))
		overview.add_child(_roster_label(Loc.t("Compared with %s · health uses maximum HP") % reference, 14, Kit.BRASS))
	var digits := [0, 1, 1, 2]
	var titles := ["Roster health", "Roster attack", "Roster armour", "Roster speed"]
	for i in 4:
		var value := "%.*f" % [digits[i], values[i]]
		if i == 0:
			value = "%d / %d" % [ceili(float(u.hp)), ceili(float(u.max_hp))]
		var delta := ""
		if compare:
			var diff := float(ceili(values[i]) - ceili(base[i])) if i == 0 else snappedf(float(values[i]) - float(base[i]), pow(0.1, digits[i]))
			delta = "=" if is_zero_approx(diff) else "%+.*f" % [digits[i], diff]
		metrics.add_child(_roster_stat(titles[i], value, [Kit.HUD_TEAL, Kit.HUD_AMBER, Kit.PAPER, Kit.PAPER][i], delta))
	var skill: Dictionary = sp.creatures.skill_of(u)
	if hero and skill.is_empty():
		skill = Defs.ZERO["species.zero"]["storm"]
	if not skill.is_empty():
		var skill_panel := PanelContainer.new()
		skill_panel.add_theme_stylebox_override("panel", Kit.hud_frame(10))
		overview.add_child(skill_panel)
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", 4)
		skill_panel.add_child(words)
		words.add_child(_roster_label(("[" + Keys.label(Keys.key_of("storm")) + "] " if hero else "") + Loc.t(str(skill["name"])), 15, Kit.HUD_AMBER))
		words.add_child(_roster_label(Loc.t(str(skill["desc"])), 13, Kit.PAPER))
		if not hero and skill.has("cd"):
			var cd: float = float(skill["cd"]) * sp.creatures.skill_cd_mult(u)
			words.add_child(_roster_label(Loc.t("Ability recharge: %.2f sec") % cd, 12, UI.MUTED))
		if str(skill.get("kind", "")) == "storm_arc":
			words.add_child(_roster_label(Loc.t("Start the chain with a Fire Rune or an Ember Ooze. A Swift Charm lets Living Arc fire more often."), 12, Kit.CYAN))
	if line == "species.devourer":
		overview.add_child(_roster_label(Loc.t("Trophies: +%d / %d maximum HP. Kills still heal after the cap.") % [
			roundi(sp.creatures.trophy_hp(u)), int(Defs.AI["gorge_cap"])], 12, Kit.CYAN))
	elif line == "species.lymphatic":
		overview.add_child(_roster_label(Loc.t(str(defn["desc"])), 12, Kit.CYAN))
	var effective: Dictionary = u.get("runes", {})
	if not effective.is_empty():
		var names := PackedStringArray()
		var sorted: Array = effective.keys()
		sorted.sort()
		for rune in sorted:
			names.append("%s %d" % [Loc.t(str(Defs.RUNES.get(rune, {}).get("name", rune))), int(effective[rune])])
		overview.add_child(_roster_label(Loc.t("Active runes from Gate or nearby aura: %s") % ", ".join(names), 12, Kit.CYAN))
	for recipe in u.get("recipes", []):
		var fusion: Dictionary = Defs.RECIPES.get(recipe, {})
		if not fusion.is_empty():
			overview.add_child(_roster_label("✦ " + Loc.t(str(fusion["name"])), 13, Color(str(fusion["glow"]))))
	if not (u.get("quirks", []) as Array).is_empty():
		overview.add_child(_roster_label(Loc.t("Traits: %s") % _quirk_text(u), 12, UI.MUTED))
	_build_roster_gear(uid, u, hero, roster_sections["gear"])
	var evolution: VBoxContainer = roster_sections["evolution"]
	_build_personal_evolution(uid, u, evolution)
	_build_roster_growth(u, hero, overview, evolution)
	_apply_roster_tab()
	_restore_roster_scroll.call_deferred(keep_offset, roster_revision)

func _build_roster_gear(uid: int, u: Dictionary, hero: bool, target: VBoxContainer) -> void:
	if hero:
		target.add_child(_roster_label(Loc.t("Ren grows through Minds and does not wear this gear."), 12, UI.MUTED))
		return
	var equipped: Array = u.get("items", [])
	var slots := int(Defs.LOOT["slots"])
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	target.add_child(row)
	for i in slots:
		if i >= equipped.size():
			var blank := Kit.small_button(Loc.t("Empty slot %d") % (i + 1), 112, 28)
			blank.disabled = true
			row.add_child(blank)
			continue
		var id := str(equipped[i])
		var item: Dictionary = Defs.ITEMS[id]
		var take_off := Kit.small_button(Loc.t("Unequip: %s") % Loc.t(str(item["name"])), 0, 28)
		take_off.add_theme_color_override("font_color", RARITY_COL[str(item["rarity"])])
		take_off.tooltip_text = Loc.t(str(item["desc"]))
		take_off.icon = Kit.gear_icon(id)
		take_off.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		take_off.pressed.connect(func(): sp.creatures.unequip(uid, i))
		row.add_child(take_off)
	if sp.state.items.is_empty():
		target.add_child(_roster_label(Loc.t("No spare gear. Defeated invaders can drop items."), 12, UI.MUTED))
		return
	if equipped.size() >= slots:
		target.add_child(_roster_label(Loc.t("Both slots are full. Unequip an item before giving another."), 12, UI.MUTED))
		return
	var bag := OptionButton.new()
	Kit.refine_hud_button(bag, false, 6)
	bag.get_popup().add_theme_stylebox_override("panel", Kit.hud_frame(8))
	bag.get_popup().add_theme_stylebox_override("hover", Kit.box(Kit.SLATE, Kit.VERDIGRIS, 4, 5))
	bag.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bag.add_item(Loc.t("Choose gear from loot…"))
	bag.set_item_disabled(0, true)
	for id in sp.state.items:
		var title := Loc.t(str(Defs.ITEMS[str(id)]["name"]))
		var icon := Kit.gear_icon(str(id))
		if icon != null:
			bag.add_icon_item(icon, title)
		else:
			bag.add_item(title)
	var pool: Array = sp.state.items.duplicate()
	var give := Kit.refine_hud_button(Kit.small_button(Loc.t("Equip"), 76, 28), true, 6)
	var controls := HBoxContainer.new()
	bag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(bag)
	controls.add_child(give)
	target.add_child(controls)
	var preview := PanelContainer.new()
	preview.name = "GearPreview"
	preview.add_theme_stylebox_override("panel", Kit.hud_frame(10))
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 4)
	preview.add_child(lines)
	target.add_child(preview)
	var selected_again: bool = roster_gear_index >= 0 and roster_gear_index < pool.size() and pool[roster_gear_index] == roster_gear_id
	if selected_again:
		bag.select(roster_gear_index + 1)
	give.disabled = not selected_again
	_show_gear_preview(uid, roster_gear_id if selected_again else "", preview, lines)
	bag.item_selected.connect(func(index: int):
		roster_gear_index = index - 1
		roster_gear_id = str(pool[index - 1]) if index > 0 else ""
		give.disabled = index <= 0
		_show_gear_preview(uid, roster_gear_id, preview, lines))
	give.pressed.connect(func():
		var index := bag.selected - 1
		if index >= 0 and index < sp.state.items.size() and index < pool.size() and pool[index] == sp.state.items[index]:
			if sp.state.units.has(uid) and (sp.state.units[uid].get("items", []) as Array).size() < slots:
				if sp.creatures.equip(index, uid):
					roster_gear_index = -1
					roster_gear_id = "")


func _show_gear_preview(uid: int, id: String, preview: Control, lines: VBoxContainer) -> void:
	_clear_roster_box(lines)
	var compare: Dictionary = sp.creatures.preview_equipment(uid, id)
	preview.visible = not compare.is_empty()
	if compare.is_empty():
		return
	var head := HBoxContainer.new()
	var icon := Kit.gear_icon(id)
	if icon != null:
		var swatch := TextureRect.new()
		swatch.name = "GearIcon"
		swatch.custom_minimum_size = Vector2(32, 32)
		swatch.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		head.add_theme_constant_override("separation", 9)
		swatch.texture = icon
		swatch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_child(swatch)
	var item: Dictionary = Defs.ITEMS[id]
	var item_name := _roster_label(Loc.t(str(item["name"])), 14, Kit.GOLD)
	item_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item_name.mouse_filter = Control.MOUSE_FILTER_STOP
	item_name.tooltip_text = Loc.t(str(item["desc"]))
	head.add_child(item_name)
	lines.add_child(head)
	var before: Dictionary = compare["before"]
	var after: Dictionary = compare["after"]
	var labels := {
		"hp": "Max health", "attack": "Roster attack", "armour": "Roster armour", "speed": "Roster speed",
		"recharge": "Ability cooldown (s)", "regen": "Self-healing (HP/s)", "thorns": "Thorns damage",
	}
	if not after.has("recharge") and Defs.ITEMS[id].has("skill_cd"):
		lines.add_child(_roster_label(Loc.t("This creature has no ability to recharge."), 12, UI.MUTED))
	var changes := HFlowContainer.new()
	changes.add_theme_constant_override("h_separation", 12)
	changes.add_theme_constant_override("v_separation", 2)
	for key in labels:
		if not after.has(key):
			continue
		var pattern := "%.2f" if key in ["speed", "recharge", "regen"] else ("%.0f" if key == "hp" else "%.1f")
		var from := str(ceili(float(before[key]))) if key == "hp" else pattern % float(before[key])
		var to := str(ceili(float(after[key]))) if key == "hp" else pattern % float(after[key])
		if from == to:
			continue
		var better := (float(after[key]) < float(before[key])) if key == "recharge" else (float(after[key]) > float(before[key]))
		var effect := VBoxContainer.new()
		effect.name = "Change_" + key
		effect.add_theme_constant_override("separation", 1)
		effect.add_child(UI.label(Loc.t(labels[key]), 12, Kit.PAPER))
		var delta: float = float(after[key]) - float(before[key])
		var amount := ("%+.2f" % delta) if key in ["speed", "recharge", "regen"] else (
			("%+d" % (int(to) - int(from))) if key == "hp" else ("%+.1f" % delta))
		var value := UI.label(amount, 16, Kit.CYAN if better else Kit.HUD_AMBER)
		value.name = "GearDelta"
		value.mouse_filter = Control.MOUSE_FILTER_STOP
		value.tooltip_text = "%s: %s → %s" % [Loc.t(labels[key]), from, to]
		effect.add_child(value)
		changes.add_child(effect)
	if changes.get_child_count() > 0:
		lines.add_child(changes)
	else:
		changes.free()


func _build_personal_evolution(uid: int, u: Dictionary, target: VBoxContainer) -> void:
	var spec: Dictionary = sp.creatures.evolution_options(u)
	if spec.is_empty():
		return
	var frame := PanelContainer.new()
	frame.name = "PersonalEvolution"
	frame.add_theme_stylebox_override("panel", Kit.hud_frame(10))
	target.add_child(frame)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	frame.add_child(col)
	col.add_child(_roster_label(Loc.t("Personal evolution"), 14, Kit.HUD_AMBER))
	var current: Dictionary = sp.creatures.evolution_of(u)
	if not current.is_empty():
		col.add_child(_roster_label(Loc.t("Chosen form: %s") % Loc.t(str(current["name"])), 13, Color(str(current["color"]))))
		return
	var xp: int = sp.creatures.evolution_xp(u)
	var needed := int(spec["xp"])
	col.add_child(_roster_label(Loc.t("Combat XP: %d / %d · One form per run" if str(u["def"]) == "species.zero" else "Earned XP: %d / %d · One form per run") % [mini(xp, needed), needed], 12, Kit.PAPER))
	var meter := _meter(xp, needed, Kit.BRASS)
	meter.name = "EvolutionProgress"
	col.add_child(meter)
	for id in spec["forms"]:
		var option: Dictionary = spec["forms"][id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		col.add_child(row)
		row.add_child(_roster_portrait(str(id), 48))
		var details := VBoxContainer.new()
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(details)
		var cooldown := float(option.skill.cd)
		if u.def != "species.zero":
			cooldown *= sp.creatures.skill_cd_mult(u)
		var duration := Loc.t("%s s") % str(snappedf(cooldown, 0.01)).trim_suffix(".0")
		details.add_child(_roster_label(Loc.t(str(option.skill.name)) + "  ·  " + duration, 14, Color(str(option.color))))
		var preview := _roster_label(Loc.t(str(option["skill"]["desc"])), 12, Kit.PAPER)
		preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		details.add_child(preview)
		var button := Kit.refine_hud_button(UI.button(Loc.t("Become %s") % Loc.t(str(option["name"])), Vector2(216, 32)))
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.tooltip_text = button.text
		button.name = "Form_" + str(id).trim_prefix("form.")
		button.disabled = xp < needed
		button.add_theme_color_override("font_color", Color(str(option["color"])))
		button.pressed.connect(func():
			if sp.creatures.choose_evolution(uid, str(id)):
				roster_awaken_uid = uid
				_refresh_roster.call_deferred())
		col.add_child(button)


func _build_roster_growth(u: Dictionary, hero: bool, overview: VBoxContainer, lineage: VBoxContainer) -> void:
	overview.add_child(_roster_label(Loc.t("Growth"), 14, Kit.GOLD))
	var lvl := int(u.get("level", 1))
	var xp := int(u.get("xp", 0))
	var levels: Array = Defs.ZERO["species.zero"]["xp_levels"] if hero else Defs.GROWTH["levels"]
	if lvl - 1 < levels.size():
		var next := int(levels[lvl - 1])
		var prev := int(levels[lvl - 2]) if lvl > 1 else 0
		overview.add_child(_roster_label(Loc.t("Level %d · XP %d / %d") % [lvl, xp, next], 13, Kit.PAPER))
		var progress := ProgressBar.new()
		progress.show_percentage = false
		progress.custom_minimum_size.y = 8
		progress.max_value = next - prev
		progress.value = xp - prev
		progress.add_theme_stylebox_override("fill", Kit.flat(Kit.CYAN, Kit.CYAN, 2, 0))
		overview.add_child(progress)
	else:
		overview.add_child(_roster_label(Loc.t("Level %d · maximum") % lvl, 13, Kit.PAPER))
	if hero:
		return
	var line := str(u["def"])
	var branch := s_branch(u)
	if branch != "":
		lineage.add_child(_roster_label(Loc.t("Line evolution: %s") % Loc.t(str(Defs.BRANCHES["options"][branch]["name"])), 13, Kit.CYAN))
	elif sp.creatures.branch_ready().has(line):
		var branch_card := _branch_card(line)
		branch_card.name = "RosterLineBranch"
		lineage.add_child(branch_card)
	else:
		lineage.add_child(_roster_label(Loc.t("Kills unlock a branch for the entire line: %d / %d.") %
			[int(sp.state.line_kills.get(line, 0)), int(Defs.BRANCHES["kills"])], 12, UI.MUTED))
	var evolve := Kit.small_button(Loc.t("Line mutations"), 0, 26)
	evolve.pressed.connect(func():
		roster_panel.hide()
		_open_genes(line))
	lineage.add_child(evolve)


const SOCKET_HINT := {"war": "War sockets: the runes go with every creature this machine calls.",
	"guard": "Guard sockets: an aura for creatures nearby (a turret uses the elements itself).",
	"craft": "Craft sockets: runes of the economy work on the machine itself."}
const RARITY_COL := {"common": Color("ddd5c5"), "rare": Color("6fb7ff"), "legendary": Color("ffb347")}


func _hall_title(ri: int) -> String:
	var k: String = sp.halls.kind(ri) if sp.halls != null else ""
	var name := Loc.t("The Core's hall") if ri == sp.state.grid.heart_room else (_cap(Loc.t(str(HALL_KIND_NAMES[k]))) if HALL_KIND_NAMES.has(k) else Loc.t("Hall %d") % (ri + 1))
	if ri != sp.state.grid.heart_room and HALL_KIND_NAMES.has(k):
		name += " №%d" % (ri + 1)
	return "%s · %d / %d" % [name, sp.creatures.garrison(ri).size(), sp.creatures.capacity(ri)]


static func _cap(s0: String) -> String:
	return s0.substr(0, 1).to_upper() + s0.substr(1) if s0 != "" else s0


func _quirk_text(u: Dictionary) -> String:
	var parts: Array = []
	for q in u.get("quirks", []):
		var qd: Dictionary = Defs.QUIRKS["pool"][str(q)]
		parts.append("%s (%s)" % [Loc.t(str(qd["name"])), Loc.t(str(qd["desc"]))])
	return ", ".join(parts)


func s_branch(u: Dictionary) -> String:
	return str(sp.state.branches.get(str(u["def"]), "")) if str(u["team"]) == "abyss" else ""


## Story scenes (stage 10): a dimmed screen with the speaker, the line and, at a decision, the choices.
func _refresh_story() -> void:
	if sp.state.phase != "sandbox" and sp.state.time_stopped():
		sp.story.tick(0.0)   # end-of-sprout scenes are queued while the simulation stands still
	var w: Dictionary = sp.story.whisper_text()
	if w.is_empty():
		whisper_label.text = ""
	else:
		var wd: Dictionary = Story.WHISPERS[str(w["id"])]
		whisper_label.text = "%s: %s" % [Loc.t(str(Story.SPEAKERS[str(wd["who"])]["name"])), Loc.t(str(wd["text"]))]
	whisper_label.position.y = 600.0
	if order_bar.visible:
		whisper_label.position.y = order_bar.position.y - whisper_label.size.y - 5.0
	elif not open_family.is_empty() and flyouts.has(open_family):
		var shelf: Control = (flyouts[open_family] as Control).get_parent()
		whisper_label.position.y = shelf.position.y - whisper_label.size.y - 5.0
	var on: bool = sp.story.active()
	story_layer.visible = on
	if not on:
		story_sig = ""
		return
	var cur: Dictionary = sp.state.story["current"]
	var sig := "%s|%d|%s" % [str(cur["id"]), int(cur["i"]), str(cur["opt"])]
	if sig == story_sig:
		return
	story_sig = sig
	for ch in story_box.get_children():
		ch.queue_free()
	var l: Dictionary = sp.story.current_line()
	var who: Dictionary = Story.SPEAKERS.get(str(l.get("who", "narrator")), Story.SPEAKERS["narrator"])
	if str(who["name"]) != "":
		story_box.add_child(UI.label(Loc.t(str(who["name"])), 18, Color(str(who["color"]))))
	var text := UI.label(Loc.t(str(l.get("text", ""))), 17, Color(str(who["color"])) if str(who["name"]) == "" else Color(0.95, 0.93, 1.0))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(800, 0)
	story_box.add_child(text)
	if sp.story.at_choice():
		var chs: Array = sp.story.choices()
		var row: Container
		if chs.size() > 3:   # the choice at the Heart: endings in a grid, the closed ones as silhouettes
			var gr := GridContainer.new()
			gr.columns = 3
			gr.add_theme_constant_override("h_separation", 12)
			gr.add_theme_constant_override("v_separation", 8)
			row = gr
		else:
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 12)
			row = hb
		story_box.add_child(row)
		for ch in chs:
			var col := VBoxContainer.new()
			col.custom_minimum_size = Vector2(390 if chs.size() <= 3 else 300, 0)
			var locked: bool = bool(ch.get("locked", false))
			var b := UI.primary(Loc.t(str(ch["label"])))
			b.disabled = locked
			if locked:
				b.modulate = Color(0.45, 0.42, 0.55)
			b.pressed.connect(_story_choose.bind(str(ch["option"])))
			col.add_child(b)
			var hint := UI.label((Loc.t(str(ch["why"])) % str(ch["why_arg"]) if ch.has("why_arg") else Loc.t(str(ch["why"]))) if locked else Loc.t(str(ch["hint"])), 12 if chs.size() > 3 else 13, Color(0.55, 0.5, 0.65) if locked else UI.MUTED)
			hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			col.add_child(hint)
			row.add_child(col)
	else:
		story_box.add_child(UI.label(Loc.t("Click or press Space to continue"), 12, UI.MUTED))
	_place_story_panel.call_deferred()


func _place_story_panel() -> void:
	story_panel.reset_size()
	story_panel.position = Vector2((1280.0 - story_panel.size.x) * 0.5, 690.0 - story_panel.size.y)


func _on_story_click(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not sp.story.at_choice():
		sp.story.advance()


## Achievements (stage 14): a short banner for each new one; nothing in screenshots or autoplay.
func _check_achievements() -> void:
	if not run_mode or not save_campaign or Achievements.disabled or not sp.state.expedition.is_empty():
		return
	for id in Achievements.check(campaign, sp.state):
		_show_banner("★ " + Loc.t("Achievement: %s") % Loc.t(str(Achievements.LIST[id]["name"])))


func _story_choose(option: String) -> void:
	sp.story.choose(option)


func _on_campaign_changed() -> void:
	if not sp.state.expedition.is_empty():
		_autosave()
		return
	if save_campaign and campaign != null:
		Saves.save_campaign(campaign)
	_check_achievements()
	if archive_panel.visible:
		_fill_archive()


## Memory Archive (NARR-05/06, basic): decisions made and what the characters remember about you.
func _fill_archive() -> void:
	archive_label.text = Loc.t("Memory Archive  [M]") + "\n\n" + ArchiveText.build(sp.campaign)


var slowmo_t := 0.0
var white: ColorRect


## Design 6.8: screen shake from the view, a slow-motion beat and a white flash when a boss falls.
func _juice(delta: float) -> void:
	if cam != null:
		var sh: float = view.shake
		cam.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * sh / maxf(1.0, cam.zoom.x) if sh > 0.05 and shot_path == "" else Vector2.ZERO
	if slowmo_t > 0.0:
		slowmo_t -= delta
		sp.slowmo = 0.3 if slowmo_t > 0.0 else 1.0
	if white != null:
		white.color.a = maxf(0.0, white.color.a - delta * 1.5)
		white.visible = white.color.a > 0.0


func boss_beat() -> void:
	slowmo_t = 1.4
	if white == null:
		white = ColorRect.new()
		white.size = Vector2(1280, 720)
		white.mouse_filter = Control.MOUSE_FILTER_IGNORE
		phase_pill.get_parent().add_child(white)
	white.color = Color(1.0, 0.97, 0.88, 0.55)
	white.visible = true


func campaign_ok() -> bool:
	return sp.campaign != null


func _toggle_creature_roster() -> void:
	if roster_panel.visible:
		roster_panel.hide()
		return
	_clear_creature_selection()
	_open_genes("")
	_open_breeding(-1)
	bag_panel.hide()
	archive_panel.hide()
	hover_text = ""
	roster_panel.show()
	roster_sig = ""
	roster_card_sig = ""
	_refresh_roster()


func roster_open() -> bool:
	return roster_panel != null and roster_panel.visible


const HOWTO := [
	["Night and day", "A run lasts %d days. At night time flows slowly: build, summon, set runes. Press «Meet the dawn» when you are ready. On the last day the boss comes."],
	["The Core", "If the Core shatters, the run is lost. Everything else can be raised again."],
	["Garrisons", "Creatures live in halls. Select a creature and click a hall, or drag it there. It will defend that hall. Each hall has room for only so many."],
	["Creatures grow", "Kills give experience and levels. Each line has its own ability, and every creature is born with traits. Fallen invaders drop loot: give it out in the roster [U]."],
	["Runes", "Every machine has its own sockets: war runes for creatures and turrets, guard runes for walls, craft runes for production."],
	["Tasks", "Each night and day bring a task with a reward. The gold line under them says what is worth doing now."],
]


func _build_howto(story_canvas: CanvasLayer) -> void:
	howto = Control.new()
	howto.size = Vector2(1280, 720)
	howto.mouse_filter = Control.MOUSE_FILTER_STOP
	howto.visible = false
	story_canvas.add_child(howto)
	var hd := ColorRect.new()
	hd.color = Color(0.03, 0.03, 0.08, 0.72)
	hd.size = Vector2(1280, 720)
	howto.add_child(hd)
	var hp := Kit.ornate_panel(20)
	hp.name = "Box"
	howto.add_child(hp)


func _show_howto(intro := false) -> void:
	var hp: PanelContainer = howto.get_node("Box")
	for ch in hp.get_children():
		ch.queue_free()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	hp.add_child(v)
	v.add_child(Kit.header(Loc.t("How to play"), 24))
	for sec in (HOWTO.slice(0, 3) if intro else HOWTO):
		v.add_child(Kit.header(Loc.t(str(sec[0])), 16))
		var txt := Loc.t(str(sec[1]))
		if txt.contains("%d"):
			txt = txt % int(sp.invasions.total_waves())
		var l := UI.label(txt, 13, Kit.PAPER)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(620, 0)
		v.add_child(l)
	var ok := UI.primary(Loc.t("Got it"), Vector2(220, 44))
	ok.pressed.connect(func():
		howto.visible = false
		sp.state.paused = false
		if sp.campaign != null:
			sp.campaign.flags["howto"] = true)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(ok)
	v.add_child(row)
	howto.visible = true
	sp.state.paused = true
	hp.reset_size()
	await get_tree().process_frame
	hp.reset_size()
	hp.position = ((Vector2(1280, 720) - hp.size) * 0.5).floor()


func _toggle_pause_menu() -> void:
	_clear_creature_selection()
	if not pause_panel.visible:
		paused_before_menu = sp.state.paused
		sp.state.paused = true
		pause_panel.show()
		pause_panel.find_child("ResumePlay", true, false).grab_focus()
	else:
		pause_panel.hide()
		sp.state.paused = paused_before_menu


func _open_settings() -> void:
	if settings_open != null:
		return
	settings_open = load("res://scripts/ui/settings_panel.gd").new()
	settings_open.allow_language = false
	pause_panel.get_parent().add_child(settings_open)
	settings_open.closed.connect(func():
		settings_open.queue_free()
		settings_open = null
		if pause_panel.visible:
			pause_panel.find_child("ResumePlay", true, false).grab_focus()
		for i in FAMILIES.size():
			var key := KEY_F1 + i
			family_buttons[FAMILIES[i][0]].get_node("FamilyKey").text = Keys.label(key) if Keys.translate(key) == key else "")


## Ironman save (TECH_SPEC 5): the sprout file is written on exit and by the autosave, and consumed on load.
func _autosave() -> void:
	if not run_mode or not save_campaign or sp.state == null:
		return
	if not sp.state.expedition.is_empty():
		sp.state.expedition["profile"] = campaign.to_dict()
		Saves.save_sprout(sp.state)
		return
	if sp.invasions.is_over():
		return
	Saves.save_sprout(sp.state)
	Saves.save_campaign(campaign)


func _save_and_exit() -> void:
	sp.state.paused = false
	_autosave()
	get_tree().change_scene_to_file("res://scenes/ag/menu.tscn")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_autosave()
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and view != null:
		_clear_creature_selection()
		painting = false
		panning = false
		dragging = false
		drag_from = Vector2(-1, -1)


func _clear_creature_selection() -> void:
	view.carry_uid = -1
	view.carry_room = -1
	view.carry_preview = {}
	order_preview_key.clear()
	creature_press = Vector2.INF
	creature_gesture += 1


func _drop_carried(c: Vector2i) -> void:
	creature_press = Vector2.INF
	if view.squad.is_empty():
		return
	var ri: int = sp.creatures.hall_at(c)
	var plan: Dictionary = sp.creatures.assign_squad(view.squad, ri)
	if not plan.ok:
		_show_banner(_reason(plan))
		return
	order_hall = ri
	order_members = view.squad.duplicate()
	order_until = INF
	if not plan.changed.is_empty():
		sp.state.count("garrison_moves", plan.changed.size())
	view.mark_garrison_order(plan.cell)
	for uid in order_members.slice(1):
		view.extra_pings.append(view.cell_center(plan.orders[uid].cell))
	_clear_creature_selection()


func _build_order_bar(layer: CanvasLayer) -> void:
	order_bar = PanelContainer.new()
	order_bar.name = "SquadOrders"
	order_bar.add_theme_stylebox_override("panel", Kit.hud_frame(7))
	order_bar.hide()
	layer.add_child(order_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	order_bar.add_child(row)
	order_icon = TextureRect.new()
	order_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	order_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	order_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	order_icon.custom_minimum_size = Vector2(40, 40)
	row.add_child(order_icon)
	var lines := VBoxContainer.new()
	lines.custom_minimum_size.x = 300
	row.add_child(lines)
	order_title = UI.label("", 15, Kit.BRASS)
	order_hint = UI.label("", 12, Kit.PAPER)
	for label in [order_title, order_hint]:
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		lines.add_child(label)
	var focus := Kit.refine_hud_button(Kit.small_button(Loc.t("Locate"), 80, 34))
	focus.name = "LocateSquad"
	focus.pressed.connect(_focus_orders)
	row.add_child(focus)
	var cancel := Kit.refine_hud_button(Kit.small_button("×", 34, 34))
	cancel.name = "CancelSelection"
	cancel.tooltip_text = Loc.t("Clear selection")
	cancel.pressed.connect(func():
		order_members.clear()
		_clear_creature_selection())
	row.add_child(cancel)


func _focus_orders() -> void:
	if not view.squad.is_empty() and sp.state.units.has(view.carry_uid):
		cam.position = view.unit_screen_pos(sp.state.units[view.carry_uid])
	elif order_hall >= 0 and order_hall < sp.state.grid.rooms.size():
		cam.position = view.cell_center(sp.state.grid.room_center(order_hall))
	_clamp_cam(220.0)


func _over_tactical_map() -> bool:
	return minimap.visible and minimap.get_global_rect().has_point(get_viewport().get_mouse_position())


func _refresh_order_bar() -> void:
	var choosing := not view.squad.is_empty()
	var ids: Array = view.squad if choosing else order_members
	var blocked := breed_panel.visible or modal.visible or pause_panel.visible or roster_open() \
		or bag_panel.visible or archive_panel.visible or howto.visible or sp.story.active() or settings_open != null
	order_bar.visible = run_mode and not blocked and open_family.is_empty() and tool == "" \
		and not ids.is_empty() and (choosing or view.t < order_until)
	if not order_bar.visible:
		return
	var lead: Dictionary = sp.state.units.get(ids[0], {})
	order_icon.texture = Kit.face(Kit.ObsidianArt.form_art(lead)) if not lead.is_empty() else Kit.tex("organ.guard_post")
	if choosing:
		order_title.text = _creature_name(ids[0]) if ids.size() == 1 else Loc.t("Selected: %d") % ids.size()
		order_hint.text = Loc.t("Shift + click · Edit squad   /   Click a hall to send")
		order_hint.add_theme_color_override("font_color", Kit.PAPER)
		if _over_tactical_map() and not view.carry_preview.is_empty():
			var plan: Dictionary = view.carry_preview
			order_hint.text = Loc.t("After order: %d / %d posts") % [plan.after, plan.capacity] if plan.ok else _reason(plan)
			order_hint.add_theme_color_override("font_color", Kit.VERDIGRIS if plan.ok else Color("ff9980"))
	else:
		order_hint.add_theme_color_override("font_color", Kit.VERDIGRIS)
		var arrived := 0
		var assigned := 0
		for uid in ids:
			var u: Dictionary = sp.state.units.get(uid, {})
			if u.get("hall", -1) == order_hall and u.get("team") == "abyss":
				assigned += 1
				if sp.creatures.hall_at(sp.creatures.cell_of(u)) == order_hall:
					arrived += 1
		order_title.text = _hall_title(order_hall)
		order_hint.text = Loc.t("In the hall: %d/%d · Assigned: %d") % [arrived, ids.size(), assigned]
		if sp.state.mods.get("rally", false) and assigned > 0:
			order_hint.text = Loc.t("Defending the Core · Orders resume after rally")
		elif arrived == assigned and is_inf(order_until):
			order_until = view.t + 3.0
	order_bar.reset_size()
	order_bar.position = Vector2(floorf((1280 - order_bar.size.x) / 2), dock.position.y - order_bar.size.y - 7)


func _creature_name(uid: int) -> String:
	var u: Dictionary = sp.state.units[uid]
	return Loc.t(str(Reg.get_def(str(u["def"]))["name"]))


func _select_creature_on_map(uid: int, cursor: Vector2, toggle := false) -> void:
	if not sp.state.units.has(uid) or sp.state.units[uid].team != "abyss" or sp.state.units[uid].def == "species.zero":
		return
	order_members.clear()
	_open_family("")
	if view.selected_uid >= 0:
		_open_structure(-1)
	if not toggle:
		view.squad.clear()
	if view.squad.has(uid):
		view.squad.erase(uid)
		cursor = Vector2.INF
	else:
		view.squad.append(uid)
	if view.squad.is_empty():
		_clear_creature_selection()
	else:
		creature_press = cursor
		creature_gesture += 1
		order_preview_key.clear()
	painting = false
	drag_from = Vector2(-1, -1)


func _creature_order_tooltip(ri: int) -> String:
	var name := _creature_name(view.carry_uid) if view.squad.size() == 1 else Loc.t("Selected: %d") % view.squad.size()
	view.carry_room = ri
	if ri < 0:
		view.carry_preview = {}
		order_preview_key.clear()
		return name + "\n" + Loc.t("Choose a hall · Right-click to cancel")
	var key := [ri, sp.state.grid_version, sp.creatures.garrison(ri)]
	for uid in view.squad:
		var u: Dictionary = sp.state.units[uid]
		key.append([uid, sp.creatures.cell_of(u), u.get("hall"), sp.creatures.post_of(u)])
	if key != order_preview_key:
		order_preview_key = key
		view.carry_preview = sp.creatures.squad_preview(view.squad, ri)
	var r := view.carry_preview
	var text := Loc.t("%s → %s") % [name, _hall_title(ri)]
	if not bool(r.get("ok", false)):
		return text + "\n" + _reason(r)
	var order := Loc.t("Click to keep this post.") if bool(r.same) else Loc.t("Assign to this post · %d / %d assigned") % [int(r.after), int(r.capacity)]
	var brief := view.hall_route_brief(ri)
	return text + "\n" + order + ("\n" + brief if not brief.is_empty() else "")


func _input(e: InputEvent) -> void:
	if creature_press != Vector2.INF and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		# A GUI control can swallow the release before the map sees it.
		_cancel_unhandled_release.call_deferred(creature_gesture)


func _cancel_unhandled_release(gesture: int) -> void:
	if gesture == creature_gesture and creature_press != Vector2.INF:
		_clear_creature_selection()


## Design 6.1: start the same biome again with a new map. A run in progress counts as lost.
func _switch_drill(mode: String) -> void:
	if practice and (mode in DRILLS or mode in BOSS_DUELS):
		Saves.next_run = mode
		get_tree().reload_current_scene()


func _restart() -> void:
	if practice:
		_switch_drill(drill_mode)
		return
	if not sp.state.expedition.is_empty():
		_finish_expedition()
		return
	sp.state.paused = false
	if run_mode and save_campaign:
		if not sp.invasions.is_over():
			sp.state.lost = true
			sp.story._end_sprout(false)
		Saves.discard_sprout()
		Saves.save_campaign(campaign)
	Saves.next_biome = str(sp.state.biome_id)
	Saves.next_run = "new"
	if not run_mode or not save_campaign:
		_new_map(randi() % 100000)
		return
	get_tree().change_scene_to_file("res://scenes/ag/run.tscn")


## The sprout ended: remember the summary and go to the Sleep.
func _finish_expedition() -> void:
	if save_campaign:
		var s = sp.state
		var terminal: bool = s.phase in ["won", "lost"] and not Expedition.can_cross(s)
		var settled := true
		if terminal:
			if str(s.expedition.get("run_id", "")).is_empty():
				s.expedition["run_id"] = Crypto.new().generate_random_bytes(16).hex_encode()
			s.expedition["profile"] = campaign.to_dict()
			# Commit the terminal checkpoint with its receipt before the profile.
			# Retrying after a crash can then never credit the same result twice.
			settled = Saves.save_sprout(s) and Saves.record_expedition_progress(s)
		if not settled or not Saves.record_expedition_victory(s):
			Saves.expedition_notice = Loc.t("Could not save your inheritance. The expedition checkpoint was kept.")
			_autosave()
			Saves.next_screen = ""
			get_tree().change_scene_to_file("res://scenes/ag/menu.tscn")
			return
		Saves.discard_sprout()
	Saves.expedition_notice = Loc.t("Expedition complete") if sp.state.phase == "won" else ""
	Saves.next_screen = "expedition_legacy"
	get_tree().change_scene_to_file("res://scenes/ag/menu.tscn")


func _fall_asleep() -> void:
	if practice:
		_save_and_exit()
		return
	if not sp.state.expedition.is_empty():
		_finish_expedition()
		return
	var st: Dictionary = sp.state.stats
	Saves.last_summary = {
		"won": sp.state.phase == "won", "waves": int(st.get("waves_cleared", 0)), "total": sp.invasions.total_waves(),
		"kills": int(st.get("invaders_killed", 0)), "born": int(st.get("creatures_born", 0)), "lost": int(st.get("creatures_lost", 0)),
		"fusions": sp.state.book.size(), "live_seconds": float(sp.state.live_seconds),
		"training": int(sp.state.mods.get("tutorial", 0)) > 0, "memory": int(sp.state.story.get("memory", 0)),
		"opened": (sp.state.story.get("opened", []) as Array).duplicate(),
		"memory_parts": (sp.state.story.get("memory_parts", []) as Array).duplicate(),
	}
	Saves.next_screen = "sleep"
	if save_campaign:
		Saves.discard_sprout()
		if sp.state.expedition.is_empty():
			Saves.save_campaign(campaign)
	get_tree().change_scene_to_file("res://scenes/ag/menu.tscn")


func _update_music(delta: float) -> void:
	if not run_mode or shot_path != "":
		return
	Music.set_suite("ag")
	if not ambience_on:
		ambience_on = true
		Sfx.ambience("ag/amb_dungeon", -14.0)
	if sp.state.phase == "won" or sp.state.phase == "lost":
		var sting := "victory" if sp.state.phase == "won" else "defeat"
		if music_track != sting:
			music_track = sting
			Music.stinger(sting)
		return
	var want := "run"
	if not sp.bosses.bosses().is_empty():
		want = "boss"
	elif sp.story.active():
		want = "story"
	if want != music_track:
		music_track = want
		Music.play(want)
	Music.set_intensity(1.0 if sp.state.phase == "wave" else 0.04)
	if sp.state.phase in ["prep", "wave"] and not sp.state.time_stopped():
		autosave_t += delta
		if autosave_t >= 60.0:
			autosave_t = 0.0
			_autosave()


func _show_banner(text: String) -> void:
	banner.text = text
	var long := text.length() > 40
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if long else TextServer.AUTOWRAP_OFF
	if long:   # long hints read better in the body font; short calls stay pixel
		banner.remove_theme_font_override("font")
		banner.add_theme_font_size_override("font_size", 16)
	else:
		Kit.pixel(banner, 16)
	banner.custom_minimum_size = Vector2(700 if long else 0, 0)
	banner.size = Vector2(700 if long else 0, 0)
	banner.reset_size()
	_fit_banner.call_deferred()


func _fit_banner() -> void:
	var w := maxf(banner.size.x, banner.custom_minimum_size.x)
	banner.size = Vector2(w, 0)
	# an autowrapped label measures its text only at its final width: take the content height, not the old size
	var sb: StyleBox = banner.get_theme_stylebox("normal")
	var lines := maxi(1, banner.get_line_count())
	var hgt: float = float(lines * banner.get_line_height()) + float(maxi(0, lines - 1) * banner.get_theme_constant("line_spacing")) \
		+ (sb.get_minimum_size().y if sb != null else 0.0)
	banner.size = Vector2(w, hgt)
	banner.position = Vector2(floorf((1280.0 - banner.size.x) * 0.5), RUN_NOTICE_Y - 9.0)
	banner_t = RUN_NOTICE_TIME


## A find under the cell that the campaign has not read yet ("" if none).
func _find_at(c: Vector2i) -> String:
	if not sp.state.grid.in_bounds(c) or not sp.state.grid.is_floor(c):
		return ""
	var tis: int = sp.state.grid.tissue_at(c)
	for fid in Story.FINDS:
		if int(Story.FINDS[fid]["tissue"]) == tis and not sp.campaign.flags.has(fid):
			return fid
	return ""


func _in_spore_plan(c: Vector2i) -> bool:
	for p in sp.state.spores_plan:
		if int(p[0]) == c.x and int(p[1]) == c.y:
			return true
	return false


func _toggle_speed() -> void:
	sp.speed = 2.0 if sp.speed < 1.5 else 1.0
	speed_btn.text = "×%d" % int(sp.speed)
	speed_btn.add_theme_color_override("font_color", Kit.GOLD if sp.speed > 1.5 else Kit.PAPER)


func _press_key(k: int) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = true
	_unhandled_input(e)


func _zero_tip() -> String:
	var zu: int = sp.creatures.zero_uid()
	var z: Dictionary = Defs.ZERO["species.zero"]
	if zu >= 0:
		var u: Dictionary = sp.state.units[zu]
		var current: Dictionary = sp.creatures.skill_of(u)
		if current.is_empty():
			current = z["storm"]
		return "%s · %s\n[%s] %s — %s" % [Loc.t("Ren"), Loc.t("Level %d") % int(u["level"]), Keys.label(Keys.key_of("storm")), Loc.t(str(current["name"])), Loc.t(str(current["desc"]))]
	var ok: Dictionary = sp.creatures.can_embody_zero()
	return "%s · %s\n%s%s" % [Loc.t("Summon Ren"), _cost_text(z["embody_cost"]), Loc.t(str(z["desc"])), "" if ok["ok"] else "\n" + _reason(ok)]


func _focus_boss() -> void:
	var ids: Array = sp.bosses.bosses()
	if not ids.is_empty():
		cam.position = view.unit_screen_pos(sp.state.units[ids[0]])
		_clamp_cam(220.0)


func _boss_tip(u: Dictionary, data: Dictionary) -> String:
	var phases: Array = data.phases
	var current := int(u.phase)
	var lines := [Loc.t("Click to find the boss"), Loc.t(phases[current - 1].hint)]
	if current < phases.size():
		var upcoming: Dictionary = phases[current]
		lines.append(Loc.t("Below %d%% health · %s") % [roundi(100 * upcoming.hp_below), Loc.t(upcoming.title)])
		lines.append(Loc.t(upcoming.hint))
	var wrapped := PackedStringArray()
	for line in lines:
		var part := ""
		for word in str(line).split(" ", false):
			if part.length() + word.length() > 50:
				wrapped.append(part)
				part = ""
			part += (" " if not part.is_empty() else "") + word
		wrapped.append(part)
	return "\n".join(wrapped)


func _draw_boss_badge(u: Dictionary, ratio: float) -> void:
	var hue: Color = View.CAST_COLORS.get(u.def, Kit.BRASS)
	var delta_t := view.t - float(view.phase_changes.get(u.uid, -100.0))
	var pulse := 1.0 - clampf(delta_t / View.PHASE_TIME, 0.0, 1.0)
	var panel := Rect2(505, -23, 58, 39)
	boss_bar.draw_rect(panel, Kit.OUTLINE)
	boss_bar.draw_rect(panel, hue.lightened(pulse * 0.6), false, 2)
	View.crest(boss_bar, u.def, Vector2(517, -12), 2, hue)
	var font := Kit.pixel_font()
	var numeral: String = ["I", "II", "III"][clampi(int(u.phase) - 1, 0, 2)]
	boss_bar.draw_string(font, Vector2(527, -6), numeral, HORIZONTAL_ALIGNMENT_CENTER, 32, 14, hue)
	boss_bar.draw_string(font, Vector2(505, 10), "%d%%" % ceili(ratio * 100), HORIZONTAL_ALIGNMENT_CENTER, 58, 14, Color.WHITE)


func _draw_boss_bar() -> void:
	var b: int = -1
	for uid in sp.bosses.bosses():
		b = uid
		break
	if b < 0:
		return
	var u: Dictionary = sp.state.units[b]
	var ratio := clampf(float(u["hp"]) / maxf(1.0, float(u["max_hp"])), 0.0, 1.0)
	_draw_boss_badge(u, ratio)
	var face := Kit.face(Kit.ObsidianArt.BARE if u.def == Kit.ObsidianArt.KASSIAN and u.get("unhelmed", false) else str(u.def))
	if face:
		boss_bar.draw_rect(Rect2(-54, -28, 46, 46), Kit.BRASS)
		boss_bar.draw_rect(Rect2(-52, -26, 42, 42), Kit.OUTLINE)
		boss_bar.draw_texture_rect(face, Rect2(-52, -26, 42, 42), false)
	boss_bar.draw_rect(Rect2(Vector2.ZERO, boss_bar.size), Color(0.05, 0.05, 0.1, 0.85))
	boss_bar.draw_rect(Rect2(Vector2(2, 2), Vector2((boss_bar.size.x - 4) * ratio, boss_bar.size.y - 4)), Color("e47b51"))
	for phase in Defs.BOSSES[u.def]["phases"].slice(1):
		var th := float(phase["hp_below"])
		boss_bar.draw_rect(Rect2(Vector2(2 + (boss_bar.size.x - 4) * th, 0), Vector2(1, boss_bar.size.y)), Color("ddd5c5"))


func _build_roster_shortcut(layer: CanvasLayer) -> void:
	count_label = Kit.refine_hud_button(Kit.small_button("", 152, 32))
	count_label.position = Vector2(904, 6)
	count_label.toggle_mode = true
	count_label.pressed.connect(_toggle_creature_roster)
	count_label.mouse_entered.connect(func(): hover_text = "%s  [%s]" % [Loc.t("Open creature roster"), Keys.label(Keys.key_of("creatures"))])
	count_label.mouse_exited.connect(func(): hover_text = "")
	layer.add_child(count_label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	count_label.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
	var badge := TextureRect.new()
	badge.texture = Kit.tex("field.shield")
	badge.custom_minimum_size = Vector2(16, 16)
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.modulate = Kit.HUD_TEAL
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(badge)
	var title := UI.label(Loc.t("Creatures"), 12, Kit.PAPER)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	roster_count = UI.label("0", 13, Kit.HUD_TEAL)
	roster_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	roster_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(roster_count)
	var key := Kit.hud_keycap(Keys.label(Keys.key_of("creatures")))
	row.add_child(key)
	roster_keycap = key.get_child(0) as Label


func _build_network_actions(layer: CanvasLayer) -> void:
	network_actions = PanelContainer.new()
	network_actions.position = Vector2(911, 48)
	network_actions.add_theme_stylebox_override("panel", Kit.hud_frame())
	layer.add_child(network_actions)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	network_actions.add_child(row)
	var title := UI.label(Loc.t("Rune network"), 11, Kit.HUD_TEAL)
	title.custom_minimum_size.x = 91
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(title)
	lay_channel_button = Kit.refine_hud_button(Kit.small_button(Loc.t("Lay channel"), 105, 24))
	lay_channel_button.toggle_mode = true
	lay_channel_button.pressed.connect(_toggle_channel_laying)
	lay_channel_button.mouse_entered.connect(func():
		hover_text = "%s [%s] · %s\n%s" % [Loc.t("Lay channel"), Keys.label(Keys.key_of("channel")),
			_cost_text(Defs.ECONOMY["channel_cost"]), Loc.t("Carve a rune channel. Shift+click carves the shortest route to the network.")])
	lay_channel_button.mouse_exited.connect(func(): hover_text = "")
	row.add_child(lay_channel_button)
	buttons["channel"] = lay_channel_button
	remove_channel_button = Kit.refine_hud_button(Kit.small_button(Loc.t("Remove channel"), 124, 24))
	remove_channel_button.toggle_mode = true
	remove_channel_button.pressed.connect(_toggle_channel_removal)
	remove_channel_button.mouse_entered.connect(func():
		hover_text = Loc.t("Remove one rune channel. Machines without another path to the Core will stop working."))
	remove_channel_button.mouse_exited.connect(func(): hover_text = "")
	row.add_child(remove_channel_button)
	network_actions.hide()


func _toggle_channel_laying() -> void:
	if roster_open() or modal.visible or pause_panel.visible or howto.visible or settings_open != null:
		return
	if not view.show_network:
		_toggle_network()
	_select("channel")
	_refresh_network_actions()

func _toggle_network() -> void:
	view.show_network = not view.show_network
	if not view.show_network and tool in ["cut", "channel"]:
		_select("")
	if first_steps != null:
		first_steps.net_seen = true
	_refresh_network_actions()


func _toggle_channel_removal() -> void:
	if roster_open() or modal.visible or pause_panel.visible or howto.visible or settings_open != null:
		return
	if not view.show_network:
		_toggle_network()
	_select("cut")
	_refresh_network_actions()


func _refresh_network_actions() -> void:
	var visible_now: bool = view.show_network and not roster_open() and not modal.visible and not pause_panel.visible and not sp.story.active() and not howto.visible and settings_open == null
	network_button.set_pressed_no_signal(view.show_network)
	network_actions.visible = visible_now
	remove_channel_button.set_pressed_no_signal(tool == "cut")
	remove_channel_button.text = Loc.t("Cancel removal" if tool == "cut" else "Remove channel")
	lay_channel_button.set_pressed_no_signal(tool == "channel")


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	alert = AlertOverlay.new()
	alert.sp = sp
	alert.view = view
	alert.cam = cam
	layer.add_child(alert)
	# Design 4.3: the floor plan in the bottom-right corner (click to look there)
	var mm := Minimap.new()
	minimap = mm
	mm.sp = sp
	mm.view = view
	mm.cam = cam
	mm.on_jump = func(c: Vector2i):
		cam.position = view.cell_center(c)
		_clamp_cam()
	mm.on_zoom = func(c: Vector2i, direction: int):
		var z := clampf(cam.zoom.x + direction, 1, 4)
		cam.zoom = Vector2(z, z)
		cam.position = view.cell_center(c)
		_clamp_cam()
		cam.force_update_scroll()
	mm.on_post = _drop_carried
	mm.dragging_fighter = func(): return creature_press != Vector2.INF
	mm.on_cancel = _clear_creature_selection
	mm.mouse_entered.connect(func():
		if view.carry_uid < 0:
			hover_text = Loc.t("Map: click or drag to pan, wheel to zoom. Select fighters to send them to a hall."))
	mm.mouse_exited.connect(func(): hover_text = "")
	layer.add_child(mm)
	_build_order_bar(layer)
	# --- top strip: readable resource counters, roster access, relics and utility keys
	var strip := Panel.new()
	strip.position = Vector2.ZERO
	strip.size = Vector2(1280, 44)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := Kit.flat(Color("100f17"), Color(0, 0, 0, 0), 0, 0)
	sb.border_color = Color("4c3939")
	sb.border_width_bottom = 1
	strip.add_theme_stylebox_override("panel", sb)
	layer.add_child(strip)
	bar = ResourceBar.new()
	bar.position = Vector2(8, 4)
	layer.add_child(bar)
	hud_actions = Panel.new()
	hud_actions.position = Vector2(898, 3)
	hud_actions.size = Vector2(377, 38)
	hud_actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_actions.add_theme_stylebox_override("panel", Kit.hud_frame(0))
	layer.add_child(hud_actions)
	_build_roster_shortcut(layer)
	relic_row = HBoxContainer.new()
	relic_row.position = Vector2(686, 6)
	relic_row.add_theme_constant_override("separation", 4)
	layer.add_child(relic_row)
	var right := HBoxContainer.new()
	right.position = Vector2(1080, 6)
	right.add_theme_constant_override("separation", 4)
	layer.add_child(right)
	for spec in [["ui.channel", "network", "Network: what every machine makes, what sleeps and why"], ["ui.runes", "runes", "Runes: your bag, merging and the Rune Book"], ["ui.archive", "archive", "Memory Archive"],
			["ui.log", "log", "Combat log: who died and why"], ["ui.pause", "", "Pause and menu"]]:
		var ib := Kit.refine_hud_button(Kit.icon_button(str(spec[0]), "", 32))
		var action := str(spec[1])
		var tip_s := Loc.t(str(spec[2]))
		ib.mouse_entered.connect(func(): hover_text = "%s  [%s]" % [tip_s, Keys.label(Keys.key_of(action)) if action != "" else "Esc"])
		ib.mouse_exited.connect(func(): hover_text = "")
		if action == "network":
			network_button = ib
			ib.toggle_mode = true
			ib.pressed.connect(_toggle_network)
		else:
			ib.pressed.connect(func(): _press_key(Keys.key_of(action) if action != "" else KEY_ESCAPE))
		right.add_child(ib)
	_build_network_actions(layer)
	# --- bottom dock: structures | combat commands | Ren
	dock = Kit.panel(6)
	dock.add_theme_stylebox_override("panel", Kit.hud_frame())
	layer.add_child(dock)
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 4)
	dock.add_child(tools)
	var fam_of := {}
	for fam in FAMILIES:
		var fb := Kit.refine_hud_button(Kit.icon_button(str(fam[2]), "", 48))
		fb.text = Loc.t(str(fam[1]))
		fb.custom_minimum_size.x = 196 if str(fam[0]) == "defense" else 152
		fb.add_theme_constant_override("icon_max_width", 32)
		fb.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		fb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		fb.add_theme_font_size_override("font_size", 14)
		fb.add_theme_constant_override("h_separation", 6)
		fb.toggle_mode = true
		var fid: String = str(fam[0])
		var names: Array = []
		for mid in fam[3]:
			names.append(Loc.t(str(Reg.get_def(str(mid)).get("name", mid))))
		var ftip := Loc.t(str(fam[1])) + "\n" + ", ".join(names)
		fb.mouse_entered.connect(func(): hover_text = ftip)
		fb.mouse_exited.connect(func(): hover_text = "")
		fb.pressed.connect(func(): _open_family(fid if open_family != fid else ""))
		var shortcut := KEY_F1 + family_buttons.size()
		var arrow := UI.label(Keys.label(shortcut) if Keys.translate(shortcut) == shortcut else "", 11, Kit.BRASS)
		arrow.name = "FamilyKey"
		arrow.position = Vector2(fb.custom_minimum_size.x - 21, 3)
		arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fb.add_child(arrow)
		tools.add_child(fb)
		family_buttons[fid] = fb
		var fly := Kit.panel(6)
		fly.add_theme_stylebox_override("panel", Kit.hud_frame())
		fly.visible = false
		layer.add_child(fly)
		var row := GridContainer.new()
		row.columns = 5
		row.add_theme_constant_override("h_separation", 4)
		row.add_theme_constant_override("v_separation", 4)
		fly.add_child(row)
		flyouts[fid] = row
		for mid in fam[3]:
			fam_of[str(mid)] = fid
	for i in TOOLS.size():
		var id: String = TOOLS[i]
		var icon_id := id
		var d := Reg.get_def(id)
		var name_s := "%s · %s" % [Loc.t(str(d.get("name", id))), _cost_text(d.get("cost", {}))]
		var desc_s := Loc.t(str(d.get("desc", "")))
		var io: Array = []
		if not (d.get("produces", {}) as Dictionary).is_empty():
			io.append(Loc.t("Makes %s") % _cost_text(d["produces"], true))
		if not (d.get("upkeep", {}) as Dictionary).is_empty():
			io.append(Loc.t("Upkeep %s") % _cost_text(d["upkeep"], true))
		if not io.is_empty():
			desc_s += "\n" + " · ".join(io)
		var aff: Dictionary = Defs.HALL_AFFINITY.get(id, {})
		for hk in aff:
			desc_s += "\n" + Loc.t("Better in a %s: +%d%%") % [Loc.t(str(HALL_KIND_NAMES.get(hk, hk))), int(round((float(aff[hk]) - 1.0) * 100.0))]
		var key := str(TOOL_KEYS.get(id, ""))
		var b := Kit.build_card(icon_id, key, Loc.t(str(d.get("name", id))), _cost_text(d.get("cost", {}))) if fam_of.has(id) \
			else Kit.refine_hud_button(Kit.icon_button(icon_id, key, 48))
		b.toggle_mode = true
		b.pressed.connect(_select.bind(id))
		var tip_t := name_s + "\n" + desc_s
		if _closed(id):   # Design 4.2: a silhouette that says what opens it
			b.disabled = true
			Kit.build_card_lock(b, true)
			tip_t = Loc.t(str(Reg.get_def(id).get("name", id))) + "\n" + _open_hint(id)
		var tid: String = id
		b.mouse_entered.connect(func(): hover_text = (Loc.t(str(Reg.get_def(tid).get("name", tid))) + "\n" + _open_hint(tid)) if _benched(tid) else tip_t)
		b.mouse_exited.connect(func(): hover_text = "")
		b.focus_entered.connect(func(): hover_text = tip_t)
		b.focus_exited.connect(func(): hover_text = "")
		if fam_of.has(id):
			(flyouts[fam_of[id]] as GridContainer).add_child(b)
		else:
			tools.add_child(b)
		buttons[id] = b
	family_of = fam_of
	first_steps = FirstSteps.new()
	first_steps.sp = sp
	first_steps.guide_requested.connect(_follow_first_step)
	first_steps.post_preview_requested.connect(_inspect_first_post)
	first_steps.buttons = buttons
	first_steps.redirect["channel"] = network_button
	for mid in family_of:
		first_steps.redirect[mid] = family_buttons[family_of[mid]]
	layer.add_child(first_steps)
	task_panel = TaskPanel.new()
	task_panel.sp = sp
	layer.add_child(task_panel)
	breed_panel = Kit.panel(10)
	breed_panel.position = Vector2(1010, 46)
	breed_panel.visible = false
	layer.add_child(breed_panel)
	breed_box = VBoxContainer.new()
	breed_panel.add_theme_stylebox_override("panel", Kit.hud_frame(10))
	breed_scroll = ScrollContainer.new()
	breed_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	breed_scroll.follow_focus = true
	breed_panel.add_child(breed_scroll)
	breed_scroll.add_child(breed_box)
	gene_panel = Kit.panel(10)
	gene_panel.position = Vector2(10, 46)
	gene_panel.visible = false
	layer.add_child(gene_panel)
	gene_box = VBoxContainer.new()
	gene_panel.add_child(gene_box)
	var cmds_open := not _closed("organ.nerve_node")   # commands need impulses from Resonance Towers
	if cmds_open:
		tools.add_child(Kit.separator())
	for id in ["command.focus", "command.protect", "command.seal", "command.regen"]:
		if not cmds_open:
			break
		var c: Dictionary = Defs.COMMANDS[id]
		var b := Kit.refine_hud_button(Kit.icon_button(CMD_ICONS[id], COMMAND_KEYS[id], 48))
		b.toggle_mode = true
		b.pressed.connect(_command_pressed.bind(id))
		var tip_text := "%s · %d ⚡\n%s" % [Loc.t(str(c["name"])), int(c["cost"]), Loc.t(str(c["desc"]))]
		b.mouse_entered.connect(func(): hover_text = tip_text)
		b.mouse_exited.connect(func(): hover_text = "")
		tools.add_child(b)
		cmd_buttons[id] = b
	tools.add_child(Kit.separator())
	zero_btn = Kit.refine_hud_button(Kit.small_button("", 164, 48), true)
	zero_btn.name = "RenAction"
	zero_btn.expand_icon = true
	zero_btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	zero_btn.add_theme_constant_override("icon_max_width", 34)
	zero_btn.pressed.connect(func():
		var action := "storm" if sp.creatures.zero_uid() >= 0 else "zero"
		_press_key(Keys.key_of(action)))
	zero_btn.mouse_entered.connect(func(): hover_text = _zero_tip())
	zero_btn.mouse_exited.connect(func(): hover_text = "")
	tools.add_child(zero_btn)
	mind_box = VBoxContainer.new()
	mind_box.add_theme_constant_override("separation", 4)
	layer.add_child(mind_box)
	log_panel = Kit.panel(10)
	log_panel.position = Vector2(440, 110)
	log_panel.visible = false
	layer.add_child(log_panel)
	log_label = UI.label("", 13, Color(0.95, 0.92, 1.0))
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_label.custom_minimum_size = Vector2(380, 0)
	log_panel.add_child(log_label)
	bag_panel = Kit.panel(10)
	bag_panel.position = Vector2(10, 46)
	bag_panel.visible = false
	layer.add_child(bag_panel)
	bag_box = VBoxContainer.new()
	bag_panel.add_child(bag_box)
	phase_pill = PanelContainer.new()
	phase_pill.add_theme_stylebox_override("panel", Kit.hud_frame())
	layer.add_child(phase_pill)
	var pill_row := HBoxContainer.new()
	pill_row.add_theme_constant_override("separation", 9)
	phase_pill.add_child(pill_row)
	day_dial = Control.new()
	day_dial.custom_minimum_size = Vector2(26, 26)
	day_dial.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	day_dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	day_dial.draw.connect(_draw_day_dial)
	pill_row.add_child(day_dial)
	var phase_readout := VBoxContainer.new()
	phase_readout.add_theme_constant_override("separation", -2)
	phase_readout.custom_minimum_size.x = 100.0
	phase_readout.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	phase_readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_row.add_child(phase_readout)
	phase_label = UI.label("", 11, Kit.HUD_TEAL)
	phase_readout.add_child(phase_label)
	phase_metric = UI.label("", 19, Color("fff0d2"))
	phase_readout.add_child(phase_metric)
	phase_btn = Kit.refine_hud_button(Kit.small_button(Loc.t("Meet the dawn"), 0, 30), true)
	phase_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	phase_btn.pressed.connect(sp.request_dawn)
	phase_btn.mouse_entered.connect(func(): hover_text = Loc.t("Start the day now. The rest of the night still brings its income and summoning."))
	phase_btn.mouse_exited.connect(func(): hover_text = "")
	pill_row.add_child(phase_btn)
	bell_strip = HBoxContainer.new()
	bell_strip.name = "BellEscort"
	bell_strip.hide()
	pill_row.add_child(bell_strip)
	for slot in sp.invasions.BELL_LIMIT:
		var guard := Kit.refine_hud_button(Kit.small_button("", 36, 36), false, 4)
		guard.add_theme_constant_override("icon_max_width", 28)
		guard.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		guard.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		guard.focus_mode = Control.FOCUS_ALL
		guard.pressed.connect(_focus_guard.bind(slot))
		guard.draw.connect(_draw_guard_studs.bind(guard, slot))
		bell_strip.add_child(guard)
		bell_buttons.append(guard)
	dawn_trial_btn = Kit.refine_hud_button(Kit.small_button("", 0, 30))
	dawn_trial_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dawn_trial_btn.toggle_mode = true
	dawn_trial_btn.toggled.connect(func(on: bool):
		if not sp.dawn_requested and sp.invasions.set_dawn_trial(on):
			_refresh_dawn_trial())
	dawn_trial_btn.mouse_entered.connect(func():
		hover_text = Loc.t("An optional risk before dawn. The elite invader has 75% more health. Win to add one level to the offered runes (max III).")
		if sp.invasions.dawn_trial_flanks():
			hover_text += "\n" + Loc.t("The elite takes a separate route, marked on the map.")
		else:
			hover_text += "\n" + Loc.t("No separate route here: the elite stays with the main wave."))
	dawn_trial_btn.mouse_exited.connect(func(): hover_text = "")
	dawn_trial_btn.visible = false
	pill_row.add_child(dawn_trial_btn)
	dawn_trial_focus_btn = Kit.refine_hud_button(Kit.small_button(Loc.t("Find elite route"), 168, 30))
	dawn_trial_focus_btn.visible = false
	dawn_trial_focus_btn.pressed.connect(_focus_threat_route)
	layer.add_child(dawn_trial_focus_btn)
	speed_btn = Kit.refine_hud_button(Kit.small_button("×1", 36, 30))
	speed_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	speed_btn.pressed.connect(_toggle_speed)
	speed_btn.mouse_entered.connect(func(): hover_text = Loc.t("Game speed ×1 / ×2 [Tab]"))
	speed_btn.mouse_exited.connect(func(): hover_text = "")
	pill_row.add_child(speed_btn)
	forecast_label = UI.label("", 13, Color("ffcfab"))
	forecast_label.position = Vector2(324, 112)
	forecast_label.size = Vector2(632, 20)
	forecast_label.mouse_filter = Control.MOUSE_FILTER_PASS
	forecast_label.mouse_entered.connect(func(): hover_text = forecast_label.text)
	forecast_label.mouse_exited.connect(func(): hover_text = "")
	forecast_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	forecast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	forecast_label.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.06))
	forecast_label.add_theme_constant_override("outline_size", 4)
	layer.add_child(forecast_label)
	rule_chip = Kit.small_button("", 0, 26)
	rule_chip.position = Vector2(1052, 46)
	rule_chip.alignment = HORIZONTAL_ALIGNMENT_LEFT
	rule_chip.add_theme_color_override("font_color", Color("c9f6fb"))
	rule_chip.visible = false
	rule_chip.pressed.connect(_jump_to_rule)
	layer.add_child(rule_chip)
	boss_bar = Control.new()
	boss_bar.position = Vector2(390, 133)
	boss_bar.size = Vector2(500, 14)
	boss_bar.visible = false
	boss_bar.draw.connect(_draw_boss_bar)
	layer.add_child(boss_bar)
	boss_label = UI.label("", 14, Color(1.0, 0.75, 0.6))
	boss_label.position = Vector2(390, 112)
	boss_label.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.06))
	boss_label.add_theme_constant_override("outline_size", 4)
	boss_label.size = Vector2(500, 18)
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(boss_label)
	boss_focus = Button.new()
	boss_focus.name = "LocateBoss"
	boss_focus.flat = true
	boss_focus.focus_mode = Control.FOCUS_NONE
	boss_focus.position = Vector2(-54, -28)
	boss_focus.size = Vector2(617, 46)
	boss_focus.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for style in ["normal", "hover", "pressed"]:
		boss_focus.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	boss_focus.pressed.connect(_focus_boss)
	boss_bar.add_child(boss_focus)
	boss_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_warning = Kit.refine_hud_button(Kit.small_button("", 0, 25))
	boss_warning.visible = false
	boss_warning.add_theme_color_override("font_color", Color("ffd2a2"))
	boss_warning.pressed.connect(_focus_boss_warning)
	boss_warning.tooltip_text = Loc.t("Click to view the danger zone")
	layer.add_child(boss_warning)
	second_warning = Kit.refine_hud_button(Kit.small_button("", 0, 25))
	second_warning.visible = false
	second_warning.add_theme_color_override("font_color", Color("9cdfff"))
	second_warning.pressed.connect(_focus_boss_warning.bind(1))
	layer.add_child(second_warning)
	for warning in [boss_warning, second_warning]:
		warning.draw.connect(_draw_warning_clock.bind(warning))
	banner = UI.label("", 17, UI.GOLD)
	Kit.pixel(banner, 16)
	banner.add_theme_stylebox_override("normal", Kit.box(Color(0.04, 0.04, 0.09, 0.72), Color(Kit.GOLD, 0.35), 10, 12))
	banner.position = Vector2(290, 124)
	banner.custom_minimum_size = Vector2(700, 0)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1))
	banner.add_theme_constant_override("outline_size", 6)
	layer.add_child(banner)
	modal_dim = ColorRect.new()
	modal_dim.color = Color(0.03, 0.03, 0.08, 0.55)
	modal_dim.size = Vector2(1280, 720)
	modal_dim.visible = false
	modal = PanelContainer.new()
	modal.add_theme_stylebox_override("panel", Kit.ornate(Color("0a141efd"), Kit.BRASS, 16))
	modal.visible = false
	whisper_label = UI.label("", 16, Color("51c8d6"))
	whisper_label.position = Vector2(140, 600)
	whisper_label.size = Vector2(1000, 30)
	whisper_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	whisper_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1))
	whisper_label.add_theme_constant_override("outline_size", 5)
	layer.add_child(whisper_label)
	archive_panel = Kit.panel(10)
	archive_panel.position = Vector2(400, 60)
	archive_panel.visible = false
	layer.add_child(archive_panel)
	archive_label = UI.label("", 14, Color(0.95, 0.92, 1.0))
	archive_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	archive_label.custom_minimum_size = Vector2(480, 0)
	archive_panel.add_child(archive_label)
	# A tactical panel can be read on its first frame, even over an active battle.
	# Keep its ink and text opaque; only its independently animated portraits move.
	roster_panel = PanelContainer.new()
	roster_panel.add_theme_stylebox_override("panel", Kit.ornate(Kit.HUD_INK, Kit.STEEL, 16))
	roster_panel.position = Vector2(154, 113)
	roster_panel.visible = false
	layer.add_child(roster_panel)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 9)
	roster_panel.add_child(rv)
	var rt := HBoxContainer.new()
	rv.add_child(rt)
	var heading := Kit.header(Loc.t("Creatures  [U]"))
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt.add_child(heading)
	var close_roster := Kit.small_button(Loc.t("Close"), 112, 28)
	close_roster.focus_mode = Control.FOCUS_NONE
	close_roster.pressed.connect(func(): roster_panel.hide())
	rt.add_child(close_roster)
	var roster_columns := HBoxContainer.new()
	roster_columns.add_theme_constant_override("separation", 16)
	rv.add_child(roster_columns)
	var rs := ScrollContainer.new()
	rs.custom_minimum_size = Vector2(276, 434)
	rs.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	roster_columns.add_child(rs)
	roster_box = VBoxContainer.new()
	roster_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roster_box.add_theme_constant_override("separation", 4)
	rs.add_child(roster_box)
	var detail := VBoxContainer.new()
	detail.add_theme_constant_override("separation", 8)
	roster_columns.add_child(detail)
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 7)
	detail.add_child(tab_row)
	for id in ["overview", "gear", "evolution"]:
		var tab := Kit.refine_hud_button(Kit.small_button(Loc.t({"overview": "Roster overview", "gear": "Equipment", "evolution": "Evolution"}[id]), 0, 34))
		tab.name = "RosterTab_" + id
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.toggle_mode = true
		tab.focus_mode = Control.FOCUS_NONE
		tab.pressed.connect(_select_roster_tab.bind(id))
		roster_tabs[id] = tab
		tab_row.add_child(tab)
	roster_card_scroll = ScrollContainer.new()
	roster_card_scroll.custom_minimum_size = Vector2(620, 392)
	roster_card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail.add_child(roster_card_scroll)
	roster_card = VBoxContainer.new()
	roster_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roster_card.add_theme_constant_override("separation", 8)
	roster_card_scroll.add_child(roster_card)
	var story_canvas := CanvasLayer.new()
	story_canvas.layer = 5
	add_child(story_canvas)
	story_layer = Control.new()
	story_layer.size = Vector2(1280, 720)
	story_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	story_layer.visible = false
	story_layer.gui_input.connect(_on_story_click)
	story_canvas.add_child(modal_dim)
	story_canvas.add_child(modal)
	story_canvas.add_child(story_layer)
	pause_panel = Control.new()
	pause_panel.size = Vector2(1280, 720)
	pause_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_panel.visible = false
	story_canvas.add_child(pause_panel)
	var pdim := ColorRect.new()
	pdim.color = Color(0.03, 0.03, 0.08, 0.7)
	pdim.size = Vector2(1280, 720)
	pause_panel.add_child(pdim)
	var pp := Kit.ornate_panel(16)
	pp.add_theme_stylebox_override("panel", Kit.hud_frame(18))
	pp.name = "PauseWindow"
	pause_panel.add_child(pp)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 10)
	pp.add_child(pv)
	pv.add_child(UI.label(Loc.t(BOSS_DUELS.get(drill_mode, DRILLS.get(drill_mode))[0] if practice else "Pause"), 22, Kit.BRASS))
	var b1 := UI.primary(Loc.t("Continue"), Vector2(300, 46))
	b1.name = "ResumePlay"
	b1.pressed.connect(_toggle_pause_menu)
	pv.add_child(b1)
	var b2 := Kit.small_button(Loc.t("Settings"), 300, 40)
	b2.pressed.connect(_open_settings)
	pv.add_child(b2)
	var b3 := Kit.small_button(Loc.t("Return to menu" if practice else "Save and exit to menu"), 300, 40)
	b3.name = "LeaveRun"
	b3.pressed.connect(_save_and_exit)
	pv.add_child(b3)
	var b5 := Kit.small_button(Loc.t("How to play"), 300, 40)
	b5.pressed.connect(func():
		_toggle_pause_menu()
		_show_howto())
	pv.add_child(b5)
	var b4 := Kit.small_button(Loc.t("Repeat duel" if practice else "Restart the run (counts as a loss)"), 300, 40)
	b4.pressed.connect(_restart)
	pv.add_child(b4)
	if practice:
		pv.add_child(UI.label(Loc.t("Choose a duel to restart"), 14, Kit.BRASS))
		var teams := GridContainer.new()
		teams.columns = 3
		teams.add_theme_constant_override("h_separation", 8)
		teams.add_theme_constant_override("v_separation", 8)
		pv.add_child(teams)
		for mode in DRILLS.keys() + BOSS_DUELS.keys():
			var preset: Array = BOSS_DUELS.get(mode, DRILLS.get(mode))
			var swap := Kit.small_button(Loc.t(preset[0]), 214, 48)
			swap.name = "Drill_" + mode
			swap.disabled = mode == drill_mode
			swap.focus_mode = Control.FOCUS_ALL
			swap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			swap.add_theme_font_size_override("font_size", 15)
			swap.icon = Kit.face(preset[1])
			swap.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
			swap.add_theme_constant_override("icon_max_width", 34)
			swap.pressed.connect(_switch_drill.bind(mode))
			teams.add_child(swap)
	var keys := UI.label(Loc.t("Build from the bottom dock. Click a machine for runes or summoning.") + "\n" +
		Loc.t("Network [%s] · creatures [%s] · runes [%s]") %
		[Keys.label(Keys.key_of("network")), Keys.label(Keys.key_of("creatures")), Keys.label(Keys.key_of("runes"))] + "\n" +
		Loc.t("Space: pause · wheel: zoom · drag or arrows: move · Home: the Core"), 12, UI.MUTED)
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(keys)
	for action in [b1, b2, b3, b4, b5]:
		Kit.refine_hud_button(action, action == b1)
		action.focus_mode = Control.FOCUS_ALL
		action.add_theme_font_size_override("font_size", 16)
	pp.minimum_size_changed.connect(func():
		pp.reset_size()
		pp.position = ((Vector2(1280, 720) - pp.size) * 0.5).floor())
	_build_howto(story_canvas)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.03, 0.08, 0.55)
	dim.size = Vector2(1280, 720)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	story_layer.add_child(dim)
	var sp_panel := Kit.ornate_panel(16)
	story_panel = sp_panel
	sp_panel.position = Vector2(220, 420)
	sp_panel.custom_minimum_size = Vector2(840, 0)
	sp_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	story_layer.add_child(sp_panel)
	story_box = VBoxContainer.new()
	story_box.add_theme_constant_override("separation", 8)
	sp_panel.add_child(story_box)
	offer_box = VBoxContainer.new()
	offer_box.position = Vector2(860, 420)
	offer_box.add_theme_constant_override("separation", 6)
	layer.add_child(offer_box)
	info = UI.label("", 12, UI.MUTED)
	info.position = Vector2(12, 44)
	info.size = Vector2(1120, 18)
	layer.add_child(info)
	tip = UI.label("", 14, Color(0.95, 0.92, 1.0))
	tip.add_theme_stylebox_override("normal", Kit.box(Color(0.07, 0.05, 0.09, 0.96), Color(0.5, 0.38, 0.65), 4, 9))
	tip.visible = false
	layer.add_child(tip)


const ROMAN := ["", "I", "II", "III"]


func rune_label(rid: int) -> String:
	var r: Dictionary = sp.state.runes[rid]
	return "%s %s" % [Loc.t(str(Reg.get_def(str(r["rune"]))["name"])), ROMAN[int(r["level"])]]


func rune_desc(rune_id: String, level: int) -> String:
	var d := Reg.get_def(rune_id)
	var v: float = sp.runes.lv(rune_id, level)
	var vs := str(snappedf(v, 0.1)).trim_suffix(".0")
	return Loc.t(str(d["desc"])) % vs + "\n" + Loc.t("Fits: %s.") % sp.runes.fits_text(rune_id) + "\n" + Loc.t("Mana: %s per second") % str(snappedf(sp.runes.rune_mana(rune_id, level), 0.1))


func socket_rune_preview(uid: int, rune_id: String, level: int) -> String:
	var details := rune_desc(rune_id, level)
	var structure := str(sp.state.organs.get(uid, {}).get("def", ""))
	if structure != "organ.heart":
		return details
	var effect := ""
	match rune_id:
		"rune.fire":
			effect = Loc.t("The Core's shots burn the enemies they hit.")
		"rune.ice":
			effect = Loc.t("The Core's shots slow the enemies they hit.")
		"rune.lightning":
			effect = Loc.t("The Core's shots also strike enemies clustered near the target.")
	return details if effect.is_empty() else effect + "\n" + details


## Any structure: rune sockets (with recipe preview), and summoning for a Gate.
func _open_breeding(uid: int) -> void:
	_open_structure(uid)


## Design 5.8: the Altar of Sacrifice's button and what the Parasite Heart is copying.
func _risky_rows(uid: int) -> void:
	var d := Reg.get_def(str(sp.state.organs[uid]["def"]))
	if d.has("sacrifice"):
		var v: int = sp.creatures.sacrifice_target(uid)
		if v < 0:
			breed_box.add_child(UI.label(Loc.t("No creature of yours stands beside the altar."), 12, UI.MUTED))
		else:
			var vname := Loc.t(str(Reg.get_def(str(sp.state.units[v]["def"]))["name"]))
			var sb := Kit.small_button(Loc.t("Give up %s: %s") % [vname, _cost_text(sp.creatures.sacrifice_gain(uid, v))], 330, 30)
			sb.pressed.connect(func():
				if sp.creatures.sacrifice(uid):
					_open_structure(uid))
			breed_box.add_child(sb)
	if d.has("fusion"):
		var pair: Array = sp.creatures.fusion_pair(uid)
		if pair.is_empty():
			breed_box.add_child(UI.label(Loc.t("Bring two creatures of different lines within 3 cells to fuse them."), 12, UI.MUTED))
		else:
			var na := Loc.t(str(Reg.get_def(str(sp.state.units[pair[0]]["def"]))["name"]))
			var nb := Loc.t(str(Reg.get_def(str(sp.state.units[pair[1]]["def"]))["name"]))
			var fb := Kit.small_button(Loc.t("Fuse %s with %s · %s") % [na, nb, _cost_text(sp.creatures.fusion_cost(uid))], 360, 30)
			fb.disabled = not sp.economy.can_afford(sp.creatures.fusion_cost(uid))
			fb.pressed.connect(func():
				if sp.creatures.fuse(uid) >= 0:
					_open_structure(uid))
			breed_box.add_child(fb)
	if d.has("void"):
		var per := int(d["void"]["period"])
		var nxt := (int(sp.state.wave) / per + 1) * per
		breed_box.add_child(UI.label(Loc.t("Next pull from the void: wave %d.") % nxt, 12, Color(0.8, 0.65, 1.0)))
	if d.has("symbiont"):
		var fed: Array = sp.economy.neighbours(uid)
		breed_box.add_child(UI.label(Loc.t("Structures it feeds and strengthens: %d.") % fed.size(), 12, UI.MUTED))
	if d.has("soul_well"):
		breed_box.add_child(UI.label(Loc.t("Creatures resting nearby: %d of %d.") % [mini(sp.economy.souls_near(uid, float(d["soul_well"]["radius"])), int(d["soul_well"]["cap"])), int(d["soul_well"]["cap"])], 12, UI.MUTED))
	if d.has("spore_harvest"):
		breed_box.add_child(UI.label(Loc.t("Spores within reach: %d.") % sp.economy.spore_cells(uid, float(d["spore_harvest"]["radius"])), 12, UI.MUTED))
	if float(d.get("furnace", 0.0)) > 0.0:
		breed_box.add_child(UI.label(Loc.t("Every Gate and nest summons %d%% faster while it burns.") % int(round(float(d["furnace"]) * 100.0)), 12, UI.MUTED))
	if float(d.get("parasite", 0.0)) > 0.0:
		var pc: Dictionary = sp.economy.parasite_copy(uid)
		breed_box.add_child(UI.label(Loc.t("Copies now: %s") % _cost_text(pc) if not pc.is_empty() else Loc.t("Nothing beside it to copy: it only eats."), 12, Color(1.0, 0.7, 0.6) if pc.is_empty() else UI.MUTED))


## Design 5.2: level, seam, forge progress and the "Strengthen with ore" button of a structure.
func _strengthen_rows(uid: int) -> void:
	var o: Dictionary = sp.state.organs[uid]
	var d := Reg.get_def(str(o["def"]))
	var lv: int = int(o.get("level", 1))
	var post: bool = str(o["def"]) == "organ.guard_post"
	var drill := bool(d.get("ore_drill", false))
	var info := Loc.t("Level %d of 3") % lv if post or drill else Loc.t("Level %d of 3 · output ×%s") % [lv, str(Defs.ORE["level_mult"][lv - 1])]
	if d.has("turret"):
		var current: float = sp.economy.turret_damage(uid)
		var next: float = sp.economy.turret_damage(uid, lv + 1)
		var shot := "%.2f" % current if lv == 3 else "%.2f → %.2f" % [current, next]
		info += "\n" + Loc.t("Damage per shot: %s") % shot
	if str(o["def"]) == "organ.heart" and lv < 3:
		var hp_factor: float = float(Defs.ORE["level_hp"][lv]) / float(Defs.ORE["level_hp"][lv - 1])
		var health_delta := roundi(float(o["max_hp"]) * (hp_factor - 1.0))
		var mana_delta: float = float(d.get("produces", {}).get("resource.energy", 0.0)) * (float(Defs.ORE["level_mult"][lv]) - float(Defs.ORE["level_mult"][lv - 1]))
		info += "\n" + Loc.t("Upgrade: +%d max HP · +%s mana/s") % [health_delta, _drill_rate_string(mana_delta)]
	if post:
		var ri: int = sp.creatures.hall_at(sp.organs.cells_of(uid)[0])
		if ri < 0 or ri == sp.state.grid.heart_room:
			info += "\n" + Loc.t("Fortification only works in halls outside the Core.")
		else:
			var current := int(round(float(Defs.OUTPOST_GUARD[lv - 1]) * 100.0))
			var next := int(round(float(Defs.OUTPOST_GUARD[mini(lv, 2)]) * 100.0))
			var guard := "0%" if current == 0 else "−%d%%" % current
			if lv < 3:
				guard += " → −%d%%" % next
			info += "\n" + Loc.t("Garrison · damage taken: %s") % guard
			info += "\n" + Loc.t("Only the strongest active post counts.")
			if sp.halls.salvage_enabled():
				info += "\n" + Loc.t("Level II+: ore for garrison kills.")
	if bool(d.get("rune_forge", false)):
		info += "\n" + Loc.t("Next rune: %d%% · costs %s") % [int(100.0 * float(o.get("forge_t", 0.0)) / float(Defs.ORE["forge_period"])), _cost_text(Defs.ORE["forge_cost"])]
	var cap := roundi(float(o.max_hp))
	if lv < 3:
		var next_cap := roundi(float(o.max_hp) * float(Defs.ORE.level_hp[lv]) / float(Defs.ORE.level_hp[lv - 1]))
		info += "\n" + Loc.t("Max HP  %d → %d") % [cap, next_cap]
	else:
		info += "\n" + Loc.t("Max HP  %d · Fully upgraded") % cap
	var summary := UI.label(info, 12, UI.MUTED)
	summary.name = "UpgradePreview"
	breed_box.add_child(summary)
	if drill:
		drill_details = UI.label("", 12, Kit.CYAN)
		breed_box.add_child(drill_details)
		_refresh_drill_details()
	var chk: Dictionary = sp.organs.can_upgrade(uid)
	if str(chk["reason"]) == "max":
		return
	var cost: Dictionary = Defs.ORE["upgrade"][lv]
	var ub := Kit.small_button(Loc.t("Strengthen to level %d · %s") % [lv + 1, _cost_text(cost)], 300, 30)
	ub.disabled = not bool(chk["ok"])
	ub.pressed.connect(func():
		if sp.organs.upgrade(uid):
			_open_structure(uid))
	var tip := Loc.t("Output ×%s, health ×%s. Deep ore comes from Deep Drills on the seams in the far halls.") % [str(Defs.ORE["level_mult"][lv]), str(Defs.ORE["level_hp"][lv])]
	if drill:
		tip = Loc.t("Mines faster but does not add ore to the vein. Health ×%s.") % str(Defs.ORE["level_hp"][lv])
	elif post:
		tip = Loc.t("Health ×%s. Ore comes from Deep Drills in the far halls.") % str(Defs.ORE["level_hp"][lv])
	ub.mouse_entered.connect(func(): hover_text = tip)
	ub.mouse_exited.connect(func(): hover_text = "")
	ub.name = "Strengthen"
	ub.focus_entered.connect(func(): hover_text = tip)
	ub.focus_exited.connect(func(): hover_text = "")
	breed_box.add_child(ub)
	upgrade_cost = cost
	upgrade_shortfall = UI.label("", 12, Color("ffa58a"))
	upgrade_shortfall.name = "UpgradeShortfall"
	breed_box.add_child(upgrade_shortfall)
	_update_shortfall()


func _shortfall(cost: Dictionary) -> String:
	var deficit := {}
	for key in cost:
		var missing := float(cost[key]) - float(sp.economy.amount(key))
		if missing > 0.0001:
			deficit[key] = ceilf(missing * 10.0) / 10.0
	return "" if deficit.is_empty() else Loc.t("Need %s more") % _cost_text(deficit)


func _update_shortfall() -> void:
	if not is_instance_valid(upgrade_shortfall):
		return
	var shortfall := _shortfall(upgrade_cost)
	upgrade_shortfall.visible = not shortfall.is_empty()
	upgrade_shortfall.text = shortfall


func _open_structure(uid: int) -> void:
	if view.selected_uid != uid:
		summon_index = 0
		shown_queue = []
		breed_scroll.scroll_vertical = 0
	view.selected_uid = uid
	upgrade_shortfall = null
	summon_eta = null
	drill_details = null
	breed_panel.visible = uid >= 0
	for ch in breed_box.get_children():
		breed_box.remove_child(ch)
		ch.queue_free()
	if uid < 0:
		return
	var o: Dictionary = sp.state.organs[uid]
	var heading := HBoxContainer.new()
	var portrait := TextureRect.new()
	portrait.texture = Kit.tex(o.def)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.custom_minimum_size = Vector2(36, 36)
	heading.add_child(portrait)
	var caption := Kit.header(Loc.t(str(Reg.get_def(str(o["def"]))["name"])))
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	heading.add_child(caption)
	breed_box.add_child(heading)
	if not bool(o["connected"]):
		breed_box.add_child(UI.label(Loc.t("Not joined to the Core's network: it sleeps."), 13, Color(1.0, 0.62, 0.5)))
		var jb := Kit.small_button(Loc.t("Carve a channel to the Core"), 260, 30)
		jb.pressed.connect(func():
			if sp.organs.join_structure(uid):
				_open_structure(uid)
			else:
				_show_banner(Loc.t("Not enough essence for the whole channel, or no path.")))
		breed_box.add_child(jb)
	_strengthen_rows(uid)
	_risky_rows(uid)
	var slots: int = sp.runes.slots(uid)
	if slots > 0:
		var skind: String = sp.runes.socket_kind(uid)   # Design 6.6
		breed_box.add_child(UI.label(Loc.t("Rune sockets: %d of %d · aura %d cells") % [(o.get("runes", []) as Array).size(), slots, int(sp.runes.aura_radius(uid))] + "\n" + Loc.t(str(SOCKET_HINT[skind])), 12, UI.MUTED))
		if str(o["def"]) == "organ.heart":
			var shot_note := UI.label(Loc.t("The Core shoots nearby enemies. Fire, Ice and Lightning change those shots."), 12, Kit.CYAN)
			shot_note.custom_minimum_size.x = 330
			shot_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			breed_box.add_child(shot_note)
		for rid in o.get("runes", []):
			var row := HBoxContainer.new()
			var active: bool = bool(sp.state.runes[rid]["active"])
			var ic := Kit.rune_icon(str(sp.state.runes[rid]["rune"]), 2)
			ic.modulate = Color.WHITE if active else Color(1, 1, 1, 0.4)
			row.add_child(ic)
			var l := UI.label(rune_label(rid) + ("" if active else "  " + Loc.t("(no mana)")), 13, Color("e4d8ff") if active else UI.MUTED)
			l.custom_minimum_size = Vector2(192, 0)
			l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(l)
			var rm := Kit.small_button(Loc.t("Take out"), 84, 26)
			rm.add_theme_font_size_override("font_size", 12)
			var rr: int = rid
			rm.pressed.connect(func():
				sp.runes.unsocket(rr)
				_open_structure(uid))
			row.add_child(rm)
			breed_box.add_child(row)
		var free: Array = sp.runes.free_runes()
		if not free.is_empty() and (o.get("runes", []) as Array).size() < slots:
			breed_box.add_child(UI.label(Loc.t("Set a rune:"), 12, UI.MUTED))
			var grid := GridContainer.new()
			grid.columns = 2
			var elsewhere := 0
			for rid in free:
				var ok: Dictionary = sp.runes.can_socket(rid, uid)
				if not (Defs.RUNE_SOCKETS[skind] as Array).has(str(sp.state.runes[rid]["rune"])):
					elsewhere += 1   # Design 6.6: runes that do not work here are not offered here
					continue
				var b := Kit.small_button(rune_label(rid), 150, 34)
				b.add_theme_font_size_override("font_size", 12)
				b.set_meta("socket_rune", int(rid))
				Kit.rune_on_button(b, str(sp.state.runes[rid]["rune"]))
				b.disabled = not ok["ok"]
				var r2: int = rid
				b.pressed.connect(func():
					sp.runes.socket(r2, uid)
					_open_structure(uid))
				var rr2: Dictionary = sp.state.runes[rid]
				var tip := socket_rune_preview(uid, str(rr2["rune"]), int(rr2["level"]))
				var pv: Dictionary = sp.runes.preview(rid, uid) if ok.ok else {"recipes": []}
				var cell := VBoxContainer.new()
				cell.custom_minimum_size.x = 158
				b.focus_mode = Control.FOCUS_ALL
				b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				cell.add_child(b)
				if not (pv["recipes"] as Array).is_empty():
					var names: Array = []
					for rc in pv["recipes"]:
						names.append(Loc.t(str(Defs.RECIPES[rc]["name"])))
					tip += "\n" + Loc.t("Fusion here: %s") % ", ".join(names)
					for rc in pv.recipes:
						tip += "\n" + Loc.t(str(Defs.RECIPES[rc].desc))
					var pair := UI.label("+ " + ", ".join(names), 12, Kit.VERDIGRIS)
					pair.name = "RuneFusion"
					pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
					pair.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					pair.custom_minimum_size.x = 154
					cell.add_child(pair)
				if ok.has("warn"):
					tip += "\n" + Loc.t(str(ok["warn"]))
				if not ok["ok"]:
					tip += "\n" + (Loc.t(str(ok["reason"])) % str(ok["arg"]) if ok.has("arg") else Loc.t(str(ok["reason"])))
				b.mouse_entered.connect(func(): hover_text = tip)
				b.mouse_exited.connect(func(): hover_text = "")
				b.focus_entered.connect(func(): hover_text = tip)
				b.focus_exited.connect(func(): hover_text = "")
				grid.add_child(cell)
			breed_box.add_child(grid)
			if elsewhere > 0:
				breed_box.add_child(UI.label(Loc.t("Runes in the bag that work elsewhere: %d.") % elsewhere, 11, UI.MUTED))
	var od := Reg.get_def(str(o["def"]))
	if not bool(od.get("summoner", false)):
		return
	breed_box.add_child(Kit.header(Loc.t("Summoning Gate: call a creature") if str(o["def"]) == "organ.incubator" else Loc.t("%s: call a creature") % Loc.t(str(od["name"]))))
	summon_eta = _roster_label("", 12, Kit.CYAN)
	breed_box.add_child(summon_eta)
	_queue_controls(uid)
	_refresh_summon_eta()
	breed_box.add_child(UI.label(Loc.t("Right-click a creature: the traits of its line"), 11, UI.MUTED))
	var sg := GridContainer.new()
	sg.columns = 2
	sg.add_theme_constant_override("h_separation", 6)
	sg.add_theme_constant_override("v_separation", 4)
	breed_box.add_child(sg)
	var teasers := 0
	var hidden := 0
	var elsewhere: Array = []
	for id in BREEDABLE:
		var d := Reg.get_def(id)
		if not sp.creatures.summons_here(str(o["def"]), id):
			if d.has("home") and not _closed(id):
				elsewhere.append(id)
			continue
		var closed_now: bool = _closed(id)
		var locked: bool = closed_now or (d.has("unlock") and sp.state.phase != "sandbox" and not (sp.state.mods.get("species", []) as Array).has(id))
		if locked:   # a couple of silhouettes as a goal; the rest stays a surprise
			teasers += 1
			if teasers > 2:
				hidden += 1
				continue
		var status := _cost_text(sp.creatures.summon_cost(uid, id)) if not locked else Loc.t("locked")
		if locked and id == "species.devourer":
			status = Loc.t("Win a run")
		var b := Kit.small_button("%s\n%s" % [Loc.t(str(d["name"])), status], 186, 48)
		b.add_theme_font_size_override("font_size", 13)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		var st := Kit.face(id)
		if st != null:
			b.icon = st
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", 32)
		b.set_meta("summon_species", id)
		b.pressed.connect(func():
			if sp.creatures.queue_breed(uid, id):
				_refresh_summon_eta()
			else:
				var reason: Dictionary = sp.creatures.can_breed(uid, id)
				var msg := Loc.t(reason.reason)
				_show_banner(msg % Loc.t(reason.arg) if reason.has("arg") else msg))
		b.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
				_open_genes(id))
		tip_bind(b, id, uid)
		if locked:
			b.disabled = true   # a teaser: what rooting that biome will open
			b.modulate = Color(0.6, 0.58, 0.7)
			if closed_now and id == "species.devourer":
				b.mouse_entered.connect(func(): hover_text = Loc.t("Win a whole run (including its boss), then summon the Skeleton Warrior at a Gate in the next run. A single wave does not count.") + "\n" + Loc.t(str(d["desc"])))
			elif closed_now:
				b.mouse_entered.connect(func(): hover_text = _open_hint(id) + "\n" + Loc.t(str(d["desc"])))
			else:
				b.mouse_entered.connect(func(): hover_text = Loc.t("Opens when a sprout takes root in %s.") % Loc.t(str(Defs.BIOMES[str(d["unlock"])]["name"])) + "\n" + Loc.t(str(d["desc"])))
		sg.add_child(b)
	if hidden > 0:
		breed_box.add_child(UI.label(Loc.t("%d more creatures wait in the deep.") % hidden, 12, UI.MUTED))
	# Design 5.4: lines this summoner cannot call, and which nest does
	var homes := {}
	for id in elsewhere:
		var hd := str(Reg.get_def(id)["home"])
		if not homes.has(hd):
			homes[hd] = []
		(homes[hd] as Array).append(Loc.t(str(Reg.get_def(id)["name"])))
	for hd in homes:
		var hl := UI.label(Loc.t("%s calls: %s") % [Loc.t(str(Reg.get_def(hd)["name"])), ", ".join(homes[hd])], 11, UI.MUTED)
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hl.custom_minimum_size = Vector2(330, 0)
		breed_box.add_child(hl)


const HALL_KIND_NAMES := {"vein": "hall of veins", "crypt": "crypt", "shrine": "shrine", "trap": "trap hall", "vault": "vault"}

const HALL_TIPS := {
	"vein": "Hall of veins: claimed, it gives +%s essence per second.",
	"crypt": "Crypt: a Soul Cauldron standing here works %s times faster.",
	"shrine": "Shrine: the first time you claim it, it gives you a level II rune.",
	"trap": "Old EDEN machinery: claimed, it hits invaders in this hall every few seconds.",
	"vault": "Vault: claim it to take the relic inside, but its guardian will wake up.",
}

## Design 4.4: relic icons and the omen chip in the top strip (rebuilt only when something changes).
func _refresh_relics() -> void:
	var key: int = (sp.state.relics as Array).size() * 100 + (1 if str(sp.state.omen) != "" else 0)
	if key == relic_seen or relic_row == null:
		return
	relic_seen = key
	for ch in relic_row.get_children():
		relic_row.remove_child(ch)
		ch.queue_free()
	if str(sp.state.omen) != "":
		var od: Dictionary = Defs.OMENS[str(sp.state.omen)]
		var ob := Kit.refine_hud_button(Kit.small_button("☾", 30, 28))
		ob.add_theme_font_size_override("font_size", 12)
		ob.add_theme_color_override("font_color", Color("ff8a8a"))
		ob.focus_mode = Control.FOCUS_NONE
		var otip: String = Loc.t("Omen over this sprout: %s") % Loc.t(str(od["name"])) + "\n" + Loc.t(str(od["desc"]))
		ob.mouse_entered.connect(func(): hover_text = otip)
		ob.mouse_exited.connect(func(): hover_text = "")
		relic_row.add_child(ob)
	var more_lines: Array[String] = []
	for i in (sp.state.relics as Array).size():
		var rid: String = str(sp.state.relics[i])
		var rd: Dictionary = Defs.RELICS[str(rid)]
		if i >= 4:
			more_lines.append(Loc.t("Relic: %s") % Loc.t(str(rd["name"])) + "\n" + Loc.t(str(rd["desc"])))
			continue
		var tr := TextureRect.new()
		tr.texture = Kit.tex(str(rd["icon"]))
		tr.custom_minimum_size = Vector2(28, 28)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.mouse_filter = Control.MOUSE_FILTER_STOP
		var rtip: String = Loc.t("Relic: %s") % Loc.t(str(rd["name"])) + "\n" + Loc.t(str(rd["desc"]))
		tr.mouse_entered.connect(func(): hover_text = rtip)
		tr.mouse_exited.connect(func(): hover_text = "")
		var fr := PanelContainer.new()
		fr.add_theme_stylebox_override("panel", Kit.flat(Kit.HUD_INK, Kit.HUD_EDGE, 1, 2))
		fr.add_child(tr)
		relic_row.add_child(fr)
	if not more_lines.is_empty():
		var more := Kit.refine_hud_button(Kit.small_button("+%d" % more_lines.size(), 30, 28))
		var more_tip := "\n\n".join(more_lines)
		more.mouse_entered.connect(func(): hover_text = more_tip)
		more.mouse_exited.connect(func(): hover_text = "")
		relic_row.add_child(more)


## Design 4.3: what this hall is and whether it is yours. A hall is claimed while one of your structures stands in it.
func _hall_tip(c: Vector2i) -> String:
	var ri: int = sp.state.grid.room[sp.state.grid.idx(c)]
	if ri < 0:
		return ""
	var posted: int = sp.creatures.garrison(ri).size()
	var gar := Loc.t("Garrison: %d of %d creatures. They fight only in this hall.") % [posted, sp.creatures.capacity(ri)]
	if view.is_interception_post(ri):
		var hint := Loc.t("Empty interception post: select a creature, then click this hall.") if posted == 0 else Loc.t("Interception post staffed. This hall is on the expected route.")
		gar = hint + "\n" + gar
	if ri == sp.state.grid.heart_room:
		gar += "\n" + Loc.t("The Core's hall: few defenders fit here and no Gates or nests. Stop the Order in the halls before it.")
	var fort: int = sp.halls.fortification_level(ri)
	if fort > 1:
		gar += "\n" + Loc.t("Fortified hall: local garrison takes %d%% less damage from invader strikes.") % int(round(float(Defs.OUTPOST_GUARD[fort - 1]) * 100.0))
	var brief := view.hall_route_brief(ri)
	if not brief.is_empty():
		gar += "\n" + brief
	var k: String = sp.halls.kind(ri)
	if not HALL_TIPS.has(k):
		return gar
	var arg := str(Defs.HALLS["vein_rate"]) if k == "vein" else (str(Defs.HALLS["crypt_digest"]) if k == "crypt" else "")
	var line: String = Loc.t(HALL_TIPS[k]) % arg if arg != "" else Loc.t(HALL_TIPS[k])
	if k == "shrine" and sp.state.halls_used.has(str(ri)):
		line = Loc.t("Shrine: its rune is already yours.")
	if k == "vault" and sp.state.halls_used.has("v" + str(ri)):
		line = Loc.t("Vault: its relic is already yours.")
	return gar + "\n" + line + "\n" + (Loc.t("This hall is yours.") if sp.halls.is_claimed(ri) else Loc.t("Build any structure here to claim it."))


## Design 4.2: is a structure or creature still closed in this campaign?
## Design 5.5: a machine left out of this sprout's set (until its blueprint is taken).
func _benched(id: String) -> bool:
	return run_mode and sp != null and sp.state != null and (sp.state.mods.get("benched", []) as Array).has(id)


## Dock buttons of benched machines look like closed ones; a taken blueprint lights them up again.
func _refresh_bench() -> void:
	for id in buttons:
		if _closed(str(id)):
			continue
		var b: Button = buttons[id]
		var off := _benched(str(id))
		var missing := ""
		if not off and open_family != "" and family_of.get(id, "") == open_family:
			missing = _shortfall(Reg.get_def(id).get("cost", {}))
		if b.has_meta("shortfall") and b.get_meta("shortfall") == missing and b.disabled == off:
			continue
		b.disabled = off
		b.set_meta("shortfall", missing)
		Kit.build_card_lock(b, off)
		if not missing.is_empty():
			var price := b.get_node("MachinePrice") as Label
			price.text = missing
			price.add_theme_color_override("font_color", Color("ffa58a"))


func _closed(id: String) -> bool:
	return run_mode and campaign != null and not campaign.is_open(id)


func _open_hint(id: String) -> String:
	if sp.state != null and (sp.state.mods.get("benched", []) as Array).has(id):   # Design 5.5: left out of this sprout's set
		return Loc.t("Not in this sprout's set of machines. Its blueprint may turn up among the rewards.")
	var rule: Dictionary = Defs.PROGRESSION.get(id, {})
	var parts: Array = []
	if rule.has("sprouts"):
		parts.append(Loc.t("after %d won runs") % int(rule["sprouts"]))
	if rule.has("rooted"):
		parts.append(Loc.t("when a sprout takes root in %s") % Loc.t(str(Defs.BIOMES[str(rule["rooted"])]["name"])))
	return Loc.t("Not opened yet. Opens %s.") % (" " + Loc.t("or") + " ").join(parts)


func _drill_rate_string(value: float) -> String:
	return str(snappedf(value, 0.01)).trim_suffix(".0").replace(".", Loc.t("."))


func _refresh_drill_details() -> void:
	if not is_instance_valid(drill_details) or not breed_panel.visible:
		return
	var uid: int = view.selected_uid
	if not sp.state.organs.has(uid):
		return
	var left: float = sp.economy.seam_left(uid)
	var sec := Loc.t("/s")
	var message: String = Loc.t("Ore left in the seam: %d") % ceili(left)
	if left <= 0.0:
		message += "\n" + Loc.t("Vein depleted · no ore")
	else:
		var o: Dictionary = sp.state.organs[uid]
		var lv: int = int(o.get("level", 1))
		var current: float = sp.economy.drill_capacity(uid)
		var rated := _drill_rate_string(current) + sec
		if lv < 3:
			rated += " → " + _drill_rate_string(sp.economy.drill_capacity(uid, lv + 1)) + sec
		var issue := ""
		if not bool(o["connected"]):
			issue = Loc.t("No ore · connect to the Core")
		elif str(o["state"]) == "asleep":
			issue = Loc.t("No ore · not enough mana")
		elif not sp.economy.is_working(uid):
			issue = Loc.t("No ore · Drill paused")
		elif sp.economy.amount("resource.ore") >= sp.economy.cap("resource.ore"):
			issue = Loc.t("Stockpile full · mined ore is lost")
		if issue.is_empty():
			message += "\n" + Loc.t("Ore production: %s") % rated
			if sp.state.phase == "prep" and lv < 3:
				var available: float = maxf(0.0, sp.economy.cap("resource.ore") - sp.economy.amount("resource.ore"))
				var horizon: float = maxf(0.0, float(sp.state.phase_t))
				var ceiling: float = minf(available, left)
				var now: float = minf(current * horizon, ceiling)
				var after: float = minf(sp.economy.drill_capacity(uid, lv + 1) * horizon, ceiling)
				message += "\n" + Loc.t("This drill by dawn, if powered: %s → %s ore") % [_drill_rate_string(now), _drill_rate_string(after)]
		else:
			message += "\n" + issue + "\n" + Loc.t("When working: %s") % rated
	if drill_details.text != message:
		drill_details.text = message


func _queue_controls(gate: int) -> void:
	summon_progress = _meter(0, 1, Kit.VERDIGRIS)
	summon_progress.name = "SummonProgress"
	breed_box.add_child(summon_progress)
	summon_row = HBoxContainer.new()
	summon_row.name = "SummonOrders"
	breed_box.add_child(summon_row)
	var previous := Kit.small_button("‹", 30, 34)
	previous.name = "Previous"
	previous.pressed.connect(_move_order.bind(-1))
	summon_row.add_child(previous)
	var face := _roster_portrait("species.bone_crawler", 32)
	face.name = "Portrait"
	summon_row.add_child(face)
	var title := UI.label("", 13, Kit.PAPER)
	title.name = "Order"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	summon_row.add_child(title)
	var next := Kit.small_button("›", 30, 34)
	next.name = "Next"
	next.pressed.connect(_move_order.bind(1))
	summon_row.add_child(next)
	var cancel := Kit.small_button(Loc.t("Cancel"), 88, 34)
	cancel.name = "CancelSummon"
	cancel.add_theme_color_override("font_color", Color("ffb28e"))
	cancel.pressed.connect(_cancel_order.bind(gate))
	summon_row.add_child(cancel)
	summon_refund_line = UI.label("", 13, Kit.BRASS)
	breed_box.add_child(summon_refund_line)


func _move_order(offset: int) -> void:
	summon_index += offset
	_refresh_summon_eta()


func _cancel_order(gate: int) -> void:
	if gate != view.selected_uid:
		return
	var current: Array = sp.state.breeding.get(gate, {}).get("queue", [])
	if current != shown_queue:
		_refresh_summon_eta()
		return
	if sp.creatures.cancel_summon(gate, summon_index):
		_refresh_summon_eta()


func _update_orders(gate: int, queue: Array) -> void:
	summon_row.visible = not queue.is_empty()
	summon_progress.visible = summon_row.visible
	summon_refund_line.visible = summon_row.visible
	if shown_queue != queue:
		if queue.size() < shown_queue.size():
			summon_index = maxi(0, summon_index - (shown_queue.size() - queue.size()))
		shown_queue = queue.duplicate()
	if queue.is_empty():
		summon_index = 0
		return
	summon_index = clampi(summon_index, 0, queue.size() - 1)
	summon_progress.value = sp.creatures.breed_progress(gate)
	summon_row.get_node("Previous").disabled = summon_index == 0
	summon_row.get_node("Next").disabled = summon_index == queue.size() - 1
	var id := str(queue[summon_index])
	summon_row.get_node("Portrait").texture = Kit.face(id)
	var title := "%d/%d  %s" % [summon_index + 1, queue.size(), Loc.t(str(Reg.get_def(id).name))]
	summon_row.get_node("Order").text = title
	summon_row.get_node("Order").tooltip_text = title
	var refund: Dictionary = sp.creatures.summon_refund(gate, summon_index)
	summon_refund_line.text = Loc.t("Refund to storage · %s") % _cost_text(refund) if not refund.is_empty() else Loc.t("Old order · no refund")


func _refresh_summon_eta() -> void:
	if not is_instance_valid(summon_eta) or not breed_panel.visible:
		return
	var gate: int = view.selected_uid
	var queued: Dictionary = sp.state.breeding.get(gate, {})
	var queue: Array = queued.get("queue", [])
	_update_orders(gate, queue)
	var message := Loc.t("No summons queued.")
	if not queue.is_empty():
		var species := str(queue[0])
		var creature := Loc.t(str(Reg.get_def(species)["name"]))
		if not sp.economy.is_working(gate):
			message = Loc.t("Summoning paused: the gate or nest is not working.")
		else:
			var remainder := 1.0 - float(sp.creatures.breed_progress(gate))
			if remainder <= 0.0:
				message = Loc.t("%s is ready but has no free tile to appear.") % creature
			else:
				var seconds := ceilf(remainder * sp.creatures.summon_seconds(gate, species) / maxf(0.01, sp.speed))
				message = Loc.t("Next: %s · ~%d s · queued: %d") % [creature, int(seconds), queue.size()]
	var supply: Dictionary = sp.creatures.muster(gate)
	if not supply.is_empty():
		message += "\n" + Loc.t("Supply %d/%d · next summon ×%s time") % [supply["count"], supply["limit"], str(supply["delay"])]
		summon_eta.mouse_filter = Control.MOUSE_FILTER_PASS
		summon_eta.tooltip_text = Loc.t("+2 per tier above I and per guarded hall with an active Drill. Each excess creature adds 50% to summon time.")
	if summon_eta.text != message:
		summon_eta.text = message


func tip_bind(b: Control, species_id: String, gate: int) -> void:
	b.mouse_entered.connect(func():
		var d := Reg.get_def(species_id)
		var st: Dictionary = d["stats"]
		hover_text = "%s\n%s\n%s\n%s\n%s" % [Loc.t(str(d["desc"])), _role_text(str(d.get("role", ""))),
			Loc.t("Health %d · attack %d · armour %d · speed %.1f") % [int(st["hp"]), int(st["atk"]), int(st["armor"]), float(st["speed"])],
			Loc.t("Arrives in %d s · upkeep %s") % [ceili(sp.creatures.summon_seconds(gate, species_id) / maxf(0.01, sp.speed)), _cost_text({"resource.energy": st["upkeep"]}, true)],
			_forecast_text(species_id)])
	b.mouse_exited.connect(func(): hover_text = "")


## Design 5.6: the role of a line and its synergy, in one line.
func _role_text(role: String) -> String:
	var syn: Dictionary = Defs.SYNERGY
	match role:
		"hunter":
			return Loc.t("Hunter · Pack: +%d%% damage while another hunter fights beside it.") % int(float(syn["pack"]) * 100.0)
		"defender":
			return Loc.t("Defender · Shield wall: creatures beside it take %d%% less damage.") % int(float(syn["shield_wall"]) * 100.0)
		"parasite":
			return Loc.t("Parasite · Sap: its prey takes %d%% more damage from everyone for a few seconds.") % int(float(syn["sapped"]) * 100.0)
		"support":
			return Loc.t("Support · keeps the others standing.")
		"ambusher":
			return Loc.t("Ambusher · strikes first from hiding.")
	return ""


var hover_text := ""



func _forecast_text(species_id: String) -> String:
	var f: Dictionary = sp.genetics.forecast(species_id)
	if f["mutations"].is_empty():
		return Loc.t("Next summons: no traits in this line yet.")
	var parts: Array = []
	for e in f["mutations"]:
		parts.append("%s %d%%" % [Loc.t(str(Reg.get_def(str(e[0]))["name"])), roundi(float(e[1]) * 100.0)])
	var t := Loc.t("Next summons: %s") % ", ".join(parts)
	for e in f["results"]:
		var rd := Reg.get_def(str(e[0]))
		t += "\n" + (Loc.t("Defect risk: %s %d%%") if Reg.kind_of(str(e[0])) == "defect" else Loc.t("Rare trait chance: %s %d%%")) % [Loc.t(str(rd["name"])), roundi(float(e[1]) * 100.0)]
	return t


## Genetics of a line (species strain or organ type): current mutations and what can grow next.
func _open_genes(line: String) -> void:
	gene_line = line
	gene_panel.visible = line != ""
	for ch in gene_box.get_children():
		ch.queue_free()
	if line == "":
		return
	var is_organ := Reg.kind_of(line) == "organ"
	var present: Array = sp.genetics.line_mutations(line)
	gene_box.add_child(Kit.header(Loc.t("Evolution: %s") % Loc.t(str(Reg.get_def(line)["name"]))))
	gene_box.add_child(UI.label(Loc.t("Trait slots: %d of %d") % [present.size(), sp.genetics.slots(line)], 13, UI.MUTED))
	for m in present:
		gene_box.add_child(UI.label("• " + Loc.t(str(Reg.get_def(str(m))["name"])), 13, Color(0.75, 0.55, 1.0)))
	var ids: Array = Reg.ids("mutation")
	for m in ids:
		var md := Reg.get_def(m)
		if not (md["targets"] as Array).has("organ" if is_organ else "species") or present.has(m):
			continue
		var ok: Dictionary = sp.genetics.can_mutate(line, m)
		var b := Kit.small_button("%s  %s" % [Loc.t(str(md["name"])), _cost_text(md["cost"])], 250, 30)
		b.add_theme_font_size_override("font_size", 13)
		b.disabled = not ok["ok"]
		b.pressed.connect(func():
			sp.genetics.mutate(line, m)
			_open_genes(line))
		var desc := str(md.get("organ_desc", md["desc"])) if is_organ else str(md["desc"])
		var drawback := str(md.get("organ_drawback", md["drawback"])) if is_organ else str(md["drawback"])
		var inh := "" if is_organ else "\n" + (Loc.t("Dominant: every summon carries it.") if md["inherit"] == "dominant" else Loc.t("Recessive: half of the summons carry it."))
		var why := "" if ok["ok"] else "\n" + _reason(ok)
		var tip := "%s\n%s %s%s%s" % [Loc.t(desc), Loc.t("Drawback:"), Loc.t(drawback), inh, why]
		b.mouse_entered.connect(func(): hover_text = tip)
		b.mouse_exited.connect(func(): hover_text = "")
		gene_box.add_child(b)
	var close := Kit.small_button(Loc.t("Close"), 250, 28)
	close.pressed.connect(func(): _open_genes(""))
	gene_box.add_child(close)


## Adaptation offers: rebuilt only when the set of offers changes.
func _refresh_offers() -> void:
	var sig := ""
	for p in sp.state.proposals:
		sig += str(p["id"]) + ","
	var ready: Array = sp.creatures.branch_ready()
	sig += "|" + ",".join(ready)
	if sig != offer_sig:
		offer_sig = sig
		for ch in offer_box.get_children():
			ch.queue_free()
		for line in ready:   # Design 5.13: a line earned its evolution branch
			offer_box.add_child(_branch_card(str(line)))
		for p in sp.state.proposals:
			offer_box.add_child(_offer_card(p))
	offer_box.reset_size()
	offer_box.position = Vector2(1270.0 - offer_box.size.x, dock.position.y - 8 - offer_box.size.y)
	for card in offer_box.get_children():
		if not card.has_meta("pid"):
			continue
		var pid: int = card.get_meta("pid")
		var p: Dictionary = sp.evolution.find(pid)
		if not p.is_empty():
			(card.get_meta("timer") as Label).text = "%d s" % ceili(float(p["left"]))


## Design 5.13: choose how a line evolves for the rest of the sprout.
func _branch_card(line: String) -> PanelContainer:
	var card := Kit.panel(7)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	var title := UI.label("✦ " + Loc.t("%s evolve: choose a branch") % Loc.t(str(Reg.get_def(line)["name"])), 13, UI.GOLD)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size = Vector2(290, 0)
	box.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	var opts: Dictionary = Defs.BRANCHES["options"]
	var ids: Array = opts.keys()
	ids.sort()
	for bid in ids:
		var bd: Dictionary = opts[bid]
		var b := Kit.small_button(Loc.t(str(bd["name"])), 92, 26)
		var tip := Loc.t(str(bd["name"])) + ": " + Loc.t(str(bd["desc"])) + "\n" + Loc.t("For every creature of the line until the sprout ends.")
		b.mouse_entered.connect(func(): hover_text = tip)
		b.mouse_exited.connect(func(): hover_text = "")
		var chosen: String = str(bid)
		b.pressed.connect(func(): sp.creatures.choose_branch(line, chosen))
		row.add_child(b)
	return card


func _offer_card(p: Dictionary) -> PanelContainer:
	var card := Kit.panel(7)
	card.set_meta("pid", int(p["id"]))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	var md := Reg.get_def(str(p["mutation"]))
	var line_name := Loc.t(str(Reg.get_def(str(p["line"]))["name"]))
	var title := UI.label("✦ " + Loc.t("Adaptation: %s for %s") % [Loc.t(str(md["name"])), line_name], 13, UI.GOLD)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size = Vector2(290, 0)
	box.add_child(title)
	var why: Array = sp.evolution.reason(p)
	var args: Array = []
	for a in why[1]:
		args.append(Loc.t(a) if a is String else a)
	var is_organ := Reg.kind_of(str(p["line"])) == "organ"
	var desc := str(md.get("organ_desc", md["desc"])) if is_organ else str(md["desc"])
	var drawback := str(md.get("organ_drawback", md["drawback"])) if is_organ else str(md["drawback"])
	var details := "%s\n\n%s\n%s %s" % [Loc.t(str(why[0])) % args, Loc.t(desc), Loc.t("Drawback:"), Loc.t(drawback)]
	var short := UI.label(Loc.t(desc), 12, Color(0.86, 0.84, 0.95))
	short.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	short.custom_minimum_size = Vector2(290, 0)
	box.add_child(short)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var yes := Kit.small_button("✓ " + Loc.t("Accept · %s") % _cost_text(p["cost"]), 0, 26)
	yes.pressed.connect(func(): sp.evolution.accept(int(p["id"])))
	var no := Kit.small_button("✕", 30, 26)
	no.pressed.connect(func(): sp.evolution.reject(int(p["id"])))
	for c in [card, yes, no]:
		c.mouse_entered.connect(func(): hover_text = details)
		c.mouse_exited.connect(func(): hover_text = "")
	row.add_child(yes)
	row.add_child(no)
	var timer := UI.label("", 11, UI.MUTED)
	timer.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(timer)
	card.set_meta("timer", timer)
	box.add_child(row)
	return card


func _command_pressed(id: String) -> void:
	if _closed("organ.nerve_node"):
		return
	if id == "command.regen":
		sp.commands.issue(id, null)
	else:
		_select("cmd." + id.replace("command.", ""))


func _refresh_commands() -> void:
	for id in cmd_buttons:
		var c: Dictionary = Defs.COMMANDS[id]
		var b: Button = cmd_buttons[id]
		var cd := float(sp.state.cmd_cd.get(id, 0.0))
		Kit.set_sub(b, ("%d s" % ceili(cd)) if cd > 0.0 else "%d⚡" % int(c["cost"]), UI.MUTED if cd > 0.0 else Color("c9f6fb"))
		b.disabled = cd > 0.0 or sp.state.impulses < float(c["cost"])
		b.set_pressed_no_signal(tool == "cmd." + id.replace("command.", ""))
	var zu: int = sp.creatures.zero_uid()
	if zu >= 0:
		var ren: Dictionary = sp.state.units[zu]
		var form: Dictionary = sp.creatures.evolution_of(ren)
		var remaining := float(ren.get("storm_cd", 0.0))
		var available := form.is_empty() or sp.creatures.zero_form_target(ren, form.skill) >= 0
		zero_btn.disabled = remaining > 0.0 or not available
		zero_btn.icon = Kit.face(Kit.ObsidianArt.form_art(ren))
		var status := Loc.t("Ready") if available else Loc.t("No target")
		if remaining > 0.0:
			status = Loc.t("%s s") % str(ceili(remaining))
		zero_btn.text = "[%s] %s" % [Keys.label(Keys.key_of("storm")), status]
	else:
		zero_btn.disabled = not sp.creatures.can_embody_zero()["ok"]
		zero_btn.icon = Kit.face("species.zero")
		zero_btn.text = "[%s] %s" % [Keys.label(Keys.key_of("zero")), Loc.t("Call Ren")]
	dock.reset_size()
	dock.position = Vector2(floorf((1280.0 - dock.size.x) * 0.5), 714.0 - dock.size.y)
	if open_family != "" and flyouts.has(open_family):
		var fly: Control = (flyouts[open_family] as Control).get_parent()
		fly.reset_size()
		fly.position = Vector2(floorf((1280.0 - fly.size.x) * 0.5), dock.position.y - fly.size.y - 4.0)
	phase_pill.reset_size()
	phase_pill.position = Vector2(floorf((1280.0 - phase_pill.size.x) * 0.5), 47.0)
	_refresh_core_bar()
	var status_y := phase_pill.position.y + phase_pill.size.y + 5.0
	forecast_label.position.y = status_y
	boss_label.position.y = status_y
	boss_bar.position.y = status_y + 20.0
	if day_dial != null:
		day_dial.queue_redraw()
	view.modulate = view.modulate.lerp(Color(0.72, 0.76, 0.98) if sp.state.phase == "prep" else Color.WHITE, 0.05)   # night tint


## Design 6.1: the Core's health stays in the ledger: it is the one thing to protect.
const CORE_HUD_SIZE := Vector2(193, 36)
const CORE_HUD_ICON := preload("res://art/ag/obsidian/organ.heart.png")
const CORE_HUD_FILL := [Color("85d4c3"), Color("e1b36c"), Color("f48875")]
var core_bar: Control
var core_name_text := ""
var core_hp_text := ""
var core_meter_frame: StyleBoxTexture
var day_dial: Control


func _draw_day_dial() -> void:
	var c := Vector2(13, 13)
	var night: bool = sp.state.phase == "prep" or sp.state.phase == "reward"
	day_dial.draw_circle(c, 12.0, Color("10272d") if night else Color("33271a"))
	var frac := 1.0
	if sp.state.phase == "prep":
		var full := float(Defs.WAVES["first_prep"] if int(sp.state.next_wave.get("number", 1)) <= 1 else Defs.WAVES["prep"])
		frac = clampf(float(sp.state.phase_t) / maxf(1.0, full), 0.0, 1.0)
	elif sp.state.phase == "wave":
		var foes: int = sp.creatures.team_units("order").size() + sp.state.spawn_queue.size()
		frac = clampf(float(foes) / maxf(1.0, float(maxi(foes, int(sp.state.stats.get("wave_size", foes))))), 0.0, 1.0)
	day_dial.draw_arc(c, 11.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 24, Color(Kit.HUD_TEAL if night else Kit.HUD_AMBER, 0.9), 2.0)
	if night:   # a crescent moon
		day_dial.draw_circle(c, 6.0, Color("e2efdb"))
		day_dial.draw_circle(c + Vector2(3, -2), 5.5, Color("10272d"))
	else:       # the sun
		day_dial.draw_circle(c, 5.0, Color("ffd27a"))
		for i in 8:
			var a := TAU * float(i) / 8.0
			day_dial.draw_line(c + Vector2.from_angle(a) * 6.5, c + Vector2.from_angle(a) * 8.5, Color("ffd27a"), 1.5)


func _refresh_core_bar() -> void:
	if core_bar == null:
		core_bar = Control.new()
		core_bar.name = "CoreLedger"
		core_bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		core_bar.custom_minimum_size = CORE_HUD_SIZE
		core_bar.size = CORE_HUD_SIZE
		core_bar.mouse_filter = Control.MOUSE_FILTER_PASS
		core_meter_frame = Kit.hud_frame(4)
		core_bar.draw.connect(_draw_core_bar)
		core_bar.mouse_entered.connect(func(): hover_text = Loc.t("The Core. If it shatters, the run is lost. Every other structure can be rebuilt."))
		core_bar.mouse_exited.connect(func(): hover_text = "")
		phase_pill.get_parent().add_child(core_bar)
	var hu: int = sp.organs.heart_uid()
	core_bar.visible = phase_pill.visible and hu >= 0
	core_bar.position = Vector2(bar.position.x + bar.size.x + 8.0, bar.position.y)
	if hu >= 0:
		var o: Dictionary = sp.state.organs[hu]
		core_name_text = Loc.t("Core")
		core_hp_text = "%d / %d" % [roundi(float(o["hp"])), roundi(float(o["max_hp"]))]
	core_bar.queue_redraw()


static func core_health_band(f: float) -> int:
	# Use the same boundaries as the crystal's damaged and critical states.
	return 2 if f < 0.25 else (1 if f < 0.6 else 0)


func _draw_core_bar() -> void:
	var hu: int = sp.organs.heart_uid()
	if hu < 0:
		return
	var o: Dictionary = sp.state.organs[hu]
	var f := clampf(float(o["hp"]) / maxf(1.0, float(o["max_hp"])), 0.0, 1.0)
	var col: Color = CORE_HUD_FILL[core_health_band(f)]
	core_bar.draw_style_box(core_meter_frame, Rect2(Vector2.ZERO, CORE_HUD_SIZE))
	# Use the in-world crystal inside the same engraved frame as the resources.
	core_bar.draw_texture_rect_region(CORE_HUD_ICON, Rect2(6, 3, 24, 30), Rect2(4, 1, 24, 30))
	var font := ThemeDB.fallback_font
	var hp_width := font.get_string_size(core_hp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	core_bar.draw_string(font, Vector2(34, 15), core_name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Kit.PAPER)
	core_bar.draw_string(font, Vector2(floorf(184 - hp_width), 22), core_hp_text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col.lightened(0.18))
	var width := CORE_HUD_SIZE.x - 43.0
	core_bar.draw_rect(Rect2(34, 28, width, 3), Color("302731"))
	var filled := clampf(floorf(width * f), 1.0, width) if f > 0.0 else 0.0
	if filled > 0.0:
		core_bar.draw_rect(Rect2(34, 28, filled, 3), col.darkened(0.24))
		core_bar.draw_rect(Rect2(34, 28, filled, 1), col)


func _refresh_minds() -> void:
	var sig: String = str(sp.state.mind_stance) + ":"
	for m in sp.state.minds:
		sig += str(m["id"]) + ","
	if sig != mind_sig:
		mind_sig = sig
		for ch in mind_box.get_children():
			ch.queue_free()
		if not sp.state.minds.is_empty():
			var stance := Kit.small_button(Loc.t("Minds: %d · if you wait: %s") % [sp.state.minds.size(), Loc.t(STANCE_NAMES[sp.state.mind_stance])], 300, 24)
			stance.alignment = HORIZONTAL_ALIGNMENT_LEFT
			stance.pressed.connect(func():
				var order := ["digest", "archive", "zero"]
				sp.minds.set_stance(order[(order.find(sp.state.mind_stance) + 1) % 3]))
			var st_tip := Loc.t("Minds of fallen invaders wait for your choice. Click to change what happens when time runs out.")
			stance.mouse_entered.connect(func(): hover_text = st_tip)
			stance.mouse_exited.connect(func(): hover_text = "")
			mind_box.add_child(stance)
		var shown := 0
		for m in sp.state.minds:
			if shown >= 4:
				break
			mind_box.add_child(_mind_card(m))
			shown += 1
		if sp.state.minds.size() > shown:
			mind_box.add_child(UI.label(Loc.t("+%d more") % (sp.state.minds.size() - shown), 12, UI.MUTED))
	for card in mind_box.get_children():
		if card.has_meta("mid"):
			var m: Dictionary = sp.minds.find(card.get_meta("mid"))
			if not m.is_empty():
				(card.get_meta("timer") as Label).text = "%d s" % ceili(float(m["left"]))
	mind_box.reset_size()
	mind_box.position = Vector2(10, dock.position.y - 8 - mind_box.size.y)


const STANCE_NAMES := {"digest": "absorb", "archive": "keep in the Archive", "zero": "give to Zero"}


## One compact row per mind: name, timer, three icon choices (details on hover).
func _mind_card(m: Dictionary) -> PanelContainer:
	var card := Kit.panel(5)
	card.set_meta("mid", int(m["id"]))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	card.add_child(row)
	var name_l := UI.label(Loc.t(str(Reg.get_def(str(m["def"]))["name"])), 13, Color(0.85, 0.92, 1.0))
	name_l.custom_minimum_size = Vector2(150, 0)
	name_l.clip_text = true
	name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(name_l)
	var timer := UI.label("", 11, UI.MUTED)
	timer.custom_minimum_size = Vector2(28, 0)
	timer.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(timer)
	card.set_meta("timer", timer)
	var choices := [["digest", "ui.digest", Loc.t("Absorb · +10 ess, +5 shards")], ["archive", "ui.keep", Loc.t("Keep · 0.2 mana/s")],
		["zero", "ui.give", Loc.t("Give to Zero")]]
	for ch in choices:
		var b := Kit.icon_button(str(ch[1]), "", 30)
		var ok: Dictionary = sp.minds.can(int(m["id"]), str(ch[0]))
		b.disabled = not ok["ok"]
		var choice: String = ch[0]
		b.pressed.connect(func(): sp.minds.resolve(int(m["id"]), choice))
		var why := str(ch[2]) + ("" if ok["ok"] else "\n" + Loc.t(str(ok["reason"])))
		b.mouse_entered.connect(func(): hover_text = why)
		b.mouse_exited.connect(func(): hover_text = "")
		row.add_child(b)
	return card


func _follow_first_step(step: String, uid: int) -> void:
	if not first_steps.guide_active() or step != first_steps.guide_step or uid != first_steps.guide_uid:
		return
	if step == "garrison":
		if not sp.state.units.has(uid):
			return
		_select("")
		_open_structure(-1)
		cam.position = view.unit_screen_pos(sp.state.units[uid])
		_clamp_cam()
		_select_creature_on_map(uid, Vector2.INF)
	elif sp.state.organs.has(uid):
		_select("")
		_clear_creature_selection()
		cam.position = view.organ_rect(uid).get_center()
		_clamp_cam()
		_open_structure(uid)


func _inspect_first_post(hall: int) -> void:
	if not first_steps.guide_active() or first_steps.guide_step != "garrison" or not view.lesson_posts(view.carry_uid).values().has(hall):
		return
	view.lesson_preview_hall = hall
	cam.position = view.cell_center(sp.state.grid.room_center(hall))
	_clamp_cam()


const GUARD_HINTS := {
	"enemy.knight": "Holy damage. Block the way to the Core.",
	"enemy.raider": "Protect buildings outside the Core hall.",
	"enemy.sapper": "Cuts rune channels. Watch distant links.",
	"enemy.zealot": "Fast and immune to lullabies. Guard the entrance.",
}


func _draw_guard_studs(button: Button, slot: int) -> void:
	var left := floorf(button.size.x / 2.0) - slot * 5
	for i in slot + 1:
		var at := Vector2(left + i * 10, button.size.y - 5)
		button.draw_rect(Rect2(at - Vector2(4, 4), Vector2(8, 8)), Kit.OUTLINE)
		button.draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Kit.BRASS)


func _focus_guard(slot: int) -> void:
	var target: Dictionary = sp.invasions.bell_targets().get(slot, {})
	if target.has("cell"):
		cam.position = view.cell_center(target.cell)
		_clamp_cam(220.0)


func _refresh_guards() -> void:
	var final_wave: bool = (sp.state.phase == "prep" and not str(sp.state.next_wave.get("boss", "")).is_empty()) or (sp.state.phase == "wave" and sp.invasions.is_boss_wave(sp.state.wave))
	bell_strip.visible = final_wave and not roster_open() and not sp.story.active() and sp.state.mods.has("bell_guards")
	if not bell_strip.visible:
		return
	# A previous preview could already have a final wave saved without slot IDs.
	# In that case do not report the entire escort as defeated.
	if not sp.state.next_wave.get("queue", []).any(func(item): return item.has("bell_slot")):
		bell_strip.hide()
		return
	var guards: Array = sp.invasions.bell_guards()
	var targets: Dictionary = sp.invasions.bell_targets()
	for slot in bell_buttons.size():
		var button := bell_buttons[slot]
		button.visible = slot < guards.size()
		if not button.visible:
			continue
		var guard := str(guards[slot])
		var target: Dictionary = targets.get(slot, {})
		var status := "Defeated"
		if target.has("uid"):
			status = "Locate fighter"
		elif target.has("cell"):
			status = "Show entrance"
		button.disabled = target.is_empty()
		if button.get_meta("guard_status", "") == status + guard + Loc.lang:
			continue
		button.set_meta("guard_status", status + guard + Loc.lang)
		button.icon = Kit.face(guard)
		button.modulate = Color("707580") if button.disabled else (Color.WHITE if target.has("uid") else Color("f6ce95"))
		button.tooltip_text = Loc.t(Defs.ENEMIES[guard].name) + " · " + Loc.t(status) + "\n" + Loc.t(GUARD_HINTS[guard])


func _focus_threat_route() -> void:
	var boss: Vector2i = sp.invasions.boss_approach()
	if sp.state.grid.in_bounds(boss):
		cam.position = view.cell_center(boss)
		_clamp_cam(220.0)
	else:
		_focus_dawn_trial()


func _focus_dawn_trial() -> void:
	if not sp.invasions.can_choose_dawn_trial() or not sp.invasions.dawn_trial_selected():
		return
	var cell: Vector2i = sp.invasions.dawn_trial_entry()
	var ri: int = sp.invasions.dawn_trial_post()
	if ri >= 0:
		cell = sp.state.grid.room_center(ri)
	if sp.state.grid.in_bounds(cell):
		cam.position = view.cell_center(cell)
		_clamp_cam()


func _refresh_dawn_trial() -> void:
	dawn_trial_btn.visible = sp.invasions.can_choose_dawn_trial()
	dawn_trial_btn.disabled = sp.dawn_requested
	var active: bool = sp.invasions.dawn_trial_selected()
	dawn_trial_btn.set_pressed_no_signal(active)
	var flanks: bool = dawn_trial_btn.visible and sp.invasions.dawn_trial_flanks()
	var boss_route: bool = sp.invasions.boss_approach().x >= 0
	dawn_trial_focus_btn.visible = minimap.visible and (boss_route or (dawn_trial_btn.visible and active))
	dawn_trial_focus_btn.text = Loc.t("Find boss entrance" if boss_route else "Find elite route")
	dawn_trial_focus_btn.tooltip_text = Loc.t("Center the map on the marked entrance.") if boss_route else ""
	dawn_trial_focus_btn.position = Vector2(1100, minimap.position.y + minimap.size.y + 6.0)
	dawn_trial_focus_btn.disabled = sp.dawn_requested
	var title := ("✓ " if active else "") + Loc.t("Flank trial · Rune +1" if flanks else "Elite trial · Rune +1")
	if dawn_trial_btn.text != title:
		dawn_trial_btn.text = title
	# A tick and warm text make the armed state visible without relying on colour.
	dawn_trial_btn.modulate = Color("ffce81") if active else Color.WHITE


## Run mode: phase line, forecast, the reward choice and the end screen.
func _refresh_run() -> void:
	if roster_panel != null and roster_panel.visible:
		_refresh_roster()
	if roster_panel != null:
		offer_box.visible = not roster_panel.visible
	_refresh_bench()
	_refresh_story()
	_update_music(get_process_delta_time())
	var bosses_now: Array = sp.bosses.bosses()
	boss_bar.visible = not bosses_now.is_empty() and not roster_open()
	boss_label.visible = boss_bar.visible
	if boss_bar.visible:
		var bu: Dictionary = sp.state.units[bosses_now[0]]
		var bd: Dictionary = Defs.BOSSES[str(bu["def"])]
		var phase_key := "%s/%d/%s" % [bu.def, bu.phase, Loc.t("Click to find the boss")]
		if boss_focus.get_meta("phase_key", "") != phase_key:
			boss_focus.set_meta("phase_key", phase_key)
			boss_focus.tooltip_text = _boss_tip(bu, bd)
		boss_label.text = "%s — %s" % [Loc.t(str(bd["name"])), Loc.t(str(bd["phases"][int(bu["phase"]) - 1]["title"]))]
		var chorus: Dictionary = view.chorus_map().get(bosses_now[0], {})
		if not chorus.get("drain", []).is_empty():
			boss_label.text += "  ·  " + Loc.t("Healing from seized: %d") % chorus["drain"].size()
		elif not chorus.get("targets", []).is_empty():
			boss_label.text += "  ·  " + Loc.t("Targets: %d") % chorus["targets"].size()
		boss_bar.queue_redraw()
	_refresh_boss_warning()
	if chapel_intro and not sp.state.paused:
		chapel_intro = false
		banner_t = 0.0
	banner_t = maxf(0.8 if chapel_intro else 0.0, banner_t - get_process_delta_time())
	# A last combat notification must not sit behind and compete with the final result.
	banner.visible = banner_t > 0.0 and not sp.invasions.is_over()
	if banner.visible:
		var entry := smoothstep(0.0, 0.22, RUN_NOTICE_TIME - banner_t)
		var notice_y := maxf(RUN_NOTICE_Y, boss_warning.get_rect().end.y + 13.0) if boss_warning.visible else RUN_NOTICE_Y
		banner.position.y = roundf(notice_y - 9.0 * (1.0 - entry))
		banner.modulate.a = entry * smoothstep(0.0, 0.48, banner_t)
	var on: bool = sp.state.phase != "sandbox"
	phase_label.visible = on
	phase_pill.visible = on
	_refresh_guards()
	forecast_label.visible = on and not roster_open()
	phase_btn.visible = on and sp.state.phase == "prep"
	phase_btn.disabled = sp.dawn_requested
	_refresh_dawn_trial()
	phase_btn.text = Loc.t("Starting the wave…") if sp.dawn_requested else Loc.t("Meet the dawn")
	if not on:
		modal.visible = false
		modal_dim.visible = false
		return
	var total: int = sp.invasions.total_waves()
	var accent := Kit.HUD_TEAL
	var metric_color := Color("fff0d2")
	match str(sp.state.phase):
		"prep":
			var left := ceili(sp.night_left())
			var nd := int(sp.state.next_wave["number"])
			phase_label.text = "%s  ·  %d/%d" % [Loc.t("Night"), nd, total]
			if sp.state.paused:
				phase_label.text += "  ·  " + Loc.t("Paused")
			phase_metric.text = "%d:%02d" % [left / 60, left % 60]
			if left <= 10 and not sp.state.paused:
				metric_color = Kit.HUD_AMBER
		"wave":
			var foes: int = sp.creatures.team_units("order").size() + sp.state.spawn_queue.size()
			phase_label.text = "%s  ·  %d/%d" % [Loc.t("Day"), sp.state.wave, total]
			if alert.core_attacked():
				phase_label.text += "  ·  " + Loc.t("The Core is under attack!")
				accent = Color("f89576")
			else:
				accent = Kit.HUD_AMBER
			phase_metric.text = Loc.t("Invaders remaining: %d") % foes
		"reward":
			phase_label.text = Loc.t("Night")
			phase_metric.text = Loc.t("Choose a reward")
		"won":
			phase_label.text = Loc.t("Day")
			phase_metric.text = Loc.t("The Rift is ready") if Expedition.can_cross(sp.state) else Loc.t("The sprout has taken root")
		"lost":
			phase_label.text = Loc.t("Day")
			phase_metric.text = Loc.t("The Core has shattered")
	if phase_label.get_theme_color("font_color") != accent:
		phase_label.add_theme_color_override("font_color", accent)
	if phase_metric.get_theme_color("font_color") != metric_color:
		phase_metric.add_theme_color_override("font_color", metric_color)
	_refresh_rule_chip()
	forecast_label.text = ""
	if sp.state.phase == "prep" or sp.state.phase == "reward":
		var f: Dictionary = sp.invasions.forecast()
		if int(f["size"]) > 0 and int(f["number"]) > sp.state.wave:
			if str(f.get("boss", "")) != "":
				var approach := "At dawn: %s · escort flanks via a second entrance" if sp.invasions.boss_escort_flank().x >= 0 else "At dawn: %s · entrance marked"
				forecast_label.text = Loc.t(approach) % Loc.t(str(Defs.BOSSES[str(f["boss"])]["name"]))
				var guards: Array = sp.invasions.bell_guards()
				if not guards.is_empty():
					forecast_label.text += "  ·  " + Loc.t("Bell %d/3") % guards.size()
			elif f["full"]:
				var parts: Array = []
				for k in f["counts"]:
					parts.append("%s ×%d" % [Loc.t(str(Reg.get_def(k)["name"])), int(f["counts"][k])])
				forecast_label.text = Loc.t("Next wave: %s") % ", ".join(parts)
			elif view.training_aid and FirstSteps.training_dawn(sp.state):
				forecast_label.text = Loc.t("Next wave: %d invaders · Amber shields mark empty posts") % int(f["size"])
			else:
				forecast_label.text = Loc.t("Next wave · Approaches: %d") % int(f["approach_count"])
		var ore_trial: Dictionary = sp.roots.ore_trial()
		if not ore_trial.is_empty():
			if not sp.roots.ore_trial_selected():
				forecast_label.text = Loc.t("Ore: keep the old route or open a shortcut for both sides")
			elif int(ore_trial.get("layout_version", -1)) == int(sp.state.grid_version):
				forecast_label.text = Loc.t("Shortcut: %d fewer steps to ore · %d fewer for the Order") % [int(ore_trial["ally_steps"]), int(ore_trial["enemy_steps"])]
			else:
				forecast_label.text = Loc.t("Shortcut planned · check the Order's route on the map")
		var changed: Array = sp.invasions.new_wave_entries()
		if not changed.is_empty() and str(f.get("boss", "")).is_empty():
			var label := Loc.t("New entrance marked on the map") if changed.size() == 1 else Loc.t("New entrances marked: %d") % changed.size()
			# Put the actionable change first, without clipping the count against a second map hint.
			var summary := forecast_label.text.get_slice(" · ", 0)
			forecast_label.text = label + ("  ·  " + summary if not summary.is_empty() else "")
		if dawn_trial_btn.visible and sp.invasions.dawn_trial_selected():
			var trial_status := Loc.t("Elite: flank (+75% HP)") if sp.invasions.dawn_trial_flanks() else Loc.t("Elite: main route (+75% HP)")
			forecast_label.text = trial_status + ("  ·  " + forecast_label.text if not forecast_label.text.is_empty() else "")
		if not (sp.state.spores_plan as Array).is_empty() and sp.state.phase == "prep":
			forecast_label.text += "  ·  " + Loc.t("Spores will spread to %d cells (marked)") % (sp.state.spores_plan as Array).size()
	var pact: Dictionary = sp.state.story.get("chime", {})
	if sp.state.phase == "prep" and pact.get("status") == "planned":
		var warning := Loc.t("Protect %s · Shadow ×2 HP") % Loc.t(pact.name)
		var rank := int(pact.get("record", {}).get("rank", 0))
		if rank > 0:
			warning += " · " + Loc.t("%d shield") % Chime.ward(rank)
		forecast_label.text = warning + "  ·  " + forecast_label.text
	var sig := str(sp.state.phase) + str(sp.state.reward) + str(sp.state.wave) + str(sp.story.active())
	if sig != modal_sig:
		modal_sig = sig
		_build_modal()
	modal.reset_size()
	modal.position = ((Vector2(1280, 720) - modal.size) * 0.5).floor()
	modal_dim.visible = modal.visible


func _warn_structure(warnings: Array, target: int, kind: String, left: float) -> void:
	if not sp.state.organs.has(target):
		return
	var cells: Array = sp.organs.cells_of(target)
	if not cells.is_empty():
		warnings.append({"kind": kind, "left": left, "at": Vector2(cells[0])})


func _hud_warnings() -> Array:
	var warnings: Array = sp.bosses.warnings()
	# Reuse the arena snapshots so that the button points to the highlighted area.
	for uid in sp.bosses.bosses():
		var boss: Dictionary = sp.state.units[uid]
		match boss.def:
			Kit.ObsidianArt.KASSIAN:
				if view.brand_progress(boss) >= 0.0:
					_warn_structure(warnings, boss.brand.target, "brand", boss.brand.t)
			Kit.ObsidianArt.HUNGER:
				if view.hunger_progress(boss) >= 0.0:
					warnings.append({"kind": "swell", "left": boss.swell_t, "at": sp.creatures.pos_of(boss)})
			Kit.ObsidianArt.MOTHER:
				var cloud := FungalArt.cloud(boss)
				if not cloud.is_empty():
					warnings.append({"kind": "cloud", "left": cloud.left, "at": Vector2(cloud.at)})
			Kit.ObsidianArt.KEEPER:
				var active: Dictionary = view.keeper_casts().get(uid, {})
				for kind in active:
					var cast: Dictionary = active[kind]
					warnings.append({"kind": kind, "left": cast.left, "at": Vector2(cast.at)})
			Kit.ObsidianArt.COLLECTOR:
				var sample := View.CollectorArt.sample(sp, boss)
				if not sample.is_empty():
					_warn_structure(warnings, sample.target, "steal" if sample.takes_rune else "sample", sample.left)
			Kit.ObsidianArt.COLOSSUS:
				var eruption: Dictionary = view.eruptions().get(uid, {})
				if not eruption.is_empty():
					warnings.append({"kind": "erupt", "left": eruption.left, "at": Vector2(eruption.at)})
			Kit.ObsidianArt.GUARDIAN:
				var prayer: Dictionary = view.guardian_map().get(uid, {}).get("cast", {})
				if not prayer.is_empty():
					warnings.append({"kind": prayer.kind, "left": prayer.left, "at": sp.creatures.pos_of(boss)})
			Kit.ObsidianArt.CHORUS:
				var grasp: Dictionary = view.chorus_map().get(uid, {})
				for target in grasp.get("targets", []):
					_warn_structure(warnings, target, "grasp", grasp.left)
	# Preserve the simulation's order when the flood and its discharge coincide.
	warnings.sort_custom(func(a, b): return a.left < b.left if a.left != b.left else a.kind < b.kind)
	return warnings


## One segment per quarter-second on a common two-second clock. The timer
## comes directly from the cast, so pausing or changing speed cannot desync it.
func _draw_warning_clock(button: Button) -> void:
	var left := float(button.get_meta("cast_seconds", 0.0))
	var hue := Color("ffd2a2") if button == boss_warning else Color("9cdfff")
	var step := floorf((button.size.x - 12) / 8.0)
	var first := floorf((button.size.x - 8 * step) * 0.5)
	for i in 8:
		var fill := clampf(left * 4.0 - i, 0, 1)
		var bar := Rect2(first + step * i, button.size.y - 3, step - 2, 2)
		button.draw_rect(bar, Kit.OUTLINE)
		bar.size.x = ceilf(bar.size.x * fill)
		if fill > 0.0:
			button.draw_rect(bar, hue)


func _refresh_boss_warning() -> void:
	var warnings: Array = _hud_warnings() if str(sp.state.phase) == "wave" else []
	var targets := []
	for warning in warnings:
		if warning.kind == "grasp":
			targets.append(warning.at)
	if targets != _grasp_targets:
		_grasp_targets = targets
		_grasp_index = 0
	second_warning.visible = warnings.size() > 1 and not (warnings[0].kind == "grasp" and targets.size() > 1)
	minimap.boss_points.clear()
	boss_warning.visible = not warnings.is_empty()
	if warnings.is_empty():
		return
	var warn: Dictionary = warnings[0]
	var message := _warning_text(warn)
	boss_warning.set_meta("cast_seconds", warn.left)
	boss_warning.queue_redraw()
	if warn.kind == "grasp" and _grasp_targets.size() > 1:
		message += "  %d/%d" % [_grasp_index + 1, _grasp_targets.size()]
		minimap.boss_points.append(_grasp_targets[_grasp_index])
	else:
		minimap.boss_points.append(warn.at)
		if warnings.size() > 1:
			var other: Dictionary = warnings[1]
			var detail := _warning_text(other)
			second_warning.set_meta("cast_seconds", other.left)
			second_warning.queue_redraw()
			second_warning.tooltip_text = detail
			var brief := detail.get_slice(" · ", 0)
			if second_warning.text != brief:
				second_warning.text = brief
				second_warning.reset_size()
			minimap.boss_points.append(other.at)
	if boss_warning.text != message:
		boss_warning.text = message
		boss_warning.reset_size()
	var width: float = boss_warning.size.x + (second_warning.size.x + 6 if second_warning.visible else 0)
	boss_warning.position = Vector2(floorf((1280.0 - width) * 0.5), boss_bar.position.y + boss_bar.size.y + 3.0)
	second_warning.position = boss_warning.position + Vector2(boss_warning.size.x + 6, 0)


func _warning_text(warn: Dictionary) -> String:
	var key := ""
	match warn["kind"]:
		"brand":
			key = "Brand in %s s · View target"
		"swell":
			key = "Offshoots in %s s · View roots"
		"cloud":
			key = "Spores in %s s · Move the squad"
		"flood":
			key = "Flood in %s s · View area"
		"surge":
			key = "Surge in %s s · Leave the water"
		"steal":
			key = "Rune theft in %s s · View target"
		"sample":
			key = "Sample in %s s · View target"
		"erupt":
			key = "Eruption in %s s · Leave the zone"
		"lull":
			key = "Lullaby in %s s · Socket a rune"
		"last":
			key = "Stun in %s s · Move away"
		"grasp":
			key = "Seizure in %s s · View target"
		"sunburst":
			key = "Sunburst in %s s · Shockwave"
		"bore":
			key = "New tunnel in %s s"
		"dawnlight":
			key = "Dawnlight in %s s · Nearby structures are in danger"
		"rewrite":
			key = "Rewrite in %s s · Zone marked"
	return Loc.t(key) % ("%.1f" % (ceilf(float(warn["left"]) * 10.0) / 10.0))


func _focus_boss_warning(index := 0) -> void:
	var warnings: Array = _hud_warnings()
	if index < warnings.size():
		var at: Vector2 = warnings[index]["at"]
		if warnings[index].kind == "grasp" and _grasp_targets.size() > 1:
			var live := []
			for warning in warnings:
				if warning.kind == "grasp":
					live.append(warning.at)
			if live == _grasp_targets:
				at = live[_grasp_index]
				_grasp_index = (_grasp_index + 1) % live.size()
				_refresh_boss_warning()
		cam.position = view.cell_center(Vector2i(at.round()))
		_clamp_cam(220.0)


func _add_wave_debrief(parent: VBoxContainer) -> void:
	var report: Dictionary = sp.state.wave_report
	if sp.state.wave <= 0 or int(report.get("wave", -1)) != int(sp.state.wave):
		return
	var lines := WaveDebrief.lines(report)
	if lines.is_empty():
		return
	var panel := Kit.panel(10)
	panel.name = "WaveDebrief"
	parent.add_child(panel)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 3)
	panel.add_child(rows)
	var heading := HBoxContainer.new()
	rows.add_child(heading)
	var title := UI.label(Loc.t("Battle debrief"), 14, Kit.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	heading.add_child(title)
	var summary := VBoxContainer.new()
	summary.name = "BattleSummary"
	summary.add_theme_constant_override("separation", 3)
	rows.add_child(summary)
	_add_debrief_label(summary, lines[0], Kit.PAPER)
	if lines.size() <= 1:
		return

	var toggle := Kit.small_button(Loc.t("Battle details"), 136, 30)
	toggle.name = "BattleDetailsToggle"
	toggle.toggle_mode = true
	toggle.focus_mode = Control.FOCUS_ALL
	heading.add_child(toggle)
	# Replace the short summary rather than adding a second block above the reward cards.
	var scroll := ScrollContainer.new()
	scroll.name = "BattleDetails"
	scroll.custom_minimum_size = Vector2(670.0, 60.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	scroll.mouse_force_pass_scroll_events = false
	scroll.hide()
	rows.add_child(scroll)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 3)
	scroll.add_child(details)
	for line in lines:
		_add_debrief_label(details, line, Kit.PAPER, 0)
	toggle.toggled.connect(func(open: bool):
		summary.visible = not open
		scroll.visible = open
		toggle.text = Loc.t("Hide battle details" if open else "Battle details")
	)


func _add_debrief_label(parent: Control, message: String, color: Color, min_width := 670) -> void:
	var label := UI.label(message, 13, color)
	label.custom_minimum_size.x = min_width
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)


func _ring_bell(index: int) -> void:
	var guard: String = sp.invasions.bell_price(index)
	if sp.invasions.ring_bell(index):
		Sfx.play("deep_bell", 0.0)
		_show_banner(Loc.t("%s joins the boss with +75%% HP.") % Loc.t(str(Defs.ENEMIES[guard]["name"])))


func _show_chime(open: bool) -> void:
	wolf_confirm = false
	chime_details = open
	modal_sig = ""


func _wolf_choice() -> void:
	if wolf_confirm:
		if Chime.recall(sp.invasions, true):
			_show_chime(false)
	else:
		wolf_confirm = true
		modal_sig = ""


func _recall() -> void:
	if not wolf_confirm and Chime.recall(sp.invasions):
		_show_chime(false)


func _chime_card(box: VBoxContainer, record: Dictionary) -> void:
	box.custom_minimum_size.x = 630
	box.add_theme_constant_override("separation", 14)
	var rival := int(record.rank) > 0
	box.add_child(Kit.command_title(Loc.t("Blood feud" if rival else "Second Chime"), true))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	for ally in [true, false]:
		var panel := Kit.ornate_panel(12)
		panel.custom_minimum_size.x = 292
		row.add_child(panel)
		var col := VBoxContainer.new()
		panel.add_child(col)
		var pic := _roster_portrait(record.species if ally else "chime.shadow", 96)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(pic)
		var title := Loc.t(record.name) if ally else Loc.t(Chime.wolf(record) if rival else "Shadow of the hunt")
		var title_label := UI.label(title, 20, Kit.VERDIGRIS if ally else Color("ffac85"))
		title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(title_label)
		var detail := Loc.t(Defs.SPECIES[record.species].name) if ally else Loc.t(Defs.ENEMIES[record.hunter].name)
		var stats := Loc.t("%d kills · %d XP") % [record.kills, record.xp] if ally else Loc.t("Next wave · double HP")
		if not ally and rival:
			stats = Loc.t("Rank %d · 2× HP · %d shield") % [record.rank, Chime.ward(record.rank)]
			pic.modulate = Kit.VERDIGRIS if wolf_confirm else Color("ff9db7")
		for line in [detail, stats]:
			var label := UI.label(line, 15, Kit.PAPER)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			col.add_child(label)
	var rule := UI.label(Loc.t("The shadow hunts %s. Kill it and keep your ally alive until the wave ends.") % Loc.t(record.name), 16, Kit.PAPER)
	if wolf_confirm:
		rule.text = Loc.t("Release %s forever? You lose the ally and their gift.") % Loc.t(record.name)
		rule.add_theme_color_override("font_color", Color("ffac85"))
	rule.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(rule)
	var power := UI.label(Loc.t(Chime.POWERS[Chime.HUNTERS[record.hunter]]), 16, Kit.BRASS)
	if wolf_confirm:
		power.text = Loc.t("%s joins now as a hunter · %d shield each wave") % [Loc.t(Chime.wolf(record)), Chime.ward(record.rank)]
	power.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(power)
	var note := UI.label(Loc.t("Once per act. You still choose a reward. Gear stays in the bag."), 14, Kit.HUD_TEAL)
	if rival:
		note.text = Loc.t("No duel. You still choose a rune.") if wolf_confirm else Loc.t("Back postpones the duel. Or trade your ally for the wolf.")
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(note)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	box.add_child(actions)
	var back := Kit.button(Loc.t("Back"), Vector2(132, 42))
	back.pressed.connect(_show_chime.bind(wolf_confirm))
	actions.add_child(back)
	if rival:
		var bind_button := Kit.button(Loc.t("Seal the pact" if wolf_confirm else "Take the wolf"), Vector2(196, 42), wolf_confirm)
		bind_button.name = "SealPact" if wolf_confirm else "OfferPact"
		bind_button.pressed.connect(_wolf_choice)
		actions.add_child(bind_button)
		if wolf_confirm:
			return
	var accept := Kit.button(Loc.t("Call %s back") % Loc.t(record.name), Vector2(248, 42), true)
	accept.name = "RecallAlly"
	accept.pressed.connect(_recall)
	actions.add_child(accept)


func _chime_result(box: VBoxContainer) -> void:
	var pact: Dictionary = sp.state.story.get("chime", {})
	if int(pact.get("wave", -1)) != sp.state.wave:
		return
	var message := Loc.t("The oath was broken. %s did not return.") % Loc.t(pact.name)
	if pact.status == "won":
		message = Loc.t(pact.name) + " · " + Loc.t(Chime.POWERS[Chime.HUNTERS[pact.hunter]])
	elif pact.status != "failed":
		return
	_add_debrief_label(box, message, Kit.VERDIGRIS if pact.status == "won" else Kit.BRASS, 440)


## Only loose runes count. A rune powering a structure cannot also be spent here.
static func reward_pairs(rune: String, loose: Array) -> Array:
	var available := []
	var missing := []
	for id in Defs.RECIPES:
		var pair: Array = Defs.RECIPES[id].runes
		if not pair.has(rune):
			continue
		var partner := str(pair[1] if pair[0] == rune else pair[0])
		var owned := loose.has(partner)
		var entry := {"id": id, "partner": partner, "owned": owned}
		if owned:
			available.append(entry)
		else:
			missing.append(entry)
	return available + missing


func _reward_plaque(row: Container, card: VBoxContainer, index: int, compact: bool) -> void:
	var plaque := PanelContainer.new()
	plaque.name = "RewardCard%d" % index
	plaque.add_theme_stylebox_override("panel", Kit.hud_frame(4 if compact else 8))
	card.add_theme_constant_override("separation", 3 if compact else 6)
	plaque.add_child(card)
	row.add_child(plaque)


func _reward_pair_line(card: VBoxContainer, rune: String, loose: Array, width: int, compact: bool) -> void:
	var pairs := reward_pairs(rune, loose)
	if pairs.is_empty():
		return
	var hints: Array[String] = []
	for pair in pairs:
		var recipe: Dictionary = Defs.RECIPES[pair.id]
		var partner := Loc.t(str(Reg.get_def(pair.partner).name))
		var status := Loc.t("In bag") if pair.owned else Loc.t("Need")
		hints.append("%s · %s  →  %s" % [status, partner, Loc.t(str(recipe.name))])
	var line := UI.label(hints[0], 13 if compact else 14, Kit.VERDIGRIS if pairs[0].owned else Kit.BRASS)
	line.name = "PairHint"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size.x = width
	line.tooltip_text = "\n".join(hints)
	line.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_child(line)


func _build_modal() -> void:
	for ch in modal.get_children():
		ch.queue_free()
	var ph := str(sp.state.phase)
	modal.visible = (ph == "reward" or ph == "won" or ph == "lost") and not sp.story.active()
	if not modal.visible:
		return
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	modal.add_child(box)
	if ph == "reward":
		var record := Chime.offer(sp.state)
		if chime_details and not record.is_empty():
			_chime_card(box, record)
			return
		chime_details = false
		var title := Loc.t("Choose your first rune") if sp.state.wave == 0 else Loc.t("Day %d is won. Choose a reward") % sp.state.wave
		var opts: Array = sp.state.reward["options"]
		var starter_fusions: bool = not opts.is_empty() and opts[0].has("recipe")
		if starter_fusions:
			title = Loc.t("Choose your first rune combo")
		var heading := HBoxContainer.new()
		box.add_child(heading)
		var caption := UI.label(title, 21, Kit.BRASS)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		heading.add_child(caption)
		heading.add_child(UI.label(Loc.t("1–%d select · Enter confirm") % opts.size(), 14, Kit.PARCHMENT))
		if not record.is_empty():
			var call := Kit.refine_hud_button(Kit.small_button(Loc.t("Blood feud" if record.rank > 0 else "Second Chime"), 156, 30), true, 3)
			call.name = "SecondChime"
			call.icon = Kit.face(record.species)
			call.add_theme_constant_override("icon_max_width", 24)
			call.focus_mode = Control.FOCUS_ALL
			call.pressed.connect(_show_chime.bind(true))
			heading.add_child(call)
		var guards: Array = sp.invasions.bell_guards()
		for guard in guards:
			heading.add_child(_roster_portrait(str(guard), 28))
		if sp.state.wave > 0 and not str(sp.invasions.w("boss")).is_empty():
			heading.add_child(UI.label(Loc.t("Bell %d/3") % guards.size(), 15, Kit.HUD_TEAL))
		if opts.size() <= 5:
			_chime_result(box)
		_add_wave_debrief(box)
		if bool(sp.state.reward.get("dawn_trial", false)):
			box.add_child(UI.label(Loc.t("Risk paid off: offered runes are one level higher (up to III)."), 14, Kit.PAPER))
		var row: Container
		var crowded := opts.size() > 5
		var card_width := 240 if crowded else (214 if opts.size() == 5 else 230)
		var description_height := 64 if crowded else 90
		if crowded:
			# Blood Moon can offer four runes, a relic and a blueprint together.
			# Six cards in one row are wider than the 1280-unit canvas at any resolution.
			var grid := GridContainer.new()
			grid.columns = 4
			grid.add_theme_constant_override("h_separation", 14)
			grid.add_theme_constant_override("v_separation", 16)
			row = grid
		else:
			row = HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
		box.add_child(row)
		var loose := []
		for rid in sp.runes.free_runes():
			loose.append(str(sp.state.runes[rid].rune))
		for i in opts.size():
			var o: Dictionary = opts[i]
			var card := VBoxContainer.new()
			card.custom_minimum_size = Vector2(card_width, 0)
			if o.has("recipe"):
				var recipe: Dictionary = Defs.RECIPES[str(o["recipe"])]
				var pair := HBoxContainer.new()
				pair.add_theme_constant_override("separation", 12)
				pair.alignment = BoxContainer.ALIGNMENT_CENTER
				var names: Array[String] = []
				for rid in recipe["runes"]:
					if not names.is_empty():
						pair.add_child(UI.label("+", 20, Kit.BRASS))
					pair.add_child(Kit.rune_icon(str(rid), 4))
					names.append(Loc.t(str(Reg.get_def(str(rid))["name"])))
				card.add_child(pair)
				var title_line := UI.label(Loc.t(str(recipe["name"])), 18, Color(str(recipe["glow"])))
				title_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				card.add_child(title_line)
				var formula := UI.label(" + ".join(names), 15, Kit.PARCHMENT)
				formula.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				card.add_child(formula)
				var effect := UI.label(Loc.t(str(recipe["desc"])), 15, Kit.PAPER)
				effect.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				effect.custom_minimum_size = Vector2(card_width, 64)
				effect.size_flags_vertical = Control.SIZE_EXPAND_FILL
				card.add_child(effect)
				var take := Kit.refine_hud_button(Kit.small_button(Loc.t("Take both runes"), card_width, 40), true)
				take.pressed.connect(sp.invasions.choose.bind(i))
				take.focus_mode = Control.FOCUS_ALL
				take.name = "TakeReward%d" % i
				card.add_child(take)
				var plaque := PanelContainer.new()
				plaque.add_theme_stylebox_override("panel", Kit.hud_frame(12))
				card.add_theme_constant_override("separation", 9)
				plaque.add_child(card)
				row.add_child(plaque)
				continue
			if o.has("blueprint"):   # Design 5.5: a blueprint of a machine left out of the set
				var bd: Dictionary = Reg.get_def(str(o["blueprint"]))
				var bh := HBoxContainer.new()
				bh.add_theme_constant_override("separation", 8)
				var bic := TextureRect.new()
				bic.texture = Kit.tex(str(o["blueprint"]))
				bic.custom_minimum_size = Vector2(48, 48)
				bic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				bic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				bic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				bh.add_child(bic)
				var bn := UI.label(Loc.t(str(bd["name"])), 18, UI.GOLD)
				bn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				bh.add_child(bn)
				card.add_child(bh)
				card.add_child(UI.label(Loc.t("Blueprint · the machine joins this sprout"), 12, UI.MUTED))
				var bdl := UI.label(Loc.t(str(bd["desc"])), 13, Color(0.95, 0.92, 0.8))
				bdl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				bdl.custom_minimum_size = Vector2(card_width, description_height)
				card.add_child(bdl)
				var bsp := Control.new()
				bsp.size_flags_vertical = Control.SIZE_EXPAND_FILL
				card.add_child(bsp)
				var bb := Kit.small_button(Loc.t("Take the blueprint"), card_width, 34)
				bb.add_theme_font_size_override("font_size", 14)
				var bidx: int = i
				bb.pressed.connect(func(): sp.invasions.choose(bidx))
				bb.focus_mode = Control.FOCUS_ALL
				bb.name = "TakeReward%d" % i
				card.add_child(bb)
				_reward_plaque(row, card, i, crowded)
				continue
			if o.has("relic"):   # Design 4.4: a relic among the rewards
				var rd: Dictionary = Defs.RELICS[str(o["relic"])]
				var rh := HBoxContainer.new()
				rh.add_theme_constant_override("separation", 8)
				var ic := TextureRect.new()
				ic.texture = Kit.tex(str(rd["icon"]))
				ic.custom_minimum_size = Vector2(48, 48)
				ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				rh.add_child(ic)
				var rn := UI.label(Loc.t(str(rd["name"])), 18, UI.GOLD)
				rn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				rh.add_child(rn)
				card.add_child(rh)
				card.add_child(UI.label(Loc.t("Relic · lasts until the sprout ends"), 12, UI.MUTED))
				var rdl := UI.label(Loc.t(str(rd["desc"])), 13, Color(0.95, 0.92, 0.8))
				rdl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				rdl.custom_minimum_size = Vector2(card_width, description_height)
				card.add_child(rdl)
				var rsp := Control.new()
				rsp.size_flags_vertical = Control.SIZE_EXPAND_FILL
				card.add_child(rsp)
				var rb := Kit.small_button(Loc.t("Take the relic"), card_width, 34)
				rb.add_theme_font_size_override("font_size", 14)
				rb.set_meta("reward_relic", str(o["relic"]))
				var ridx: int = i
				rb.pressed.connect(func(): sp.invasions.choose(ridx))
				rb.focus_mode = Control.FOCUS_ALL
				rb.name = "TakeReward%d" % i
				card.add_child(rb)
				_reward_plaque(row, card, i, crowded)
				continue
			var d := Reg.get_def(str(o["rune"]))
			var head := HBoxContainer.new()
			head.add_theme_constant_override("separation", 8)
			head.add_child(Kit.rune_icon(str(o["rune"]), 3))
			var name_l := UI.label("%s %s" % [Loc.t(str(d["name"])), ROMAN[int(o["level"])]], 18, Color(view.RUNE_COL.get(str(o["rune"]), Color.WHITE)))
			name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			head.add_child(name_l)
			card.add_child(head)
			card.add_child(UI.label(Loc.t(CATEGORY_NAMES.get(str(d["category"]), "")), 12, UI.MUTED))
			var desc := UI.label(rune_desc(str(o["rune"]), int(o["level"])), 13 if crowded else 15, Kit.PAPER)
			desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			desc.custom_minimum_size = Vector2(card_width, description_height)
			card.add_child(desc)
			_reward_pair_line(card, str(o.rune), loose, card_width, crowded)
			var spacer := Control.new()
			spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
			card.add_child(spacer)
			var b := Kit.refine_hud_button(Kit.small_button(Loc.t("Take"), card_width, 36), true, 4)
			b.add_theme_font_size_override("font_size", 15)
			b.focus_mode = Control.FOCUS_ALL
			b.name = "TakeReward%d" % i
			var idx: int = i
			b.pressed.connect(func(): sp.invasions.choose(idx))
			var actions := HBoxContainer.new()
			card.add_child(actions)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			actions.add_child(b)
			var price: String = sp.invasions.bell_price(i)
			if not price.is_empty():
				b.custom_minimum_size.x = 0
				var ring := Kit.refine_hud_button(Kit.small_button(Loc.t("Take ×2"), 112, 36), false, 4)
				ring.name = "RingBell%d" % i
				ring.icon = Kit.face(price)
				ring.add_theme_constant_override("icon_max_width", 28)
				ring.add_theme_font_size_override("font_size", 14)
				var enemy: Dictionary = Defs.ENEMIES[price]
				ring.tooltip_text = Loc.t("%s joins the boss with +75%% HP.") % Loc.t(str(enemy["name"])) + "\n" + Loc.t(GUARD_HINTS[price])
				ring.focus_mode = Control.FOCUS_ALL
				ring.pressed.connect(_ring_bell.bind(i))
				actions.add_child(ring)
			_reward_plaque(row, card, i, crowded)
		if sp.state.wave > 0:
			var eb := Kit.small_button(Loc.t("Take %d essence instead") % int(sp.state.reward["essence"]), 300, 30)
			eb.focus_mode = Control.FOCUS_ALL
			eb.pressed.connect(func(): sp.invasions.choose(-1))
			var footer := HBoxContainer.new()
			box.add_child(footer)
			footer.add_child(eb)
			if not sp.invasions.bell_price(0).is_empty():
				footer.add_child(UI.label(Loc.t("×2 adds the pictured elite to the boss guard (+75% HP)."), 13, Kit.BRASS))
	else:
		if Expedition.can_cross(sp.state):
			_build_rift_choice(box)
			return
		var won := ph == "won"
		_chime_result(box)
		var legacy := Chime.legacy(sp.state, won) if sp.state.expedition.is_empty() else {}
		if not legacy.is_empty():
			var hint := Loc.t("%s can return in your next run.") % Loc.t(legacy.name)
			if legacy.rank > 0:
				hint = Loc.t("%s awaits · Rank %d · Fight or recruit next run") % [Loc.t(Chime.wolf(legacy)), legacy.rank]
			box.add_child(UI.label(hint, 15, Kit.BRASS))
		box.add_child(UI.label(Loc.t("Expedition complete") if won and not sp.state.expedition.is_empty() else (Loc.t("The sprout has taken root") if won else Loc.t("The Core has shattered")), 22, UI.GOLD if won else Color(1.0, 0.6, 0.5)))
		if not won:
			var loss := WaveDebrief.defeat_line(sp.state.wave_report)
			if not loss.is_empty():
				var verdict := UI.label(loss, 14, Kit.HUD_AMBER)
				verdict.name = "FinalDamageSource"
				verdict.custom_minimum_size.x = 462
				verdict.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				box.add_child(verdict)
			if bool(sp.state.wave_report.get("escort_flank", false)):
				var route_hint := UI.label(Loc.t("The escort entered from two sides."), 13, Kit.CYAN)
				route_hint.name = "FinalRouteHint"
				route_hint.custom_minimum_size.x = 462
				route_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				box.add_child(route_hint)
		var st: Dictionary = sp.state.stats
		var lines := [
			Kit.run_waves(int(st.get("waves_cleared", 0)), sp.invasions.total_waves(), int(sp.state.mods.get("tutorial", 0)) > 0),
			Loc.t("Invaders defeated: %d") % int(st.get("invaders_killed", 0)),
			Loc.t("Creatures summoned: %d · fallen: %d") % [int(st.get("creatures_born", 0)), int(st.get("creatures_lost", 0))],
			Loc.t("Fusions discovered: %d") % sp.state.book.size(),
			Kit.run_live_time(float(sp.state.live_seconds)),
		]
		for l in lines:
			box.add_child(UI.label(l, 14, Color(0.92, 0.9, 1.0)))
		var bulwark := WaveDebrief.bulwark_line(sp.state.wave_report)
		if not bulwark.is_empty():
			box.add_child(UI.label(bulwark, 14, Kit.CYAN))
		var salvage := WaveDebrief.outpost_line(sp.state.wave_report)
		if not salvage.is_empty():
			box.add_child(UI.label(salvage, 14, Kit.CYAN))
		var earned_memory := UI.label(Loc.t("Memory gained: +%d") % int(sp.state.story.get("memory", 0)), 15, Color("51c8d6"))
		earned_memory.name = "FinalMemory"
		box.add_child(earned_memory)
		if not sp.state.expedition.is_empty():
			var parts: Array = sp.state.story.get("memory_parts", [])
			if parts.size() >= 4:
				var memory_parts := PackedStringArray()
				for part in [[0, "days %d"], [1, "rooting %d"], [2, "tasks %d"], [3, "bosses %d"]]:
					if int(parts[part[0]]) > 0:
						memory_parts.append(Loc.t(part[1]) % int(parts[part[0]]))
				var detail := UI.label(" · ".join(memory_parts), 12, UI.MUTED)
				detail.name = "FinalMemoryBreakdown"
				box.add_child(detail)
			for id in ExpeditionLegacy.earned(sp.state):
				box.add_child(UI.label(Loc.t("Inheritance milestone: %s") % Loc.t(ExpeditionLegacy.PACKS[id]["name"]), 14, Kit.CYAN))
		var brow := HBoxContainer.new()
		brow.add_theme_constant_override("separation", 10)
		box.add_child(brow)
		var nb := Kit.refine_hud_button(UI.primary(Loc.t("Fall asleep") if sp.state.expedition.is_empty() else Loc.t("View inheritances"), Vector2(220, 44)), true)
		if practice:
			nb.text = Loc.t("Return to menu")
		nb.name = "FinalSettlement"
		nb.pressed.connect(_fall_asleep)
		brow.add_child(nb)
		var rb := Kit.small_button(Loc.t("Play again"), 200, 44)
		rb.pressed.connect(_restart)
		brow.add_child(rb)


func _build_rift_choice(box: VBoxContainer) -> void:
	box.custom_minimum_size.x = 530
	box.add_child(UI.label(Loc.t("Act II cleared · The Rift splits" if int(sp.state.expedition["act"]) == 1 else "Act I cleared · The Core can travel"), 22, Kit.GOLD))
	var destinations := Expedition.destinations(sp.state)
	if destinations.size() == 1:
		box.add_child(UI.label(Loc.t("Next: Act II · Flooded Mines"), 16, Kit.CYAN))
	else:
		_build_rift_destinations(box, destinations)
	var divider := HSeparator.new()
	box.add_child(divider)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var hall_column := VBoxContainer.new()
	hall_column.name = "RiftHall"
	hall_column.custom_minimum_size.x = 258
	hall_column.add_theme_constant_override("separation", 5)
	row.add_child(hall_column)
	hall_column.add_child(UI.label(Loc.t("Pick a hall on the map"), 14, Kit.GOLD))
	var cargo_column := VBoxContainer.new()
	cargo_column.name = "RiftCargo"
	cargo_column.custom_minimum_size.x = 258
	cargo_column.add_theme_constant_override("separation", 5)
	row.add_child(cargo_column)
	cargo_column.add_child(UI.label(Loc.t("Supplies to carry"), 14, Kit.GOLD))
	var summary := UI.label(_rift_loading_summary(), 13, Kit.CYAN)
	summary.name = "RiftLoadout"
	summary.custom_minimum_size.x = 530
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.mouse_filter = Control.MOUSE_FILTER_STOP
	summary.tooltip_text = Loc.t("Survivors keep experience, forms and gear. A carried Gate keeps its runes and paid summons.")
	for id in ExpeditionLegacy.earned(sp.state):
		summary.tooltip_text += "\n" + Loc.t("Inheritance milestone: %s") % Loc.t(ExpeditionLegacy.PACKS[id]["name"])
	box.add_child(summary)
	RiftLoadout.halls(hall_column, sp, func(hall: int):
		sp.state.expedition["rift_hall"] = hall
		summary.text = _rift_loading_summary()
		_refresh_rift_risks(box, destinations, hall))
	RiftLoadout.supplies(cargo_column, sp.state, func(kind: String):
		sp.state.expedition["rift_cargo"] = kind)
	_refresh_rift_risks(box, destinations, Expedition.pending_hall(sp))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	box.add_child(buttons)
	var cross := Kit.refine_hud_button(UI.primary(Loc.t("Open the Rift"), Vector2(258, 44)), true)
	cross.name = "OpenRift"
	cross.focus_mode = Control.FOCUS_ALL
	cross.disabled = destinations.size() > 1 and not destinations.has(str(sp.state.expedition.get("rift_destination", "")))
	cross.pressed.connect(_cross_rift)
	buttons.add_child(cross)
	var later := Kit.small_button(Loc.t("Save and continue later"), 258, 44)
	later.add_theme_font_size_override("font_size", 14)
	later.name = "RiftSaveForLater"
	later.pressed.connect(_save_and_exit)
	buttons.add_child(later)
	if not cross.disabled:
		cross.grab_focus()
	if not rift_error.is_empty():
		var problem := UI.label(rift_error, 14, Kit.HUD_AMBER)
		problem.custom_minimum_size.x = 530
		problem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(problem)


## Preview the same manifest the actual transition will restore, not a second carry-over rule.
func _rift_loading_summary() -> String:
	var draft := Expedition.manifest(sp, Expedition.pending_hall(sp), Expedition.pending_cargo(sp.state))
	if draft.is_empty():
		return ""
	var carried: Array = draft["organs"]
	var runes := (draft["runes"] as Array).size() + (draft["core"]["runes"] as Array).size()
	var orders := 0
	for building in carried:
		runes += (building["runes"] as Array).size()
		orders += (building.get("breeding", {}).get("queue", []) as Array).size()
	var roster := Loc.t("Travellers: %d") % (draft["units"] as Array).size()
	var abandoned: int = sp.state.runes.size() - runes
	var stones := Loc.t("Runes: %d travel") % runes if abandoned == 0 else Loc.t("Runes: %d travel · %d left behind") % [runes, abandoned]
	return roster + "   |   " + stones + ("   |   " + (Loc.t("Paid summons: %d") % orders) if orders > 0 else "")


func _build_rift_destinations(box: VBoxContainer, destinations: Array) -> void:
	box.add_child(UI.label(Loc.t("Choose the next area"), 15, Kit.CYAN))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var group := ButtonGroup.new()
	for id in destinations:
		var labs: bool = id == "biome.labs"
		var accent: Color = Kit.CYAN if labs else Kit.HUD_AMBER
		var card := VBoxContainer.new()
		card.custom_minimum_size.x = 258
		card.add_theme_constant_override("separation", 3)
		row.add_child(card)
		var b := Kit.small_button(Loc.t(str(Defs.BIOMES[id]["name"])), 258, 58)
		b.name = "RiftLabs" if labs else "RiftAsh"
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_stylebox_override("normal", Kit.box(Color("#111b22") if labs else Color("#211619"), accent.darkened(0.54), 6, 8))
		b.add_theme_stylebox_override("hover", Kit.box(Color("#18272c") if labs else Color("#312123"), accent, 6, 8))
		b.add_theme_stylebox_override("pressed", Kit.box(Color("#243235") if labs else Color("#3d2c24"), Kit.GOLD, 6, 8, 2))
		var emblem := Kit.tex("tile.terminal" if labs else "icon.rune.fire").get_image()
		emblem.resize(emblem.get_width() * 2, emblem.get_height() * 2, Image.INTERPOLATE_NEAREST)
		b.icon = ImageTexture.create_from_image(emblem)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		b.add_theme_constant_override("icon_max_width", 32)
		b.add_theme_constant_override("h_separation", 8)
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_ALL
		b.button_group = group
		b.set_pressed_no_signal(str(sp.state.expedition.get("rift_destination", "")) == id)
		card.add_child(b)
		var risk := UI.label("", 13, Kit.HUD_AMBER)
		risk.name = "RiftLabsRisk" if labs else "RiftAshRisk"
		risk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		risk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		risk.mouse_filter = Control.MOUSE_FILTER_STOP
		card.add_child(risk)
		b.pressed.connect(func():
			sp.state.expedition["rift_destination"] = id
			var start: Button = box.find_child("OpenRift", true, false)
			if start != null:
				start.disabled = false)


func _refresh_rift_risks(box: VBoxContainer, destinations: Array, hall: int) -> void:
	if destinations.size() < 2:
		return
	var profile := RiftRisks.profile(sp, hall, Expedition.pending_cargo(sp.state))
	for id in destinations:
		var risk: Label = box.find_child("RiftLabsRisk" if id == "biome.labs" else "RiftAshRisk", true, false)
		if risk == null:
			continue
		var advice := RiftRisks.advice(profile, id)
		risk.text = str(advice.get("headline", ""))
		risk.tooltip_text = str(advice.get("text", ""))
		var route: Button = box.find_child("RiftLabs" if id == "biome.labs" else "RiftAsh", true, false)
		var lore := "The Collector steals socketed runes. Use terminals to redirect lockdowns." if id == "biome.labs" else "Fire spreads across the floor. Frost slows the Colossus."
		route.tooltip_text = Loc.t(lore) + "\n\n" + risk.tooltip_text
		risk.add_theme_color_override("font_color", Kit.HUD_AMBER if bool(advice.get("warn", false)) else Kit.CYAN)


func _cross_rift() -> void:
	if rift_playing:
		return
	var rift_hall := Expedition.pending_hall(sp)
	var cargo := Expedition.pending_cargo(sp.state)
	var candidate = Expedition.prepare_leg(sp, rift_hall, cargo, str(sp.state.expedition.get("rift_destination", "")))
	if candidate == null:
		rift_error = Loc.t("The Rift could not anchor this hall. Choose another hall or take only the Core.")
		modal_sig = ""
		return
	rift_playing = true
	rift_error = ""
	modal.hide()
	modal_dim.hide()
	pause_panel.hide()
	_clear_creature_selection()
	_select("")
	var hidden_layers: Array[CanvasLayer] = []
	for child in get_children():
		if child is CanvasLayer and child.visible:
			hidden_layers.append(child)
			child.hide()
	# Establish the actual Core first, regardless of how far out the chosen hall is.
	var heart_pos: Vector2 = view.organ_rect(sp.organs.heart_uid()).get_center() - Vector2(0, 7)
	var cut := RiftSequence.new()
	cut.core_sprite = view.tex("organ.heart")
	cut.from_name = Loc.t("Act II · Flooded Mines" if int(candidate.expedition["act"]) == 2 else "Act I · Forgotten Catacombs")
	cut.to_name = Loc.t("Act II · Flooded Mines")
	if int(candidate.expedition["act"]) == 2:
		cut.to_name = Loc.t("Act III · %s") % Loc.t(str(Defs.BIOMES[candidate.biome_id]["name"]))
	cut.caption = Loc.t("THE WANDERING CORE")
	if rift_hall >= 0:
		var hall_name := _hall_title(rift_hall).get_slice(" · ", 0)
		var machines: Array[String] = []
		for uid in sp.state.organs:
			if int(uid) == sp.organs.heart_uid() or Expedition.room_of(sp, int(uid)) != rift_hall:
				continue
			var o: Dictionary = sp.state.organs[uid]
			var name := Loc.t(str(Reg.get_def(str(o["def"]))["name"]))
			var level := clampi(int(o.get("level", 1)), 1, 3)
			if level > 1:
				name += " " + ["I", "II", "III"][level - 1]
			machines.append(name)
		var cargo_name := hall_name
		if machines.size() == 1:
			cargo_name += " · " + machines[0]
		cut.tow_label = Loc.t("On tow: %s") % cargo_name
	cut.skip_label = Loc.t("Space / Esc · Skip animation")
	cam.offset = Vector2.ZERO
	var heart_frame := heart_pos + Vector2(0, 22) / cam.zoom
	if DisplayServer.get_name() != "headless":
		var slide := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		slide.tween_property(cam, "position", heart_frame, 0.30)
		await slide.finished
	cam.position = heart_frame
	cam.force_update_scroll()
	if DisplayServer.get_name() != "headless":
		# Render the room itself without moving the on-screen camera to a far corner.
		var snapshot: SubViewport
		if rift_hall >= 0:
			var room: Rect2i = sp.state.grid.rooms[rift_hall]
			snapshot = _rift_room_snapshot(room)
		view.rift_room_capture = true
		view.queue_redraw()
		await RenderingServer.frame_post_draw
		var screen: Image = get_viewport().get_texture().get_image()
		view.rift_room_capture = false
		view.queue_redraw()
		if screen != null and not screen.is_empty():
			cut.old_board = ImageTexture.create_from_image(screen)
			cut.departure_at = view.get_global_transform_with_canvas() * view.to_local(heart_pos)
		if snapshot != null:
			var crop: Image = snapshot.get_texture().get_image()
			if crop != null and not crop.is_empty():
				cut.fragment = ImageTexture.create_from_image(crop)
			snapshot.queue_free()
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	layer.add_child(cut)
	cut.crossing.connect(func():
		if save_campaign and not Saves.save_sprout(candidate):
			modal_sig = ""
			rift_error = Loc.t("Could not save the next act. The old act is intact.")
			return
		campaign = Campaign.from_dict(candidate.expedition["profile"])
		sp.resume(candidate, campaign)
		# Throw away old-world transient rendering (old dead units and sparks must not cross).
		var old_view := view
		view = View.new()
		view.sp = sp
		view.show_network = old_view.show_network
		old_view.hide()
		add_child(view)
		move_child(view, old_view.get_index())
		old_view.queue_free()
		if alert != null:
			alert.view = view
		if minimap != null:
			minimap.view = view
		slowmo_t = 0.0
		sp.slowmo = 1.0
		if white != null:
			white.color.a = 0.0
			white.hide()
		_after_start()
		var room: Rect2i = sp.state.grid.rooms[int(sp.state.expedition["landing"])]
		var footprint: Rect2i = sp.state.expedition.get("annex_footprint", room)
		var world_rect := Rect2(Vector2(footprint.position) * View.CS, Vector2(footprint.size) * View.CS)
		var home := view.organ_rect(sp.organs.heart_uid()).position + Vector2(16.0, 7.5)
		var frame := world_rect.get_center() if rift_hall >= 0 else home
		cam.position = frame + Vector2(0, 42) / cam.zoom
		cam.force_update_scroll()
		var transform := view.get_global_transform_with_canvas()
		var upper := transform * view.to_local(world_rect.position)
		var lower := transform * view.to_local(world_rect.end)
		cut.dock_rect = Rect2(upper, lower - upper)
		cut.home_at = transform * view.to_local(home)
		cut.home_scale = cam.zoom.x
		# The shown Core becomes the real crystal only once it reaches its pedestal.
		view.rift_room_capture = true
		# The new view is live, but the first night waits until the reveal ends.
		sp.state.paused = true
		music_track = ""
		Sfx.play("level", 0.0))
	cut.core_docked.connect(func():
		view.rift_room_capture = false
		view.queue_redraw())
	cut.finished.connect(func():
		view.rift_room_capture = false
		rift_playing = false
		sp.state.paused = false
		for hud_layer in hidden_layers:
			hud_layer.show()
		_refresh_run()
		layer.queue_free())
	Sfx.play("ability", 0.0)


func _rift_room_snapshot(room: Rect2i) -> SubViewport:
	var shot := SubViewport.new()
	shot.world_2d = World2D.new()
	shot.size = Vector2i(Vector2(room.size) * View.CS * 2.0)
	shot.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(shot)
	var draw_view := View.new()
	draw_view.sp = sp
	draw_view.rift_room_capture = true
	draw_view.t = view.t
	shot.add_child(draw_view)
	var lens := Camera2D.new()
	lens.zoom = Vector2(2, 2)
	lens.position = (Vector2(room.position) + Vector2(room.size) * 0.5) * View.CS
	shot.add_child(lens)
	lens.make_current()
	lens.force_update_scroll()
	return shot


const CATEGORY_NAMES := {"element": "Element", "boost": "Boost", "summon": "Summoning", "event": "Event", "transform": "Transformation"}


func _close_fight() -> int:
	for uid in sp.state.units:
		var u: Dictionary = sp.state.units[uid]
		if str(u["target_kind"]) == "unit" and sp.state.units.has(int(u["target"])) \
				and view.unit_motion_pos(u).distance_to(view.unit_motion_pos(sp.state.units[int(u["target"])])) < 24.0:
			return int(uid)
	return -1


## --run --shot: play automatically for --autoplay ticks, then take the picture.
func _autoplay_shot() -> void:
	var ap = AutoPlayer.new()
	var boss_seen := -1
	for t in autoplay:
		if until_scene != "" and sp.story.active():
			if str(sp.state.story["current"]["id"]) == until_scene:
				while not sp.story.at_choice() and sp.story.current_lines().size() > int(sp.state.story["current"]["i"]) + 1:
					sp.story.advance()
				break
			sp.story.skip()
		if until_boss >= 0:
			if boss_seen < 0 and not sp.bosses.bosses().is_empty():
				boss_seen = t
			if boss_seen >= 0 and t - boss_seen >= until_boss:
				break
		if until_reward >= 0 and sp.state.phase == "reward" and sp.state.wave >= until_reward:
			ap.story(sp)
			if not sp.story.active():
				break
		if sp.state.phase == "reward" and t < autoplay - 1:
			ap.pick(sp)
		if t % 10 == 0:
			if idle_play:
				ap.story(sp)
			else:
				ap.play(sp)
		if sp.invasions.is_over():
			if until_scene != "":
				sp.story.tick(0.0)
				continue
			break
		if sp.state.phase != "reward":
			sp.step()
	if not clean and autoplay > 0:
		bag_panel.visible = false
	var hu: int = sp.organs.heart_uid()
	if hu >= 0:
		cam.position = view.cell_center(sp.organs.cells_of(hu)[0])
	for b in sp.bosses.bosses():
		cam.position = view.unit_screen_pos(sp.state.units[b])
	if open_def == "roster":   # Design 6.4 screenshot
		roster_panel.visible = true
		roster_sig = ""
		_refresh_roster()
	elif open_def == "bag":
		bag_panel.visible = true
		bag_sig = ""
	elif open_def != "":
		for uid in sp.state.organs:
			if str(sp.state.organs[uid]["def"]) == open_def:
				_open_structure(int(uid))
				break
	_refresh_run()
	cam.zoom = Vector2(shot_zoom, shot_zoom)
	_clamp_cam()
	if shot_tool != "":
		_select(shot_tool)
	view.show_network = shot_network
	if shot_hall != "":
		for ri in sp.state.grid.rooms.size():
			if sp.halls.kind(ri) == shot_hall:
				cam.position = view.cell_center(sp.state.grid.room_center(ri))
				break
	if hover_at.x >= 0.0:
		Input.warp_mouse(hover_at)
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shot_path)
	print("SHOT ", shot_path)
	if shot_frames > 0:
		Input.warp_mouse(Vector2(2, 700))
		var ap2 = AutoPlayer.new()
		for k in 1200:   # play on until a fight happens
			if _close_fight() >= 0 or sp.invasions.is_over():
				break
			if sp.state.phase == "reward":
				ap2.pick(sp)
			if k % 10 == 0:
				ap2.play(sp)
			sp.step()
		for uid in sp.state.units:   # follow a fight: a unit hitting someone right next to it
			var u: Dictionary = sp.state.units[uid]
			if str(u["target_kind"]) == "unit" and sp.state.units.has(int(u["target"])) \
					and view.unit_motion_pos(u).distance_to(view.unit_motion_pos(sp.state.units[int(u["target"])])) < 24.0:
				cam.position = view.unit_screen_pos(u)
				_clamp_cam()
				break
		for i in shot_frames:
			if i % 2 == 0 and sp.state.phase != "reward" and not sp.invasions.is_over():
				sp.step()
			await get_tree().create_timer(0.05).timeout
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img = img.get_region(Rect2i(320, 180, 640, 360))
			img.save_png(shot_path.get_basename() + "_%03d.png" % i)
	get_tree().quit()


## Rune bag [I]: free runes, merging, and the Rune Book progress.
func _refresh_bag() -> void:
	if not bag_panel.visible:
		return
	var sig := str(sp.state.book.size()) + ":"
	for rid in sp.state.runes:
		sig += "%s/%s/%s," % [rid, sp.state.runes[rid]["level"], sp.state.runes[rid]["host"]]
	if sig == bag_sig:
		return
	bag_sig = sig
	for ch in bag_box.get_children():
		ch.queue_free()
	bag_box.add_child(Kit.header(Loc.t("Runes  [I]")))
	var groups := {}
	for rid in sp.runes.free_runes():
		var r: Dictionary = sp.state.runes[rid]
		var key := "%s|%d" % [r["rune"], r["level"]]
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(rid)
	var keys: Array = groups.keys()
	keys.sort()
	if keys.is_empty():
		var none := UI.label(Loc.t("No free runes. Runes in structures are shown on their panels."), 12, UI.MUTED)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.custom_minimum_size = Vector2(340, 0)   # keeps the bag clear of the phase pill
		bag_box.add_child(none)
	for key in keys:
		var ids: Array = groups[key]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var r: Dictionary = sp.state.runes[ids[0]]
		row.add_child(Kit.rune_icon(str(r["rune"]), 2))
		var l := UI.label("%s ×%d" % [rune_label(ids[0]), ids.size()], 13, Color("e4d8ff"))
		l.custom_minimum_size = Vector2(150, 0)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var tip := rune_desc(str(r["rune"]), int(r["level"]))
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.mouse_entered.connect(func(): hover_text = tip)
		l.mouse_exited.connect(func(): hover_text = "")
		row.add_child(l)
		if ids.size() >= 2 and sp.runes.can_merge(ids[0], ids[1])["ok"]:
			var mb := Kit.small_button(Loc.t("Merge → %s") % ROMAN[int(r["level"]) + 1], 110, 26)
			mb.add_theme_font_size_override("font_size", 12)
			var a: int = ids[0]
			var b: int = ids[1]
			mb.pressed.connect(func(): sp.runes.merge(a, b))
			row.add_child(mb)
		bag_box.add_child(row)
	bag_box.add_child(UI.label(Loc.t("Rune Book: %d of %d fusions found") % [sp.state.book.size(), Defs.RECIPES.size()], 12, UI.MUTED))
	for rc in sp.state.book:
		var d: Dictionary = Defs.RECIPES[rc]
		var t := UI.label("✦ " + Loc.t(str(d["name"])), 12, Color(str(d["glow"])))
		var tip2 := Loc.t(str(d["desc"]))
		t.mouse_filter = Control.MOUSE_FILTER_STOP
		t.mouse_entered.connect(func(): hover_text = tip2)
		t.mouse_exited.connect(func(): hover_text = "")
		bag_box.add_child(t)
	bag_box.add_child(UI.label(Loc.t("Click a structure to set runes in it."), 12, UI.MUTED))


func _refresh_log() -> void:
	if not log_panel.visible:
		return
	var lines: Array = [Loc.t("Combat log  [L]")]
	var entries: Array = sp.state.combat_log.slice(maxi(0, sp.state.combat_log.size() - 10))
	entries.reverse()
	for e in entries:
		var d: Array = CombatLog.describe(e)
		var args: Array = []
		for a in d[1]:
			args.append(Loc.t(str(a)))
		lines.append("• " + Loc.t(str(d[0])) % args)
	if entries.is_empty():
		lines.append(Loc.t("No one has died yet."))
	log_label.text = "\n".join(lines)


## Opens one family's row of machines above the dock ("" closes them all).
func _open_family(fid: String) -> void:
	if not fid.is_empty():
		_clear_creature_selection()
	open_family = fid
	for f in flyouts:
		(flyouts[f] as Control).get_parent().visible = str(f) == fid
		(family_buttons[f] as Button).set_pressed_no_signal(str(f) == fid)


func _select(id: String) -> void:
	if family_of.has(id) and open_family != str(family_of[id]):
		_open_family(str(family_of[id]))   # a number key shows where the machine lives
	if _closed(id) or _benched(id) or (id.begins_with("cmd.") and _closed("organ.nerve_node")):
		_show_banner(_open_hint(id if not id.begins_with("cmd.") else "organ.nerve_node"))
		return
	_clear_creature_selection()
	order_members.clear()
	tool = "" if tool == id else id
	for k in buttons:
		(buttons[k] as Button).set_pressed_no_signal(k == tool)
	view.ghost_def = "seal" if tool == "cmd.seal" else (tool if tool != "" and tool != "cut" and not tool.begins_with("cmd.") else "")
	_refresh_drill_sites()
	if tool == "organ.ore_drill":
		_show_banner(Loc.t("Deep Drill: green seams are ready; amber seams need a link. Both appear on the minimap.") if not view.drill_sites.is_empty()
			else Loc.t("Deep Drill: no available ore seams. Check the cost and occupied or depleted deposits."))


## Only offer productive, unoccupied sites the real placement validator accepts.
func _refresh_drill_sites() -> void:
	_drill_hint_refresh = 0.35
	view.drill_sites.clear()
	if tool != "organ.ore_drill":
		return
	var g = sp.state.grid
	for i in g.tissue.size():
		if int(g.tissue[i]) != Grid.T_ORE:
			continue
		var cell := Vector2i(i % g.w, i / g.w)
		if _drill_ore_left(cell) <= 0.0 or not sp.organs.can_place(tool, cell)["ok"]:
			continue
		var join: Dictionary = sp.organs.join_info(tool, cell)
		# Amber locates the seam even when the complete placement is not yet possible.
		view.drill_sites[cell] = bool(join["reachable"]) and sp.economy.can_afford(sp.organs.joined_cost(tool, join["route"]))


func _drill_ore_left(cell: Vector2i) -> float:
	return float(sp.state.ore_left.get("%d,%d" % [cell.x, cell.y], Defs.ORE["stock"]))


func _unhandled_input(e: InputEvent) -> void:
	if chime_details and modal.visible and e is InputEventKey and e.pressed:
		if e.keycode == KEY_ESCAPE:
			_show_chime(wolf_confirm)
		return
	if rift_playing:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		var k: int = Keys.translate(e.keycode)   # stage 14: rebound keys
		if settings_open != null:
			return
		if pause_panel.visible:
			if k == KEY_ESCAPE:
				_toggle_pause_menu()
			return
		if sp.story.active():
			if k in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] and not sp.story.at_choice():
				sp.story.advance()
			return
		if modal.visible and sp.state.phase == "reward" and not pause_panel.visible and settings_open == null:
			if e.keycode >= KEY_1 and e.keycode <= KEY_9:
				var take := modal.find_child("TakeReward%d" % (e.keycode - KEY_1), true, false) as Button
				if take != null and take.is_visible_in_tree() and not take.disabled:
					take.grab_focus()
				get_viewport().set_input_as_handled()
			if k != KEY_ESCAPE:
				return
		if k in [KEY_F1, KEY_F2, KEY_F3] and not (modal.visible or howto.visible or roster_open() or bag_panel.visible or archive_panel.visible):
			var family := str(FAMILIES[k - KEY_F1][0])
			_open_family("" if family == open_family else family)
			get_viewport().set_input_as_handled()
			return
		if run_mode and k == KEY_U:
			_toggle_creature_roster()
			return
		if run_mode and k == KEY_M:
			archive_panel.visible = not archive_panel.visible
			if archive_panel.visible:
				_fill_archive()
			return
		if run_mode and k in [KEY_E, KEY_W, KEY_B, KEY_Y, KEY_D]:
			return   # debug keys are sandbox only
		if run_mode and k == KEY_R and not sp.invasions.is_over():
			return
		if k >= KEY_1 and k <= KEY_9:
			for tid in TOOL_KEYS:
				if str(TOOL_KEYS[tid]) == str(k - KEY_0):
					_select(tid)
		match k:
			KEY_C: _toggle_channel_laying()
			KEY_X: _toggle_channel_removal()
			KEY_TAB:
				_toggle_speed()
			KEY_HOME, KEY_BACKSPACE:
				if sp.organs.heart_uid() >= 0:
					cam.position = view.cell_center(sp.organs.cells_of(sp.organs.heart_uid())[0])
					_clamp_cam()
			KEY_ESCAPE:
				if roster_open():
					roster_panel.hide()
				elif view.carry_uid >= 0:
					_clear_creature_selection()
				elif open_family != "" and tool == "":
					_open_family("")
				elif run_mode and tool == "":
					_toggle_pause_menu()
				else:
					_select("")
			KEY_SPACE: sp.state.paused = not sp.state.paused
			KEY_R: _new_map(randi() % 100000)
			KEY_D:
				if view.hover_uid >= 0:
					sp.organs.damage(view.hover_uid, 25.0, "physical")
			KEY_S:
				if view.hover_uid >= 0:
					sp.organs.set_dormant(view.hover_uid, not bool(sp.state.organs[view.hover_uid].get("dormant", false)))
			KEY_P:
				if view.hover_uid >= 0:
					sp.organs.cycle_priority(view.hover_uid)
			KEY_A:
				if view.hover_uid >= 0:
					sp.organs.reabsorb(view.hover_uid)
			KEY_B:
				sp.economy.add_body("body.pilgrim")
			KEY_Z:
				sp.creatures.embody_zero()
			KEY_Q:
				sp.creatures.zero_storm()
			KEY_E:
				_send_invader()
			KEY_W:
				for i in 3:
					_send_invader()
			KEY_F:
				_select("cmd.focus")
			KEY_V:
				_select("cmd.protect")
			KEY_T:
				_select("cmd.seal")
			KEY_H:
				sp.commands.issue("command.regen", null)
			KEY_L:
				log_panel.visible = not log_panel.visible
			KEY_N: _toggle_network()
			KEY_I:
				bag_panel.visible = not bag_panel.visible
				bag_sig = ""
				if bag_panel.visible:
					_open_genes("")
			KEY_Y:
				for r in Defs.RUNES:
					sp.runes.add_rune(r)
			KEY_G:
				var near := _unit_under(view.get_global_mouse_position())
				if near >= 0 and str(sp.state.units[near]["team"]) == "abyss":
					_open_genes(str(sp.state.units[near]["def"]))
				elif view.hover_uid >= 0:
					_open_genes(str(sp.state.organs[view.hover_uid]["def"]))
	elif e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and e.pressed:
		# integer zoom only: pixel art stays crisp
		var before := view.get_global_mouse_position()
		var z := clampf(cam.zoom.x + (1.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0), 1.0, 4.0)
		cam.zoom = Vector2(z, z)
		cam.force_update_scroll()
		cam.position += before - view.get_global_mouse_position()
		_clamp_cam()
		cam.force_update_scroll()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_MIDDLE:
		panning = e.pressed
	elif e is InputEventMouseMotion and panning:
		cam.position -= e.relative / cam.zoom.x
		_clamp_cam()
	elif e is InputEventMouseMotion and drag_from.x >= 0.0 and tool == "" and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		# Design 6.1: drag the map with the left button on the floor
		if dragging or e.position.distance_to(drag_from) > 6.0:
			dragging = true
			cam.position -= e.relative / cam.zoom.x
			_clamp_cam()
	elif e is InputEventMouseButton and (modal.visible or sp.story.active() or pause_panel.visible or howto.visible or settings_open != null):
		return
	elif e is InputEventMouseButton:
		var world: Vector2 = view.get_global_transform_with_canvas().affine_inverse() * e.position
		var c := view.cell_at(world)
		if e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			if view.carry_uid >= 0:
				_clear_creature_selection()
			elif tool != "":
				_select("")
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed and alert.click(e.position):
				_clamp_cam()
				return
			if not e.pressed and creature_press != Vector2.INF:
				var moved: bool = e.position.distance_to(creature_press) > 6.0
				creature_press = Vector2.INF
				if moved:
					_drop_carried(c)
				return
			drag_from = e.position if e.pressed else Vector2(-1, -1)
			if not e.pressed:
				dragging = false
			painting = e.pressed
			if e.pressed:
				if tool == "" and run_mode:
					var cu := _unit_under(world, true)
					if cu >= 0:
						_select_creature_on_map(cu, e.position, e.shift_pressed)
						return
					if view.carry_uid >= 0:
						painting = false
						drag_from = Vector2(-1, -1)
						_drop_carried(c)
						return
				if tool == "":
					var ou: int = sp.state.grid.organ_at(c) if sp.state.grid.in_bounds(c) else -1
					var fid := _find_at(c)
					if ou < 0 and fid != "" and run_mode and sp.story.find(fid):
						return
					if ou >= 0 and run_mode and sp.chorus.is_seized(ou):
						if not sp.chorus.name_voice(ou):
							_show_banner(Loc.t("Not enough mana to name the voice (%d).") % int(sp.chorus.name_cost()))
						return
					if run_mode and sp.state.grid.in_bounds(c) and sp.state.grid.tissue_at(c) == Grid.T_NOTE:
						if sp.story.take_note():
							sp.state.grid.tissue[sp.state.grid.idx(c)] = Grid.T_FLESH
						return
					if run_mode and sp.fire.active() and sp.state.grid.on_fire(c):
						var fwhy: String = sp.fire.player_quench(c)
						if fwhy != "":
							_show_banner(Loc.t(fwhy))
						return
					if ou < 0 and run_mode and sp.quarantine.active() and str(sp.state.phase) == "prep" and sp.quarantine.room_of_door(c) >= 0:
						var room: int = sp.quarantine.room_of_door(c)
						var why: String = sp.quarantine.toggle(room)
						if why != "":
							_show_banner(Loc.t(why))
						else:
							var planned: bool = sp.state.quarantine_plan.has(room)
							_show_banner(Loc.t("Hall added to the quarantine plan" if planned else "Hall removed from the quarantine plan"))
						return
					_open_structure(ou)
				_apply(c, e.shift_pressed)
	elif e is InputEventMouseMotion:
		var c := view.cell_at(view.get_global_mouse_position())
		if painting and tool == "channel":
			_apply(c, false)


## The biome rule at a glance: what the water / spores / roots are doing right now.
func _refresh_rule_chip() -> void:
	var b := str(sp.state.biome_id)
	var txt := ""
	var tipt := Loc.t(str(Defs.BIOMES.get(b, {}).get("desc", "")))
	match b:
		"biome.mines":
			var pumps: Array = sp.water.pumps()
			txt = Loc.t("Pumps: %d of %d yours") % [sp.water.seized_count(), pumps.size()]
			if str(sp.state.phase) == "wave":
				var left := ceili(float(Defs.WATER["pulse_period"]) - float(sp.state.water_t))
				txt += "  ·  " + (Loc.t("CURRENT!") if bool(sp.state.water_warn) else Loc.t("current in %d s") % left)
			elif not (sp.state.water_plan as Array).is_empty():
				var forecast := MinesArt.spread(sp)
				txt += "  ·  " + Loc.t("Flood: %d") % forecast["flood"].size()
				if not forecast["dam"].is_empty():
					txt += "  ·  " + Loc.t("held: %d") % forecast["dam"].size()
				tipt = Loc.t("Click to locate a forecast cell. Amber current threatens your creatures; mint current hits invaders only.")
		"biome.crystal":
			txt = Loc.t("Notes of the lullaby: %d of 7") % sp.resonance.notes_found(sp.campaign)
			if str(sp.state.phase) == "wave":
				txt += "  ·  " + Loc.t("song in %d s") % ceili(float(Defs.RESONANCE["period"]) - float(sp.state.song_t))
			tipt = Loc.t("Click to find a singing crystal. The song boosts runed structures and puts bare ones to sleep; it does not affect your creatures.")
		"biome.core":
			txt = Loc.t("The Root sings: everyone outside the starlight is slowed") if sp.root_song.singing() else (Loc.t("the Root sings in %d s") % ceili(float(Defs.ROOT_SONG["period"]) - float(sp.state.root_t)) if str(sp.state.phase) == "wave" else Loc.t("The Root is quiet between waves"))
		"biome.drill":
			var bc: Vector2i = sp.drill.breach()
			if bc.x >= 0:
				txt = Loc.t("The drills break through next wave") + "  ·  " + (Loc.t("JAMMED by a structure") if not sp.drill.pluggers().is_empty() else Loc.t("plug the breach with a structure"))
			else:
				txt = Loc.t("Breaches: %d, jammed: %d") % [int(sp.state.stats.get("drill_breaches", 0)), int(sp.state.stats.get("drill_jams", 0))]
			txt += "  ·  " + Loc.t("allies: %d") % sp.story.allies_count()
		"biome.nerve":
			txt = Loc.t("Seized: %d") % sp.chorus.seized_count()
			if str(sp.state.phase) == "wave":
				var cl := ceili(sp.chorus.period() - float(sp.state.chorus_t))
				txt += "  ·  " + Loc.t("the Chorus in %d s") % cl
			tipt = Loc.t("Click to find a marked installation. Click a seized installation to name the voice and free it.")
			tipt += "\n" + (Loc.t("names are free") if sp.chorus.voiced() else Loc.t("click seized: name (%d mana)") % int(sp.chorus.name_cost()))
		"biome.ash":
			txt = Loc.t("Fire: %d cells") % sp.fire.burning_count()
			if str(sp.state.phase) == "wave":
				txt += "  ·  " + Loc.t("vents in %d s") % ceili(float(Defs.FIRE["vent_period"]) - float(sp.state.vent_t))
			tipt = Loc.t("Click to find a vent. Bright corners mark the imminent flare; filled cells are already burning.")
			tipt += "\n" + Loc.t("click fire: quench (%d mana)") % int(Defs.FIRE["quench_cost"])
		"biome.labs":
			var count: int = sp.state.grid.bulkhead.count(1)
			var prep := str(sp.state.phase) == "prep"
			txt = Loc.t("Closes: %d") % sp.quarantine.dawn_doors().size() if prep else Loc.t("Sealed: %d doors") % count
			txt += "  ·  " + Loc.t("Terminals: %d/%d") % [sp.quarantine.seized_count(), sp.quarantine.terminals().size()]
			tipt = Loc.t("Click to find a bulkhead or terminal. Seize a terminal to change the dawn plan.")
		"biome.fungal":
			txt = Loc.t("Spores: %d cells") % sp.spores.count()
			txt += "  ·  " + (Loc.t("they heal you") if int(sp.state.mods.get("spore_ally", 0)) > 0 else (Loc.t("you bear them") if int(sp.state.mods.get("spore_immune", 0)) > 0 else Loc.t("they poison everyone")))
			if not FungalArt.spread(sp).is_empty():
				tipt = Loc.t("Click to locate a patch that spreads at dawn.")
		"biome.roots":
			var plan: Dictionary = sp.state.roots_plan
			var terrain: Dictionary = sp.roots.terrain_preview()
			txt = Loc.t("Routes shown after the roots move") if not plan.is_empty() else Loc.t("Roots are still")
			if not terrain.get("open", []).is_empty() or not terrain.get("close", []).is_empty():
				tipt = Loc.t("Click to locate a change. A ring opens, a cross grows shut. A rune channel can keep the old route open.")
			if not sp.roots.tactical_opening().is_empty():
				txt = Loc.t("Dawn: a corridor moves" if plan.has("turn") else "Dawn: a shortcut opens")
	var ore_trial: Dictionary = sp.roots.ore_trial()
	if not ore_trial.is_empty():
		txt = Loc.t("Keep the wall") if sp.roots.ore_trial_selected() else Loc.t("Open a path to the ore")
		tipt = Loc.t("Click to change your choice before dawn. The Order can use the shortcut too.")
	rule_chip.visible = txt != "" and str(sp.state.phase) != "sandbox"
	if rule_chip.text != txt:
		rule_chip.text = txt
		rule_chip.reset_size()
		rule_chip.position.x = 1272.0 - rule_chip.size.x
	rule_chip.tooltip_text = tipt
	var hot: bool = (b == "biome.mines" and bool(sp.state.water_warn)) or (b == "biome.core" and bool(sp.state.root_warn))
	rule_chip.modulate = Color(1.3, 1.3, 1.3) if hot and int(Time.get_ticks_msec() / 150) % 2 == 0 else Color.WHITE


func _jump_to_rule() -> void:
	var ore_trial: Dictionary = sp.roots.ore_trial()
	if not ore_trial.is_empty():
		sp.roots.select_ore_trial(not sp.roots.ore_trial_selected())
		var ore: Array = ore_trial["ore"]
		cam.position = view.cell_center(Vector2i(ore[0], ore[1]))
		_clamp_cam(220.0)
		_refresh_rule_chip()
		return
	var cells: Array = []
	match str(sp.state.biome_id):
		"biome.mines":
			var forecast := MinesArt.spread(sp)
			cells.append_array(forecast["flood"])
			cells.append_array(forecast["dam"])
			cells.append_array(sp.water.pumps())
		"biome.labs":
			var status: Dictionary = view.lab_map()
			for c in status["doors"]:
				if status["doors"][c]["kind"] != "open":
					cells.append(c)
			cells.append_array(sp.quarantine.terminals())
		"biome.ash":
			cells = sp.fire.vents()
		"biome.crystal":
			cells = sp.resonance.crystals()
		"biome.core":
			var st: Array = sp.root_song.stars()
			for i in range(0, st.size(), 3):
				cells.append(st[i])
		"biome.drill":
			if sp.drill.breach().x >= 0:
				cells = [sp.drill.breach()]
		"biome.nerve":
			for o in sp.state.organs:
				if sp.chorus.is_seized(int(o)) or int(o) == int(sp.state.chorus_target):
					cells.append(sp.organs.cells_of(int(o))[0])
			if cells.is_empty():
				var ts: Array = sp.chorus.threads()
				for i in range(0, ts.size(), 6):
					cells.append(ts[i])
		"biome.fungal":
			cells.assign(FungalArt.spread(sp))
		"biome.roots":
			var opening: Array = sp.roots.tactical_opening()
			if not opening.is_empty():
				var mid: Array = opening[mini(1, opening.size() - 1)]
				cam.position = view.cell_center(Vector2i(mid[0], mid[1]))
				_clamp_cam(220.0)
				return
			var terrain: Dictionary = sp.roots.terrain_preview()
			cells.append_array(terrain.get("close", []))
			cells.append_array(terrain.get("open", []))
			cells.append_array(terrain.get("held", []))
	if cells.is_empty():
		return
	rule_jump = (rule_jump + 1) % cells.size()
	cam.position = view.cell_center(cells[rule_jump])
	_clamp_cam()


func _in_water_plan(c: Vector2i) -> bool:
	for p in sp.state.water_plan:
		if int(p[0]) == c.x and int(p[1]) == c.y:
			return true
	return false


func _apply(c: Vector2i, shift: bool) -> void:
	match tool:
		"":
			pass
		"channel":
			if shift:
				for p in sp.organs.channel_route(c):
					sp.organs.lay_channel(p)
			else:
				sp.organs.lay_channel(c)
		"cut":
			if view.show_network and sp.organs.cut_channel(c):
				_select("")
				_refresh_network_actions()
				_show_banner(Loc.t("Rune channel removed."))
		"cmd.focus":
			var u := _unit_under(view.get_global_mouse_position())
			if u >= 0 and sp.commands.issue("command.focus", u):
				_select("")
		"cmd.protect":
			var o: int = sp.state.grid.organ_at(c) if sp.state.grid.in_bounds(c) else -1
			if o >= 0 and sp.commands.issue("command.protect", o):
				_select("")
		"cmd.seal":
			if sp.commands.issue("command.seal", c):
				_select("")
		_:
			if sp.organs.place_joined(tool, c) < 0:
				var quote: Dictionary = sp.organs.can_place_joined(tool, c)
				if not quote["ok"]:
					_show_banner(_reason(quote))
			if tool == "organ.ore_drill":
				_refresh_drill_sites()


func _clamp_cam(focus_padding_x := 0.0) -> void:
	var half := Vector2(640, 360) / cam.zoom.x
	var ws: Vector2 = view.world_size() + Vector2(0, 160.0 / cam.zoom.x)   # room for the bars
	var lo := half - Vector2(0, 40.0 / cam.zoom.x)
	var hi := ws - half
	# A rule jump may focus close to a map edge. Leave room for the side HUDs.
	var x_padding := focus_padding_x / cam.zoom.x
	cam.position.x = ws.x * 0.5 if hi.x < lo.x else clampf(cam.position.x, lo.x - x_padding, hi.x + x_padding)
	cam.position.y = ws.y * 0.5 if hi.y < lo.y else clampf(cam.position.y, lo.y, hi.y)


func _process(delta: float) -> void:
	if sp.state == null or rift_playing:
		return
	if tool == "organ.ore_drill":
		_drill_hint_refresh -= delta
		if _drill_hint_refresh <= 0.0:
			_refresh_drill_sites()
	_juice(delta)
	var pan := Vector2(float(Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_UP)))
	if pan != Vector2.ZERO and not (modal.visible or pause_panel.visible or settings_open != null or howto.visible or sp.story.active()):
		cam.position += pan * 600.0 * delta / cam.zoom.x
		_clamp_cam()
	var mouse := get_viewport().get_mouse_position()
	var world := view.get_global_mouse_position()
	var c := view.cell_at(world)
	var g = sp.state.grid
	view.ghost_cell = c
	view.cut_cell = Vector2i(-1, -1)
	view.ghost_route = []
	view.show_reach = tool != "" and not tool.begins_with("cmd.") and tool != "cut" and tool != "organ.ore_drill"
	view.hover_uid = g.organ_at(c) if g.in_bounds(c) else -1
	var text := ""
	if view.carry_uid >= 0:
		for uid in view.squad.duplicate():
			var fighter: Dictionary = sp.state.units.get(uid, {})
			if fighter.get("team") != "abyss":
				view.squad.erase(uid)
		if view.squad.is_empty():
			_clear_creature_selection()
	if view.carry_uid >= 0 and (modal.visible or sp.story.active() or howto.visible or bag_panel.visible or archive_panel.visible):
		_clear_creature_selection()
	if view.carry_uid >= 0:
		var at := c
		var on_map := _over_tactical_map()
		if on_map:
			view.hover_uid = -1
			at = minimap.point_to_cell(minimap.get_local_mouse_position())
		text = _creature_order_tooltip(sp.creatures.hall_at(at))
		if on_map:
			text = ""   # native map tooltip carries the route brief, order bar carries capacity
	elif tool == "channel":
		var ok: Dictionary = sp.organs.can_lay_channel(c) if g.in_bounds(c) else {"ok": false, "reason": "Out of bounds."}
		view.ghost_ok = ok["ok"]
		if Input.is_key_pressed(KEY_SHIFT) and g.in_bounds(c):
			view.ghost_route = sp.organs.channel_route(c)
		text = Loc.t("Carve a rune channel. Shift+click carves the shortest route to the network.") if ok["ok"] else _reason(ok)
	elif tool.begins_with("cmd."):
		var cid := "command." + tool.substr(4)
		var target = c
		if cid == "command.focus":
			target = _unit_under(world)
		elif cid == "command.protect":
			target = g.organ_at(c) if g.in_bounds(c) else -1
		var ok: Dictionary = sp.commands.check(cid, target)
		view.ghost_ok = ok["ok"]
		text = Loc.t(str(Defs.COMMANDS[cid]["desc"])) + "\n" + (Loc.t("Impulses: %d") % int(ok["cost"]) if ok["ok"] else _reason(ok))
	elif tool == "cut":
		view.cut_cell = c if g.has_channel(c) else Vector2i(-1, -1)
		text = Loc.t("Click to remove this rune channel. Right-click to cancel.") if view.cut_cell.x >= 0 else Loc.t("Select a rune channel to remove. Right-click to cancel.")
	elif tool != "":
		var ok: Dictionary = sp.organs.can_place(tool, c)
		view.ghost_ok = ok["ok"]
		var d := Reg.get_def(tool)
		text = Loc.t(str(d["desc"])) + "\n" + Loc.t("Cost: %s · upkeep: %s") % [_cost_text(d.get("cost", {})), _cost_text(d.get("upkeep", {}), true)] if ok["ok"] else _reason(ok)
		if sp.organs.in_core_hall(tool, c):
			text += "\n" + Loc.t("The Core's hall: %d of %d places taken.") % [sp.organs.core_hall_count(), sp.organs.core_hall_cap()]
		if ok["ok"]:
			var join: Dictionary = sp.organs.join_info(tool, c)
			view.ghost_route = join["route"]
			if not bool(join["joined"]):
				if bool(join["reachable"]):
					var cost: Dictionary = sp.organs.joined_cost(tool, join["route"])
					view.ghost_ok = sp.economy.can_afford(cost)
					if view.ghost_ok:
						text += "\n" + Loc.t("Far from the Core's network: a rune channel of %d cells (%s) will be carved to it, so it works at once.") % [(join["route"] as Array).size(), _cost_text(sp.organs.route_cost(join["route"]))]
					else:
						text += "\n" + Loc.t("Not enough %s.") % Loc.t(str(Reg.get_def(sp.economy.missing(cost))["name"]))
				else:
					view.ghost_ok = false
					text += "\n" + Loc.t("No floor path leads to the Core's network from here: the structure would stand asleep.")
		if tool == "organ.ore_drill" and g.in_bounds(c) and g.tissue_at(c) == Grid.T_ORE:
			var ore := _drill_ore_left(c)
			text = (Loc.t("Deep ore: %d remaining.") % ceili(ore) if ore > 0.0
				else Loc.t("This seam has run dry. Look for another one in the far halls.")) + "\n" + text
			if ok["ok"] and ore <= 0.0:
				view.ghost_ok = false
		if ok["ok"] and d.has("vein_bonus"):
			var vraw = d.get("vein_tissue", 1)
			var vts: Array = vraw if vraw is Array else [int(vraw)]
			var vt := int(vts[0])
			var vein_here := false
			var any_vein := false
			for fc in sp.organs.footprint_cells(tool, c):
				vein_here = vein_here or (g.in_bounds(fc) and vts.has(g.tissue_at(fc)))
			for i in g.tissue.size():
				if vts.has(int(g.tissue[i])) and g.is_floor(Vector2i(i % g.w, i / g.w)):
					any_vein = true
					break
			if vt == 1 and (vein_here or any_vein):
				text += "\n" + (Loc.t("On a crystal vein or an old battery: +%s mana per second.") % str(d["vein_bonus"]["resource.energy"]) if vein_here else Loc.t("Tip: on a crystal vein or an old battery it would give more mana."))
			elif vt == Grid.T_CAP and (vein_here or any_vein):
				text += "\n" + (Loc.t("On spore caps: +%s evolution shards per second.") % str(d["vein_bonus"]["resource.genome"]) if vein_here else Loc.t("Tip: on spore caps it would also make evolution shards."))
			elif vein_here or any_vein:
				text += "\n" + (Loc.t("On an essence vein: +%s essence per second.") % str(d["vein_bonus"]["resource.biomass"]) if vein_here else Loc.t("Tip: on an essence vein it would also make essence."))
	elif view.hover_uid >= 0:
		var o: Dictionary = sp.state.organs[view.hover_uid]
		var d := Reg.get_def(str(o["def"]))
		text = "%s — %s  (%d/%d)\n%s\n%s · %s\n%s" % [Loc.t(str(d["name"])), Loc.t(str(STATE_NAMES.get(str(o["state"]), o["state"]))),
			int(ceil(float(o["hp"]))), int(o["max_hp"]), Loc.t(str(d["desc"])),
			Loc.t("Upkeep: %s") % _cost_text(d.get("upkeep", {}), true), Loc.t(PRIORITY_NAMES[int(o.get("priority", 1))]),
			Loc.t("[S] dormant / wake  [P] priority  [A] dismantle (half the cost back)") if str(o["def"]) != "organ.heart" else ""]
		if not bool(o["connected"]):
			text = Loc.t("Not joined to the Core: it sleeps. Click it and press \"Carve a channel\", or lay a rune channel [C] to it.") + "\n" + text
		var og: Array = []
		for m in o.get("mutations", []):
			og.append(Loc.t(str(Reg.get_def(str(m)).get("name", m))))
		if not og.is_empty():
			text += "\n" + Loc.t("Traits: %s") % ", ".join(og)
		if float(o.get("seized_t", 0.0)) > 0.0:
			text += "\n" + Loc.t("Seized by the Chorus: does not work for %d s. Click to name the voice and free it (%d mana).") % [ceili(float(o["seized_t"])), int(sp.chorus.name_cost())]
		text += "\n" + Loc.t("[G] evolution of this structure type")
	elif g.is_entrance(c):
		text = Loc.t("Entrance. Invaders come down here.")
	elif run_mode and _find_at(c) != "":
		text = Loc.t("%s. Click to look closer.") % Loc.t(str(Story.FINDS[_find_at(c)]["name"]))
	elif g.in_bounds(c) and g.tissue_at(c) == Grid.T_SING:
		text = Loc.t("Singing crystal. Every %d s of a wave it sings: invaders nearby fall asleep, your structures with runes shine brighter (wider aura), structures without runes doze off.") % int(Defs.RESONANCE["period"])
	elif g.in_bounds(c) and sp.drill.active() and sp.drill.breach().x >= 0 and absi(c.x - sp.drill.breach().x) <= 1 and absi(c.y - sp.drill.breach().y) <= 1:
		text = Loc.t("The breach. Next wave the Order's drill comes out here and opens a new entrance; half of the wave will use it. A structure within one cell of this spot jams the drill (it loses %d%% of its health) and the tunnel stays shut.") % int(Defs.DRILL["jam_damage"] * 100.0)
	elif g.in_bounds(c) and sp.drill.active() and sp.drill.planned_cell(c):
		text = Loc.t("The drills will bore through this rock when the wave starts.")
	elif g.in_bounds(c) and g.tissue_at(c) == Grid.T_STAR:
		text = Loc.t("Starlit roots. When the Root sings, everyone within reach of this light keeps full speed; in the dark invaders are slowed by half, and your creatures by a quarter.")
	elif g.in_bounds(c) and g.tissue_at(c) == Grid.T_BORE:
		text = Loc.t("A tunnel bored by the Order's drills.")
	elif g.in_bounds(c) and g.tissue_at(c) == Grid.T_THREAD:
		text = Loc.t("A living thread of memory. Invaders walking on it are slowed. During waves the Chorus reaches up through the threads and seizes structures within %d cells of them.") % int(Defs.CHORUS["reach"])
	elif g.in_bounds(c) and g.tissue_at(c) == Grid.T_NOTE:
		var have: int = sp.resonance.notes_found(sp.campaign)
		text = (Loc.t("A note of the lullaby. Click to keep it (%d of 7).") % (have + 1)) if have < 7 else Loc.t("The lullaby is whole.")
	elif g.in_bounds(c) and g.on_fire(c) and sp.fire.active():
		text = Loc.t("Fire. Burns everyone standing in it (not Brood, Burner Priests or the Colossus) and structures on it. Click to quench it for %d mana; an Ice rune in a structure quenches fire in its aura.") % int(Defs.FIRE["quench_cost"])
	elif g.in_bounds(c) and g.tissue_at(c) == Grid.T_EMBER:
		text = Loc.t("Ember vent. Every %d s of a wave it flares up and sets the floor around it alight; it glows first.") % int(Defs.FIRE["vent_period"])
	elif g.in_bounds(c) and g.tissue_at(c) == Grid.T_ASH:
		text = Loc.t("Ash heap. Fire spreads faster over it and burns longer.")
	elif g.in_bounds(c) and g.tissue_at(c) == Grid.T_TERMINAL:
		text = Loc.t("Your quarantine terminal. In preparation, click a hall's doorway to seal it or to keep it open.") if sp.quarantine.seized(c) else Loc.t("Quarantine terminal. Build any structure next to it to seize it: then you choose which halls the quarantine seals.")
	elif g.in_bounds(c) and g.tissue_at(c) == Grid.T_BATTERY:
		text = Loc.t("Old EDEN battery. A Mana Crystal [6] built on it gives +%s mana per second.") % str(Defs.ORGANS["organ.mana_crystal"]["vein_bonus"]["resource.energy"])
	elif g.in_bounds(c) and g.bulkhead[g.idx(c)] == 1:
		text = Loc.t("A sealed bulkhead. Nobody passes until the wave is over.")
	elif sp.quarantine.active() and sp.quarantine.room_of_door(c) >= 0 and str(sp.state.phase) == "prep":
		var planned: bool = (sp.state.quarantine_plan as Array).has(sp.quarantine.room_of_door(c))
		text = (Loc.t("This hall will be sealed when the wave starts.") if planned else Loc.t("A hall's doorway.")) + "\n" + (Loc.t("Click: keep it open / seal it instead.") if sp.quarantine.seized_count() > 0 else Loc.t("Seize a quarantine terminal to change the plan."))
	elif g.in_bounds(c) and g.tissue_at(c) == Grid.T_PUMP:
		text = (Loc.t("Your pump. Its current now strikes only invaders, and harder.") if sp.water.seized(c) else Loc.t("Protocol pump. Every %d s of a wave it sends current through the water connected to it: everyone in that water is shocked. Build any structure next to it to seize it.") % int(Defs.WATER["pulse_period"]))
	elif str(sp.state.phase) == "prep" and _in_water_plan(c):
		if sp.water.can_flood(c):
			text = Loc.t("Water will flood here when the next wave starts. A structure, channel or seal here would dam it.")
		elif MinesArt.spread(sp)["dam"].has(c):
			text = Loc.t("The dam keeps this cell dry at dawn.")
	elif g.in_bounds(c) and g.is_floor(c) and g.tissue_at(c) == Grid.T_WATER and str(sp.state.biome_id) == "biome.mines":
		text = Loc.t("Black water. Slows everyone but the Protocol's Wardens and Soul Wisps. Pumps send current through it; lightning runes arc through it to other invaders.")
	elif str(sp.state.phase) == "prep" and _in_spore_plan(c) and not sp.spores.on_spore(c):
		text = Loc.t("Spores will spread here when the next wave starts.")
	elif sp.spores.on_spore(c):
		text = Loc.t("Spores. They poison and slow invaders, and poison your creatures too, unless Ivara's people are your allies (then they heal). Burner Priests burn them; invaders who die here give evolution shards.") if int(sp.state.mods.get("spore_ally", 0)) == 0 else Loc.t("Spores. Allied with Ivara's people: they heal your creatures and poison invaders.")
	elif g.in_bounds(c) and g.is_floor(c) and g.tissue_at(c) == Grid.T_CAP:
		text = Loc.t("Spore caps. A Summoning Gate [2] built on them gives +%s evolution shards per second.") % str(Defs.ORGANS["organ.incubator"]["vein_bonus"]["resource.genome"])
	elif sp.roots.terrain_preview().get("close", []).has(c):
		text = Loc.t("Roots can close this passage at dawn. A rune channel keeps this cell open.")
	elif sp.roots.terrain_preview().get("open", []).has(c):
		text = Loc.t("These roots will wither when the next wave starts: a new passage opens here.")
	elif sp.roots.terrain_preview().get("held", []).has(c):
		text = Loc.t("Your rune channel holds this passage open.")
	elif g.in_bounds(c) and g.tissue_at(c) == Grid.T_ORE:
		var left: float = float(sp.state.ore_left.get("%d,%d" % [c.x, c.y], Defs.ORE["stock"]))
		text = Loc.t("A seam of deep ore: %d left. Build a Deep Drill [7] on it; ore strengthens structures and feeds the Rune Forge.") % int(left) if left > 0.0 else Loc.t("This seam has run dry. Look for another one in the far halls.")
	elif g.in_bounds(c) and g.tissue_at(c) == Grid.T_VEIN:
		text = Loc.t("Essence vein. A Soul Cauldron [1] built on it gives +%s essence per second. Seekers come for that essence.") % str(Defs.ORGANS["organ.stomach"]["vein_bonus"]["resource.biomass"])
	elif g.in_bounds(c) and not g.is_floor(c) and g.tissue_at(c) == Grid.T_ROOT:
		text = Loc.t("Living roots grew over this passage.")
	elif g.in_bounds(c) and g.tissue_at(c) == 1:
		text = Loc.t("Crystal vein. The old bones of the catacombs turned to crystal: a Mana Crystal [6] built here gives +%s mana per second. Reach it with a rune channel.") % str(Defs.ORGANS["organ.mana_crystal"]["vein_bonus"]["resource.energy"])
	if text == "" and tool == "":
		var near := _unit_under(world)
		if near >= 0:
			var u: Dictionary = sp.state.units[near]
			var d := Reg.get_def(str(u["def"]))
			text = "%s — %s  (%d/%d)" % [Loc.t(str(d["name"])), Loc.t(str(UNIT_STATES.get(str(u["state"]), u["state"]))), int(ceil(float(u["hp"]))), int(float(u["max_hp"]))]
			var genes: Array = []
			for m in u.get("mutations", []):
				genes.append(Loc.t(str(Reg.get_def(str(m)).get("name", m))))
			for x in u.get("defects", []):
				genes.append(Loc.t(str(Reg.get_def(str(x)).get("name", x))))
			for tr in u.get("traits", []):
				if bool(Reg.get_def(str(tr)).get("rare", false)):
					genes.append(Loc.t(str(Reg.get_def(str(tr)).get("name", tr))))
			if not genes.is_empty():
				text += "\n" + Loc.t("Traits: %s") % ", ".join(genes)
			var urn: Dictionary = u.get("runes", {})
			if not urn.is_empty():
				var rl: Array = []
				for k in urn:
					rl.append("%s %s" % [Loc.t(str(Reg.get_def(k)["name"])), ROMAN[clampi(int(urn[k]), 1, 3)]])
				text += "\n" + Loc.t("Runes: %s") % ", ".join(rl)
			for rc in u.get("recipes", []):
				text += "\n✦ %s — %s" % [Loc.t(str(Defs.RECIPES[rc]["name"])), Loc.t(str(Defs.RECIPES[rc]["desc"]))]
			var sk: Dictionary = sp.creatures.skill_of(u)
			if not sk.is_empty() and str(u["team"]) == "abyss":   # Design 6.4
				var cdl := float(u.get("storm_cd" if str(u["def"]) == "species.zero" else "skill_cd", 0.0))
				text += "\n" + Loc.t("Ability: %s — %s") % [Loc.t(str(sk["name"])), Loc.t(str(sk["desc"]))] + ("" if cdl <= 0.0 else "  (%d s)" % ceili(cdl))
			if not (u.get("quirks", []) as Array).is_empty():
				text += "\n" + Loc.t("Quirks: %s") % _quirk_text(u)
			if str(u["team"]) == "abyss" and str(u["def"]) != "species.zero":
				var hri := int(u.get("hall", -1))
				text += "\n" + (Loc.t("Holds this hall: %d of %d. Click to choose a new hall.") % [sp.creatures.garrison(hri).size(), sp.creatures.capacity(hri)] if hri >= 0 \
					else Loc.t("In reserve: it only defends itself. Click to choose a hall."))
			var mk: Array = []
			for m in sp.creatures.marks(u):   # Design 5.13: what the marks over its head mean
				mk.append(Loc.t(str(MARK_TEXT[str(m)])))
			if not mk.is_empty():
				text += "\n" + " · ".join(mk)
			if s_branch(u) != "":
				text += "\n" + Loc.t("Branch: %s") % Loc.t(str(Defs.BRANCHES["options"][s_branch(u)]["name"]))
			if bool(u.get("hybrid", false)):
				text += "\n" + Loc.t("Hybrid with: %s") % Loc.t(str(Reg.get_def(str(u["hybrid_of"]))["name"]))
			if str(u["team"]) == "abyss":
				text += "\n" + Loc.t("[G] evolution of this line")
			if str(u["def"]) == "species.zero":
				text += "\n" + Loc.t("Level %d · [Q] %s %s") % [int(u["level"]), Loc.t(str(sk.get("name", "Bone Storm"))), Loc.t("ready") if float(u["storm_cd"]) <= 0.0 else "%d s" % ceili(float(u["storm_cd"]))]
	if text == "" and tool == "" and g.in_bounds(c) and g.is_floor(c) and run_mode:
		text = _hall_tip(c)
	elif view.carry_uid < 0 and text != "" and tool == "" and g.in_bounds(c) and run_mode and view.hover_uid < 0:
		var ht := _hall_tip(c)
		if ht != "":
			text += "\n" + ht
	if modal.visible or sp.story.active() or pause_panel.visible or howto.visible or roster_open() or mouse.y < 44.0:
		text = ""   # do not surface a map tooltip through modal windows or the HUD strip
	if hover_text != "":
		text = hover_text
	_update_map_tip(text, mouse)
	info.visible = not run_mode and not bag_panel.visible and not gene_panel.visible
	_refresh_relics()
	roster_count.text = str(sp.creatures.team_units("abyss").size())
	roster_keycap.text = Keys.label(Keys.key_of("creatures"))
	count_label.set_pressed_no_signal(roster_open())
	_refresh_network_actions()
	_refresh_order_bar()
	if not run_mode:
		info.text = Loc.t("Seed %d · creatures %d · invaders %d · remains %d · %s · [I] runes [Z] Zero [E] invader [W] wave [L] log [R] new map [Space] pause") % [
			seed_value, sp.creatures.team_units("abyss").size(), sp.creatures.team_units("order").size(), sp.state.bodies.size(),
			Loc.t("Paused") if sp.state.paused else Loc.t("Running")]
	if view.selected_uid >= 0 and not sp.state.organs.has(view.selected_uid):
		_open_breeding(-1)
	var lesson_blocked: bool = sp.story.active() or bag_panel.visible or gene_panel.visible or modal.visible \
		or roster_open() or pause_panel.visible or howto.visible or settings_open != null or archive_panel.visible
	view.training_aid = run_mode and first_steps.expanded and not lesson_blocked and not first_steps.chapter().is_empty()
	var teach_posts: bool = view.training_aid and view.carry_uid >= 0 and int(sp.state.stats.get("garrison_moves", 0)) == 0
	var teach_halls: Dictionary = view.lesson_posts(view.carry_uid) if teach_posts else {}
	first_steps.refresh(delta, lesson_blocked, view.selected_uid, view.carry_uid, teach_halls)
	if not teach_halls.values().has(view.lesson_preview_hall):
		view.lesson_preview_hall = -1
	view.lesson_gate = -1
	view.lesson_ally = -1
	if first_steps.guide_active() and first_steps.guide_action.visible:
		if first_steps.guide_step == "garrison":
			view.lesson_ally = first_steps.guide_uid
		else:
			view.lesson_gate = first_steps.guide_uid
	var tp_top := 46.0
	if first_steps.visible:
		tp_top = first_steps.position.y + first_steps.size.y + 6.0
	task_panel.refresh(delta, lesson_blocked or first_steps.guide_active(), tp_top)
	if run_mode and campaign_ok() and shot_howto and not sp.campaign.flags.has("howto") \
		and sp.state.phase == "prep" and not sp.story.active() and not howto.visible and not modal.visible:
		_show_howto(true)
	_refresh_offers()
	_refresh_commands()
	_refresh_minds()
	_refresh_log()
	_refresh_bag()
	_refresh_run()
	_refresh_summon_eta()
	_refresh_drill_details()
	if breed_panel.visible:
		var contents := breed_box.get_combined_minimum_size()
		breed_scroll.custom_minimum_size = Vector2(contents.x + (18 if contents.y > 488 else 0), minf(contents.y, 488))
	breed_panel.reset_size()
	var bx := 1270.0 - breed_panel.size.x
	# a wide panel would slide under the day pill and the Core bar: then it starts below them
	breed_panel.position = Vector2(bx, 46.0 if bx > phase_pill.position.x + phase_pill.size.x + 4.0 else 126.0)
	if minimap != null:
		minimap.visible = not (breed_panel.visible or roster_open() or bag_panel.visible or archive_panel.visible
			or modal.visible or pause_panel.visible or howto.visible or sp.story.active() or settings_open != null)
	if view.selected_uid >= 0 and sp.state.organs.has(view.selected_uid):
		_update_shortfall()
		var so: Dictionary = sp.state.organs[view.selected_uid]
		var ssig := str(so.get("runes", [])) + str(sp.runes.free_runes().size()) + str(so.get("level", 1)) + str(so["connected"]) \
			+ str(sp.organs.can_upgrade(view.selected_uid)["ok"]) + str(int(float(so.get("forge_t", 0.0)) / 4.0)) \
			+ str(sp.creatures.sacrifice_target(view.selected_uid))
		for rid in sp.state.organs[view.selected_uid].get("runes", []):
			ssig += str(sp.state.runes[rid]["active"])
		if ssig != struct_sig:
			struct_sig = ssig
			_open_structure(view.selected_uid)
	if sp.state.lost:
		info.text = Loc.t("The Core has shattered. The sprout fades. [R] new map")


func _update_map_tip(text: String, mouse: Vector2) -> void:
	if tip.text != text:
		tip.text = text
		if not text.is_empty():
			var width := 0.0
			var font := tip.get_theme_font("font")
			var font_size := tip.get_theme_font_size("font_size")
			for line in text.split("\n"):
				width = maxf(width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
			var padding := tip.get_theme_stylebox("normal").get_minimum_size().x
			var ideal := ceilf(width + padding + 1.0)
			var limit := minf(430.0, get_viewport().get_visible_rect().size.x - 16.0)
			tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if ideal > limit else TextServer.AUTOWRAP_OFF
			tip.size.x = minf(ideal, limit)
			# A wrapped Label calculates its minimum height using its assigned width.
			tip.size.y = tip.get_minimum_size().y
	tip.visible = not text.is_empty()
	if not tip.visible:
		return
	var screen := get_viewport().get_visible_rect().size
	var tp := mouse + Vector2(16, 18)
	if tp.x + tip.size.x > screen.x:
		tp.x = mouse.x - tip.size.x - 12.0
	if tp.y + tip.size.y > screen.y:
		tp.y = mouse.y - tip.size.y - 12.0
	if order_bar.visible and mouse.y > order_bar.position.y - 8.0:
		tp.y = order_bar.position.y - tip.size.y - 8.0
	elif dock != null and mouse.y > dock.position.y - 10.0:
		tp.y = dock.position.y - tip.size.y - 8.0
	if not open_family.is_empty() and flyouts.has(open_family):
		var shelf: Control = (flyouts[open_family] as Control).get_parent()
		if mouse.y >= shelf.position.y:
			tp.y = shelf.position.y - tip.size.y - 8.0
	# Keep long guidance out of the phase, Core and forecast row.
	var lower := Vector2.ZERO
	if run_mode:
		lower.y = minf(152.0, maxf(0.0, screen.y - tip.size.y))
	tip.position = tp.clamp(lower, (screen - tip.size).max(lower))


func _unit_under(p: Vector2, garrison_only := false) -> int:
	var best := -1
	var bd := 12.0
	for uid in sp.state.units:
		var u: Dictionary = sp.state.units[uid]
		if garrison_only and (u["team"] != "abyss" or u["def"] == "species.zero"):
			continue
		var d := view.unit_screen_pos(u).distance_to(p)
		if d < bd:
			bd = d
			best = int(uid)
	return best


func _send_invader() -> void:
	var g = sp.state.grid
	var e: Vector2i = g.entrances[invader_i % g.entrances.size()]
	sp.creatures.spawn_enemy(INVADERS[invader_i % INVADERS.size()], e)
	invader_i += 1


## Screenshot of the art alone: no panels, minds settled, a fight right by the Core.
func _clean_scene() -> void:
	log_panel.visible = false
	for p in sp.state.proposals.duplicate():
		sp.evolution.reject(int(p["id"]))
	for m in sp.state.minds.duplicate():
		sp.minds.resolve(int(m["id"]), "digest")
	_open_genes("")
	_open_breeding(-1)
	var stand: Array = sp.creatures.paths.stand_cells(sp.organs.cells_of(sp.organs.heart_uid()))
	for i in 3:
		var e: int = sp.creatures.spawn_enemy(["enemy.knight", "enemy.burner", "enemy.pilgrim"][i], stand[(i * 5 + 2) % stand.size()])
		sp.state.units[e]["hp"] = 200.0
		sp.state.units[e]["max_hp"] = 260.0
	for i in 14:
		sp.step()
	for ch in get_children():
		if ch is CanvasLayer:
			for c in ch.get_children():
				if c != bar:
					c.visible = false


func _reason(ok: Dictionary) -> String:
	var r := Loc.t(str(ok["reason"]))
	return r % Loc.t(str(ok["arg"])) if ok.has("arg") else r


static func _short(res: String) -> String:
	match res:
		"resource.biomass": return Loc.t("ess")
		"resource.energy": return Loc.t("mana")
		"resource.genome": return Loc.t("shards")
		"resource.ore": return Loc.t("ore")
	return res


func _cost_text(cost: Dictionary, per_second: bool = false) -> String:
	if cost.is_empty():
		return Loc.t("none")
	var parts: Array = []
	var keys: Array = cost.keys()
	keys.sort()
	for r in keys:
		parts.append(("%s %s" % [str(snappedf(float(cost[r]), 0.1)).trim_suffix(".0"), _short(str(r))]) + (Loc.t("/s") if per_second else ""))
	return ", ".join(parts)


## Screenshot layout: a working cluster around the Heart, a routed sensor, a cut-off and a damaged organ.
func _demo_layout() -> void:
	var g = sp.state.grid
	var hc: Array = sp.organs.cells_of(sp.organs.heart_uid())
	var order := ["organ.stomach", "organ.incubator", "organ.nerve_node", "organ.regen_tissue"]
	var placed := 0
	for c in hc:
		for d in [Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, -1), Vector2i(0, 2), Vector2i(-1, 1), Vector2i(2, 1)]:
			if placed < order.size() and sp.organs.place(order[placed], c + d) >= 0:
				placed += 1
	# sensor in the nearest other hall where it can grow, routed back with a channel
	var rooms: Array = range(g.rooms.size())
	var hcen: Vector2i = g.room_center(g.heart_room)
	rooms.erase(g.heart_room)
	rooms.sort_custom(func(a, b): return (g.room_center(a) - hcen).length_squared() < (g.room_center(b) - hcen).length_squared())
	var far := -1
	for i in rooms:
		var rect: Rect2i = g.rooms[i]
		for y in range(rect.position.y + 1, rect.end.y - 1):
			for x in range(rect.position.x + 1, rect.end.x - 1):
				if far < 0 and sp.organs.place("organ.sensor", Vector2i(x, y)) >= 0:
					far = i
					for p in sp.organs.channel_route(Vector2i(x, y)):
						sp.organs.lay_channel(p)
		if far >= 0:
			break
	# a second sensor left without a channel (cut off)
	for i in g.rooms.size():
		if i != far and i != g.heart_room and sp.organs.place("organ.sensor", g.room_center(i)) >= 0:
			break
	# damage one organ
	for uid in sp.state.organs:
		if str(sp.state.organs[uid]["def"]) == "organ.stomach":
			sp.organs.damage(int(uid), 70.0)
	sp.economy.add_body("body.pilgrim")
	for i in 40:
		sp.step()
	# a small garrison and Zero, then an invasion in progress
	sp.economy.apply("resource.biomass", 150.0, "Test")
	sp.economy.apply("resource.genome", 40.0, "Test")
	var stand: Array = sp.creatures.paths.stand_cells(sp.organs.cells_of(sp.organs.heart_uid()))
	var k := 0
	for id in ["species.bone_crawler", "species.devourer", "species.lymphatic", "species.blood_tick", "species.nerve_stalker"]:
		sp.creatures.spawn_creature(id, stand[(k * 3) % stand.size()])
		k += 1
	sp.creatures.embody_zero()
	for i in 4:
		_send_invader()
	for i in 90:
		sp.step()
	for uid in sp.state.organs:
		if str(sp.state.organs[uid]["def"]) == "organ.incubator":
			sp.creatures.queue_breed(int(uid), "species.devourer")
	sp.economy.apply("resource.genome", 60.0, "Test")
	sp.genetics.mutate("species.devourer", "mutation.bone_plate")
	sp.genetics.mutate("species.lymphatic", "mutation.regenerative_tissue")
	# a Burner Priest scorched the Stomach: the organism offers an answer
	for uid in sp.state.organs.keys():
		if str(sp.state.organs[uid]["def"]) == "organ.stomach":
			for i in 14:
				sp.organs.damage(int(uid), 10.0, "fire", "enemy.burner")
				sp.organs.heal(int(uid), 999.0)
	for i in 10:
		sp.step()
	# a fight in front of the Heart: two knights fall, their minds wait; a passage is sealed
	sp.state.impulses = 5.0
	for i in 2:
		var kn: int = sp.creatures.spawn_enemy("enemy.knight", stand[i])
		sp.state.units[kn]["hp"] = 5.0
	for i in 25:
		sp.step()
	var g2 = sp.state.grid
	for e in g2.entrances:
		var p: Array = sp.creatures.paths.path(e, stand[0])
		if p.size() > 6 and sp.commands.issue("command.seal", p[3]):
			break
	# keep the picture readable: minds decided, offers answered, the log closed
	for p in sp.state.proposals.duplicate():
		sp.evolution.reject(int(p["id"]))
	for m in sp.state.minds.duplicate():
		sp.minds.resolve(int(m["id"]), "zero" if sp.minds.can(int(m["id"]), "zero")["ok"] else "digest")
	# runes: Plasma Storm around the Core, Ward + Resonance in the tower, merged Ward II
	var free: Array = sp.runes.free_runes()
	var by_rune := {}
	for rid in free:
		by_rune[str(sp.state.runes[rid]["rune"])] = rid
	var hu: int = sp.organs.heart_uid()
	sp.runes.socket(by_rune["rune.fire"], hu)
	sp.runes.socket(by_rune["rune.lightning"], hu)
	var wards: Array = []
	for rid in sp.runes.free_runes():
		if str(sp.state.runes[rid]["rune"]) == "rune.ward":
			wards.append(rid)
	var ward2: int = sp.runes.merge(wards[0], wards[1])
	for uid in sp.state.organs:
		if str(sp.state.organs[uid]["def"]) == "organ.nerve_node":
			sp.runes.socket(ward2, int(uid))
			sp.runes.socket(sp.runes.add_rune("rune.resonance"), int(uid))
	for i in 10:
		sp.step()
	bag_panel.visible = true
	_open_structure(hu)


func _exit_tree() -> void:
	Sfx.ambience("")
