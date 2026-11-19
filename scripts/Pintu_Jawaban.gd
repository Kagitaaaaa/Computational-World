extends Area2D

const TEX_BUBBLE: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/ui/prompt_bubble.png")
const TEX_ARROW: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/ui/prompt_arrow.png")
const FONT_PIXEL: FontFile = preload("res://assets/fonts/Pixeltype.ttf")

@onready var label_jawaban: Label = get_node_or_null("Label")
@onready var sprite_pintu: Sprite2D = get_node_or_null("Sprite2D")

var nilai_jawaban: String = ""
var manager_ruangan: Node = null
var player_di_dekat: CharacterBody2D = null
var sedang_dipilih: bool = false
var _prompt_holder: Node2D = null
var _prompt_label: Label = null
var _bob_time: float = 0.0
var _anchor_pos: Vector2 = Vector2.ZERO

func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)

	_posisikan_label_di_tengah_sprite()
	_terapkan_teks_label()
	_buat_prompt_ui()

func _buat_prompt_ui() -> void:
	if sprite_pintu:
		_anchor_pos = sprite_pintu.position + Vector2(0, -108)
	else:
		var col := get_node_or_null("CollisionShape2D") as Node2D
		if col:
			_anchor_pos = col.position + Vector2(0, -64)

	_prompt_holder = Node2D.new()
	_prompt_holder.name = "PromptPintuJawaban"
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

func atur_jawaban(teks: String, manager: Node) -> void:
	nilai_jawaban = teks
	manager_ruangan = manager
	_posisikan_label_di_tengah_sprite()
	_terapkan_teks_label()

func _posisikan_label_di_tengah_sprite() -> void:
	if label_jawaban == null:
		label_jawaban = get_node_or_null("Label")
	if sprite_pintu == null:
		sprite_pintu = get_node_or_null("Sprite2D")
	if label_jawaban and sprite_pintu:
		var ukuran_dasar = sprite_pintu.region_rect.size if sprite_pintu.region_enabled else (sprite_pintu.texture.get_size() if sprite_pintu.texture else Vector2(142.0, 175.0))
		var ukuran_akhir = ukuran_dasar * sprite_pintu.scale
		var setengah = ukuran_akhir * 0.5
		var offset_x_panel := -10.0 if ukuran_dasar.x >= 300.0 else 0.0
		label_jawaban.offset_left = sprite_pintu.position.x + offset_x_panel - setengah.x
		label_jawaban.offset_top = sprite_pintu.position.y - setengah.y
		label_jawaban.offset_right = sprite_pintu.position.x + offset_x_panel + setengah.x
		label_jawaban.offset_bottom = sprite_pintu.position.y + setengah.y
		label_jawaban.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label_jawaban.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

func _terapkan_teks_label() -> void:
	if label_jawaban == null:
		label_jawaban = get_node_or_null("Label")
	if label_jawaban:
		label_jawaban.text = nilai_jawaban

func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D and body.name == "Player":
		player_di_dekat = body
		if _prompt_holder:
			_prompt_holder.visible = true
		print("[PINTU] Di depan %s (Pilihan Jawaban: %s). Tekan [F] untuk masuk." % [name, nilai_jawaban])

func _on_body_exited(body: Node2D) -> void:
	if body == player_di_dekat:
		player_di_dekat = null
		if _prompt_holder:
			_prompt_holder.visible = false
		print("[PINTU] Menjauh dari %s." % name)

func _process(delta: float) -> void:
	if _prompt_holder and _prompt_holder.visible:
		_bob_time += delta * 5.0
		_prompt_holder.position = _anchor_pos + Vector2(0, sin(_bob_time) * 3.0)

	if player_di_dekat != null and not sedang_dipilih and Global.boleh_interaksi():
		if Input.is_action_just_pressed("action"):
			_pilih_pintu_ini()

func _pilih_pintu_ini() -> void:
	if sedang_dipilih:
		return
	sedang_dipilih = true
	ScoreManager.picu_mulai_waktu_stage("PintuJawaban")
	Global.mainkan_sfx_id("door_open", -1.0)
	if _prompt_holder:
		_prompt_holder.visible = false

	if player_di_dekat:
		player_di_dekat.velocity = Vector2.ZERO
		player_di_dekat.set_physics_process(false)
		player_di_dekat.arah_terakhir = "up"
		if player_di_dekat.has_node("AnimatedSprite2D"):
			player_di_dekat.get_node("AnimatedSprite2D").play("move_up")

	await get_tree().create_timer(0.01).timeout
	ScoreManager.set_jeda_transisi(true)
	await get_tree().create_timer(0.39).timeout

	if manager_ruangan and manager_ruangan.has_method("periksa_jawaban"):
		manager_ruangan.periksa_jawaban(nilai_jawaban, self)
	else:
		ScoreManager.set_jeda_transisi(false)
		push_warning("Manager ruangan tidak ditemukan untuk memeriksa jawaban pada " + name)
		if player_di_dekat:
			player_di_dekat.set_physics_process(true)
		sedang_dipilih = false
