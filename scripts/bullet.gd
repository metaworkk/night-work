extends Area2D

const SPEED := 500.0
const LIFETIME := 1.2

var direction := Vector2.RIGHT
var from_player := false
var _life := LIFETIME


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _draw() -> void:
	draw_circle(Vector2.ZERO, 3.0, Color.YELLOW if from_player else Color.RED)


func _physics_process(delta: float) -> void:
	position += direction * SPEED * delta
	_life -= delta
	if _life <= 0.0:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if body is StaticBody2D:
		queue_free()
		return
	if from_player and body.is_in_group("enemies"):
		if body.has_method("take_hit"):
			body.take_hit()
		queue_free()
	elif not from_player and body.is_in_group("player"):
		if body.has_method("take_hit"):
			body.take_hit()
		queue_free()
