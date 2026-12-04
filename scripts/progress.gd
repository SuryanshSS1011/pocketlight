extends RefCounted

var repaired := false
var lens := false
var speaker := false
var pip_joined := false
var bridge := false
var tuned := false
var delivered := false
var battery := 100.0
var gentle := false
var memories: Array[String] = []
## Nia's workbench: rotation (0-3) of each wire tile in the 4x3 grid.
var wires: Array[int] = []
var notes: Array[int] = []
## Which round of the archive song is being echoed (0-based).
var melody_round := 0
## Index into Levels.LIST of the level being played.
var level := 0
var batteries: Array[String] = []
var echoes: Array[String] = []
var finished := false
## Optional Lantern Stars, grabbed mid-jump.
var stars: Array[String] = []
const STAR_IDS := ["courtyard_bench","courtyard_tree","courtyard_high","workshop_rafter","pond_dock","pond_lily","pond_stones","archive_shelf","archive_high"]
const ECHO_IDS := ["garden_echo","pond_echo","archive_echo"]
## The archive song, echoed in growing rounds: the first 3, then 4, then 5 notes.
const SONG := [0,2,1,2,0]
const ROUNDS := [3,4,5]
## Order to hop the Moonpond stones in. The lens shows the numbers.
const STONE_ORDER := [1,0,2]

## Wire tiles: openings as a bitmask (N=1, E=2, S=4, W=8) before rotation.
const N := 1
const E := 2
const S := 4
const W := 8
const STRAIGHT := N|S
const CORNER := N|E
const TEE := N|E|S
const GRID_W := 4
const GRID_H := 3
## Power enters the top-left tile from the west and must leave the bottom-right tile east.
const WIRE_TYPES := [STRAIGHT,CORNER,STRAIGHT,CORNER, TEE,CORNER,CORNER,TEE, CORNER,STRAIGHT,CORNER,STRAIGHT]
const WIRE_START := [0,1,1,3, 2,2,0,0, 1,0,3,0]

func _init() -> void:
	wires.assign(WIRE_START)

func drain(delta: float, light: bool, sound: bool) -> bool:
	battery = maxf(0,battery-delta*((0.65 if light else 0.0)+(0.4 if sound else 0.0))*(0.4 if gentle else 1.0))
	return battery <= 0

static func turn(mask: int, times: int) -> int:
	for i in times % 4:
		mask = ((mask << 1) | (mask >> 3)) & 15
	return mask

## Open sides of a wire tile in its current rotation.
func wire_openings(index: int) -> int:
	return turn(WIRE_TYPES[index], wires[index])

## Which tiles carry power from the source, following matching openings.
func powered_wires() -> Array[bool]:
	var lit: Array[bool] = []
	lit.resize(WIRE_TYPES.size())
	lit.fill(false)
	if not wire_openings(0) & W:
		return lit
	var queue: Array[int] = [0]
	lit[0] = true
	var steps := [[N, S, Vector2i(0,-1)], [E, W, Vector2i(1,0)], [S, N, Vector2i(0,1)], [W, E, Vector2i(-1,0)]]
	while not queue.is_empty():
		var i: int = queue.pop_front()
		var cell := Vector2i(i % GRID_W, i / GRID_W)
		for step in steps:
			if not wire_openings(i) & step[0]:
				continue
			var next: Vector2i = cell + step[2]
			if next.x < 0 or next.y < 0 or next.x >= GRID_W or next.y >= GRID_H:
				continue
			var j := next.y * GRID_W + next.x
			if not lit[j] and wire_openings(j) & step[1]:
				lit[j] = true
				queue.append(j)
	return lit

func circuit_closed() -> bool:
	var last := WIRE_TYPES.size() - 1
	return powered_wires()[last] and wire_openings(last) & E != 0

## Turn one wire tile a quarter clockwise. Returns true once power reaches the lamp.
func rotate_wire(index: int) -> bool:
	wires[index] = (wires[index] + 1) % 4
	return circuit_closed()

## Echo one note of the current round. -1 wrong (round restarts), 0 keep going,
## 2 round complete, 1 whole song restored.
func press_note(note: int) -> int:
	var length: int = ROUNDS[melody_round]
	notes.append(note)
	if notes[notes.size()-1] != SONG[notes.size()-1]:
		notes.clear()
		return -1
	if notes.size() < length:
		return 0
	notes.clear()
	if melody_round == ROUNDS.size() - 1:
		tuned = true
		melody_round = 0
		return 1
	melody_round += 1
	return 2

func collect(id: String) -> bool:
	if id not in ["postcard","song","photograph"] or id in memories:
		return false
	memories.append(id)
	return true

func record_echo(id: String) -> bool:
	if id not in ECHO_IDS or id in echoes: return false
	echoes.append(id)
	return true

func record_star(id: String) -> bool:
	if id not in STAR_IDS or id in stars: return false
	stars.append(id)
	return true

func complete() -> bool:
	return delivered and tuned and memories.size()==3

func serialize() -> Dictionary:
	return {"version":4,"echoes":echoes,"stars":stars,"finished":finished,"repaired":repaired,"lens":lens,"speaker":speaker,"pip_joined":pip_joined,"bridge":bridge,"tuned":tuned,"delivered":delivered,"battery":battery,"gentle":gentle,"memories":memories,"wires":wires,"batteries":batteries,"level":level}

func restore(data: Dictionary) -> void:
	repaired = bool(data.get("repaired",false))
	lens = bool(data.get("lens",false)) and repaired
	speaker = bool(data.get("speaker",false)) and repaired
	pip_joined = bool(data.get("pip_joined",false))
	bridge = bool(data.get("bridge",false)) and pip_joined
	tuned = bool(data.get("tuned",false))
	delivered = bool(data.get("delivered",false))
	battery = clampf(float(data.get("battery",100)),1,100)
	gentle = bool(data.get("gentle",false))
	memories.clear()
	var saved_memories = data.get("memories",[])
	if saved_memories is Array:
		for id in saved_memories: collect(str(id))
	wires.assign(WIRE_START)
	var saved_wires = data.get("wires",[])
	if saved_wires is Array and saved_wires.size()==WIRE_START.size():
		for i in WIRE_START.size():
			wires[i] = clampi(int(saved_wires[i]),0,3)
	level = clampi(int(data.get("level",0)),0,2)
	batteries.clear()
	var saved_batteries = data.get("batteries",[])
	if saved_batteries is Array:
		for id in saved_batteries:
			if str(id) not in batteries: batteries.append(str(id))
	notes.clear()
	echoes.clear()
	var saved_echoes = data.get("echoes",[])
	if saved_echoes is Array:
		for id in saved_echoes: record_echo(str(id))
	stars.clear()
	var saved_stars = data.get("stars",[])
	if saved_stars is Array:
		for id in saved_stars: record_star(str(id))
	finished = bool(data.get("finished",false)) and complete()
