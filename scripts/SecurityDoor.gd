extends Node2D

signal door_entered

const TEX_LAMP_RED: Texture2D = preload("res://assets/puzzle/puzzle_lantai_3/world/door_lamp_red.png")
const TEX_LAMP_GREEN: Texture2D = preload("res://assets/puzzle/puzzle_lantai_3/world/door_lamp_green.png")
const TEX_BUBBLE: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/ui/prompt_bubble.png")
const TEX_ARROW: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/ui/prompt_arrow.png")
const FONT_PIXEL: FontFile = preload("res://assets/fonts/Pixeltype.ttf")

@export_file("*.tscn") var custom_target_scene: String = ""
@export var custom_target_door: String = "Spawn_Masuk"

@onready var interior_sprite: Sprite2D = get_node_or_null("Interior")
@onready var door_left: Sprite2D = get_node_or_null("DoorLeft")
@onready var door_right: Sprite2D = get_node_or_null("DoorRight")
@onready var frame_sprite: Sprite2D = get_node_or_null("DoorFrame")
@onready var lamp: Sprite2D = get_node_or_null("IndicatorLamp")
@onready var collider: CollisionShape2D = get_node_or_null("StaticBody2D/CollisionShape2D")
@onready var exit_area: Area2D = get_node_or_null("ExitArea")

var is_open: bool = false
var _sedang_transisi: bool = false
var _player_di_dekat: CharacterBody2D = null
var _prompt_holder: Node2D = null
var _bob_time: float = 0.0
var _anchor_pos: Vector2 = Vector2(0, -92)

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
	_prompt_holder = Node2D.new()
	_prompt_holder.name = "PromptPintu"
	_prompt_holder.position = _anchor_pos
	_prompt_holder.z_index = 25
	_prompt_holder.visible = false
	add_child(_prompt_holder)

	var badge := Sprite2D.new()
	badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	badge.texture = TEX_BUBBLE
	badge.position = Vector2(0, -10)
	_prompt_holder.add_child(badge)

	var arrow := Sprite2D.new()
	arrow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	arrow.texture = TEX_ARROW
	arrow.position = Vector2(0, 8)
	_prompt_holder.add_child(arrow)

	var lbl := Label.new()
	lbl.text = "[Tekan F]"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.position = Vector2(-56, -21)
	lbl.size = Vector2(112, 26)
	lbl.add_theme_font_override("font", FONT_PIXEL)
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", Color(0.92, 0.98, 1.0, 1.0))
	_prompt_holder.add_child(lbl)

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
			door_left.position.x = -27.0
			door_left.scale.x = 1.0
		if door_right:
			door_right.position.x = 27.0
			door_right.scale.x = 1.0
		if _prompt_holder:
			_prompt_holder.visible = false

func open_door(mainkan_animasi: bool = true) -> void:
	if is_open:
		return
	is_open = true

	if lamp:
		lamp.texture = TEX_LAMP_GREEN
	if collider:
		collider.set_deferred("disabled", true)
	if _prompt_holder:
		_prompt_holder.visible = (_player_di_dekat != null) and not _sedang_transisi

	if door_left and door_right:
		if mainkan_animasi:
			Global.mainkan_sfx_id("door_sliding", -2.0)
			var tw := create_tween().set_parallel(true)
			tw.tween_property(door_left, "position:x", -50.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(door_left, "scale:x", 0.15, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(door_right, "position:x", 50.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(door_right, "scale:x", 0.15, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		else:
			door_left.position.x = -50.0
			door_left.scale.x = 0.15
			door_right.position.x = 50.0
			door_right.scale.x = 0.15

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

func _process(delta: float) -> void:
	if _prompt_holder and _prompt_holder.visible:
		_bob_time += delta * 5.0
		_prompt_holder.position = _anchor_pos + Vector2(0, sin(_bob_time) * 3.0)

	if not is_open or _sedang_transisi or _player_di_dekat == null or not Global.boleh_interaksi():
		return

	if Input.is_action_just_pressed("action"):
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
		tw_walk.tween_property(p, "global_position", global_position + Vector2(0.0, 22.0), 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw_walk.tween_property(p, "scale", base_scale * 0.90, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await tw_walk.finished
	door_entered.emit()
	if custom_target_scene != "":
		Global.target_door_name = custom_target_door
		Global.transisi_ke_scene(custom_target_scene, custom_target_door, 0.38)
