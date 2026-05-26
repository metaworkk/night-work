extends Node2D

# GDD §4.2 — Weapon base class
@export var ammo_max: int = 6
@export var fire_rate: float = 0.5
@export var range_px: float = 400.0

var ammo_current: int
var _fire_cd: float = 0.0

signal ammo_changed(current: int, maximum: int)
signal weapon_emptied


func _ready() -> void:
	ammo_current = ammo_max


func _process(delta: float) -> void:
	if _fire_cd > 0.0:
		_fire_cd -= delta


func try_fire() -> bool:
	if _fire_cd > 0.0 or ammo_current <= 0:
		return false
	_fire_cd = fire_rate
	ammo_current -= 1
	_do_fire()
	emit_signal("ammo_changed", ammo_current, ammo_max)
	if ammo_current <= 0:
		emit_signal("weapon_emptied")
	return true


func _do_fire() -> void:
	pass


func is_empty() -> bool:
	return ammo_current <= 0
