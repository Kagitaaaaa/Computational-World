extends CanvasLayer

signal ui_closed
signal pin_correct
signal pin_incorrect

@export var target_pin: String = "4179"

@onready var label_status: Label = $DimOverlay/MainPanel/StatusBox/LabelStatus
@onready var status_led: ColorRect = $DimOverlay/MainPanel/StatusBox/StatusLED
@onready var screen_title: Label = $DimOverlay/MainPanel/LCDScreen/ScreenTitle
@onready var pin_display: Label = $DimOverlay/MainPanel/LCDScreen/PinDisplay
@onready var btn_close: TextureButton = $DimOverlay/MainPanel/BtnClose
@onready var buttons_container: GridContainer = $DimOverlay/MainPanel/KeypadGrid

var current_input: String = ""
var _is_open: bool = false
var _is_locked: bool = true
var _sedang_proses_verifikasi: bool = false

const COLOR_LOCKED := Color(0.92, 0.22, 0.20, 1.0)
const COLOR_UNLOCKED := Color(0.24, 0.88, 0.45, 1.0)
const COLOR_LCD_DEFAULT := Color(0.64, 0.94, 0.38, 1.0)
const COLOR_LCD_WRONG := Color(1.0, 0.35, 0.35, 1.0)

func _ready() -> void:
	add_to_group("ui_popup_interaksi")
	visible = false
	if btn_close and not btn_close.pressed.is_connected(close_ui):
		btn_close.pressed.connect(close_ui)

	_hubungkan_tombol_keypad()
	_perbarui_tampilan()

func atur_pin(pin: String) -> void:
	target_pin = pin

func open_ui() -> void:
	visible = true
	_is_open = true
	Global.mainkan_ui_sfx("ui_open", -2.0)
	current_input = ""
	_sedang_proses_verifikasi = false
	_perbarui_tampilan()
	if Global.apakah_lantai_tutorial() and not Global.tutorial_ui_keypad_done:
		Global.tutorial_ui_keypad_done = true
		call_deferred("_jalankan_tutorial_interface")


func _jalankan_tutorial_interface() -> void:
	await get_tree().create_timer(0.15).timeout
	if not is_inside_tree() or not _is_open:
		return
	await Global.jalankan_percakapan([
		["Prof. Reza Auditzy", "Tekan keempat digit kode PIN yang sudah kamu temukan secara berurutan pada tombol Keypad ini. Jika salah tekan, gunakan tombol X untuk menghapus."]
	], null, true)

func close_ui() -> void:
	if not _is_open:
		return
	Global.mainkan_ui_sfx("ui_close", -2.0)
	_is_open = false
	visible = false
	ui_closed.emit()

func _hubungkan_tombol_keypad() -> void:
	if buttons_container == null:
		return
	for child in buttons_container.get_children():
		if child is Button:
			var btn_text = child.text.strip_edges()
			if not child.pressed.is_connected(_on_keypad_button_pressed):
				child.pressed.connect(_on_keypad_button_pressed.bind(btn_text))

func _on_keypad_button_pressed(val: String) -> void:
	if _sedang_proses_verifikasi:
		return

	if val == "X" or val == "C":
		Global.mainkan_ui_sfx("ui_click", -2.0)
		if current_input.length() > 0:
			current_input = current_input.substr(0, current_input.length() - 1)
			_perbarui_tampilan()
	elif val == "#" or val == "ENT" or val == "OK":
		verifikasi_pin()
	elif val.is_valid_int() and val.length() == 1:
		if current_input.length() < 4:
			Global.mainkan_sfx_id("keypad_press", -2.0, 0.03)
			current_input += val
			_perbarui_tampilan()
			if current_input.length() == 4:
				verifikasi_pin()

func verifikasi_pin() -> void:
	if _sedang_proses_verifikasi:
		return

	if current_input.length() < 4:
		Global.mainkan_sfx_id("answer_wrong", -2.0)
		screen_title.text = "MASUKKAN 4 DIGIT!"
		screen_title.add_theme_color_override("font_color", COLOR_LCD_WRONG)
		return

	_sedang_proses_verifikasi = true

	if current_input == target_pin:
		_is_locked = false
		Global.mainkan_sfx_id("answer_correct", 0.0)
		Global.mainkan_sfx_id("door_unlock", -1.0)
		screen_title.text = "AKSES DITERIMA!"
		screen_title.add_theme_color_override("font_color", COLOR_UNLOCKED)
		pin_display.text = "[ " + current_input + " ]"
		pin_display.add_theme_color_override("font_color", COLOR_UNLOCKED)

		label_status.text = "TERBUKA"
		label_status.add_theme_color_override("font_color", COLOR_UNLOCKED)
		status_led.color = COLOR_UNLOCKED

		pin_correct.emit()

		await get_tree().create_timer(1.2).timeout
		close_ui()
	else:
		Global.mainkan_sfx_id("answer_wrong", 0.0)
		Global.guncang_kamera_aktif(0.22, 6.0)
		screen_title.text = "PIN SALAH! DITOLAK"
		screen_title.add_theme_color_override("font_color", COLOR_LCD_WRONG)
		pin_display.add_theme_color_override("font_color", COLOR_LCD_WRONG)

		pin_incorrect.emit()

		await get_tree().create_timer(1.0).timeout
		if _is_open:
			current_input = ""
			_sedang_proses_verifikasi = false
			_perbarui_tampilan()

func _perbarui_tampilan() -> void:
	if screen_title:
		screen_title.text = "MASUKKAN PIN"
		screen_title.add_theme_color_override("font_color", COLOR_LCD_DEFAULT)

	if pin_display:
		var display_str := ""
		for i in range(4):
			if i < current_input.length():
				display_str += current_input[i] + " "
			else:
				display_str += "_ "
		pin_display.text = "[ " + display_str.strip_edges() + " ]"
		pin_display.add_theme_color_override("font_color", COLOR_LCD_DEFAULT)

	if label_status:
		label_status.text = "TERBUKA" if not _is_locked else "TERKUNCI"
		label_status.add_theme_color_override("font_color", COLOR_UNLOCKED if not _is_locked else COLOR_LOCKED)
	if status_led:
		status_led.color = COLOR_UNLOCKED if not _is_locked else COLOR_LOCKED

func _input(event: InputEvent) -> void:
	if not _is_open or _sedang_proses_verifikasi or not Global.boleh_interaksi():
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_0 and event.keycode <= KEY_9:
			get_viewport().set_input_as_handled()
			_on_keypad_button_pressed(char(event.unicode))
		elif event.keycode >= KEY_KP_0 and event.keycode <= KEY_KP_9:
			get_viewport().set_input_as_handled()
			_on_keypad_button_pressed(str(event.keycode - KEY_KP_0))
		elif event.keycode == KEY_BACKSPACE or event.keycode == KEY_DELETE:
			get_viewport().set_input_as_handled()
			_on_keypad_button_pressed("X")
		elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			get_viewport().set_input_as_handled()
			_on_keypad_button_pressed("ENT")
		elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("action"):
			get_viewport().set_input_as_handled()
			close_ui()
