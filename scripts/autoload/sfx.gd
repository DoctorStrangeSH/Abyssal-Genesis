extends Node
## Sound effects. Registered as autoload "Sfx".  Sfx.play("hit")
## One-shots from res://audio/sfx/<name>.ogg, a small pool of players,
## and a per-sound cooldown so a big fight does not turn into noise.

const POOL := 10
const MIN_GAP := {"hit": 0.07, "warden_hit": 0.1, "click": 0.03, "death": 0.08, "place": 0.05}
const VOLUME := {"hit": -8.0, "warden_hit": -5.0, "click": -10.0, "death": -4.0, "devour": -3.0,
	"loot": -6.0, "place": -4.0, "level": -3.0, "combo": -3.0, "escape": -4.0, "ability": -2.0, "boss": 0.0, "blast": -1.0, "ignite": -3.0, "quench": -3.0, "nightfall": -1.0, "sunburst": -4.0}

var players: Array = []
var players_2d: Array = []   # Abyssal Genesis combat foley, positioned on the map (camera = listener)
var next_2d := 0
var variants := {}           # "ag/hit_bone" -> 3
var amb: AudioStreamPlayer = null
var streams := {}
var last := {}
var next_player := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	for i in 16:
		var q := AudioStreamPlayer2D.new()
		q.max_distance = 700.0
		q.attenuation = 1.4
		q.panning_strength = 0.8
		add_child(q)
		players_2d.append(q)


func _stream(name: String) -> AudioStream:
	if not streams.has(name):
		var path := "res://audio/sfx/%s.ogg" % name
		streams[name] = load(path) if ResourceLoader.exists(path) else null
	return streams[name]


func play(name: String, pitch_jitter: float = 0.08) -> void:
	if Meta.sfx_volume <= 0.0:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(last.get(name, -10.0)) < float(MIN_GAP.get(name, 0.0)):
		return
	var s := _stream(name)
	if s == null:
		return
	last[name] = now
	var p: AudioStreamPlayer = players[next_player]
	next_player = (next_player + 1) % POOL
	p.stream = s
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.volume_db = float(VOLUME.get(name, -4.0)) + linear_to_db(maxf(Meta.sfx_volume, 0.0001))
	p.play()


## A foley one-shot at a map position; picks one of the recorded variants (<name>_0.._N.ogg).
## gap: minimum seconds between two plays of the same sound (a big fight must stay readable).
func play_at(name: String, pos: Vector2, db: float = 0.0, gap: float = 0.05) -> void:
	if Meta.sfx_volume <= 0.0:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(last.get(name, -10.0)) < gap:
		return
	if not variants.has(name):
		var n := 0
		while ResourceLoader.exists("res://audio/sfx/%s_%d.ogg" % [name, n]):
			n += 1
		variants[name] = n
	var cnt: int = variants[name]
	if cnt == 0:
		return
	var s := _stream("%s_%d" % [name, randi() % cnt])
	if s == null:
		return
	last[name] = now
	var q: AudioStreamPlayer2D = players_2d[next_2d]
	next_2d = (next_2d + 1) % players_2d.size()
	q.stream = s
	q.global_position = pos
	q.pitch_scale = 1.0 + randf_range(-0.06, 0.06)
	q.volume_db = db + linear_to_db(maxf(Meta.sfx_volume, 0.0001))
	q.play()


## Quiet looping room tone under a run ("" stops it).
func ambience(name: String, db: float = -16.0) -> void:
	if amb == null:
		amb = AudioStreamPlayer.new()
		add_child(amb)
	if name == "":
		amb.stop()
		return
	var s = _stream(name)
	if s == null:
		return
	if s is AudioStreamOggVorbis:
		s.loop = true
	amb.stream = s
	amb.volume_db = db + linear_to_db(maxf(Meta.sfx_volume, 0.0001))
	amb.play()


func _exit_tree() -> void:
	for p in players + players_2d:
		p.stop()
		p.stream = null
	if amb != null:
		amb.stop()
		amb.stream = null
	streams.clear()
