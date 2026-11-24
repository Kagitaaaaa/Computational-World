extends Node2D

signal door_entered

const TEX_LAMP_RED: Texture2D = preload("res://assets/puzzle/puzzle_lantai_3/world/security_lift_lamp_red.png")
const TEX_LAMP_GREEN: Texture2D = preload("res://assets/puzzle/puzzle_lantai_3/world/security_lift_lamp_green.png")

const DOOR_LEFT_CLOSED_X: float = -57.0
const DOOR_RIGHT_CLOSED_X: float = 57.0
const DOOR_LEFT_OPEN_X: float = -108.0
const DOOR_RIGHT_OPEN_X: float = 108.0
const DOOR_OPEN_SCALE_X: float = 0.12

@export_file("*.tscn") var custom_target_scene: String = ""
@export var custom_target_door: String = "Spawn_Masuk"

@onready var interior_sprite: Sprite2D = get_node_or_null("Visuals/Interior")
@onready var door_left: Sprite2D = get_node_or_null("Visuals/DoorLeft")
@onready var door_right: Sprite2D = get_node_or_null("Visuals/DoorRight")
@onready var frame_sprite: Sprite2D = get_node_or_null("Visuals/DoorFrame")
@onready var lamp: Sprite2D = get_node_or_null("Visuals/IndicatorLamp")
@onready var collider: CollisionShape2D = get_node_or_null("StaticBody2D/CollisionShape2D")
@onready var exit_area: Area2D = get_node_or_null("ExitArea")

var is_open: bool = false
var _sedang_transisi: bool = false
var _player_di_dekat: CharacterBody2D = null
var _prompt_holder: InteractPrompt = null
var _anchor_pos: Vector2 = Vector2(0, -96)

func _ready() -> void:
	if lamp:
		lamp.texture = TEX_LAMP_RED
	if collider:
		collider.disabled = false
	_buat_prompt_ui()
	if exit_area:
		if not exit_area.body_entered.is_connected(_on_exit_body_entered):
			exit_area.body_entered.connect(_on_exit_body_entered)
		if not exit_area.body_exited.is_connected(_on_exit_body_exited):
			exit_area.body_exited.connect(_on_exit_body_exited)

func _buat_prompt_ui() -> void:
	_prompt_holder = InteractPrompt.new()
	_prompt_holder.name = "PromptPintu"
	_prompt_holder.anchor_offset = _anchor_pos
	_prompt_holder.prompt_template = "[Tekan F]"
	_prompt_holder.visible = false
	add_child(_prompt_holder)

func set_unlocked(terbuka: bool, mainkan_animasi: bool = true) -> void:
	if terbuka:
		open_door(mainkan_animasi)
	else:
		is_open = false
		if lamp:
			lamp.texture = TEX_LAMP_RED
		if collider:
			collider.set_deferred("disabled", false)
		if door_left:
			door_left.position.x = DOOR_LEFT_CLOSED_X
			door_left.scale.x = 1.0
		if door_right:
			door_right.position.x = DOOR_RIGHT_CLOSED_X
			door_right.scale.x = 1.0
		if _prompt_holder:
			_prompt_holder.visible = false

func open_door(mainkan_animasi: bool = true) -> void:
	if is_open:
		return
	is_open = true

	if lamp:
		lamp.texture = TEX_LAMP_GREEN
	# Pertahankan collision pintu agar player berhenti di ambang sebelum masuk lewat _masuk_pintu().
	if collider:
		collider.set_deferred("disabled", false)
	if _prompt_holder:
		_prompt_holder.visible = (_player_di_dekat != null) and not _sedang_transisi

	if door_left and door_right:
		if mainkan_animasi:
			Global.mainkan_sfx_id("door_sliding", -2.0)
			var tw := create_tween().set_parallel(true)
			tw.tween_property(door_left, "position:x", DOOR_LEFT_OPEN_X, 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(door_left, "scale:x", DOOR_OPEN_SCALE_X, 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(door_right, "position:x", DOOR_RIGHT_OPEN_X, 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(door_right, "scale:x", DOOR_OPEN_SCALE_X, 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		else:
			door_left.position.x = DOOR_LEFT_OPEN_X
			door_left.scale.x = DOOR_OPEN_SCALE_X
			door_right.position.x = DOOR_RIGHT_OPEN_X
			door_right.scale.x = DOOR_OPEN_SCALE_X

func _on_exit_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D and body.name == "Player":
		_player_di_dekat = body as CharacterBody2D
		if _prompt_holder:
			_prompt_holder.visible = is_open and not _sedang_transisi

func _on_exit_body_exited(body: Node2D) -> void:
	if body == _player_di_dekat:
		_player_di_dekat = null
		if _prompt_holder:
			_prompt_holder.visible = false

func _process(_delta: float) -> void:
	if not is_open or _sedang_transisi or _player_di_dekat == null or not Global.boleh_interaksi():
		return

	if Global.apakah_aksi_ditekan_dunia():
		_masuk_pintu()

func _masuk_pintu() -> void:
	if _sedang_transisi:
		return
	_sedang_transisi = true
	Global.mainkan_sfx_id("interact", -3.0)
	if _prompt_holder:
		_prompt_holder.visible = false
	var p: CharacterBody2D = _player_di_dekat
	if p:
		p.velocity = Vector2.ZERO
		p.set_physics_process(false)
		var p_col := p.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if p_col:
			p_col.disabled = true
		if interior_sprite:
			interior_sprite.z_as_relative = false
			interior_sprite.z_index = 0
		p.z_as_relative = false
		p.z_index = 1
		for front_spr in [door_left, door_right, frame_sprite, lamp]:
			if front_spr:
				front_spr.z_as_relative = false
				front_spr.z_index = 3
		p.arah_terakhir = "up"
		var anim_spr := p.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if anim_spr:
			anim_spr.speed_scale = 1.0
			anim_spr.play("move_up")
		var base_scale: Vector2 = p.scale
		var tw_walk := create_tween().set_parallel(true)
		tw_walk.tween_property(p, "global_position", global_position + Vector2(0.0, 22.0), 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw_walk.tween_property(p, "scale", base_scale * 0.90, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await tw_walk.finished
	door_entered.emit()
	if custom_target_scene != "":
		Global.target_door_name = custom_target_door
		Global.transisi_ke_scene(custom_target_scene, custom_target_door, 0.38)
