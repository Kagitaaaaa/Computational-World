extends InteractableObject

const TEX_MINI_RED: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/world/mon_box_red.png")
const TEX_MINI_GREEN: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/world/mon_box_green.png")

@onready var mini_box_1: Sprite2D = get_node_or_null("MiniBox1")
@onready var mini_box_2: Sprite2D = get_node_or_null("MiniBox2")
@onready var mini_box_3: Sprite2D = get_node_or_null("MiniBox3")
@onready var popup_ui: CanvasLayer = get_node_or_null("DecompositionTreeUI")

func _ready_custom() -> void:
	if popup_ui:
		popup_ui.visible = false
		if popup_ui.has_signal("ui_closed") and not popup_ui.is_connected("ui_closed", _on_popup_closed):
			popup_ui.connect("ui_closed", _on_popup_closed)
	var mgr := ElevatorManager.get_manager(self)
	if mgr and not mgr.status_changed.is_connected(_perbarui_layar_mini):
		mgr.status_changed.connect(_perbarui_layar_mini)
	_sinkron_status_awal()

func _sinkron_status_awal() -> void:
	var mgr := ElevatorManager.get_manager(self)
	if mgr:
		_perbarui_layar_mini(mgr.power_fixed, mgr.gear_fixed, mgr.card_scanned)
	else:
		_perbarui_layar_mini(Global.lantai1_power_fixed, Global.lantai1_gear_fixed, Global.lantai1_card_scanned)

func _perbarui_layar_mini(power_ok: bool, gear_ok: bool, card_ok: bool) -> void:
	if mini_box_1:
		mini_box_1.texture = TEX_MINI_GREEN if power_ok else TEX_MINI_RED
	if mini_box_2:
		mini_box_2.texture = TEX_MINI_GREEN if gear_ok else TEX_MINI_RED
	if mini_box_3:
		mini_box_3.texture = TEX_MINI_GREEN if card_ok else TEX_MINI_RED

func _on_interact() -> void:
	if popup_ui == null or not Global.boleh_interaksi():
		return
	var mgr := ElevatorManager.get_manager(self)
	if mgr and mgr.has_method("tandai_diagnosis_diperiksa"):
		mgr.tandai_diagnosis_diperiksa()
	else:
		Global.lantai1_diagnosis_checked = true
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
	if Global.apakah_lantai_tutorial() and not Global.tutorial_lorong_lift_done:
		var mgr := ElevatorManager.get_manager(self)
		if mgr and mgr.tingkat_kesulitan == "tutorial" and mgr.has_method("jalankan_tutorial_diagnosis_jika_perlu"):
			mgr.call_deferred("jalankan_tutorial_diagnosis_jika_perlu")
			return
	set_player_frozen(false)
