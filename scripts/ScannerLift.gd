extends InteractableObject
## Objek Scanner Kartu Akses di samping pintu Lift (Cabang 3).
##
## Ketika pemain menekan [F], memeriksa apakah `has_keycard == true`.
## Jika sudah punya keycard, status Cabang 3 (`card_scanned`) menjadi true.

const TEX_SCANNER_LOCKED: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/world/scanner_locked.png")
const TEX_SCANNER_OK: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/world/scanner_ok.png")

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")

func _ready_custom() -> void:
	var mgr := ElevatorManager.get_manager(self)
	if mgr and not mgr.status_changed.is_connected(_on_status_changed):
		mgr.status_changed.connect(_on_status_changed)
	_perbarui_visual()

func _on_status_changed(_p: bool, _g: bool, _c: bool) -> void:
	_perbarui_visual()

func _perbarui_visual() -> void:
	var mgr := ElevatorManager.get_manager(self)
	var scanned: bool = mgr.card_scanned if mgr else Global.lantai1_card_scanned
	if sprite:
		sprite.texture = TEX_SCANNER_OK if scanned else TEX_SCANNER_LOCKED
	if scanned:
		set_prompt_text("[Terverifikasi]")

func _on_interact() -> void:
	var mgr := ElevatorManager.get_manager(self)
	var berhasil: bool = false
	if mgr:
		berhasil = mgr.try_scan_card()
	elif Global.lantai1_has_keycard:
		Global.lantai1_card_scanned = true
		berhasil = true
	
	if berhasil and sprite:
		_perbarui_visual()
		var tw := create_tween()
		tw.tween_property(sprite, "scale", sprite.scale * 1.18, 0.12)
		tw.tween_property(sprite, "scale", Vector2.ONE, 0.14)
	elif not berhasil and sprite:
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color(1.4, 0.5, 0.5), 0.1)
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.15)
