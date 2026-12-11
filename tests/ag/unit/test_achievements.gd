extends "res://tests/ag/unit_case.gd"
## Stage 14: achievements are earned from the campaign and the sprout, once each.

const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Ach = preload("res://scripts/autoload/achievements.gd")


func test_earned_once_from_campaign_and_sprout() -> void:
	var a = Ach.new()
	a.disabled = true
	a.got = {}
	var c = Campaign.new()
	check(a.check(c).is_empty(), "nothing for a new campaign")
	c.sprouts_rooted = 1
	c.act = 2
	var got: Array = a.check(c)
	check(got.has("ach.first_root") and got.has("ach.act2"), "first roots and Act II")
	check(a.check(c).is_empty(), "never twice")
	var sp = SproutRoot.new()
	sp.start_run(3, "biome.catacombs", c)
	sp.state.branches["species.bone_crawler"] = "branch.fury"
	check(a.check(c, sp.state).has("ach.branch"), "from the sprout")
	sp.free()
	a.free()


func test_rebinding_a_key() -> void:
	var Keys = load("res://scripts/ag/ui/keys.gd")
	var saved: Dictionary = Meta.keymap.duplicate()
	var ns: bool = Meta.no_save
	Meta.no_save = true
	Keys.reset()
	eq(Keys.translate(KEY_N), KEY_N, "default key")
	Keys.bind("network", KEY_B)
	eq(Keys.translate(KEY_B), KEY_N, "B now opens the network")
	eq(Keys.translate(KEY_N), KEY_NONE, "N no longer does")
	Keys.bind("cut", KEY_B)
	eq(Keys.translate(KEY_B), KEY_X, "one key, one action")
	eq(Keys.translate(KEY_N), KEY_N, "the network falls back to N")
	Meta.keymap = saved
	Meta.no_save = ns
