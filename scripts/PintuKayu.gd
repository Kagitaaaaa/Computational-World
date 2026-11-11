extends Node2D

signal door_entered

const TEX_BUBBLE: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/ui/prompt_bubble.png")
const TEX_ARROW: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/ui/prompt_arrow.png")
const FONT_PIXEL: FontFile = preload("res://assets/fonts/Pixeltype.ttf")

@export_file("*.tscn") var custom_target_scene: String = ""
@export var custom_target_door: String = "Spawn_Masuk"

@onready var sprite_pintu: Sprite2D = get_node_or_null("Sprite2D")
@onready var collider: CollisionShape2D = get_node_or_null("StaticBody2D/CollisionShape2D")
@onready var exit_area: Area2D = get_node_or_null("ExitArea")

var is_open: bool = false
var _sedang_transisi: bool = false
var _player_di_dekat: CharacterBody2D = null
var _prompt_holder: Node2D = null
var _bob_time: float = 0.0
var _anchor_pos: Vector2 = Vector2(0, -96)

func _ready() -> void:
	if sprite_pintu:
		sprite_pintu.hframes = 2
		sprite_pintu.vframes = 1
		sprite_pintu.frame = 0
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
	_prompt_holder.name = "PromptPintuKayu"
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

func set_unlocked(terbuka: bool, _mainkan_animasi: bool = true) -> void:
	is_open = terbuka
	if sprite_pintu:
		sprite_pintu.frame = 1 if terbuka else 0
	if collider:
		collider.set_deferred("disabled", terbuka)
	if _prompt_holder:
		_prompt_holder.visible = terbuka and (_player_di_dekat != null) and not _sedang_transisi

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

	if not is_open or _sedang_transisi or _player_di_dekat == null:
		return

	if Input.is_action_just_pressed("action") or _player_di_dekat.global_position.y <= global_position.y + 56.0:
		_masuk_pintu()

func _masuk_pintu() -> void:
	if _sedang_transisi:
		return
	_sedang_transisi = true
	if _prompt_holder:
		_prompt_holder.visible = false
	door_entered.emit()
	if custom_target_scene != "":
		Global.target_door_name = custom_target_door
		Global.transisi_ke_scene(custom_target_scene, custom_target_door, 0.38)

