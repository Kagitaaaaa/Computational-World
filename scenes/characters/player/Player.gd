extends CharacterBody2D

@export var speed: float = 200.0
@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var cam: Camera2D = $Camera2D

var arah_terakhir: String = "down"

var zoom_min: Vector2 = Vector2(0.6, 0.6)
var zoom_max: Vector2 = Vector2(1.5, 1.5)
var zoom_speed: Vector2 = Vector2(0.1, 0.1)

func _ready() -> void:
	if cam:
		cam.zoom = Global.camera_zoom.clamp(zoom_min, zoom_max)

func _physics_process(_delta: float) -> void:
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

func _ubah_zoom(delta_zoom: Vector2) -> void:
	if cam:
		cam.zoom = (cam.zoom + delta_zoom).clamp(zoom_min, zoom_max)
		Global.camera_zoom = cam.zoom

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_ubah_zoom(zoom_speed)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_ubah_zoom(-zoom_speed)
			
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_EQUAL or event.keycode == KEY_KP_ADD:
			_ubah_zoom(zoom_speed)
		elif event.keycode == KEY_MINUS or event.keycode == KEY_KP_SUBTRACT:
			_ubah_zoom(-zoom_speed)
