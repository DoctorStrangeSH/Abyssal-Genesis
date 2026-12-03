extends Control
## Design 4.3: the floor plan at a glance, like a roguelike's map. Halls by kind, yours outlined, the Core in gold,
## entrances, invaders (red) and your creatures (teal), the camera's view. Click to look there.

const S := 3.0   # pixels per cell

var sp
var cam: Camera2D
var view
var on_jump: Callable

const KIND_COL := {"core": Color("e8c86a"), "plain": Color("4a4060"), "vein": Color("5fd3c8"), "crypt": Color("e8dcc0"),
	"shrine": Color("b48cff"), "trap": Color("ff9a4a"), "vault": Color("e8c86a")}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = ""


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	if sp == null or sp.state == null or sp.state.grid == null:
		return
	var g = sp.state.grid
	var box := Vector2(56, 30) * S + Vector2(8, 8)
	draw_rect(Rect2(Vector2(-4, -4), box), Color("0d0a14", 0.88))
	draw_rect(Rect2(Vector2(-4, -4), box), Color("5a4a78"), false, 1.0)
	# corridors: every walkable cell outside a hall, faint
	for y in g.h:
		for x in g.w:
			var c := Vector2i(x, y)
			if g.is_floor(c) and g.room[g.idx(c)] < 0:
				draw_rect(Rect2(Vector2(x, y) * S, Vector2(S, S)), Color("2c2638"))
	for ri in g.rooms.size():
		var rect: Rect2i = g.rooms[ri]
		var k: String = sp.halls.kind(ri) if sp.halls != null else "plain"
		var col: Color = KIND_COL.get(k, KIND_COL["plain"])
		var mine: bool = sp.halls != null and sp.halls.is_claimed(ri)
		var rr := Rect2(Vector2(rect.position) * S, Vector2(rect.size) * S)
		draw_rect(rr, Color(col, 0.55 if mine else 0.22) if k != "plain" else Color("3a3350", 0.9 if mine else 0.6))
		if mine:
			draw_rect(rr, Color("c9f6fb", 0.8), false, 1.0)
	# Design 5.2: seams of deep ore glow copper (dim once they run dry)
	for y in g.h:
		for x in g.w:
			var oc := Vector2i(x, y)
			if g.tissue_at(oc) == 23:
				var dry: bool = float(sp.state.ore_left.get("%d,%d" % [x, y], 1.0)) <= 0.0
				draw_rect(Rect2(Vector2(x, y) * S - Vector2(0.5, 0.5), Vector2(S + 1, S + 1)), Color("7a6a60") if dry else Color("f0a050"))
	for e in g.entrances:
		draw_rect(Rect2(Vector2(e) * S - Vector2(1, 1), Vector2(S + 2, S + 2)), Color("ff6a4a"))
	if sp.invasions.dawn_trial_selected():
		var entry: Vector2i = sp.invasions.dawn_trial_entry()
		if g.in_bounds(entry):
			var marker := Vector2(entry) * S + Vector2(S, S) * 0.5
			draw_rect(Rect2(marker - Vector2(5, 5), Vector2(10, 10)), Color("ffab79"), false, 1.5)
	for uid in sp.state.units:
		var u: Dictionary = sp.state.units[uid]
		var p: Vector2 = sp.creatures.pos_of(u) * S + Vector2(S, S) * 0.5
		draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), Color("ff4a4a") if str(u["team"]) == "order" else Color("5fe8d8"))
	var hu: int = sp.organs.heart_uid()
	if hu >= 0:
		var hc: Vector2 = Vector2(sp.organs.cells_of(hu)[0]) * S
		draw_rect(Rect2(hc - Vector2(1, 1), Vector2(S + 2, S + 2)), Color("ffe08a"))
	if cam != null and view != null:
		var vs: Vector2 = get_viewport_rect().size / cam.zoom
		var tl: Vector2 = view.cell_at(cam.position - vs * 0.5)
		draw_rect(Rect2(Vector2(tl) * S, vs / 16.0 * S), Color(1, 1, 1, 0.5), false, 1.0)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var cell := Vector2i(int(e.position.x / S), int(e.position.y / S))
		if on_jump.is_valid():
			on_jump.call(cell)
		accept_event()
