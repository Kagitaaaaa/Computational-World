class_name InteractableObject
extends Area2D
## Base class modular untuk seluruh objek interaktif 2D Top-Down (Area2D).
##
## Menampilkan indikator "[Tekan F]" saat karakter pemain (CharacterBody2D)
## masuk ke area interaksi, dan memanggil `_on_interact()` ketika tombol F ditekan.

@export var prompt_text: String = "[Tekan F]"
@export var prompt_offset: Vector2 = Vector2(0, -64)
@export var auto_y_sort: bool = true
@export var y_sort_baseline_offset: float = 28.0
@export var interaction_enabled: bool = true:
	set(value):
		interaction_enabled = value
		_perbarui_visibilitas_prompt()

var player_di_dekat: CharacterBody2D = null
var sedang_membuka_ui: bool = false

var _prompt_root: Node2D = null
var _prompt_label: Label = null
var _waktu_anim: float = 0.0

func _ready() -> void:
	if not body_entered.is_connected(_on_area_body_entered):
		body_entered.connect(_on_area_body_entered)
	if not body_exited.is_connected(_on_area_body_exited):
		body_exited.connect(_on_area_body_exited)
	_buat_indikator_prompt()
	_perbarui_visibilitas_prompt()
	_ready_custom()

## Override di subclass bila memerlukan inisialisasi tambahan pada _ready().
func _ready_custom() -> void:
	pass

## Override di subclass untuk menangani aksi ketika tombol [F] ditekan.
func _on_interact() -> void:
	pass

## Override di subclass bila pop-up UI perlu ditutup saat menekan [F] / [ESC].
func _tutup_popup_aktif() -> void:
	pass

func set_prompt_text(teks_baru: String) -> void:
	prompt_text = teks_baru
	if _prompt_label:
		_prompt_label.text = prompt_text

func _buat_indikator_prompt() -> void:
	if has_node("PromptIndicator"):
		get_node("PromptIndicator").queue_free()
	
	_prompt_root = Node2D.new()
	_prompt_root.name = "PromptIndicator"
	_prompt_root.position = prompt_offset
	_prompt_root.z_index = 25
	add_child(_prompt_root)
	
	var tex_bubble: Texture2D = load("res://assets/puzzle/puzzle_lantai_1/ui/prompt_bubble.png")
	var tex_arrow: Texture2D = load("res://assets/puzzle/puzzle_lantai_1/ui/prompt_arrow.png")
	var font_pixel: Font = load("res://assets/fonts/Pixeltype.ttf")
	
	if tex_bubble:
		var badge := Sprite2D.new()
		badge.name = "Bubble"
		badge.texture = tex_bubble
		badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		badge.position = Vector2(0, -10)
		_prompt_root.add_child(badge)
	
	if tex_arrow:
		var arrow := Sprite2D.new()
		arrow.name = "Arrow"
		arrow.texture = tex_arrow
		arrow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		arrow.position = Vector2(0, 8)
		_prompt_root.add_child(arrow)
	
	_prompt_label = Label.new()
	_prompt_label.name = "PromptLabel"
	_prompt_label.text = prompt_text
	if font_pixel:
		_prompt_label.add_theme_font_override("font", font_pixel)
	_prompt_label.add_theme_font_size_override("font_size", 22)
	_prompt_label.add_theme_color_override("font_color", Color(0.92, 0.98, 1.0, 1.0))
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_label.position = Vector2(-56, -21)
	_prompt_label.size = Vector2(112, 26)
	_prompt_root.add_child(_prompt_label)

func _on_area_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D and body.name == "Player":
		player_di_dekat = body as CharacterBody2D
		_perbarui_visibilitas_prompt()

func _on_area_body_exited(body: Node2D) -> void:
	if body == player_di_dekat:
		if sedang_membuka_ui:
			_tutup_popup_aktif()
		player_di_dekat = null
		_perbarui_visibilitas_prompt()

func _perbarui_visibilitas_prompt() -> void:
	if _prompt_root:
		_prompt_root.visible = interaction_enabled and (player_di_dekat != null) and (not sedang_membuka_ui)

func set_player_frozen(bekukan: bool) -> void:
	sedang_membuka_ui = bekukan
	_perbarui_visibilitas_prompt()
	if player_di_dekat:
		if bekukan:
			player_di_dekat.velocity = Vector2.ZERO
			player_di_dekat.set_physics_process(false)
			if player_di_dekat.has_node("AnimatedSprite2D") and "arah_terakhir" in player_di_dekat:
				player_di_dekat.get_node("AnimatedSprite2D").play("idle_" + str(player_di_dekat.get("arah_terakhir")))
		else:
			player_di_dekat.set_physics_process(true)

func _perbarui_y_sort() -> void:
	if not auto_y_sort:
		return
	var p: CharacterBody2D = player_di_dekat
	if p == null and get_parent():
		p = get_parent().get_node_or_null("Player") as CharacterBody2D
	if p:
		var y_kaki_player: float = p.global_position.y + (105.0 * p.scale.y)
		var y_alas_objek: float = global_position.y + (y_sort_baseline_offset * scale.y)
		z_index = 2 if y_kaki_player < y_alas_objek else 0

func _process(delta: float) -> void:
	_perbarui_y_sort()
	
	if _prompt_root and _prompt_root.visible:
		_waktu_anim += delta * 5.0
		_prompt_root.position = prompt_offset + Vector2(0.0, sin(_waktu_anim) * 3.0)
	
	if player_di_dekat == null or not interaction_enabled:
		return
	
	if Input.is_action_just_pressed("action"):
		if sedang_membuka_ui:
			_tutup_popup_aktif()
		else:
			_on_interact()
	elif sedang_membuka_ui and Input.is_action_just_pressed("ui_cancel"):
		_tutup_popup_aktif()
