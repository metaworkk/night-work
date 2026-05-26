extends Node

# GDD §2 — 전역 게임 상태 (Autoload: GameManager)
signal chapter_started(chapter_index: int)
signal chapter_completed(chapter_index: int)

var current_chapter: int = 0
var _in_hitstop := false


# GDD §4.2 — 타격감: 처치 순간 시간 정지
func hitstop(duration: float = 0.05) -> void:
	if _in_hitstop or Engine.time_scale < 0.5:
		return
	_in_hitstop = true
	Engine.time_scale = 0.0
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	_in_hitstop = false


func start_chapter(index: int) -> void:
	current_chapter = index
	emit_signal("chapter_started", index)


func complete_chapter() -> void:
	emit_signal("chapter_completed", current_chapter)


func restart_current_room() -> void:
	get_tree().reload_current_scene()
