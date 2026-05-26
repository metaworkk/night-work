extends Area2D

# 범용 무기 픽업 — weapon_scene 과 is_melee 를 설정해서 사용
@export var weapon_scene: PackedScene = null
@export var is_melee: bool = true
@export var icon_color: Color = Color.WHITE


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _draw() -> void:
	# 배경 원
	draw_circle(Vector2.ZERO, 13.0, Color(0.12, 0.12, 0.12))
	draw_arc(Vector2.ZERO, 13.0, 0.0, TAU, 20, Color(icon_color, 0.6), 1.5)

	if is_melee:
		# 대각선 칼/무기 아이콘
		draw_line(Vector2(-7, 7), Vector2(7, -7), icon_color, 2.5)
		draw_circle(Vector2(7, -7), 2.5, icon_color)
		draw_line(Vector2(-7, 3), Vector2(-3, 7), icon_color, 1.5)   # 가드
	else:
		# 총 아이콘
		draw_rect(Rect2(-9, -2, 18, 4), icon_color)
		draw_rect(Rect2(5, 2, 7, 8), Color(icon_color * 0.8))
		draw_rect(Rect2(9, -5, 3, 3), icon_color)  # 총구


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player") or weapon_scene == null:
		return
	if is_melee:
		body.equip_melee(weapon_scene)
	else:
		body.equip_ranged(weapon_scene)
	AudioManager.play_pickup()
	queue_free()
