extends SceneTree

const CORE_SCRIPTS: PackedStringArray = [
	"res://addons/godfeel/plugin.gd",
	"res://addons/godfeel/core/godfeel_state_vault.gd",
	"res://addons/godfeel/core/godfeel_service.gd",
	"res://addons/godfeel/core/godfeel_context.gd",
	"res://addons/godfeel/core/godfeel_feedback.gd",
	"res://addons/godfeel/core/godfeel_preset.gd",
	"res://addons/godfeel/core/godfeel_player.gd",
	"res://addons/godfeel/core/godfeel_manager.gd",
	"res://addons/godfeel/shaders/gf_screen_fx.gdshader",
	"res://addons/godfeel/shaders/gf_hit_flash_2d.gdshader",
	"res://addons/godfeel/shaders/gf_hit_flash_3d.gdshader",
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
	"res://addons/godfeel/presets/light_hit.tres",
	"res://addons/godfeel/presets/heavy_hit.tres",
	"res://addons/godfeel/presets/ui_pop.tres",
	"res://addons/godfeel/presets/explosion.tres",
]


func _initialize() -> void:
	var passed: int = 0
	var failed: int = 0

	var cfg: ConfigFile = ConfigFile.new()
	var err: Error = cfg.load("res://addons/godfeel/plugin.cfg")
	if err == OK and str(cfg.get_value("plugin", "name", "")) == "GodFeel":
		print("[PASS] plugin.cfg loads cleanly as GodFeel")
		passed += 1
	else:
		push_error("[FAIL] Could not load addons/godfeel/plugin.cfg (err=%d)" % err)
		failed += 1

	for path: String in CORE_SCRIPTS:
		var script_res: Resource = load(path)
		if script_res != null:
			print("[PASS] Compiled strictly: %s" % path)
			passed += 1
		else:
			push_error("[FAIL] Failed to compile: %s" % path)
			failed += 1

	print("GodFeel Core Check: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)