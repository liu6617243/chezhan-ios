extends ScrollContainer

# 可拖动滚动的 ScrollContainer
# 背景：ScrollContainer 默认只在触摸设备上支持拖动滚动，桌面鼠标必须去拖右侧滚动条；
# 且列表行若是 Panel/Button（mouse_filter=STOP）会拦截事件，ScrollContainer 收不到拖动。
# 本组件让鼠标左键按住拖动 / 手指滑动 都能滚动列表内容区：
#   - 移动超过阈值(8px) 判定为拖动，不会触发点击
#   - 未超过阈值抬手判定为轻点，发出 tap 信号（供列表做点击命中测试）
# 用法：ScrollContainer 挂本脚本；列表行的 mouse_filter 设为 IGNORE；连接 tap 信号处理点击。

signal tap(view_pos: Vector2)

const DRAG_THRESHOLD := 8.0

var _drag_active := false
var _drag_start := Vector2.ZERO
var _drag_moved := false


func _gui_input(event: InputEvent) -> void:
	# 鼠标
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_begin_drag(mb.position)
			else:
				_end_drag(mb.position)
		return
	if event is InputEventMouseMotion:
		if _drag_active:
			_move_drag((event as InputEventMouseMotion).position)
		return
	# 触摸
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_begin_drag(st.position)
		else:
			_end_drag(st.position)
		return
	if event is InputEventScreenDrag:
		if _drag_active:
			_move_drag((event as InputEventScreenDrag).position)
		return


func _begin_drag(pos: Vector2) -> void:
	_drag_active = true
	_drag_start = pos
	_drag_moved = false


func _move_drag(pos: Vector2) -> void:
	if not _drag_active:
		return
	var d := pos.y - _drag_start.y
	if not _drag_moved and absf(d) > DRAG_THRESHOLD:
		_drag_moved = true
	if _drag_moved:
		# 抓取手感：往上拖内容跟着往上走 -> scroll_vertical 减小
		scroll_vertical = int(clampf(float(scroll_vertical) - d, 0.0, float(get_v_scroll_bar().max_value - get_v_scroll_bar().page)))
		_drag_start = pos
		accept_event()


func _end_drag(pos: Vector2) -> void:
	if _drag_active and not _drag_moved:
		tap.emit(pos)
	_drag_active = false
	_drag_moved = false