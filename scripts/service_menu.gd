extends CanvasLayer
class_name ServiceMenu

## In-game shop / service window for Vex, Elara, Bram and Aldric.
## Built in code so it matches the project's gothic palette without extra scenes.

var player: HeroPlayer
var npc: Node
var dlg: Node
var role: int = 0
var panel: PanelContainer
var vbox: VBoxContainer
var title_lbl: Label
var info_lbl: Label
var msg_lbl: Label

const COST_POTION := 25
const COST_HINT := 40
const COST_LEAF_BUNDLE := 75
const COST_HEAL := 15
const COST_SKILL := {"long_backdash": 80, "riposte": 120, "plunge": 150}

func open(p_player: HeroPlayer, p_npc: Node, p_dlg: Node, p_role: int) -> void:
	player = p_player
	npc = p_npc
	dlg = p_dlg
	role = p_role
	layer = 12
	panel = PanelContainer.new()
	panel.position = Vector2(60, 18)
	panel.size = Vector2(360, 200)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.03, 0.11, 0.96)
	st.border_color = Color(0.78, 0.64, 0.3, 1)
	st.set_border_width_all(2)
	st.set_corner_radius_all(3)
	st.content_margin_left = 8
	st.content_margin_right = 8
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", st)
	add_child(panel)
	vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	panel.add_child(vbox)
	player.controls_locked = true
	_rebuild()

func _label(t: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(340, 0)
	return l

func _btn(text: String, cb: Callable, disabled: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = disabled
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 9)
	b.pressed.connect(cb)
	vbox.add_child(b)
	return b

func _rebuild() -> void:
	for c in vbox.get_children():
		c.queue_free()
	var titles := {0: "BRAM - Forge", 1: "ELARA - Healer & Book of Names", 2: "VEX - Peddler", 3: "SIR ALDRIC - Training"}
	vbox.add_child(_label(titles.get(role, "Services"), 11, Color(0.96, 0.85, 0.5)))
	var mats := "Iron %d  Relic %d  Bone %d  Plate %d" % [
		StoryState.get_material("bridge_iron"), StoryState.get_material("secret_relic"),
		StoryState.get_material("wraith_bone"), StoryState.get_material("behemoth_plate")]
	vbox.add_child(_label("Gold: %dg   Leaves: %d   %s" % [player.gold, StoryState.leaves, mats], 8, Color(0.8, 0.8, 0.9)))
	match role:
		0: _build_bram()
		1: _build_elara()
		2: _build_vex()
		3: _build_aldric()
	msg_lbl = _label(msg_lbl.text if msg_lbl else "", 8, Color(0.6, 0.95, 0.65))
	vbox.add_child(msg_lbl)
	var first: Button = null
	for c in vbox.get_children():
		if c is Button and not c.disabled:
			first = c
			break
	_btn("Close  [Esc]", close)
	if first:
		first.call_deferred("grab_focus")

func _say(t: String) -> void:
	msg_lbl.text = t

func _spend(cost: int) -> bool:
	if player.gold < cost:
		_say("Not enough gold (%dg needed)." % cost)
		return false
	player.gold -= cost
	player.emit_signal("gold_changed", player.gold)
	return true

func _refresh(msg: String) -> void:
	_rebuild()
	_say(msg)

# ---------------- VEX ----------------
func _build_vex() -> void:
	var after_vespera := StoryState.has_event("boss_vespera_defeated")
	if not after_vespera:
		_btn("Buy %s - %dg  (adds to potions drunk when used!)" % [StoryState.get_potion_display_name(), COST_POTION], func():
			if _spend(COST_POTION):
				player.add_potion(1)
				_refresh("Vex: 'Pleasure doing business.'"))
	else:
		_btn("Antidote Leaf x3 - %dg" % COST_LEAF_BUNDLE, func():
			if _spend(COST_LEAF_BUNDLE):
				StoryState.add_leaf(3)
				_refresh("Vex: 'Honest leaves. Elara's.'"))
	var hints: Array = StoryState.lore_data.get("vex_hints", [])
	var idx := StoryState.hints_bought
	if idx < hints.size():
		_btn("Mark a secret on your map - %dg" % COST_HINT, func():
			if _spend(COST_HINT):
				var h: Dictionary = hints[idx]
				StoryState.mark_room(String(h.get("room", "")))
				StoryState.hints_bought += 1
				_refresh("Marked: " + String(h.get("text", ""))))
	else:
		_btn("(No more secrets to sell)", func(): pass, true)

# ---------------- ELARA ----------------
func _build_elara() -> void:
	_btn("Full heal - %dg" % COST_HEAL, func():
		if _spend(COST_HEAL):
			player.apply_tier(player.current_tier, true)
			player.slow_timer = 0.0
			_refresh("Elara tends your wounds."))
	_btn("Cleanse root snare / slow - free", func():
		player.slow_timer = 0.0
		_refresh("The roots' grip loosens."))
	var pending := StoryState.get_pending_notes()
	_btn("Write %d note(s) in the Book of Names  (%d/%d written)" % [pending, StoryState.get_submitted_count(), StoryState.lore_note_total], _submit_notes, pending <= 0)

func _submit_notes() -> void:
	StoryState.submit_notes()
	var c := StoryState.get_submitted_count()
	var id := "elara_book_1" if c <= 2 else ("elara_book_2" if c <= 4 else ("elara_book_3" if c <= 6 else "elara_book_4"))
	close()
	if dlg and dlg.has_method("start_dialogue"):
		player.controls_locked = true
		dlg.start_dialogue(id)

# ---------------- BRAM ----------------
func _build_bram() -> void:
	var t := int(player.current_tier)
	if t == 0:
		_btn("Forge Steel Sword + Leather: 45g, 3 Bridge Iron", func():
			if StoryState.get_material("bridge_iron") < 3:
				_say("Need 3 Bridge Iron (guards on the wall bridge)."); return
			if _spend(45):
				StoryState.spend_material("bridge_iron", 3)
				player.apply_tier(HeroPlayer.GearTier.ADVENTURER, true)
				_refresh("Bram: 'Steel. Good.'"))
	elif t == 1:
		_btn("Forge Paladin Set: 120g, 1 Secret Relic, 2 Wraith Bone", func():
			if StoryState.get_material("secret_relic") < 1 or StoryState.get_material("wraith_bone") < 2:
				_say("Need 1 Secret Relic (hidden armory) and 2 Wraith Bone (bosses)."); return
			if _spend(120):
				StoryState.spend_material("secret_relic", 1)
				StoryState.spend_material("wraith_bone", 2)
				player.apply_tier(HeroPlayer.GearTier.GOTHIC_PALADIN, true)
				_refresh("Bram: 'It burns. Not from rage.'"))
	else:
		_btn("Armour is at its best.", func(): pass, true)
	if t == 2 and not StoryState.pendant_seal:
		_btn("Forge Pendant Seal: 150g, 1 Wraith Bone, 1 Behemoth Plate", func():
			if StoryState.get_material("wraith_bone") < 1 or StoryState.get_material("behemoth_plate") < 1:
				_say("Need 1 Wraith Bone and 1 Behemoth Plate."); return
			if _spend(150):
				StoryState.spend_material("wraith_bone", 1)
				StoryState.spend_material("behemoth_plate", 1)
				StoryState.pendant_seal = true
				_refresh("Seal forged. In Malgoth's second form the pendant will pulse: heal + brief invulnerability."))
	elif StoryState.pendant_seal:
		_btn("Pendant Seal forged.", func(): pass, true)

# ---------------- ALDRIC ----------------
func _skill_btn(id: String, label: String, req_event: String, req_text: String) -> void:
	if StoryState.has_skill(id):
		_btn(label + " - learned", func(): pass, true)
		return
	var locked := req_event != "" and not StoryState.has_event(req_event)
	var txt := "%s - %dg" % [label, COST_SKILL[id]]
	if locked:
		txt += "  (%s)" % req_text
	_btn(txt, func():
		if _spend(COST_SKILL[id]):
			StoryState.learn_skill(id)
			_refresh("Aldric: 'Again. Until it's reflex.'"), locked)

func _build_aldric() -> void:
	_skill_btn("long_backdash", "Long Backdash (longer i-frames)", "", "")
	_skill_btn("riposte", "Riposte (strike right after a backdash = 2x damage)", "boss_warden_defeated", "after the Warden")
	_skill_btn("plunge", "Plunge Strike (airborne + Down)", "boss_vespera_defeated", "after Vespera")
	_btn("Ask about the next boss", func():
		close()
		var order := ["warden", "vespera", "morvane", "malgoth"]
		var id := "aldric_hint_done"
		for b in order:
			if not StoryState.has_event("boss_" + b + "_defeated"):
				id = "aldric_hint_" + b
				break
		if dlg and dlg.has_method("start_dialogue"):
			player.controls_locked = true
			dlg.start_dialogue(id))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		close()

func close() -> void:
	if is_instance_valid(player) and not (dlg and dlg.is_active):
		player.controls_locked = false
	queue_free()
