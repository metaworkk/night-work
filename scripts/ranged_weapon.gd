class_name RangedWeapon
extends Node2D

# GDD §4.2 — 원거리 무기 베이스 (리볼버/샷건/SMG 공통)
@export var weapon_name: String = "리볼버"
@export var ammo_max: int = 6
@export var fire_rate: float = 0.5
@export var reload_time: float = 1.5
@export var bullets_per_shot: int = 1
@export var spread_angle: float = 0.0
@export var gun_length: float = 18.0
@export var gun_color: Color = Color(0.7, 0.7, 0.7)

var ammo: int
var _reloading := false
var _reload_timer := 0.0
var _fire_cd := 0.0

const BulletScene := preload("res://scenes/game/bullet.tscn")

signal ammo_changed(current: int, maximum: int)


func _ready() -> void:
	ammo = ammo_max


func _process(delta: float) -> void:
	if _fire_cd > 0.0:
		_fire_cd -= delta
	if _reloading:
		_reload_timer -= delta
		if _reload_timer <= 0.0:
			_reloading = false
			ammo = ammo_max
			emit_signal("ammo_changed", ammo, ammo_max)


func _draw() -> void:
	# 총열 (조준 방향 = +X)
	draw_rect(Rect2(2.0, -2.5, gun_length, 5.0), gun_color)
	# 총구 강조
	draw_circle(Vector2(2.0 + gun_length, 0.0), 2.2, Color(gun_color, 0.6))
	# 손잡이
	draw_rect(Rect2(5.0, 2.5, 9.0, 12.0), Color(gun_color * 0.75))


func try_fire(aim_dir: Vector2) -> bool:
	if _reloading or ammo <= 0 or _fire_cd > 0.0:
		return false
	_fire_cd = fire_rate
	ammo -= 1
	emit_signal("ammo_changed", ammo, ammo_max)
	_spawn_bullets(aim_dir)
	if ammo == 0:
		start_reload()
	return true


func _spawn_bullets(aim_dir: Vector2) -> void:
	for i in bullets_per_shot:
		var offset := 0.0
		if bullets_per_shot > 1:
			offset = randf_range(-spread_angle, spread_angle)
		elif spread_angle > 0.0:
			offset = randf_range(-spread_angle, spread_angle)
		var dir := aim_dir.rotated(offset)
		var bullet: Node2D = BulletScene.instantiate()
		get_tree().current_scene.add_child(bullet)
		bullet.global_position = global_position + aim_dir * 22.0
		bullet.direction = dir
		bullet.from_player = true


func start_reload() -> void:
	if _reloading or ammo == ammo_max:
		return
	_reloading = true
	_reload_timer = reload_time
	emit_signal("ammo_changed", -1, ammo_max)
	AudioManager.play_reload()


func is_empty() -> bool:
	return ammo <= 0
