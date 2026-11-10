extends Area2D

@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var detail_ui: CanvasLayer = $hologram_detail
@onready var label_judul: Label = $hologram_detail/Label_Judul
@onready var label_deret: Label = $hologram_detail/Label_Deret
@onready var label_petunjuk: Label = get_node_or_null("hologram_detail/Label_Petunjuk")

var player_node: CharacterBody2D = null
var player_di_dekat: CharacterBody2D = null
var sedang_dibuka: bool = false
var teks_judul: String = ""
var teks_deret: String = ""
var teks_hint: String = ""
var hint_sudah_tampil: bool = false
var _bayangan: Sprite2D = null
var _waktu_denyut: float = 0.0

func _ready() -> void:
	if anim_sprite and anim_sprite.sprite_frames and anim_sprite.sprite_frames.has_animation("idle_animation"):
		anim_sprite.play("idle_animation")

	if detail_ui:
		detail_ui.add_to_group("ui_popup_interaksi")
		detail_ui.visible = false

	if get_parent():
		player_node = get_parent().get_node_or_null("Player") as CharacterBody2D

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)

	_buat_bayangan_pixel()
	_terapkan_gaya_menyala_ui()
	_perbarui_tampilan_label()

func _buat_bayangan_pixel() -> void:
	if has_node("PixelShadow"):
		_bayangan = get_node("PixelShadow") as Sprite2D
		return
	var w: int = 26
	var h: int = 10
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
			if d <= 0.38:
				img.set_pixel(x, y, Color(0.02, 0.08, 0.16, 0.52))
			elif d <= 0.72:
				img.set_pixel(x, y, Color(0.0, 0.45, 0.85, 0.34))
			elif d <= 0.98:
				img.set_pixel(x, y, Color(0.1, 0.75, 1.0, 0.18))
	_bayangan = Sprite2D.new()
	_bayangan.name = "PixelShadow"
	_bayangan.texture = ImageTexture.create_from_image(img)
	_bayangan.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bayangan.position = Vector2(-12.0, 152.0)
	_bayangan.scale = Vector2(9.5, 9.5)
	add_child(_bayangan)
	move_child(_bayangan, 0)

func _terapkan_gaya_menyala_ui() -> void:
	if label_judul:
		label_judul.add_theme_color_override("font_color", Color(0.88, 0.99, 1.0, 1.0))
		label_judul.add_theme_color_override("font_outline_color", Color(0.02, 0.35, 0.55, 1.0))
		label_judul.add_theme_color_override("font_shadow_color", Color(0.0, 0.85, 1.0, 0.8))
		label_judul.add_theme_constant_override("outline_size", 5)
		label_judul.add_theme_constant_override("shadow_outline_size", 12)
		label_judul.add_theme_constant_override("shadow_offset_x", 0)
		label_judul.add_theme_constant_override("shadow_offset_y", 0)
	if label_deret:
		label_deret.add_theme_color_override("font_color", Color(0.92, 1.0, 1.0, 1.0))
		label_deret.add_theme_color_override("font_outline_color", Color(0.02, 0.32, 0.52, 1.0))
		label_deret.add_theme_color_override("font_shadow_color", Color(0.05, 0.85, 1.0, 0.75))
		label_deret.add_theme_constant_override("outline_size", 4)
		label_deret.add_theme_constant_override("shadow_outline_size", 10)
		label_deret.add_theme_constant_override("shadow_offset_x", 0)
		label_deret.add_theme_constant_override("shadow_offset_y", 0)
	if label_petunjuk:
		label_petunjuk.add_theme_color_override("font_color", Color(0.75, 0.96, 1.0, 1.0))
		label_petunjuk.add_theme_color_override("font_outline_color", Color(0.02, 0.28, 0.45, 1.0))
		label_petunjuk.add_theme_color_override("font_shadow_color", Color(0.0, 0.8, 1.0, 0.65))
		label_petunjuk.add_theme_constant_override("outline_size", 3)
		label_petunjuk.add_theme_constant_override("shadow_outline_size", 8)
		label_petunjuk.add_theme_constant_override("shadow_offset_x", 0)
		label_petunjuk.add_theme_constant_override("shadow_offset_y", 0)

func atur_soal(judul: String, deret: String, hint: String = "") -> void:
	teks_judul = judul
	teks_deret = deret
	teks_hint = hint
	_perbarui_tampilan_label()

func _perbarui_tampilan_label() -> void:
	if label_judul and teks_judul != "":
		label_judul.text = teks_judul
	if label_deret:
		if hint_sudah_tampil and teks_hint != "":
			label_deret.text = teks_deret + "\n\n[CLUE]: " + teks_hint
		else:
			label_deret.text = teks_deret
	if label_petunjuk:
		if not hint_sudah_tampil and teks_hint != "":
			label_petunjuk.text = "Tekan [F] Tutup   |   Tekan [H] Gunakan Clue"
		else:
			label_petunjuk.text = "Tekan [F] untuk menutup hologram"

func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D and body.name == "Player":
		player_node = body
		player_di_dekat = body
		print("[HOLOGRAM] Di dekat Hologram. Tekan [F] untuk melihat deret pola.")

func _on_body_exited(body: Node2D) -> void:
	if body == player_di_dekat:
		if sedang_dibuka:
			tutup_hologram()
		player_di_dekat = null
		print("[HOLOGRAM] Menjauh dari Hologram.")

func _perbarui_urutan_layer() -> void:
	if player_node == null and get_parent():
		player_node = get_parent().get_node_or_null("Player") as CharacterBody2D
	if player_node:
		var y_kaki_player = player_node.global_position.y + (105.0 * player_node.scale.y)
		var y_alas_hologram = global_position.y + (135.0 * scale.y)
		z_index = 2 if y_kaki_player < y_alas_hologram else 0

func _process(delta: float) -> void:
	_perbarui_urutan_layer()
	if _bayangan:
		_waktu_denyut += delta * 3.5
		var p: float = 0.92 + 0.12 * sin(_waktu_denyut)
		_bayangan.modulate = Color(p, p, 1.0, p)

	if player_di_dekat == null:
		return

	if Input.is_action_just_pressed("action"):
		if sedang_dibuka:
			tutup_hologram()
		else:
			buka_hologram()
	elif sedang_dibuka and Input.is_key_pressed(KEY_H) and not hint_sudah_tampil:
		if ScoreManager.gunakan_clue():
			hint_sudah_tampil = true
			_perbarui_tampilan_label()
			print("[HOLOGRAM] Clue ditampilkan: " + teks_hint)

func _input(event: InputEvent) -> void:
	if not sedang_dibuka:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		tutup_hologram()

func buka_hologram() -> void:
	sedang_dibuka = true
	if detail_ui:
		detail_ui.visible = true
	if player_di_dekat:
		player_di_dekat.velocity = Vector2.ZERO
		player_di_dekat.set_physics_process(false)
		if player_di_dekat.has_node("AnimatedSprite2D"):
			player_di_dekat.get_node("AnimatedSprite2D").play("idle_" + player_di_dekat.arah_terakhir)
	print("[HOLOGRAM] Membuka detail hologram -> Deret: %s" % teks_deret)

func tutup_hologram() -> void:
	sedang_dibuka = false
	if detail_ui:
		detail_ui.add_to_group("ui_popup_interaksi")
		detail_ui.visible = false
	if player_di_dekat:
		player_di_dekat.set_physics_process(true)
	print("[HOLOGRAM] Menutup detail hologram.")
