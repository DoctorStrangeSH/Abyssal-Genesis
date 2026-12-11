extends RefCounted
## Desktop window geometry only. All game screens share the 1280×720 logical canvas.
const BASE := Vector2i(1280, 720)
const WINDOW_PRESETS := [
	Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1366, 768),
	Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440),
]
const FRAME_ALLOWANCE := Vector2i(24, 48)


static func window_target(requested: Vector2i, work_size: Vector2i) -> Vector2i:
	var ideal := requested if requested in WINDOW_PRESETS else BASE
	var avail := work_size - FRAME_ALLOWANCE
	if avail.x <= 0 or avail.y <= 0:
		return ideal
	# Keep 16:9 on smaller monitors without exceeding the usable desktop.
	var ratio := minf(1.0, minf(float(avail.x) / ideal.x, float(avail.y) / ideal.y))
	return Vector2i(maxi(1, floori(ideal.x * ratio)), maxi(1, floori(ideal.y * ratio)))


static func centered_in(work: Rect2i, size: Vector2i) -> Vector2i:
	return work.position + Vector2i(Vector2(work.size - size) * 0.5)
