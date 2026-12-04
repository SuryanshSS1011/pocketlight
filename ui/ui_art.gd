class_name UIArt
extends RefCounted

static func rule(parent: Control, rect: Rect2, color: Color) -> void:
	var line := ColorRect.new()
	line.position = rect.position
	line.size = rect.size
	line.color = color
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)

static func dial(parent: Control, center: Vector2, direction: Callable, target: int, aligned: Callable) -> Control:
	var face := Control.new()
	face.position = center
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.draw.connect(func():
		var copper := Color("f2c28d")
		var light := Color("cbe6a9") if aligned.call() else copper
		face.draw_circle(Vector2.ZERO,32,Color("382b2b"),true,-1,true)
		face.draw_arc(Vector2.ZERO,31,0,TAU,40,Color("ad7459"),2,true)
		for axis in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN]:
			face.draw_circle(axis*23,3,Color("906453"),true,-1,true)
		var directions := [Vector2.UP,Vector2.RIGHT,Vector2.DOWN]
		face.draw_circle(directions[target]*31,6,light,false,2,true)
		var axis: Vector2 = directions[direction.call()]
		face.draw_line(Vector2.ZERO,axis*23,light,5,true)
		face.draw_circle(axis*23,5,light,true,-1,true)
		face.draw_circle(Vector2.ZERO,7,copper,true,-1,true)
	)
	parent.add_child(face)
	return face

static func tool_icon(parent: Control, center: Vector2, kind: String, ink: Color) -> void:
	var icon := Control.new()
	icon.position = center
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(func():
		match kind:
			"Lens":
				icon.draw_arc(Vector2(-2,-2),7,0,TAU,28,ink,2,true)
				icon.draw_line(Vector2(3,3),Vector2(10,10),ink,2,true)
			"Speaker":
				icon.draw_colored_polygon(PackedVector2Array([Vector2(-9,-4),Vector2(-5,-4),Vector2(1,-8),Vector2(1,8),Vector2(-5,4),Vector2(-9,4)]),ink)
				for radius in [5,9]:
					icon.draw_arc(Vector2(1,0),radius,-0.8,0.8,10,ink,1.5,true)
			_:
				icon.draw_polyline(PackedVector2Array([Vector2(-10,-7),Vector2(-3,-10),Vector2(4,-7),Vector2(10,-10),Vector2(10,7),Vector2(4,10),Vector2(-3,7),Vector2(-10,10),Vector2(-10,-7)]),ink,1.6,true)
				icon.draw_line(Vector2(-3,-10),Vector2(-3,7),ink,1.4,true)
				icon.draw_line(Vector2(4,-7),Vector2(4,10),ink,1.4,true)
	)
	parent.add_child(icon)

static func battery(parent: Control, at: Vector2, charge: Callable, ink: Color, fill: Color) -> Control:
	var icon := Control.new()
	icon.position = at
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(func():
		var amount := clampf(charge.call()/100.0,0.0,1.0)
		icon.draw_rect(Rect2(1,2,28,15),ink,false,2)
		icon.draw_rect(Rect2(29,6,3,7),ink)
		if amount > 0:
			icon.draw_rect(Rect2(4,5,22*amount,9),Color("bf604e") if amount <= 0.25 else fill)
	)
	parent.add_child(icon)
	return icon

static func map_pin(parent: Control, at: Vector2, factor: float = 1.0) -> void:
	var pin := Control.new()
	pin.position = at
	pin.scale = Vector2.ONE*factor
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin.draw.connect(func():
		pin.draw_set_transform(Vector2(0,1),0,Vector2(1,0.35))
		pin.draw_circle(Vector2.ZERO,9,Color("49364755"),true,-1,true)
		pin.draw_set_transform(Vector2.ZERO)
		pin.draw_colored_polygon(PackedVector2Array([Vector2(-12,-19),Vector2(12,-19),Vector2(0,0)]),Color("8f3e53"))
		pin.draw_circle(Vector2(0,-23),13,Color("8f3e53"),true,-1,true)
		pin.draw_arc(Vector2(0,-23),11,0,TAU,32,Color("f8e0aa"),1.3,true)
		pin.draw_circle(Vector2(0,-23),4,Color("f8e0aa"),true,-1,true)
	)
	parent.add_child(pin)
