extends CharacterBody2D

# GDD §4.3 — Enemy AI state machine
enum State { PATROL, ALERT, ATTACK }

const ALERT_TIMEOUT := 0.5  # 30프레임 @ 60fps 미확인 시 대기 복귀

var state := State.PATROL
var _alert_timer := 0.0


func _physics_process(delta: float) -> void:
	match state:
		State.PATROL: _tick_patrol(delta)
		State.ALERT:  _tick_alert(delta)
		State.ATTACK: _tick_attack(delta)


func _tick_patrol(_delta: float) -> void:
	pass


func _tick_alert(delta: float) -> void:
	_alert_timer -= delta
	if _alert_timer <= 0.0:
		_transition_to(State.PATROL)


func _tick_attack(_delta: float) -> void:
	pass


func _transition_to(new_state: State) -> void:
	state = new_state
	if new_state == State.ALERT:
		_alert_timer = ALERT_TIMEOUT


func on_player_spotted() -> void:
	_transition_to(State.ALERT)


func on_player_confirmed() -> void:
	_transition_to(State.ATTACK)


# GDD §4.3 — 동료 사망 목격 시 즉시 공격
func on_ally_killed() -> void:
	_transition_to(State.ATTACK)
