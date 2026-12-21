extends RefCounted

const DEAD_ZONE := 0.28
const DPAD = {JOY_BUTTON_DPAD_LEFT:Vector2.LEFT,JOY_BUTTON_DPAD_UP:Vector2.UP,
	JOY_BUTTON_DPAD_RIGHT:Vector2.RIGHT,JOY_BUTTON_DPAD_DOWN:Vector2.DOWN}

var app
var method := "keyboard"
var held := {}
var axes := {}
var blocked := {}
var device := -1
var selecting := true
var repeating := Vector2.ZERO
var repeat_button := -1
var repeat_in := 0.0

func attach(host):
	app = host

func reset_context():
	for id in axes:
		if axes[id].length() > DEAD_ZONE:
			blocked[id] = true
	repeating = Vector2.ZERO
	repeat_button = -1
	selecting = true

func disconnected(id: int, connected: bool):
	if connected:
		return
	held.erase(id)
	axes.erase(id)
	blocked.erase(id)
	if device == id:
		device = -1
		reset_context()
		if is_instance_valid(app.current):
			app.current.cancel_input()
			ensure_focus()

func vector() -> Vector2:
	if selecting or not app.current.controller_walking() or device in blocked:
		return Vector2.ZERO
	var raw: Vector2 = axes.get(device,Vector2.ZERO)
	var strength := raw.length()
	if strength <= DEAD_ZONE:
		return Vector2.ZERO
	return raw.normalized()*clampf((strength-DEAD_ZONE)/(1.0-DEAD_ZONE),0.0,1.0)

func event(input: InputEvent):
	if input is InputEventJoypadMotion:
		axis(input)
	elif input is InputEventJoypadButton:
		button(input)
	elif input is InputEventKey and input.pressed and not input.echo:
		use_keyboard()
	elif input is InputEventMouseButton and input.pressed:
		if method != "pointer":
			reset_context()
		method = "pointer"

func use_keyboard():
	if method != "keyboard":
		reset_context()
	method = "keyboard"

func axis(input: InputEventJoypadMotion):
	if input.axis not in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
		return
	app.get_viewport().set_input_as_handled()
	var stick: Vector2 = axes.get(input.device,Vector2.ZERO)
	stick[input.axis] = input.axis_value
	axes[input.device] = stick
	if stick.length() <= DEAD_ZONE:
		blocked.erase(input.device)
		if input.device == device and repeat_button == -1:
			repeating = Vector2.ZERO
		return
	if input.device in blocked:
		return
	var changed_device := input.device != device
	if changed_device:
		repeating = Vector2.ZERO
	method = "controller"
	device = input.device
	if app.current.controller_walking():
		selecting = false
		repeating = Vector2.ZERO
		repeat_button = -1
	else:
		var direction := Vector2(signf(stick.x),0) if absf(stick.x) >= absf(stick.y) else Vector2(0,signf(stick.y))
		if repeating != direction or repeat_button != -1:
			repeat_button = -1
			start_repeat(direction)

func button(input: InputEventJoypadButton):
	var index := input.button_index
	if index not in DPAD and index not in [JOY_BUTTON_A,JOY_BUTTON_B]:
		return
	app.get_viewport().set_input_as_handled()
	if not held.has(input.device):
		held[input.device] = {}
	var keys: Dictionary = held[input.device]
	if not input.pressed:
		keys.erase(index)
		if repeat_button == index and device == input.device:
			repeating = Vector2.ZERO
			repeat_button = -1
		return
	if index in keys:
		return
	keys[index] = true
	device = input.device
	method = "controller"
	if index in DPAD:
		if axes.get(device,Vector2.ZERO).length() > DEAD_ZONE:
			blocked[device] = true
		selecting = true
		repeat_button = index
		start_repeat(DPAD[index])
	elif index == JOY_BUTTON_B:
		app.back_action()
	elif app.current.controller_walking() and not selecting:
		app.current.controller_interact()
	else:
		var focus := ensure_focus()
		if focus != null:
			focus.pressed.emit()

func start_repeat(direction: Vector2):
	repeating = direction
	repeat_in = 0.36
	step(direction)

func tick(delta: float):
	if repeating == Vector2.ZERO:
		return
	repeat_in -= delta
	if repeat_in <= 0:
		repeat_in = 0.15
		step(repeating)

func scope() -> Node:
	return app.current.controller_scope()

func usable(control: Control, inside: Node) -> bool:
	return control is Button and control.is_visible_in_tree() and control.focus_mode != Control.FOCUS_NONE 		and not control.disabled and inside.is_ancestor_of(control)

func ensure_focus() -> Button:
	var inside := scope()
	var window: Window = inside if inside is Window else inside.get_window()
	var focused := window.gui_get_focus_owner()
	if usable(focused,inside):
		return focused as Button
	for candidate in inside.find_children("*","Button",true,false):
		if usable(candidate,inside):
			candidate.grab_focus()
			return candidate
	return null

func step(direction: Vector2):
	var from := ensure_focus()
	if from == null:
		return
	var winner := neighbor(from,direction)
	if winner != null:
		winner.grab_focus()

func neighbor(from: Button, direction: Vector2) -> Button:
	var side := SIDE_LEFT if direction.x < 0 else SIDE_RIGHT if direction.x > 0 else SIDE_TOP if direction.y < 0 else SIDE_BOTTOM
	var inside := scope()
	var explicit := from.find_valid_focus_neighbor(side)
	if usable(explicit,inside):
		return explicit as Button
	var best := INF
	var winner: Button
	var origin := from.get_global_rect().get_center()
	for item in inside.find_children("*","Button",true,false):
		var candidate := item as Button
		if not usable(candidate,inside) or candidate == from:
			continue
		var offset := candidate.get_global_rect().get_center()-origin
		var distance := offset.dot(direction)
		if distance <= 4:
			continue
		var rank := distance+absf(offset.cross(direction))*2.5
		if rank < best:
			best = rank
			winner = candidate
	return winner
