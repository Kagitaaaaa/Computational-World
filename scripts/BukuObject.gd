extends InteractableObject

@onready var popup_ui: CanvasLayer = get_node_or_null("BukuUI")

func _ready_custom() -> void:
	prompt_text = "[Tekan F]"
	prompt_offset = Vector2(0, -112)
	if popup_ui:
		popup_ui.visible = false
		if not popup_ui.ui_closed.is_connected(_on_popup_closed):
			popup_ui.ui_closed.connect(_on_popup_closed)

func atur_konten(judul1: String, isi1: String, judul2: String, isi2: String) -> void:
	if popup_ui and popup_ui.has_method("atur_konten"):
		popup_ui.atur_konten(judul1, isi1, judul2, isi2)

func _on_interact() -> void:
	if popup_ui == null:
		return
	set_player_frozen(true)
	popup_ui.open_ui()

func _tutup_popup_aktif() -> void:
	if popup_ui:
		popup_ui.close_ui()
	else:
		_on_popup_closed()

func _on_popup_closed() -> void:
	set_player_frozen(false)
