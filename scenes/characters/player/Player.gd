extends CharacterBody2D

@export var speed: float = 200.0
## Pengali kecepatan jalan & animasi saat Shift (sprint) ditahan.
@export var sprint_multiplier: float = 1.8
@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var cam: Camera2D = $Camera2D

var arah_terakhir: String = "down"

var zoom_min: Vector2 = Vector2(0.6, 0.6)
var zoom_max: Vector2 = Vector2(1.5, 1.5)
var zoom_speed: Vector2 = Vector2(0.1, 0.1)

func _ready() -> void:
	if cam:
		cam.zoom = Global.camera_zoom.clamp(zoom_min, zoom_max)
	_buat_bayangan_pixel()


func _buat_bayangan_pixel() -> void:
	if has_node("PixelShadow"):
		return
	var w: int = 20
	var h: int = 8
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cx: float = (w - 1) * 0.5
	var cy: float = (h - 1) * 0.5
	var rx: float = w * 0.5
	var ry: float = h * 0.5
	for y in range(h):
		for x in range(w):
			var dx: float = (float(x) - cx) / rx
			var dy: float = (float(y) - cy) / ry
			var d: float = dx * dx + dy * dy
			if d <= 0.55:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.42))
			elif d <= 0.95:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.22))
	var bayangan := Sprite2D.new()
	bayangan.name = "PixelShadow"
	bayangan.texture = ImageTexture.create_from_image(img)
	bayangan.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bayangan.position = Vector2(-8.0, 133.0)
	bayangan.scale = Vector2(4.5, 4.5)
	add_child(bayangan)
	move_child(bayangan, 0)

func _physics_process(_delta: float) -> void:
	if Input.is_action_pressed("action"):
		velocity = Vector2.ZERO
		anim.speed_scale = 1.0
		anim.play("action_" + arah_terakhir)
		move_and_slide()
		return

	var direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var sedang_sprint: bool = direction != Vector2.ZERO and Input.is_action_pressed("sprint")
	var pengali: float = sprint_multiplier if sedang_sprint else 1.0
	velocity = direction * speed * pengali
	# Animasi ikut dipercepat saat sprint
	anim.speed_scale = pengali
	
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
