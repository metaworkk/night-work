extends Node

# GDD §7 — 방 입장 → 전투 → 클리어 라이프사이클
enum RoomState { INACTIVE, ACTIVE, CLEARED }

signal room_cleared
signal player_died

var state := RoomState.INACTIVE
var _enemies_alive: int = 0


func _ready() -> void:
	_enemies_alive = get_tree().get_nodes_in_group("enemies").size()


func activate() -> void:
	state = RoomState.ACTIVE


func on_enemy_killed() -> void:
	_enemies_alive = maxi(_enemies_alive - 1, 0)
	if _enemies_alive == 0 and state == RoomState.ACTIVE:
		_clear_room()


func _clear_room() -> void:
	state = RoomState.CLEARED
	emit_signal("room_cleared")


func on_player_died() -> void:
	emit_signal("player_died")
