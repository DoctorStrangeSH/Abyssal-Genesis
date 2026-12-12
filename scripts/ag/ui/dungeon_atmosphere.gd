extends RefCounted
## World-space light and stone inlays. Draw behind routes, units and interaction markers.
## Textures are original neutral alpha masks, so the same inexpensive pass works with both
## the built-in pixel art and the optional pack.

const GLOW = preload("res://art/ag/atmosphere/glow.png")
const EDGE = preload("res://art/ag/atmosphere/room_edge.png")
const GRID = preload("res://scripts/ag/run/grid_state.gd")

const GOLD := Color("ffd39a")
const CORAL := Color("f59270")
const HALL_LIGHTS := {
	"vein": Color("7fdad2"),
	"shrine": Color("6ce4d5"),
	"crypt": Color("f4ad66"),
	"vault": Color("eccc7a"),
	"trap": Color("cf8976"),
}
const BIOME_LIGHTS := {
	"biome.roots": Color("93cb8f"),
	"biome.fungal": Color("bda0dd"),
	"biome.mines": Color("89bfc9"),
	"biome.labs": Color("9ba6db"),
	"biome.ash": Color("de8872"),
	"biome.crystal": Color("90bced"),
	"biome.nerve": Color("a993c9"),
	"biome.drill": Color("dfa480"),
	"biome.core": Color("d7a69e"),
}


static func paint(canvas: Node2D, grid: GRID, biome: String, world_bounds: Rect2, cell_size: float, time: float, zoom: float, quiet: bool) -> void:
	var diffuse: Color = BIOME_LIGHTS.get(biome, Color("68c5bb"))
	for ri in grid.rooms.size():
		var room: Rect2i = grid.rooms[ri]
		var world := Rect2(Vector2(room.position) * cell_size, Vector2(room.size) * cell_size)
		if not world_bounds.intersects(world):
			continue
		var core: bool = ri == int(grid.heart_room)
		var kind := str(grid.room_kind[ri]) if ri < grid.room_kind.size() else "plain"
		var inlaid_core := core and biome == "biome.catacombs"
		var lamp: Color = GOLD.lerp(diffuse, 0.54) if core else HALL_LIGHTS.get(kind, diffuse)
		if inlaid_core:
			lamp = Color("57d6c9")
		var light_breath := 0.91 + 0.09 * sin(time * 0.91 + ri * 2.41)
		if quiet:
			light_breath = 0.85
		var glow_box := world.grow(-2.0)
		canvas.draw_texture_rect(EDGE, world, false, Color(0.018, 0.013, 0.035, 0.36 if quiet else 0.54))
		canvas.draw_texture_rect(GLOW, glow_box, false, Color(lamp, (0.16 if inlaid_core else (0.31 if core else (0.25 if HALL_LIGHTS.has(kind) else 0.12))) * light_breath))
		if core and not inlaid_core:
			var halo := Rect2(world.get_center() - Vector2(34.0, 28.0), Vector2(68.0, 56.0))
			canvas.draw_texture_rect(GLOW, halo, false, Color(lamp, (0.12 if quiet else 0.18) * light_breath))
			_core_inlay(canvas, world, lamp, cell_size, time, quiet)
		if not quiet and zoom >= 0.7:
			_motes(canvas, grid, world, ri, lamp, time, 5 if core else 2, cell_size)
	for entry in grid.entrances:
		var center := (Vector2(entry) + Vector2(0.5, 0.5)) * cell_size
		if world_bounds.has_point(center):
			var box := Rect2(center - Vector2(1.25, 1.25) * cell_size, Vector2(2.5, 2.5) * cell_size)
			canvas.draw_texture_rect(GLOW, box, false, Color(CORAL, 0.16 if quiet else 0.24 + 0.025 * sin(time * 1.5)))


## Bake directional colour into the masonry behind the action, not into a round
## screen-space overlay. Sample a single light mask across the floor seams.
static func wall_lamp(canvas: Node2D, grid: GRID, lamp: Vector2i, wall: Rect2, tint: Color, strength: float, quiet: bool) -> void:
	var c := wall.size.x
	var lip := wall.position + Vector2(c * 0.5, c)
	var pool := Rect2(lip - Vector2(c * 1.5, c * 1.15), Vector2(c * 3.0, c * 3.1))
	var intensity := strength * (0.53 if quiet else 1.0)
	var mask_scale := GLOW.get_size() / pool.size
	# A weak reflection on the face immediately behind the sconce.
	var face := Rect2(wall.position + Vector2(0, c * 0.45), Vector2(c, c * 0.55)).intersection(pool)
	_lamp_sample(canvas, face, pool, mask_scale, Color(tint, intensity * 0.72))
	for dy in [1, 2]:
		for dx in [-1, 0, 1]:
			var offset := Vector2i(dx, dy)
			if not lamp_reaches(grid, lamp, offset):
				continue
			var patch := Rect2(wall.position + Vector2(offset) * c, wall.size).intersection(pool)
			_lamp_sample(canvas, patch, pool, mask_scale, Color(tint, intensity))


static func lamp_reaches(grid: GRID, lamp: Vector2i, offset: Vector2i) -> bool:
	if absi(offset.x) > 1 or offset.y < 1 or offset.y > 2:
		return false
	var mouth := lamp + Vector2i.DOWN
	var target := lamp + offset
	if not _light_floor(grid, mouth) or not _light_floor(grid, target):
		return false
	# No diagonal leak into a separate room or through a closed corner.
	return offset.y == 1 or offset.x == 0 \
		or _light_floor(grid, mouth + Vector2i(offset.x, 0)) \
		or _light_floor(grid, mouth + Vector2i.DOWN)


static func _light_floor(grid: GRID, cell: Vector2i) -> bool:
	return grid.is_floor(cell) and not grid.is_sealed(cell) and grid.bulkhead[grid.idx(cell)] == 0


static func _lamp_sample(canvas: Node2D, patch: Rect2, pool: Rect2, mask_scale: Vector2, tint: Color) -> void:
	if patch.has_area():
		var uv := Rect2((patch.position - pool.position) * mask_scale, patch.size * mask_scale)
		canvas.draw_texture_rect_region(GLOW, patch, uv, tint)


static func _core_inlay(canvas: Node2D, world: Rect2, color: Color, cell_size: float, time: float, quiet: bool) -> void:
	var center := world.get_center()
	var radius := minf(world.size.x, world.size.y) * 0.35
	if radius < 14.0:
		return
	# Carved into the floor, never drawn over the Core sprite nor its selected-unit outline.
	var line := Color(color, 0.11 if quiet else 0.19)
	for i in 4:
		var angle := PI / 4.0 + float(i) * PI / 2.0
		canvas.draw_arc(center, radius, angle - 0.37, angle + 0.37, 12, line, 1.0)
		canvas.draw_arc(center, radius - 4.0, angle - 0.19, angle + 0.19, 8, Color(color, line.a * 0.55), 1.0)
		var axis := Vector2.RIGHT.rotated(angle - PI / 4.0)
		var marker := (center + axis * radius).round()
		var alpha := 0.27 if quiet else 0.32 + 0.085 * sin(time * 2.1 - i * 1.57)
		canvas.draw_rect(Rect2(marker - Vector2.ONE, Vector2(2.0, 2.0)), Color(color, alpha))
		canvas.draw_line(marker + axis * 3.0, marker + axis * minf(cell_size * 0.36, radius * 0.15), line, 1.0)


static func _motes(canvas: Node2D, grid: GRID, world: Rect2, room_index: int, color: Color, time: float, count: int, cell_size: float) -> void:
	# Repeating motion is deterministic and has no gameplay or random-number side effects.
	for i in count:
		var seed := float(room_index * 61 + i * 19)
		var life := fposmod(time * (0.14 + fposmod(seed * 0.07, 0.075)) + seed * 0.33, 1.0)
		var frac_x := 0.15 + 0.7 * fposmod(seed * 0.533 + 0.21, 1.0)
		var frac_y := 0.25 + 0.5 * fposmod(seed * 0.31 + 0.19, 1.0)
		var p := world.position + world.size * Vector2(frac_x, frac_y)
		p += Vector2(3.0 * sin(life * PI + seed), (0.5 - life) * 17.0)
		var cell := Vector2i((p / cell_size).floor())
		if not grid.in_bounds(cell) or grid.tissue_at(cell) != GRID.T_FLESH:
			continue
		var alpha := 0.23 * sin(life * PI)
		canvas.draw_rect(Rect2(p.round(), Vector2.ONE), Color(color, alpha))
