extends CanvasLayer

signal ui_closed
signal pin_correct
signal pin_incorrect

@export var target_pin: String = "4179"

@onready var dim_overlay: ColorRect = $DimOverlay
@onready var main_panel: TextureRect = $DimOverlay/MainPanel
@onready var pin_display: Label = $DimOverlay/MainPanel/LCDScreen/PinDisplay
@onready var led_red: TextureRect = $DimOverlay/MainPanel/LedRed
@onready var led_green: TextureRect = $DimOverlay/MainPanel/LedGreen
@onready var buttons_container: GridContainer = $DimOverlay/MainPanel/KeypadGrid

var current_input: String = ""
var _is_open: bool = false
var _frame_open: int = -10
var _is_locked: bool = true
var _sedang_proses_verifikasi: bool = false
var _shake_tween: Tween = null
var _pin_base_pos: Vector2 = Vector2.ZERO

const COLOR_LCD_DEFAULT := Color(0.56, 1.0, 0.68, 1.0)
const COLOR_LCD_UNLOCKED := Color(0.32, 1.0, 0.56, 1.0)
const COLOR_LCD_WRONG := Color(1.0, 0.22, 0.22, 1.0)

func _ready() -> void:
	add_to_group("ui_popup_interaksi")
	visible = false
	if dim_overlay and not dim_overlay.gui_input.is_connected(_on_dim_overlay_gui_input):
		dim_overlay.gui_input.connect(_on_dim_overlay_gui_input)
	if pin_display:
		_pin_base_pos = pin_display.position
	_hubungkan_tombol_keypad()
	_perbarui_tampilan()

func atur_pin(pin: String) -> void:
	target_pin = pin

func open_ui() -> void:
	visible = true
	_is_open = true
	_frame_open = Engine.get_process_frames()
	ScoreManager.picu_mulai_waktu_stage("KeypadUI")
	Global.mainkan_ui_sfx("ui_open", -2.0)
	current_input = ""
	_sedang_proses_verifikasi = false
	_hentikan_getar()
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
	_hentikan_getar()
	Global.tandai_popup_ditutup()
	Global.mainkan_ui_sfx("ui_close", -2.0)
	_is_open = false
	visible = false
	ui_closed.emit()

func _hubungkan_tombol_keypad() -> void:
	if buttons_container == null:
		return
	for child in buttons_container.get_children():
		if child is Button:
			var btn_text: String = child.text.strip_edges()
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
	elif val == "#" or val == "ENT" or val == "# ENT" or val == "OK":
		verifikasi_pin()
	elif val.is_valid_int() and val.length() == 1:
		if current_input.length() < 4:
			Global.mainkan_sfx_id("keypad_press", -2.0, 0.03)
			current_input += val
			_perbarui_tampilan()
			if current_input.length() == 4:
				verifikasi_pin()

func _hentikan_getar() -> void:
	if _shake_tween and _shake_tween.is_running():
		_shake_tween.kill()
	_shake_tween = null
	if pin_display:
		pin_display.position = _pin_base_pos

func _mainkan_getar_salah() -> void:
	_hentikan_getar()
	if pin_display == null:
		return
	pin_display.add_theme_color_override("font_color", COLOR_LCD_WRONG)
	_shake_tween = create_tween()
	var offsets: Array[float] = [10.0, -10.0, 8.0, -8.0, 5.0, -5.0, 2.0, 0.0]
	for off_x in offsets:
		_shake_tween.tween_property(
			pin_display,
			"position:x",
			_pin_base_pos.x + off_x,
			0.05
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func verifikasi_pin() -> void:
	if _sedang_proses_verifikasi:
		return

	if current_input.length() < 4:
		Global.mainkan_sfx_id("answer_wrong", -2.0)
		_mainkan_getar_salah()
		return

	_sedang_proses_verifikasi = true

	if current_input == target_pin:
		_is_locked = false
		_hentikan_getar()
		Global.mainkan_sfx_id("answer_correct", 0.0)
		Global.mainkan_sfx_id("door_unlock", -1.0)
		if pin_display:
			var disp := ""
			for i in range(current_input.length()):
				disp += current_input[i] + " "
			pin_display.text = "[ " + disp.strip_edges() + " ]"
			pin_display.add_theme_color_override("font_color", COLOR_LCD_UNLOCKED)
		_perbarui_led()

		pin_correct.emit()

		await get_tree().create_timer(0.95).timeout
		if is_inside_tree() and _is_open:
			close_ui()
	else:
		Global.mainkan_sfx_id("answer_wrong", 0.0)
		Global.guncang_kamera_aktif(0.20, 5.0)
		_mainkan_getar_salah()

		pin_incorrect.emit()

		await get_tree().create_timer(0.65).timeout
		if not is_inside_tree():
			return
		_hentikan_getar()
		current_input = ""
		_sedang_proses_verifikasi = false
		if _is_open:
			_perbarui_tampilan()

func _perbarui_led() -> void:
	if led_red:
		led_red.visible = _is_locked
	if led_green:
		led_green.visible = not _is_locked

func _perbarui_tampilan() -> void:
	if pin_display:
		var display_str := ""
		for i in range(4):
			if i < current_input.length():
				display_str += current_input[i] + " "
			else:
				display_str += "_ "
		pin_display.text = "[ " + display_str.strip_edges() + " ]"
		pin_display.add_theme_color_override(
			"font_color",
			COLOR_LCD_UNLOCKED if not _is_locked else COLOR_LCD_DEFAULT
		)
	_perbarui_led()

func _on_dim_overlay_gui_input(event: InputEvent) -> void:
	if not _is_open or not Global.boleh_interaksi():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if _is_locked and (main_panel == null or not main_panel.get_global_rect().has_point(event.global_position)):
			get_viewport().set_input_as_handled()
			_sedang_proses_verifikasi = false
			close_ui()

func _input(event: InputEvent) -> void:
	if not _is_open or not Global.boleh_interaksi():
		return

	if event.is_action_pressed("ui_cancel", false) or (event.is_action_pressed("action", false) and Engine.get_process_frames() > _frame_open):
		if _is_locked:
			get_viewport().set_input_as_handled()
			_sedang_proses_verifikasi = false
			close_ui()
		return

	if _sedang_proses_verifikasi:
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
