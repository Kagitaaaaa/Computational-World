extends CharacterBody2D

const FOOTSTEP_CLIPS: Array[AudioStream] = [
	preload("res://assets/audio/sfx/player/sfx_footstep_01.wav"),
	preload("res://assets/audio/sfx/player/sfx_footstep_02.wav"),
	preload("res://assets/audio/sfx/player/sfx_footstep_03.wav"),
	preload("res://assets/audio/sfx/player/sfx_footstep_04.wav"),
]

@export var speed: float = 300.0
## Pengali kecepatan jalan & animasi saat Shift (sprint) ditahan.
@export var sprint_multiplier: float = 1.8
@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var cam: Camera2D = $Camera2D

var arah_terakhir: String = "down"
var is_sitting: bool = false

var zoom_min: Vector2 = Vector2(0.6, 0.6)
var zoom_max: Vector2 = Vector2(1.5, 1.5)
var zoom_speed: Vector2 = Vector2(0.1, 0.1)

var _footstep_player: AudioStreamPlayer = null
var _footstep_timer: float = 0.02

func _ready() -> void:
	if cam:
		cam.zoom = Global.camera_zoom.clamp(zoom_min, zoom_max)
	_buat_bayangan_pixel()
	_siapkan_footstep_player()

func _siapkan_footstep_player() -> void:
	if _footstep_player != null:
		return
	var rnd := AudioStreamRandomizer.new()
	for s in FOOTSTEP_CLIPS:
		rnd.add_stream(-1, s)
	rnd.random_pitch_semitones = 0.4
	rnd.random_volume_offset_db = 0.8

	_footstep_player = AudioStreamPlayer.new()
	_footstep_player.name = "FootstepPlayer"
	_footstep_player.bus = &"SFX"
	_footstep_player.volume_db = -5.5
	_footstep_player.max_polyphony = 4
	_footstep_player.stream = rnd
	add_child(_footstep_player)


func mulai_duduk(arah: String = "right") -> void:
	is_sitting = true
	arah_terakhir = arah
	velocity = Vector2.ZERO
	set_physics_process(false)
	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col:
		col.set_deferred("disabled", true)
	if anim:
		anim.speed_scale = 1.0
		var sit_anim: String = "sit_" + arah
		if anim.sprite_frames and anim.sprite_frames.has_animation(sit_anim):
			anim.play(sit_anim)
		else:
			anim.play("idle_" + arah)


func berdiri_dari_duduk(arah: String = "right") -> void:
	is_sitting = false
	arah_terakhir = arah
	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col:
		col.set_deferred("disabled", false)
	if anim:
		anim.speed_scale = 1.0
		anim.play("idle_" + arah)
	set_physics_process(true)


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

func _process(delta: float) -> void:
	if is_physics_processing():
		return
	if anim and anim.is_playing() and String(anim.animation).begins_with("move_"):
		_footstep_timer -= delta
		if _footstep_timer <= 0.0:
			if _footstep_player:
				_footstep_player.volume_db = -5.5
				_footstep_player.pitch_scale = 1.0
				_footstep_player.play()
			_footstep_timer = 0.36
	else:
		_footstep_timer = 0.02

func _physics_process(delta: float) -> void:
	if is_sitting:
		velocity = Vector2.ZERO
		anim.speed_scale = 1.0
		_footstep_timer = 0.02
		var sit_anim: String = "sit_" + arah_terakhir
		if anim.sprite_frames and anim.sprite_frames.has_animation(sit_anim):
			anim.play(sit_anim)
		return

	if Input.is_action_pressed("action") and not (Global.apakah_tombol_mouse_kiri("action") and Global.apakah_klik_ui_hud_atau_tombol()):
		velocity = Vector2.ZERO
		anim.speed_scale = 1.0
		_footstep_timer = 0.02
		anim.play("action_" + arah_terakhir)
		move_and_slide()
		return

	var direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var sedang_sprint: bool = direction != Vector2.ZERO and Input.is_action_pressed("sprint")
	var pengali: float = sprint_multiplier if sedang_sprint else 1.0
	velocity = direction * speed * pengali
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
		_footstep_timer -= delta
		if _footstep_timer <= 0.0:
			if _footstep_player:
				_footstep_player.volume_db = -4.0 if sedang_sprint else -5.5
				_footstep_player.pitch_scale = 1.06 if sedang_sprint else 1.0
				_footstep_player.play()
			_footstep_timer = 0.21 if sedang_sprint else 0.36
	else:
		anim.play("idle_" + arah_terakhir)
		_footstep_timer = 0.02
	
	move_and_slide()

func _ubah_zoom(delta_zoom: Vector2) -> void:
	if Global.sedang_cutscene:
		return
	if cam:
		cam.zoom = (cam.zoom + delta_zoom).clamp(zoom_min, zoom_max)
		Global.camera_zoom = cam.zoom

func _unhandled_input(event: InputEvent) -> void:
	if Global.sedang_cutscene or Global.apakah_dialog_aktif():
		return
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
