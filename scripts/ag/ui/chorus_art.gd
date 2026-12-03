extends RefCounted

const Art = preload("res://scripts/ag/ui/obsidian_art.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const NerveArt = preload("res://scripts/ag/ui/nerve_art.gd")
const DRAIN := Color("f3a5cf")


static func snapshot(sp) -> Dictionary:
	var out := {}
	if str(sp.state.phase) != "wave":
		return out
	var def: Dictionary = Defs.BOSSES[Art.CHORUS]
	for uid in sp.bosses.bosses():
		var u: Dictionary = sp.state.units[uid]
		if str(u["def"]) != Art.CHORUS:
			continue
		var phase: Dictionary = def["phases"][int(u["phase"]) - 1]
		var left := maxf(0.0, float(u.get("seize_t", 0.0)))
		var targets: Array = sp.bosses.chorus_targets(u, def["mass_seize"]) if left > 0.0 and phase["abilities"].has("mass_seize") else []
		var sources: Array = []
		if phase["abilities"].has("hunger_for_names") and float(u["hp"]) < float(u["max_hp"]):
			for target in sp.state.organs:
				if sp.chorus.is_seized(int(target)):
					sources.append(int(target))
			sources.sort()
		out[uid] = {"left": left, "targets": targets, "drain": sources,
			"progress": clampf(1.0 - left / float(phase["telegraph"]), 0.0, 1.0)}
	return out


static func link(canvas: CanvasItem, at: Vector2, dest: Vector2, col: Color, pulse: float) -> void:
	canvas.draw_line(at, dest, Color(NerveArt.INK, 0.76 * col.a), 3.0)
	for i in 7:
		var start := float(i) / 7.0
		canvas.draw_line(at.lerp(dest, start), at.lerp(dest, start + 0.082), Color(col, 0.81 * col.a), 1.2)
	var bead := at.lerp(dest, pulse).round()
	canvas.draw_rect(Rect2(bead - Vector2.ONE, Vector2(2, 2)), col)
