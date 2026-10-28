extends InteractableObject
## Objek Panel Pusat Listrik di dinding (Cabang 1).
##
## Mendukung tingkat kesulitan:
## - easy   : 3 pasang kabel
## - medium : 4 pasang kabel
## - hard   : 5 pasang kabel

const TEX_PANEL_OFF: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/world/panel_listrik_off.png")
const TEX_PANEL_ON: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/world/panel_listrik_on.png")

@export_enum("easy", "medium", "hard") var difficulty: String = "easy"

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")
@onready var popup_ui: CanvasLayer = get_node_or_null("FuseboxUI")

func _ready_custom() -> void:
	var mgr := ElevatorManager.get_manager(self)
	if mgr:
		difficulty = mgr.tingkat_kesulitan
		if not mgr.status_changed.is_connected(_on_status_changed):
			mgr.status_changed.connect(_on_status_changed)
	
	if popup_ui:
		popup_ui.visible = false
		if popup_ui.has_method("set_difficulty"):
			popup_ui.call("set_difficulty", difficulty)
		if popup_ui.has_signal("ui_closed") and not popup_ui.is_connected("ui_closed", _on_popup_closed):
			popup_ui.connect("ui_closed", _on_popup_closed)
	
	_perbarui_sprite()

func _on_status_changed(_p: bool, _g: bool, _c: bool) -> void:
	_perbarui_sprite()

func _perbarui_sprite() -> void:
	var mgr := ElevatorManager.get_manager(self)
	var aktif: bool = mgr.power_fixed if mgr else Global.lantai1_power_fixed
	if sprite:
		sprite.texture = TEX_PANEL_ON if aktif else TEX_PANEL_OFF

func _on_interact() -> void:
	if popup_ui == null:
		return
	var mgr := ElevatorManager.get_manager(self)
	if mgr:
		difficulty = mgr.tingkat_kesulitan
	if popup_ui.has_method("set_difficulty"):
		popup_ui.call("set_difficulty", difficulty)
	set_player_frozen(true)
	if popup_ui.has_method("open_ui"):
		popup_ui.call("open_ui")
	else:
		popup_ui.visible = true

func _tutup_popup_aktif() -> void:
	if popup_ui and popup_ui.has_method("close_ui"):
		popup_ui.call("close_ui")
	else:
		_on_popup_closed()

func _on_popup_closed() -> void:
	set_player_frozen(false)
	_perbarui_sprite()
