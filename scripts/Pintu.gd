extends Area2D

const TEX_BUBBLE: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/ui/prompt_bubble.png")
const TEX_ARROW: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/ui/prompt_arrow.png")
const FONT_PIXEL: FontFile = preload("res://assets/fonts/Pixeltype.ttf")

@export_file("*.tscn") var target_scene: String
@export var target_door_name: String = ""

@export var terkunci: bool = false
@export var pesan_terkunci: String = "Pintu terkunci! Selesaikan task lain terlebih dahulu."

var player_di_dekat: CharacterBody2D = null
var sedang_masuk: bool = false
var _prompt_holder: Node2D = null
var _prompt_label: Label = null
var _bob_time: float = 0.0
var _anchor_pos: Vector2 = Vector2.ZERO

func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)
	_buat_prompt_ui()

func _buat_prompt_ui() -> void:
	var col := get_node_or_null("CollisionShape2D") as Node2D
	var spr := get_node_or_null("Sprite2D") as Node2D
	if spr:
		_anchor_pos = spr.position + Vector2(0, -108)
	elif col:
		_anchor_pos = col.position + Vector2(0, -64)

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
	lbl.text = Global.format_prompt_aksi()
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.position = Vector2(-56, -21)
	lbl.size = Vector2(112, 26)
	lbl.add_theme_font_override("font", FONT_PIXEL)
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", Color(0.92, 0.98, 1.0, 1.0))
	_prompt_holder.add_child(lbl)
	_prompt_label = lbl
	if Global.has_signal("kontrol_berubah") and not Global.kontrol_berubah.is_connected(_segarkan_prompt):
		Global.kontrol_berubah.connect(_segarkan_prompt)

func _segarkan_prompt() -> void:
	if _prompt_label:
		_prompt_label.text = Global.format_prompt_aksi()

func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D and body.name == "Player":
		player_di_dekat = body
		if _prompt_holder:
			_prompt_holder.visible = true
		print("Di depan pintu. Tekan [F] untuk masuk.")

func _on_body_exited(body: Node2D) -> void:
	if body == player_di_dekat:
		player_di_dekat = null
		if _prompt_holder:
			_prompt_holder.visible = false
		print("Menjauh dari pintu.")

func _process(delta: float) -> void:
	if _prompt_holder and _prompt_holder.visible:
		_bob_time += delta * 5.0
		_prompt_holder.position = _anchor_pos + Vector2(0, sin(_bob_time) * 3.0)

	if player_di_dekat != null and not sedang_masuk and Global.boleh_interaksi():
		if Input.is_action_just_pressed("action"):
			masuk_pintu()

func masuk_pintu() -> void:
	if terkunci:
		Global.mainkan_sfx_id("scanner_denied", -2.0)
		print(pesan_terkunci)
		return

	if target_scene == "":
		push_warning("Peringatan: target_scene belum diisi pada Inspector pintu: " + name)
		return

	Global.mainkan_sfx_id("door_open", -1.0)
	sedang_masuk = true
	if _prompt_holder:
		_prompt_holder.visible = false
	var emgr := get_tree().get_first_node_in_group("elevator_manager")
	if emgr and emgr.has_method("sembunyikan_banner_langsung"):
		emgr.sembunyikan_banner_langsung()
	player_di_dekat.velocity = Vector2.ZERO
	player_di_dekat.set_physics_process(false)

	var arah_pintu: String = "down" if global_position.y > player_di_dekat.global_position.y + 12.0 else "up"
	player_di_dekat.arah_terakhir = arah_pintu
	if player_di_dekat.has_node("AnimatedSprite2D"):
		player_di_dekat.get_node("AnimatedSprite2D").play("move_" + arah_pintu)

	Global.target_door_name = target_door_name
	await Global.transisi_ke_scene(target_scene, target_door_name, 0.35)
