extends Node

# GDD §6 — 오디오 관리 (Autoload: AudioManager)
# 구조만 설정. 실제 파일은 assets/audio/ 에 추가 후 각 player.stream 에 연결.

var _sfx: Dictionary = {}
var _music: AudioStreamPlayer


func _ready() -> void:
	for ch: String in ["shoot", "melee_hit", "pickup", "enemy_alert", "door", "reload", "scream"]:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx[ch] = p
	_music = AudioStreamPlayer.new()
	_music.volume_db = -6.0
	add_child(_music)


func play_sfx(channel: String) -> void:
	if not _sfx.has(channel):
		return
	var p: AudioStreamPlayer = _sfx[channel]
	if p.stream == null:
		return  # 파일 미연결 → 무시 (오류 없음)
	p.play()


func play_music(stream: AudioStream) -> void:
	if _music.stream == stream and _music.playing:
		return
	_music.stream = stream
	_music.play()


func stop_music() -> void:
	_music.stop()


# 편의 메서드 — 각 스크립트에서 직접 호출
func play_shoot()       -> void: play_sfx("shoot")
func play_melee_hit()   -> void: play_sfx("melee_hit")
func play_pickup()      -> void: play_sfx("pickup")
func play_enemy_alert() -> void: play_sfx("enemy_alert")
func play_door()        -> void: play_sfx("door")
func play_reload()      -> void: play_sfx("reload")
func play_scream()      -> void: play_sfx("scream")
