extends Node
## Achievements (ROADMAP stage 14). Kept locally in user://ag/achievements.json; mirrored to Steam when the
## GodotSteam singleton is present in the build (Engine.has_singleton("Steam")). Steam Cloud needs no code:
## the Steamworks auto-cloud rule points at the user://ag/ folder (docs/STEAM.md).
## `check(campaign, state)` is called after waves, rooting and campaign changes; it returns new unlocks.

signal unlocked(id: String)

const FILE := "achievements.json"
## id -> name, desc. The Steam API name is the id in upper case with "." -> "_".
const LIST := {
	"ach.first_root": {"name": "First Roots", "desc": "A sprout takes root."},
	"ach.act2": {"name": "Legacy", "desc": "Reach Act II."},
	"ach.act3": {"name": "The Makers", "desc": "Reach Act III."},
	"ach.act4": {"name": "Resonance", "desc": "Reach Act IV."},
	"ach.act5": {"name": "The Last Form", "desc": "Reach Act V."},
	"ach.all_biomes": {"name": "Beneath the World", "desc": "Take root in all ten biomes."},
	"ach.ending": {"name": "An Ending", "desc": "Choose at the Heart."},
	"ach.three_endings": {"name": "Other Dawns", "desc": "See three endings in the Book of Outcomes."},
	"ach.all_endings": {"name": "The Book of Outcomes", "desc": "See all six endings."},
	"ach.lullaby": {"name": "Seven Notes", "desc": "Gather all seven notes of Lia's lullaby."},
	"ach.spare_brann": {"name": "Mercy for the Foreman", "desc": "Let Brann walk out of the Abyss."},
	"ach.keeper": {"name": "Order Cancelled", "desc": "Free the subjects of the Flooded Mines with Voss's voice."},
	"ach.archive": {"name": "A Voice of Many", "desc": "Keep 30 minds in the Archive."},
	"ach.hybrid": {"name": "Something New", "desc": "Fuse a hybrid in the Fusion Chamber."},
	"ach.branch": {"name": "It Evolves", "desc": "Choose an evolution branch for a line of creatures."},
	"ach.level3": {"name": "Deep Ore", "desc": "Strengthen a structure to level 3."},
	"ach.ten_machines": {"name": "A Living Network", "desc": "Have ten different machines working in one sprout."},
	"ach.army": {"name": "The Abyss Answers", "desc": "Have 25 creatures at once."},
	"ach.echo5": {"name": "Deep Echo", "desc": "Take root at echo depth V."},
	"ach.echo10": {"name": "The Night under the Mountain", "desc": "Take root at echo depth X."},
	"ach.all_memories": {"name": "What If", "desc": "See all four echo memories."},
}

var got := {}   # id -> true
var dir := "user://ag/"
var disabled := false   # bots and tests


func _ready() -> void:
	_load()
	if Engine.has_singleton("Steam"):
		var steam = Engine.get_singleton("Steam")
		if steam.has_method("steamInit"):
			steam.steamInit()


func has(id: String) -> bool:
	return got.has(id)


func check(c, s = null) -> Array:
	var out: Array = []
	if c == null:
		return out
	for id in LIST:
		if not got.has(id) and _earned(str(id), c, s):
			_unlock(str(id))
			out.append(str(id))
	return out


func _earned(id: String, c, s) -> bool:
	match id:
		"ach.first_root":
			return c.sprouts_rooted > 0
		"ach.act2":
			return c.act >= 2
		"ach.act3":
			return c.act >= 3
		"ach.act4":
			return c.act >= 4
		"ach.act5":
			return c.act >= 5
		"ach.all_biomes":
			return c.rooted.size() >= 10
		"ach.ending":
			return c.flags.has("ending")
		"ach.three_endings":
			return c.endings_seen.size() >= 3
		"ach.all_endings":
			return c.endings_seen.size() >= 6
		"ach.lullaby":
			return c.flags.has("lullaby")
		"ach.spare_brann":
			return str(c.decisions.get("E1", "")) == "spare"
		"ach.keeper":
			return c.flags.has("keeper_released")
		"ach.archive":
			return c.minds_archived >= 30
		"ach.echo5":
			return c.echo_depth_max >= 5
		"ach.echo10":
			return c.echo_depth_max >= 10
		"ach.all_memories":
			for sc in ["scene.echo_lia", "scene.echo_voss", "scene.echo_seil", "scene.echo_door"]:
				if not c.flags.has(sc):
					return false
			return true
	if s == null:
		return false
	match id:
		"ach.hybrid":
			return int(s.stats.get("hybrids", 0)) > 0
		"ach.branch":
			return not (s.branches as Dictionary).is_empty()
		"ach.level3":
			for uid in s.organs:
				if int(s.organs[uid].get("level", 1)) >= 3:
					return true
		"ach.ten_machines":
			var kinds := {}
			for uid in s.organs:
				kinds[str(s.organs[uid]["def"])] = true
			return kinds.size() >= 11   # the Core does not count
		"ach.army":
			var n := 0
			for uid in s.units:
				if str(s.units[uid]["team"]) == "abyss":
					n += 1
			return n >= 25
	return false


func _unlock(id: String) -> void:
	got[id] = true
	if Engine.has_singleton("Steam"):
		var steam = Engine.get_singleton("Steam")
		steam.setAchievement(id.to_upper().replace(".", "_"))
		steam.storeStats()
	_save()
	unlocked.emit(id)


func _save() -> void:
	if disabled:
		return
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir + FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(got.keys()))


func _load() -> void:
	got = {}
	var f := FileAccess.open(dir + FILE, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	if d is Array:
		for id in d:
			got[str(id)] = true
