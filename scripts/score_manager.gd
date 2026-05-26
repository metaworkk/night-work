extends Node

# GDD §4.5 — 스코어링 시스템 (Autoload: ScoreManager)
const KILL_BASE := 100
const COMBO_WINDOW := 2.0

signal score_updated(new_score: int)

var total_score: int = 0
var kills: int = 0
var combo: int = 0
var style_multiplier: float = 1.0
var _combo_timer: float = 0.0


func _process(delta: float) -> void:
	if combo > 0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			combo = 0


func add_kill() -> void:
	kills += 1
	combo += 1
	_combo_timer = COMBO_WINDOW
	var combo_mult: float = 1.0 + (combo - 2) * 0.25 if combo >= 3 else 1.0
	var points := int(KILL_BASE * style_multiplier * combo_mult)
	total_score += points
	emit_signal("score_updated", total_score)


# GDD §4.5 — 피격 없음 × 2.0
func apply_no_damage_bonus() -> void:
	total_score = int(total_score * 2.0)
	emit_signal("score_updated", total_score)


func get_grade() -> String:
	if total_score >= 5000: return "S"
	if total_score >= 3000: return "A"
	if total_score >= 1500: return "B"
	if total_score >= 500:  return "C"
	return "D"


func reset() -> void:
	total_score = 0
	kills = 0
	combo = 0
	style_multiplier = 1.0
	_combo_timer = 0.0
