# What: Reusable mini referee that checks test expectations and prints clear [PASS] / [FAIL] lines.

# Why no class_name: We intentionally skip class_name in tests/ 
# so test helpers never show up inside a game developer’s Godot "Add Node" menu!

extends RefCounted
## Lightweight headless assertion and frame-stepping harness for GodFeel tests.

var passed: int = 0
var failed: int = 0
var _current_suite: String = ""


func begin_suite(suite_name: String) -> void:
	_current_suite = suite_name
	print("\n--- %s ---" % suite_name)


func assert_true(condition: bool, label: String) -> void:
	if condition:
		passed += 1
		print("[PASS] %s" % label)
		return
	failed += 1
	push_error("[FAIL] (%s) %s" % [_current_suite, label])


func assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		passed += 1
		print("[PASS] %s" % label)
		return
	failed += 1
	push_error(
		"[FAIL] (%s) %s -> expected %s, got %s"
		% [_current_suite, label, str(expected), str(actual)]
	)


func assert_approx(
	actual: float,
	expected: float,
	epsilon: float,
	label: String
) -> void:
	if absf(actual - expected) <= epsilon:
		passed += 1
		print("[PASS] %s" % label)
		return
	failed += 1
	push_error(
		"[FAIL] (%s) %s -> expected %.5f, got %.5f"
		% [_current_suite, label, expected, actual]
	)


func assert_vec2_approx(
	actual: Vector2,
	expected: Vector2,
	epsilon: float,
	label: String
) -> void:
	if actual.distance_to(expected) <= epsilon:
		passed += 1
		print("[PASS] %s" % label)
		return
	failed += 1
	push_error(
		"[FAIL] (%s) %s -> expected %s, got %s"
		% [_current_suite, label, str(expected), str(actual)]
	)


func assert_vec3_approx(
	actual: Vector3,
	expected: Vector3,
	epsilon: float,
	label: String
) -> void:
	if actual.distance_to(expected) <= epsilon:
		passed += 1
		print("[PASS] %s" % label)
		return
	failed += 1
	push_error(
		"[FAIL] (%s) %s -> expected %s, got %s"
		% [_current_suite, label, str(expected), str(actual)]
	)


func assert_color_approx(
	actual: Color,
	expected: Color,
	epsilon: float,
	label: String
) -> void:
	var diff: float = (
		absf(actual.r - expected.r)
		+ absf(actual.g - expected.g)
		+ absf(actual.b - expected.b)
		+ absf(actual.a - expected.a)
	)
	if diff <= epsilon:
		passed += 1
		print("[PASS] %s" % label)
		return
	failed += 1
	push_error(
		"[FAIL] (%s) %s -> expected %s, got %s"
		% [_current_suite, label, str(expected), str(actual)]
	)


func wait_frames(tree: SceneTree, frame_count: int) -> void:
	for _i: int in range(frame_count):
		await tree.process_frame


func wait_real_time(tree: SceneTree, seconds: float) -> void:
	var timer: SceneTreeTimer = tree.create_timer(seconds, true, false, true)
	await timer.timeout