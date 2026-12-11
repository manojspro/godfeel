# What: The interactive 2D + 3D + UI Playground controller!

# How it works:

# Builds a dark, modern studio layout with 2D Arena on the left
# and 3D Arena on the right (both rendered live at 60+ FPS!).

# Wires real GodFeelPlayer nodes onto the 2D target, 3D target,
# and UI Strike button, using your actual built-in .tres presets (light_hit, heavy_hit,
# explosion, ui_pop)
#  plus GFAudio and GFParticles.

# Includes keyboard shortcuts (Space = Strike, Tab = Toggle GodFeel ON/OFF, 1–3 = Switch
# Presets, E = Explosion, S = 10x Rapid Spam Test, R = Reset)
# so recording your 15-second clip is effortless!

extends Control
## Interactive 2D + 3D + UI GodFeel Playground with instant ON/OFF toggle,
## preset switcher, live telemetry, and a 10x rapid-fire spam safety button.

const AudioSynth = preload("res://demo/demo_audio_synth.gd")

var _godfeel_enabled: bool = true
var _active_preset: StringName = &"heavy_hit"
var _hit_count: int = 0
var _hit_dir_sign: float = 1.0

var _toggle_btn: Button = null
var _status_label: Label = null
var _preset_buttons: Dictionary[StringName, Button] = {}
var _strike_btn: Button = null
var _ui_pop_player: GodFeelPlayer = null

var _cam_2d: Camera2D = null
var _target_2d: Node2D = null
var _particles_2d: CPUParticles2D = null
var _player_2d: GodFeelPlayer = null

var _cam_3d: Camera3D = null
var _target_3d: MeshInstance3D = null
var _particles_3d: CPUParticles3D = null
var _player_3d: GodFeelPlayer = null

var _sfx_hit: AudioStreamWAV = null
var _sfx_boom: AudioStreamWAV = null
var _sfx_pop: AudioStreamWAV = null


func _ready() -> void:
	_sfx_hit = AudioSynth.make_hit_sfx()
	_sfx_boom = AudioSynth.make_explosion_sfx()
	_sfx_pop = AudioSynth.make_ui_pop_sfx()

	_build_layout()
	_apply_preset(_active_preset)
	_refresh_hud()


func _process(delta: float) -> void:
	if is_instance_valid(_target_3d):
		_target_3d.rotate_y(delta * 0.65)
	if is_instance_valid(_status_label):
		var mode_txt: String = "GODFEEL ON" if _godfeel_enabled else "RAW (OFF)"
		_status_label.text = (
			"Mode: %s  |  Preset: %s  |  Hits: %d  |  time_scale: %.2f"
			% [mode_txt, String(_active_preset), _hit_count, Engine.time_scale]
		)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_ev: InputEventKey = event as InputEventKey
	if not key_ev.pressed or key_ev.echo:
		return
	match key_ev.keycode:
		KEY_SPACE:
			_on_strike_pressed()
		KEY_TAB:
			_on_toggle_godfeel()
		KEY_1:
			_apply_preset(&"light_hit")
		KEY_2:
			_apply_preset(&"heavy_hit")
		KEY_3:
			_apply_preset(&"explosion")
		KEY_E:
			_trigger_explosion()
		KEY_S:
			_on_spam_test_pressed()
		KEY_R:
			_on_reset_pressed()


func _build_layout() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.06, 0.08, 0.12, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)

	var root_box: VBoxContainer = VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 12)
	margin.add_child(root_box)

	root_box.add_child(_build_top_bar())
	root_box.add_child(_build_arenas_row())
	root_box.add_child(_build_bottom_controls())


func _build_top_bar() -> Control:
	var panel: PanelContainer = PanelContainer.new()
	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	panel.add_child(hbox)

	var title: Label = Label.new()
	title.text = "⚡ GodFeel Playground"
	title.add_theme_font_size_override("font_size", 20)
	hbox.add_child(title)

	_toggle_btn = Button.new()
	_toggle_btn.custom_minimum_size = Vector2(210.0, 36.0)
	_toggle_btn.pressed.connect(_on_toggle_godfeel)
	hbox.add_child(_toggle_btn)

	for pname: StringName in [&"light_hit", &"heavy_hit", &"explosion"]:
		var pbtn: Button = Button.new()
		pbtn.text = String(pname).replace("_", " ").capitalize()
		pbtn.pressed.connect(func() -> void: _apply_preset(pname))
		hbox.add_child(pbtn)
		_preset_buttons[pname] = pbtn

	_status_label = Label.new()
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hbox.add_child(_status_label)
	return panel


func _build_arenas_row() -> Control:
	var split: HBoxContainer = HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 14)
	split.add_child(_build_2d_panel())
	split.add_child(_build_3d_panel())
	return split


func _build_2d_panel() -> Control:
	var card: VBoxContainer = VBoxContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var lbl: Label = Label.new()
	lbl.text = "2D Arena — Sprite Squash, Knockback, White Shader Flash, Shake2D & Zoom"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(lbl)

	var svc: SubViewportContainer = SubViewportContainer.new()
	svc.stretch = true
	svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_child(svc)

	var vp: SubViewport = SubViewport.new()
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(vp)

	var world_bg: ColorRect = ColorRect.new()
	world_bg.color = Color(0.10, 0.13, 0.20, 1.0)
	world_bg.size = Vector2(1600.0, 1200.0)
	world_bg.position = Vector2(-800.0, -600.0)
	vp.add_child(world_bg)

	_cam_2d = Camera2D.new()
	_cam_2d.enabled = true
	vp.add_child(_cam_2d)

	_target_2d = Node2D.new()
	vp.add_child(_target_2d)

	var body: Polygon2D = Polygon2D.new()
	body.polygon = PackedVector2Array([
		Vector2(-52.0, -52.0), Vector2(52.0, -52.0),
		Vector2(52.0, 52.0), Vector2(-52.0, 52.0),
	])
	body.color = Color(0.96, 0.62, 0.08, 1.0)
	_target_2d.add_child(body)

	var visor: Polygon2D = Polygon2D.new()
	visor.polygon = PackedVector2Array([
		Vector2(-30.0, -22.0), Vector2(30.0, -22.0),
		Vector2(30.0, -2.0), Vector2(-30.0, -2.0),
	])
	visor.color = Color(0.11, 0.16, 0.25, 1.0)
	_target_2d.add_child(visor)

	_particles_2d = CPUParticles2D.new()
	_particles_2d.emitting = false
	_particles_2d.one_shot = true
	_particles_2d.explosiveness = 0.92
	_particles_2d.amount = 28
	_particles_2d.lifetime = 0.45
	_particles_2d.spread = 180.0
	_particles_2d.initial_velocity_min = 120.0
	_particles_2d.initial_velocity_max = 310.0
	_particles_2d.scale_amount_min = 4.0
	_particles_2d.scale_amount_max = 9.0
	_particles_2d.color = Color(1.0, 0.85, 0.35, 1.0)
	_target_2d.add_child(_particles_2d)

	_player_2d = GodFeelPlayer.new()
	_target_2d.add_child(_player_2d)
	_player_2d.camera_2d_override = _player_2d.get_path_to(_cam_2d)
	return card


func _build_3d_panel() -> Control:
	var card: VBoxContainer = VBoxContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var lbl: Label = Label.new()
	lbl.text = "3D Arena — Mesh Squash, Knockback, 3D Overlay Flash, Shake3D & FOV"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(lbl)

	var svc: SubViewportContainer = SubViewportContainer.new()
	svc.stretch = true
	svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_child(svc)

	var vp: SubViewport = SubViewport.new()
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(vp)

	var env_node: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.11, 0.18, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.65, 0.85, 1.0)
	env.ambient_light_energy = 0.8
	env_node.environment = env
	vp.add_child(env_node)

	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-42.0, 32.0, 0.0)
	light.light_energy = 1.4
	vp.add_child(light)

	_cam_3d = Camera3D.new()
	_cam_3d.position = Vector3(0.0, 0.8, 4.2)
	_cam_3d.fov = 65.0
	vp.add_child(_cam_3d)
	_cam_3d.look_at(Vector3.ZERO, Vector3.UP)

	_target_3d = MeshInstance3D.new()
	var box_mesh: BoxMesh = BoxMesh.new()
	box_mesh.size = Vector3(1.35, 1.35, 1.35)
	_target_3d.mesh = box_mesh
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.06, 0.68, 0.94, 1.0)
	mat.roughness = 0.25
	mat.metallic = 0.2
	_target_3d.material_override = mat
	vp.add_child(_target_3d)

	_particles_3d = CPUParticles3D.new()
	_particles_3d.emitting = false
	_particles_3d.one_shot = true
	_particles_3d.explosiveness = 0.92
	_particles_3d.amount = 24
	_particles_3d.lifetime = 0.45
	_particles_3d.spread = 180.0
	_particles_3d.initial_velocity_min = 2.5
	_particles_3d.initial_velocity_max = 6.0
	var spark_mesh: BoxMesh = BoxMesh.new()
	spark_mesh.size = Vector3(0.12, 0.12, 0.12)
	_particles_3d.mesh = spark_mesh
	_target_3d.add_child(_particles_3d)

	_player_3d = GodFeelPlayer.new()
	_target_3d.add_child(_player_3d)
	_player_3d.camera_3d_override = _player_3d.get_path_to(_cam_3d)
	return card


func _build_bottom_controls() -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)

	_strike_btn = Button.new()
	_strike_btn.text = "💥 STRIKE TARGET (Space)"
	_strike_btn.custom_minimum_size = Vector2(240.0, 48.0)
	_strike_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_strike_btn.pressed.connect(_on_strike_pressed)
	row.add_child(_strike_btn)

	_ui_pop_player = GodFeelPlayer.new()
	var ui_preset: Resource = load("res://addons/godfeel/presets/ui_pop.tres")
	if ui_preset is GodFeelPreset:
		_ui_pop_player.preset = ui_preset as GodFeelPreset
	var pop_audio: GFAudio = GFAudio.new()
	pop_audio.streams = [_sfx_pop]
	pop_audio.volume_db = -6.0
	_ui_pop_player.feedbacks = [pop_audio]
	_strike_btn.add_child(_ui_pop_player)

	var boom_btn: Button = Button.new()
	boom_btn.text = "🧨 EXPLOSION (E)"
	boom_btn.custom_minimum_size = Vector2(170.0, 48.0)
	boom_btn.pressed.connect(_trigger_explosion)
	row.add_child(boom_btn)

	var spam_btn: Button = Button.new()
	spam_btn.text = "🧪 SPAM 10x TEST (S)"
	spam_btn.custom_minimum_size = Vector2(180.0, 48.0)
	spam_btn.pressed.connect(_on_spam_test_pressed)
	row.add_child(spam_btn)

	var reset_btn: Button = Button.new()
	reset_btn.text = "↺ Reset (R)"
	reset_btn.custom_minimum_size = Vector2(120.0, 48.0)
	reset_btn.pressed.connect(_on_reset_pressed)
	row.add_child(reset_btn)
	return row


func _apply_preset(preset_id: StringName) -> void:
	_active_preset = preset_id
	var path: String = "res://addons/godfeel/presets/%s.tres" % String(preset_id)
	var loaded: Resource = load(path)
	var preset_res: GodFeelPreset = loaded as GodFeelPreset if loaded is GodFeelPreset else null

	var p2d_fb: GFParticles = GFParticles.new()
	p2d_fb.particle_node_path = _player_2d.get_path_to(_particles_2d)
	var sfx_fb: GFAudio = GFAudio.new()
	sfx_fb.streams = [_sfx_boom if preset_id == &"explosion" else _sfx_hit]
	sfx_fb.volume_db = -3.0

	_player_2d.preset = preset_res
	_player_2d.feedbacks = [p2d_fb, sfx_fb]

	var p3d_fb: GFParticles = GFParticles.new()
	p3d_fb.particle_node_path = _player_3d.get_path_to(_particles_3d)
	_player_3d.preset = preset_res
	_player_3d.feedbacks = [p3d_fb]
	_refresh_hud()


func _on_toggle_godfeel() -> void:
	_godfeel_enabled = not _godfeel_enabled
	_refresh_hud()


func _on_strike_pressed() -> void:
	_hit_count += 1
	_hit_dir_sign = - _hit_dir_sign
	if not _godfeel_enabled:
		return
	var dir: Vector3 = Vector3(_hit_dir_sign, -0.15, 0.0)
	_player_2d.play(1.0, dir)
	_player_3d.play(1.0, dir * 0.03)
	_ui_pop_player.play()


func _trigger_explosion() -> void:
	_hit_count += 1
	if not _godfeel_enabled:
		return
	var prev: StringName = _active_preset
	_apply_preset(&"explosion")
	_player_2d.play(1.0, Vector3.UP)
	_player_3d.play(1.0, Vector3.UP * 0.04)
	_apply_preset(prev)


func _on_spam_test_pressed() -> void:
	_run_spam_async()


func _run_spam_async() -> void:
	for _i: int in range(10):
		_on_strike_pressed()
		var timer: SceneTreeTimer = get_tree().create_timer(0.04, true, false, true)
		await timer.timeout


func _on_reset_pressed() -> void:
	_hit_count = 0
	var mgr: Node = get_tree().root.get_node_or_null("GodFeel")
	if mgr is GodFeelManager:
		(mgr as GodFeelManager).reset_all()
	_player_2d.reset_state()
	_player_3d.reset_state()
	_ui_pop_player.reset_state()


func _refresh_hud() -> void:
	if is_instance_valid(_toggle_btn):
		_toggle_btn.text = (
			"⚡ GodFeel: ON  (Tab)" if _godfeel_enabled else "💤 GodFeel: OFF (Tab)"
		)
	for key: StringName in _preset_buttons.keys():
		var btn: Button = _preset_buttons[key]
		if is_instance_valid(btn):
			btn.disabled = (key == _active_preset)
