extends CharacterBody2D
class_name Player

# GDD §4.1 — 이동
const SPEED    := 200.0
const ACCEL    := 1800.0
const FRICTION := 1400.0

# GDD §4.1 — 달리기 (Shift, 스테이지당 3회)
const SPRINT_SPEED    := 380.0
const SPRINT_DURATION := 2.0
const MAX_SPRINT_USES := 3

const RevolverScene := preload("res://scenes/weapons/revolver.tscn")

signal died
signal ammo_changed(current: int, maximum: int)
signal hp_changed(new_hp: int)
signal inventory_changed

# 무기 슬롯 3개
var _slots: Array     = [null, null, null]
var _active_slot: int = -1

# 달리기
var _sprint_uses:  int   = MAX_SPRINT_USES
var _is_sprinting: bool  = false
var _sprint_timer: float = 0.0

# 체력
var hp: int    = 3
var _dead: bool = false

@onready var _aim_pivot: Node2D = $AimPivot


func _ready() -> void:
	add_to_group("player")
	equip_ranged(RevolverScene)


func _draw() -> void:
	draw_circle(Vector2.ZERO, 8.0, Color.WHITE)
	var aim_dir := Vector2.from_angle(_aim_pivot.rotation)
	draw_line(Vector2.ZERO, aim_dir * 12.0, Color(1, 1, 1, 0.5), 1.5)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_tick_sprint(delta)
	_apply_movement(delta)
	_aim_at_mouse()
	queue_redraw()
	move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	if _dead:
		return
	if event.is_action_pressed("sprint") and _sprint_uses > 0 and not _is_sprinting:
		_start_sprint()
	if event.is_action_pressed("fire"):
		_try_attack()
	if event.is_action_pressed("reload"):
		_try_reload()
	if event.is_action_pressed("melee"):
		_try_melee_force()
	if event.is_action_pressed("weapon_slot_1"):
		_switch_to(0)
	if event.is_action_pressed("weapon_slot_2"):
		_switch_to(1)
	if event.is_action_pressed("weapon_slot_3"):
		_switch_to(2)


func _apply_movement(delta: float) -> void:
	var dir := Vector2(
		Input.get_axis("move_left",  "move_right"),
		Input.get_axis("move_up",    "move_down")
	).normalized()
	var spd: float = SPRINT_SPEED if _is_sprinting else SPEED
	if dir != Vector2.ZERO:
		velocity = velocity.move_toward(dir * spd, ACCEL * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, FRICTION * delta)


func _aim_at_mouse() -> void:
	_aim_pivot.look_at(get_global_mouse_position())


func _start_sprint() -> void:
	_is_sprinting = true
	_sprint_uses -= 1
	_sprint_timer = SPRINT_DURATION
	emit_signal("inventory_changed")


func _tick_sprint(delta: float) -> void:
	if _is_sprinting:
		_sprint_timer -= delta
		if _sprint_timer <= 0.0:
			_is_sprinting = false


# ── 무기 슬롯 ──────────────────────────────────────────────

func _switch_to(idx: int) -> void:
	if idx < 0 or idx > 2 or not is_instance_valid(_slots[idx]):
		return
	if _active_slot >= 0 and is_instance_valid(_slots[_active_slot]):
		_slots[_active_slot].visible = false
	_active_slot = idx
	_slots[_active_slot].visible = true
	if _slots[_active_slot] is RangedWeapon:
		var w := _slots[_active_slot] as RangedWeapon
		emit_signal("ammo_changed", w.ammo, w.ammo_max)
	emit_signal("inventory_changed")


func _find_free_slot() -> int:
	for i in 3:
		if not is_instance_valid(_slots[i]):
			return i
	return _active_slot if _active_slot >= 0 else 0


func equip_melee(scene: PackedScene) -> void:
	var slot := _find_free_slot()
	if is_instance_valid(_slots[slot]):
		_slots[slot].queue_free()
		_slots[slot] = null
	var w := scene.instantiate() as MeleeWeapon
	_aim_pivot.add_child(w)
	w.visible = false
	_slots[slot] = w
	_switch_to(slot)


func equip_ranged(scene: PackedScene) -> void:
	var slot := _find_free_slot()
	if is_instance_valid(_slots[slot]):
		var old = _slots[slot]
		if old is RangedWeapon:
			(old as RangedWeapon).ammo_changed.disconnect(_relay_ammo)
		old.queue_free()
		_slots[slot] = null
	var w := scene.instantiate() as RangedWeapon
	_aim_pivot.add_child(w)
	w.visible = false
	_slots[slot] = w
	w.ammo_changed.connect(_relay_ammo)
	_switch_to(slot)


func _try_attack() -> void:
	if _active_slot < 0:
		return
	var w = _slots[_active_slot]
	if not is_instance_valid(w):
		return
	if w is RangedWeapon:
		var aim_dir := (get_global_mouse_position() - global_position).normalized()
		if (w as RangedWeapon).try_fire(aim_dir):
			AudioManager.play_shoot()
	elif w is MeleeWeapon:
		if (w as MeleeWeapon).try_swing():
			AudioManager.play_melee_hit()


func _try_melee_force() -> void:
	for i in 3:
		if is_instance_valid(_slots[i]) and _slots[i] is MeleeWeapon:
			_switch_to(i)
			if (_slots[i] as MeleeWeapon).try_swing():
				AudioManager.play_melee_hit()
			return


func _try_reload() -> void:
	if _active_slot < 0:
		return
	if is_instance_valid(_slots[_active_slot]) and _slots[_active_slot] is RangedWeapon:
		(_slots[_active_slot] as RangedWeapon).start_reload()


func _relay_ammo(current: int, maximum: int) -> void:
	emit_signal("ammo_changed", current, maximum)


func get_sprint_uses() -> int:
	return _sprint_uses


# ── ammo 호환 프로퍼티 ──────────────────────────────────────

func _cur_ranged() -> RangedWeapon:
	if _active_slot >= 0 and is_instance_valid(_slots[_active_slot]) \
			and _slots[_active_slot] is RangedWeapon:
		return _slots[_active_slot] as RangedWeapon
	return null


var ammo: int:
	get:
		var r := _cur_ranged()
		return r.ammo if r != null else 0
	set(v):
		var r := _cur_ranged()
		if r != null: r.ammo = v

var AMMO_MAX: int:
	get:
		var r := _cur_ranged()
		return r.ammo_max if r != null else 0

@warning_ignore("UNUSED_PRIVATE_CLASS_VARIABLE")
var _reloading: bool:
	get:
		var r := _cur_ranged()
		return r._reloading if r != null else false


# ── 체력 / 사망 ────────────────────────────────────────────

func take_hit() -> void:
	if _dead:
		return
	hp -= 1
	emit_signal("hp_changed", hp)
	if hp <= 0:
		die()


func die() -> void:
	_dead = true
	velocity = Vector2.ZERO
	emit_signal("died")
	queue_free()


func is_invincible() -> bool:
	return false
