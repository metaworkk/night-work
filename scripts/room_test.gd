extends "res://scripts/room_base.gd"

# M1 — 방 1 (던전 생성, 경비 10명)
const KnifeScene   := preload("res://scenes/weapons/knife.tscn")
const PipeScene    := preload("res://scenes/weapons/pipe.tscn")
const SwordScene   := preload("res://scenes/weapons/sword.tscn")
const ShotgunScene := preload("res://scenes/weapons/shotgun.tscn")


func _ready() -> void:
	ScoreManager.reset()
	_gen_dungeon()
	_build_dungeon()
	_spawn_player(_player_spawn)
	_place_guards(10)
	_spawn_pickups()
	_setup_ui()


func _spawn_pickups() -> void:
	var spawn_cell := Vector2i(
		int(_player_spawn.x) / CELL,
		int(_player_spawn.y) / CELL
	)
	_spawn_weapon_pickup(_random_room_pos(spawn_cell), KnifeScene,   true)
	_spawn_weapon_pickup(_random_room_pos(spawn_cell), PipeScene,    true)
	_spawn_weapon_pickup(_random_room_pos(spawn_cell), SwordScene,   true)
	_spawn_weapon_pickup(_random_room_pos(spawn_cell), ShotgunScene, false)


func _unhandled_input(event: InputEvent) -> void:
	if not _cleared:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		get_tree().change_scene_to_file("res://scenes/game/room_2.tscn")


func _on_room_cleared() -> void:
	_cleared = true
	_clear_label.text = "ROOM 1  CLEAR\n\nSCORE  %d\nGRADE  %s\n\n아무 키나 눌러 다음 방으로 →" % [
		ScoreManager.total_score, ScoreManager.get_grade()
	]
	_clear_label.visible = true
