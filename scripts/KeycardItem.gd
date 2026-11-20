extends InteractableObject

@onready var keycard_sprite: Sprite2D = get_node_or_null("KeycardSprite")
@onready var sparkle_sprite: Sprite2D = get_node_or_null("KeycardSprite/Sparkle")

var _waktu_kilau: float = 0.0

func _ready_custom() -> void:
	var mgr := ElevatorManager.get_manager(self)
	if mgr and not mgr.keycard_changed.is_connected(_on_keycard_state_changed):
		mgr.keycard_changed.connect(_on_keycard_state_changed)
	if (mgr and mgr.has_keycard) or Global.lantai1_has_keycard:
		_sembunyikan_keycard_langsung()

func _process(delta: float) -> void:
	super._process(delta)
	if sparkle_sprite and keycard_sprite and keycard_sprite.visible:
		_waktu_kilau += delta * 4.5
		var s: float = 0.75 + 0.35 * sin(_waktu_kilau)
		sparkle_sprite.scale = Vector2(s, s)
		sparkle_sprite.modulate.a = 0.55 + 0.45 * sin(_waktu_kilau)

func _on_keycard_state_changed(owned: bool) -> void:
	if owned:
		_sembunyikan_keycard_langsung()

func _sembunyikan_keycard_langsung() -> void:
	interaction_enabled = false
	if keycard_sprite:
		keycard_sprite.visible = false

func _on_interact() -> void:
	if not interaction_enabled:
		return
	interaction_enabled = false
	ScoreManager.picu_mulai_waktu_stage("KeycardItem")
	Global.mainkan_sfx_id("keycard_pickup", 0.0)
	var mgr := ElevatorManager.get_manager(self)
	if mgr:
		mgr.collect_keycard()
	else:
		Global.lantai1_has_keycard = true
	var p := player_di_dekat
	if keycard_sprite:
		var tw := create_tween().set_parallel(true)
		tw.tween_property(keycard_sprite, "position:y", keycard_sprite.position.y - 18.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(keycard_sprite, "modulate:a", 0.0, 0.28)
		tw.chain().tween_callback(func(): keycard_sprite.visible = false)
	if Global.apakah_lantai_tutorial() and not Global.tutorial_ui_keycard_done:
		Global.tutorial_ui_keycard_done = true
		await get_tree().create_timer(0.32).timeout
		if not is_inside_tree():
			return
		await Global.jalankan_percakapan([
			["Prof. Reza Auditzy", "Kartu Akses sudah berhasil kamu ambil! Sekarang kembali ke lorong dan gunakan pada Scanner di sebelah kanan pintu utama."]
		], p, true)
