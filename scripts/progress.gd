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
var circuit: Array[int] = [0,0,0]
var notes: Array[int] = []
var batteries: Array[String] = []
var echoes: Array[String] = []
var finished := false
## Optional Lantern Stars, grabbed mid-jump.
var stars: Array[String] = []
const STAR_IDS := ["courtyard_bench","courtyard_tree","courtyard_high","workshop_rafter","pond_dock","pond_lily","pond_stones","archive_shelf","archive_high"]
const ECHO_IDS := ["garden_echo","pond_echo","archive_echo"]
const MELODY := [0,2,1]

func drain(delta: float, light: bool, sound: bool) -> bool:
	battery = maxf(0,battery-delta*((0.65 if light else 0.0)+(0.4 if sound else 0.0))*(0.4 if gentle else 1.0))
	return battery <= 0

func rotate(index: int) -> bool:
	circuit[index] = (circuit[index]+1)%3
	return circuit == [1,2,1]

func press_note(note: int) -> int:
	notes.append(note)
	if notes[notes.size()-1] != MELODY[notes.size()-1]:
		notes.clear()
		return -1
	if notes.size()==3:
		tuned = true
		notes.clear()
		return 1
	return 0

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
	return {"version":3,"echoes":echoes,"stars":stars,"finished":finished,"repaired":repaired,"lens":lens,"speaker":speaker,"pip_joined":pip_joined,"bridge":bridge,"tuned":tuned,"delivered":delivered,"battery":battery,"gentle":gentle,"memories":memories,"circuit":circuit,"batteries":batteries}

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
	circuit = [0,0,0]
	var saved_circuit = data.get("circuit",[])
	if saved_circuit is Array and saved_circuit.size()==3:
		for i in range(3):
			circuit[i] = clampi(int(saved_circuit[i]),0,2)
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
