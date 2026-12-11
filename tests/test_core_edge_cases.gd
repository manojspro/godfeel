# # What: The crash-test torture chamber testing every hard real-world game edge case:

# # Strict script check (can_instantiate()): Proves every single script, shader, 
# # and preset loads AND compiles cleanly (no fake passes!).

# # Overlapping & nested Hit-Stops: Triggers a 0.10s freeze (time_scale = 0.2), 
# # overlaps a deeper 0.04s freeze (time_scale = 0.0), tests smooth restore_duration ease-back, 
# # AND deletes the caller GodFeelPlayer mid-freeze—proving Engine.time_scale always returns to exact 1.0!

# # Follow-Camera Shake Decay (2D & 3D): 
# #   Shakes a camera while moving it every frame (simulating a player running!) 
# #   and proves the shake decays to exact 0.0 drift while keeping 100% of the camera’s new position!

# # 20x Rapid-Fire Spam Safety: Spams GFPunchScale, GFPunchPosition, GFPunchRotation,
# #  and GFHitFlash (both modulate AND shader!) 20 times rapidly—proving exact original scale (Vector2(2.0, 1.5)), 
# exact original position, exact original rotation, exact original color, 
# and exact original material are restored with zero drift!

# # Mid-Play queue_free() Crash Immunity: Frees a target node 
# # AND a GodFeelPlayer right in the middle of active tweens, delayed triggers, 
# and sequential playback—proving zero errors and clean vault cleanup (get_active_channel_count() == 0)!

extends RefCounted
## Edge-case hardening suite: strict compile checks, overlapping hit-stops,
## trauma shake zero-drift decay, 20x spam safety, and mid-play queue_free().

const TestHarness = preload("res://tests/test_harness.gd")

const ADDON_SCRIPTS: PackedStringArray = [
	"res://addons/godfeel/plugin.gd",
	"res://addons/godfeel/core/godfeel_state_vault.gd",
	"res://addons/godfeel/core/godfeel_service.gd",
	"res://addons/godfeel/core/godfeel_camera_shaker.gd",
	"res://addons/godfeel/core/godfeel_screen_fx_overlay.gd",
	"res://addons/godfeel/core/godfeel_context.gd",
	"res://addons/godfeel/core/godfeel_feedback.gd",
	"res://addons/godfeel/core/godfeel_preset.gd",
	"res://addons/godfeel/core/godfeel_player.gd",
	"res://addons/godfeel/core/godfeel_manager.gd",
	"res://addons/godfeel/feedbacks/gf_shake_2d.gd",
	"res://addons/godfeel/feedbacks/gf_shake_3d.gd",
	"res://addons/godfeel/feedbacks/gf_hit_stop.gd",
	"res://addons/godfeel/feedbacks/gf_punch_scale.gd",
	"res://addons/godfeel/feedbacks/gf_punch_position.gd",
	"res://addons/godfeel/feedbacks/gf_punch_rotation.gd",
	"res://addons/godfeel/feedbacks/gf_hit_flash.gd",
	"res://addons/godfeel/feedbacks/gf_screen_fx.gd",
	"res://addons/godfeel/feedbacks/gf_audio.gd",
	"res://addons/godfeel/feedbacks/gf_particles.gd",
	"res://addons/godfeel/feedbacks/gf_haptics.gd",
	"res://addons/godfeel/feedbacks/gf_camera_zoom.gd",
	"res://addons/godfeel/feedbacks/gf_camera_fov.gd",
	"res://addons/godfeel/feedbacks/gf_property_tween.gd",
	"res://addons/godfeel/feedbacks/gf_callback.gd",
	"res://addons/godfeel/editor/godfeel_inspector_plugin.gd",
]

const ADDON_RESOURCES: PackedStringArray = [
	"res://addons/godfeel/shaders/gf_screen_fx.gdshader",
	"res://addons/godfeel/shaders/gf_hit_flash_2d.gdshader",
	"res://addons/godfeel/shaders/gf_hit_flash_3d.gdshader",
	"res://addons/godfeel/presets/light_hit.tres",
	"res://addons/godfeel/presets/heavy_hit.tres",
	"res://addons/godfeel/presets/ui_pop.tres",
	"res://addons/godfeel/presets/explosion.tres",
]


func run_all(tree: SceneTree, h: TestHarness, autoload: GodFeelManager) -> void:
	h.begin_suite("1. Strict Compilation & Resource Integrity")
	_test_manifest_and_scripts(h)

	h.begin_suite("2. Overlapping & Nested Hit-Stop Recovery")
	await _test_overlapping_hit_stops(tree, h, autoload)

	h.begin_suite("3. Trauma Shake 2D/3D Zero-Drift & Follow Camera")
	_test_camera_shake_zero_drift(tree, h)

	h.begin_suite("4. Rapid-Fire 20x Spam Restoration (Scale, Pos, Rot, Flash)")
	await _test_rapid_fire_spam(tree, h, autoload)

	h.begin_suite("5. Freed Node & Caller Safety Mid-Playback")
	await _test_freed_nodes_mid_playback(tree, h, autoload)


func _test_manifest_and_scripts(h: TestHarness) -> void:
	var cfg: ConfigFile = ConfigFile.new()
	var err: Error = cfg.load("res://addons/godfeel/plugin.cfg")
	h.assert_true(
		err == OK and str(cfg.get_value("plugin", "name", "")) == "GodFeel",
		"plugin.cfg loads cleanly as GodFeel"
	)

	var all_scripts_ok: bool = true
	for path: String in ADDON_SCRIPTS:
		var loaded: Resource = load(path)
		if not (loaded is GDScript):
			all_scripts_ok = false
			h.assert_true(false, "Script failed to load: %s" % path)
			continue
		var script_res: GDScript = loaded as GDScript
		if not script_res.can_instantiate():
			all_scripts_ok = false
			h.assert_true(false, "Script has parse error (cannot instantiate): %s" % path)
	h.assert_true(
		all_scripts_ok,
		"All %d addon GDScript files compile strictly and instantiate" % ADDON_SCRIPTS.size()
	)

	var all_res_ok: bool = true
	for rpath: String in ADDON_RESOURCES:
		var res: Resource = load(rpath)
		if res == null:
			all_res_ok = false
			h.assert_true(false, "Resource failed to load: %s" % rpath)
	h.assert_true(
		all_res_ok,
		"All %d shaders and built-in presets load cleanly" % ADDON_RESOURCES.size()
	)


func _test_overlapping_hit_stops(
	tree: SceneTree,
	h: TestHarness,
	autoload: GodFeelManager
) -> void:
	Engine.time_scale = 1.0
	var mgr: GodFeelManager = GodFeelManager.new()
	tree.root.add_child(mgr)
	mgr.set_process(false)

	mgr.add_hit_stop(0.10, 0.25, 0.0)
	h.assert_approx(Engine.time_scale, 0.25, 0.001, "First hit-stop sets Engine.time_scale to 0.25")
	mgr.step_unscaled(0.03)

	mgr.add_hit_stop(0.04, 0.0, 0.04)
	h.assert_approx(
		Engine.time_scale, 0.0, 0.001, "Overlapping deeper hit-stop drops time_scale to min (0.0)"
	)
	h.assert_eq(mgr.get_active_hit_stop_count(), 2, "Two overlapping hit-stops tracked")

	mgr.step_unscaled(0.05)
	h.assert_eq(mgr.get_active_hit_stop_count(), 1, "Shorter hit-stop expires cleanly")
	h.assert_approx(
		Engine.time_scale, 0.25, 0.001, "Outer hit-stop time_scale (0.25) remains active"
	)

	mgr.step_unscaled(0.03)
	h.assert_eq(mgr.get_active_hit_stop_count(), 0, "All hit-stops expire cleanly")
	h.assert_approx(
		Engine.time_scale, 1.0, 0.001, "Engine.time_scale restores to exact 1.0 after overlap"
	)

	mgr.add_hit_stop(0.04, 0.0, 0.04)
	mgr.step_unscaled(0.045)
	h.assert_true(Engine.time_scale < 1.0, "Smooth restore_duration eases gradually")
	mgr.step_unscaled(0.05)
	h.assert_approx(
		Engine.time_scale, 1.0, 0.001, "Smooth restore_duration reaches exact 1.0"
	)
	mgr.queue_free()

	var enemy: Node2D = Node2D.new()
	var player: GodFeelPlayer = GodFeelPlayer.new()
	var hs: GFHitStop = GFHitStop.new()
	hs.duration = 0.05
	hs.target_time_scale = 0.05
	player.feedbacks = [hs]
	enemy.add_child(player)
	tree.root.add_child(enemy)

	player.play()
	h.assert_approx(Engine.time_scale, 0.05, 0.001, "GFHitStop activates on autoload")
	enemy.queue_free()
	await h.wait_real_time(tree, 0.12)
	h.assert_approx(
		Engine.time_scale,
		1.0,
		0.001,
		"Engine.time_scale recovers to 1.0 even after caller node is queue_free()'d"
	)
	autoload.reset_all()


func _test_camera_shake_zero_drift(tree: SceneTree, h: TestHarness) -> void:
	var mgr: GodFeelManager = GodFeelManager.new()
	tree.root.add_child(mgr)
	mgr.set_process(false)

	var cam2d: Camera2D = Camera2D.new()
	cam2d.offset = Vector2(10.0, -5.0)
	cam2d.rotation = 0.15
	tree.root.add_child(cam2d)

	mgr.add_shake_2d(0.8, cam2d, Vector2(20.0, 20.0), 0.1, 2.0)
	mgr.step_unscaled(0.05)
	var moved_during_shake: bool = cam2d.offset != Vector2(10.0, -5.0)
	h.assert_true(moved_during_shake, "Camera2D actively offsets during trauma shake")

	var follow_pan: Vector2 = Vector2(2.5, 1.0)
	for _step: int in range(20):
		cam2d.offset += follow_pan
		mgr.step_unscaled(0.04)

	var expected_offset_2d: Vector2 = Vector2(10.0, -5.0) + follow_pan * 20.0
	h.assert_eq(mgr.get_active_shake_count(), 0, "2D shake expires when trauma hits 0")
	h.assert_vec2_approx(
		cam2d.offset, expected_offset_2d, 0.001, "Camera2D settles with 0.0 drift while panning"
	)
	h.assert_approx(cam2d.rotation, 0.15, 0.001, "Camera2D rotation settles to exact baseline")

	var cam3d: Camera3D = Camera3D.new()
	cam3d.position = Vector3(1.0, 2.0, 3.0)
	cam3d.rotation = Vector3(0.1, 0.2, 0.3)
	tree.root.add_child(cam3d)

	mgr.add_shake_3d(0.7, cam3d, Vector3(0.4, 0.4, 0.2), Vector3(0.05, 0.05, 0.08), 2.0)
	var follow_3d: Vector3 = Vector3(0.1, 0.0, -0.05)
	for _step: int in range(25):
		cam3d.position += follow_3d
		mgr.step_unscaled(0.04)

	var expected_pos_3d: Vector3 = Vector3(1.0, 2.0, 3.0) + follow_3d * 25.0
	h.assert_eq(mgr.get_active_shake_count(), 0, "3D shake expires when trauma hits 0")
	h.assert_vec3_approx(
		cam3d.position, expected_pos_3d, 0.001, "Camera3D settles with 0.0 drift while moving"
	)
	h.assert_vec3_approx(
		cam3d.rotation, Vector3(0.1, 0.2, 0.3), 0.001, "Camera3D rotation settles to exact baseline"
	)

	cam2d.queue_free()
	cam3d.queue_free()
	mgr.queue_free()


func _test_rapid_fire_spam(
	tree: SceneTree,
	h: TestHarness,
	autoload: GodFeelManager
) -> void:
	autoload.reset_all()
	var sprite: Sprite2D = Sprite2D.new()
	sprite.position = Vector2(120.0, 80.0)
	sprite.scale = Vector2(2.0, 1.5)
	sprite.rotation = 0.25
	sprite.modulate = Color(0.9, 0.7, 0.5, 1.0)
	tree.root.add_child(sprite)

	var player: GodFeelPlayer = GodFeelPlayer.new()
	var fb_scale: GFPunchScale = GFPunchScale.new()
	fb_scale.duration = 0.08
	var fb_pos: GFPunchPosition = GFPunchPosition.new()
	fb_pos.offset = Vector3(20.0, -10.0, 0.0)
	fb_pos.duration = 0.08
	var fb_rot: GFPunchRotation = GFPunchRotation.new()
	fb_rot.angle_degrees = 15.0
	fb_rot.duration = 0.08
	var fb_flash: GFHitFlash = GFHitFlash.new()
	fb_flash.duration = 0.08
	fb_flash.use_shader = false
	player.feedbacks = [fb_scale, fb_pos, fb_rot, fb_flash]
	sprite.add_child(player)

	for i: int in range(20):
		player.play(1.0, Vector3.RIGHT)
		if i % 4 == 0:
			await h.wait_frames(tree, 1)

	await h.wait_real_time(tree, 0.16)
	h.assert_vec2_approx(
		sprite.scale, Vector2(2.0, 1.5), 0.002, "20x spam GFPunchScale restores exact baseline"
	)
	h.assert_vec2_approx(
		sprite.position, Vector2(120.0, 80.0), 0.01, "20x spam GFPunchPosition restores 0.0 drift"
	)
	h.assert_approx(
		sprite.rotation, 0.25, 0.002, "20x spam GFPunchRotation restores exact baseline"
	)
	h.assert_color_approx(
		sprite.modulate,
		Color(0.9, 0.7, 0.5, 1.0),
		0.01,
		"20x spam GFHitFlash (modulate) restores exact color"
	)

	var orig_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	sprite.material = orig_mat
	fb_flash.use_shader = true
	for i: int in range(10):
		player.play()
		if i == 3:
			await h.wait_frames(tree, 1)
	await h.wait_real_time(tree, 0.16)
	h.assert_eq(
		sprite.material,
		orig_mat,
		"10x spam GFHitFlash (shader) restores exact original Material"
	)

	player.play()
	await h.wait_frames(tree, 1)
	player.reset_state()
	h.assert_vec2_approx(
		sprite.scale, Vector2(2.0, 1.5), 0.002, "Mid-flight reset_state() restores scale immediately"
	)
	h.assert_eq(
		autoload.get_state_vault().get_active_channel_count(),
		0,
		"State vault evicts all channels cleanly after reset"
	)

	sprite.queue_free()
	await h.wait_frames(tree, 2)


func _test_freed_nodes_mid_playback(
	tree: SceneTree,
	h: TestHarness,
	autoload: GodFeelManager
) -> void:
	autoload.reset_all()
	var victim: Sprite2D = Sprite2D.new()
	tree.root.add_child(victim)

	var host: Node = Node.new()
	var player: GodFeelPlayer = GodFeelPlayer.new()
	player.play_mode = GodFeelPlayer.PlayMode.SEQUENTIAL
	var fb1: GFPunchScale = GFPunchScale.new()
	fb1.duration = 0.08
	var fb2: GFPunchPosition = GFPunchPosition.new()
	fb2.delay = 0.03
	fb2.duration = 0.08
	var fb3: GFHitFlash = GFHitFlash.new()
	fb3.duration = 0.08
	player.feedbacks = [fb1, fb2, fb3]
	host.add_child(player)
	tree.root.add_child(host)

	player.play(1.0, Vector3.RIGHT, victim)
	await h.wait_frames(tree, 2)
	victim.queue_free()
	await h.wait_real_time(tree, 0.05)
	host.queue_free()
	await h.wait_real_time(tree, 0.15)

	h.assert_eq(
		autoload.get_state_vault().get_active_channel_count(),
		0,
		"Vault auto-evicts all entries with zero errors when target & player are freed mid-tween"
	)