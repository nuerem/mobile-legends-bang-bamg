class_name HUD
extends CanvasLayer

var _main: Node = null
var _camera: Camera3D = null

# Multi-touch virtual joystick state
var _joy_touch_index: int = -1
var _joy_origin: Vector2 = Vector2.ZERO
var _joy_radius: float = 82.0
var _joy_vector: Vector2 = Vector2.ZERO
var _joy_base: Panel = null
var _joy_knob: Panel = null

# Top bar & utility widgets
var _score_label: Label = null
var _timer_label: Label = null
var _fps_label: Label = null
var _stats_label: Label = null
var _respawn_label: Label = null
var _announce_label: Label = null
var _announce_timer: float = 0.0
var _mute_btn: Button = null
var _shop_btn: Button = null

# Minimap
var _minimap_panel: Panel = null
var _minimap_dots: Control = null

# Action buttons & cooldown labels
var _atk_btn: Button = null
var _skill_btns: Array[Button] = []
var _skill_cd_labels: Array[Label] = []

# Overlays
var _picker_overlay: ColorRect = null
var _shop_overlay: ColorRect = null
var _shop_item_btns: Array[Button] = []
var _end_overlay: ColorRect = null
var _end_title: Label = null
var _end_stats: Label = null

# World-space overlays
var _bars_layer: Control = null
var _dmg_layer: Control = null

func setup(p_main: Node, p_camera: Camera3D) -> void:
	_main = p_main
	_camera = p_camera
	_build_ui()

func get_move_vector() -> Vector2:
	return _joy_vector

func _make_style(bg: Color, border: Color, border_w: int = 3, radius: int = 60) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(border_w)
	st.set_corner_radius_all(radius)
	return st

func _build_ui() -> void:
	_bars_layer = Control.new()
	_bars_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bars_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bars_layer)

	_dmg_layer = Control.new()
	_dmg_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dmg_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dmg_layer)

	# --- Live Minimap (Top-Left) ---
	_minimap_panel = Panel.new()
	_minimap_panel.position = Vector2(14, 12)
	_minimap_panel.size = Vector2(180, 62)
	_minimap_panel.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.12, 0.18, 0.86), Color(0.75, 0.82, 0.92, 0.65), 2, 10))
	add_child(_minimap_panel)

	var river_strip := ColorRect.new()
	river_strip.color = Color(0.18, 0.56, 0.80, 0.55)
	river_strip.position = Vector2(85, 2)
	river_strip.size = Vector2(10, 58)
	_minimap_panel.add_child(river_strip)

	_minimap_dots = Control.new()
	_minimap_dots.set_anchors_preset(Control.PRESET_FULL_RECT)
	_minimap_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_panel.add_child(_minimap_dots)

	_fps_label = Label.new()
	_fps_label.text = "FPS: 60"
	_fps_label.position = Vector2(18, 78)
	_fps_label.add_theme_font_size_override("font_size", 13)
	_fps_label.add_theme_color_override("font_color", Color(0.55, 1.0, 0.65))
	add_child(_fps_label)

	_stats_label = Label.new()
	_stats_label.text = "Lv.1 | 150G | 0/0"
	_stats_label.position = Vector2(18, 96)
	_stats_label.add_theme_font_size_override("font_size", 14)
	_stats_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	add_child(_stats_label)

	# --- Top Scoreboard Bar ---
	var top_bar := Panel.new()
	top_bar.anchor_left = 0.5
	top_bar.anchor_right = 0.5
	top_bar.offset_left = -195
	top_bar.offset_right = 195
	top_bar.offset_top = 10
	top_bar.offset_bottom = 60
	top_bar.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.08, 0.14, 0.88), Color(0.95, 0.78, 0.25, 0.88), 2, 16))
	add_child(top_bar)

	_score_label = Label.new()
	_score_label.text = "BLUE 0  vs  0 RED"
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_score_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_score_label.offset_bottom = -14
	_score_label.add_theme_font_size_override("font_size", 20)
	_score_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
	top_bar.add_child(_score_label)

	_timer_label = Label.new()
	_timer_label.text = "00:00"
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_timer_label.offset_top = -21
	_timer_label.offset_bottom = -2
	_timer_label.add_theme_font_size_override("font_size", 13)
	_timer_label.add_theme_color_override("font_color", Color(0.75, 0.85, 0.98))
	top_bar.add_child(_timer_label)

	# --- Top-Right Controls: Mute + Switch Hero ---
	_mute_btn = Button.new()
	_mute_btn.text = "SFX ON"
	_mute_btn.anchor_left = 1.0
	_mute_btn.anchor_right = 1.0
	_mute_btn.offset_left = -256
	_mute_btn.offset_right = -170
	_mute_btn.offset_top = 12
	_mute_btn.offset_bottom = 52
	_mute_btn.add_theme_font_size_override("font_size", 13)
	_mute_btn.add_theme_stylebox_override("normal", _make_style(Color(0.10, 0.18, 0.28, 0.9), Color(0.6, 0.8, 1.0), 2, 10))
	_mute_btn.pressed.connect(func():
		if _main and _main.has_method("toggle_mute"):
			var is_muted: bool = _main.toggle_mute()
			_mute_btn.text = "SFX OFF" if is_muted else "SFX ON"
	)
	add_child(_mute_btn)

	var switch_btn := Button.new()
	switch_btn.text = "HERO"
	switch_btn.anchor_left = 1.0
	switch_btn.anchor_right = 1.0
	switch_btn.offset_left = -160
	switch_btn.offset_right = -14
	switch_btn.offset_top = 12
	switch_btn.offset_bottom = 52
	switch_btn.add_theme_font_size_override("font_size", 14)
	switch_btn.add_theme_stylebox_override("normal", _make_style(Color(0.12, 0.24, 0.44, 0.92), Color(0.42, 0.78, 1.0), 2, 10))
	switch_btn.pressed.connect(func(): _picker_overlay.visible = true)
	add_child(switch_btn)

	# --- Announcer Banner ---
	_announce_label = Label.new()
	_announce_label.text = ""
	_announce_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_announce_label.anchor_left = 0.5
	_announce_label.anchor_right = 0.5
	_announce_label.offset_left = -280
	_announce_label.offset_right = 280
	_announce_label.offset_top = 74
	_announce_label.offset_bottom = 122
	_announce_label.add_theme_font_size_override("font_size", 28)
	_announce_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_announce_label.add_theme_constant_override("outline_size", 5)
	_announce_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_announce_label)

	# Respawn banner
	_respawn_label = Label.new()
	_respawn_label.text = ""
	_respawn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_respawn_label.anchor_left = 0.5
	_respawn_label.anchor_right = 0.5
	_respawn_label.anchor_top = 0.5
	_respawn_label.anchor_bottom = 0.5
	_respawn_label.offset_left = -200
	_respawn_label.offset_right = 200
	_respawn_label.offset_top = -30
	_respawn_label.offset_bottom = 30
	_respawn_label.add_theme_font_size_override("font_size", 30)
	_respawn_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.35))
	add_child(_respawn_label)

	# --- Bottom-Left Virtual Joystick ---
	_joy_base = Panel.new()
	_joy_base.size = Vector2(_joy_radius * 2.0, _joy_radius * 2.0)
	_joy_base.anchor_top = 1.0
	_joy_base.anchor_bottom = 1.0
	_joy_base.offset_left = 48
	_joy_base.offset_top = -212
	_joy_base.offset_right = 48 + _joy_radius * 2.0
	_joy_base.offset_bottom = -212 + _joy_radius * 2.0
	_joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_base.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.14, 0.24, 0.48), Color(0.55, 0.80, 1.0, 0.78), 3, int(_joy_radius)))
	add_child(_joy_base)

	_joy_knob = Panel.new()
	_joy_knob.size = Vector2(68, 68)
	_joy_knob.position = Vector2(_joy_radius - 34, _joy_radius - 34)
	_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_knob.add_theme_stylebox_override("panel", _make_style(Color(0.32, 0.70, 1.0, 0.88), Color(1.0, 1.0, 1.0, 0.9), 2, 34))
	_joy_base.add_child(_joy_knob)

	# Recall & Shop utility buttons near bottom-center
	var recall_btn := Button.new()
	recall_btn.text = "RECALL"
	recall_btn.anchor_left = 0.5
	recall_btn.anchor_right = 0.5
	recall_btn.anchor_top = 1.0
	recall_btn.anchor_bottom = 1.0
	recall_btn.offset_left = -112
	recall_btn.offset_right = -10
	recall_btn.offset_top = -64
	recall_btn.offset_bottom = -18
	recall_btn.add_theme_font_size_override("font_size", 14)
	recall_btn.add_theme_stylebox_override("normal", _make_style(Color(0.12, 0.42, 0.68, 0.92), Color(0.45, 0.88, 1.0), 2, 14))
	recall_btn.pressed.connect(func():
		if _main and _main.player_hero:
			_main.player_hero.start_recall()
	)
	add_child(recall_btn)

	_shop_btn = Button.new()
	_shop_btn.text = "SHOP"
	_shop_btn.anchor_left = 0.5
	_shop_btn.anchor_right = 0.5
	_shop_btn.anchor_top = 1.0
	_shop_btn.anchor_bottom = 1.0
	_shop_btn.offset_left = 10
	_shop_btn.offset_right = 112
	_shop_btn.offset_top = -64
	_shop_btn.offset_bottom = -18
	_shop_btn.add_theme_font_size_override("font_size", 14)
	_shop_btn.add_theme_stylebox_override("normal", _make_style(Color(0.55, 0.38, 0.08, 0.94), Color(1.0, 0.82, 0.25), 2, 14))
	_shop_btn.pressed.connect(func():
		_refresh_shop_ui()
		_shop_overlay.visible = not _shop_overlay.visible
	)
	add_child(_shop_btn)

	# --- Bottom-Right Attack + 3 Skill Buttons ---
	_atk_btn = Button.new()
	_atk_btn.text = "ATK"
	_atk_btn.anchor_left = 1.0
	_atk_btn.anchor_right = 1.0
	_atk_btn.anchor_top = 1.0
	_atk_btn.anchor_bottom = 1.0
	_atk_btn.offset_left = -148
	_atk_btn.offset_right = -34
	_atk_btn.offset_top = -148
	_atk_btn.offset_bottom = -34
	_atk_btn.add_theme_font_size_override("font_size", 22)
	_atk_btn.add_theme_stylebox_override("normal", _make_style(Color(0.92, 0.62, 0.14, 0.92), Color(1.0, 0.92, 0.55), 4, 57))
	_atk_btn.add_theme_stylebox_override("pressed", _make_style(Color(1.0, 0.82, 0.25, 1.0), Color.WHITE, 4, 57))
	_atk_btn.pressed.connect(func():
		if _main and _main.player_hero:
			_main.player_hero.trigger_basic_attack()
	)
	add_child(_atk_btn)

	var skill_offsets := [
		Vector2(-252, -108),
		Vector2(-228, -210),
		Vector2(-128, -244),
	]
	_skill_btns.clear()
	_skill_cd_labels.clear()
	for i in range(3):
		var btn := Button.new()
		btn.text = "S%d" % (i + 1)
		btn.anchor_left = 1.0
		btn.anchor_right = 1.0
		btn.anchor_top = 1.0
		btn.anchor_bottom = 1.0
		var sz := 78.0 if i < 2 else 88.0
		btn.offset_left = skill_offsets[i].x
		btn.offset_top = skill_offsets[i].y
		btn.offset_right = skill_offsets[i].x + sz
		btn.offset_bottom = skill_offsets[i].y + sz
		btn.add_theme_font_size_override("font_size", 14)
		btn.add_theme_stylebox_override("normal", _make_style(Color(0.18, 0.42, 0.88, 0.92), Color(0.75, 0.90, 1.0), 3, int(sz * 0.5)))
		btn.add_theme_stylebox_override("pressed", _make_style(Color(0.35, 0.65, 1.0, 1.0), Color.WHITE, 3, int(sz * 0.5)))
		var skill_idx := i
		btn.pressed.connect(func():
			if _main and _main.player_hero:
				_main.player_hero.trigger_skill(skill_idx)
		)
		add_child(btn)
		_skill_btns.append(btn)

		var cd_lbl := Label.new()
		cd_lbl.text = ""
		cd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cd_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cd_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		cd_lbl.add_theme_font_size_override("font_size", 20)
		cd_lbl.add_theme_color_override("font_color", Color.WHITE)
		cd_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(cd_lbl)
		_skill_cd_labels.append(cd_lbl)

	_build_hero_picker()
	_build_shop_overlay()
	_build_end_overlay()

func _build_hero_picker() -> void:
	_picker_overlay = ColorRect.new()
	_picker_overlay.color = Color(0.04, 0.06, 0.12, 0.84)
	_picker_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_picker_overlay)

	var vbox := VBoxContainer.new()
	vbox.anchor_left = 0.5
	vbox.anchor_right = 0.5
	vbox.anchor_top = 0.5
	vbox.anchor_bottom = 0.5
	vbox.offset_left = -360
	vbox.offset_right = 360
	vbox.offset_top = -175
	vbox.offset_bottom = 175
	vbox.add_theme_constant_override("separation", 20)
	_picker_overlay.add_child(vbox)

	var title := Label.new()
	title.text = "MOBILE LEGENDS BANG BAMG"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.28))
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = "2v2 Brawl Arena  •  Ultimate unlocks at Lv. 3  •  Switch anytime"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color(0.82, 0.90, 1.0))
	vbox.add_child(sub)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 20)
	vbox.add_child(hbox)

	for i in range(HeroData.count()):
		var h: Dictionary = HeroData.get_hero(i)
		var card := Button.new()
		card.custom_minimum_size = Vector2(215, 178)
		card.text = "%s\n%s\nHP %d  •  ATK %d\n\nS1: %s\nS2: %s\nULT: %s" % [
			h["name"].to_upper(),
			h["role"],
			int(h["max_hp"]),
			int(h["attack_dmg"]),
			h["skills"][0]["name"],
			h["skills"][1]["name"],
			h["skills"][2]["name"],
		]
		card.add_theme_font_size_override("font_size", 14)
		var col: Color = h["color"]
		card.add_theme_stylebox_override("normal", _make_style(Color(col.r * 0.35, col.g * 0.35, col.b * 0.35, 0.95), col, 3, 18))
		card.add_theme_stylebox_override("hover", _make_style(Color(col.r * 0.55, col.g * 0.55, col.b * 0.55, 1.0), Color.WHITE, 3, 18))
		var idx := i
		card.pressed.connect(func():
			if _main and _main.has_method("select_player_hero"):
				_main.select_player_hero(idx)
			_picker_overlay.visible = false
			_refresh_skill_buttons()
		)
		hbox.add_child(card)

func _build_shop_overlay() -> void:
	_shop_overlay = ColorRect.new()
	_shop_overlay.color = Color(0.03, 0.05, 0.10, 0.80)
	_shop_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shop_overlay.visible = false
	add_child(_shop_overlay)

	var panel := Panel.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -330
	panel.offset_right = 330
	panel.offset_top = -175
	panel.offset_bottom = 175
	panel.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.11, 0.18, 0.96), Color(1.0, 0.82, 0.28), 3, 18))
	_shop_overlay.add_child(panel)

	var title := Label.new()
	title.text = "ITEM SHOP"
	title.position = Vector2(24, 14)
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.28))
	panel.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	close_btn.position = Vector2(548, 12)
	close_btn.size = Vector2(92, 38)
	close_btn.add_theme_stylebox_override("normal", _make_style(Color(0.45, 0.15, 0.15), Color(1.0, 0.45, 0.45), 2, 10))
	close_btn.pressed.connect(func(): _shop_overlay.visible = false)
	panel.add_child(close_btn)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.position = Vector2(24, 68)
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	panel.add_child(grid)

	_shop_item_btns.clear()
	for i in range(HeroData.item_count()):
		var item: Dictionary = HeroData.get_item(i)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(194, 118)
		btn.text = "%s\n%s\n\n%d GOLD" % [item["name"], item["desc"], int(item["cost"])]
		btn.add_theme_font_size_override("font_size", 14)
		btn.add_theme_stylebox_override("normal", _make_style(Color(0.14, 0.20, 0.30), Color(0.55, 0.72, 0.95), 2, 12))
		var item_idx := i
		btn.pressed.connect(func():
			if _main and _main.player_hero and _main.player_hero.buy_item(item_idx):
				_refresh_shop_ui()
		)
		grid.add_child(btn)
		_shop_item_btns.append(btn)

func _refresh_shop_ui() -> void:
	if _main == null or _main.player_hero == null:
		return
	var ph: Hero = _main.player_hero
	for i in range(_shop_item_btns.size()):
		var item: Dictionary = HeroData.get_item(i)
		var btn := _shop_item_btns[i]
		if ph.owned_items.has(item["id"]):
			btn.text = "%s\n%s\n\nOWNED" % [item["name"], item["desc"]]
			btn.add_theme_stylebox_override("normal", _make_style(Color(0.12, 0.36, 0.20), Color(0.35, 1.0, 0.55), 2, 12))
		elif ph.gold >= int(item["cost"]):
			btn.text = "%s\n%s\n\nBUY • %dG" % [item["name"], item["desc"], int(item["cost"])]
			btn.add_theme_stylebox_override("normal", _make_style(Color(0.38, 0.28, 0.08), Color(1.0, 0.85, 0.25), 2, 12))
		else:
			btn.text = "%s\n%s\n\n%d GOLD" % [item["name"], item["desc"], int(item["cost"])]
			btn.add_theme_stylebox_override("normal", _make_style(Color(0.14, 0.16, 0.22), Color(0.38, 0.42, 0.50), 2, 12))

func _build_end_overlay() -> void:
	_end_overlay = ColorRect.new()
	_end_overlay.color = Color(0.03, 0.05, 0.10, 0.86)
	_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.visible = false
	add_child(_end_overlay)

	var vbox := VBoxContainer.new()
	vbox.anchor_left = 0.5
	vbox.anchor_right = 0.5
	vbox.anchor_top = 0.5
	vbox.anchor_bottom = 0.5
	vbox.offset_left = -250
	vbox.offset_right = 250
	vbox.offset_top = -130
	vbox.offset_bottom = 130
	vbox.add_theme_constant_override("separation", 18)
	_end_overlay.add_child(vbox)

	_end_title = Label.new()
	_end_title.text = "VICTORY!"
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_font_size_override("font_size", 46)
	vbox.add_child(_end_title)

	_end_stats = Label.new()
	_end_stats.text = ""
	_end_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_stats.add_theme_font_size_override("font_size", 19)
	_end_stats.add_theme_color_override("font_color", Color.WHITE)
	vbox.add_child(_end_stats)

	var restart_btn := Button.new()
	restart_btn.text = "PLAY AGAIN"
	restart_btn.custom_minimum_size = Vector2(220, 56)
	restart_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	restart_btn.add_theme_font_size_override("font_size", 20)
	restart_btn.add_theme_stylebox_override("normal", _make_style(Color(0.20, 0.62, 0.96), Color(1, 0.9, 0.45), 3, 18))
	restart_btn.pressed.connect(func():
		get_tree().reload_current_scene()
	)
	vbox.add_child(restart_btn)

func announce(text: String, color: Color) -> void:
	_announce_label.text = text
	_announce_label.add_theme_color_override("font_color", color)
	_announce_timer = 2.2

func show_match_end(victory: bool, blue_kills: int, red_kills: int, ph: Hero) -> void:
	_shop_overlay.visible = false
	_end_overlay.visible = true
	_end_title.text = "VICTORY!" if victory else "DEFEAT"
	_end_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25) if victory else Color(1.0, 0.30, 0.28))
	var kda := "K/D: %d/%d  •  Lv.%d  •  %dG" % [ph.kills, ph.deaths, ph.level, ph.gold] if ph else ""
	_end_stats.text = "BLUE %d - %d RED\n%s" % [blue_kills, red_kills, kda]

func _refresh_skill_buttons() -> void:
	if _main == null or _main.player_hero == null:
		return
	var ph: Hero = _main.player_hero
	for i in range(3):
		var sk: Dictionary = ph.skills_data[i]
		var col: Color = sk["color"]
		var sz := 78 if i < 2 else 88
		_skill_btns[i].text = sk["name"]
		_skill_btns[i].add_theme_stylebox_override("normal", _make_style(Color(col.r * 0.65, col.g * 0.65, col.b * 0.65, 0.92), col.lightened(0.35), 3, int(sz * 0.5)))

func _input(event: InputEvent) -> void:
	if _picker_overlay.visible or _shop_overlay.visible or _end_overlay.visible:
		_joy_touch_index = -1
		_joy_vector = Vector2.ZERO
		return

	var half_w := get_viewport().get_visible_rect().size.x * 0.45
	if event is InputEventScreenTouch:
		if event.pressed and _joy_touch_index == -1 and event.position.x < half_w:
			_joy_touch_index = event.index
			_joy_origin = _joy_base.get_global_rect().get_center()
			_update_joystick(event.position)
		elif not event.pressed and event.index == _joy_touch_index:
			_joy_touch_index = -1
			_joy_vector = Vector2.ZERO
			_joy_knob.position = Vector2(_joy_radius - 34, _joy_radius - 34)
	elif event is InputEventScreenDrag and event.index == _joy_touch_index:
		_update_joystick(event.position)

func _update_joystick(touch_pos: Vector2) -> void:
	var offset := touch_pos - _joy_origin
	if offset.length() > _joy_radius:
		offset = offset.normalized() * _joy_radius
	_joy_vector = offset / _joy_radius
	_joy_knob.position = Vector2(_joy_radius - 34, _joy_radius - 34) + offset

func spawn_damage_text(world_pos: Vector3, amount: int, color: Color) -> void:
	if _camera == null or _camera.is_position_behind(world_pos):
		return
	var screen_pos := _camera.unproject_position(world_pos)
	var lbl := Label.new()
	lbl.text = str(amount)
	lbl.position = screen_pos + Vector2(randf_range(-14, 14), -12)
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dmg_layer.add_child(lbl)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(lbl, "position:y", lbl.position.y - 38.0, 0.55)
	tween.tween_property(lbl, "modulate:a", 0.0, 0.55)
	tween.chain().tween_callback(lbl.queue_free)

func _process(delta: float) -> void:
	if _main == null:
		return

	if _announce_timer > 0.0:
		_announce_timer -= delta
		if _announce_timer <= 0.0:
			_announce_label.text = ""

	_fps_label.text = "FPS: %d" % Engine.get_frames_per_second()
	_score_label.text = "BLUE %d  vs  %d RED" % [_main.blue_kills, _main.red_kills]
	var secs := int(_main.match_time)
	_timer_label.text = "%02d:%02d" % [secs / 60, secs % 60]

	if _main.player_hero:
		var ph: Hero = _main.player_hero
		_stats_label.text = "Lv.%d  |  %dG  |  %d/%d" % [ph.level, ph.gold, ph.kills, ph.deaths]
		var can_buy := false
		for i in range(HeroData.item_count()):
			var it: Dictionary = HeroData.get_item(i)
			if not ph.owned_items.has(it["id"]) and ph.gold >= int(it["cost"]):
				can_buy = true
				break
		_shop_btn.text = "SHOP!" if can_buy else "SHOP"
		_shop_btn.modulate = Color(1.0, 1.0, 0.55) if can_buy else Color.WHITE

		if not ph.is_alive():
			_respawn_label.text = "RESPAWNING IN %d..." % ceili(ph.respawn_timer)
		elif ph.is_recalling:
			_respawn_label.text = "RECALLING... %.1fs" % ph.recall_timer
		else:
			_respawn_label.text = ""

		for i in range(3):
			var locked := (i == 2 and not ph.is_ult_unlocked())
			if locked:
				_skill_cd_labels[i].text = "Lv.3"
				_skill_btns[i].modulate = Color(0.45, 0.45, 0.50, 0.85)
			else:
				var cd: float = ph.skill_cds[i]
				if cd > 0.05:
					_skill_cd_labels[i].text = "%.1f" % cd
					_skill_btns[i].modulate = Color(0.55, 0.55, 0.55, 0.9)
				else:
					_skill_cd_labels[i].text = ""
					_skill_btns[i].modulate = Color.WHITE

	# Redraw minimap dots
	for c in _minimap_dots.get_children():
		c.queue_free()
	for u in _main.all_units:
		if not is_instance_valid(u) or not u.is_alive():
			continue
		var nx := clampf((u.global_position.x + 31.0) / 62.0, 0.03, 0.97)
		var nz := clampf((u.global_position.z + 8.5) / 17.0, 0.08, 0.92)
		var sz := 8.0 if (u is Hero or u is Tower) else 4.0
		var dot := ColorRect.new()
		dot.size = Vector2(sz, sz)
		dot.position = Vector2(nx * 180.0 - sz * 0.5, nz * 62.0 - sz * 0.5)
		if u is Hero and u.is_player:
			dot.color = Color(1.0, 0.92, 0.25)
		else:
			dot.color = Color(0.25, 0.68, 1.0) if u.team == 0 else Color(1.0, 0.28, 0.28)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_minimap_dots.add_child(dot)

	# Redraw floating 3D-projected HP + Mana bars
	for c in _bars_layer.get_children():
		c.queue_free()
	if _camera == null:
		return

	for u in _main.all_units:
		if not is_instance_valid(u) or not u.is_alive():
			continue
		var wpos: Vector3 = u.global_position + Vector3(0, u.get_bar_height(), 0)
		if _camera.is_position_behind(wpos):
			continue
		var spos := _camera.unproject_position(wpos)
		var is_hero := u is Hero
		var is_tower := u is Tower
		var bar_w := 74.0 if is_hero else (82.0 if is_tower else 38.0)
		var bar_h := 13.0 if is_hero else (9.0 if is_tower else 5.0)

		var bg := ColorRect.new()
		bg.color = Color(0.05, 0.05, 0.08, 0.86)
		bg.position = spos - Vector2(bar_w * 0.5, bar_h * 0.5)
		bg.size = Vector2(bar_w, bar_h)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bars_layer.add_child(bg)

		var hp_h := 7.0 if is_hero else (bar_h - 2.0)
		var fill := ColorRect.new()
		fill.color = Color(0.22, 0.90, 0.42) if u.team == 0 else Color(0.96, 0.25, 0.25)
		fill.position = Vector2(1, 1)
		fill.size = Vector2((bar_w - 2.0) * u.get_hp_ratio(), hp_h)
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg.add_child(fill)

		if is_hero:
			var mfill := ColorRect.new()
			mfill.color = Color(0.25, 0.72, 1.0)
			mfill.position = Vector2(1, 9)
			mfill.size = Vector2((bar_w - 2.0) * u.get_mana_ratio(), 3.0)
			mfill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bg.add_child(mfill)

			var lvl_lbl := Label.new()
			lvl_lbl.text = str(u.level)
			lvl_lbl.position = Vector2(-18, -4)
			lvl_lbl.add_theme_font_size_override("font_size", 12)
			lvl_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.35))
			lvl_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bg.add_child(lvl_lbl)
