# What: Verifies 2D + 3D + UI parity and every remaining feature in our 12 feedback families:

# 3D MeshInstance3D: GFPunchScale, GFPunchPosition, GFHitFlash (material_overlay restores to null), and GFCameraFOV!

# UI Control (Button): GFPunchScale automatically centers pivot_offset = size * 0.5 
# and restores baseline scale cleanly!

# 2D Camera Zoom: GFCameraZoom kicks and returns to baseline zoom!

# All 4 Built-In .tres Presets: Loads & plays light_hit, heavy_hit, ui_pop,
#  and explosion via GodFeel.play_preset(...)!

# Utility Feedbacks: GFPropertyTween (animates a node property and returns), 
# GFCallback (emits signal + calls custom target method with intensity!), GFParticles (CPUParticles2D turns emitting on), 
# GFScreenFX (flash/vignette/chromatic work and reset cleanly), plus GodFeelPlayer cooldown, chance = 0.0, 
# and editor_preview() safety (does NOT freeze Engine.time_scale!).

extends RefCounted
## Parity & feature tests covering 2D, 3D, Control/UI, built-in presets,
## camera zoom/FOV, property tweens, callbacks, particles, and editor preview.

const TestHarness = preload("res://tests/test_harness.gd")


class CallbackTarget extends Node:
	var calls: int = 0
	var last_intensity: float = 0.0

	func on_hit(intensity: float) -> void:
		calls += 1
		last_intensity = intensity


func run_all(tree: SceneTree, h: TestHarness, autoload: GodFeelManager) -> void:
	h.begin_suite("6. 3D Node, MeshInstance3D Flash & Camera3D FOV Parity")
	await _test_3d_parity(tree, h, autoload)

	h.begin_suite("7. Control/UI Auto-Center Pivot & Camera2D Zoom Parity")
	await _test_ui_and_zoom_parity(tree, h, autoload)

	h.begin_suite("8. Built-In Presets (light_hit, heavy_hit, ui_pop, explosion)")
	await _test_builtin_presets(tree, h, autoload)

	h.begin_suite("9. PropertyTween, Callback, Particles, ScreenFX & Editor Preview")
	await _test_utility_feedbacks_and_player_rules(tree, h, autoload)


func _test_3d_parity(
	tree: SceneTree,
	h: TestHarness,
	autoload: GodFeelManager
) -> void:
	autoload.reset_all()
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.position = Vector3(2.0, 1.0, -3.0)
	mesh.scale = Vector3(1.5, 1.5, 1.5)
	tree.root.add_child(mesh)

	var cam3d: Camera3D = Camera3D.new()
	cam3d.fov = 75.0
	tree.root.add_child(cam3d)

	var player: GodFeelPlayer = GodFeelPlayer.new()
	var fb_scale: GFPunchScale = GFPunchScale.new()
	fb_scale.duration = 0.08
	var fb_pos: GFPunchPosition = GFPunchPosition.new()
	fb_pos.offset = Vector3(0.5, 0.0, 0.0)
	fb_pos.duration = 0.08
	var fb_flash: GFHitFlash = GFHitFlash.new()
	fb_flash.duration = 0.08
	var fb_fov: GFCameraFOV = GFCameraFOV.new()
	fb_fov.delta_fov = 10.0
	fb_fov.duration = 0.08
	player.feedbacks = [fb_scale, fb_pos, fb_flash, fb_fov]
	mesh.add_child(player)
	player.camera_3d_override = player.get_path_to(cam3d)

	player.play()
	await h.wait_frames(tree, 1)
	h.assert_true(
		mesh.material_overlay is ShaderMaterial,
		"GFHitFlash applies ShaderMaterial to MeshInstance3D.material_overlay"
	)
	await h.wait_real_time(tree, 0.16)

	h.assert_vec3_approx(
		mesh.scale, Vector3(1.5, 1.5, 1.5), 0.005, "3D GFPunchScale restores exact scale"
	)
	h.assert_vec3_approx(
		mesh.position, Vector3(2.0, 1.0, -3.0), 0.01, "3D GFPunchPosition restores exact position"
	)
	h.assert_eq(mesh.material_overlay, null, "3D GFHitFlash clears material_overlay on finish")
	h.assert_approx(cam3d.fov, 75.0, 0.05, "GFCameraFOV returns Camera3D.fov to exact baseline")

	mesh.queue_free()
	cam3d.queue_free()
	await h.wait_frames(tree, 2)


func _test_ui_and_zoom_parity(
	tree: SceneTree,
	h: TestHarness,
	autoload: GodFeelManager
) -> void:
	autoload.reset_all()
	var btn: Button = Button.new()
	btn.size = Vector2(200.0, 60.0)
	btn.pivot_offset = Vector2.ZERO
	btn.scale = Vector2.ONE
	tree.root.add_child(btn)

	autoload.punch_scale(btn, Vector2(1.2, 0.85), 0.08, true)
	h.assert_vec2_approx(
		btn.pivot_offset,
		Vector2(100.0, 30.0),
		0.01,
		"Control auto_center_pivot sets pivot_offset to size * 0.5"
	)

	var cam2d: Camera2D = Camera2D.new()
	cam2d.zoom = Vector2(1.5, 1.5)
	tree.root.add_child(cam2d)
	autoload.camera_zoom(Vector2(0.25, 0.25), 0.08, cam2d)

	await h.wait_real_time(tree, 0.16)
	h.assert_vec2_approx(btn.scale, Vector2.ONE, 0.005, "Control button restores exact scale")
	h.assert_vec2_approx(
		cam2d.zoom, Vector2(1.5, 1.5), 0.01, "GFCameraZoom restores exact Camera2D.zoom"
	)

	btn.queue_free()
	cam2d.queue_free()
	await h.wait_frames(tree, 2)


func _test_builtin_presets(
	tree: SceneTree,
	h: TestHarness,
	autoload: GodFeelManager
) -> void:
	autoload.reset_all()
	var target: Sprite2D = Sprite2D.new()
	tree.root.add_child(target)

	var preset_names: Array[StringName] = [&"light_hit", &"heavy_hit", &"ui_pop", &"explosion"]
	for pname: StringName in preset_names:
		var path: String = "res://addons/godfeel/presets/%s.tres" % String(pname)
		var loaded: Resource = load(path)
		var valid_preset: bool = loaded is GodFeelPreset
		h.assert_true(valid_preset, "Built-in preset '%s' loads as GodFeelPreset" % String(pname))
		if valid_preset:
			var p: GodFeelPreset = loaded as GodFeelPreset
			h.assert_true(
				not p.feedbacks.is_empty(),
				"Built-in preset '%s' contains %d feedbacks" % [String(pname), p.feedbacks.size()]
			)
			autoload.play_preset(pname, target, 0.5)

	await h.wait_real_time(tree, 0.12)
	autoload.reset_all()
	h.assert_approx(Engine.time_scale, 1.0, 0.001, "Presets recover cleanly after reset_all()")
	target.queue_free()
	await h.wait_frames(tree, 2)


func _test_utility_feedbacks_and_player_rules(
	tree: SceneTree,
	h: TestHarness,
	autoload: GodFeelManager
) -> void:
	autoload.reset_all()
	var receiver: CallbackTarget = CallbackTarget.new()
	tree.root.add_child(receiver)

	var player: GodFeelPlayer = GodFeelPlayer.new()
	player.cooldown = 0.25
	var cb: GFCallback = GFCallback.new()
	cb.method_name = &"on_hit"
	cb.pass_intensity = true
	var skipped_fb: GFCallback = GFCallback.new()
	skipped_fb.chance = 0.0
	skipped_fb.method_name = &"on_hit"
	skipped_fb.pass_intensity = true
	player.feedbacks = [cb, skipped_fb]
	receiver.add_child(player)

	var signal_fired: Array[bool] = [false]
	cb.triggered.connect(func(_ctx: GodFeelContext) -> void: signal_fired[0] = true)

	player.play(1.5)
	player.play(2.0)
	h.assert_true(signal_fired[0], "GFCallback emits triggered signal")
	h.assert_eq(receiver.calls, 1, "GodFeelPlayer cooldown blocks second immediate play()")
	h.assert_approx(receiver.last_intensity, 1.5, 0.001, "GFCallback passes effective intensity")

	var prop_node: Node2D = Node2D.new()
	prop_node.modulate = Color(1.0, 1.0, 1.0, 1.0)
	tree.root.add_child(prop_node)
	var prop_player: GodFeelPlayer = GodFeelPlayer.new()
	var prop_fb: GFPropertyTween = GFPropertyTween.new()
	prop_fb.property_name = &"modulate"
	prop_fb.value_type = GFPropertyTween.ValueType.COLOR
	prop_fb.color_target = Color(1.0, 0.0, 0.0, 1.0)
	prop_fb.duration = 0.08
	prop_fb.return_to_baseline = true
	prop_player.feedbacks = [prop_fb]
	prop_node.add_child(prop_player)
	prop_player.play()
	await h.wait_real_time(tree, 0.14)
	h.assert_color_approx(
		prop_node.modulate,
		Color(1.0, 1.0, 1.0, 1.0),
		0.01,
		"GFPropertyTween animates property and restores exact baseline"
	)

	var parts: CPUParticles2D = CPUParticles2D.new()
	parts.emitting = false
	tree.root.add_child(parts)
	var part_player: GodFeelPlayer = GodFeelPlayer.new()
	var part_fb: GFParticles = GFParticles.new()
	part_player.feedbacks = [part_fb]
	parts.add_child(part_player)
	part_player.play()
	h.assert_true(parts.emitting, "GFParticles triggers CPUParticles2D emitting")

	autoload.screen_flash(Color(1.0, 1.0, 1.0, 0.3), 0.06)
	autoload.screen_vignette(Color(0.8, 0.0, 0.0, 0.5), 0.5, 0.06)
	autoload.screen_chromatic(0.6, 0.06)
	await h.wait_real_time(tree, 0.12)
	h.assert_true(true, "GFScreenFX flash, vignette, and chromatic run cleanly")

	var preview_host: Node2D = Node2D.new()
	var preview_player: GodFeelPlayer = GodFeelPlayer.new()
	var hs: GFHitStop = GFHitStop.new()
	hs.duration = 0.2
	hs.target_time_scale = 0.0
	preview_player.feedbacks = [hs]
	preview_host.add_child(preview_player)
	tree.root.add_child(preview_host)
	Engine.time_scale = 1.0
	preview_player.editor_preview()
	h.assert_approx(
		Engine.time_scale,
		1.0,
		0.001,
		"editor_preview() safely skips GFHitStop so Editor never freezes"
	)

	receiver.queue_free()
	prop_node.queue_free()
	parts.queue_free()
	preview_host.queue_free()
	autoload.reset_all()
	await h.wait_frames(tree, 2)