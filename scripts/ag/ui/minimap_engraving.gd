extends RefCounted
## Bake the live grid into a pixel-art relief. One stone palette, two light
## directions, and true openings. No authored layout or independent map data.
const Grid = preload("res://scripts/ag/run/grid_state.gd")
const VOID := Color8(16, 21, 28)
const FLOOR := Color8(52, 61, 68)
const PASSAGE := Color8(45, 54, 61)
const WARMTH := {
	"core": Color8(84, 76, 60), "crypt": Color8(64, 63, 76),
	"shrine": Color8(64, 61, 77), "vault": Color8(73, 67, 56),
	"vein": Color8(49, 69, 69), "trap": Color8(76, 63, 55),
}


static func _sample(mask: PackedByteArray, s: Vector2i, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < s.x and y < s.y and mask[y * s.x + x] != 0


static func bake(g: Grid, s: Vector2i, detailed: bool) -> Image:
	var image := Image.create_empty(s.x, s.y, false, Image.FORMAT_RGB8)
	var mask := PackedByteArray()
	mask.resize(s.x * s.y)
	var skin := PackedInt32Array()
	skin.resize(mask.size())
	var palette: Array[Color] = [PASSAGE, FLOOR]
	var chambers: Array[Rect2i] = []
	for i in g.room_kind.size():
		palette.append(WARMTH.get(str(g.room_kind[i]), FLOOR))
		var room: Rect2i = g.rooms[i] if i < g.rooms.size() else Rect2i()
		var begin := Vector2i((Vector2(room.position) * Vector2(s) / Vector2(g.w, g.h)).round())
		var end := Vector2i((Vector2(room.end) * Vector2(s) / Vector2(g.w, g.h)).round())
		chambers.append(Rect2i(begin, end - begin))
	for y in s.y:
		var cy := floori((y + 0.5) * g.h / s.y)
		for x in s.x:
			var cx := floori((x + 0.5) * g.w / s.x)
			var tile := cy * g.w + cx
			if g.floor[tile] == Grid.FLOOR:
				var idx := y * s.x + x
				mask[idx] = 1
				var room: int = g.room[tile]
				skin[idx] = room + 2 if room >= 0 and room < g.room_kind.size() else 0
	var rim := 3 if detailed else 2
	for y in s.y:
		var course := y / 7
		for x in s.x:
			var idx := y * s.x + x
			var grain := (x * 13 ^ y * 31 ^ (x * y * 7)) & 15
			var color := VOID
			if mask[idx] != 0:
				var stone := palette[skin[idx]]
				var north := not _sample(mask, s, x, y - 1)
				var west := not _sample(mask, s, x - 1, y)
				var south := not _sample(mask, s, x, y + 1)
				var east := not _sample(mask, s, x + 1, y)
				# A single beveled edge runs around the real walkable silhouette.
				if north or west:
					color = stone.lightened(0.31 if north else 0.19)
				elif south or east:
					color = stone.darkened(0.38)
				elif detailed and not _sample(mask, s, x, y - 2):
					color = stone.lightened(0.09)
				else:
					color = stone.lightened(0.025 if grain < 3 else 0.0)
					if detailed and skin[idx] > 0:
						var joint := (x + 7 * (course % 2)) % 14
						if y % 7 == 0 or (joint == 0 and y % 7 != 1):
							color = stone.darkened(0.13)
						elif y % 7 == 1 and joint > 2:
							color = stone.lightened(0.036)
					if detailed and skin[idx] >= 2:
						var i := skin[idx] - 2
						color = _inlay(color, stone, chambers[i], Vector2i(x, y), str(g.room_kind[i]))
			else:
				var under := _sample(mask, s, x, y - 1) or _sample(mask, s, x - 1, y - 1)
				var near := _sample(mask, s, x, y - rim) or _sample(mask, s, x, y + rim) \
					or _sample(mask, s, x - rim, y) or _sample(mask, s, x + rim, y)
				if under:
					color = Color8(8, 11, 16)
				elif near:
					color = Color8(32, 38, 46) if detailed and (x + y * 2) % 6 == 0 else Color8(23, 28, 36)
				elif grain == 0:
					color = VOID.lightened(0.018)
			image.set_pixel(x, y, color)
	return image


## Incised borders and room-specific floor plans. These are kept deliberately
## below the contrast of the real wall, routes and the tactical markers.
static func _inlay(base: Color, stone: Color, room: Rect2i, at: Vector2i, kind: String) -> Color:
	if mini(room.size.x, room.size.y) < 19:
		return base
	var q := at - room.position
	var border := Vector2i(mini(q.x, room.size.x - 1 - q.x), mini(q.y, room.size.y - 1 - q.y))
	if border.x < 2 or border.y < 2:
		return base
	var diagonal := border.x + border.y
	if diagonal < 8:
		return base.darkened(0.20)
	if diagonal == 8 or mini(border.x, border.y) == 3:
		return stone.lightened(0.085) if kind != "plain" else stone.darkened(0.14)
	if kind == "plain":
		return base
	var d := (at - room.get_center()).abs()
	var edge := mini(border.x, border.y)
	var half := mini(room.size.x, room.size.y) / 2
	match kind:
		"core":
			var radius := half - 8
			if radius >= 5 and (maxi(d.x, d.y) == radius and mini(d.x, d.y) < radius - 3 				or d.x + d.y == radius * 2 - 4 and maxi(d.x, d.y) <= radius):
				return stone.lightened(0.21)
			if radius >= 5 and maxi(d.x, d.y) <= radius:
				return base.lightened(0.04)
		"crypt":
			if edge == 7 and maxi(border.x, border.y) % 9 < 6:
				return stone.darkened(0.29)
		"shrine":
			if d.x + d.y == half - 6 and edge >= 5:
				return stone.lightened(0.15)
		"vault":
			if edge == 6 and diagonal >= 15:
				return stone.lightened(0.11)
		"vein":
			if edge >= 6 and (q.x + (q.y + 2) / 3) % 13 == 0 and q.y % 11 < 8:
				return stone.lightened(0.13)
		"trap":
			if edge >= 6 and d.y >= 6 and q.x % 5 == 0:
				return base.darkened(0.14)
	return base
