extends CanvasLayer

@onready var _ammo_label: Label = $AmmoLabel

var _slot_panels: Array  = []
var _slot_labels: Array  = []
var _sprint_label: Label = null
var _player: Node        = null


func _ready() -> void:
	_build_weapon_slots()


func link_player(player: Node) -> void:
	_player = player
	player.ammo_changed.connect(on_ammo_changed)
	player.inventory_changed.connect(_refresh_slots)
	on_ammo_changed(player.ammo, player.AMMO_MAX)
	_refresh_slots()


func _build_weapon_slots() -> void:
	var hbox := HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hbox.offset_top    = -82.0
	hbox.offset_bottom = -8.0
	hbox.add_theme_constant_override("separation", 8)
	add_child(hbox)

	var lsp := Control.new()
	lsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(lsp)

	for i in 3:
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(92, 62)
		_apply_slot_style(panel, false)
		hbox.add_child(panel)

		var vbox := VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		panel.add_child(vbox)

		var key_lbl := Label.new()
		key_lbl.text = "[%d]" % (i + 1)
		key_lbl.add_theme_font_size_override("font_size", 10)
		key_lbl.add_theme_color_override("font_color", Color(0.42, 0.42, 0.42))
		key_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(key_lbl)

		var name_lbl := Label.new()
		name_lbl.text = "---"
		name_lbl.add_theme_font_size_override("font_size", 13)
		name_lbl.add_theme_color_override("font_color", Color(0.30, 0.30, 0.30))
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(name_lbl)

		_slot_panels.append(panel)
		_slot_labels.append(name_lbl)

	var rsp := Control.new()
	rsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(rsp)

	# 달리기 횟수 표시 (우하단, 탄약 위)
	_sprint_label = Label.new()
	_sprint_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_sprint_label.offset_right  = -16.0
	_sprint_label.offset_bottom = -52.0
	_sprint_label.offset_left   = -160.0
	_sprint_label.offset_top    = -72.0
	_sprint_label.add_theme_font_size_override("font_size", 12)
	_sprint_label.add_theme_color_override("font_color", Color(0.65, 0.65, 0.22))
	_sprint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_sprint_label)


func _apply_slot_style(panel: PanelContainer, active: bool) -> void:
	var style := StyleBoxFlat.new()
	if active:
		style.bg_color     = Color(0.20, 0.15, 0.02, 0.92)
		style.border_color = Color(1.0,  0.85, 0.10, 1.0)
		style.set_border_width_all(3)
	else:
		style.bg_color     = Color(0.07, 0.07, 0.07, 0.85)
		style.border_color = Color(0.28, 0.28, 0.28, 1.0)
		style.set_border_width_all(2)
	style.set_content_margin_all(6)
	panel.add_theme_stylebox_override("panel", style)


func _refresh_slots() -> void:
	if not is_instance_valid(_player):
		return
	var active_v = _player.get("_active_slot")
	var active: int = active_v if active_v != null else -1
	var slots_v = _player.get("_slots")
	var slots: Array = slots_v if slots_v != null else []

	for i in 3:
		var is_active := (i == active)
		_apply_slot_style(_slot_panels[i], is_active)
		var w = slots[i] if i < slots.size() else null
		if is_instance_valid(w):
			var wname_v = (w as Object).get("weapon_name")
			_slot_labels[i].text = wname_v if wname_v != null else "무기"
			_slot_labels[i].add_theme_color_override("font_color",
				Color.WHITE if is_active else Color(0.58, 0.58, 0.58))
		else:
			_slot_labels[i].text = "---"
			_slot_labels[i].add_theme_color_override("font_color", Color(0.26, 0.26, 0.26))

	if is_instance_valid(_sprint_label):
		var uses: int = _player.call("get_sprint_uses") if _player.has_method("get_sprint_uses") else 3
		_sprint_label.text = "SPRINT  %d / 3" % uses


func on_ammo_changed(current: int, maximum: int) -> void:
	if current < 0:
		_ammo_label.text = "RELOAD..."
	else:
		_ammo_label.text = "%d / %d" % [current, maximum]
