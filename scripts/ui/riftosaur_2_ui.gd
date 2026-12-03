class_name Riftosaur2UI
extends Control

## Modular Riftosaur 2.0 UI layer (attached to GameHUD, mirroring PracticeHubUI architecture):
## - Campaign Stage Selector (Stages 1-4 + Endless toggle) on Start Menu
## - Slim Stage Progress Bar & Combat XP Bar under TopBar
## - Boss HP Bar & Phase Badge
## - Active Rift Dimension Countdown Banner (Gravity-Flip / Mech / Surfboard)
## - Snappy 1-Tap 3-Card Weapon Evolution Draft Strip (keys 1/2/3, touch, PS4 D-Pad)
## - Stage Clear 3-Star Victory Dialog
## - Dedicated Permanent ATK Touch Button (Rift Strike)

signal attack_requested()
signal evolution_chosen(evo_id: String)
signal campaign_stage_selected(stage_id: int) # 0 = Endless, 1..4 = Campaign Stage
signal next_stage_requested()
signal replay_stage_requested()
signal victory_menu_requested()

var save_service: SaveService = null
var selected_stage_id: int = 0 # 0 = Endless (default keeps existing tests 100% compatible), 1..4 = Stage Campaign

# HUD Bars
var progress_panel: PanelContainer = null
var progress_fill: ColorRect = null
var progress_label: Label = null
var xp_bar_bg: ColorRect = null
var xp_bar_fill: ColorRect = null
var xp_label: Label = null

# Boss Bar
var boss_panel: PanelContainer = null
var boss_name_label: Label = null
var boss_hp_fill: ColorRect = null
var boss_phase_label: Label = null

# Rift Form Banner
var rift_panel: PanelContainer = null
var rift_label: Label = null
var rift_fill: ColorRect = null

# Evolution Draft Modal
var evo_overlay: Control = null
var evo_cards_hbox: HBoxContainer = null
var evo_title_label: Label = null
var _current_evo_choices: Array = []
var _evo_focus_idx: int = 0
var _evo_card_buttons: Array[Button] = []

# Stage Clear Victory Modal
var victory_overlay: Control = null
var victory_title_label: Label = null
var victory_stars_label: Label = null
var victory_stats_label: Label = null
var victory_next_btn: Button = null
var victory_replay_btn: Button = null
var victory_menu_btn: Button = null

# Dedicated ATK Button (placed in HUD TouchControls)
var atk_button: Button = null
var atk_cd_bar: ColorRect = null

# Start Menu Campaign Strip
var campaign_hbox: HBoxContainer = null
var _stage_buttons: Array[Button] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_hud_bars()
	_build_boss_bar()
	_build_rift_banner()
	_build_evo_overlay()
	_build_victory_overlay()

func _box(bg: Color, border: Color, bw: int = 1, rad: int = 4, px: int = 6, py: int = 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = bw
	sb.border_width_right = bw
	sb.border_width_top = bw
	sb.border_width_bottom = bw
	sb.corner_radius_top_left = rad
	sb.corner_radius_top_right = rad
	sb.corner_radius_bottom_left = rad
	sb.corner_radius_bottom_right = rad
	sb.content_margin_left = px
	sb.content_margin_right = px
	sb.content_margin_top = py
	sb.content_margin_bottom = py
	return sb

func bind_save_service(ss: SaveService) -> void:
	save_service = ss
	refresh_campaign_buttons()

func attach_to_start_menu(start_vbox: VBoxContainer) -> void:
	if start_vbox == null or campaign_hbox != null:
		return
	campaign_hbox = HBoxContainer.new()
	campaign_hbox.name = "CampaignStageHBox"
	campaign_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	campaign_hbox.add_theme_constant_override("separation", 3)

	var entries: Array[Dictionary] = [
		{"id": 0, "label": "∞ ENDLESS"},
		{"id": 1, "label": "S1 PLAINS"},
		{"id": 2, "label": "S2 JUNGLE"},
		{"id": 3, "label": "S3 FROZEN"},
		{"id": 4, "label": "S4 VOLCANO"}
	]
	_stage_buttons.clear()
	for ent in entries:
		var sid: int = int(ent["id"])
		var btn := Button.new()
		btn.name = "StageBtn_%d" % sid
		btn.text = str(ent["label"])
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(64, 18)
		btn.add_theme_font_size_override("font_size", 7)
		btn.pressed.connect(func(): select_campaign_stage(sid))
		campaign_hbox.add_child(btn)
		_stage_buttons.append(btn)

	# Insert cleanly right above ModeHBox if found, else index 2
	var insert_idx: int = 2
	for i in range(start_vbox.get_child_count()):
		if start_vbox.get_child(i).name == "ModeHBox":
			insert_idx = i
			break
	start_vbox.add_child(campaign_hbox)
	start_vbox.move_child(campaign_hbox, insert_idx)
	refresh_campaign_buttons()

func attach_atk_button(touch_controls: Control) -> void:
	if touch_controls == null or atk_button != null:
		return
	atk_button = Button.new()
	atk_button.name = "AttackButton"
	atk_button.text = "⚔ ATK"
	atk_button.focus_mode = Control.FOCUS_NONE
	atk_button.anchor_left = 1.0
	atk_button.anchor_right = 1.0
	atk_button.anchor_top = 1.0
	atk_button.anchor_bottom = 1.0
	atk_button.offset_left = -88.0
	atk_button.offset_right = -10.0
	atk_button.offset_top = -124.0
	atk_button.offset_bottom = -96.0
	atk_button.add_theme_font_size_override("font_size", 10)
	atk_button.add_theme_stylebox_override("normal", _box(Color(0.32, 0.08, 0.12, 0.88), Color(1.0, 0.45, 0.18, 0.95), 2, 5, 4, 2))
	atk_button.add_theme_stylebox_override("pressed", _box(Color(0.55, 0.18, 0.12, 0.96), Color(1.0, 0.85, 0.25, 1.0), 2, 5, 4, 2))
	atk_button.add_theme_stylebox_override("hover", _box(Color(0.42, 0.12, 0.16, 0.92), Color(1.0, 0.62, 0.25, 1.0), 2, 5, 4, 2))
	atk_button.button_down.connect(func(): attack_requested.emit())

	atk_cd_bar = ColorRect.new()
	atk_cd_bar.color = Color(1.0, 0.82, 0.25, 0.85)
	atk_cd_bar.anchor_left = 0.0
	atk_cd_bar.anchor_right = 1.0
	atk_cd_bar.anchor_top = 1.0
	atk_cd_bar.anchor_bottom = 1.0
	atk_cd_bar.offset_top = -3.0
	atk_cd_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	atk_button.add_child(atk_cd_bar)

	touch_controls.add_child(atk_button)

func apply_atk_handed_layout(left_handed: bool, is_visible: bool) -> void:
	if atk_button == null:
		return
	atk_button.visible = is_visible
	if left_handed:
		atk_button.anchor_left = 0.0
		atk_button.anchor_right = 0.0
		atk_button.offset_left = 12.0
		atk_button.offset_right = 94.0
	else:
		atk_button.anchor_left = 1.0
		atk_button.anchor_right = 1.0
		atk_button.offset_left = -94.0
		atk_button.offset_right = -12.0

func update_attack_cooldown(cd_remaining: float, cd_total: float, is_overdrive: bool = false) -> void:
	if atk_button == null:
		return
	var ready_ratio: float = clampf(1.0 - (cd_remaining / maxf(cd_total, 0.05)), 0.0, 1.0)
	if atk_cd_bar:
		atk_cd_bar.anchor_right = ready_ratio
		atk_cd_bar.color = Color(1.0, 0.92, 0.25, 0.95) if (ready_ratio >= 0.99 or is_overdrive) else Color(0.75, 0.35, 0.28, 0.65)
	atk_button.text = "🔥 STRIKE!" if is_overdrive else ("⚔ ATK" if ready_ratio >= 0.99 else "⚔ %.1f" % cd_remaining)

func select_campaign_stage(stage_id: int) -> void:
	var unlocked: int = save_service.get_campaign_unlocked_stage() if save_service else 4
	if stage_id > unlocked:
		return
	selected_stage_id = clampi(stage_id, 0, 4)
	refresh_campaign_buttons()
	campaign_stage_selected.emit(selected_stage_id)

func refresh_campaign_buttons() -> void:
	if _stage_buttons.is_empty():
		return
	var unlocked: int = save_service.get_campaign_unlocked_stage() if save_service else 1
	var names: Array[String] = ["∞ ENDLESS", "S1", "S2", "S3", "S4"]
	for i in range(_stage_buttons.size()):
		var btn: Button = _stage_buttons[i]
		var is_locked: bool = (i > 0 and i > unlocked)
		var stars: int = save_service.get_stage_stars(i) if (save_service and i > 0) else 0
		if i == 0:
			btn.text = names[0]
		elif is_locked:
			btn.text = "🔒 %s" % names[i]
		else:
			btn.text = "%s %s" % [names[i], "★".repeat(stars) + "☆".repeat(3 - stars)]
		btn.disabled = is_locked
		var is_sel: bool = (i == selected_stage_id)
		var bg: Color = Color(0.16, 0.42, 0.28, 0.96) if is_sel else (Color(0.08, 0.09, 0.14, 0.72) if is_locked else Color(0.10, 0.15, 0.25, 0.9))
		var bd: Color = Color(0.45, 1.0, 0.68, 1.0) if is_sel else (Color(0.3, 0.32, 0.4, 0.5) if is_locked else Color(0.35, 0.58, 0.85, 0.8))
		btn.add_theme_stylebox_override("normal", _box(bg, bd, 1, 3, 4, 2))
		btn.add_theme_stylebox_override("hover", _box(bg.lightened(0.12), bd, 1, 3, 4, 2))
		btn.add_theme_stylebox_override("disabled", _box(Color(0.07, 0.08, 0.12, 0.6), Color(0.25, 0.28, 0.34, 0.4), 1, 3, 4, 2))

func _build_hud_bars() -> void:
	# Compact Stage Progress + XP Strip right below TopBar (y=24..40)
	progress_panel = PanelContainer.new()
	progress_panel.name = "StageProgressPanel"
	progress_panel.anchor_left = 0.5
	progress_panel.anchor_right = 0.5
	progress_panel.offset_left = -96.0
	progress_panel.offset_right = 96.0
	progress_panel.offset_top = 24.0
	progress_panel.offset_bottom = 42.0
	progress_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress_panel.add_theme_stylebox_override("panel", _box(Color(0.05, 0.08, 0.14, 0.78), Color(0.32, 0.75, 0.95, 0.75), 1, 3, 4, 2))
	progress_panel.visible = false
	add_child(progress_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress_panel.add_child(vbox)

	# Row 1: Stage progress to Boss
	var p_wrap := Control.new()
	p_wrap.custom_minimum_size = Vector2(180, 6)
	p_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(p_wrap)

	var p_bg := ColorRect.new()
	p_bg.color = Color(0.12, 0.16, 0.26, 0.9)
	p_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_wrap.add_child(p_bg)

	progress_fill = ColorRect.new()
	progress_fill.color = Color(1.0, 0.68, 0.2, 0.95)
	progress_fill.anchor_left = 0.0
	progress_fill.anchor_top = 0.0
	progress_fill.anchor_bottom = 1.0
	progress_fill.anchor_right = 0.0
	progress_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_wrap.add_child(progress_fill)

	progress_label = Label.new()
	progress_label.text = "STAGE 1 • 0% → ☠"
	progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	progress_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	progress_label.add_theme_font_size_override("font_size", 6)
	progress_label.add_theme_color_override("font_color", Color.WHITE)
	progress_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_wrap.add_child(progress_label)

	# Row 2: Combat XP bar
	var x_wrap := Control.new()
	x_wrap.custom_minimum_size = Vector2(180, 6)
	x_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(x_wrap)

	xp_bar_bg = ColorRect.new()
	xp_bar_bg.color = Color(0.08, 0.18, 0.14, 0.9)
	xp_bar_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	xp_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	x_wrap.add_child(xp_bar_bg)

	xp_bar_fill = ColorRect.new()
	xp_bar_fill.color = Color(0.32, 0.98, 0.62, 0.95)
	xp_bar_fill.anchor_left = 0.0
	xp_bar_fill.anchor_top = 0.0
	xp_bar_fill.anchor_bottom = 1.0
	xp_bar_fill.anchor_right = 0.0
	xp_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	x_wrap.add_child(xp_bar_fill)

	xp_label = Label.new()
	xp_label.text = "LV 1 • XP 0/6"
	xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	xp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	xp_label.add_theme_font_size_override("font_size", 6)
	xp_label.add_theme_color_override("font_color", Color(0.92, 1.0, 0.95))
	xp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	x_wrap.add_child(xp_label)

func _build_boss_bar() -> void:
	boss_panel = PanelContainer.new()
	boss_panel.name = "BossHPPanel"
	boss_panel.anchor_left = 0.5
	boss_panel.anchor_right = 0.5
	boss_panel.offset_left = -124.0
	boss_panel.offset_right = 124.0
	boss_panel.offset_top = 44.0
	boss_panel.offset_bottom = 66.0
	boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_panel.add_theme_stylebox_override("panel", _box(Color(0.22, 0.04, 0.06, 0.92), Color(1.0, 0.35, 0.22, 0.98), 2, 4, 6, 2))
	boss_panel.visible = false
	add_child(boss_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_panel.add_child(vbox)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(hbox)

	boss_name_label = Label.new()
	boss_name_label.text = "☠ IRON REX"
	boss_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boss_name_label.add_theme_font_size_override("font_size", 8)
	boss_name_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.32))
	hbox.add_child(boss_name_label)

	boss_phase_label = Label.new()
	boss_phase_label.text = "PHASE 1"
	boss_phase_label.add_theme_font_size_override("font_size", 7)
	boss_phase_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35))
	hbox.add_child(boss_phase_label)

	var hp_bg := ColorRect.new()
	hp_bg.custom_minimum_size = Vector2(228, 6)
	hp_bg.color = Color(0.12, 0.04, 0.06, 0.95)
	hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(hp_bg)

	boss_hp_fill = ColorRect.new()
	boss_hp_fill.color = Color(1.0, 0.28, 0.22, 1.0)
	boss_hp_fill.anchor_left = 0.0
	boss_hp_fill.anchor_top = 0.0
	boss_hp_fill.anchor_bottom = 1.0
	boss_hp_fill.anchor_right = 1.0
	boss_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bg.add_child(boss_hp_fill)

func _build_rift_banner() -> void:
	rift_panel = PanelContainer.new()
	rift_panel.name = "RiftDimensionPanel"
	rift_panel.anchor_left = 0.5
	rift_panel.anchor_right = 0.5
	rift_panel.offset_left = -88.0
	rift_panel.offset_right = 88.0
	rift_panel.offset_top = 44.0
	rift_panel.offset_bottom = 63.0
	rift_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rift_panel.add_theme_stylebox_override("panel", _box(Color(0.14, 0.06, 0.26, 0.92), Color(0.76, 0.38, 1.0, 1.0), 1, 4, 6, 2))
	rift_panel.visible = false
	add_child(rift_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rift_panel.add_child(vbox)

	rift_label = Label.new()
	rift_label.text = "⇅ GRAVITY RIFT • 10.0s"
	rift_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rift_label.add_theme_font_size_override("font_size", 8)
	rift_label.add_theme_color_override("font_color", Color(0.92, 0.85, 1.0))
	vbox.add_child(rift_label)

	var r_bg := ColorRect.new()
	r_bg.custom_minimum_size = Vector2(160, 4)
	r_bg.color = Color(0.08, 0.04, 0.16, 0.9)
	r_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(r_bg)

	rift_fill = ColorRect.new()
	rift_fill.color = Color(0.76, 0.38, 1.0, 1.0)
	rift_fill.anchor_left = 0.0
	rift_fill.anchor_top = 0.0
	rift_fill.anchor_bottom = 1.0
	rift_fill.anchor_right = 1.0
	rift_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r_bg.add_child(rift_fill)

func _build_evo_overlay() -> void:
	evo_overlay = ColorRect.new()
	evo_overlay.name = "WeaponEvoOverlay"
	evo_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	evo_overlay.color = Color(0.02, 0.04, 0.10, 0.72)
	evo_overlay.visible = false
	add_child(evo_overlay)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -210.0
	panel.offset_right = 210.0
	panel.offset_top = -68.0
	panel.offset_bottom = 68.0
	panel.add_theme_stylebox_override("panel", _box(Color(0.06, 0.09, 0.18, 0.96), Color(0.38, 0.96, 0.68, 1.0), 2, 6, 10, 8))
	evo_overlay.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	evo_title_label = Label.new()
	evo_title_label.text = "⚡ LEVEL UP! PICK AN EVOLUTION (1 / 2 / 3)"
	evo_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	evo_title_label.add_theme_font_size_override("font_size", 10)
	evo_title_label.add_theme_color_override("font_color", Color(0.42, 1.0, 0.72))
	vbox.add_child(evo_title_label)

	evo_cards_hbox = HBoxContainer.new()
	evo_cards_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	evo_cards_hbox.add_theme_constant_override("separation", 8)
	evo_cards_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(evo_cards_hbox)

func _build_victory_overlay() -> void:
	victory_overlay = ColorRect.new()
	victory_overlay.name = "StageVictoryOverlay"
	victory_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	victory_overlay.color = Color(0.03, 0.05, 0.12, 0.78)
	victory_overlay.visible = false
	add_child(victory_overlay)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -165.0
	panel.offset_right = 165.0
	panel.offset_top = -88.0
	panel.offset_bottom = 88.0
	panel.add_theme_stylebox_override("panel", _box(Color(0.07, 0.11, 0.20, 0.97), Color(1.0, 0.88, 0.28, 1.0), 2, 7, 12, 10))
	victory_overlay.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	victory_title_label = Label.new()
	victory_title_label.text = "★ STAGE 1 CLEARED! ★"
	victory_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	victory_title_label.add_theme_font_size_override("font_size", 13)
	victory_title_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.35))
	vbox.add_child(victory_title_label)

	victory_stars_label = Label.new()
	victory_stars_label.text = "★ ★ ★"
	victory_stars_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	victory_stars_label.add_theme_font_size_override("font_size", 18)
	victory_stars_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.22))
	vbox.add_child(victory_stars_label)

	victory_stats_label = Label.new()
	victory_stats_label.text = "BOSS SLAIN • SCORE 00000 • +250 💎"
	victory_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	victory_stats_label.add_theme_font_size_override("font_size", 9)
	victory_stats_label.add_theme_color_override("font_color", Color(0.82, 0.95, 1.0))
	vbox.add_child(victory_stats_label)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_row)

	victory_next_btn = Button.new()
	victory_next_btn.text = "NEXT STAGE →"
	victory_next_btn.focus_mode = Control.FOCUS_NONE
	victory_next_btn.custom_minimum_size = Vector2(104, 28)
	victory_next_btn.add_theme_font_size_override("font_size", 9)
	victory_next_btn.add_theme_stylebox_override("normal", _box(Color(0.16, 0.48, 0.28, 0.96), Color(0.45, 1.0, 0.65, 1.0), 2, 4, 6, 4))
	victory_next_btn.pressed.connect(func():
		hide_victory()
		next_stage_requested.emit()
	)
	btn_row.add_child(victory_next_btn)

	victory_replay_btn = Button.new()
	victory_replay_btn.text = "REPLAY"
	victory_replay_btn.focus_mode = Control.FOCUS_NONE
	victory_replay_btn.custom_minimum_size = Vector2(72, 28)
	victory_replay_btn.add_theme_font_size_override("font_size", 9)
	victory_replay_btn.add_theme_stylebox_override("normal", _box(Color(0.12, 0.22, 0.38, 0.95), Color(0.42, 0.78, 1.0, 1.0), 1, 4, 6, 4))
	victory_replay_btn.pressed.connect(func():
		hide_victory()
		replay_stage_requested.emit()
	)
	btn_row.add_child(victory_replay_btn)

	victory_menu_btn = Button.new()
	victory_menu_btn.text = "MENU"
	victory_menu_btn.focus_mode = Control.FOCUS_NONE
	victory_menu_btn.custom_minimum_size = Vector2(64, 28)
	victory_menu_btn.add_theme_font_size_override("font_size", 9)
	victory_menu_btn.add_theme_stylebox_override("normal", _box(Color(0.18, 0.14, 0.24, 0.95), Color(0.65, 0.55, 0.85, 1.0), 1, 4, 6, 4))
	victory_menu_btn.pressed.connect(func():
		hide_victory()
		victory_menu_requested.emit()
	)
	btn_row.add_child(victory_menu_btn)

# --- Live Updates ---

func update_stage_progress(visible_flag: bool, stage_id: int, pct: float, boss_active: bool) -> void:
	if progress_panel == null:
		return
	progress_panel.visible = visible_flag
	if not visible_flag:
		return
	var clamped: float = clampf(pct, 0.0, 1.0)
	if progress_fill:
		progress_fill.anchor_right = clamped
		progress_fill.color = Color(1.0, 0.32, 0.25) if boss_active else Color(1.0, 0.72, 0.2)
	if progress_label:
		if stage_id > 0:
			progress_label.text = "STAGE %d • %s" % [stage_id, "☠ BOSS FIGHT!" if boss_active else ("%d%% → ☠" % int(clamped * 100.0))]
		else:
			progress_label.text = "∞ ENDLESS • %s" % ("☠ WORLD BOSS!" if boss_active else ("%d%% → ☠" % int(clamped * 100.0)))

func update_xp(cur_xp: int, next_xp: int, combat_lv: int) -> void:
	if xp_bar_fill:
		xp_bar_fill.anchor_right = clampf(float(cur_xp) / maxf(float(next_xp), 1.0), 0.0, 1.0)
	if xp_label:
		xp_label.text = "LV %d • XP %d/%d" % [combat_lv, cur_xp, next_xp]

func show_boss_bar(b_name: String, cur_hp: int, max_hp: int, phase: int, col: Color) -> void:
	if boss_panel == null:
		return
	boss_panel.visible = true
	if boss_name_label:
		boss_name_label.text = "☠ %s" % b_name
	if boss_phase_label:
		boss_phase_label.text = "🔥 ENRAGED!" if phase >= 2 else "PHASE 1"
	if boss_hp_fill:
		boss_hp_fill.anchor_right = clampf(float(cur_hp) / maxf(float(max_hp), 1.0), 0.0, 1.0)
		boss_hp_fill.color = col.lightened(0.15) if phase >= 2 else col

func hide_boss_bar() -> void:
	if boss_panel:
		boss_panel.visible = false

func update_rift_banner(active: bool, label_txt: String, remaining: float, total: float, col: Color) -> void:
	if rift_panel == null:
		return
	rift_panel.visible = active
	if not active:
		return
	if rift_label:
		rift_label.text = "%s • %.1fs" % [label_txt, remaining]
	if rift_fill:
		rift_fill.anchor_right = clampf(remaining / maxf(total, 0.1), 0.0, 1.0)
		rift_fill.color = col

func show_evo_draft(combat_lv: int, choices: Array) -> void:
	if evo_overlay == null or evo_cards_hbox == null or choices.is_empty():
		return
	_current_evo_choices = choices.duplicate(true)
	_evo_focus_idx = 0
	_evo_card_buttons.clear()
	for c in evo_cards_hbox.get_children():
		c.queue_free()

	if evo_title_label:
		evo_title_label.text = "⚡ COMBAT LV %d! PICK AN EVOLUTION (1 / 2 / 3)" % combat_lv

	for i in range(choices.size()):
		var ch: Dictionary = choices[i]
		var col: Color = ch.get("color", Color(0.4, 0.95, 1.0))
		var evo_id: String = str(ch.get("id", ""))
		var next_lv: int = int(ch.get("next_level", 1))
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(124, 90)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.add_theme_font_size_override("font_size", 8)
		var badge: String = "★ MAX EVO ★" if bool(ch.get("is_evo", false)) else ("LV %d" % next_lv)
		btn.text = "[%d] %s\n%s\n\n%s" % [i + 1, str(ch.get("name", "")), badge, str(ch.get("desc", ""))]
		btn.add_theme_stylebox_override("normal", _box(Color(0.08, 0.12, 0.22, 0.96), col, 2, 5, 6, 5))
		btn.add_theme_stylebox_override("hover", _box(Color(0.14, 0.20, 0.34, 0.98), col.lightened(0.25), 2, 5, 6, 5))
		btn.pressed.connect(func(): _pick_evo(evo_id))
		evo_cards_hbox.add_child(btn)
		_evo_card_buttons.append(btn)

	evo_overlay.visible = true
	_highlight_evo_focus()

func _highlight_evo_focus() -> void:
	for i in range(_evo_card_buttons.size()):
		var btn := _evo_card_buttons[i]
		if not is_instance_valid(btn):
			continue
		btn.modulate = Color(1.18, 1.18, 1.18) if i == _evo_focus_idx else Color(0.88, 0.88, 0.92)

func _pick_evo(evo_id: String) -> void:
	hide_evo_draft()
	evolution_chosen.emit(evo_id)

func hide_evo_draft() -> void:
	if evo_overlay:
		evo_overlay.visible = false
	_current_evo_choices.clear()
	_evo_card_buttons.clear()

func is_evo_draft_open() -> bool:
	return evo_overlay != null and evo_overlay.visible

func show_victory(stage_id: int, stars: int, score: int, bonus_pts: int, boss_name: String) -> void:
	if victory_overlay == null:
		return
	if victory_title_label:
		victory_title_label.text = "★ STAGE %d CLEARED! ★" % stage_id
	if victory_stars_label:
		victory_stars_label.text = "★ ".repeat(clampi(stars, 1, 3)).strip_edges() + (" ☆".repeat(3 - clampi(stars, 1, 3)))
	if victory_stats_label:
		victory_stats_label.text = "%s SLAIN • SCORE %05d • +%d 💎" % [boss_name, score, bonus_pts]
	if victory_next_btn:
		victory_next_btn.visible = (stage_id < 4)
		victory_next_btn.text = "STAGE %d →" % (stage_id + 1)
	victory_overlay.visible = true

func hide_victory() -> void:
	if victory_overlay:
		victory_overlay.visible = false

func is_victory_open() -> bool:
	return victory_overlay != null and victory_overlay.visible

func hide_all_overlays() -> void:
	hide_boss_bar()
	hide_evo_draft()
	hide_victory()
	update_rift_banner(false, "", 0.0, 1.0, Color.WHITE)
	if progress_panel:
		progress_panel.visible = false

func _input(event: InputEvent) -> void:
	if not is_evo_draft_open():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1 and _current_evo_choices.size() >= 1:
			_pick_evo(str(_current_evo_choices[0]["id"]))
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_2 and _current_evo_choices.size() >= 2:
			_pick_evo(str(_current_evo_choices[1]["id"]))
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_3 and _current_evo_choices.size() >= 3:
			_pick_evo(str(_current_evo_choices[2]["id"]))
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_LEFT or event.keycode == KEY_A:
			_evo_focus_idx = maxi(0, _evo_focus_idx - 1)
			_highlight_evo_focus()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_RIGHT or event.keycode == KEY_D:
			_evo_focus_idx = mini(_current_evo_choices.size() - 1, _evo_focus_idx + 1)
			_highlight_evo_focus()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
			if _evo_focus_idx < _current_evo_choices.size():
				_pick_evo(str(_current_evo_choices[_evo_focus_idx]["id"]))
				get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_DPAD_LEFT:
			_evo_focus_idx = maxi(0, _evo_focus_idx - 1)
			_highlight_evo_focus()
			get_viewport().set_input_as_handled()
		elif event.button_index == JOY_BUTTON_DPAD_RIGHT:
			_evo_focus_idx = mini(_current_evo_choices.size() - 1, _evo_focus_idx + 1)
			_highlight_evo_focus()
			get_viewport().set_input_as_handled()
		elif event.button_index == JOY_BUTTON_A:
			if _evo_focus_idx < _current_evo_choices.size():
				_pick_evo(str(_current_evo_choices[_evo_focus_idx]["id"]))
				get_viewport().set_input_as_handled()
