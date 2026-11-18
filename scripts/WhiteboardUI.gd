extends CanvasLayer

signal ui_closed

@onready var label_judul: Label = $DimOverlay/MainPanel/LabelJudul
@onready var text_isi: RichTextLabel = $DimOverlay/MainPanel/TextIsi
@onready var btn_close: TextureButton = $DimOverlay/MainPanel/BtnClose

var _is_open: bool = false

func _ready() -> void:
	add_to_group("ui_popup_interaksi")
	visible = false
	if btn_close and not btn_close.pressed.is_connected(close_ui):
		btn_close.pressed.connect(close_ui)

func atur_konten(judul: String, isi: String) -> void:
	if label_judul:
		label_judul.text = judul
	if text_isi:
		text_isi.text = isi

func open_ui() -> void:
	visible = true
	_is_open = true
	Global.mainkan_ui_sfx("ui_open", -2.0)
	if Global.apakah_lantai_tutorial() and not Global.tutorial_ui_whiteboard_done:
		Global.tutorial_ui_whiteboard_done = true
		call_deferred("_jalankan_tutorial_interface")


func _jalankan_tutorial_interface() -> void:
	await get_tree().create_timer(0.15).timeout
	if not is_inside_tree() or not _is_open:
		return
	await Global.jalankan_percakapan([
		["Prof. Reza Auditzy", "Di papan tulis ini ada catatan pengantar beserta petunjuk kode. Abaikan informasi pengalihnya dan catat baik-baik angka yang ditandai sebagai Digit Pertama PIN!"]
	], null, true)

func close_ui() -> void:
	if not _is_open:
		return
	Global.mainkan_ui_sfx("ui_close", -2.0)
	_is_open = false
	visible = false
	ui_closed.emit()

func _input(event: InputEvent) -> void:
	if not _is_open or not Global.boleh_interaksi():
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("action"):
		get_viewport().set_input_as_handled()
		close_ui()
