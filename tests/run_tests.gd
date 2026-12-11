extends SceneTree
## Master headless test runner for GodFeel.
## Usage: godot --headless --path . --script res://tests/run_tests.gd

const TestHarness = preload("res://tests/test_harness.gd")
const CoreEdgeTests = preload("res://tests/test_core_edge_cases.gd")
const ParityPresetTests = preload("res://tests/test_parity_and_presets.gd")


func _initialize() -> void:
	_run_all_async()


func _run_all_async() -> void:
	var harness: TestHarness = TestHarness.new()
	await harness.wait_frames(self, 2)

	var autoload: GodFeelManager = _resolve_autoload()
	harness.assert_true(autoload != null, "GodFeel Autoload is mounted at /root/GodFeel")

	if autoload != null:
		var edge_suite: CoreEdgeTests = CoreEdgeTests.new()
		await edge_suite.run_all(self, harness, autoload)

		var parity_suite: ParityPresetTests = ParityPresetTests.new()
		await parity_suite.run_all(self, harness, autoload)

		autoload.reset_all()

	await harness.wait_frames(self, 3)
	Engine.time_scale = 1.0
	var total_passed: int = harness.passed
	var total_failed: int = harness.failed
	print("\n==============================================")
	print("GodFeel Headless Test Suite: %d passed, %d failed" % [total_passed, total_failed])
	print("==============================================")
	quit(0 if total_failed == 0 else 1)


func _resolve_autoload() -> GodFeelManager:
	var existing: Node = root.get_node_or_null("GodFeel")
	if existing is GodFeelManager:
		return existing as GodFeelManager
	var fallback: GodFeelManager = GodFeelManager.new()
	fallback.name = "GodFeel"
	root.add_child(fallback)
	return fallback