extends CanvasLayer

signal ui_closed

@onready var label_judul_1: Label = $DimOverlay/MainPanel/LeftPage/LabelJudul1
@onready var text_isi_1: RichTextLabel = $DimOverlay/MainPanel/LeftPage/TextIsi1
@onready var label_judul_2: Label = $DimOverlay/MainPanel/RightPage/LabelJudul2
@onready var text_isi_2: RichTextLabel = $DimOverlay/MainPanel/RightPage/TextIsi2
@onready var btn_close: TextureButton = $DimOverlay/MainPanel/BtnClose

var _is_open: bool = false

func _ready() -> void:
	add_to_group("ui_popup_interaksi")
	visible = false
	if btn_close and not btn_close.pressed.is_connected(close_ui):
		btn_close.pressed.connect(close_ui)

func atur_konten(judul1: String, isi1: String, judul2: String, isi2: String) -> void:
	if label_judul_1:
		label_judul_1.text = judul1
	if text_isi_1:
		text_isi_1.text = isi1
	if label_judul_2:
		label_judul_2.text = judul2
	if text_isi_2:
		text_isi_2.text = isi2

func open_ui() -> void:
	visible = true
	_is_open = true

func close_ui() -> void:
	if not _is_open:
		return
	_is_open = false
	visible = false
	ui_closed.emit()

func _input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("action"):
		get_viewport().set_input_as_handled()
		close_ui()
