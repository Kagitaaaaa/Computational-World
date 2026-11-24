extends InteractableObject

const TEX_FRAME_OFF: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/world/lift_frame_off.png")
const TEX_FRAME_ON: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/world/lift_frame_on.png")
const TEX_LAMP_RED: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/world/lift_lamp_red.png")
const TEX_LAMP_GREEN: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/world/lift_lamp_green.png")

const TEX_BIG_DOOR_FRAME: Texture2D = preload("res://assets/puzzle/puzzle_lantai_3/world/door_frame.png")
const TEX_BIG_DOOR_LEFT: Texture2D = preload("res://assets/puzzle/puzzle_lantai_3/world/door_panel_left.png")
const TEX_BIG_DOOR_RIGHT: Texture2D = preload("res://assets/puzzle/puzzle_lantai_3/world/door_panel_right.png")
const TEX_BIG_DOOR_INT: Texture2D = preload("res://assets/puzzle/puzzle_lantai_3/world/door_interior.png")
const TEX_BIG_LAMP_RED: Texture2D = preload("res://assets/puzzle/puzzle_lantai_3/world/door_lamp_red.png")
const TEX_BIG_LAMP_GREEN: Texture2D = preload("res://assets/puzzle/puzzle_lantai_3/world/door_lamp_green.png")

const DOOR_LEFT_CLOSED_X: float = -64.0
const DOOR_RIGHT_CLOSED_X: float = 64.0
const DOOR_LEFT_OPEN_X: float = -120.0
const DOOR_RIGHT_OPEN_X: float = 120.0
const DOOR_OPEN_SCALE_X: float = 0.12

@export var always_unlocked: bool = false
@export var use_big_door_style: bool = false
@export_file("*.tscn") var custom_target_scene: String = ""
@export var custom_target_door: String = "Spawn_Masuk"

@onready var interior_sprite: Sprite2D = get_node_or_null("LiftInterior")
@onready var door_left: Sprite2D = get_node_or_null("DoorLeft")
@onready var door_right: Sprite2D = get_node_or_null("DoorRight")
@onready var frame_sprite: Sprite2D = get_node_or_null("LiftFrame")
@onready var indicator_lamp: Sprite2D = get_node_or_null("IndicatorLamp")
@onready var interact_col: CollisionShape2D = get_node_or_null("CollisionShape2D")

var is_unlocked: bool = false
var _sedang_animasi_masuk: bool = false
var _pintu_terbuka_visual: bool = false

func _enter_tree() -> void:
	add_to_group("elevator_door")

func _get_closed_left_x() -> float:
	return -27.0 if use_big_door_style else DOOR_LEFT_CLOSED_X

func _get_closed_right_x() -> float:
	return 27.0 if use_big_door_style else DOOR_RIGHT_CLOSED_X

func _get_open_left_x() -> float:
	return -50.0 if use_big_door_style else DOOR_LEFT_OPEN_X

func _get_open_right_x() -> float:
	return 50.0 if use_big_door_style else DOOR_RIGHT_OPEN_X

func _terapkan_visual_style() -> void:
	if not use_big_door_style:
		prompt_offset = Vector2(0, -158)
		if interior_sprite:
			interior_sprite.position = Vector2(0, 31)
		if door_left:
			door_left.position.y = 31
		if door_right:
			door_right.position.y = 31
		if indicator_lamp:
			indicator_lamp.position = Vector2(0, -126)
			indicator_lamp.scale = Vector2(1.0, 1.0)
		return
	prompt_offset = Vector2(0, -96)
	if interior_sprite:
		interior_sprite.texture = TEX_BIG_DOOR_INT
		interior_sprite.position = Vector2(0, 12)
	if door_left:
		door_left.texture = TEX_BIG_DOOR_LEFT
		door_left.position.y = 12
	if door_right:
		door_right.texture = TEX_BIG_DOOR_RIGHT
		door_right.position.y = 12
	if frame_sprite:
		frame_sprite.texture = TEX_BIG_DOOR_FRAME
	if indicator_lamp:
		indicator_lamp.position = Vector2(0, -67.5)
		indicator_lamp.scale = Vector2(1.0, 1.0)
	if interact_col:
		interact_col.position = Vector2(0, 76)
		var rect_shape := RectangleShape2D.new()
		rect_shape.size = Vector2(118, 72)
		interact_col.shape = rect_shape

func _ready_custom() -> void:
	_terapkan_visual_style()
	if always_unlocked:
		is_unlocked = true
		if indicator_lamp:
			indicator_lamp.texture = TEX_BIG_LAMP_GREEN if use_big_door_style else TEX_LAMP_GREEN
		if frame_sprite:
			frame_sprite.texture = TEX_BIG_DOOR_FRAME if use_big_door_style else TEX_FRAME_ON
		set_prompt_text("[Tekan F]")
		# Pintu lift mulai tertutup dan baru terbuka saat pemain menekan aksi.
		_pintu_terbuka_visual = false
		if door_left:
			door_left.position.x = _get_closed_left_x()
			door_left.scale.x = 1.0
		if door_right:
			door_right.position.x = _get_closed_right_x()
			door_right.scale.x = 1.0
		return
	var mgr := ElevatorManager.get_manager(self)
	var semua_selesai: bool = mgr.is_all_fixed() if mgr else (
		Global.lantai1_power_fixed and Global.lantai1_gear_fixed and Global.lantai1_card_scanned
	)
	set_unlocked(semua_selesai, false)

func set_unlocked(terbuka: bool, mainkan_animasi: bool = true) -> void:
	is_unlocked = terbuka
	if use_big_door_style:
		if indicator_lamp:
			indicator_lamp.texture = TEX_BIG_LAMP_GREEN if terbuka else TEX_BIG_LAMP_RED
		if frame_sprite:
			frame_sprite.texture = TEX_BIG_DOOR_FRAME
	else:
		if indicator_lamp:
			indicator_lamp.texture = TEX_LAMP_GREEN if terbuka else TEX_LAMP_RED
		if frame_sprite:
			frame_sprite.texture = TEX_FRAME_ON if terbuka else TEX_FRAME_OFF
	set_prompt_text("[Tekan F]")

	var open_lx := _get_open_left_x()
	var open_rx := _get_open_right_x()
	var closed_lx := _get_closed_left_x()
	var closed_rx := _get_closed_right_x()

	if terbuka:
		_pintu_terbuka_visual = true
		if mainkan_animasi and door_left and door_right:
			Global.mainkan_sfx_id("door_sliding", -2.0)
			var tw := create_tween().set_parallel(true)
			tw.tween_property(door_left, "position:x", open_lx, 1.05).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(door_left, "scale:x", DOOR_OPEN_SCALE_X, 1.05).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(door_right, "position:x", open_rx, 1.05).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(door_right, "scale:x", DOOR_OPEN_SCALE_X, 1.05).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		else:
			if door_left:
				door_left.position.x = open_lx
				door_left.scale.x = DOOR_OPEN_SCALE_X
			if door_right:
				door_right.position.x = open_rx
				door_right.scale.x = DOOR_OPEN_SCALE_X
	else:
		_pintu_terbuka_visual = false
		if door_left:
			door_left.position.x = closed_lx
			door_left.scale.x = 1.0
		if door_right:
			door_right.position.x = closed_rx
			door_right.scale.x = 1.0

func _on_interact() -> void:
	if _sedang_animasi_masuk or not Global.boleh_interaksi():
		return
	var mgr := ElevatorManager.get_manager(self)
	if is_unlocked:
		_jalankan_sekuens_masuk_lift(mgr)
	elif mgr:
		if not mgr.diagnosis_checked:
			if mgr.has_method("tampilkan_banner_alert"):
				mgr.tampilkan_banner_alert("PINTU TERKUNCI", "CEK DIAGNOSIS", "Periksa Monitor Diagnosis di sebelah kiri pintu terlebih dahulu!")
			else:
				mgr.tampilkan_notifikasi("Periksa Monitor Diagnosis terlebih dahulu!", true)
		else:
			var sisa: int = 3 - mgr.get_completed_count()
			if mgr.has_method("tampilkan_banner_alert"):
				mgr.tampilkan_banner_alert("PINTU", "TERKUNCI", "Masih ada %d tugas belum selesai - Cek Monitor Diagnosis" % sisa)
			else:
				mgr.tampilkan_notifikasi("Pintu Terkunci! Masih ada %d tugas belum selesai." % sisa, true)

func _jalankan_sekuens_masuk_lift(mgr: ElevatorManager) -> void:
	_sedang_animasi_masuk = true
	interaction_enabled = false
	ScoreManager.set_jeda_transisi(true)
	var p: CharacterBody2D = player_di_dekat
	if p == null and get_parent():
		p = get_parent().get_node_or_null("Player") as CharacterBody2D

	if p:
		p.velocity = Vector2.ZERO
		p.set_physics_process(false)

	if not _pintu_terbuka_visual and door_left and door_right:
		Global.mainkan_sfx_id("door_sliding", -2.0)
		var tw_open := create_tween().set_parallel(true)
		tw_open.tween_property(door_left, "position:x", _get_open_left_x(), 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw_open.tween_property(door_left, "scale:x", DOOR_OPEN_SCALE_X, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw_open.tween_property(door_right, "position:x", _get_open_right_x(), 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw_open.tween_property(door_right, "scale:x", DOOR_OPEN_SCALE_X, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		await tw_open.finished
		_pintu_terbuka_visual = true

	if p:
		var p_col := p.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if p_col:
			p_col.disabled = true
		if interior_sprite:
			interior_sprite.z_as_relative = false
			interior_sprite.z_index = 0
		p.z_as_relative = false
		p.z_index = 1
		for front_spr in [door_left, door_right, frame_sprite, indicator_lamp]:
			if front_spr:
				front_spr.z_as_relative = false
				front_spr.z_index = 3

		var anim_spr := p.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if anim_spr:
			anim_spr.speed_scale = 1.0
			anim_spr.play("move_up")

		var base_scale: Vector2 = p.scale
		var walk_dur: float = 0.36 if use_big_door_style else 0.58
		var tw_walk := create_tween().set_parallel(true)
		tw_walk.tween_property(p, "global_position", global_position + Vector2(0.0, 18.0), walk_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw_walk.tween_property(p, "scale", base_scale * 0.90, walk_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await tw_walk.finished

		# Animasi balik badan hanya untuk ruang lift, bukan pintu besar Lantai 1.
		if not use_big_door_style:
			if anim_spr:
				anim_spr.play("idle_down")
			await get_tree().create_timer(0.18).timeout

	if not use_big_door_style and door_left and door_right:
		Global.mainkan_sfx_id("door_sliding", -3.0)
		var tw_close := create_tween().set_parallel(true)
		tw_close.tween_property(door_left, "position:x", _get_closed_left_x(), 0.68).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw_close.tween_property(door_left, "scale:x", 1.0, 0.68).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw_close.tween_property(door_right, "position:x", _get_closed_right_x(), 0.68).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw_close.tween_property(door_right, "scale:x", 1.0, 0.68).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		await tw_close.finished
		Global.mainkan_sfx_id("elevator_move", -1.0)
		await get_tree().create_timer(0.22).timeout

	if mgr:
		mgr.masuk_ke_lift()
	elif custom_target_scene != "":
		Global.transisi_ke_scene(custom_target_scene, custom_target_door, 0.45)
