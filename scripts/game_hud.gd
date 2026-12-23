extends CanvasLayer
class_name GameHUD

## HUD Gothic Castlevania:
## Potret Kael Dinamis (ikut berubah sesuai Tier!), HP Bar, Gold, Potion, Zona, Boss HP Bar & Game Over

@onready var portrait_sprite: Sprite2D = $TopLeft/HBox/PortraitFrame/PortraitSprite
@onready var tier_label: Label = $TopLeft/HBox/Stats/TierLabel
@onready var hp_bar: ProgressBar = $TopLeft/HBox/Stats/HpBar
@onready var hp_text: Label = $TopLeft/HBox/Stats/HpBar/HpText
@onready var res_label: Label = $TopLeft/HBox/Stats/ResLabel
@onready var zone_label: Label = $ZoneLabel
@onready var toast_label: Label = $ToastLabel
@onready var boss_box: VBoxContainer = $BossBarBox
@onready var boss_name_label: Label = $BossBarBox/BossNameLabel
@onready var boss_hp_bar: ProgressBar = $BossBarBox/BossHpBar
@onready var game_over_panel: CenterContainer = $GameOverPanel

var toast_timer: float = 0.0
var sap_overlay: ColorRect = null
var pulse_t: float = 0.0

func _ready() -> void:
	if boss_box:
		boss_box.visible = false
	if game_over_panel:
		game_over_panel.visible = false
	if toast_label:
		toast_label.text = ""
	if not StoryState.potion_state_changed.is_connected(_on_story_state_changed):
		StoryState.potion_state_changed.connect(_on_story_state_changed)
	if not StoryState.notes_changed.is_connected(_on_notes_changed):
		StoryState.notes_changed.connect(_on_notes_changed)
	if not StoryState.inventory_changed.is_connected(_on_story_state_changed):
		StoryState.inventory_changed.connect(_on_story_state_changed)
	if not StoryState.hunger_changed.is_connected(_on_hunger_changed):
		StoryState.hunger_changed.connect(_on_hunger_changed)
	if not StoryState.pendant_changed.is_connected(_on_pendant_changed):
		StoryState.pendant_changed.connect(_on_pendant_changed)
	if hp_bar:
		sap_overlay = ColorRect.new()
		sap_overlay.color = Color(0.86, 0.14, 0.22, 0.85)
		sap_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sap_overlay.visible = false
		hp_bar.add_child(sap_overlay)
	var hint := get_node_or_null("ControlsHint") as Label
	if hint:
		hint.text = "[A/D] Move [Space] Jump [J] Attack [Tab] Weapon [K] Dash [L] Sear [V] Lantern [B] Ward [P] Codex"

func bind_player(player: HeroPlayer) -> void:
	player.hp_changed.connect(_on_hp_changed)
	player.tier_changed.connect(_on_tier_changed)
	player.gold_changed.connect(_on_gold_changed)
	player.potions_changed.connect(_on_potions_changed)
	player.status_toast.connect(show_toast)
	player.player_died.connect(_on_player_died)
	_on_tier_changed(player.current_tier, HeroPlayer.TIER_STATS[player.current_tier]["name"])
	_on_hp_changed(player.hp, HeroPlayer.TIER_STATS[player.current_tier]["max_hp"])
	_update_resource_text(player.gold, player.potions)

var cached_gold: int = 0
var cached_potions: int = 1

func _on_hp_changed(cur: int, max_v: int) -> void:
	if hp_bar:
		hp_bar.max_value = max_v
		hp_bar.value = cur
		_refresh_sap_overlay()
	if hp_text:
		hp_text.text = "HP " + str(cur) + " / " + str(max_v)
	if cur > 0 and game_over_panel and game_over_panel.visible:
		game_over_panel.visible = false

func _refresh_sap_overlay() -> void:
	if sap_overlay == null or hp_bar == null:
		return
	if StoryState.red_hp <= 0:
		sap_overlay.visible = false
		return
	sap_overlay.visible = true
	var frac := clampf(float(StoryState.red_hp) / 45.0, 0.04, 0.45)
	var w := hp_bar.size.x * frac
	sap_overlay.position = Vector2(hp_bar.size.x - w, 1.0)
	sap_overlay.size = Vector2(w, maxf(2.0, hp_bar.size.y - 2.0))

func _on_tier_changed(tier: HeroPlayer.GearTier, tier_name: String) -> void:
	if tier_label:
		tier_label.text = tier_name
	if portrait_sprite:
		portrait_sprite.frame_coords = Vector2i(int(tier), 0)

func _on_gold_changed(g: int) -> void:
	cached_gold = g
	_update_resource_text(cached_gold, cached_potions)

func _on_potions_changed(p: int) -> void:
	cached_potions = p
	_update_resource_text(cached_gold, cached_potions)

func _on_story_state_changed() -> void:
	_update_resource_text(cached_gold, cached_potions)

func _on_notes_changed(_count: int, _total: int) -> void:
	_update_resource_text(cached_gold, cached_potions)

func _on_hunger_changed(_red: int, _tier: String) -> void:
	_update_resource_text(cached_gold, cached_potions)
	_refresh_sap_overlay()

func _on_pendant_changed(_charge: int, _mx: int) -> void:
	_update_resource_text(cached_gold, cached_potions)

func _update_resource_text(g: int, p: int) -> void:
	if res_label:
		var pname := StoryState.get_potion_display_name()
		var n_str := str(StoryState.get_notes_count()) + "/" + str(StoryState.lore_note_total)
		var sap := (" | Sap: %d" % StoryState.red_hp) if StoryState.red_hp > 0 else ""
		res_label.text = "%dg | %s [H]: %d | Leaf [G]: %d | Pnd: %d%% | Notes: %s%s" % [
			g, pname, p, StoryState.leaves, StoryState.pendant_charge, n_str, sap
		]

func set_zone_name(z_name: String) -> void:
	if zone_label:
		zone_label.text = z_name

func show_toast(msg: String) -> void:
	if toast_label:
		toast_label.text = msg
		toast_label.modulate.a = 1.0
		toast_timer = 3.0

func show_boss_bar(b_name: String, cur: int, max_v: int) -> void:
	if boss_box:
		boss_box.visible = true
	if boss_name_label:
		boss_name_label.text = b_name
		boss_name_label.modulate = Color(1, 1, 1, 1)
	if boss_hp_bar:
		boss_hp_bar.modulate = Color(1, 1, 1, 1)
		boss_hp_bar.max_value = max_v
		boss_hp_bar.value = cur

func set_boss_bar_brutal() -> void:
	if boss_name_label:
		boss_name_label.modulate = Color(0.55, 1.0, 0.65, 1.0)
	if boss_hp_bar:
		boss_hp_bar.modulate = Color(0.45, 1.35, 0.55, 1.0)

func hide_boss_bar() -> void:
	if boss_box:
		boss_box.visible = false

func update_boss_hp(cur: int, max_v: int) -> void:
	if boss_hp_bar:
		boss_hp_bar.max_value = max_v
		boss_hp_bar.value = cur
	if cur <= 0 and boss_box:
		boss_box.visible = false

func _on_player_died() -> void:
	if game_over_panel:
		game_over_panel.visible = true

func hide_game_over() -> void:
	if game_over_panel:
		game_over_panel.visible = false

func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer < 0.6 and toast_label:
			toast_label.modulate.a = clampf(toast_timer / 0.6, 0.0, 1.0)
	if sap_overlay and sap_overlay.visible and StoryState.red_hp >= 18:
		pulse_t += delta * 7.5
		sap_overlay.color.a = 0.65 + 0.30 * absf(sin(pulse_t))
