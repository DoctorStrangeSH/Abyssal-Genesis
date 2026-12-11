extends RefCounted
## The dungeon grid of one sprout (GDD 4, TECH_SPEC 3 "Cell"). Plain layers, one value per cell.
## Logic and drawing both read only this, so the visible map and the logical map cannot drift apart.

const ROCK := 0
const FLOOR := 1

# tissue / surface kind of a floor cell
const T_FLESH := 0
const T_BONE := 1     # Catacombs: old bones, a mineral deposit
const T_WATER := 2    # walkable, organs cannot grow on it
const T_RUIN := 3     # EDEN ruins: tiles and plaques
const T_VEIN := 4     # Root Passages: an essence vein (an Altar on it gives essence)
const T_RELIC := 6    # a find: click it to read (Ren's wooden sword in the Root Passages)
const T_CAP := 7      # Mushroom Depths: spore caps (a Summoning Gate on them gives shards)
const T_PUMP := 8     # Flooded Mines: a Protocol pump (sends current through its water; seize it with a structure next to it)
const T_CAPSULE := 9  # Flooded Mines: EDEN capsules of subjects 1-10 (a find)
const T_BATTERY := 10 # White Labs: an old EDEN battery (a Mana Crystal on it gives more mana)
const T_TERMINAL := 11 # White Labs: a quarantine terminal (seize it with a structure next to it)
const T_PHOTO := 12   # White Labs: a staff photograph (a find)
const T_ASH := 13     # Ash Depths: an ash heap (fire burns longer and spreads faster here)
const T_EMBER := 14   # Ash Depths: an ember vent (flares up during waves)
const T_LETTER := 15  # Ash Depths: a scorched note (a find)
const T_SING := 16    # Crystal Caves: a singing crystal
const T_NOTE := 17    # Crystal Caves: one of the seven notes of the lullaby (a find)
const T_THREAD := 18  # Nerve Labyrinth: a living thread of memory (the Chorus reaches up through it)
const T_NAMES := 19   # Nerve Labyrinth: the wall of names (a find)
const T_BORE := 20    # Dawn's Drill: a tunnel bored by the Order's drills (scorched floor)
const T_DAWN := 21    # Dawn's Drill: a shard of dawnstone (a find)
const T_STAR := 22    # Primordial Core: roots glowing with old starlight (the Root's song does not slow anyone here)
const T_ORE := 23     # Design 5.2: a seam of deep ore (a Deep Drill on it mines ore until it runs dry)
const T_ROOT := 5     # Root Passages: a wall of living roots (may wither; grown roots are marked with it)

const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var w: int = 0
var h: int = 0
var floor := PackedByteArray()
var tissue := PackedByteArray()
var room := PackedInt32Array()       # room index or -1 (corridor / rock)
var organ := PackedInt32Array()      # organ uid or -1
var channel := PackedByteArray()     # 1 = living channel
var scar := PackedFloat32Array()     # damage left on the cell (destroyed organs, burns)
var sealed := PackedByteArray()      # 1 = a temporary muscle wall (command "Seal passage")
var spore := PackedByteArray()       # 1 = spores on the floor (Mushroom Depths, spore_system.gd)
var fire := PackedFloat32Array()     # seconds of fire left on the cell (Ash Depths, fire_spread.gd)
var bulkhead := PackedByteArray()    # 1 = a sealed quarantine bulkhead (White Labs, quarantine_system.gd)

var rooms: Array = []                # Array of Rect2i
var heart_room: int = -1
var room_kind: Array = []            # Design 4.3: per hall "core"/"plain"/"vein"/"crypt"/"shrine"/"trap"
var entrances: Array = []            # Array of Vector2i on the map border


func _init(width: int = 0, height: int = 0) -> void:
	resize(width, height)


func resize(width: int, height: int) -> void:
	w = width
	h = height
	var n := w * h
	floor = PackedByteArray(); floor.resize(n); floor.fill(ROCK)
	tissue = PackedByteArray(); tissue.resize(n); tissue.fill(T_FLESH)
	room = PackedInt32Array(); room.resize(n); room.fill(-1)
	organ = PackedInt32Array(); organ.resize(n); organ.fill(-1)
	channel = PackedByteArray(); channel.resize(n); channel.fill(0)
	scar = PackedFloat32Array(); scar.resize(n); scar.fill(0.0)
	sealed = PackedByteArray(); sealed.resize(n); sealed.fill(0)
	spore = PackedByteArray(); spore.resize(n); spore.fill(0)
	bulkhead = PackedByteArray(); bulkhead.resize(n); bulkhead.fill(0)
	fire = PackedFloat32Array(); fire.resize(n); fire.fill(0.0)
	rooms = []
	room_kind = []
	heart_room = -1
	entrances = []


func idx(c: Vector2i) -> int:
	return c.y * w + c.x


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < w and c.y < h


func is_floor(c: Vector2i) -> bool:
	return in_bounds(c) and floor[idx(c)] == FLOOR


func tissue_at(c: Vector2i) -> int:
	return tissue[idx(c)] if in_bounds(c) else -1


func organ_at(c: Vector2i) -> int:
	return organ[idx(c)] if in_bounds(c) else -1


func has_channel(c: Vector2i) -> bool:
	return in_bounds(c) and channel[idx(c)] == 1


func is_entrance(c: Vector2i) -> bool:
	return entrances.has(c)


## Creatures and invaders walk on floor that no organ occupies.
func walkable(c: Vector2i) -> bool:
	return is_floor(c) and organ[idx(c)] == -1 and sealed[idx(c)] == 0 and bulkhead[idx(c)] == 0


func burning() -> bool:
	for v in fire:
		if v > 0.0:
			return true
	return false


func on_fire(c: Vector2i) -> bool:
	return in_bounds(c) and fire[idx(c)] > 0.0


func is_sealed(c: Vector2i) -> bool:
	return in_bounds(c) and sealed[idx(c)] == 1


func neighbors(c: Vector2i) -> Array:
	var out: Array = []
	for d in DIRS:
		var n: Vector2i = c + d
		if in_bounds(n):
			out.append(n)
	return out


## Cells reachable from `start` through floor (ignores organs). Used to verify generation.
func flood_floor(start: Vector2i) -> Dictionary:
	var seen := {start: true}
	var queue: Array = [start]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for n in neighbors(c):
			if not seen.has(n) and is_floor(n):
				seen[n] = true
				queue.append(n)
	return seen


func room_center(i: int) -> Vector2i:
	var r: Rect2i = rooms[i]
	return r.position + r.size / 2


# ------------------------------------------------------------------ save

func to_dict() -> Dictionary:
	var rs: Array = []
	for r in rooms:
		rs.append([r.position.x, r.position.y, r.size.x, r.size.y])
	var es: Array = []
	for e in entrances:
		es.append([e.x, e.y])
	return {
		"w": w, "h": h, "rooms": rs, "heart_room": heart_room, "entrances": es, "room_kind": room_kind.duplicate(),
		"floor": Marshalls.raw_to_base64(floor), "tissue": Marshalls.raw_to_base64(tissue),
		"room": Marshalls.raw_to_base64(room.to_byte_array()), "organ": Marshalls.raw_to_base64(organ.to_byte_array()),
		"channel": Marshalls.raw_to_base64(channel), "scar": Marshalls.raw_to_base64(scar.to_byte_array()),
		"sealed": Marshalls.raw_to_base64(sealed),
	}.merged({"spore": Marshalls.raw_to_base64(spore)} if spore.count(1) > 0 else {}).merged(
		{"bulkhead": Marshalls.raw_to_base64(bulkhead)} if bulkhead.count(1) > 0 else {}).merged(
		{"fire": Marshalls.raw_to_base64(fire.to_byte_array())} if burning() else {})


static func from_dict(d: Dictionary):
	var g = load("res://scripts/ag/run/grid_state.gd").new(int(d.get("w", 0)), int(d.get("h", 0)))
	var n: int = g.w * g.h
	var f := Marshalls.base64_to_raw(str(d.get("floor", "")))
	var t := Marshalls.base64_to_raw(str(d.get("tissue", "")))
	var r := Marshalls.base64_to_raw(str(d.get("room", ""))).to_int32_array()
	var o := Marshalls.base64_to_raw(str(d.get("organ", ""))).to_int32_array()
	var c := Marshalls.base64_to_raw(str(d.get("channel", "")))
	var s := Marshalls.base64_to_raw(str(d.get("scar", ""))).to_float32_array()
	if f.size() != n or t.size() != n or r.size() != n or o.size() != n or c.size() != n or s.size() != n:
		return null
	g.floor = f; g.tissue = t; g.room = r; g.organ = o; g.channel = c; g.scar = s
	var sl := Marshalls.base64_to_raw(str(d.get("sealed", "")))
	if sl.size() == n:
		g.sealed = sl
	var sp := Marshalls.base64_to_raw(str(d.get("spore", "")))
	if sp.size() == n:
		g.spore = sp
	var fr := Marshalls.base64_to_raw(str(d.get("fire", ""))).to_float32_array()
	if fr.size() == n:
		g.fire = fr
	var bh := Marshalls.base64_to_raw(str(d.get("bulkhead", "")))
	if bh.size() == n:
		g.bulkhead = bh
	for rr in d.get("rooms", []):
		g.rooms.append(Rect2i(int(rr[0]), int(rr[1]), int(rr[2]), int(rr[3])))
	g.heart_room = int(d.get("heart_room", -1))
	for k in d.get("room_kind", []):
		g.room_kind.append(str(k))
	for e in d.get("entrances", []):
		g.entrances.append(Vector2i(int(e[0]), int(e[1])))
	return g
