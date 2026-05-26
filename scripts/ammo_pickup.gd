extends Area2D

const AMMO_RESTORE := 2


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _draw() -> void:
	draw_circle(Vector2.ZERO, 6.0, Color(0.95, 0.8, 0.1))
	draw_circle(Vector2.ZERO, 3.0, Color(0.2, 0.15, 0.0))


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	if body.ammo >= body.AMMO_MAX or body._reloading:
		return
	body.ammo = mini(body.ammo + AMMO_RESTORE, body.AMMO_MAX)
	body.emit_signal("ammo_changed", body.ammo, body.AMMO_MAX)
	AudioManager.play_pickup()
	queue_free()
