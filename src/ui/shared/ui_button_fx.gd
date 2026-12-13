class_name UiButtonFx
extends Node

enum SoundRole {
	CONFIRM = 0,
	CANCEL = 1,
}

# Castle Crashers elastic squash & stretch timings (< 0.14s)
const HOVER_STRETCH: Vector2 = Vector2(1.09, 0.94)
const HOVER_SETTLE: Vector2 = Vector2(1.05, 1.05)
const PRESS_SQUASH: Vector2 = Vector2(1.11, 0.85)
const REST_SCALE: Vector2 = Vector2.ONE
const HOVER_PHASE_1_SEC: float = 0.05
const HOVER_PHASE_2_SEC: float = 0.075
const PRESS_DURATION_SEC: float = 0.045
const TILT_DEGREES: float = 1.6
const UI_SFX_SAMPLE_RATE: int = 22050

var _hover_player: AudioStreamPlayer = null
var _confirm_player: AudioStreamPlayer = null
var _cancel_player: AudioStreamPlayer = null
var _active_tweens: Dictionary = {}
var _tilt_sign: float = 1.0


static func attach_to_container(host: Node, buttons: Array[Button]) -> Node:
	var fx: UiButtonFx = new()
	fx.name = "UiButtonFx"
	fx.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(fx)
	for button: Button in buttons:
		if button != null:
			fx.register_button(button)
	return fx


func _ready() -> void:
	_hover_player = AudioStreamPlayer.new()
	_hover_player.name = "UiHoverSfx"
	_hover_player.bus = GameSession.BUS_SFX
	_hover_player.process_mode = Node.PROCESS_MODE_ALWAYS
	# Playful arcade cartoon "boop"
	_hover_player.stream = _create_cartoon_stream(480.0, 740.0, 0.055, 0.13)
	add_child(_hover_player)

	_confirm_player = AudioStreamPlayer.new()
	_confirm_player.name = "UiConfirmSfx"
	_confirm_player.bus = GameSession.BUS_SFX
	_confirm_player.process_mode = Node.PROCESS_MODE_ALWAYS
	# Bouncy arcade "pop-ding"
	_confirm_player.stream = _create_cartoon_stream(420.0, 920.0, 0.08, 0.17)
	add_child(_confirm_player)

	_cancel_player = AudioStreamPlayer.new()
	_cancel_player.name = "UiCancelSfx"
	_cancel_player.bus = GameSession.BUS_SFX
	_cancel_player.process_mode = Node.PROCESS_MODE_ALWAYS
	# Cartoon "bonk"
	_cancel_player.stream = _create_cartoon_stream(320.0, 140.0, 0.095, 0.18)
	add_child(_cancel_player)


func register_button(button: Button, role: int = SoundRole.CONFIRM) -> void:
	if button == null:
		return
	button.pivot_offset = button.size * 0.5
	var err_resize: Error = button.resized.connect(_on_control_resized.bind(button))
	var err_enter: Error = button.mouse_entered.connect(_on_button_hover_in.bind(button))
	var err_exit: Error = button.mouse_exited.connect(_on_button_hover_out.bind(button))
	var err_focus_in: Error = button.focus_entered.connect(_on_button_hover_in.bind(button))
	var err_focus_out: Error = button.focus_exited.connect(_on_button_hover_out.bind(button))
	var err_down: Error = button.button_down.connect(_on_button_down.bind(button, role))
	var err_up: Error = button.button_up.connect(_on_button_up.bind(button))
	if (
		err_resize != OK
		or err_enter != OK
		or err_exit != OK
		or err_focus_in != OK
		or err_focus_out != OK
		or err_down != OK
		or err_up != OK
	):
		push_warning("UiButtonFx failed to connect one or more button signals.")


func register_slider(slider: HSlider) -> void:
	if slider == null:
		return
	slider.pivot_offset = slider.size * 0.5
	var err_resize: Error = slider.resized.connect(_on_control_resized.bind(slider))
	var err_enter: Error = slider.mouse_entered.connect(_on_slider_hover_in.bind(slider))
	var err_exit: Error = slider.mouse_exited.connect(_on_slider_hover_out.bind(slider))
	var err_focus_in: Error = slider.focus_entered.connect(_on_slider_hover_in.bind(slider))
	var err_focus_out: Error = slider.focus_exited.connect(_on_slider_hover_out.bind(slider))
	if (
		err_resize != OK
		or err_enter != OK
		or err_exit != OK
		or err_focus_in != OK
		or err_focus_out != OK
	):
		push_warning("UiButtonFx failed to connect slider signals.")


func play_confirm_sfx() -> void:
	if _confirm_player != null and _confirm_player.stream != null:
		_confirm_player.pitch_scale = randf_range(0.96, 1.05)
		_confirm_player.play()


func play_cancel_sfx() -> void:
	if _cancel_player != null and _cancel_player.stream != null:
		_cancel_player.pitch_scale = randf_range(0.95, 1.03)
		_cancel_player.play()


func _on_control_resized(ctrl: Control) -> void:
	ctrl.pivot_offset = ctrl.size * 0.5


func _on_button_hover_in(button: Button) -> void:
	if button.disabled:
		return
	button.pivot_offset = button.size * 0.5
	_tilt_sign = -_tilt_sign
	_kill_active_tween(button)
	var tween: Tween = button.create_tween()
	@warning_ignore("return_value_discarded")
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	@warning_ignore("return_value_discarded")
	tween.set_parallel(true)
	@warning_ignore("return_value_discarded")
	tween.set_trans(Tween.TRANS_QUAD)
	@warning_ignore("return_value_discarded")
	tween.set_ease(Tween.EASE_OUT)
	@warning_ignore("return_value_discarded")
	tween.tween_property(button, "scale", HOVER_STRETCH, HOVER_PHASE_1_SEC)
	@warning_ignore("return_value_discarded")
	tween.tween_property(button, "rotation_degrees", TILT_DEGREES * _tilt_sign, HOVER_PHASE_1_SEC)
	@warning_ignore("return_value_discarded")
	tween.chain().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(
		button, "scale", HOVER_SETTLE, HOVER_PHASE_2_SEC
	)
	_active_tweens[button.get_instance_id()] = tween
	if _hover_player != null and _hover_player.stream != null:
		_hover_player.pitch_scale = randf_range(0.95, 1.08)
		_hover_player.play()


func _on_button_hover_out(button: Button) -> void:
	if button.has_focus() and not button.disabled:
		return
	_animate_simple(button, REST_SCALE, 0.0, HOVER_PHASE_2_SEC)


func _on_button_down(button: Button, role: int) -> void:
	if button.disabled:
		play_cancel_sfx()
		return
	button.pivot_offset = button.size * 0.5
	_animate_simple(button, PRESS_SQUASH, 0.0, PRESS_DURATION_SEC)
	if role == SoundRole.CANCEL:
		play_cancel_sfx()
	else:
		play_confirm_sfx()


func _on_button_up(button: Button) -> void:
	if button.disabled:
		_animate_simple(button, REST_SCALE, 0.0, HOVER_PHASE_2_SEC)
		return
	var active: bool = button.is_hovered() or button.has_focus()
	var target_scale: Vector2 = HOVER_SETTLE if active else REST_SCALE
	_animate_simple(button, target_scale, 0.0, HOVER_PHASE_2_SEC)


func _on_slider_hover_in(slider: HSlider) -> void:
	slider.pivot_offset = slider.size * 0.5
	_animate_simple(slider, Vector2(1.03, 1.08), 0.0, HOVER_PHASE_2_SEC)
	if _hover_player != null and _hover_player.stream != null:
		_hover_player.pitch_scale = randf_range(0.95, 1.06)
		_hover_player.play()


func _on_slider_hover_out(slider: HSlider) -> void:
	if slider.has_focus():
		return
	_animate_simple(slider, REST_SCALE, 0.0, HOVER_PHASE_2_SEC)


func _kill_active_tween(ctrl: Control) -> void:
	var key: int = ctrl.get_instance_id()
	var prev_var: Variant = _active_tweens.get(key)
	if prev_var is Tween:
		var prev_tween: Tween = prev_var
		if prev_tween.is_valid():
			prev_tween.kill()


func _animate_simple(
	ctrl: Control, target_scale: Vector2, target_rot_deg: float, duration: float
) -> void:
	_kill_active_tween(ctrl)
	var tween: Tween = ctrl.create_tween()
	@warning_ignore("return_value_discarded")
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	@warning_ignore("return_value_discarded")
	tween.set_parallel(true)
	@warning_ignore("return_value_discarded")
	tween.set_trans(Tween.TRANS_BACK)
	@warning_ignore("return_value_discarded")
	tween.set_ease(Tween.EASE_OUT)
	@warning_ignore("return_value_discarded")
	tween.tween_property(ctrl, "scale", target_scale, duration)
	@warning_ignore("return_value_discarded")
	tween.tween_property(ctrl, "rotation_degrees", target_rot_deg, duration)
	_active_tweens[ctrl.get_instance_id()] = tween


static func _create_cartoon_stream(
	start_freq_hz: float, end_freq_hz: float, duration_sec: float, amplitude: float
) -> AudioStreamWAV:
	var sample_count: int = int(roundf(float(UI_SFX_SAMPLE_RATE) * duration_sec))
	var pcm_data: PackedByteArray = PackedByteArray()
	var resize_err: int = pcm_data.resize(sample_count * 2)
	if resize_err != OK:
		return AudioStreamWAV.new()
	var phase: float = 0.0
	for i: int in range(sample_count):
		var progress: float = float(i) / float(maxi(sample_count, 1))
		var freq: float = lerpf(start_freq_hz, end_freq_hz, progress * progress)
		phase += TAU * freq / float(UI_SFX_SAMPLE_RATE)
		var env: float = sin(PI * progress)
		# Slight harmonic punch for arcade cartoon feel
		var wave: float = sin(phase) * 0.78 + sin(phase * 2.0) * 0.22
		var sample_val: float = wave * amplitude * env
		var pcm_i16: int = clampi(int(roundf(sample_val * 32767.0)), -32768, 32767)
		pcm_data[i * 2] = pcm_i16 & 0xFF
		pcm_data[i * 2 + 1] = (pcm_i16 >> 8) & 0xFF
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = UI_SFX_SAMPLE_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.data = pcm_data
	return wav
