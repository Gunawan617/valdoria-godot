extends Node

## StoryState (autoload) - cross-scene story progress:
## potions_drunk, choice flags, Book of Names (carried vs submitted notes),
## crafting materials, Antidote Leaves, learned skills, Pendant Seal, map hints.

signal potion_state_changed
signal notes_changed(collected_count: int, total_count: int)
signal inventory_changed

const LORE_JSON_PATH := "res://data/world_lore_dialogues.json"

var lore_data: Dictionary = {}
var potion_threshold: int = 10
var lore_note_total: int = 7
var potion_before_reveal: String = "Healing Potion"
var potion_after_template: String = "{name}'s Draught"
var potion_names_pool: Array = []
var lore_notes_by_id: Dictionary = {}

var potions_drunk: int = 0
var potion_revealed: bool = false
var current_potion_index: int = 0
var notes_collected: Dictionary = {}   # carried by Kael
var notes_submitted: Dictionary = {}   # written in Elara's Book of Names
var cheat_1945_used: bool = false
var triggered_events: Dictionary = {}
var flags: Dictionary = {}
var materials: Dictionary = {}         # bridge_iron, secret_relic, wraith_bone, behemoth_plate
var leaves: int = 0
var skills: Dictionary = {}            # long_backdash, riposte, plunge
var pendant_seal: bool = false
var hints_bought: int = 0
var marked_rooms: Dictionary = {}

func _ready() -> void:
	_load_lore_json()
	_ensure_input_actions()

func _ensure_input_actions() -> void:
	if not InputMap.has_action("leaf"):
		InputMap.add_action("leaf")
		var ev := InputEventKey.new()
		ev.keycode = KEY_G
		InputMap.action_add_event("leaf", ev)

func _load_lore_json() -> void:
	if not FileAccess.file_exists(LORE_JSON_PATH):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(LORE_JSON_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	lore_data = parsed
	var world: Dictionary = lore_data.get("world", {})
	potion_threshold = int(world.get("potion_threshold", 10))
	lore_note_total = int(world.get("lore_note_total", 7))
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
	potion_revealed = false
	current_potion_index = 0
	notes_collected.clear()
	notes_submitted.clear()
	cheat_1945_used = false
	triggered_events.clear()
	flags.clear()
	materials.clear()
	leaves = 0
	skills.clear()
	pendant_seal = false
	hints_bought = 0
	marked_rooms.clear()
	emit_signal("potion_state_changed")
	emit_signal("notes_changed", 0, lore_note_total)
	emit_signal("inventory_changed")

# ---------- rooms / potion naming ----------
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

func record_potion_drunk() -> String:
	var drunk_name := get_potion_display_name()
	potions_drunk += 1
	if potion_revealed and not potion_names_pool.is_empty():
		current_potion_index = (current_potion_index + 1) % potion_names_pool.size()
	emit_signal("potion_state_changed")
	return drunk_name

func reveal_potion_truth() -> void:
	if potion_revealed:
		return
	potion_revealed = true
	emit_signal("potion_state_changed")

# ---------- notes / Book of Names ----------
func get_lore_note(note_id: String) -> Dictionary:
	return lore_notes_by_id.get(note_id, {})

func collect_note(note_id: String) -> Dictionary:
	var note := get_lore_note(note_id)
	if note_id != "" and not notes_collected.has(note_id):
		notes_collected[note_id] = true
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
	var n := 0
	for id in notes_collected:
		if not notes_submitted.has(id):
			notes_submitted[id] = true
			n += 1
	emit_signal("notes_changed", notes_collected.size(), lore_note_total)
	return n

func get_submitted_count() -> int:
	return notes_submitted.size()

func has_note(note_id: String) -> bool:
	return notes_collected.has(note_id)

func can_choose_plant() -> bool:
	return potions_drunk < potion_threshold

func can_choose_panen() -> bool:
	return notes_submitted.size() >= lore_note_total and potions_drunk <= 3

# ---------- events / flags ----------
func mark_event(event_id: String) -> void:
	triggered_events[event_id] = true

func has_event(event_id: String) -> bool:
	return triggered_events.has(event_id)

func set_flag(f: String) -> void:
	flags[f] = true

func has_flag(f: String) -> bool:
	return flags.has(f)

# ---------- inventory ----------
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

# ---------- dialogue choices ----------
## Applies a choice dictionary: {set:[flags], hp:int, gold:int, purge_potions:bool}
func apply_choice(choice: Dictionary, player: Node) -> void:
	for f in choice.get("set", []):
		set_flag(String(f))
	if player == null:
		return
	if choice.has("hp"):
		var d := int(choice["hp"])
		if d < 0:
			player.hp = maxi(1, player.hp + d)
			player.emit_signal("hp_changed", player.hp, player.TIER_STATS[player.current_tier]["max_hp"])
		else:
			player.heal_hp(d)
	if choice.has("gold"):
		player.add_gold(int(choice["gold"]))
	if bool(choice.get("purge_potions", false)):
		player.potions = 0
		player.emit_signal("potions_changed", 0)
