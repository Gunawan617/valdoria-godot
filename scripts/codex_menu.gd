extends CanvasLayer
class_name CodexMenu

## Pause & Codex Menu ([P] / [Esc]):
## - Tab 1: Debt List (Sap Hunger + every draught drunk)
## - Tab 2: Book of Names (14 Villagers & Active Passive Perks)
## - Tab 3: Pendant & Controls
## - Tab 4: Castle Progress & Bosses

var player: HeroPlayer
var panel: PanelContainer
var content_box: VBoxContainer
var current_tab: int = 0

const PERK_LIST := [
	["Dorin", "Warm Bread: Save altars heal +10% extra HP"],
	["Senna", "Mending: -8% incoming damage taken"],
	["Tarun", "Tarun's Step: Backdash +0.08s i-frames"],
	["Hesti", "Hesti's Eye: +10% bonus damage vs staggered bosses"],
	["Galen", "Stubborn: Survive lethal hit at 1 HP once per room"],
	["Ruma", "Ruma's Salve: Antidote Leaves also clear Withdrawal"],
	["Pip", "Pip's Luck: +15% Gold from all pickups"],
	["Hobb", "Hobb's Hands: Riposte window +0.15s"],
	["Nara", "Nara's Veil: Root snare duration -35%"],
	["Salma", "Salma's Thread: Save altars restore +5 extra Charge (cap 45)"],
	["Bima", "Bima's Ledger: Shows [PARRY] / [DODGE] cues over foes"],
	["Orin", "Orin's Debt: Riposte pauses Morvane/Varro debt gain"],
	["Margit", "Margit's Tune: Cocoon rooms pulse +5% Charge"],
	["Teo", "Teo's Whistle: Press [X] once per room to stagger foes"]
]

func open(p_player: HeroPlayer) -> void:
	player = p_player
	layer = 16
	if player:
		player.controls_locked = true

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.01, 0.05, 0.65)
	add_child(dim)

	panel = PanelContainer.new()
	panel.position = Vector2(26, 14)
	panel.size = Vector2(428, 242)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.03, 0.10, 0.96)
	st.border_color = Color(0.80, 0.66, 0.30, 1.0)
	st.set_border_width_all(2)
	st.set_corner_radius_all(4)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", st)
	add_child(panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 5)
	panel.add_child(root_v)

	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 4)
	root_v.add_child(tab_bar)

	var tabs := ["Debt List", "14 Name Perks", "Controls & Pendant", "Progress"]
	for i in range(tabs.size()):
		var b := Button.new()
		b.text = tabs[i]
		b.add_theme_font_size_override("font_size", 8)
		var idx := i
		b.pressed.connect(func():
			current_tab = idx
			_rebuild()
		)
		tab_bar.add_child(b)

	var close_b := Button.new()
	close_b.text = "Close [Esc/P]"
	close_b.add_theme_font_size_override("font_size", 8)
	close_b.pressed.connect(close)
	tab_bar.add_child(close_b)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(scroll)

	content_box = VBoxContainer.new()
	content_box.add_theme_constant_override("separation", 3)
	scroll.add_child(content_box)

	_rebuild()

func _lbl(txt: String, sz: int = 8, col: Color = Color(0.92, 0.90, 0.96)) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(390, 0)
	return l

func _rebuild() -> void:
	for c in content_box.get_children():
		c.queue_free()
	match current_tab:
		0:
			content_box.add_child(_lbl("SAP HUNGER — Tier: %s (Red HP Penalty: -%d | Potions Drunk: %d)" % [
				StoryState.get_hunger_tier(), StoryState.red_hp, StoryState.potions_drunk
			], 9, Color(0.98, 0.65, 0.55)))
			if StoryState.withdrawal_rooms > 0:
				content_box.add_child(_lbl("Withdrawal active: %d room(s) remaining (-15% dmg, -10 max HP)" % StoryState.withdrawal_rooms, 8, Color(0.95, 0.85, 0.45)))
			if StoryState.debt_log.is_empty():
				content_box.add_child(_lbl("No red draughts drunk yet. Your hands are clean.", 8, Color(0.6, 0.95, 0.7)))
			else:
				for i in range(StoryState.debt_log.size()):
					var item: Dictionary = StoryState.debt_log[i]
					content_box.add_child(_lbl("%d. %s — drunk in %s" % [i + 1, item.get("label", "Draught"), item.get("room", "Castle")], 8))
		1:
			content_box.add_child(_lbl("BOOK OF NAMES — %d/14 Villagers Remembered" % StoryState.submitted_names.size(), 9, Color(0.96, 0.85, 0.5)))
			for entry in PERK_LIST:
				var unlocked := StoryState.has_perk(entry[0])
				var tag := "[ACTIVE]" if unlocked else "[LOCKED]"
				var col := Color(0.55, 1.0, 0.68) if unlocked else Color(0.55, 0.55, 0.62)
				content_box.add_child(_lbl("%s %s — %s" % [tag, entry[0], entry[1]], 8, col))
		2:
			content_box.add_child(_lbl("COMBAT & PENDANT CONTROLS", 9, Color(0.96, 0.85, 0.5)))
			var lines := [
				"[A/D] Move   |   [W / Space] Jump (Double Jump at Paladin Tier)",
				"[S + Space] Drop through one-way platforms   |   [S] Mid-air Plunge (when learned)",
				"[J / Z] 3-Hit Combo / Reflect Projectiles / Riposte right after Backdash",
				"[Tab] Switch Weapon: Sword (fast combo) <-> Ice Spear (long thrust + freeze)",
				"[K / Shift] Backdash (i-frames)   |   [H / Q] Red Potion   |   [G] Antidote Leaf",
				"[L / C] Pendant Sear (25% Charge): Root shockwave + breaks shields/feed nodes",
				"[V] Pendant Lantern (25% Charge): Reveals hidden walls & dormant Handmaidens",
				"[B] Pendant Ward (50% Charge): Shield absorbs next hit & blasts nearby foes",
				"[X] Teo's Whistle (Perk): Staggers enemies & bosses once per room",
				"[M] Full Castle Map   |   [E / F] Talk / Interact"
			]
			for ln in lines:
				content_box.add_child(_lbl(ln, 8))
		3:
			var world := get_tree().get_first_node_in_group("main_world")
			var vis_cnt: int = int(world.visited.size()) if world else 0
			var boss_cnt: int = int(world.bosses_defeated.size()) if world else 0
			content_box.add_child(_lbl("CASTLE PROGRESS", 9, Color(0.96, 0.85, 0.5)))
			content_box.add_child(_lbl("Rooms explored: %d / 31   |   Bosses defeated: %d / 7" % [vis_cnt, boss_cnt], 8))
			content_box.add_child(_lbl("Lore Notes found: %d / %d   |   Submitted to Elara: %d" % [
				StoryState.get_notes_count(), StoryState.lore_note_total, StoryState.get_submitted_count()
			], 8))
			content_box.add_child(_lbl("Materials: Iron %d | Relic %d | Wraith Bone %d | Behemoth Plate %d | Seed Shard %d" % [
				StoryState.get_material("bridge_iron"), StoryState.get_material("secret_relic"),
				StoryState.get_material("wraith_bone"), StoryState.get_material("behemoth_plate"),
				StoryState.get_material("seed_shard")
			], 8))
			var quit_b := Button.new()
			quit_b.text = "Return to Title Screen"
			quit_b.add_theme_font_size_override("font_size", 8)
			quit_b.pressed.connect(func():
				close()
				get_tree().change_scene_to_file("res://scenes/title_screen.tscn")
			)
			content_box.add_child(quit_b)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("codex_menu"):
		get_viewport().set_input_as_handled()
		close()

func close() -> void:
	if is_instance_valid(player):
		player.controls_locked = false
	queue_free()
