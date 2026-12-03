extends RefCounted
## Key rebinding for the run (stage 14). The run's input code keeps matching the default keys; a rebound key is
## translated back to its action's default first, and an action's default key does nothing once rebound.
## Bindings live in Meta.keymap {action: keycode} (saved with the settings).

const ACTIONS := [
	["channel", "Rune channel", KEY_C], ["cut", "Remove channel", KEY_X], ["network", "Network view", KEY_N],
	["creatures", "Creature roster", KEY_U], ["runes", "Rune bag", KEY_I], ["archive", "Memory Archive", KEY_M], ["log", "Combat log", KEY_L],
	["speed", "Game speed", KEY_TAB], ["pause", "Pause", KEY_SPACE], ["zero", "Call Ren", KEY_Z],
	["storm", "Bone Storm", KEY_Q], ["focus", "Command: focus", KEY_F], ["protect", "Command: protect", KEY_V],
	["seal", "Command: seal", KEY_T], ["regen", "Command: heal", KEY_H], ["genes", "Evolution of a line", KEY_G],
	["home", "Centre on the Core", KEY_HOME],
]


static func default_of(action: String) -> int:
	for a in ACTIONS:
		if a[0] == action:
			return int(a[2])
	return KEY_NONE


static func key_of(action: String) -> int:
	return int(Meta.keymap.get(action, default_of(action)))


## The key the run's code should see for a pressed key.
static func translate(k: int) -> int:
	for a in ACTIONS:
		if int(Meta.keymap.get(a[0], a[2])) == k:
			return int(a[2])
	for a in ACTIONS:   # a default key whose action now lives elsewhere does nothing
		if int(a[2]) == k and Meta.keymap.has(a[0]) and int(Meta.keymap[a[0]]) != k:
			return KEY_NONE
	return k


static func bind(action: String, k: int) -> void:
	for a in ACTIONS:   # one key, one action: the old owner of the key goes back to its default
		if a[0] != action and key_of(a[0]) == k:
			Meta.keymap.erase(a[0])
	if k == default_of(action):
		Meta.keymap.erase(action)
	else:
		Meta.keymap[action] = k
	Meta.save_game()


static func reset() -> void:
	Meta.keymap = {}
	Meta.save_game()


static func label(k: int) -> String:
	return OS.get_keycode_string(k) if k != KEY_NONE else "—"
