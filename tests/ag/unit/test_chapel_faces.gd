extends "res://tests/ag/unit_case.gd"

const Kit = preload("res://scripts/ag/ui/hud_kit.gd")


func test_atlas_poses() -> void:
	for group in [2, 3]:
		var atlas: Texture2D = Kit.CHIME_SHEETS[group]
		var pixels := atlas.get_image()
		eq(atlas.get_size(), Vector2(256, 256), "four rows and four poses")
		for id in Kit.CHIME_GROUPS[group]:
			var index := Kit.CHIME_ROWS.find(id)
			var frames := {}
			for frame in 4:
				var tile := Kit.chime_tile(index, frame) as AtlasTexture
				check(tile.atlas == atlas and tile.filter_clip, "atlas and bleed guard for " + id)
				var pose := pixels.get_region(Rect2i(tile.region))
				var bounds := pose.get_used_rect()
				check(bounds.has_area() and bounds.end.y >= 61 and bounds.end.y <= 63, "ground contact for " + id)
				frames[hash(pose.get_data())] = true
			eq(frames.size(), 4, "distinct combat poses for " + id)
			check(Kit.face(id) == Kit.chime_tile(index), "portrait matches standing sprite for " + id)
