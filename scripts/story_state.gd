extends Node

## StoryState (autoload) v3 - Cross-scene story, mechanics, perks & disk save state:
## - Sap Hunger (potions_drunk + red_hp + withdrawal_rooms + debt_log)
## - Pendant Charge (0..125 with Seal) + Sear, Lantern, Ward
## - Book of Names (7 name notes = 14 names + 14 active passive perks)
## - Disk Save/Load (user://valdoria_save.json)

signal potion_state_changed
signal notes_changed(collected_count: int, total_count: int)
signal inventory_changed
signal hunger_changed(red_hp: int, tier_name: String)
signal pendant_changed(charge: int, max_charge: int)

const LORE_JSON_PATH := "res://data/world_lore_dialogues.json"
const SAVE_PATH := "user://valdoria_save.json"

var lore_data: Dictionary = {}
var potion_threshold: int = 10
var lore_note_total: int = 10
var name_note_total: int = 7
var potion_before_reveal: String = "Healing Potion"
var potion_after_template: String = "{name}'s Draught"
var potion_names_pool: Array = []
var lore_notes_by_id: Dictionary = {}

# Run state
var potions_drunk: int = 0
var red_hp: int = 0
var withdrawal_rooms: int = 0
var pendant_charge: int = 40
var pendant_max_charge: int = 100
var potion_revealed: bool = false
var current_potion_index: int = 0
var notes_collected: Dictionary = {}
var notes_submitted: Dictionary = {}
var submitted_names: Dictionary = {}
var debt_log: Array = []
var cheat_1945_used: bool = false
var triggered_events: Dictionary = {}
var flags: Dictionary = {}
var siege_loss: String = "" # "", "aldric", "bram", "both"
var materials: Dictionary = {}
var leaves: int = 0
var skills: Dictionary = {}
var pendant_seal: bool = false
var hints_bought: int = 0
var marked_rooms: Dictionary = {}
var current_room_title: String = "Outer Gate Camp"
var galen_used_this_room: bool = false
var teo_whistle_used_room: bool = false
var ward_active: bool = false

var pending_load_world: Dictionary = {}

func _ready() -> void:
	_load_lore_json()
	_ensure_input_actions()

func _add_key_action(action_name: String, keycodes: Array) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
		for kc in keycodes:
			var ev := InputEventKey.new()
			ev.keycode = kc
			InputMap.action_add_event(action_name, ev)

func _ensure_input_actions() -> void:
	_add_key_action("leaf", [KEY_G])
	_add_key_action("pendant_sear", [KEY_L, KEY_C])
	_add_key_action("pendant_lantern", [KEY_V])
	_add_key_action("pendant_ward", [KEY_B])
	_add_key_action("teo_whistle", [KEY_X])
	_add_key_action("switch_weapon", [KEY_TAB])
	_add_key_action("codex_menu", [KEY_P, KEY_ESCAPE])

func _load_lore_json() -> void:
	if not FileAccess.file_exists(LORE_JSON_PATH):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(LORE_JSON_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	lore_data = parsed
	var world: Dictionary = lore_data.get("world", {})
	potion_threshold = int(world.get("potion_threshold", 10))
	lore_note_total = int(world.get("lore_note_total", 10))
	name_note_total = int(world.get("name_note_total", 7))
	var p_naming: Dictionary = world.get("potion_naming", {})
	potion_before_reveal = String(p_naming.get("before_reveal", "Healing Potion"))
	potion_after_template = String(p_naming.get("after_reveal_template", "{name}'s Draught"))
	potion_names_pool = p_naming.get("names_pool", [])
	lore_notes_by_id.clear()
	for n in lore_data.get("lore_notes", []):
		if typeof(n) == TYPE_DICTIONARY and n.has("id"):
			lore_notes_by_id[String(n["id"])] = n

func reset_run() -> void:
	potions_drunk = 0
	red_hp = 0
	withdrawal_rooms = 0
	pendant_charge = 40
	pendant_max_charge = 100
	potion_revealed = false
	current_potion_index = 0
	notes_collected.clear()
	notes_submitted.clear()
	submitted_names.clear()
	debt_log.clear()
	cheat_1945_used = false
	triggered_events.clear()
	flags.clear()
	siege_loss = ""
	materials.clear()
	leaves = 0
	skills.clear()
	pendant_seal = false
	hints_bought = 0
	marked_rooms.clear()
	galen_used_this_room = false
	teo_whistle_used_room = false
	ward_active = false
	pending_load_world.clear()
	emit_signal("potion_state_changed")
	emit_signal("notes_changed", 0, lore_note_total)
	emit_signal("inventory_changed")
	emit_signal("hunger_changed", 0, "Clean")
	emit_signal("pendant_changed", pendant_charge, pendant_max_charge)

# ---------- Sap Hunger (red_hp) ----------
func get_hunger_tier() -> String:
	if red_hp >= 30: return "Hollow"
	if red_hp >= 18: return "Gorged"
	if red_hp >= 9: return "Tasted"
	return "Clean"

func get_damage_multiplier() -> float:
	if withdrawal_rooms > 0:
		return 0.85
	if red_hp >= 30: return 1.22
	if red_hp >= 18: return 1.15
	if red_hp >= 9: return 1.08
	return 1.0

func get_effective_max_hp(base_max_hp: int) -> int:
	var penalty := red_hp + (10 if withdrawal_rooms > 0 else 0)
	return maxi(30, base_max_hp - penalty)

func add_red_hp(amount: int) -> void:
	red_hp = clampi(red_hp + amount, 0, 45)
	emit_signal("hunger_changed", red_hp, get_hunger_tier())

func on_room_entered() -> void:
	galen_used_this_room = false
	teo_whistle_used_room = false
	if withdrawal_rooms > 0:
		withdrawal_rooms -= 1
		if withdrawal_rooms <= 0:
			red_hp = 0
			emit_signal("hunger_changed", red_hp, get_hunger_tier())

# ---------- Pendant Charge (0..100/125) ----------
func add_pendant_charge(delta: int, cap: int = -1) -> void:
	var max_c := pendant_max_charge + (25 if pendant_seal else 0)
	var limit := max_c if cap < 0 else mini(cap, max_c)
	if delta > 0 and pendant_charge >= limit:
		return
	pendant_charge = clampi(pendant_charge + delta, 0, max_c)
	emit_signal("pendant_changed", pendant_charge, max_c)

func spend_pendant_charge(cost: int) -> bool:
	if pendant_charge < cost:
		return false
	pendant_charge -= cost
	var max_c := pendant_max_charge + (25 if pendant_seal else 0)
	emit_signal("pendant_changed", pendant_charge, max_c)
	return true

# ---------- Rooms / Potion naming / Debt List ----------
func get_room_title(room_id: String, fallback: String = "") -> String:
	var titles: Dictionary = lore_data.get("world", {}).get("room_titles", {})
	if titles.has(room_id):
		return String(titles[room_id])
	return fallback if fallback != "" else room_id

func get_potion_display_name() -> String:
	if not potion_revealed or potion_names_pool.is_empty():
		return potion_before_reveal
	var villager_name := String(potion_names_pool[current_potion_index % potion_names_pool.size()])
	return potion_after_template.replace("{name}", villager_name)

func record_potion_drunk(room_label: String = "") -> String:
	var drunk_name := get_potion_display_name()
	var donor := "Unknown"
	if not potion_names_pool.is_empty():
		donor = String(potion_names_pool[potions_drunk % potion_names_pool.size()])
	debt_log.append({
		"label": drunk_name if potion_revealed else (donor + "'s Draught (masked)"),
		"donor": donor,
		"room": room_label if room_label != "" else current_room_title
	})
	potions_drunk += 1
	add_red_hp(3)
	add_pendant_charge(-20)
	if potion_revealed and not potion_names_pool.is_empty():
		current_potion_index = (current_potion_index + 1) % potion_names_pool.size()
	emit_signal("potion_state_changed")
	return drunk_name

func reveal_potion_truth() -> void:
	if potion_revealed:
		return
	potion_revealed = true
	emit_signal("potion_state_changed")

# ---------- Notes / Book of Names & 14 Name Perks ----------
func get_lore_note(note_id: String) -> Dictionary:
	return lore_notes_by_id.get(note_id, {})

func collect_note(note_id: String) -> Dictionary:
	var note := get_lore_note(note_id)
	if note_id != "" and not notes_collected.has(note_id):
		notes_collected[note_id] = true
		var names: Array = note.get("names", [])
		if not names.is_empty():
			add_pendant_charge(10)
		emit_signal("notes_changed", notes_collected.size(), lore_note_total)
	return note

func get_notes_count() -> int:
	return notes_collected.size()

func get_pending_notes() -> int:
	var n := 0
	for id in notes_collected:
		if not notes_submitted.has(id):
			n += 1
	return n

func submit_notes() -> int:
	if has_flag("elara_refused"):
		return 0
	var n := 0
	var names_added := 0
	for id in notes_collected:
		if not notes_submitted.has(id):
			notes_submitted[id] = true
			n += 1
			var note := get_lore_note(id)
			var n_arr: Array = note.get("names", [])
			for nm in n_arr:
				submitted_names[String(nm)] = true
			names_added += n_arr.size()
	if names_added > 0:
		add_red_hp(-2 * names_added)
		add_pendant_charge(5 * names_added)
	emit_signal("notes_changed", notes_collected.size(), lore_note_total)
	return n

func has_perk(villager_name: String) -> bool:
	return submitted_names.has(villager_name)

func get_submitted_name_notes_count() -> int:
	var n := 0
	for id in notes_submitted:
		var note := get_lore_note(id)
		if not note.get("names", []).is_empty():
			n += 1
	return n

func get_submitted_count() -> int:
	return notes_submitted.size()

func has_note(note_id: String) -> bool:
	return notes_collected.has(note_id)

func can_choose_plant() -> bool:
	return potions_drunk < potion_threshold and (not has_flag("aldric_exposed") or has_flag("aldric_confronted"))

func get_plant_lock_cutscene() -> String:
	if potions_drunk >= potion_threshold:
		return "ending_plant_locked"
	if has_flag("aldric_exposed") and not has_flag("aldric_confronted"):
		return "ending_plant_doubt"
	return "ending_plant_locked"

func can_choose_panen() -> bool:
	var elara_ok := has_flag("elara_forgiven") or not has_flag("elara_refused")
	return get_submitted_name_notes_count() >= name_note_total and potions_drunk <= 3 and elara_ok

# ---------- Events / Flags / present_if ----------
func mark_event(event_id: String) -> void:
	triggered_events[event_id] = true

func has_event(event_id: String) -> bool:
	return triggered_events.has(event_id)

func set_flag(f: String) -> void:
	flags[f] = true

func has_flag(f: String) -> bool:
	return flags.has(f) or triggered_events.has(f)

func eval_condition(expr: String) -> bool:
	var e := expr.strip_edges()
	if e == "":
		return true
	if " or " in e:
		for part in e.split(" or "):
			if eval_condition(part):
				return true
		return false
	if " and " in e:
		for part in e.split(" and "):
			if not eval_condition(part):
				return false
		return true
	if e.begins_with("not "):
		return not eval_condition(e.substr(4))
	if " != " in e:
		var kv := e.split(" != ")
		return _eval_var(kv[0].strip_edges()) != kv[1].strip_edges().trim_prefix("'").trim_suffix("'")
	if " == " in e:
		var kv := e.split(" == ")
		return _eval_var(kv[0].strip_edges()) == kv[1].strip_edges().trim_prefix("'").trim_suffix("'")
	return has_flag(e)

func _eval_var(v: String) -> String:
	if v == "siege_loss":
		return siege_loss
	return "true" if has_flag(v) else "false"

# ---------- Inventory ----------
func add_material(id: String, n: int = 1) -> void:
	materials[id] = int(materials.get(id, 0)) + n
	emit_signal("inventory_changed")

func get_material(id: String) -> int:
	return int(materials.get(id, 0))

func spend_material(id: String, n: int) -> void:
	materials[id] = maxi(0, get_material(id) - n)
	emit_signal("inventory_changed")

func add_leaf(n: int = 1) -> void:
	leaves += n
	emit_signal("inventory_changed")

func use_leaf() -> bool:
	if leaves <= 0:
		return false
	leaves -= 1
	emit_signal("inventory_changed")
	return true

func learn_skill(id: String) -> void:
	skills[id] = true
	emit_signal("inventory_changed")

func has_skill(id: String) -> bool:
	return skills.has(id)

func mark_room(room_id: String) -> void:
	marked_rooms[room_id] = true

# ---------- Dialogue choices ----------
func apply_choice(choice: Dictionary, player: Node) -> void:
	for f in choice.get("set", []):
		var fl := String(f)
		set_flag(fl)
		if fl == "rescued_neighbor":
			add_pendant_charge(15)
		elif fl == "left_neighbor":
			add_pendant_charge(-10)
		elif fl == "potions_purged":
			withdrawal_rooms = 3
			add_pendant_charge(25)
	if choice.has("siege_loss"):
		siege_loss = String(choice["siege_loss"])
		set_flag("siege_resolved")
	if player == null:
		return
	if choice.has("hp"):
		var d := int(choice["hp"])
		if d < 0:
			player.hp = maxi(1, player.hp + d)
			player.emit_signal("hp_changed", player.hp, get_effective_max_hp(player.TIER_STATS[player.current_tier]["max_hp"]))
		else:
			player.heal_hp(d)
	if choice.has("gold"):
		player.add_gold(int(choice["gold"]))
	if bool(choice.get("purge_potions", false)):
		player.potions = 0
		player.emit_signal("potions_changed", 0)

# ---------- Disk Save & Load (user://valdoria_save.json) ----------
func has_disk_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func save_to_disk(world_data: Dictionary = {}) -> bool:
	var payload := {
		"version": 3,
		"story": {
			"potions_drunk": potions_drunk,
			"red_hp": red_hp,
			"withdrawal_rooms": withdrawal_rooms,
			"pendant_charge": pendant_charge,
			"pendant_max_charge": pendant_max_charge,
			"potion_revealed": potion_revealed,
			"current_potion_index": current_potion_index,
			"notes_collected": notes_collected,
			"notes_submitted": notes_submitted,
			"submitted_names": submitted_names,
			"debt_log": debt_log,
			"cheat_1945_used": cheat_1945_used,
			"triggered_events": triggered_events,
			"flags": flags,
			"siege_loss": siege_loss,
			"materials": materials,
			"leaves": leaves,
			"skills": skills,
			"pendant_seal": pendant_seal,
			"hints_bought": hints_bought,
			"marked_rooms": marked_rooms
		},
		"world": world_data
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	return true

func load_from_disk() -> bool:
	if not has_disk_save():
		return false
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	reset_run()
	var s: Dictionary = parsed.get("story", {})
	potions_drunk = int(s.get("potions_drunk", 0))
	red_hp = int(s.get("red_hp", 0))
	withdrawal_rooms = int(s.get("withdrawal_rooms", 0))
	pendant_charge = int(s.get("pendant_charge", 40))
	pendant_max_charge = int(s.get("pendant_max_charge", 100))
	potion_revealed = bool(s.get("potion_revealed", false))
	current_potion_index = int(s.get("current_potion_index", 0))
	notes_collected = s.get("notes_collected", {}).duplicate()
	notes_submitted = s.get("notes_submitted", {}).duplicate()
	submitted_names = s.get("submitted_names", {}).duplicate()
	debt_log = s.get("debt_log", []).duplicate(true)
	cheat_1945_used = bool(s.get("cheat_1945_used", false))
	triggered_events = s.get("triggered_events", {}).duplicate()
	flags = s.get("flags", {}).duplicate()
	siege_loss = String(s.get("siege_loss", ""))
	materials = s.get("materials", {}).duplicate()
	leaves = int(s.get("leaves", 0))
	skills = s.get("skills", {}).duplicate()
	pendant_seal = bool(s.get("pendant_seal", false))
	hints_bought = int(s.get("hints_bought", 0))
	marked_rooms = s.get("marked_rooms", {}).duplicate()
	pending_load_world = parsed.get("world", {}).duplicate(true)
	emit_signal("potion_state_changed")
	emit_signal("notes_changed", notes_collected.size(), lore_note_total)
	emit_signal("inventory_changed")
	emit_signal("hunger_changed", red_hp, get_hunger_tier())
	var max_c := pendant_max_charge + (25 if pendant_seal else 0)
	emit_signal("pendant_changed", pendant_charge, max_c)
	return true
