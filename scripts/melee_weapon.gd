class_name MeleeWeapon
extends Node2D

# GDD §4.2 — 근접 무기 베이스 (칼/검/파이프 공통)
@export var weapon_name: String = "무기"
@export var range_px: float = 55.0
@export var arc_degrees: float = 85.0
@export var cooldown: float = 0.40
@export var swing_duration: float = 0.12
@export var weapon_color: Color = Color.WHITE
@export var line_thickness: float = 2.5

var _swinging := false
var _swing_progress := 0.0
var _swing_dir := 1.0      # +1 or -1, 스윙마다 반전
var _cooldown_timer := 0.0
var _hits_this_swing: Array[Node] = []


func _process(delta: float) -> void:
	if _swinging:
		_swing_progress += delta / swing_duration
		if _swing_progress >= 1.0:
			_swing_progress = 1.0
			_swinging = false
			_hits_this_swing.clear()
		else:
			_check_hits()
	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta
	queue_redraw()


func _draw() -> void:
	var half_arc := deg_to_rad(arc_degrees * 0.5)
	if _swinging:
		var t := ease(_swing_progress, -1.8)
		var local_angle := lerpf(-half_arc * _swing_dir, half_arc * _swing_dir, t)
		var tip := Vector2.from_angle(local_angle) * range_px

		# 잔상 호 (arc trail)
		var a0 := -half_arc * _swing_dir
		var a1 := local_angle
		if a0 > a1:
			var tmp := a0; a0 = a1; a1 = tmp
		draw_arc(Vector2.ZERO, range_px, a0, a1, 14,
			Color(weapon_color.r, weapon_color.g, weapon_color.b, 0.28), line_thickness)
		# 무기 선
		draw_line(Vector2.ZERO, tip, weapon_color, line_thickness)
		draw_circle(tip, line_thickness * 0.9, weapon_color)
	else:
		# 비 스윙: 조준 방향으로 반투명하게 표시
		draw_line(Vector2.ZERO, Vector2(range_px, 0),
			Color(weapon_color.r, weapon_color.g, weapon_color.b, 0.45), line_thickness * 0.75)


func try_swing() -> bool:
	if _swinging or _cooldown_timer > 0.0:
		return false
	_swinging = true
	_swing_progress = 0.0
	_swing_dir *= -1.0
	_cooldown_timer = cooldown
	return true


func _check_hits() -> void:
	if _swing_progress < 0.06:
		return
	var half_arc := deg_to_rad(arc_degrees * 0.5)
	var t := ease(_swing_progress, -1.8)
	var local_angle := lerpf(-half_arc * _swing_dir, half_arc * _swing_dir, t)
	var world_dir := Vector2.from_angle(global_rotation + local_angle)

	for enemy: Node2D in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or enemy in _hits_this_swing:
			continue
		var to_enemy := enemy.global_position - global_position
		if to_enemy.length() > range_px * 1.15:
			continue
		if world_dir.dot(to_enemy.normalized()) < 0.55:
			continue
		_hits_this_swing.append(enemy)
		if enemy.has_method("take_hit"):
			enemy.take_hit()


func is_swinging() -> bool:
	return _swinging


func can_swing() -> bool:
	return not _swinging and _cooldown_timer <= 0.0
