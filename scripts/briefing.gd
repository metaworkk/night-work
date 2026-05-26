extends Node

# GDD §5.3 — 챕터 브리핑 (만화 패널, 키 입력으로 넘김)
const NEXT_SCENE := "res://scenes/game/room_test.tscn"

const PANELS: Array[Dictionary] = [
	{"top": "서울 — 강남구", "main": "오전 2시."},
	{"top": "의뢰 입수", "main": "강남 룸살롱\n채권자 처리"},
	{"top": "", "main": "—"},
]

var _panel_index := 0
var _top_label: Label
var _main_label: Label
var _hint_label: Label


func _ready() -> void:
	_build_ui()
	_show_panel(0)


func _build_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	# 검정 배경
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(bg)

	# 패널: CenterContainer → PanelContainer
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(420, 270)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.04, 0.04)
	style.border_color = Color.WHITE
	style.set_border_width_all(2)
	style.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vbox)

	_top_label = Label.new()
	_top_label.add_theme_font_size_override("font_size", 13)
	_top_label.add_theme_color_override("font_color", Color(0.55, 0.55, 0.55))
	_top_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_top_label)

	var sep := Control.new()
	sep.custom_minimum_size = Vector2(0, 18)
	vbox.add_child(sep)

	_main_label = Label.new()
	_main_label.add_theme_font_size_override("font_size", 34)
	_main_label.add_theme_color_override("font_color", Color.WHITE)
	_main_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_main_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(_main_label)

	# 하단 힌트
	_hint_label = Label.new()
	_hint_label.add_theme_font_size_override("font_size", 12)
	_hint_label.add_theme_color_override("font_color", Color(0.42, 0.42, 0.42))
	_hint_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hint_label.offset_top = -44
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	canvas.add_child(_hint_label)


func _unhandled_input(event: InputEvent) -> void:
	var advance: bool = (event is InputEventKey and event.pressed and not event.echo) \
				or (event is InputEventMouseButton and event.pressed)
	if not advance:
		return
	_panel_index += 1
	if _panel_index >= PANELS.size():
		get_tree().change_scene_to_file(NEXT_SCENE)
	else:
		_show_panel(_panel_index)


func _show_panel(index: int) -> void:
	var p: Dictionary = PANELS[index]
	_top_label.text = p.get("top", "")
	_main_label.text = p.get("main", "")
	_hint_label.text = "[ 아무 키나 눌러 시작 ]" if index == PANELS.size() - 1 else "[ 아무 키나 ]"
