extends StaticBody2D

# GDD §4.4 — 문: E키 밀기
const DOOR_W := 92.0
const DOOR_H := 10.0
const OPEN_DURATION := 0.22

@export var open_rotation: float = -PI * 0.5  # 위쪽(경비 구역)으로 열림

var _open := false
var _interacting := false

@onready var _col: CollisionShape2D = $CollisionShape2D
@onready var _interact_area: Area2D = $InteractArea


func _ready() -> void:
	_interact_area.body_entered.connect(_on_body_entered)
	_interact_area.body_exited.connect(_on_body_exited)


func _draw() -> void:
	var door_color: Color = Color(0.45, 0.30, 0.08) if not _open else Color(0.25, 0.17, 0.05)
	draw_rect(Rect2(0.0, -DOOR_H * 0.5, DOOR_W, DOOR_H), door_color)
	# 힌지 점
	draw_circle(Vector2(2.0, 0.0), 3.0, Color(0.6, 0.6, 0.6))
	# 인터랙션 프롬프트
	if _interacting and not _open:
		draw_string(ThemeDB.fallback_font, Vector2(DOOR_W * 0.5 - 12.0, -16.0),
				"[E]", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)


func _unhandled_input(event: InputEvent) -> void:
	if _interacting and not _open and event.is_action_pressed("interact"):
		_open_door()


func _open_door() -> void:
	_open = true
	_col.set_deferred("disabled", true)
	AudioManager.play_door()
	queue_redraw()
	var tween := create_tween()
	tween.tween_property(self, "rotation", open_rotation, OPEN_DURATION)\
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_interacting = true
		queue_redraw()


func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		_interacting = false
		queue_redraw()
