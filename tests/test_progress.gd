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


## Quarter turns that take the scrambled workbench to a closed circuit.
const CIRCUIT_MOVES := {0: 1, 1: 1, 5: 2, 6: 2, 10: 1, 11: 1}


func test_circuit_starts_broken() -> void:
	assert_false(state.circuit_closed(), "The workbench starts scrambled")
	assert_eq(state.powered_wires().count(true), 0, "No power reaches the first tile yet")


func test_circuit_solution() -> void:
	var closed := false
	var moves := 0
	for index in CIRCUIT_MOVES:
		for i in CIRCUIT_MOVES[index]:
			closed = state.rotate_wire(index)
			moves += 1
			if moves < 8:
				assert_false(closed, "Not closed until the last wire turns")
	assert_true(closed, "Battery to lantern path closes the circuit")
	assert_eq(moves, 8)


func test_powered_wires_follow_matching_ends() -> void:
	state.rotate_wire(0)
	assert_true(state.powered_wires()[0], "First tile turned to face the battery carries power")
	assert_false(state.powered_wires()[1], "A tile whose wires don't meet stays dark")
	state.rotate_wire(1)
	assert_true(state.powered_wires()[1], "Matching ends pass the current on")


func test_wire_turns_wrap() -> void:
	for i in 4:
		state.rotate_wire(3)
	assert_eq(state.wires[3], int(Progress.WIRE_START[3]))
	assert_eq(Progress.turn(Progress.N, 1), Progress.E)
	assert_eq(Progress.turn(Progress.W, 1), Progress.N)


func test_melody_rounds_grow() -> void:
	assert_eq(state.press_note(2), -1)
	assert_true(state.notes.is_empty(), "Incorrect notes must reset the round")
	for round in Progress.ROUNDS.size():
		var length: int = Progress.ROUNDS[round]
		for i in length - 1:
			assert_eq(state.press_note(Progress.SONG[i]), 0)
		var result: int = state.press_note(Progress.SONG[length - 1])
		assert_eq(result, 1 if round == Progress.ROUNDS.size() - 1 else 2)
	assert_true(state.tuned, "Three rounds restore the song")


func test_wrong_note_keeps_the_round() -> void:
	for i in 3:
		state.press_note(Progress.SONG[i])
	assert_eq(state.melody_round, 1)
	state.press_note(Progress.SONG[0])
	state.press_note((Progress.SONG[1] + 1) % 3)
	assert_eq(state.melody_round, 1, "A slip restarts the round, not the whole song")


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
	state.restore({"battery": 9999, "lens": true, "wires": [7, -3], "memories": ["nope"], "bridge": true, "level": 12})
	assert_eq(state.battery, 100.0)
	assert_false(state.lens, "Lens needs the repair first")
	assert_false(state.bridge, "Bridge needs Pip first")
	assert_eq(str(state.wires), str(Progress.WIRE_START))
	assert_eq(state.level, 2, "Level index is clamped")
	assert_true(state.memories.is_empty())


func test_save_keeps_level_and_wires() -> void:
	state.level = 1
	state.rotate_wire(4)
	var restored = Progress.new()
	restored.restore(state.serialize())
	assert_eq(restored.level, 1)
	assert_eq(restored.wires, state.wires)


func test_campaign_unlocks_in_order() -> void:
	var campaign := Levels.new()
	assert_true(campaign.is_unlocked(0))
	assert_false(campaign.is_unlocked(1), "Level 2 starts locked")
	assert_false(campaign.has_progress())
	assert_true(campaign.finish(0, ["courtyard_bench", "pond_dock"], ["garden_echo"], 95.0), "Finishing level 1 unlocks level 2")
	assert_true(campaign.is_unlocked(1))
	assert_false(campaign.is_unlocked(2))
	assert_eq(campaign.next_unfinished(), 1)
	assert_eq(campaign.stars_found(0), 1)
	campaign.finish(0, [], [], 120.0)
	assert_eq(campaign.best_time["lamp"], 95.0, "Best time keeps the fastest run")
	var restored := Levels.new()
	restored.restore(campaign.serialize())
	assert_eq(restored.unlocked, 1)
	assert_eq(restored.completed, ["lamp"])
	assert_has(restored.stars, "courtyard_bench")


func test_campaign_rejects_bad_data() -> void:
	var campaign := Levels.new()
	campaign.restore({"unlocked": 99, "completed": ["lamp", "nope", "lamp"], "best_time": {"lamp": "fast", "song": 50}})
	assert_eq(campaign.unlocked, Levels.count() - 1)
	assert_eq(campaign.completed, ["lamp"])
	assert_false(campaign.best_time.has("lamp"))
	assert_eq(campaign.best_time["song"], 50.0)


func test_every_level_star_exists() -> void:
	var all: Array[String] = []
	for i in Levels.count():
		for id in Levels.info(i).stars:
			assert_has(Progress.STAR_IDS, id)
			assert_false(id in all, "Each star belongs to one level")
			all.append(id)
	assert_eq(all.size(), Progress.STAR_IDS.size(), "Every star is in some level")
