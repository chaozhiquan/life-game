extends Control
## 左侧虚拟摇杆：触摸/鼠标拖动，value 为归一化方向（本作主要用 x 分量）

var value: Vector2 = Vector2.ZERO
var _touch_id: int = -1
var _center: Vector2
var _knob: Vector2
const RADIUS := 95.0

func _ready() -> void:
	custom_minimum_size = Vector2(240, 240)
	_center = size * 0.5
	_knob = _center
	mouse_filter = MOUSE_FILTER_STOP

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed and _touch_id == -1:
			_touch_id = t.index
			_update_knob(t.position)
		elif not t.pressed and t.index == _touch_id:
			_release()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _touch_id:
			_update_knob(d.position)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and _touch_id == -1:
				_touch_id = -2
				_update_knob(mb.position)
			elif not mb.pressed and _touch_id == -2:
				_release()
	elif event is InputEventMouseMotion:
		if _touch_id == -2:
			_update_knob((event as InputEventMouseMotion).position)

func _update_knob(p: Vector2) -> void:
	var off := p - _center
	if off.length() > RADIUS:
		off = off.normalized() * RADIUS
	_knob = _center + off
	value = off / RADIUS
	queue_redraw()

func _release() -> void:
	_touch_id = -1
	value = Vector2.ZERO
	_knob = _center
	queue_redraw()

func _draw() -> void:
	draw_circle(_center, RADIUS, Color(1, 1, 1, 0.10))
	draw_arc(_center, RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.35), 3.0)
	draw_circle(_knob, 38, Color(1, 1, 1, 0.28))
	draw_arc(_knob, 38, 0, TAU, 32, Color(1, 1, 1, 0.5), 2.0)
