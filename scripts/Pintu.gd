extends Area2D

@export_file("*.tscn") var target_scene: String
@export var target_door_name: String = ""

@export var terkunci: bool = false
@export var pesan_terkunci: String = "Pintu terkunci! Selesaikan tugas lain terlebih dahulu."

var player_di_dekat: CharacterBody2D = null
var sedang_masuk: bool = false
var _prompt_holder: InteractPrompt = null
var _anchor_pos: Vector2 = Vector2.ZERO

func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)
	_buat_prompt_ui()

func _buat_prompt_ui() -> void:
	var col := get_node_or_null("CollisionShape2D") as Node2D
	var spr := get_node_or_null("Sprite2D") as Sprite2D
	if spr:
		var ukuran_dasar: Vector2 = spr.region_rect.size if spr.region_enabled else (spr.texture.get_size() if spr.texture else Vector2(142.0, 175.0))
		var offset_x_panel: float = -10.0 if ukuran_dasar.x >= 300.0 else 0.0
		_anchor_pos = spr.position + Vector2(offset_x_panel, -104.0)
	elif col:
		_anchor_pos = col.position + Vector2(0.0, -56.0)

	_prompt_holder = InteractPrompt.new()
	_prompt_holder.name = "PromptPintu"
	_prompt_holder.anchor_offset = _anchor_pos
	_prompt_holder.prompt_template = "[Tekan F]"
	_prompt_holder.visible = false
	add_child(_prompt_holder)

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

func _process(_delta: float) -> void:
	if player_di_dekat != null and not sedang_masuk and Global.boleh_interaksi():
		if Global.apakah_aksi_ditekan_dunia():
			masuk_pintu()

func masuk_pintu() -> void:
	if terkunci:
		Global.mainkan_sfx_id("scanner_denied", -2.0)
		print(pesan_terkunci)
		return

	if get_parent() and get_parent().has_node("MonitorDiagnosis"):
		var mgr_cek := get_tree().get_first_node_in_group("elevator_manager")
		if mgr_cek and mgr_cek.has_method("cek_prasyarat_pintu_ruangan"):
			if not bool(mgr_cek.call("cek_prasyarat_pintu_ruangan")):
				Global.mainkan_sfx_id("scanner_denied", -2.0)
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
