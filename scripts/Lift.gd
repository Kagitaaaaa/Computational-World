extends InteractableObject
## Objek Lift Utama (mendukung Lantai 1, Lantai 2, dan seterusnya).
##
## Fitur:
## - Gaya visual pintu sci-fi metalik silver-cyan selaras dengan pintu di semua lantai.
## - Saat terbuka dan pemain menekan [F]:
##   1. Pemain berjalan masuk ke dalam kabin lift.
##   2. Pintu lift kiri & kanan tertutup kembali di depan pemain.
##   3. Layar fade out menuju tingkat kesulitan / lantai berikutnya.

const TEX_FRAME_OFF: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/world/lift_frame_off.png")
const TEX_FRAME_ON: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/world/lift_frame_on.png")
const TEX_LAMP_RED: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/world/lift_lamp_red.png")
const TEX_LAMP_GREEN: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/world/lift_lamp_green.png")

const DOOR_LEFT_CLOSED_X: float = -25.0
const DOOR_RIGHT_CLOSED_X: float = 25.0
const DOOR_LEFT_OPEN_X: float = -47.0
const DOOR_RIGHT_OPEN_X: float = 47.0
const DOOR_OPEN_SCALE_X: float = 0.12

@export var always_unlocked: bool = false
@export_file("*.tscn") var custom_target_scene: String = ""
@export var custom_target_door: String = "Spawn_Masuk"

@onready var interior_sprite: Sprite2D = get_node_or_null("LiftInterior")
@onready var door_left: Sprite2D = get_node_or_null("DoorLeft")
@onready var door_right: Sprite2D = get_node_or_null("DoorRight")
@onready var frame_sprite: Sprite2D = get_node_or_null("LiftFrame")
@onready var indicator_lamp: Sprite2D = get_node_or_null("IndicatorLamp")

var is_unlocked: bool = false
var _sedang_animasi_masuk: bool = false

func _enter_tree() -> void:
	add_to_group("elevator_door")

func _ready_custom() -> void:
	if always_unlocked:
		set_unlocked(true, false)
		return
	var mgr := ElevatorManager.get_manager(self)
	var semua_selesai: bool = mgr.is_all_fixed() if mgr else (
		Global.lantai1_power_fixed and Global.lantai1_gear_fixed and Global.lantai1_card_scanned
	)
	if semua_selesai:
		set_unlocked(true, false)
	else:
		set_unlocked(false, false)

func set_unlocked(terbuka: bool, mainkan_animasi: bool = true) -> void:
	is_unlocked = terbuka
	if indicator_lamp:
		indicator_lamp.texture = TEX_LAMP_GREEN if terbuka else TEX_LAMP_RED
	if frame_sprite:
		frame_sprite.texture = TEX_FRAME_ON if terbuka else TEX_FRAME_OFF
	
	if terbuka:
		set_prompt_text("[Tekan F]")
		if mainkan_animasi and door_left and door_right:
			var tw := create_tween().set_parallel(true)
			tw.tween_property(
				door_left, "position:x",
				DOOR_LEFT_OPEN_X, 1.05
			).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(
				door_left, "scale:x",
				DOOR_OPEN_SCALE_X, 1.05
			).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(
				door_right, "position:x",
				DOOR_RIGHT_OPEN_X, 1.05
			).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(
				door_right, "scale:x",
				DOOR_OPEN_SCALE_X, 1.05
			).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			if indicator_lamp:
				tw.tween_property(indicator_lamp, "scale", Vector2(1.35, 1.35), 0.25)
				tw.chain().tween_property(indicator_lamp, "scale", Vector2(1.15, 1.15), 0.25)
		else:
			if door_left:
				door_left.position.x = DOOR_LEFT_OPEN_X
				door_left.scale.x = DOOR_OPEN_SCALE_X
			if door_right:
				door_right.position.x = DOOR_RIGHT_OPEN_X
				door_right.scale.x = DOOR_OPEN_SCALE_X
	else:
		set_prompt_text("[Tekan F]")
		if door_left:
			door_left.position.x = DOOR_LEFT_CLOSED_X
			door_left.scale.x = 1.0
		if door_right:
			door_right.position.x = DOOR_RIGHT_CLOSED_X
			door_right.scale.x = 1.0

func _on_interact() -> void:
	if _sedang_animasi_masuk:
		return
	var mgr := ElevatorManager.get_manager(self)
	if is_unlocked:
		_jalankan_sekuens_masuk_lift(mgr)
	else:
		if mgr:
			var sisa: int = 3 - mgr.get_completed_count()
			mgr.tampilkan_notifikasi(
				"[!] Lift Mati Total! Masih ada %d tugas belum selesai. Cek Monitor Diagnosis di kiri Lift!" % sisa,
				true
			)

func _jalankan_sekuens_masuk_lift(mgr: ElevatorManager) -> void:
	_sedang_animasi_masuk = true
	interaction_enabled = false
	var p: CharacterBody2D = player_di_dekat
	if p == null and get_parent():
		p = get_parent().get_node_or_null("Player") as CharacterBody2D
	
	if p:
		p.velocity = Vector2.ZERO
		p.set_physics_process(false)
		# Nonaktifkan collision pemain sementara agar bisa masuk ke dalam kabin lift dengan mulus
		var p_col := p.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if p_col:
			p_col.disabled = true
		
		# Atur z_index agar pemain berada di DEPAN interior kabin tetapi di BELAKANG daun pintu lift & kusen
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
		
		var target_pos_in_cabin: Vector2 = global_position + Vector2(0.0, 12.0)
		var base_scale: Vector2 = p.scale
		var tw_walk := create_tween().set_parallel(true)
		tw_walk.tween_property(p, "global_position", target_pos_in_cabin, 0.58).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw_walk.tween_property(p, "scale", base_scale * 0.90, 0.58).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await tw_walk.finished
		
		if anim_spr:
			anim_spr.play("idle_down")
		await get_tree().create_timer(0.18).timeout
	
	# Animasi Pintu Lift Tertutup
	if door_left and door_right:
		var tw_close := create_tween().set_parallel(true)
		tw_close.tween_property(
			door_left, "position:x",
			DOOR_LEFT_CLOSED_X, 0.68
		).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw_close.tween_property(
			door_left, "scale:x",
			1.0, 0.68
		).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw_close.tween_property(
			door_right, "position:x",
			DOOR_RIGHT_CLOSED_X, 0.68
		).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw_close.tween_property(
			door_right, "scale:x",
			1.0, 0.68
		).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		await tw_close.finished
	
	await get_tree().create_timer(0.22).timeout
	
	# Fade out menuju lantai / tingkat kesulitan berikutnya
	if mgr:
		mgr.masuk_ke_lift()
	elif custom_target_scene != "":
		Global.transisi_ke_scene(custom_target_scene, custom_target_door, 0.45)
