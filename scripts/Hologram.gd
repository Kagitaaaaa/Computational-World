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

func _ready() -> void:
	if anim_sprite and anim_sprite.sprite_frames and anim_sprite.sprite_frames.has_animation("idle_animation"):
		anim_sprite.play("idle_animation")
	
	if detail_ui:
		detail_ui.visible = false
	
	if get_parent():
		player_node = get_parent().get_node_or_null("Player") as CharacterBody2D
	
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)
	
	_perbarui_tampilan_label()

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

func _process(_delta: float) -> void:
	_perbarui_urutan_layer()
	
	if player_di_dekat == null:
		return
	
	if Input.is_action_just_pressed("action"):
		if sedang_dibuka:
			tutup_hologram()
		else:
			buka_hologram()
	elif sedang_dibuka and Input.is_action_just_pressed("ui_cancel"):
		tutup_hologram()
	elif sedang_dibuka and Input.is_key_pressed(KEY_H) and not hint_sudah_tampil:
		if ScoreManager.gunakan_clue():
			hint_sudah_tampil = true
			_perbarui_tampilan_label()
			print("[HOLOGRAM] Clue ditampilkan: " + teks_hint)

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
		detail_ui.visible = false
	if player_di_dekat:
		player_di_dekat.set_physics_process(true)
	print("[HOLOGRAM] Menutup detail hologram.")
