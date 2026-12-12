extends RefCounted
## A fallen ally and its hunter share one challenge. All transient data lives in
## the run's serialized story, never in the menu or a global singleton.
const Defs = preload("res://scripts/ag/data/defs.gd")
const NAMES := ["Flint", "Ember", "Mica", "Reed", "Briar", "Gale", "Cinder", "Thorn"]
const WOLVES := ["Varg", "Sable", "Skoll", "Rime", "Ashfang", "Morrow"]
const POWERS := {
	"iron": "Iron Oath · Start each wave with at least 30 shield.",
	"fire": "Cinder · Every third basic attack deals double damage.",
	"mercy": "Mercy · Each kill heals the most wounded ally for 20 HP.",
}
const HUNTERS := {
	"enemy.knight": "iron", "enemy.pilgrim": "mercy", "enemy.burner": "fire",
	"enemy.zealot": "fire", "enemy.raider": "iron", "enemy.sapper": "mercy",
}


static func clean(value) -> Dictionary:
	if not value is Dictionary or not Defs.SPECIES.has(value.get("species", "")) or not HUNTERS.has(value.get("hunter", "")):
		return {}
	var quirks := []
	if value.get("quirks") is Array:
		for q in value.quirks:
			if Defs.QUIRKS.pool.has(q) and not quirks.has(q) and quirks.size() < 2:
				quirks.append(q)
	return {"rank": clampi(int(value.get("rank", 0)), 0, 3), "species": value.species, "hunter": value.hunter, "quirks": quirks,
		"name": value.name if value.get("name", "") in NAMES else NAMES[0],
		"xp": clampi(int(value.get("xp", 0)), 0, 10000), "kills": clampi(int(value.get("kills", 0)), 0, 10000)}


static func wolf(record: Dictionary) -> String:
	return WOLVES[HUNTERS.keys().find(record.hunter)]


static func ward(rank: int) -> int:
	return 15 * clampi(rank, 0, 3)


## Only a fought challenge can promote a rival. Skipping a challenge preserves it.
static func legacy(s, won: bool) -> Dictionary:
	var pact: Dictionary = s.story.get("chime", {})
	var record := clean(pact.get("record", {}))
	if not record.is_empty() and pact.status in ["failed", "planned", "waiting"]:
		if pact.status == "failed" or (pact.status == "planned" and pact.get("arrived", false)):
			record.rank = mini(3, record.rank + 1)
		return record
	var fallen := clean(s.story.get("fallen", {}))
	return {} if won and int(fallen.get("rank", 0)) == 0 else fallen


static func remember(s, u: Dictionary, killer: int) -> void:
	if s.phase != "wave" or not Defs.SPECIES.has(u.def) or u.has("chime_name"):
		return
	var foe: Dictionary = s.units.get(killer, {})
	var cause := str(foe.get("def", u.last_hit.get("by", "")))
	if not Defs.ENEMIES.has(cause) and not Defs.BOSSES.has(cause):
		return
	# Special encounters never duplicate scripted bosses or story characters.
	var hunter := cause if HUNTERS.has(cause) else "enemy.knight"
	var old: Dictionary = s.story.get("fallen", {})
	if int(old.get("rank", 0)) > 0 or int(old.get("kills", -1)) > int(u.kills):
		return
	s.story["fallen"] = clean({"species": u.def, "hunter": hunter, "xp": u.xp,
		"kills": u.kills, "quirks": u.get("quirks", []), "name": NAMES[posmod(int(u.uid) + s.seed_value, NAMES.size())]})


static func offer(s) -> Dictionary:
	if s.phase != "reward" or s.story.has("chime") or s.lost:
		return {}
	return clean(s.story.get("fallen", {}))


static func recall(inv, bind_wolf := false) -> bool:
	var s = inv.s
	var record := offer(s)
	var core: int = inv.organs.heart_uid()
	if record.is_empty() or core < 0:
		return false
	var cells: Array = inv.creatures.paths.stand_cells(inv.organs.cells_of(core))
	if cells.is_empty():
		return false
	if bind_wolf and record.rank == 0:
		return false
	var uid: int = inv.creatures.spawn_creature("species.devourer" if bind_wolf else record.species, cells[0])
	if uid < 0:
		return false
	var u: Dictionary = s.units[uid]
	if bind_wolf:
		u["wolf_rank"] = record.rank
		u["chime_name"] = wolf(record)
		u.shield = float(ward(record.rank))
		s.story.erase("fallen")
		s.story["chime"] = {"hero": uid, "name": u.chime_name, "status": "bound", "wave": s.wave}
		s.fx.emit("chime_return", uid, 0.0)
		return true
	u["chime_name"] = record.name
	u["kills"] = record.kills
	u["quirks"] = record.quirks.duplicate()
	inv.creatures._grow(u, record.xp)
	inv.creatures._restat(u)
	u.hp = u.max_hp
	s.story.erase("fallen")
	s.story["chime"] = {"hero": uid, "name": record.name, "hunter": record.hunter,
		"wave": s.wave + 1, "status": "waiting", "record": record}
	s.fx.emit("chime_return", uid, 0.0)
	return true


static func plan(s) -> void:
	var pact: Dictionary = s.story.get("chime", {})
	if pact.get("status") != "waiting":
		return
	var queue: Array = s.next_wave.queue
	var gate: Vector2i = s.grid.entrances[0]
	var cell: Array = queue[0].cell if not queue.is_empty() else [gate.x, gate.y]
	var index := queue.size()
	for i in queue.size():
		if str(queue[i].enemy).begins_with("boss."):
			index = i
			break
	queue.insert(index, {"enemy": pact.hunter, "cell": cell.duplicate(), "elite": 2.0, "chime_shadow": true})
	pact.status = "planned"


static func dawn(s) -> void:
	for u in s.units.values():
		if u.has("wolf_rank"):
			u.shield = maxf(ward(u.wolf_rank), float(u.shield))
		if u.get("chime_power") == "iron":
			u.shield = maxf(30.0, float(u.shield))


static func resolve(s) -> void:
	var pact: Dictionary = s.story.get("chime", {})
	if pact.get("status") != "planned" or int(pact.wave) != s.wave:
		return
	var uid := int(pact.hero)
	if not s.units.has(uid) or not pact.get("slain", false):
		pact.status = "failed"
		return
	pact.status = "won"
	var u: Dictionary = s.units[uid]
	u["chime_power"] = HUNTERS[pact.hunter]
	if u.chime_power == "iron":
		u.shield = maxf(30.0, float(u.shield))
	s.fx.emit("chime_won", uid, 0.0)


static func mercy(creatures) -> void:
	var lowest := 1.0
	var patient := {}
	for uid in creatures.team_units("abyss"):
		var u: Dictionary = creatures.s.units[uid]
		var ratio := float(u.hp) / maxf(1.0, float(u.max_hp))
		if ratio > 0.0 and ratio < lowest:
			lowest = ratio
			patient = u
	if not patient.is_empty():
		creatures.heal(patient, 20.0)
