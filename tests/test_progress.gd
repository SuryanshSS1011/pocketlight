extends GutTest
## Story state, puzzles and save data (no scene needed).

const Progress = preload("res://scripts/progress.gd")
var state


func before_each() -> void:
	state = Progress.new()


func test_new_journey_is_incomplete() -> void:
	assert_false(state.complete())


func test_walking_is_free_but_tools_drain() -> void:
	state.drain(60, false, false)
	assert_eq(state.battery, 100.0, "Walking and exploring must not cost battery")
	state.drain(10, true, true)
	assert_lt(state.battery, 90.0, "Powered tools must drain battery")


func test_gentle_mode_drains_slower() -> void:
	var gentle = Progress.new()
	gentle.gentle = true
	state.drain(10, true, false)
	gentle.drain(10, true, false)
	assert_gt(gentle.battery, state.battery)


func test_circuit_solution() -> void:
	assert_false(state.rotate(0), "One switch must not complete the circuit")
	state.rotate(1)
	state.rotate(1)
	assert_true(state.rotate(2), "Right-down-right must repair the circuit")


func test_melody() -> void:
	assert_eq(state.press_note(2), -1)
	assert_true(state.notes.is_empty(), "Incorrect notes must reset the melody")
	assert_eq(state.press_note(0), 0)
	assert_eq(state.press_note(2), 0)
	assert_eq(state.press_note(1), 1, "Low-high-middle must restore the song")
	assert_true(state.tuned)


func test_memories_are_unique() -> void:
	for id in ["postcard", "song", "photograph"]:
		assert_true(state.collect(id))
	assert_false(state.collect("postcard"))
	assert_false(state.collect("unknown"))


func test_ending_needs_every_resolution() -> void:
	for id in ["postcard", "song", "photograph"]:
		state.collect(id)
	state.tuned = true
	assert_false(state.complete(), "Pip must receive his postcard first")
	state.delivered = true
	assert_true(state.complete())


func test_echoes_are_valid_and_unique() -> void:
	assert_true(state.record_echo("garden_echo"))
	assert_false(state.record_echo("garden_echo"))
	assert_false(state.record_echo("unknown"))


func test_save_round_trip() -> void:
	for id in ["postcard", "song", "photograph"]:
		state.collect(id)
	state.tuned = true
	state.delivered = true
	state.finished = true
	state.record_echo("garden_echo")
	var restored = Progress.new()
	restored.restore(state.serialize())
	assert_true(restored.complete())
	assert_true(restored.finished)
	assert_eq(restored.echoes, ["garden_echo"])


func test_restore_rejects_bad_data() -> void:
	state.restore({"battery": 9999, "lens": true, "circuit": [7, -3], "memories": ["nope"], "bridge": true})
	assert_eq(state.battery, 100.0)
	assert_false(state.lens, "Lens needs the repair first")
	assert_false(state.bridge, "Bridge needs Pip first")
	assert_eq(state.circuit, [0, 0, 0])
	assert_true(state.memories.is_empty())
