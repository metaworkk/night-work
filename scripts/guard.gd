extends "res://scripts/enemy_base.gd"

# GDD §4.3 — 경비: 전방 시야각 콘 감지
const MOVE_SPEED := 70.0
const SHOOT_INTERVAL := 1.8
var _fov_half_angle := 65.0
var _fov_vis_range  := 110.0

const BulletScene    := preload("res://scenes/game/bullet.tscn")
const AmmoPickup     := preload("res://scenes/game/ammo_pickup.tscn")
const WeaponPickup   := preload("res://scenes/game/weapon_pickup.tscn")
const KnifeScene     := preload("res://scenes/weapons/knife.tscn")
const RevolverScene  := preload("res://scenes/weapons/revolver.tscn")

signal died

var _player: Node2D = null
var _player_candidate: Node2D = null  # 탐지 범위 내 플레이어 후보
var _in_range := false
var _face_dir := Vector2.RIGHT        # 경비가 바라보는 방향
var _shoot_cd := 1.0
var _patrol_timer := 0.0
var _patrol_vel := Vector2.ZERO
var _dead := false

@onready var _detect: Area2D = $DetectionArea


func _ready() -> void:
	add_to_group("enemies")
	_detect.body_entered.connect(_on_detect_entered)
	_detect.body_exited.connect(_on_detect_exited)
	_patrol_timer = randf_range(0.5, 2.0)
	_face_dir = Vector2.from_angle(randf_range(0.0, TAU))
	_fov_half_angle = randf_range(55.0, 85.0)
	_fov_vis_range  = randf_range(200.0, 320.0)


func _draw() -> void:
	# 본체
	draw_circle(Vector2.ZERO, 8.0, Color(0.8, 0.15, 0.15))
	var ring_color := Color.GRAY
	match state:
		State.ALERT:  ring_color = Color.ORANGE
		State.ATTACK: ring_color = Color.RED
	draw_arc(Vector2.ZERO, 10.0, 0.0, TAU, 16, ring_color, 2.0)

	# 시야 콘 (순찰 중에만)
	if state == State.PATROL:
		var a := _face_dir.angle()
		var h := deg_to_rad(_fov_half_angle)
		var pts := PackedVector2Array([Vector2.ZERO])
		for i in 9:
			var ang := a - h + (float(i) / 8.0) * h * 2.0
			pts.append(Vector2.from_angle(ang) * _fov_vis_range)
		draw_polygon(pts, PackedColorArray([Color(1.0, 0.85, 0.0, 0.08)]))
		draw_arc(Vector2.ZERO, _fov_vis_range, a - h, a + h, 12, Color(1.0, 0.85, 0.0, 0.3), 1.5)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	queue_redraw()


func _tick_patrol(delta: float) -> void:
	_patrol_timer -= delta
	if _patrol_timer <= 0.0:
		var angle := randf_range(0.0, TAU)
		_patrol_vel = Vector2.from_angle(angle) * MOVE_SPEED * 0.35
		_face_dir = _patrol_vel.normalized()
		_patrol_timer = randf_range(1.5, 3.5)
	velocity = _patrol_vel
	move_and_slide()
	# 시야각 내 플레이어 확인 → 즉시 공격 전환
	if _in_range and _is_in_fov():
		_player = _player_candidate
		AudioManager.play_enemy_alert()
		on_player_confirmed()


func _tick_attack(delta: float) -> void:
	if not is_instance_valid(_player):
		_player = null
		_transition_to(State.PATROL)
		return
	var dir := (_player.global_position - global_position).normalized()
	_face_dir = dir
	velocity = velocity.move_toward(dir * MOVE_SPEED, 1200.0 * delta)
	move_and_slide()
	_shoot_cd -= delta
	if _shoot_cd <= 0.0:
		_shoot_cd = SHOOT_INTERVAL
		_fire(dir)


func _is_in_fov() -> bool:
	if not is_instance_valid(_player_candidate):
		return false
	var to_vec := _player_candidate.global_position - global_position
	if to_vec.length() > _fov_vis_range:
		return false
	return _face_dir.dot(to_vec.normalized()) >= cos(deg_to_rad(_fov_half_angle))


func _fire(dir: Vector2) -> void:
	var bullet: Node2D = BulletScene.instantiate()
	get_tree().current_scene.add_child(bullet)
	bullet.global_position = global_position + dir * 20.0
	bullet.direction = dir
	bullet.from_player = false


func _on_detect_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_player_candidate = body
		_in_range = true


func _on_detect_exited(body: Node) -> void:
	if body.is_in_group("player"):
		_player_candidate = null
		_in_range = false
		if state == State.ATTACK:
			_player = null
			_transition_to(State.PATROL)


func take_hit() -> void:
	if _dead:
		return
	_dead = true
	GameManager.hitstop()
	ScoreManager.add_kill()
	AudioManager.play_scream()
	_try_drop_loot()
	emit_signal("died")
	queue_free()


func _try_drop_loot() -> void:
	var roll := randf()
	var pickup: Node2D
	if roll < 0.35:
		pickup = AmmoPickup.instantiate()
	elif roll < 0.58:
		var wp := WeaponPickup.instantiate()
		if randf() < 0.5:
			wp.weapon_scene = KnifeScene
			wp.is_melee = true
		else:
			wp.weapon_scene = RevolverScene
			wp.is_melee = false
		pickup = wp
	else:
		return
	pickup.position = global_position
	get_tree().current_scene.call_deferred("add_child", pickup)
