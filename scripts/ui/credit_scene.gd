extends Control

signal _skip_triggered
signal _langkah_selesai

const SKY_NIGHT_TOP: Color = Color(6.0 / 255.0, 19.0 / 255.0, 46.0 / 255.0, 1.0)
const MAIN_MENU_SCENE: String = "res://scenes/ui/main_menu.tscn"
const SKIP_GRACE_MS: int = 600

enum Phase {
	PLAYING_SLIDES,
	FADING_TO_BLUE,
	DONE,
}

@onready var bg_color: ColorRect = $BgColor
@onready var slide_intro: Control = $CenterBox/SlideIntro
@onready var label_intro_player: Label = $CenterBox/SlideIntro/LabelUcapan
@onready var slide_dev: Control = $CenterBox/SlideDev
@onready var slide_dosen: Control = $CenterBox/SlideDosen
@onready var slide_thanks: Control = $CenterBox/SlideThanks
@onready var skip_hint: Label = $SkipHint

var _phase: Phase = Phase.PLAYING_SLIDES
var _skip_requested: bool = false
var _start_ms: int = 0
var _slides: Array = []

func _ready() -> void:
	_start_ms = Time.get_ticks_msec()
	if bg_color:
		bg_color.color = Color.BLACK

	if label_intro_player:
		var nama_pemain: String = Global.get_player_name().to_upper()
		label_intro_player.text = "TERIMA KASIH TELAH BERMAIN, %s!" % nama_pemain

	_slides = [
		{"node": slide_intro, "hold": 2.3},
		{"node": slide_dev, "hold": 2.9},
		{"node": slide_dosen, "hold": 2.9},
		{"node": slide_thanks, "hold": 3.1},
	]

	for entry in _slides:
		var n := entry.get("node") as Control
		if n:
			n.visible = false
			n.modulate.a = 0.0

	if skip_hint:
		skip_hint.modulate.a = 0.0
		var tw_hint := create_tween()
		tw_hint.tween_interval(0.6)
		tw_hint.tween_property(skip_hint, "modulate:a", 0.5, 0.5)

	call_deferred("_jalankan_rangkaian_kredit")

func _input(event: InputEvent) -> void:
	if _phase != Phase.PLAYING_SLIDES or _skip_requested:
		return
	if Time.get_ticks_msec() - _start_ms < SKIP_GRACE_MS:
		return

	var tekan_skip := false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tekan_skip = true
	elif event is InputEventScreenTouch and event.pressed:
		tekan_skip = true
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
			tekan_skip = true

	if tekan_skip:
		get_viewport().set_input_as_handled()
		Global.mainkan_ui_sfx("ui_click", -5.0, 0.03)
		_skip_requested = true
		_skip_triggered.emit()

func _tunggu_dengan_skip(durasi: float) -> void:
	if _skip_requested or durasi <= 0.0 or not is_inside_tree():
		return
	var timer := Timer.new()
	timer.one_shot = true
	timer.wait_time = durasi
	add_child(timer)

	var done := {"flag": false}
	var cb := func() -> void:
		if done["flag"]:
			return
		done["flag"] = true
		_langkah_selesai.emit()
	timer.timeout.connect(cb, CONNECT_ONE_SHOT)
	_skip_triggered.connect(cb, CONNECT_ONE_SHOT)
	timer.start()

	# Await a local signal on self so freeing CreditScene cancels cleanly without dangling SceneTree resumes.
	await _langkah_selesai
	if is_instance_valid(timer):
		if timer.timeout.is_connected(cb):
			timer.timeout.disconnect(cb)
		timer.queue_free()
	if _skip_triggered.is_connected(cb):
		_skip_triggered.disconnect(cb)

func _jalankan_rangkaian_kredit() -> void:
	await _tunggu_dengan_skip(0.45)
	if not is_inside_tree():
		return

	for entry in _slides:
		if _skip_requested or not is_inside_tree():
			break
		var slide := entry.get("node") as Control
		var hold: float = float(entry.get("hold", 2.5))
		if slide == null:
			continue

		slide.visible = true
		slide.modulate.a = 0.0
		var tw_in := create_tween()
		tw_in.tween_property(slide, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		await tw_in.finished
		if not is_inside_tree():
			return

		await _tunggu_dengan_skip(hold)
		if not is_inside_tree():
			return

		var out_dur: float = 0.25 if _skip_requested else 0.48
		var tw_out := create_tween()
		tw_out.tween_property(slide, "modulate:a", 0.0, out_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		await tw_out.finished
		if not is_inside_tree():
			return
		slide.visible = false

		if not _skip_requested:
			await _tunggu_dengan_skip(0.22)
			if not is_inside_tree():
				return

	await _transisi_biru_ke_main_menu()

func _transisi_biru_ke_main_menu() -> void:
	if _phase != Phase.PLAYING_SLIDES or not is_inside_tree():
		return
	_phase = Phase.FADING_TO_BLUE

	Global.mainkan_bgm(Global.BGM_MAIN_MENU, -3.0, 3.6)

	var tw_blue := create_tween().set_parallel(true)
	if skip_hint:
		tw_blue.tween_property(skip_hint, "modulate:a", 0.0, 0.25)
	for entry in _slides:
		var slide := entry.get("node") as Control
		if slide and slide.visible:
			tw_blue.tween_property(slide, "modulate:a", 0.0, 0.25)
	if bg_color:
		tw_blue.tween_property(bg_color, "color", SKY_NIGHT_TOP, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw_blue.finished
	if not is_inside_tree():
		return

	await get_tree().create_timer(0.22).timeout
	if not is_inside_tree():
		return

	_phase = Phase.DONE
	Global.main_menu_intro_dari_credits = true
	Global.transisi_ke_scene(MAIN_MENU_SCENE, "", 0.35, SKY_NIGHT_TOP)

