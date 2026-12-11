extends RefCounted
## Pixel-raster relief of the real dungeon. Closed rock is ink, open rooms have
## courses of stone, and corridors cut right through the engraved edges.
const Grid = preload("res://scripts/ag/run/grid_state.gd")
const Mini = preload("res://scripts/ag/ui/minimap.gd")
const INK := Color("#0d101b")
const WALL := Color("#25263b")
const GROUT := Color("#242339")
const STONE := Color("#3d3951")
const SITE := Color("#3a5361")
const CORE := Color("#295767")
const BIOMES := {
	"biome.mines": Color("#775848"),
	"biome.ash": Color("#8c4c39"),
	"biome.labs": Color("#446e80"),
	"biome.catacombs": Color("#58526f"),
}


static func plate(g: Grid, bounds: Vector2i, biome: String, candidates: Dictionary) -> Image:
	var im := Image.create_empty(bounds.x, bounds.y, false, Image.FORMAT_RGBA8)
	var area := Mini.fit_map(Vector2i(g.w, g.h), Rect2(6, 6, bounds.x - 12, bounds.y - 12))
	var cell := area.size.x / g.w
	var theme: Color = BIOMES.get(biome, Color("#62526b"))
	for y in bounds.y:
		for x in bounds.x:
			var p := Vector2(x, y) + Vector2(0.5, 0.5)
			var local := (p - area.position) / cell
			var tile := Vector2i(local.floor())
			var noise := posmod(x * 13 + y * 7 + x * y * 3, 19)
			var col := INK.lightened(0.015 if noise == 1 else 0.0)
			if not g.is_floor(tile):
				if g.is_floor(Vector2i(((p - area.position - Vector2(1, 2)) / cell).floor())):
					col = WALL.darkened(0.35)
				im.set_pixel(x, y, col)
				continue
			var room: int = g.room[g.idx(tile)]
			var row := y / 4
			var course := (x + (row % 2) * 3) / 6
			var is_joint := y % 4 == 0 or (x + (row % 2) * 3) % 6 == 0
			var raised := STONE.lerp(theme, 0.33)
			if room == g.heart_room:
				raised = CORE
			elif candidates.has(room):
				raised = SITE.lerp(theme, 0.2)
			elif room < 0:
				raised = raised.darkened(0.29)
				is_joint = false
			raised = raised.lightened(float(posmod(course * 17 + row * 11, 5)) * 0.014)
			col = raised.lerp(GROUT, 0.24) if is_joint else raised
			if not g.is_floor(Vector2i((local - Vector2(0, 1.0 / cell)).floor())):
				col = raised.lightened(0.21)
			elif not g.is_floor(Vector2i((local + Vector2(0, 1.0 / cell)).floor())):
				col = raised.darkened(0.40)
			elif noise == 0:
				col = raised.lightened(0.06)
			im.set_pixel(x, y, col)
	var rim := Color("#655046")
	var top := Color("#bb946b")
	im.fill_rect(Rect2i(1, 1, bounds.x - 2, 1), rim)
	im.fill_rect(Rect2i(1, bounds.y - 2, bounds.x - 2, 1), rim)
	im.fill_rect(Rect2i(1, 2, 1, bounds.y - 4), rim)
	im.fill_rect(Rect2i(bounds.x - 2, 2, 1, bounds.y - 4), rim)
	for x in [2, bounds.x - 8]:
		for y in [2, bounds.y - 8]:
			im.fill_rect(Rect2i(x, y, 6, 1), top)
			im.fill_rect(Rect2i(x + (5 if x > 2 else 0), y, 1, 6), top)
	return im
