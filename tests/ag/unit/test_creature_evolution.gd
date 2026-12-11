extends "res://tests/ag/unit_case.gd"

const Run = preload("res://scripts/ag/run/sprout.gd")
const State = preload("res://scripts/ag/run/sprout_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func test_xp_belongs_to_the_survivor_who_lands_the_final_blow() -> void:
	var run = Run.new()
	run.start(451)
	var at: Vector2i = run.creatures.spawn_cell_near(run.organs.heart_uid())
	var killer: int = run.creatures.spawn_creature("species.blood_tick", at)
	var other: int = run.creatures.spawn_creature("species.blood_tick", at)
	var target: int = run.creatures.spawn_enemy("enemy.pilgrim", at)
	check(killer >= 0 and other >= 0 and target >= 0, "spawn actual combatants")
	if killer < 0 or other < 0 or target < 0:
		run.free()
		return
	var before := int(run.state.units[killer]["xp"])
	run.creatures.hurt(other, target, 1, "early hit")
	run.creatures.hurt(killer, target, 1000, "finishing hit")
	run.creatures.hurt(killer, target, 1000, "already dead")
	eq(int(run.state.units[killer]["xp"]), before + int(Defs.GROWTH["xp_per_kill"]), "distinct finishing kill pays once")
	eq(int(run.state.units[killer]["kills"]), 1, "one individual kill counted")
	eq(int(run.state.units[other]["xp"]), 0, "an earlier attacker of the same species receives nothing")
	eq(int(run.state.line_kills.get("species.blood_tick", 0)), 1, "line progress remains independent")
	var stray: int = run.creatures.spawn_enemy("enemy.pilgrim", at)
	run.creatures.hurt(-1, stray, 1000, "ownerless hazard", "fire", "species.blood_tick")
	eq(int(run.state.units[killer]["xp"]), before + int(Defs.GROWTH["xp_per_kill"]), "definition alone cannot grant XP")
	var copy = State.unpack(run.state.pack())
	eq(int(copy.units[killer]["xp"]), int(run.state.units[killer]["xp"]), "XP survives saving the run")
	eq(int(copy.units[other]["xp"]), 0, "same-species progress stays separate after reload")
	run.free()


func test_ember_and_frost_are_personal_exclusive_and_have_distinct_combat() -> void:
	var run = Run.new()
	run.start(451)
	var at: Vector2i = run.creatures.spawn_cell_near(run.organs.heart_uid())
	var a: int = run.creatures.spawn_creature("species.blood_tick", at)
	var b: int = run.creatures.spawn_creature("species.blood_tick", at)
	var victim: int = run.creatures.spawn_enemy("enemy.knight", at)
	var neighbour: int = run.creatures.spawn_enemy("enemy.knight", at)
	check(a >= 0 and b >= 0 and victim >= 0 and neighbour >= 0, "spawn actual combatants")
	if a < 0 or b < 0 or victim < 0 or neighbour < 0:
		run.free()
		return
	check(not run.creatures.choose_evolution(a, "form.ember_ooze"), "newly summoned Ooze is not eligible")
	for uid in [a, b]:
		for kill in 2:
			var e: int = run.creatures.spawn_enemy("enemy.pilgrim", at)
			run.creatures.hurt(uid, e, 1000, "test kill")
	check(run.creatures.choose_evolution(a, "form.ember_ooze"), "two kills unlock Ember")
	eq(str(run.state.units[b].get("evolution", "")), "", "choosing a form does not evolve the whole line")
	check(not run.creatures.choose_evolution(a, "form.frost_ooze"), "the first choice is permanent")
	check(run.creatures.choose_evolution(b, "form.frost_ooze"), "sibling takes the other form")
	var saved = State.unpack(run.state.pack())
	eq(str(saved.units[a]["evolution"]), "form.ember_ooze", "form saves alongside XP")
	for uid in [a,b]:
		run.state.units[uid]["target"] = victim
		run.state.units[uid]["target_kind"] = "unit"
		run.creatures._timers(run.state.units[uid], 4.1)  # initial cooldown is not reset by evolving
	check(run.creatures.use_skill(run.state.units[a]), "Ember casts on its actual target")
	check(float(run.state.units[neighbour].get("ember_t", 0.0)) > 0.0, "nearby foe burns too")
	check(run.creatures.use_skill(run.state.units[b]), "Frost casts independently")
	check(float(run.state.units[victim]["slow_t"]) > 0.0 and float(run.state.units[victim]["stun_t"]) == 0.0, "Frost slows instead of stunning")
	check(not run.creatures.use_skill(run.state.units[b]), "cooldown prevents a permanent lock")
	var before := int(run.state.units[a]["xp"])
	run.state.units[neighbour]["hp"] = 0.1
	run.creatures._timers(run.state.units[neighbour], 0.5)
	check(not run.state.units.has(neighbour), "a burn tick can deliver a final blow")
	eq(int(run.state.units[a]["xp"]), before + int(Defs.GROWTH["xp_per_kill"]), "burn XP goes to its actual owner")
	run.free()


func test_golem_rampart_protects_nearby_allies_without_stacking_or_shielding_itself() -> void:
	var run = Run.new()
	run.start(451)
	var at: Vector2i = run.creatures.spawn_cell_near(run.organs.heart_uid())
	var a: int = run.creatures.spawn_creature("species.bone_crawler", at)
	var ally: int = run.creatures.spawn_creature("species.blood_tick", at)
	var far: int = run.creatures.spawn_creature("species.blood_tick", at)
	var foe: int = run.creatures.spawn_enemy("enemy.knight", at)
	var u: Dictionary = run.state.units[a]
	var friend: Dictionary = run.state.units[ally]
	run.state.units[far]["pos"] = [float(at.x) + 3.0, float(at.y)]
	check(not run.creatures.choose_evolution(a, "form.rampart_golem"), "Golem must earn personal XP too")
	for n in 2:
		var food: int = run.creatures.spawn_enemy("enemy.offshoot", at)
		run.creatures.hurt(a, food, 1000, "test kill")
	check(run.creatures.choose_evolution(a, "form.rampart_golem"), "defender can choose Rampart")
	run.creatures._timers(u, 5.1)
	check(not run.creatures.use_skill(u), "no barriers while not threatened")
	u["target_kind"] = "unit"
	u["target"] = foe
	check(run.creatures.use_skill(u), "apply aura in combat")
	eq(float(u.get("rampart_hp", 0.0)), 0.0, "caster never shields itself")
	eq(float(run.state.units[far].get("rampart_hp", 0.0)), 0.0, "far ally receives nothing")
	eq(float(friend.get("rampart_hp", 0.0)), 14.0, "nearby ally gets a distinct temporary barrier")
	friend["shield"] = 4.0
	var hp := float(friend["hp"])
	run.creatures.hurt(foe, ally, 5.0, "incoming hit")
	eq(float(friend["hp"]), hp, "barrier absorbs incoming damage")
	eq(float(friend["shield"]), 4.0, "temporary barrier is consumed before existing shield")
	eq(float(friend["rampart_hp"]), 9.0, "barrier has a limited amount")
	u["skill_cd"] = 0.0
	check(not run.creatures.use_skill(u), "cannot replenish an active barrier")
	var reloaded = State.unpack(run.state.pack())
	eq(str(reloaded.units[a]["evolution"]), "form.rampart_golem", "form survives save")
	eq(float(reloaded.units[ally]["rampart_hp"]), 9.0, "remaining protection survives save")
	run.creatures._timers(friend, 3.1)
	check(not friend.has("rampart_hp"), "unspent protection expires")
	eq(float(friend["shield"]), 4.0, "native shield is not lost on expiry")
	run.free()


func test_golem_faultline_hits_aligned_enemies_and_misses_the_flank() -> void:
	var run = Run.new()
	run.start(451)
	var at: Vector2i = run.creatures.spawn_cell_near(run.organs.heart_uid())
	var g: int = run.creatures.spawn_creature("species.bone_crawler", at)
	var target: int = run.creatures.spawn_enemy("enemy.knight", at)
	var aligned: int = run.creatures.spawn_enemy("enemy.knight", at)
	var flank: int = run.creatures.spawn_enemy("enemy.knight", at)
	var behind: int = run.creatures.spawn_enemy("enemy.knight", at)
	run.state.units[g]["pos"] = [float(at.x), float(at.y)]
	run.state.units[target]["pos"] = [float(at.x) + 0.8, float(at.y)]
	run.state.units[aligned]["pos"] = [float(at.x) + 2.8, float(at.y) + 0.3]
	run.state.units[flank]["pos"] = [float(at.x) + 1.2, float(at.y) + 1.0]
	run.state.units[behind]["pos"] = [float(at.x) - 0.6, float(at.y)]
	var u: Dictionary = run.state.units[g]
	for n in 2:
		var food: int = run.creatures.spawn_enemy("enemy.offshoot", at)
		run.creatures.hurt(g, food, 1000, "test kill")
	check(run.creatures.choose_evolution(g, "form.faultline_golem"), "striker can choose Faultline")
	u["target_kind"] = "unit"
	u["target"] = target
	run.creatures._timers(u, 5.1)
	var before := {}
	for enemy in [target, aligned, flank, behind]:
		before[enemy] = float(run.state.units[enemy]["hp"])
	check(run.creatures.use_skill(u), "Faultline activates")
	for enemy in [target, aligned]:
		check(float(run.state.units[enemy]["hp"]) < before[enemy], "enemies along the seam take damage")
		eq(float(run.state.units[enemy]["stun_t"]), 0.0, "no automatic stun")
	for enemy in [flank, behind]:
		eq(float(run.state.units[enemy]["hp"]), before[enemy], "only units in front and along the line are hit")
	check(not run.creatures.use_skill(u), "cannot repeat the line before cooldown")
	run.free()


func test_corrosive_ooze_softens_armour_until_expiry_and_never_stacks() -> void:
	var run = Run.new()
	run.start(451)
	var at: Vector2i = run.creatures.spawn_cell_near(run.organs.heart_uid())
	var a: int = run.creatures.spawn_creature("species.blood_tick", at)
	var ally: int = run.creatures.spawn_creature("species.devourer", at)
	var armored: int = run.creatures.spawn_enemy("enemy.knight", at)
	var bare: int = run.creatures.spawn_enemy("enemy.offshoot", at)
	var u: Dictionary = run.state.units[a]
	var target: Dictionary = run.state.units[armored]
	target["armor"] = 4.0
	target["rune_armor"] = 1.0
	run.state.units[bare]["armor"] = 0.0
	for n in 2:
		var food: int = run.creatures.spawn_enemy("enemy.offshoot", at)
		run.creatures.hurt(a, food, 1000, "test kill")
	check(run.creatures.choose_evolution(a, "form.corrosive_ooze"), "Corrosive unlocks using the same actual kills")
	run.creatures._timers(u, 4.1)
	u["target_kind"] = "unit"
	u["target"] = bare
	check(not run.creatures.use_skill(u), "no wasted armour strip against unarmoured foes")
	var rules := preload("res://scripts/ag/systems/combat_rules.gd")
	var friend: Dictionary = run.state.units[ally]
	var normal := float(rules.unit_vs_unit(friend, target)["amount"])
	u["target"] = armored
	check(run.creatures.use_skill(u), "armoured foe gets a mark")
	var log: Dictionary = rules.unit_vs_unit(friend, target)
	eq(float(log["amount"]), normal + 3.0, "allied strikes take advantage of corroded armour")
	eq(float(target["armor"]), 4.0, "base armour is unchanged")
	u["skill_cd"] = 0.0
	run.creatures._timers(target, 1.0)
	check(run.creatures.use_skill(u), "second strike can refresh")
	eq(float(target["corrosion_t"]), 3.0, "expiry is reset")
	eq(float(rules.unit_vs_unit(friend, target)["amount"]), normal + 3.0, "armour cannot be stripped twice")
	var saved = State.unpack(run.state.pack())
	eq(str(saved.units[a]["evolution"]), "form.corrosive_ooze", "the chosen form survives saving")
	eq(float(saved.units[armored]["corrosion_t"]), 3.0, "status timing survives saving")
	run.creatures._timers(target, 3.1)
	eq(float(rules.unit_vs_unit(friend, target)["amount"]), normal, "ordinary armour returns")
	run.free()


func test_storm_ooze_jumps_to_nearest_foe_once_with_falloff_and_a_cap() -> void:
	var run = Run.new()
	run.start(451)
	var at: Vector2i = run.creatures.spawn_cell_near(run.organs.heart_uid())
	var a: int = run.creatures.spawn_creature("species.blood_tick", at)
	var first: int = run.creatures.spawn_enemy("enemy.knight", at)
	var third: int = run.creatures.spawn_enemy("enemy.knight", at)
	var second: int = run.creatures.spawn_enemy("enemy.knight", at)
	var fourth: int = run.creatures.spawn_enemy("enemy.knight", at)
	var distant: int = run.creatures.spawn_enemy("enemy.knight", at)
	var u: Dictionary = run.state.units[a]
	u["pos"] = [float(at.x), float(at.y)]
	var before := {}
	var idx := 0
	for foe in [first, second, third, fourth, distant]:
		var f: Dictionary = run.state.units[foe]
		f["pos"] = [float(at.x) + [0.8, 1.8, 3.9, 5.5, 15.0][idx], float(at.y)]
		before[foe] = float(f["hp"])
		idx += 1
	for n in 2:
		var food: int = run.creatures.spawn_enemy("enemy.offshoot", at)
		run.creatures.hurt(a, food, 1000, "test kill")
	check(run.creatures.choose_evolution(a, "form.storm_ooze"), "Storm unlocks after individual kills")
	run.creatures._timers(u, 4.1)
	u["target_kind"] = "unit"
	u["target"] = first
	check(run.creatures.use_skill(u), "Storm starts on selected target")
	var first_hit: float = before[first] - float(run.state.units[first]["hp"])
	var second_hit: float = before[second] - float(run.state.units[second]["hp"])
	var third_hit: float = before[third] - float(run.state.units[third]["hp"])
	check(absf(second_hit / first_hit - 0.7) < 0.01, "nearest foe is hit second with expected falloff")
	check(absf(third_hit / second_hit - 0.7) < 0.01, "the jump can reach beyond the original target's radius")
	eq(float(run.state.units[fourth]["hp"]), before[fourth], "a fourth enemy is never hit")
	eq(float(run.state.units[distant]["hp"]), before[distant], "no distant jumps")
	var before_xp := int(u["xp"])
	u["skill_cd"] = 0.0
	run.state.units[second]["hp"] = 0.1
	check(run.creatures.use_skill(u), "second trigger can be exercised independently")
	check(not run.state.units.has(second), "a chain jump can deliver a final blow")
	eq(int(u["xp"]), before_xp + int(Defs.GROWTH["xp_per_kill"]), "XP belongs to the Storm Ooze")
	run.free()


func test_bastion_ooze_intercepts_once_with_a_cap_instead_of_granting_shields() -> void:
	var run = Run.new()
	run.start(451)
	var at: Vector2i = run.creatures.spawn_cell_near(run.organs.heart_uid())
	var a: int = run.creatures.spawn_creature("species.blood_tick", at)
	var ally: int = run.creatures.spawn_creature("species.bone_crawler", at)
	var foe: int = run.creatures.spawn_enemy("enemy.knight", at)
	var far: int = run.creatures.spawn_creature("species.bone_crawler", at)
	var u: Dictionary = run.state.units[a]
	run.state.units[far]["pos"] = [float(at.x) + 3.0, float(at.y)]
	for n in 2:
		var food: int = run.creatures.spawn_enemy("enemy.offshoot", at)
		run.creatures.hurt(a, food, 1000, "test kill")
	check(run.creatures.choose_evolution(a, "form.bastion_ooze"), "Bastion is earned by kills")
	run.creatures._timers(u, 4.1)
	u["target_kind"] = "unit"
	u["target"] = foe
	check(run.creatures.use_skill(u), "Bastion braces for the next hit in combat")
	var guard_hp := float(u["hp"])
	var ally_hp := float(run.state.units[ally]["hp"])
	run.creatures.hurt(foe, far, 24.0, "far hit")
	eq(float(u["hp"]), guard_hp, "never protects outside its radius")
	run.creatures.hurt(-1, ally, 1.0, "ownerless damage")
	check(float(u.get("jelly_guard_t", 0.0)) > 0.0, "environment damage does not consume guard")
	run.creatures.hurt(foe, ally, 24.0, "near hit")
	eq(float(u["hp"]), guard_hp - 10.0, "takes at most ten damage")
	eq(float(run.state.units[ally]["hp"]), ally_hp - 15.0, "ally takes residual damage")
	check(not u.has("jelly_guard_t"), "guard is consumed by a valid hit")
	run.creatures.hurt(foe, ally, 5.0, "second hit")
	eq(float(u["hp"]), guard_hp - 10.0, "cannot intercept another hit before recast")
	eq(float(run.state.units[ally]["hp"]), ally_hp - 20.0, "the second hit reaches the ally")
	run.free()


func test_spore_ooze_bites_and_heals_the_lowest_health_ratio_nearby() -> void:
	var run = Run.new()
	run.start(451)
	var at: Vector2i = run.creatures.spawn_cell_near(run.organs.heart_uid())
	var a: int = run.creatures.spawn_creature("species.blood_tick", at)
	var wounded: int = run.creatures.spawn_creature("species.blood_tick", at)
	var bruised: int = run.creatures.spawn_creature("species.bone_crawler", at)
	var foe: int = run.creatures.spawn_enemy("enemy.knight", at)
	var u: Dictionary = run.state.units[a]
	for n in 2:
		var food: int = run.creatures.spawn_enemy("enemy.offshoot", at)
		run.creatures.hurt(a, food, 1000, "test kill")
	check(run.creatures.choose_evolution(a, "form.spore_ooze"), "Spore is earned by kills")
	run.creatures._timers(u, 4.1)
	u["target_kind"] = "unit"
	u["target"] = foe
	check(not run.creatures.use_skill(u), "does not waste the bite if nobody needs healing")
	run.state.units[wounded]["hp"] = 9.0
	run.state.units[bruised]["hp"] = 50.0
	var foe_hp := float(run.state.units[foe]["hp"])
	check(run.creatures.use_skill(u), "bite triggers a targeted heal")
	check(float(run.state.units[foe]["hp"]) < foe_hp, "the bite damages the enemy")
	eq(float(run.state.units[wounded]["hp"]), 17.0, "weakest ally by ratio receives up to eight")
	eq(float(run.state.units[bruised]["hp"]), 50.0, "does not heal everyone in range")
	check(not run.creatures.use_skill(u), "heal does not repeat without cooldown")
	run.free()


func test_prism_marks_only_the_strongest_visible_nearby_attack_and_only_once() -> void:
	var run = Run.new()
	run.start(451)
	var at: Vector2i = run.creatures.spawn_cell_near(run.organs.heart_uid())
	var a: int = run.creatures.spawn_creature("species.blood_tick", at)
	var ally: int = run.creatures.spawn_creature("species.bone_crawler", at)
	var weak: int = run.creatures.spawn_enemy("enemy.knight", at)
	var strong: int = run.creatures.spawn_enemy("enemy.knight", at)
	var hidden: int = run.creatures.spawn_enemy("enemy.knight", at)
	var u: Dictionary = run.state.units[a]
	var target: Dictionary = run.state.units[strong]
	run.state.units[weak]["atk"] = 10.0
	target["atk"] = 20.0
	run.state.units[hidden]["atk"] = 50.0
	run.state.units[hidden]["hidden"] = true
	for n in 2:
		var food: int = run.creatures.spawn_enemy("enemy.offshoot", at)
		run.creatures.hurt(a, food, 1000, "test kill")
	check(run.creatures.choose_evolution(a, "form.prism_ooze"), "Prism is available after two kills")
	run.creatures._timers(u, 4.1)
	check(run.creatures.use_skill(u), "find a strong visible enough target")
	check(not run.state.units[weak].has("prism_t") and not run.state.units[hidden].has("prism_t"), "ignore the weaker and concealed rivals")
	eq(float(target.get("prism_t", 0.0)), 3.0, "one timed mark goes on the stronger visible foe")
	var friend: Dictionary = run.state.units[ally]
	var hp := float(friend["hp"])
	run.creatures._strike_unit(strong, ally)
	var reduced := hp - float(friend["hp"])
	hp = float(friend["hp"])
	run.creatures._strike_unit(strong, ally)
	var normal := hp - float(friend["hp"])
	check(absf(reduced - normal * 0.65) < 0.01, "next standard attack loses 35 percent")
	check(not target.has("prism_t"), "mark is consumed on the first attempt")
	u["skill_cd"] = 0.0
	check(run.creatures.use_skill(u), "refraction is available again later")
	run.creatures._timers(target, 3.1)
	check(not target.has("prism_t"), "unused mark expires instead of persisting")
	run.free()


func test_shade_pounces_only_when_foe_is_distracted_and_reappears() -> void:
	var run = Run.new()
	run.start(451)
	var at: Vector2i = run.creatures.spawn_cell_near(run.organs.heart_uid())
	var a: int = run.creatures.spawn_creature("species.blood_tick", at)
	var ally: int = run.creatures.spawn_creature("species.bone_crawler", at)
	var foe: int = run.creatures.spawn_enemy("enemy.knight", at)
	var u: Dictionary = run.state.units[a]
	var rival: Dictionary = run.state.units[foe]
	for n in 2:
		var food: int = run.creatures.spawn_enemy("enemy.offshoot", at)
		run.creatures.hurt(a, food, 1000, "test kill")
	check(run.creatures.choose_evolution(a, "form.shade_ooze"), "Shade is an individual choice")
	run.creatures._timers(u, 4.1)
	u["target_kind"] = "unit"
	u["target"] = foe
	rival["target_kind"] = "unit"
	rival["target"] = a
	check(not run.creatures.use_skill(u), "a foe watching the Shade is not distracted")
	rival["target"] = ally
	var hp := float(rival["hp"])
	check(run.creatures.use_skill(u), "different ally creates an opening")
	check(float(rival["hp"]) < hp, "the pounce deals its own damage")
	check(bool(u.get("hidden", false)), "Shade can break contact briefly")
	check(float(u["cd"]) >= 0.8, "ordinary attacks do not immediately reveal the Shade")
	var saved = State.unpack(run.state.pack())
	eq(str(saved.units[a]["evolution"]), "form.shade_ooze", "the chosen form survives saving")
	run.creatures._timers(u, 0.81)
	check(not bool(u.get("hidden", false)), "concealment wears off independently of another attack")
	run.free()


func test_grave_captain_empowers_only_each_nearby_ally_next_basic_attack() -> void:
	var run = Run.new()
	run.start(451)
	var at: Vector2i = run.creatures.spawn_cell_near(run.organs.heart_uid())
	var a: int = run.creatures.spawn_creature("species.devourer", at)
	var ally: int = run.creatures.spawn_creature("species.bone_crawler", at)
	var far: int = run.creatures.spawn_creature("species.bone_crawler", at)
	var foe: int = run.creatures.spawn_enemy("enemy.knight", at)
	var u: Dictionary = run.state.units[a]
	var friend: Dictionary = run.state.units[ally]
	run.state.units[far]["pos"] = [float(at.x) + 3.0, float(at.y)]
	for n in 2:
		var food: int = run.creatures.spawn_enemy("enemy.offshoot", at)
		run.creatures.hurt(a, food, 1000, "test kill")
	check(run.creatures.choose_evolution(a, "form.grave_captain"), "individual XP earns captain")
	run.creatures._timers(u, 4.1)
	u["target_kind"] = "unit"
	u["target"] = foe
	check(run.creatures.use_skill(u), "captain starts rally near an enemy")
	eq(float(friend.get("grave_rally_t", 0.0)), 3.0, "nearby ally gets a brief charge")
	check(not u.has("grave_rally_t"), "does not grant itself a bonus")
	check(not run.state.units[far].has("grave_rally_t"), "distant allies cannot rally")
	var target: Dictionary = run.state.units[foe]
	target["hp"] = 200.0
	target["max_hp"] = 200.0
	run.creatures._strike_unit(ally, foe)
	var boost := 200.0 - float(target["hp"])
	var next_hp := float(target["hp"])
	run.creatures._strike_unit(ally, foe)
	var normal := next_hp - float(target["hp"])
	check(absf(boost - normal * 1.25) < 0.01, "exactly one strike is boosted")
	check(not friend.has("grave_rally_t"), "the ally's charge is consumed")
	u["skill_cd"] = 0.0
	check(run.creatures.use_skill(u), "can rally again after cooldown")
	run.creatures._timers(friend, 3.1)
	check(not friend.has("grave_rally_t"), "unused rally expires")
	run.free()


func test_crypt_duelist_parries_one_nearby_hit_and_counters_with_owned_xp() -> void:
	var run = Run.new()
	run.start(451)
	var at: Vector2i = run.creatures.spawn_cell_near(run.organs.heart_uid())
	var a: int = run.creatures.spawn_creature("species.devourer", at)
	var foe: int = run.creatures.spawn_enemy("enemy.knight", at)
	var far: int = run.creatures.spawn_enemy("enemy.knight", at)
	var u: Dictionary = run.state.units[a]
	var rival: Dictionary = run.state.units[foe]
	run.state.units[far]["pos"] = [float(at.x) + 3.0, float(at.y)]
	for n in 2:
		var food: int = run.creatures.spawn_enemy("enemy.offshoot", at)
		run.creatures.hurt(a, food, 1000, "test kill")
	check(run.creatures.choose_evolution(a, "form.crypt_duelist"), "individual XP earns duelist")
	run.creatures._timers(u, 4.1)
	u["target_kind"] = "unit"
	u["target"] = foe
	check(run.creatures.use_skill(u), "duelist can parry in melee")
	run.creatures.hurt(far, a, 3.0, "remote hit")
	check(u.has("crypt_parry_t"), "a ranged hit does not consume melee parry")
	run.creatures.hurt(-1, a, 3.0, "ownerless hit")
	check(u.has("crypt_parry_t"), "a hazard does not consume melee parry")
	rival["hp"] = 1.0
	var hp := float(u["hp"])
	var xp := int(u["xp"])
	run.creatures.hurt(foe, a, 10.0, "nearby hit")
	check(float(u["hp"]) >= hp - 7.0, "parry reduces the blow by 30 percent before kill healing")
	check(not run.state.units.has(foe), "riposte can kill the actual attacker")
	eq(int(u["xp"]), xp + int(Defs.GROWTH["xp_per_kill"]), "riposte XP goes to the duelist")
	check(not u.has("crypt_parry_t"), "the successful counter uses up the stance")
	run.free()


func test_gilt_decoy_redirects_one_committed_invader_without_spending_first_bite() -> void:
	var run = Run.new()
	run.start(451)
	var at: Vector2i = run.creatures.spawn_cell_near(run.organs.heart_uid())
	var a: int = run.creatures.spawn_creature("species.nerve_stalker", at)
	var ally: int = run.creatures.spawn_creature("species.bone_crawler", at)
	var e: int = run.creatures.spawn_enemy("enemy.knight", at)
	var boss: int = run.creatures.spawn_enemy("enemy.knight", at)
	var wanderer: int = run.creatures.spawn_enemy("enemy.knight", at)
	var u: Dictionary = run.state.units[a]
	var enemy: Dictionary = run.state.units[e]
	run.state.units[boss]["boss"] = true
	run.state.units[wanderer]["loot"] = 1.0
	for f in [e, boss, wanderer]:
		run.creatures._set_target(run.state.units[f], ally, "unit", "engage")
	check(not run.creatures.choose_evolution(a, "form.gilt_decoy"), "mimic needs its own experience")
	for n in 2:
		var food: int = run.creatures.spawn_enemy("enemy.offshoot", at)
		run.creatures.hurt(a, food, 1000, "test kill")
	check(run.creatures.choose_evolution(a, "form.gilt_decoy"), "unlock after two kills")
	check(not run.creatures.choose_evolution(a, "form.iron_snapper"), "choice remains exclusive")
	run.creatures._timers(u, 5.0)
	check(run.creatures.use_skill(u), "a nearby engaged non-boss makes the lure eligible")
	eq(int(enemy["target"]), a, "lured foe changes its target immediately")
	eq(int(run.state.units[boss]["target"]), ally, "boss keeps its target")
	eq(int(run.state.units[wanderer]["target"]), ally, "fleeing loot carrier is immune")
	check(not bool(u["hidden"]) and bool(u["first_strike_ready"]), "reveal does not consume the next basic opener")
	run.creatures._set_target(enemy, ally, "unit", "engage")
	run.creatures._think_invader(enemy)
	eq(int(enemy["target"]), a, "redirect survives subsequent regular target selection")
	var saved = State.unpack(run.state.pack())
	eq(int(saved.units[e]["mimic_lure_uid"]), a, "active lure survives save and load")
	run.creatures._timers(enemy, 1.25)
	check(not enemy.has("mimic_lure_uid"), "lure expires and clears its reference")
	run.free()


func test_iron_snapper_only_spends_an_ambush_on_an_isolated_foe() -> void:
	var run = Run.new()
	run.start(451)
	var at: Vector2i = run.creatures.spawn_cell_near(run.organs.heart_uid())
	var a: int = run.creatures.spawn_creature("species.nerve_stalker", at)
	var e: int = run.creatures.spawn_enemy("enemy.knight", at)
	var peer: int = run.creatures.spawn_enemy("enemy.knight", at)
	var u: Dictionary = run.state.units[a]
	var enemy: Dictionary = run.state.units[e]
	for n in 2:
		var food: int = run.creatures.spawn_enemy("enemy.offshoot", at)
		run.creatures.hurt(a, food, 1000, "test kill")
	check(run.creatures.choose_evolution(a, "form.iron_snapper"), "unlocks independent second form")
	run.creatures._set_target(u, e, "unit", "engage")
	run.creatures._timers(u, 5.0)
	check(not run.creatures.use_skill(u) and bool(u["first_strike_ready"]), "a grouped enemy does not spend the ambush")
	eq(float(u["skill_cd"]), 0.0, "invalid target does not spend the cooldown")
	run.state.units[peer]["pos"] = [float(at.x) + 2.0, float(at.y)]
	var before := float(enemy["hp"])
	check(run.creatures.use_skill(u), "isolated target permits the bite")
	check(not bool(u["hidden"]) and not bool(u["first_strike_ready"]), "success consumes the opener exactly once")
	var ambush := before - float(enemy["hp"])
	check(ambush > 0.0, "bite inflicts damage")
	u["skill_cd"] = 0.0
	before = float(enemy["hp"])
	check(run.creatures.use_skill(u), "revealed Snapper can still bite")
	check(ambush > before - float(enemy["hp"]), "disguised bite deals more")
	u["skill_cd"] = 0.0
	var xp := int(u["xp"])
	enemy["hp"] = 1.0
	check(run.creatures.use_skill(u) and not run.state.units.has(e), "the skill can finish a foe")
	eq(int(u["xp"]), xp + int(Defs.GROWTH["xp_per_kill"]), "the Mimic owns the skill's finishing blow")
	run.free()


func test_wisp_earns_either_form_with_one_personal_finishing_hit() -> void:
	var run = Run.new()
	run.start(451)
	var at: Vector2i = run.creatures.spawn_cell_near(run.organs.heart_uid())
	var a: int = run.creatures.spawn_creature("species.lymphatic", at)
	var b: int = run.creatures.spawn_creature("species.lymphatic", at)
	var e: int = run.creatures.spawn_enemy("enemy.offshoot", at)
	check(not run.creatures.choose_evolution(a, "form.vigil_wisp"), "summoning never grants the form")
	run.state.units[e]["hp"] = 1.0
	run.creatures._strike_unit(a, e)
	check(not run.state.units.has(e), "the base low-damage Wisp can finish a wounded enemy")
	check(run.creatures.choose_evolution(a, "form.vigil_wisp"), "one finishing strike unlocks the Wisp")
	check(not run.creatures.choose_evolution(a, "form.wayfinder_wisp"), "the forms are exclusive")
	check(not run.creatures.choose_evolution(b, "form.wayfinder_wisp"), "another Wisp gets no passive XP")
	var e2: int = run.creatures.spawn_enemy("enemy.offshoot", at)
	run.state.units[e2]["hp"] = 1.0
	run.creatures._strike_unit(b, e2)
	check(run.creatures.choose_evolution(b, "form.wayfinder_wisp"), "other Wisp can choose the second form")
	var saved = State.unpack(run.state.pack())
	eq(str(saved.units[a]["evolution"]), "form.vigil_wisp", "first form persists")
	eq(str(saved.units[b]["evolution"]), "form.wayfinder_wisp", "second form persists")
	eq(int(saved.units[b]["xp"]), int(Defs.GROWTH["xp_per_kill"]), "only one personal kill counted")
	run.free()


func test_wisp_emergency_heal_and_cleanse_target_different_needs() -> void:
	var run = Run.new()
	run.start(451)
	var at: Vector2i = run.creatures.spawn_cell_near(run.organs.heart_uid())
	var a: int = run.creatures.spawn_creature("species.lymphatic", at)
	var b: int = run.creatures.spawn_creature("species.lymphatic", at)
	var near: int = run.creatures.spawn_creature("species.bone_crawler", at)
	var other: int = run.creatures.spawn_creature("species.bone_crawler", at)
	var far: int = run.creatures.spawn_creature("species.bone_crawler", at)
	for uid in [a, b]:
		run.state.units[uid]["xp"] = Defs.GROWTH["xp_per_kill"]
		run.state.units[uid]["skill_cd"] = 0.0
		run.state.units[uid]["pos"] = [float(at.x), float(at.y)]
	for uid in [near, other]:
		run.state.units[uid]["pos"] = [float(at.x), float(at.y) + 1.0]
	run.state.units[far]["pos"] = [float(at.x) + 5.0, float(at.y)]
	check(run.creatures.choose_evolution(a, "form.vigil_wisp"), "choose emergency healing")
	check(run.creatures.choose_evolution(b, "form.wayfinder_wisp"), "choose slow cleanse")
	var vigil: Dictionary = run.state.units[a]
	var clear: Dictionary = run.state.units[b]
	var n: Dictionary = run.state.units[near]
	var o: Dictionary = run.state.units[other]
	var f: Dictionary = run.state.units[far]
	vigil["hp"] = 1.0
	f["hp"] = 1.0
	n["hp"] = float(n["max_hp"]) * 0.36
	o["hp"] = float(o["max_hp"]) * 0.40
	check(not run.creatures.use_skill(vigil), "does not spend heal on self, a far ally, or above threshold")
	n["hp"] = float(n["max_hp"]) * 0.19
	o["hp"] = float(o["max_hp"]) * 0.35
	var n0 := float(n["hp"])
	var o0 := float(o["hp"])
	check(run.creatures.use_skill(vigil), "fires without an attack target when a nearby ally is critical")
	eq(float(n["hp"]), n0 + 26.0, "heal goes to the lowest percentage ally")
	eq(float(o["hp"]), o0, "not a group heal")
	check(not run.creatures.use_skill(vigil), "cooldown prevents a second rescue")
	check(not run.creatures.use_skill(clear), "ordinary injuries do not trigger the cleanse")
	for u in [n, o, f, clear]:
		u["slow_t"] = 2.0
	o["stun_t"] = 2.0
	check(run.creatures.use_skill(clear), "cleanses slow from nearby allies")
	eq(float(n["slow_t"]), 0.0, "first nearby slow removed")
	eq(float(o["slow_t"]), 0.0, "second nearby slow removed")
	eq(float(o["hp"]), o0 + 8.0, "cleanse includes small heal")
	eq(float(o["stun_t"]), 2.0, "stuns remain")
	eq(float(f["slow_t"]), 2.0, "far ally slow remains")
	eq(float(clear["slow_t"]), 2.0, "caster slow remains")
	run.free()


func _skull_lane(run) -> Vector2i:
	var g = run.state.grid
	var heart: Vector2i = g.room_center(g.heart_room)
	for y in range(-4, 5):
		var candidate := heart + Vector2i(-2, y)
		var clear := true
		for x in 5:
			if not g.walkable(candidate + Vector2i(x, 0)):
				clear = false
				break
		if clear:
			return candidate
	return Vector2i(-1, -1)


func test_skull_far_toll_saves_the_shot_and_credits_the_correct_kill() -> void:
	var run = Run.new()
	run.start(41839)
	run.state.phase = "sandbox"
	var at := _skull_lane(run)
	check(at != Vector2i(-1, -1), "find a floor lane")
	if at.x < 0:
		run.free()
		return
	var scout: int = run.creatures.spawn_creature("species.skull", at)
	var front: int = run.creatures.spawn_enemy("enemy.knight", at + Vector2i(1, 0))
	var rear: int = run.creatures.spawn_enemy("enemy.knight", at + Vector2i(4, 0))
	var scout_state: Dictionary = run.state.units[scout]
	check(not run.creatures.choose_evolution(scout, "form.ivory_lookout"), "no automatic unlock")
	for i in 2:
		var enemy: int = run.creatures.spawn_enemy("enemy.pilgrim", at)
		run.creatures.hurt(scout, enemy, 1000, "test kill")
	check(run.creatures.choose_evolution(scout, "form.ivory_lookout"), "two personal kills unlock the form")
	check(not run.creatures.choose_evolution(scout, "form.ossuary_bell"), "permanent choice")
	scout_state["target_kind"] = "unit"
	scout_state["target"] = front
	scout_state["skill_cd"] = 0.0
	run.state.units[rear]["hp"] = 2.0
	run.state.units[rear]["hidden"] = true
	check(not run.creatures.use_skill(scout_state), "ignores hidden rear target and saves the bolt")
	run.state.units[rear]["hidden"] = false
	var g = run.state.grid
	var shutter: int = g.idx(at + Vector2i(2, 0))
	g.bulkhead[shutter] = 1
	check(not run.creatures.use_skill(scout_state), "closed bulkhead blocks the bolt without spending cooldown")
	g.bulkhead[shutter] = 0
	var front_hp := float(run.state.units[front]["hp"])
	var xp := int(scout_state["xp"])
	check(run.creatures.use_skill(scout_state), "far shot hits the rear target even while the basic attack faces front")
	eq(float(run.state.units[front]["hp"]), front_hp, "front target is not hit by the special bolt")
	check(not run.state.units.has(rear), "rear target actually falls")
	eq(int(scout_state["xp"]), xp + int(Defs.GROWTH["xp_per_kill"]), "only the Wailing Skull earns the finishing XP")
	var copy = State.unpack(run.state.pack())
	eq(str(copy.units[scout]["evolution"]), "form.ivory_lookout", "selected subclass survives reloading")
	run.free()


func test_skull_bell_targets_only_attackers_crowding_the_same_ally() -> void:
	var run = Run.new()
	run.start(41839)
	run.state.phase = "sandbox"
	var at := _skull_lane(run)
	check(at != Vector2i(-1, -1), "find a floor lane")
	if at.x < 0:
		run.free()
		return
	var bell: int = run.creatures.spawn_creature("species.skull", at)
	var ally: int = run.creatures.spawn_creature("species.bone_crawler", at + Vector2i(2, 0))
	var decoy: int = run.creatures.spawn_creature("species.bone_crawler", at + Vector2i(2, 0))
	var attackers: Array[int] = []
	for i in 5:
		var x := 2 if i < 3 else 3
		attackers.append(run.creatures.spawn_enemy("enemy.knight", at + Vector2i(x, 0)))
		run.state.units[attackers[i]]["target_kind"] = "unit"
		run.state.units[attackers[i]]["target"] = ally if i == 0 else bell
	var stats: Dictionary = run.state.units[bell]
	stats["xp"] = Defs.GROWTH["xp_per_kill"] * 2
	stats["skill_cd"] = 0.0
	check(run.creatures.choose_evolution(bell, "form.ossuary_bell"), "bell can be chosen instead")
	check(not run.creatures.use_skill(stats), "one attacker on a nearby ally does not trigger")
	for i in range(1, 4):
		run.state.units[attackers[i]]["target"] = ally
	run.state.units[attackers[4]]["target"] = decoy
	var hp: Array[float] = []
	for e in attackers:
		hp.append(float(run.state.units[e]["hp"]))
	var ally_hp := float(run.state.units[ally]["hp"])
	check(run.creatures.use_skill(stats), "reacts to attackers grouped around ally even without own attack target")
	for i in 3:
		check(float(run.state.units[attackers[i]]["hp"]) < hp[i], "hits one of three closest attackers")
	for i in range(3, 5):
		eq(float(run.state.units[attackers[i]]["hp"]), hp[i], "spares overflow or different target")
	eq(float(run.state.units[ally]["hp"]), ally_hp, "ally takes no damage")
	check(not run.creatures.use_skill(stats), "the bell does not fire repeatedly on the same tick")
	run.free()


func test_reaper_gather_only_heals_after_its_own_finishing_blow() -> void:
	var run = Run.new()
	run.start(41839)
	run.state.phase = "sandbox"
	var at := _skull_lane(run)
	check(at != Vector2i(-1, -1), "find a floor lane")
	if at.x < 0:
		run.free()
		return
	var reaper: int = run.creatures.spawn_creature("species.reaper", at)
	var body: Dictionary = run.state.units[reaper]
	check(not run.creatures.choose_evolution(reaper, "form.cairn_harvester"), "no automatic evolution")
	for i in 2:
		var candidate: int = run.creatures.spawn_enemy("enemy.pilgrim", at)
		run.creatures.hurt(reaper, candidate, 1000, "test kill")
	check(run.creatures.choose_evolution(reaper, "form.cairn_harvester"), "two personal kills unlock Harvester")
	check(not run.creatures.choose_evolution(reaper, "form.chain_scythe"), "the form cannot be changed")
	body["skill_cd"] = 0.0
	body["hp"] = 30.0
	var other: int = run.creatures.spawn_enemy("enemy.knight", at + Vector2i(1, 0))
	var foe: Dictionary = run.state.units[other]
	foe["hp"] = float(foe["max_hp"]) * 0.30
	check(not run.creatures.use_skill(body), "exactly 30 percent does not count")
	foe["hp"] = 2.0
	foe["shield"] = 100.0
	var xp := int(body["xp"])
	check(run.creatures.use_skill(body), "attempt the finishing strike")
	check(run.state.units.has(other), "a shield can prevent the kill")
	eq(float(body["hp"]), 30.0, "no healing after a nonlethal cast")
	eq(int(body["xp"]), xp, "no XP without a confirmed kill")
	body["skill_cd"] = 0.0
	foe["shield"] = 0.0
	check(run.creatures.use_skill(body), "cast again only after cooldown reset in fixture")
	check(not run.state.units.has(other), "the target falls to the actual skill")
	eq(float(body["hp"]), 42.0, "confirmed kill restores twelve health")
	eq(int(body["xp"]), xp + int(Defs.GROWTH["xp_per_kill"]), "only the cause owns the XP")
	var copy = State.unpack(run.state.pack())
	eq(str(copy.units[reaper]["evolution"]), "form.cairn_harvester", "form survives save")
	run.free()


func test_reaper_hook_respects_fixed_enemies_and_blocked_terrain() -> void:
	var run = Run.new()
	run.start(41839)
	run.state.phase = "sandbox"
	var at := _skull_lane(run)
	check(at != Vector2i(-1, -1), "find a floor lane")
	if at.x < 0:
		run.free()
		return
	var reaper: int = run.creatures.spawn_creature("species.reaper", at)
	var rival: int = run.creatures.spawn_enemy("enemy.knight", at + Vector2i(2, 0))
	var u: Dictionary = run.state.units[reaper]
	var e: Dictionary = run.state.units[rival]
	u["xp"] = Defs.GROWTH["xp_per_kill"] * 2
	u["skill_cd"] = 0.0
	u["target_kind"] = "unit"
	u["target"] = rival
	e["boss"] = true
	check(run.creatures.choose_evolution(reaper, "form.chain_scythe"), "choose hook form independently")
	check(not run.creatures.use_skill(u), "no boss displacements")
	e["boss"] = false
	e["rooted"] = true
	check(not run.creatures.use_skill(u), "no rooted displacements")
	e["rooted"] = false
	e["state"] = "flee"
	check(not run.creatures.use_skill(u), "no tugging fleeing enemies")
	e["state"] = "engage"
	var g = run.state.grid
	var wall: int = g.idx(at + Vector2i(1, 0))
	g.bulkhead[wall] = 1
	check(not run.creatures.use_skill(u), "no pull through a bulkhead")
	g.bulkhead[wall] = 0
	var before: Vector2 = run.creatures.pos_of(e)
	var hp := float(e["hp"])
	check(run.creatures.use_skill(u), "grabs one expected enemy just beyond melee reach")
	check(is_equal_approx(run.creatures.pos_of(e).distance_to(before), 0.9), "pull distance capped")
	check(float(e["hp"]) < hp, "the caught foe takes one light hit")
	eq(float(e["stun_t"]), 0.0, "the victim can still act")
	check(not run.creatures.use_skill(u), "cannot pull repeatedly")
	run.free()


func test_thrall_flood_requires_connected_water_and_caps_actual_targets() -> void:
	var run = Run.new()
	run.start(41839)
	run.state.phase = "sandbox"
	var at := _skull_lane(run)
	check(at != Vector2i(-1, -1), "find a floor lane")
	if at.x < 0:
		run.free()
		return
	var grid = run.state.grid
	var Grid = preload("res://scripts/ag/run/grid_state.gd")
	var s0: int = grid.idx(at)
	var s1: int = grid.idx(at + Vector2i(1, 0))
	var s2: int = grid.idx(at + Vector2i(2, 0))
	var s3: int = grid.idx(at + Vector2i(3, 0))
	var thrall: int = run.creatures.spawn_creature("species.thrall", at)
	var u: Dictionary = run.state.units[thrall]
	u["xp"] = Defs.GROWTH["xp_per_kill"] * 2
	u["skill_cd"] = 0.0
	check(run.creatures.choose_evolution(thrall, "form.flood_coil"), "Flood Coil evolves from the same base")
	var foes: Array[int] = []
	for i in 4:
		foes.append(run.creatures.spawn_enemy("enemy.knight", at + Vector2i(1, 0)))
	var dry: int = run.creatures.spawn_enemy("enemy.knight", at + Vector2i(2, 0))
	var isolated: int = run.creatures.spawn_enemy("enemy.knight", at + Vector2i(3, 0))
	run.state.units[isolated]["pos"] = [float(at.x) + 2.75, float(at.y)]
	var ally: int = run.creatures.spawn_creature("species.blood_tick", at + Vector2i(1, 0))
	grid.tissue[s0] = Grid.T_FLESH
	grid.tissue[s1] = Grid.T_WATER
	grid.tissue[s2] = Grid.T_FLESH
	grid.tissue[s3] = Grid.T_WATER
	check(not run.creatures.use_skill(u), "a dry caster cannot discharge into nearby water")
	grid.tissue[s0] = Grid.T_WATER
	grid.sealed[s1] = 1
	check(not run.creatures.use_skill(u), "sealed wet tile does not conduct the local cast")
	grid.sealed[s1] = 0
	var hp: Array[float] = []
	for id in foes + [dry, isolated, ally]:
		hp.append(float(run.state.units[id]["hp"]))
	check(run.creatures.use_skill(u), "standing in connected water discharges")
	for i in range(3):
		check(float(run.state.units[foes[i]]["hp"]) < hp[i], "deterministic nearest group takes damage")
		eq(float(run.state.units[foes[i]]["stun_t"]), 0.0, "special does not stun")
	for i in range(3, hp.size()):
		var id: int = (foes + [dry, isolated, ally])[i]
		eq(float(run.state.units[id]["hp"]), hp[i], "overflow, dry ground, separated pool and ally stay safe")
	check(not run.creatures.use_skill(u), "pulse cooldown prevents repeat firing")
	run.free()


func test_thrall_anchor_braces_on_dry_land_without_immunity_or_permanent_root() -> void:
	var run = Run.new()
	run.start(41839)
	run.state.phase = "sandbox"
	var at := _skull_lane(run)
	check(at != Vector2i(-1, -1), "find a floor lane")
	if at.x < 0:
		run.free()
		return
	var Grid = preload("res://scripts/ag/run/grid_state.gd")
	var grid = run.state.grid
	var tile: int = grid.idx(at)
	var thrall: int = run.creatures.spawn_creature("species.thrall", at)
	var u: Dictionary = run.state.units[thrall]
	u["xp"] = Defs.GROWTH["xp_per_kill"] * 2
	u["skill_cd"] = 0.0
	check(run.creatures.choose_evolution(thrall, "form.drydock_sentinel"), "Drydock needs its own evolution")
	var e1: int = run.creatures.spawn_enemy("enemy.knight", at + Vector2i(1, 0))
	var e2: int = run.creatures.spawn_enemy("enemy.knight", at + Vector2i(1, 0))
	run.state.units[e1]["target_kind"] = "unit"
	run.state.units[e1]["target"] = thrall
	check(not run.creatures.use_skill(u), "one threat does not spend the stance")
	run.state.units[e2]["target_kind"] = "unit"
	run.state.units[e2]["target"] = thrall
	grid.tissue[tile] = Grid.T_WATER
	check(not run.creatures.use_skill(u), "wet tile blocks drydock")
	grid.tissue[tile] = Grid.T_FLESH
	check(run.creatures.use_skill(u), "two close enemies trigger the dry stance")
	eq(run.creatures._move_speed(u), 0.0, "braces in place")
	var before := float(u["hp"])
	run.creatures.hurt(e1, thrall, 10.0, "test physical hit")
	eq(float(u["hp"]), before - 6.5, "takes 35 percent less physical damage")
	run.creatures.hurt(e2, thrall, 10.0, "test fire hit", "fire")
	eq(float(u["hp"]), before - 16.5, "elemental damage is not reduced")
	run.creatures.hurt(-1, thrall, 10.0, "ownerless hazard")
	eq(float(u["hp"]), before - 26.5, "terrain hazards are not reduced")
	var copy = State.unpack(run.state.pack())
	eq(float(copy.units[thrall]["thrall_anchor_t"]), 2.4, "remaining stance persists through save")
	run.creatures._timers(u, 2.5)
	check(not u.has("thrall_anchor_t") and run.creatures._move_speed(u) > 0.0, "timer releases movement normally")
	check(not run.creatures.use_skill(u), "cooldown remains after the stance ends")
	run.free()


func test_puffcap_dew_cleanses_two_wounded_allies_without_touching_other_effects() -> void:
	var run = Run.new()
	run.start(41839)
	run.state.phase = "sandbox"
	var at := _skull_lane(run)
	check(at.x >= 0, "test corridor exists")
	if at.x < 0:
		run.free()
		return
	var puff: int = run.creatures.spawn_creature("species.puffcap", at)
	var other: int = run.creatures.spawn_creature("species.puffcap", at)
	var u: Dictionary = run.state.units[puff]
	var kill: int = run.creatures.spawn_enemy("enemy.knight", at + Vector2i.RIGHT)
	run.state.units[kill]["hp"] = 0.1
	check(not run.creatures.choose_evolution(puff, "form.dew_shelf"), "must earn own kill")
	run.creatures._strike_unit(puff, kill)
	eq(int(u["xp"]), 3, "one real personal kill unlocks the low-damage support")
	eq(int(run.state.units[other]["xp"]), 0, "no XP sharing")
	check(run.creatures.choose_evolution(puff, "form.dew_shelf"), "choose the support form")
	u["skill_cd"] = 0.0
	u["infect_t"] = 2.0
	check(not run.creatures.use_skill(u), "self infection alone does not cast")
	var members: Array[int] = []
	for hp in [10.0, 4.0, 2.0]:
		var f: int = run.creatures.spawn_creature("species.blood_tick", at + Vector2i.RIGHT)
		members.append(f)
		var v: Dictionary = run.state.units[f]
		v["hp"] = hp
		v["infect_t"] = 2.0
		v["infect_by"] = "test enemy"
		v["burn_t"] = 1.0
		v["stun_t"] = 0.5
	var grid = run.state.grid
	var cell: int = grid.idx(at + Vector2i.RIGHT)
	grid.bulkhead[cell] = 1
	check(not run.creatures.use_skill(u), "cannot cleanse across a shut bulkhead")
	grid.bulkhead[cell] = 0
	check(run.creatures.use_skill(u), "casts on infected allies within reach")
	eq(float(run.state.units[members[0]]["infect_t"]), 2.0, "less injured ally waits")
	for i in [1, 2]:
		var v: Dictionary = run.state.units[members[i]]
		eq(float(v["hp"]), 12.0 if i == 1 else 10.0, "heals only selected allies")
		eq(float(v["infect_t"]), 0.0, "infection removed")
		eq(str(v["infect_by"]), "", "infection attribution cleared")
		eq(float(v["burn_t"]), 1.0, "burn left alone")
		eq(float(v["stun_t"]), 0.5, "stun left alone")
	eq(float(u["infect_t"]), 2.0, "cannot cleanse itself")
	var copy = State.unpack(run.state.pack())
	eq(str(copy.units[puff]["evolution"]), "form.dew_shelf", "choice survives save")
	check(not run.creatures.use_skill(u), "does not recast without cooldown")
	run.free()


func test_puffcap_ink_bloom_needs_an_infected_cluster_and_credits_the_damage() -> void:
	var run = Run.new()
	run.start(41839)
	run.state.phase = "sandbox"
	var at := _skull_lane(run)
	check(at.x >= 0, "test corridor exists")
	if at.x < 0:
		run.free()
		return
	var puff: int = run.creatures.spawn_creature("species.puffcap", at)
	var u: Dictionary = run.state.units[puff]
	var earned: int = run.creatures.spawn_enemy("enemy.knight", at + Vector2i.RIGHT)
	run.creatures.hurt(puff, earned, 1000.0, "fixture kill")
	check(run.creatures.choose_evolution(puff, "form.ink_spore"), "choose the burst form")
	u["skill_cd"] = 0.0
	var seed: int = run.creatures.spawn_enemy("enemy.knight", at + Vector2i.RIGHT)
	var source: Dictionary = run.state.units[seed]
	source["infect_t"] = 1.0
	check(not run.creatures.use_skill(u), "one infected target does not trigger")
	var others: Array[int] = []
	for i in 3:
		others.append(run.creatures.spawn_enemy("enemy.knight", at + Vector2i(2, 0)))
	var grid = run.state.grid
	var divider: int = grid.idx(at + Vector2i(2, 0))
	grid.bulkhead[divider] = 1
	check(not run.creatures.use_skill(u), "closed bulkhead shields the cluster")
	grid.bulkhead[divider] = 0
	source["infect_t"] = 0.0
	check(not run.creatures.use_skill(u), "healthy group does not spend the cast")
	source["infect_t"] = 1.0
	run.state.units[others[0]]["hp"] = 0.1
	var before := float(run.state.units[others[1]]["hp"])
	var last := float(run.state.units[others[2]]["hp"])
	check(run.creatures.use_skill(u), "infected seed and adjacent enemies trigger burst")
	check(not run.state.units.has(others[0]), "fragile enemy falls to the actual skill")
	eq(int(u["xp"]), 6, "burst finishing hit has the correct owner")
	check(float(run.state.units[others[1]]["hp"]) < before, "second neighbour took poison damage")
	eq(float(run.state.units[others[2]]["hp"]), last, "third neighbour exceeds max three total")
	eq(float(run.state.units[others[1]]["stun_t"]), 0.0, "no stun")
	eq(float(run.state.units[others[1]]["infect_t"]), 0.0, "does not manufacture new infection")
	check(not run.creatures.use_skill(u), "cooldown blocks repeats")
	run.free()


func test_lantern_shutter_absorbs_only_the_next_hostile_hit() -> void:
	var run = Run.new()
	run.start(41839)
	run.state.phase = "sandbox"
	var at := _skull_lane(run)
	check(at.x >= 0, "test corridor exists")
	if at.x < 0:
		run.free()
		return
	var lamp: int = run.creatures.spawn_creature("species.lantern", at)
	var u: Dictionary = run.state.units[lamp]
	var enemy: int = run.creatures.spawn_enemy("enemy.knight", at + Vector2i.RIGHT)
	for j in 2:
		var dummy: int = run.creatures.spawn_enemy("enemy.offshoot", at + Vector2i.RIGHT)
		run.creatures.hurt(lamp, dummy, 1000.0, "fixture kill")
	eq(int(u["xp"]), 6, "two personal kills")
	check(run.creatures.choose_evolution(lamp, "form.shutter_lamp"), "choose the defensive form")
	u["skill_cd"] = 0.0
	check(not run.creatures.use_skill(u), "no false alarm merely because someone is near")
	run.creatures._set_target(run.state.units[enemy], lamp, "unit", "engage")
	check(run.creatures.use_skill(u), "incoming threat closes the shutter")
	var copy = State.unpack(run.state.pack())
	eq(float(copy.units[lamp]["lamp_shutter_t"]), 2.2, "closed shutter survives save")
	var hp := float(u["hp"])
	run.creatures.hurt(-1, lamp, 2.0, "hazard")
	eq(float(u["hp"]), hp - 2.0, "environment goes through")
	check(u.has("lamp_shutter_t"), "hazard did not waste the shutter")
	run.creatures.hurt(enemy, lamp, 14.0, "enemy shot", "fire")
	eq(float(u["hp"]), hp - 4.0, "12 points absorbed from one enemy hit")
	check(not u.has("lamp_shutter_t"), "the hit consumed the cover")
	run.creatures.hurt(enemy, lamp, 2.0, "second shot")
	eq(float(u["hp"]), hp - 6.0, "following hits go through")
	check(not run.creatures.use_skill(u), "has a regular cooldown")
	u["skill_cd"] = 0.0
	check(run.creatures.use_skill(u), "can close again")
	run.creatures._timers(u, 2.25)
	check(not u.has("lamp_shutter_t"), "also opens when it expires unused")
	run.free()


func test_lantern_crossfire_needs_a_second_ally_in_real_striking_range() -> void:
	var run = Run.new()
	run.start(41839)
	run.state.phase = "sandbox"
	var at := _skull_lane(run)
	check(at.x >= 0, "test corridor exists")
	if at.x < 0:
		run.free()
		return
	var lamp: int = run.creatures.spawn_creature("species.lantern", at)
	var u: Dictionary = run.state.units[lamp]
	var e: int = run.creatures.spawn_enemy("enemy.knight", at + Vector2i(2, 0))
	var v: Dictionary = run.state.units[e]
	for j in 2:
		var dummy: int = run.creatures.spawn_enemy("enemy.offshoot", at + Vector2i.RIGHT)
		run.creatures.hurt(lamp, dummy, 1000.0, "fixture kill")
	check(run.creatures.choose_evolution(lamp, "form.arc_cage"), "choose the offensive form")
	u["skill_cd"] = 0.0
	run.creatures._set_target(u, e, "unit", "engage")
	check(not run.creatures.use_skill(u), "not a solo burst")
	var friend: int = run.creatures.spawn_creature("species.blood_tick", at)
	var a: Dictionary = run.state.units[friend]
	run.creatures._set_target(a, e, "unit", "engage")
	check(not run.creatures.use_skill(u), "the ally must have reached its target")
	a["pos"] = [at.x + 1, at.y]
	a["stun_t"] = 1.0
	check(not run.creatures.use_skill(u), "stunned ally cannot contribute")
	a["stun_t"] = 0.0
	var g = run.state.grid
	var wall: int = g.idx(at + Vector2i.RIGHT)
	g.bulkhead[wall] = 1
	check(not run.creatures.use_skill(u), "this line is blocked")
	g.bulkhead[wall] = 0
	v["hidden"] = true
	check(not run.creatures.use_skill(u), "no crossfire into hiding")
	v["hidden"] = false
	v["hp"] = 0.1
	check(run.creatures.use_skill(u), "two attackers with a clear path trigger the arc")
	check(not run.state.units.has(e), "actual strike finished this enemy")
	eq(int(u["xp"]), 9, "skill kill is the Lantern's")
	eq(int(a["xp"]), 0, "merely being in position gives no shared XP")
	run.free()


func test_salamander_quenches_one_structure_tile_before_saving_itself() -> void:
	var run = Run.new()
	run.start(41839)
	run.state.phase = "sandbox"
	var grid = run.state.grid
	var core: Vector2i = run.organs.cells_of(run.organs.heart_uid())[0]
	var at := Vector2i(-1, -1)
	for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if grid.walkable(core + Vector2i(offset)):
			at = core + Vector2i(offset)
			break
	check(at.x >= 0, "walkable tile by Core")
	if at.x < 0:
		run.free()
		return
	var salamander: int = run.creatures.spawn_creature("species.salamander", at)
	var u: Dictionary = run.state.units[salamander]
	u["xp"] = Defs.GROWTH["xp_per_kill"] * 2
	check(run.creatures.choose_evolution(salamander, "form.kiln_crest"), "choose the terrain defender")
	check(run.fire.fireproof(u), "evolution preserves fireproof identity")
	u["skill_cd"] = 0.0
	grid.fire[grid.idx(at)] = 6.0
	check(not run.creatures.use_skill(u), "uninjured salamander does not waste its cast on its own square")
	var nearby: Vector2i = core
	for p in run.organs.cells_of(run.organs.heart_uid()):
		if p != core:
			nearby = p
			break
	check(nearby != core, "second structure tile exists")
	grid.fire[grid.idx(core)] = 6.0
	grid.fire[grid.idx(nearby)] = 6.0
	u["hp"] = 29.0
	check(run.creatures.use_skill(u), "fire ignited a nearby allied construction")
	check(not grid.on_fire(core) and grid.on_fire(nearby) and grid.on_fire(at), "quenches exactly nearest building tile")
	eq(float(u["hp"]), 43.0, "receives 14 health")
	check(not run.creatures.use_skill(u), "no repeated instant extinguishing")
	grid.fire[grid.idx(nearby)] = 0.0
	u["skill_cd"] = 0.0
	check(run.creatures.use_skill(u), "injured salamander can recover from its own fire tile")
	eq(float(u["hp"]), float(u["max_hp"]), "healing respects the cap")
	check(not grid.on_fire(at), "consumed floor fire")
	run.free()


func test_salamander_dart_stops_no_movement_and_only_targets_a_siege() -> void:
	var run = Run.new()
	run.start(41839)
	run.state.phase = "sandbox"
	var at := _skull_lane(run)
	check(at.x >= 0, "test corridor exists")
	if at.x < 0:
		run.free()
		return
	var salamander: int = run.creatures.spawn_creature("species.salamander", at)
	var u: Dictionary = run.state.units[salamander]
	var target: int = run.creatures.spawn_enemy("enemy.knight", at + Vector2i(2, 0))
	var v: Dictionary = run.state.units[target]
	for j in 2:
		var dummy: int = run.creatures.spawn_enemy("enemy.offshoot", at + Vector2i.RIGHT)
		run.creatures.hurt(salamander, dummy, 1000.0, "fixture kill")
	check(run.creatures.choose_evolution(salamander, "form.ash_needle"), "choose the hunter")
	u["skill_cd"] = 0.0
	run.creatures._set_target(u, target, "unit", "engage")
	run.creatures._set_target(v, salamander, "unit", "engage")
	check(not run.creatures.use_skill(u), "does not fire a shot at an ordinary duel")
	run.creatures._set_target(v, run.organs.heart_uid(), "organ", "engage")
	var grid = run.state.grid
	var wall: int = grid.idx(at + Vector2i.RIGHT)
	grid.bulkhead[wall] = 1
	check(not run.creatures.use_skill(u), "does not fire through a bulkhead")
	grid.bulkhead[wall] = 0
	v["pos"] = [at.x + 1, at.y]
	check(not run.creatures.use_skill(u), "inside bite range, keep the melee hit")
	v["pos"] = [at.x + 2, at.y]
	v["state"] = "flee"
	check(not run.creatures.use_skill(u), "does not chase a fleeing opponent with this skill")
	v["state"] = "engage"
	var hp := float(v["hp"])
	check(run.creatures.use_skill(u), "fires at the forward threat on the Core")
	check(float(v["hp"]) < hp, "dealt fire damage")
	eq(str(v["last_hit"]["kind"]), "fire", "element preserved")
	eq(float(v["stun_t"]), 0.0, "no stun")
	check(not grid.burning(), "dart does not start a tile fire")
	u["skill_cd"] = 0.0
	v["hp"] = 0.1
	check(run.creatures.use_skill(u) and not run.state.units.has(target), "confirmed killing dart")
	eq(int(u["xp"]), 9, "skill kill is the Salamander's personal XP")
	run.free()


func test_crystal_stitch_saves_one_besieged_structure_but_never_the_core() -> void:
	var run = Run.new()
	run.start(41839)
	run.state.phase = "sandbox"
	var at := _skull_lane(run)
	check(at.x >= 0, "test corridor exists")
	if at.x < 0:
		run.free()
		return
	var sentinel: int = run.creatures.spawn_creature("species.crystal_guard", at)
	var u: Dictionary = run.state.units[sentinel]
	u["xp"] = Defs.GROWTH["xp_per_kill"] * 2
	check(run.creatures.choose_evolution(sentinel, "form.vault_buttress"), "choose the structure support")
	u["skill_cd"] = 0.0
	var organ: int = run.organs.place("organ.stomach", at + Vector2i.RIGHT)
	check(organ >= 0, "built a repairable structure")
	if organ < 0:
		run.free()
		return
	var enemy: int = run.creatures.spawn_enemy("enemy.knight", at + Vector2i(3, 0))
	var v: Dictionary = run.state.units[enemy]
	var heart: int = run.organs.heart_uid()
	run.state.organs[heart]["hp"] = 10.0
	run.creatures._set_target(v, heart, "organ", "engage")
	check(not run.creatures.use_skill(u), "Core is never a stitch target")
	run.creatures._set_target(v, organ, "organ", "engage")
	check(not run.creatures.use_skill(u), "healthy structure is not an emergency")
	run.state.organs[organ]["hp"] = 25.0
	run.creatures._set_target(v, sentinel, "unit", "engage")
	check(not run.creatures.use_skill(u), "structure is wounded but not under attack")
	run.creatures._set_target(v, organ, "organ", "engage")
	check(run.creatures.use_skill(u), "repair while enemy is committed to this structure")
	eq(float(run.state.organs[organ]["hp"]), 43.0, "restored 18 health to the threatened structure")
	eq(float(run.state.organs[heart]["hp"]), 10.0, "core health remains unchanged")
	eq(float(u["shield"]), 0.0, "personal technique replaces the base shield")
	check(not run.creatures.use_skill(u), "cooldown prevents repeated heals")
	run.free()


func test_crystal_prism_trades_one_slow_for_damage_without_stun() -> void:
	var run = Run.new()
	run.start(41839)
	run.state.phase = "sandbox"
	var at := _skull_lane(run)
	check(at.x >= 0, "test corridor exists")
	if at.x < 0:
		run.free()
		return
	var sentinel: int = run.creatures.spawn_creature("species.crystal_guard", at)
	var u: Dictionary = run.state.units[sentinel]
	for j in 2:
		var dummy: int = run.creatures.spawn_enemy("enemy.offshoot", at + Vector2i.RIGHT)
		run.creatures.hurt(sentinel, dummy, 1000.0, "fixture kill")
	check(run.creatures.choose_evolution(sentinel, "form.fracture_prism"), "choose the frost follow-up")
	u["skill_cd"] = 0.0
	var spot: Vector2i = at + Vector2i.RIGHT
	var e: int = run.creatures.spawn_enemy("enemy.knight", spot)
	var v: Dictionary = run.state.units[e]
	var old: int = run.creatures.spawn_enemy("enemy.knight", spot)
	var older: Dictionary = run.state.units[old]
	check(not run.creatures.use_skill(u), "normal enemies are not targets")
	older["slow_t"] = 1.0
	v["slow_t"] = 3.0
	v["hp"] = 0.1
	var grid = run.state.grid
	grid.bulkhead[grid.idx(spot)] = 1
	check(not run.creatures.use_skill(u), "blocking the target tile stops the strike")
	grid.bulkhead[grid.idx(spot)] = 0
	check(run.creatures.use_skill(u), "consumes longest slow first")
	check(not run.state.units.has(e), "the skill itself killed the target")
	eq(int(u["xp"]), 9, "confirmed kill credits the Sentinel only")
	eq(float(older["slow_t"]), 1.0, "the other enemy stays slowed")
	u["skill_cd"] = 0.0
	check(run.creatures.use_skill(u), "can fire on the remaining enemy after cooldown")
	eq(float(older["slow_t"]), 0.0, "converted the remaining slow into a strike")
	eq(float(older["stun_t"]), 0.0, "no stun was applied")
	eq(str(older["last_hit"]["kind"]), "frost", "frost hit is attributed normally")
	run.free()


func test_echo_courier_trades_concealment_for_one_retreating_ally() -> void:
	var run = Run.new()
	run.start(41839)
	run.state.phase = "sandbox"
	var at := _skull_lane(run)
	if at.x < 0:
		check(false, "expected open corridor")
		run.free()
		return
	var echo: int = run.creatures.spawn_creature("species.echo_kin", at)
	var u: Dictionary = run.state.units[echo]
	u["xp"] = 6
	check(run.creatures.choose_evolution(echo, "form.veil_courier"), "choose the courier")
	u["skill_cd"] = 0.0
	var friend: int = run.creatures.spawn_creature("species.blood_tick", at + Vector2i.RIGHT)
	var ally: Dictionary = run.state.units[friend]
	check(not run.creatures.use_skill(u), "no benefit for an ally not retreating")
	ally["state"] = "retreat"
	var speed: float = run.creatures._move_speed(ally)
	var spot := at + Vector2i.RIGHT
	run.state.grid.bulkhead[run.state.grid.idx(spot)] = 1
	check(not run.creatures.use_skill(u), "sealed path prevents the cast")
	run.state.grid.bulkhead[run.state.grid.idx(spot)] = 0
	check(run.creatures.use_skill(u), "hidden courier helps a retreat")
	check(not bool(u["hidden"]) and not bool(u["first_strike_ready"]), "caster spent concealment and opening strike")
	eq(float(ally["echo_passage_t"]), 2.5, "retreat window lasts 2.5 seconds")
	check(is_equal_approx(run.creatures._move_speed(ally), speed * 1.4), "real move speed increases by 40 percent")
	eq(str(ally["state"]), "retreat", "the ally keeps its own destination")
	ally["state"] = "engage"
	check(is_equal_approx(run.creatures._move_speed(ally), speed), "no offensive speed")
	run.free()


func test_echo_lance_punishes_alignment_without_disabling_enemies() -> void:
	var run = Run.new()
	run.start(41839)
	run.state.phase = "sandbox"
	var at := _skull_lane(run)
	if at.x < 0:
		check(false, "expected open corridor")
		run.free()
		return
	var echo: int = run.creatures.spawn_creature("species.echo_kin", at)
	var u: Dictionary = run.state.units[echo]
	u["xp"] = 6
	check(run.creatures.choose_evolution(echo, "form.mirror_lancer"), "choose the lancer")
	u["skill_cd"] = 0.0
	var front: int = run.creatures.spawn_enemy("enemy.knight", at + Vector2i.RIGHT)
	var rear: int = run.creatures.spawn_enemy("enemy.knight", at + Vector2i(2, 0))
	var v: Dictionary = run.state.units[front]
	var w: Dictionary = run.state.units[rear]
	run.creatures._set_target(u, front, "unit", "engage")
	check(not run.creatures.use_skill(u), "must reveal itself first")
	run.creatures._strike_unit(echo, front)
	w["pos"][1] += 0.8
	check(not run.creatures.use_skill(u), "an off-axis foe does not trigger a thrust")
	w["pos"][1] -= 0.8
	w["hp"] = 0.1
	var before := float(v["hp"])
	check(run.creatures.use_skill(u), "two aligned foes trigger a real hit")
	check(float(v["hp"]) < before and not run.state.units.has(rear), "both foes took damage")
	eq(float(v["stun_t"]), 0.0, "no stun")
	eq(int(u["xp"]), 9, "rear foe kill credits the correct Echo")
	run.free()


func test_ren_unlock_uses_finishes_not_minds_and_preserves_manual_guard() -> void:
	var run = Run.new()
	run.start(41839)
	run.state.phase = "sandbox"
	var at := _skull_lane(run)
	var ren: int = run.creatures.embody_zero()
	if at.x < 0 or ren < 0:
		check(false, "summoned Ren next to an open test lane")
		run.free()
		return
	var u: Dictionary = run.state.units[ren]
	u["pos"] = [float(at.x), float(at.y)]
	run.creatures.feed_zero(u, 40, 0.0)
	check(not run.creatures.choose_evolution(ren, "form.threshold_keeper"), "Minds only contribute to normal levels")
	for i in 2:
		var victim: int = run.creatures.spawn_enemy("enemy.offshoot", at + Vector2i.RIGHT)
		run.creatures.hurt(ren, victim, 1000.0, "fixture kill")
	eq(run.creatures.evolution_xp(u), 8, "existing combat kills grant 8 qualifying XP")
	u["storm_cd"] = 2.0
	check(run.creatures.choose_evolution(ren, "form.threshold_keeper"), "eligible after two personal finishes")
	check(not run.creatures.choose_evolution(ren, "form.broken_vigil"), "form cannot be changed")
	check(not run.creatures.zero_storm(), "selecting a form does not reset Q cooldown")
	u["storm_cd"] = 0.0
	var ally: int = run.creatures.spawn_creature("species.bone_crawler", at + Vector2i.RIGHT)
	var e: int = run.creatures.spawn_enemy("enemy.knight", at + Vector2i(2, 0))
	var v: Dictionary = run.state.units[e]
	run.creatures._set_target(v, ren, "unit", "engage")
	check(not run.creatures.zero_storm(), "does not shield Ren")
	eq(float(u["storm_cd"]), 0.0, "missed guard never spends Q")
	run.creatures._set_target(v, ally, "unit", "engage")
	check(not run.creatures.use_skill(u), "automatic ability never uses the hero action")
	check(run.creatures.zero_storm(), "manual Q places a real barrier")
	eq(float(run.state.units[ally]["rampart_hp"]), 18.0, "shield is live")
	eq(float(run.state.units[ally]["rampart_t"]), 3.0, "shield is temporary")
	eq(float(u["storm_cd"]), 20.0, "shared Q cooldown")
	run.free()


func test_ren_sentence_picks_only_one_highest_max_hp_enemy() -> void:
	var run = Run.new()
	run.start(41839)
	run.state.phase = "sandbox"
	var at := _skull_lane(run)
	var ren: int = run.creatures.embody_zero()
	if at.x < 0 or ren < 0:
		check(false, "summoned Ren next to an open test lane")
		run.free()
		return
	var u: Dictionary = run.state.units[ren]
	u["kills"] = 2
	u["pos"] = [float(at.x), float(at.y)]
	check(run.creatures.choose_evolution(ren, "form.broken_vigil"), "unlocks from an existing kill counter")
	var spot := at + Vector2i.RIGHT
	var weak: int = run.creatures.spawn_enemy("enemy.pilgrim", spot)
	var strong: int = run.creatures.spawn_enemy("enemy.knight", spot)
	var before := float(run.state.units[weak]["hp"])
	run.state.units[strong]["hp"] = 0.1
	run.state.grid.bulkhead[run.state.grid.idx(spot)] = 1
	check(not run.creatures.zero_storm(), "a closed wall stops Q without spending it")
	run.state.grid.bulkhead[run.state.grid.idx(spot)] = 0
	check(run.creatures.zero_storm(), "strikes at the enemy with higher maximum health")
	check(not run.state.units.has(strong), "finishes the Knight")
	eq(float(run.state.units[weak]["hp"]), before, "bystander is not hit")
	eq(int(u["kills"]), 3, "manual ability credits Ren for the finish")
	run.free()
