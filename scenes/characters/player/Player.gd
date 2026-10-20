extends CharacterBody2D

@export var speed: float = 200.0
@onready var anim = $AnimatedSprite2D
@onready var cam = $Camera2D

var arah_terakhir: String = "down"

var zoom_min = Vector2(0.9, 0.9)
var zoom_max = Vector2(1.5, 1.5)  
var zoom_speed = Vector2(0.1, 0.1)

func _physics_process(_delta):
	if Input.is_action_pressed("action"):
		velocity = Vector2.ZERO
		anim.play("action_" + arah_terakhir)
		move_and_slide()
		return

	var direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * speed
	
	if direction != Vector2.ZERO:
		if abs(direction.x) > abs(direction.y):
			if direction.x < 0:
				arah_terakhir = "left"
			else:
				arah_terakhir = "right"
		else:
			if direction.y < 0:
				arah_terakhir = "up"
			else:
				arah_terakhir = "down"
		
		anim.play("move_" + arah_terakhir)
	else:
		anim.play("idle_" + arah_terakhir)
	
	move_and_slide()

func _unhandled_input(event):
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam.zoom = (cam.zoom + zoom_speed).clamp(zoom_min, zoom_max)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam.zoom = (cam.zoom - zoom_speed).clamp(zoom_min, zoom_max)
			
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_EQUAL or event.keycode == KEY_KP_ADD:
			cam.zoom = (cam.zoom + zoom_speed).clamp(zoom_min, zoom_max)
		elif event.keycode == KEY_MINUS or event.keycode == KEY_KP_SUBTRACT:
			cam.zoom = (cam.zoom - zoom_speed).clamp(zoom_min, zoom_max)
