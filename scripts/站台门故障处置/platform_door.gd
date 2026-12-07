class_name PlatformDoorFault
extends Control

@onready var asd_left: TextureRect = $FIX/ASD
@onready var asd_right: TextureRect = $FIX/ASD2
@onready var lcb_key: TextureRect = $LCB_pan/LCB_KEY
@onready var yellow_light: Panel = $FIX/YellowLight
@onready var t_key: TextureRect = $T_KEY_Module/T_KEY
@onready var t_key_module: Panel = $T_KEY_Module

var is_door_open: bool = false
var door_slide_distance: float = 120.0
var slide_duration: float = 1.0
var blink_tween: Tween = null
var is_dragging: bool = false
var drag_offset: Vector2 = Vector2.ZERO

# ASD 关闭状态的固定位置（用于绝对位置计算）
var asd_left_closed_x: float = 0.0
var asd_right_closed_x: float = 0.0

# 故障类型枚举
enum FaultType {
	NONE,           # 无故障
	CANNOT_OPEN,    # 无法打开故障
	CANNOT_CLOSE    # 无法关闭故障
}
var current_fault_type: int = FaultType.NONE  # 当前故障类型

# 故障状态标记
var lcb_manual_open_attempted: bool = false  # 是否尝试过LCB手动开
var lcb_manual_close_attempted: bool = false  # 是否尝试过LCB手动关
var t_key_used: bool = false  # 是否使用了T_KEY
var t_key_opened_door: bool = false  # T_KEY是否成功打开过门（用于流程2评分判断）
var t_key_used_without_lcb_manual_open: bool = false  # T_KEY是否在LCB未转到手动开位时使用（扣分项）
var fault_resolved: bool = false  # 故障是否已解决
var guide_passengers_clicked: bool = false  # 是否点击了引导乘客上下车按钮
var lcb_key_position_fixed: bool = false  # LCB_KEY是否已经操作到位并固定
var lcb_key_moved_after_fixed: bool = false  # LCB_KEY是否在到位后被随意转动

# 训练任务状态


# 控制权限等级枚举（数值越大优先级越高）
enum ControlPriority {
	LCB_KEY = 1,            # LCB_KEY 控制
	T_KEY = 2               # T_KEY 控制（最高优先级）
}
var current_control_priority: int = 0  # 当前控制权限等级（0表示无控制）

# LCB_KEY状态（LCB_pan上的钥匙）
enum LCBState {
	AUTO,       # 自动位
	ISOLATION,  # 隔离位
	MANUAL_CLOSE, # 手动关位
	MANUAL_OPEN   # 手动开位
}
var lcb_current_state: int = LCBState.AUTO
var lcb_rotation_step: float = 50.0 * PI / 180.0
var lcb_base_rotation: float = -2.6179938
var lcb_clockwise: bool = true  # true=顺时针(自动→隔离→手动关→手动开)，false=逆时针(手动开→手动关→隔离→自动)


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	print("【诊断】platform_door.gd 脚本开始执行")
	Global.start_event_log()
	# 开始训练录像（帧捕获）
	Global.start_video_capture()
	
	# 强制设为横屏
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE)
	
	# 随机初始化训练任务
	_init_training_task()
	
	# 记录 ASD 关闭状态的固定位置（用于绝对位置计算）
	if asd_left and asd_right:
		asd_left_closed_x = asd_left.position.x
		asd_right_closed_x = asd_right.position.x
		print("ASD关闭位置已记录：左门=" + str(asd_left_closed_x) + "，右门=" + str(asd_right_closed_x))
	
	print("站台门故障处置场景加载完成")
	print("【诊断】platform_door.gd 脚本执行完毕")
	
	# 设置T_KEY的鼠标事件
	if t_key:
		t_key.gui_input.connect(_on_t_key_gui_input)


# 初始化训练任务
func _init_training_task() -> void:
	# 随机选择故障类型
	var fault_random = randf()
	if fault_random < 0.5:
		current_fault_type = FaultType.CANNOT_OPEN
	else:
		current_fault_type = FaultType.CANNOT_CLOSE
	
	# 重置故障状态标记
	lcb_manual_open_attempted = false
	lcb_manual_close_attempted = false
	t_key_used = false
	t_key_opened_door = false
	t_key_used_without_lcb_manual_open = false
	fault_resolved = false
	guide_passengers_clicked = false
	lcb_key_position_fixed = false
	lcb_key_moved_after_fixed = false
	
	print("训练任务初始化：故障类型 = " + _get_fault_type_name())
	
	# 根据故障类型初始化ASD状态
	if current_fault_type == FaultType.CANNOT_OPEN:
		# 无法打开故障：初始为关门状态
		is_door_open = false
		current_control_priority = 0
	else:
		# 无法关闭故障：初始为开门状态
		is_door_open = true
		current_control_priority = 0
		# 设置门的位置为打开状态
		if asd_left and asd_right:
			asd_left.position.x = asd_left.position.x - door_slide_distance
			asd_right.position.x = asd_right.position.x + door_slide_distance
	
	# 显示任务提示
	_show_task_prompt()


# 获取故障类型名称
func _get_fault_type_name() -> String:
	match current_fault_type:
		FaultType.CANNOT_OPEN:
			return "无法打开"
		FaultType.CANNOT_CLOSE:
			return "无法关闭"
		_:
			return "无故障"


# 显示任务提示
func _show_task_prompt() -> void:
	var current_text = "开门" if is_door_open else "关门"
	print("==================================================")
	print("【训练任务】")
	print("故障类型：" + _get_fault_type_name())
	print("当前：ASD处于" + current_text + "状态")
	match current_fault_type:
		FaultType.CANNOT_OPEN:
			print("操作要求：")
			print("  1. 操作LCB_KEY至'手动开'位")
			print("  2. 若ASD未打开，使用T_KEY打开故障门")
			print("  3. 列车出清后，操作LCB_KEY至'手动关'位关闭ASD")
		FaultType.CANNOT_CLOSE:
			print("操作要求：")
			print("  1. 操作LCB_KEY至'手动关'位")
			print("  2. 若ASD未关闭，操作LCB_KEY至'手动开'位")
	print("==================================================")


# 检查任务是否完成（仅打印日志，不自动结束）
func _check_task_completion() -> void:
	print("【状态更新】ASD状态已改变")


# 显示评分窗口（采用电话闭塞评分系统样式）
# 创建消息弹窗（自定义样式）
func _create_message_dialog(message: String) -> Control:
	# 创建根节点
	var dialog = Control.new()
	dialog.name = "MessageDialog"
	dialog.layout_mode = 3
	dialog.anchors_preset = 15
	
	# 创建遮罩层
	var overlay = ColorRect.new()
	overlay.name = "Overlay"
	overlay.layout_mode = 1
	overlay.anchors_preset = 15
	overlay.color = Color(0, 0, 0, 0.5)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialog.add_child(overlay)
	
	# 创建面板
	var panel = Panel.new()
	panel.name = "Panel"
	panel.custom_minimum_size = Vector2(500, 300)
	panel.layout_mode = 1
	panel.anchors_preset = 8
	panel.offset_left = -250.0
	panel.offset_top = -150.0
	panel.offset_right = 250.0
	panel.offset_bottom = 150.0
	panel.grow_horizontal = 2
	panel.grow_vertical = 2
	
	# 设置面板样式
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.95, 0.95, 0.95, 1)
	panel_style.corner_radius_top_left = 10
	panel_style.corner_radius_top_right = 10
	panel_style.corner_radius_bottom_right = 10
	panel_style.corner_radius_bottom_left = 10
	panel.add_theme_stylebox_override("panel", panel_style)
	dialog.add_child(panel)
	
	# 创建标题
	var title_label = Label.new()
	title_label.name = "Title"
	title_label.layout_mode = 0
	title_label.offset_left = 0.0
	title_label.offset_top = 30.0
	title_label.offset_right = 500.0
	title_label.offset_bottom = 80.0
	title_label.add_theme_color_override("font_color", Color(0, 0, 0, 1))
	title_label.add_theme_font_size_override("font_size", 36)
	title_label.text = "提示"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(title_label)
	
	# 创建消息标签
	var message_label = Label.new()
	message_label.name = "MessageLabel"
	message_label.layout_mode = 0
	message_label.offset_left = 0.0
	message_label.offset_top = 100.0
	message_label.offset_right = 500.0
	message_label.offset_bottom = 150.0
	message_label.add_theme_color_override("font_color", Color(0.2, 0.2, 0.2, 1))
	message_label.add_theme_font_size_override("font_size", 28)
	message_label.text = message
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(message_label)
	
	# 创建确认按钮
	var confirm_button = Button.new()
	confirm_button.name = "ConfirmButton"
	confirm_button.layout_mode = 0
	confirm_button.offset_left = 150.0
	confirm_button.offset_top = 200.0
	confirm_button.offset_right = 350.0
	confirm_button.offset_bottom = 260.0
	confirm_button.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	confirm_button.add_theme_font_size_override("font_size", 24)
	
	# 设置按钮样式
	var button_style = StyleBoxFlat.new()
	button_style.bg_color = Color(0.2, 0.4, 0.9, 1)
	button_style.corner_radius_top_left = 8
	button_style.corner_radius_top_right = 8
	button_style.corner_radius_bottom_right = 8
	button_style.corner_radius_bottom_left = 8
	confirm_button.add_theme_stylebox_override("normal", button_style)
	confirm_button.text = "确定"
	confirm_button.pressed.connect(_on_message_confirm_pressed.bind(dialog))
	panel.add_child(confirm_button)
	
	return dialog


# 消息弹窗确认按钮点击
func _on_message_confirm_pressed(dialog: Control) -> void:
	print("用户点击：确定")
	dialog.queue_free()


# 结束训练按钮点击
# T_KEY的GUI输入事件
func _on_t_key_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				# 开始拖动
				is_dragging = true
				drag_offset = t_key.get_local_mouse_position()
				print("T_KEY开始拖动")
			else:
				# 结束拖动，检查是否在ASD范围内
				is_dragging = false
				_check_t_key_in_asd_range()


# 检查T_KEY是否在ASD范围内
func _check_t_key_in_asd_range() -> void:
	if not t_key or not asd_left or not asd_right:
		return
	
	# 获取T_KEY的全局位置
	var t_key_global_pos = t_key.global_position
	var t_key_rect = Rect2(t_key_global_pos, t_key.size)
	
	# 获取ASD的全局位置
	var asd_left_rect = Rect2(asd_left.global_position, asd_left.size)
	var asd_right_rect = Rect2(asd_right.global_position, asd_right.size)
	
	# 检查T_KEY是否与ASD重叠
	if t_key_rect.intersects(asd_left_rect) or t_key_rect.intersects(asd_right_rect):
		_handle_t_key_operation()
		# 将T_KEY返回原位
		_reset_t_key_position()
	else:
		# 不在ASD范围内，返回原位
		_reset_t_key_position()


# 处理T_KEY操作
func _handle_t_key_operation() -> void:
	match current_fault_type:
		FaultType.CANNOT_OPEN:
			# 无法打开故障：T_KEY用于打开故障门
			if not is_door_open:
				# 检查是否在LCB手动开位时使用T_KEY
				if lcb_current_state != LCBState.MANUAL_OPEN:
					# 未按流程操作：LCB未转到手动开位就使用T_KEY
					t_key_used_without_lcb_manual_open = true
					print("T_KEY操作：未按流程操作（LCB未转到手动开位），将扣分")
				
				if not t_key_used:
					t_key_used = true
					t_key_opened_door = true  # 标记T_KEY成功打开过门
					_open_doors(ControlPriority.T_KEY)
					fault_resolved = true
					print("T_KEY操作：成功打开故障门！")
					Global.log_event("使用T_KEY打开故障门")
				else:
					print("T_KEY操作：已经使用过T_KEY")
			else:
				print("T_KEY操作：ASD已经打开，无需使用T_KEY")
				
		FaultType.CANNOT_CLOSE:
			# 无法关闭故障：T_KEY通常不使用，但如果需要可以强制开门
			if not is_door_open:
				_open_doors(ControlPriority.T_KEY)
				print("T_KEY操作：ASD已打开")
			else:
				print("T_KEY操作：ASD已经打开")
		
		_:
			# 无故障情况
			if not is_door_open:
				_open_doors(ControlPriority.T_KEY)
				print("T_KEY操作：ASD已打开")
			else:
				print("T_KEY操作：ASD已经打开")


# 重置T_KEY位置
func _reset_t_key_position() -> void:
	if t_key:
		var tween = create_tween()
		tween.tween_property(t_key, "position", Vector2(60, 60), 0.3)
		print("T_KEY返回原位")


# _process函数处理拖动
func _process(_delta: float) -> void:
	if is_dragging and t_key:
		var mouse_pos = get_global_mouse_position()
		t_key.global_position = mouse_pos - drag_offset


# 初始化所有指示灯状态
# 打开滑动门
# priority: 控制权限等级，高优先级可以覆盖低优先级
func _open_doors(priority: int = ControlPriority.LCB_KEY) -> void:
	# 如果门已经打开，不再执行滑动动画
	if is_door_open:
		print("ASD已处于打开状态，门不再滑动")
		return
	
	# 检查控制权限
	if current_control_priority > priority:
		print("控制权限不足，当前控制源优先级：" + str(current_control_priority) + "，请求优先级：" + str(priority))
		return
	
	# 更新当前控制权限
	current_control_priority = priority
	print("打开滑动门，控制权限等级：" + str(priority))
	is_door_open = true
	
	# 开始黄灯闪烁
	_start_yellow_light_blink()
	
	var tween = create_tween()
	tween.set_parallel(true)
	
	# 使用绝对位置计算目标位置（基于固定的关闭位置）
	var left_open_x = asd_left_closed_x - door_slide_distance
	var right_open_x = asd_right_closed_x + door_slide_distance
	
	# 左门向左滑动
	tween.tween_property(asd_left, "position:x", left_open_x, slide_duration)
	
	# 右门向右滑动
	tween.tween_property(asd_right, "position:x", right_open_x, slide_duration)
	
	# 动画结束后停止闪烁
	tween.finished.connect(_stop_yellow_light_blink)


# 关闭滑动门
# priority: 控制权限等级，高优先级可以覆盖低优先级
func _close_doors(priority: int = ControlPriority.LCB_KEY) -> void:
	# 如果门已经关闭，不再执行滑动动画
	if not is_door_open:
		print("ASD已处于关闭状态，门不再滑动")
		return
	
	# 检查控制权限
	if current_control_priority > priority:
		print("控制权限不足，无法关闭ASD，当前控制源优先级：" + str(current_control_priority))
		return
	
	print("关闭滑动门，控制权限等级：" + str(priority))
	is_door_open = false
	# 关闭门后重置控制权限
	current_control_priority = 0
	
	# 开始黄灯闪烁
	_start_yellow_light_blink()
	
	var tween = create_tween()
	tween.set_parallel(true)
	
	# 使用绝对位置：直接回到记录的关闭位置
	# 左门向右滑动回原位
	tween.tween_property(asd_left, "position:x", asd_left_closed_x, slide_duration)
	
	# 右门向左滑动回原位
	tween.tween_property(asd_right, "position:x", asd_right_closed_x, slide_duration)
	
	# 动画结束后停止闪烁
	tween.finished.connect(_stop_yellow_light_blink)


# 开始黄灯闪烁
func _start_yellow_light_blink() -> void:
	if yellow_light:
		# 停止之前的闪烁
		if blink_tween:
			blink_tween.kill()
		
		# 创建新的闪烁动画（加快闪烁频率）
		blink_tween = create_tween()
		blink_tween.set_loops()
		blink_tween.tween_property(yellow_light, "modulate:a", 0.0, 0.10)
		blink_tween.tween_property(yellow_light, "modulate:a", 1.0, 0.10)
		print("黄灯开始闪烁")


# 停止黄灯闪烁
func _stop_yellow_light_blink() -> void:
	if blink_tween:
		blink_tween.kill()
		blink_tween = null
	if yellow_light:
		yellow_light.modulate.a = 1.0
		print("黄灯停止闪烁")


# IBP按钮点击 - 显示放大版本



# LCB钥匙按钮点击 - 顺时针转动
func _on_lcb_key_pressed() -> void:
	print("LCB钥匙按钮被点击")
	
	# 根据当前状态和方向决定下一步操作
	# 顺时针：自动位 → 隔离位 → 手动关位 → 手动开位
	# 逆时针：手动开位 → 手动关位 → 隔离位 → 自动位
	if lcb_clockwise:
		# 顺时针方向
		match lcb_current_state:
			LCBState.AUTO:
				_rotate_lcb_key_to_isolation()
			LCBState.ISOLATION:
				_rotate_lcb_key_to_manual_close()
			LCBState.MANUAL_CLOSE:
				_rotate_lcb_key_to_manual_open()
			LCBState.MANUAL_OPEN:
				# 到达最大位置，改为逆时针
				lcb_clockwise = false
				print("到达手动开位，改为逆时针转动")
				_rotate_lcb_key_to_manual_close()
	else:
		# 逆时针方向
		match lcb_current_state:
			LCBState.MANUAL_OPEN:
				_rotate_lcb_key_to_manual_close()
			LCBState.MANUAL_CLOSE:
				_rotate_lcb_key_back_to_isolation()
			LCBState.ISOLATION:
				_rotate_lcb_key_to_auto()
			LCBState.AUTO:
				# 到达最小位置，改为顺时针
				lcb_clockwise = true
				print("到达自动位，改为顺时针转动")
				_rotate_lcb_key_to_isolation()


# 自动位 → 隔离位（第一步）
func _rotate_lcb_key_to_isolation() -> void:
	print("LCB_KEY：自动位 → 隔离位")
	Global.log_event("操作LCB_KEY：自动位 → 隔离位")
	
	# 检查LCB_KEY是否已经到位并固定，如果是则记录随意转动
	if lcb_key_position_fixed and not lcb_key_moved_after_fixed:
		if _is_moving_away_from_required_position(LCBState.ISOLATION):
			lcb_key_moved_after_fixed = true
			print("【扣分警告】LCB_KEY在到位后被随意转动，将扣20分")
	
	lcb_current_state = LCBState.ISOLATION
	var target_rotation = lcb_base_rotation + (LCBState.ISOLATION * lcb_rotation_step)
	var tween = create_tween()
	tween.tween_property(lcb_key, "rotation", target_rotation, 0.3)
	tween.finished.connect(func():
		print("LCB_KEY已到达隔离位")
		# 隔离位时重置控制权限
		current_control_priority = 0
		print("LCB_KEY处于隔离位，控制权限重置")
	)


# 隔离位 → 手动关位（第二步）
func _rotate_lcb_key_to_manual_close() -> void:
	print("LCB_KEY：隔离位 → 手动关位")
	Global.log_event("操作LCB_KEY：隔离位 → 手动关位")
	
	# 检查LCB_KEY是否已经到位并固定，如果是则记录随意转动
	if lcb_key_position_fixed and not lcb_key_moved_after_fixed:
		if _is_moving_away_from_required_position(LCBState.MANUAL_CLOSE):
			lcb_key_moved_after_fixed = true
			print("【扣分警告】LCB_KEY在到位后被随意转动，将扣20分")
	
	lcb_manual_close_attempted = true
	lcb_current_state = LCBState.MANUAL_CLOSE
	var target_rotation = lcb_base_rotation + (LCBState.MANUAL_CLOSE * lcb_rotation_step)
	var tween = create_tween()
	tween.tween_property(lcb_key, "rotation", target_rotation, 0.3)
	tween.finished.connect(func():
		print("LCB_KEY已到达手动关位")
		_check_and_fix_lcb_position(LCBState.MANUAL_CLOSE)
		_handle_manual_close_state()
	)


# 手动关位 → 手动开位（第三步）
func _rotate_lcb_key_to_manual_open() -> void:
	print("LCB_KEY：手动关位 → 手动开位")
	Global.log_event("操作LCB_KEY：手动关位 → 手动开位")
	
	# 检查LCB_KEY是否已经到位并固定，如果是则记录随意转动
	if lcb_key_position_fixed and not lcb_key_moved_after_fixed:
		if _is_moving_away_from_required_position(LCBState.MANUAL_OPEN):
			lcb_key_moved_after_fixed = true
			print("【扣分警告】LCB_KEY在到位后被随意转动，将扣20分")
	
	lcb_manual_open_attempted = true
	lcb_current_state = LCBState.MANUAL_OPEN
	var target_rotation = lcb_base_rotation + (LCBState.MANUAL_OPEN * lcb_rotation_step)
	var tween = create_tween()
	tween.tween_property(lcb_key, "rotation", target_rotation, 0.3)
	tween.finished.connect(func():
		print("LCB_KEY已到达手动开位")
		_check_and_fix_lcb_position(LCBState.MANUAL_OPEN)
		_handle_manual_open_state()
	)


# 手动开位 → 手动关位（逆时针第一步）
func _rotate_lcb_key_from_manual_open_to_close() -> void:
	print("LCB_KEY：手动开位 → 手动关位")
	Global.log_event("操作LCB_KEY：手动开位 → 手动关位")
	
	# 检查LCB_KEY是否已经到位并固定，如果是则记录随意转动
	if lcb_key_position_fixed and not lcb_key_moved_after_fixed:
		if _is_moving_away_from_required_position(LCBState.MANUAL_CLOSE):
			lcb_key_moved_after_fixed = true
			print("【扣分警告】LCB_KEY在到位后被随意转动，将扣20分")
	
	lcb_current_state = LCBState.MANUAL_CLOSE
	var target_rotation = lcb_base_rotation + (LCBState.MANUAL_CLOSE * lcb_rotation_step)
	var tween = create_tween()
	tween.tween_property(lcb_key, "rotation", target_rotation, 0.3)
	tween.finished.connect(func():
		print("LCB_KEY已到达手动关位")
		_check_and_fix_lcb_position(LCBState.MANUAL_CLOSE)
		_handle_manual_close_state()
	)


# 手动关位 → 隔离位（逆时针第二步）
func _rotate_lcb_key_back_to_isolation() -> void:
	print("LCB_KEY：手动关位 → 隔离位")
	Global.log_event("操作LCB_KEY：手动关位 → 隔离位")
	
	# 检查LCB_KEY是否已经到位并固定，如果是则记录随意转动
	if lcb_key_position_fixed and not lcb_key_moved_after_fixed:
		if _is_moving_away_from_required_position(LCBState.ISOLATION):
			lcb_key_moved_after_fixed = true
			print("【扣分警告】LCB_KEY在到位后被随意转动，将扣20分")
	
	lcb_current_state = LCBState.ISOLATION
	var target_rotation = lcb_base_rotation + (LCBState.ISOLATION * lcb_rotation_step)
	var tween = create_tween()
	tween.tween_property(lcb_key, "rotation", target_rotation, 0.3)
	tween.finished.connect(func():
		print("LCB_KEY已到达隔离位")
		# 隔离位时重置控制权限
		current_control_priority = 0
		print("LCB_KEY处于隔离位，控制权限重置")
	)


# 隔离位 → 自动位（逆时针第三步）
func _rotate_lcb_key_to_auto() -> void:
	print("LCB_KEY：隔离位 → 自动位")
	Global.log_event("操作LCB_KEY：隔离位 → 自动位")
	
	# 检查LCB_KEY是否已经到位并固定，如果是则记录随意转动
	if lcb_key_position_fixed and not lcb_key_moved_after_fixed:
		if _is_moving_away_from_required_position(LCBState.AUTO):
			lcb_key_moved_after_fixed = true
			print("【扣分警告】LCB_KEY在到位后被随意转动，将扣20分")
	
	lcb_current_state = LCBState.AUTO
	var target_rotation = lcb_base_rotation + (LCBState.AUTO * lcb_rotation_step)
	var tween = create_tween()
	tween.tween_property(lcb_key, "rotation", target_rotation, 0.3)
	tween.finished.connect(func():
		print("LCB_KEY已到达自动位")
		# 自动位时重置控制权限
		current_control_priority = 0
		print("LCB_KEY处于自动位，控制权限重置")
	)


# 检查并标记LCB_KEY是否到位
func _check_and_fix_lcb_position(target_state: int) -> void:
	# 根据当前故障类型和状态判断是否到位
	match current_fault_type:
		FaultType.CANNOT_OPEN:
			# 无法打开故障：只有手动开位算到位（手动关位只是经过，不是目标位置）
			if target_state == LCBState.MANUAL_OPEN:
				lcb_key_position_fixed = true
				print("LCB_KEY已操作到位并固定")
			elif target_state == LCBState.MANUAL_CLOSE:
				# 手动关位只是经过，不标记为到位（除非是流程2的最后一步，由其他逻辑处理）
				print("LCB_KEY经过手动关位（未固定）")
		FaultType.CANNOT_CLOSE:
			# 无法关闭故障：手动关位或手动开位都算到位
			if target_state == LCBState.MANUAL_CLOSE or target_state == LCBState.MANUAL_OPEN:
				lcb_key_position_fixed = true
				print("LCB_KEY已操作到位并固定")


# 检查是否转离了要求的档位
func _is_moving_away_from_required_position(next_state: int) -> bool:
	match current_fault_type:
		FaultType.CANNOT_OPEN:
			# 无法打开故障：只有在手动开位到位后才需要检查
			# 由于档位顺序是 自动->隔离->手动关->手动开，
			# 所以只有在手动开位标记为到位后，转动到其他档位才算随意转动
			if lcb_key_position_fixed and lcb_current_state == LCBState.MANUAL_OPEN:
				# 流程2的特殊情况：如果T_KEY已经打开过门，允许转到手动关位（操作4是正常流程）
				# 由于档位顺序是 手动开->隔离->手动关，所以允许转到隔离位或手动关位
				if t_key_opened_door and (next_state == LCBState.ISOLATION or next_state == LCBState.MANUAL_CLOSE):
					return false  # 这是正常的操作4，不扣分
				# 其他情况：从手动开位转走都算随意转动
				return true
		FaultType.CANNOT_CLOSE:
			# 无法关闭故障：根据处理阶段判断
			if lcb_key_position_fixed and lcb_current_state == LCBState.MANUAL_CLOSE:
				# 流程4的特殊情况：如果ASD未关闭（还在开门状态），允许转到手动开位（操作2是正常流程）
				if is_door_open and next_state == LCBState.MANUAL_OPEN:
					return false  # 这是正常的操作2，不扣分
				# 手动关成功，应该保持在手动关位
				return next_state != LCBState.MANUAL_CLOSE
			elif lcb_key_position_fixed and lcb_current_state == LCBState.MANUAL_OPEN:
				# 手动关失败转手动开后，应该保持在手动开位
				return next_state != LCBState.MANUAL_OPEN
	return false


# 处理手动开位状态
func _handle_manual_open_state() -> void:
	# 强制设置控制权限为LCB_KEY
	current_control_priority = ControlPriority.LCB_KEY
	
	match current_fault_type:
		FaultType.CANNOT_OPEN:
			# 无法打开故障：LCB手动开位时，随机决定是否成功
			if not is_door_open:
				# 随机决定是否成功（50%概率）
				var is_success = randf() < 0.5
				if is_success:
					_open_doors(ControlPriority.LCB_KEY)
					print("LCB_KEY手动开位：ASD已成功打开")
				else:
					print("LCB_KEY手动开位：ASD未响应（故障状态），需要使用T_KEY")
			else:
				print("LCB_KEY手动开位：ASD已经打开")
			
		FaultType.CANNOT_CLOSE:
			# 无法关闭故障：当LCB手动关位无效后，转到手动开位
			if not is_door_open:
				_open_doors(ControlPriority.LCB_KEY)
				print("LCB_KEY手动开位：ASD已打开（无法关闭故障的处置）")
			else:
				print("LCB_KEY手动开位：ASD已经打开")
		
		_:
			# 无故障情况
			if not is_door_open:
				_open_doors(ControlPriority.LCB_KEY)
				print("LCB_KEY手动开位：ASD已打开")


# 处理手动关位状态
func _handle_manual_close_state() -> void:
	# 强制设置控制权限为LCB_KEY
	current_control_priority = ControlPriority.LCB_KEY
	
	match current_fault_type:
		FaultType.CANNOT_OPEN:
			# 无法打开故障：列车出清后关闭ASD
			if is_door_open:
				_close_doors(ControlPriority.LCB_KEY)
				print("LCB_KEY手动关位：ASD已关闭（列车出清）")
			else:
				print("LCB_KEY手动关位：ASD已经关闭")
			
		FaultType.CANNOT_CLOSE:
			# 无法关闭故障：尝试关闭ASD，随机决定是否成功
			if is_door_open:
				# 随机决定是否成功（50%概率）
				var is_success = randf() < 0.5
				if is_success:
					_close_doors(ControlPriority.LCB_KEY)
					print("LCB_KEY手动关位：ASD已成功关闭")
				else:
					print("LCB_KEY手动关位：ASD未响应（故障状态），需要转到手动开位")
			else:
				print("LCB_KEY手动关位：ASD已经关闭")
		
		_:
			# 无故障情况
			if is_door_open:
				_close_doors(ControlPriority.LCB_KEY)
				print("LCB_KEY手动关位：ASD已关闭")


# 返回按钮点击
func _on_back_pressed() -> void:
	print("返回主菜单")
	get_tree().change_scene_to_file("res://screne/Main.tscn")


# 引导乘客上下车按钮点击
func _on_guide_passengers_pressed() -> void:
	print("引导乘客上下车按钮被点击")
	guide_passengers_clicked = true
	Global.log_event("点击引导乘客上下车按钮")
	_show_message_dialog("乘客上下车完毕，列车已出清！")


# 处置完毕按钮点击 - 结束训练
func _on_end_training_pressed() -> void:
	print("处置完毕按钮被点击，训练结束")
	
	# 计算评分
	var score_result = _calculate_score()
	
	# 显示评分弹窗
	_show_score_dialog(score_result)


# 评分结果结构
class ScoreResult:
	var total_score: int = 0
	var max_score: int = 100
	var deductions: Array[Dictionary] = []
	var is_passed: bool = false


# 计算评分
func _calculate_score() -> ScoreResult:
	var result = ScoreResult.new()
	result.max_score = 100
	result.total_score = 100
	
	print("==================================================")
	print("【评分开始】")
	print("故障类型：" + _get_fault_type_name())
	
	# 满分100分，采用扣分制
	result.max_score = 100
	result.total_score = 100
	
	match current_fault_type:
		FaultType.CANNOT_OPEN:
			# 无法打开故障：判断是流程1还是流程2
			print("\n【无法打开故障评分】")
			
			if lcb_manual_open_attempted and is_door_open and not t_key_used:
				# 流程1：单步操作，操作1成功，ASD直接打开
				print("处置流程：操作LCB_KEY手动开位，ASD成功打开（单步操作）")
				
				# 单步操作情形：未操作则直接判0分
				print("- 操作1（LCB_KEY至手动开位）：20分")
				
			elif not lcb_manual_open_attempted and t_key_used and t_key_opened_door:
				# 流程2变体：未操作LCB直接使用了T_KEY（未按流程操作）
				print("处置流程：未按流程操作，直接使用T_KEY打开故障门")
				
				# 操作1：未操作LCB_KEY至手动开位
				result.total_score -= 20
				result.deductions.append({
					"item": "未操作LCB_KEY至手动开位",
					"points": 20
				})
				print("- 操作1(未操作LCB_KEY至手动开位)：-20分")
				
				# 操作2：使用T_KEY（已操作，但扣分）
				result.total_score -= 20
				result.deductions.append({
					"item": "未按流程操作(LCB未转到手动开位就使用T_KEY)",
					"points": 20
				})
				print("- 操作2(使用T_KEY)：已操作，但未按流程(LCB未转到手动开位)：-20分")
				
				# 操作3：点击引导乘客上下车按钮
				if not guide_passengers_clicked:
					result.total_score -= 20
					result.deductions.append({
						"item": "未点击引导乘客上下车按钮",
						"points": 20
					})
					print("- 操作3（未点击引导乘客上下车按钮）：-20分")
				else:
					print("- 操作3（点击引导乘客上下车按钮）：已操作")
				
				# 操作4：LCB_KEY至手动关位
				if not lcb_manual_close_attempted:
					result.total_score -= 20
					result.deductions.append({
						"item": "未操作LCB_KEY至手动关位",
						"points": 20
					})
					print("- 操作4(未操作LCB_KEY至手动关位)：-20分")
				else:
					print("- 操作4(LCB_KEY至手动关位)：已操作")
				
			elif lcb_manual_open_attempted and t_key_used and t_key_opened_door:
				# 流程2：多步操作，操作1失败，需要操作2、3、4
				print("处置流程：LCB手动开无效，使用T_KEY，引导乘客，LCB手动关（多步操作）")
				
				# 操作1：LCB_KEY至手动开位（已操作，不扣分）
				print("- 操作1（LCB_KEY至手动开位）：已操作")
				
				# 操作2：使用T_KEY（已操作，不扣分）
				print("- 操作2（使用T_KEY打开故障门）：已操作")
				
				# 操作3：点击引导乘客上下车按钮
				if not guide_passengers_clicked:
					result.total_score -= 20
					result.deductions.append({
						"item": "未点击引导乘客上下车按钮",
						"points": 20
					})
					print("- 操作3（未点击引导乘客上下车按钮）：-20分")
				else:
					print("- 操作3（点击引导乘客上下车按钮）：已操作")
				
				# 操作4：LCB_KEY至手动关位
				if not lcb_manual_close_attempted:
					result.total_score -= 20
					result.deductions.append({
						"item": "未操作LCB_KEY至手动关位",
						"points": 20
					})
					print("- 操作4(未操作LCB_KEY至手动关位)：-20分")
				else:
					print("- 操作4(LCB_KEY至手动关位)：已操作")
				
				# 多步操作的基础分60分（3步x20分），加上操作1的20分，共80分
				# 但按满分100分计算，剩余20分作为基础分
				
			else:
				# 未完成基本操作，判0分
				print("处置流程：未完成基本操作")
				result.total_score = 0
				result.deductions.append({
					"item": "未完成基本操作流程",
					"points": 100
				})
				print("- 未完成基本操作：判0分")
		
		FaultType.CANNOT_CLOSE:
			# 无法关闭故障：判断是流程3还是流程4
			print("\n【无法关闭故障评分】")
			
			if lcb_manual_close_attempted and not is_door_open and not lcb_manual_open_attempted:
				# 流程3：单步操作，操作1成功，ASD直接关闭
				print("处置流程：操作LCB_KEY手动关位，ASD成功关闭（单步操作）")
				
				# 单步操作情形：未操作则直接判0分
				print("- 操作1（LCB_KEY至手动关位）：20分")
				
			elif lcb_manual_close_attempted and lcb_manual_open_attempted and is_door_open:
				# 流程4：多步操作，操作1失败，需要操作2
				print("处置流程：LCB手动关无效，转到手动开位（多步操作）")
				
				# 操作1：LCB_KEY至手动关位（已操作，不扣分）
				print("- 操作1（LCB_KEY至手动关位）：已操作")
				
				# 操作2：LCB_KEY至手动开位（已操作，不扣分）
				print("- 操作2（LCB_KEY至手动开位）：已操作")
				
				# 多步操作的基础分40分（2步×20分），加上操作1的20分，共60分
				# 但按满分100分计算，剩余40分作为基础分
				
			else:
				# 未完成基本操作，判0分
				print("处置流程：未完成基本操作")
				result.total_score = 0
				result.deductions.append({
					"item": "未完成基本操作流程",
					"points": 100
				})
				print("- 未完成基本操作：判0分")
	
	# 检查LCB_KEY是否在到位后被随意转动
	if lcb_key_moved_after_fixed:
		result.total_score -= 20
		result.deductions.append({
			"item": "LCB_KEY到位后随意转动",
			"points": 20
		})
		print("- LCB_KEY到位后随意转动：-20分")
	
	# 确保分数不低于0
	result.total_score = max(result.total_score, 0)
	
	print("\n【评分结果】")
	print("得分：" + str(result.total_score) + " / " + str(result.max_score))
	print("==================================================")
	
	return result


# 显示评分弹窗
func _show_score_dialog(result: ScoreResult) -> void:
	# 保存训练记录（非100分才会保存）
	Global.log_event("处置完毕，评分：" + str(result.total_score) + " 分")
	Global.save_training_record("站台门故障处置", result.total_score, result.deductions)
	# 创建评分弹窗根节点
	var dialog = Control.new()
	dialog.name = "ScoreDialog"
	dialog.layout_mode = 3
	dialog.anchors_preset = 15
	
	# 创建遮罩层
	var overlay = ColorRect.new()
	overlay.name = "Overlay"
	overlay.layout_mode = 1
	overlay.anchors_preset = 15
	overlay.color = Color(0, 0, 0, 0.5)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialog.add_child(overlay)
	
	# 创建面板
	var panel = Panel.new()
	panel.name = "Panel"
	panel.custom_minimum_size = Vector2(500, 400)
	panel.layout_mode = 1
	panel.anchors_preset = 8
	panel.offset_left = -250.0
	panel.offset_top = -200.0
	panel.offset_right = 250.0
	panel.offset_bottom = 200.0
	panel.grow_horizontal = 2
	panel.grow_vertical = 2
	
	# 设置面板样式
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.95, 0.95, 0.95, 1)
	panel_style.corner_radius_top_left = 10
	panel_style.corner_radius_top_right = 10
	panel_style.corner_radius_bottom_right = 10
	panel_style.corner_radius_bottom_left = 10
	panel.add_theme_stylebox_override("panel", panel_style)
	dialog.add_child(panel)
	
	# 创建标题
	var title_label = Label.new()
	title_label.name = "Title"
	title_label.layout_mode = 1
	title_label.anchors_preset = 10
	title_label.anchor_right = 1.0
	title_label.offset_top = 40.0
	title_label.offset_bottom = 90.0
	title_label.grow_horizontal = 2
	title_label.add_theme_color_override("font_color", Color(0, 0, 0, 1))
	title_label.add_theme_font_size_override("font_size", 40)
	title_label.text = "成绩"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(title_label)
	
	# 显示得分
	var score_label = Label.new()
	score_label.name = "ScoreLabel"
	score_label.layout_mode = 1
	score_label.anchors_preset = 10
	score_label.anchor_right = 1.0
	score_label.offset_top = 110.0
	score_label.offset_bottom = 170.0
	score_label.grow_horizontal = 2
	score_label.add_theme_color_override("font_color", Color(0.2, 0.6, 0.2, 1))
	score_label.add_theme_font_size_override("font_size", 48)
	score_label.text = "得分：" + str(result.total_score) + "分"
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(score_label)
	
	# 扣分点按钮
	var deduction_button = Button.new()
	deduction_button.name = "DeductionButton"
	deduction_button.layout_mode = 1
	deduction_button.anchors_preset = 10
	deduction_button.anchor_right = 1.0
	deduction_button.offset_left = 100.0
	deduction_button.offset_top = 200.0
	deduction_button.offset_right = -100.0
	deduction_button.offset_bottom = 260.0
	deduction_button.grow_horizontal = 2
	deduction_button.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	deduction_button.add_theme_font_size_override("font_size", 28)
	var deduction_button_style = StyleBoxFlat.new()
	deduction_button_style.bg_color = Color(0.9, 0.3, 0.3, 1)
	deduction_button_style.corner_radius_top_left = 8
	deduction_button_style.corner_radius_top_right = 8
	deduction_button_style.corner_radius_bottom_right = 8
	deduction_button_style.corner_radius_bottom_left = 8
	deduction_button.add_theme_stylebox_override("normal", deduction_button_style)
	deduction_button.text = "扣分点"
	deduction_button.pressed.connect(_on_show_deduction_reasons.bind(result))
	deduction_button.visible = result.deductions.size() > 0
	panel.add_child(deduction_button)
	
	# 创建确认按钮
	var confirm_button = Button.new()
	confirm_button.name = "ConfirmButton"
	confirm_button.layout_mode = 1
	confirm_button.anchors_preset = 10
	confirm_button.anchor_right = 1.0
	confirm_button.offset_left = 100.0
	confirm_button.offset_top = 290.0
	confirm_button.offset_right = -100.0
	confirm_button.offset_bottom = 350.0
	confirm_button.grow_horizontal = 2
	confirm_button.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	confirm_button.add_theme_font_size_override("font_size", 28)
	var confirm_style = StyleBoxFlat.new()
	confirm_style.bg_color = Color(0.2, 0.4, 0.9, 1)
	confirm_style.corner_radius_top_left = 8
	confirm_style.corner_radius_top_right = 8
	confirm_style.corner_radius_bottom_right = 8
	confirm_style.corner_radius_bottom_left = 8
	confirm_button.add_theme_stylebox_override("normal", confirm_style)
	confirm_button.text = "确认"
	confirm_button.pressed.connect(_on_confirm_pressed.bind(dialog))
	panel.add_child(confirm_button)
	
	add_child(dialog)
	print("评分弹窗已显示，得分：" + str(result.total_score))


# 确定按钮点击
# 显示扣分明细
func _on_show_deduction_reasons(result: ScoreResult) -> void:
	print("显示扣分明细")
	
	# 创建扣分明细弹窗
	var deduction_dialog = Control.new()
	deduction_dialog.name = "DeductionReasonsDialog"
	deduction_dialog.layout_mode = 3
	deduction_dialog.anchors_preset = 15
	
	# 遮罩层
	var overlay = ColorRect.new()
	overlay.name = "Overlay"
	overlay.layout_mode = 1
	overlay.anchors_preset = 15
	overlay.color = Color(0, 0, 0, 0.5)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deduction_dialog.add_child(overlay)
	
	# 面板
	var panel = Panel.new()
	panel.name = "Panel"
	panel.custom_minimum_size = Vector2(600, 500)
	panel.layout_mode = 1
	panel.anchors_preset = 8
	panel.offset_left = -300.0
	panel.offset_top = -250.0
	panel.offset_right = 300.0
	panel.offset_bottom = 250.0
	panel.grow_horizontal = 2
	panel.grow_vertical = 2
	
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.95, 0.95, 0.95, 1)
	panel_style.corner_radius_top_left = 10
	panel_style.corner_radius_top_right = 10
	panel_style.corner_radius_bottom_right = 10
	panel_style.corner_radius_bottom_left = 10
	panel.add_theme_stylebox_override("panel", panel_style)
	deduction_dialog.add_child(panel)
	
	# 标题
	var title_label = Label.new()
	title_label.name = "Title"
	title_label.layout_mode = 1
	title_label.anchors_preset = 10
	title_label.anchor_right = 1.0
	title_label.offset_top = 20.0
	title_label.offset_bottom = 70.0
	title_label.grow_horizontal = 2
	title_label.add_theme_color_override("font_color", Color(0, 0, 0, 1))
	title_label.add_theme_font_size_override("font_size", 36)
	title_label.text = "扣分点"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(title_label)
	
	# 扣分列表
	var scroll = ScrollContainer.new()
	scroll.name = "ScrollContainer"
	scroll.layout_mode = 1
	scroll.anchors_preset = 15
	scroll.anchor_right = 1.0
	scroll.anchor_bottom = 1.0
	scroll.offset_left = 30.0
	scroll.offset_top = 80.0
	scroll.offset_right = -30.0
	scroll.offset_bottom = -90.0
	scroll.grow_horizontal = 2
	scroll.grow_vertical = 2
	panel.add_child(scroll)
	
	var vbox = VBoxContainer.new()
	vbox.name = "VBoxContainer"
	vbox.layout_mode = 1
	vbox.anchors_preset = 10
	vbox.anchor_right = 1.0
	vbox.grow_horizontal = 2
	scroll.add_child(vbox)
	
	# 添加扣分项
	if result.deductions.size() == 0:
		var no_deduction_label = Label.new()
		no_deduction_label.add_theme_color_override("font_color", Color(0.3, 0.3, 0.3, 1))
		no_deduction_label.add_theme_font_size_override("font_size", 24)
		no_deduction_label.text = "本次操作无扣分"
		no_deduction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(no_deduction_label)
	else:
		for deduction in result.deductions:
			var item_label = Label.new()
			item_label.add_theme_color_override("font_color", Color(0.8, 0.2, 0.2, 1))
			item_label.add_theme_font_size_override("font_size", 22)
			item_label.text = "- " + deduction.item + " (扣" + str(deduction.points) + "分)"
			item_label.autowrap_mode = TextServer.AUTOWRAP_OFF
			vbox.add_child(item_label)
	
	# 关闭按钮
	var close_button = Button.new()
	close_button.name = "CloseButton"
	close_button.layout_mode = 1
	close_button.anchors_preset = 7
	close_button.anchor_left = 0.5
	close_button.anchor_top = 1.0
	close_button.anchor_right = 0.5
	close_button.anchor_bottom = 1.0
	close_button.offset_left = -100.0
	close_button.offset_top = -70.0
	close_button.offset_right = 100.0
	close_button.offset_bottom = -20.0
	close_button.grow_horizontal = 2
	close_button.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	close_button.add_theme_font_size_override("font_size", 28)
	var close_style = StyleBoxFlat.new()
	close_style.bg_color = Color(0.2, 0.4, 0.9, 1)
	close_style.corner_radius_top_left = 8
	close_style.corner_radius_top_right = 8
	close_style.corner_radius_bottom_right = 8
	close_style.corner_radius_bottom_left = 8
	close_button.add_theme_stylebox_override("normal", close_style)
	close_button.text = "关闭"
	close_button.pressed.connect(func(): deduction_dialog.queue_free())
	panel.add_child(close_button)
	
	add_child(deduction_dialog)

func _on_confirm_pressed(dialog: Control) -> void:
	print("确定按钮点击，返回主菜单")
	dialog.queue_free()
	get_tree().change_scene_to_file("res://screne/Main.tscn")


# IBP_PSD_Zoom开门按钮点击
# 显示消息弹窗
func _show_message_dialog(message: String) -> void:
	# 创建自定义弹窗
	var dialog = Control.new()
	dialog.name = "MessageDialog"
	dialog.layout_mode = 3
	dialog.anchors_preset = 15
	
	# 创建遮罩层
	var overlay = ColorRect.new()
	overlay.name = "Overlay"
	overlay.layout_mode = 1
	overlay.anchors_preset = 15
	overlay.color = Color(0, 0, 0, 0.5)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialog.add_child(overlay)
	
	# 创建面板
	var panel = Panel.new()
	panel.name = "Panel"
	panel.custom_minimum_size = Vector2(600, 400)
	panel.layout_mode = 1
	panel.anchors_preset = 8
	panel.offset_left = -300.0
	panel.offset_top = -200.0
	panel.offset_right = 300.0
	panel.offset_bottom = 200.0
	panel.grow_horizontal = 2
	panel.grow_vertical = 2
	
	# 设置面板样式
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.95, 0.95, 0.95, 1)
	panel_style.corner_radius_top_left = 15
	panel_style.corner_radius_top_right = 15
	panel_style.corner_radius_bottom_right = 15
	panel_style.corner_radius_bottom_left = 15
	panel.add_theme_stylebox_override("panel", panel_style)
	dialog.add_child(panel)
	
	# 创建标题
	var title_label = Label.new()
	title_label.name = "Title"
	title_label.layout_mode = 1
	title_label.anchors_preset = 10
	title_label.anchor_right = 1.0
	title_label.offset_top = 40.0
	title_label.offset_bottom = 100.0
	title_label.grow_horizontal = 2
	title_label.add_theme_color_override("font_color", Color(0, 0, 0, 1))
	title_label.add_theme_font_size_override("font_size", 36)
	title_label.text = "提示"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(title_label)
	
	# 创建消息内容
	var message_label = Label.new()
	message_label.name = "MessageLabel"
	message_label.layout_mode = 1
	message_label.anchors_preset = 10
	message_label.anchor_right = 1.0
	message_label.offset_left = 40.0
	message_label.offset_top = 120.0
	message_label.offset_right = -40.0
	message_label.offset_bottom = 280.0
	message_label.grow_horizontal = 2
	message_label.add_theme_color_override("font_color", Color(0.2, 0.2, 0.2, 1))
	message_label.add_theme_font_size_override("font_size", 28)
	message_label.text = message
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(message_label)
	
	# 创建确定按钮
	var confirm_button = Button.new()
	confirm_button.name = "ConfirmButton"
	confirm_button.layout_mode = 1
	confirm_button.anchors_preset = 10
	confirm_button.anchor_right = 1.0
	confirm_button.offset_left = 200.0
	confirm_button.offset_top = 300.0
	confirm_button.offset_right = -200.0
	confirm_button.offset_bottom = 360.0
	confirm_button.grow_horizontal = 2
	confirm_button.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	confirm_button.add_theme_font_size_override("font_size", 28)
	var confirm_style = StyleBoxFlat.new()
	confirm_style.bg_color = Color(0.2, 0.4, 0.9, 1)
	confirm_style.corner_radius_top_left = 10
	confirm_style.corner_radius_top_right = 10
	confirm_style.corner_radius_bottom_right = 10
	confirm_style.corner_radius_bottom_left = 10
	confirm_button.add_theme_stylebox_override("normal", confirm_style)
	confirm_button.text = "确定"
	confirm_button.pressed.connect(_on_message_dialog_confirmed.bind(dialog))
	panel.add_child(confirm_button)
	
	add_child(dialog)


# 消息弹窗确定按钮点击
func _on_message_dialog_confirmed(dialog: Control) -> void:
	dialog.queue_free()
	print("消息弹窗已关闭")
