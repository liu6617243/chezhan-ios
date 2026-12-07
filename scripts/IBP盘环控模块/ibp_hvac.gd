class_name IBPHVACModule
extends Control

@onready var hvac_image: TextureRect = $HVACImage
@onready var back_button: Button = $BackButton
@onready var invisible_button: Button = $HVACImage/InvisibleButton
@onready var hvac_key_button: Button = $HVACImage/HVACKeyButton

# 指示灯数组
@onready var indicators: Array[Control] = []

# 样式引用
var style_red: StyleBoxFlat
var style_off: StyleBoxFlat

# HVACKeyButton 档位状态
enum KeyPosition {AUTO, MANUAL}
var current_key_position: KeyPosition = KeyPosition.AUTO
const AUTO_ANGLE: float = 25.0
const MANUAL_ANGLE: float = -70.0

# 指示灯状态
var indicator3_active: bool = false
var indicator5_40_states: Dictionary = {}  # 记录Indicator5-40的状态
var flashing_indicators: Dictionary = {}  # 正在闪烁的指示灯
var flashing_counts: Dictionary = {}  # 闪烁计数器

func _ready() -> void:
	print("【诊断】ibp_hvac.gd 脚本开始执行")
	
	# 设置为横屏
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE)
	
	# 初始化样式
	style_red = StyleBoxFlat.new()
	style_red.bg_color = Color(1, 0, 0, 1)
	style_red.corner_radius_top_left = 15
	style_red.corner_radius_top_right = 15
	style_red.corner_radius_bottom_right = 15
	style_red.corner_radius_bottom_left = 15
	
	style_off = StyleBoxFlat.new()
	style_off.bg_color = Color(0.3, 0.3, 0.3, 1)
	style_off.corner_radius_top_left = 15
	style_off.corner_radius_top_right = 15
	style_off.corner_radius_bottom_right = 15
	style_off.corner_radius_bottom_left = 15
	
	# 收集所有指示灯
	for i in range(1, 41):
		var indicator = hvac_image.get_node("Indicator" + str(i))
		if indicator:
			indicators.append(indicator)
			# 默认不可见
			indicator.modulate = Color(1, 1, 1, 0)
			_set_indicator_style(indicator, style_off)
			
			# 连接Indicator3-40的点击事件
			if i >= 3 and indicator is Button:
				indicator.pressed.connect(_on_indicator_pressed.bind(i))
				indicator.disabled = true  # 默认禁用，只有手动位可用
	
	print("初始化完成，共找到 ", indicators.size(), " 个指示灯")
	
	# 连接InvisibleButton的按住和松开事件
	if invisible_button:
		invisible_button.button_down.connect(_on_invisible_button_down)
		invisible_button.button_up.connect(_on_invisible_button_up)
		print("InvisibleButton 信号已连接")
	
	# 初始化HVACKeyButton - 设置为自动位（25°）
	if hvac_key_button:
		hvac_key_button.pressed.connect(_on_hvac_key_button_pressed)
		_update_key_rotation()
		print("HVACKeyButton 初始状态：自动位 (", AUTO_ANGLE, "°)")

func _on_hvac_key_button_pressed() -> void:
	# 切换档位
	if current_key_position == KeyPosition.AUTO:
		current_key_position = KeyPosition.MANUAL
		print("HVACKeyButton 切换到：手动挡 (", MANUAL_ANGLE, "°)")
	else:
		current_key_position = KeyPosition.AUTO
		print("HVACKeyButton 切换到：自动位 (", AUTO_ANGLE, "°)")
	_update_key_rotation()

func _update_key_rotation() -> void:
	# 根据当前档位设置旋转角度
	var target_angle: float = AUTO_ANGLE if current_key_position == KeyPosition.AUTO else MANUAL_ANGLE
	if hvac_key_button:
		hvac_key_button.rotation_degrees = target_angle
	
	# 更新指示灯状态
	_update_indicators_by_key_position()

func _set_indicator_style(indicator: Control, style: StyleBoxFlat) -> void:
	# 根据节点类型设置正确的样式名称
	if indicator is Button:
		indicator.add_theme_stylebox_override("normal", style)
		indicator.add_theme_stylebox_override("pressed", style)
		indicator.add_theme_stylebox_override("hover", style)
		indicator.add_theme_stylebox_override("disabled", style)
	else:
		indicator.add_theme_stylebox_override("panel", style)

func _update_indicators_by_key_position() -> void:
	if indicators.size() < 2:
		return
	
	var indicator1 = indicators[0]
	var indicator2 = indicators[1]
	
	if current_key_position == KeyPosition.AUTO:
		# 自动位：Indicator1 不亮，Indicator2 红色高亮
		_set_indicator_style(indicator1, style_off)
		indicator1.modulate = Color(1, 1, 1, 0)
		_set_indicator_style(indicator2, style_red)
		indicator2.modulate = Color(1, 1, 1, 1)
		print("自动位：Indicator1 关闭，Indicator2 红色高亮")
		
		# 自动位时禁用Indicator3-40
		for i in range(2, indicators.size()):
			if indicators[i] is Button:
				indicators[i].disabled = true
	else:
		# 手动位：Indicator1 红色高亮，Indicator2 不亮
		_set_indicator_style(indicator1, style_red)
		indicator1.modulate = Color(1, 1, 1, 1)
		_set_indicator_style(indicator2, style_off)
		indicator2.modulate = Color(1, 1, 1, 0)
		print("手动位：Indicator1 红色高亮，Indicator2 关闭")
		
		# 手动位时启用Indicator3-40
		for i in range(2, indicators.size()):
			if indicators[i] is Button:
				indicators[i].disabled = false

func _on_invisible_button_down() -> void:
	print("按住不可见按钮 - 指示灯红色高亮")
	# 所有指示灯变为红色可见
	for indicator in indicators:
		_set_indicator_style(indicator, style_red)
		indicator.modulate = Color(1, 1, 1, 1)

func _on_invisible_button_up() -> void:
	print("松开不可见按钮 - 恢复档位对应的指示灯状态")
	# 恢复档位对应的指示灯状态
	_update_indicators_by_key_position()
	# 恢复Indicator3-40的状态
	if indicators.size() < 3:
		return
	
	# Indicator3根据indicator3_active状态恢复
	if indicator3_active:
		_set_indicator_style(indicators[2], style_red)
		indicators[2].modulate = Color(1, 1, 1, 1)
	else:
		_set_indicator_style(indicators[2], style_off)
		indicators[2].modulate = Color(1, 1, 1, 0)
	
	# Indicator4不亮
	if indicators.size() >= 4:
		_set_indicator_style(indicators[3], style_off)
		indicators[3].modulate = Color(1, 1, 1, 0)
	
	# Indicator5-40根据状态恢复
	for i in range(4, indicators.size()):
		var idx = i + 1  # 实际指示灯编号
		if indicator5_40_states.has(idx) and indicator5_40_states[idx]:
			_set_indicator_style(indicators[i], style_red)
			indicators[i].modulate = Color(1, 1, 1, 1)
		else:
			_set_indicator_style(indicators[i], style_off)
			indicators[i].modulate = Color(1, 1, 1, 0)

func _on_indicator_pressed(indicator_index: int) -> void:
	print("Indicator", indicator_index, "被点击")
	
	if indicator_index == 3:
		# Indicator3点击后高亮，Indicator5-40熄灭
		indicator3_active = true
		if indicators.size() >= 3:
			_set_indicator_style(indicators[2], style_red)
			indicators[2].modulate = Color(1, 1, 1, 1)
		
		# 熄灭Indicator5-40
		for i in range(4, indicators.size()):
			var idx = i + 1
			_set_indicator_style(indicators[i], style_off)
			indicators[i].modulate = Color(1, 1, 1, 0)
			# 停止闪烁
			if flashing_indicators.has(idx):
				flashing_indicators[idx].stop()
				flashing_indicators.erase(idx)
			indicator5_40_states[idx] = false
		print("Indicator3 高亮，Indicator5-40 熄灭")
		
	elif indicator_index == 4:
		# Indicator4点击后熄灭Indicator3
		indicator3_active = false
		if indicators.size() >= 3:
			_set_indicator_style(indicators[2], style_off)
			indicators[2].modulate = Color(1, 1, 1, 0)
		print("Indicator4 点击，Indicator3 熄灭")
		
	elif indicator_index >= 5 and indicator_index <= 40:
		# Indicator5-40点击后闪烁5秒，然后常亮
		_start_indicator_flash(indicator_index)

func _start_indicator_flash(indicator_index: int) -> void:
	# 如果已经在闪烁，先停止
	if flashing_indicators.has(indicator_index):
		flashing_indicators[indicator_index].stop()
		flashing_indicators.erase(indicator_index)
		flashing_counts.erase(indicator_index)
	
	var indicator = hvac_image.get_node("Indicator" + str(indicator_index))
	if not indicator:
		return
	
	var max_flash = 10  # 5秒 / 0.5秒 = 10次
	flashing_counts[indicator_index] = 0
	
	var timer = Timer.new()
	timer.wait_time = 0.5
	timer.one_shot = false
	add_child(timer)
	
	flashing_indicators[indicator_index] = timer
	
	timer.timeout.connect(func():
		flashing_counts[indicator_index] += 1
		if flashing_counts[indicator_index] >= max_flash:
			# 闪烁结束，常亮
			timer.stop()
			flashing_indicators.erase(indicator_index)
			flashing_counts.erase(indicator_index)
			_set_indicator_style(indicator, style_red)
			indicator.modulate = Color(1, 1, 1, 1)
			indicator5_40_states[indicator_index] = true
			print("Indicator", indicator_index, "闪烁结束，常亮")
		else:
			# 切换高亮/熄灭状态
			if flashing_counts[indicator_index] % 2 == 1:
				# 奇数次：高亮（红色）
				_set_indicator_style(indicator, style_red)
				indicator.modulate = Color(1, 1, 1, 1)
			else:
				# 偶数次：熄灭（透明）
				_set_indicator_style(indicator, style_off)
				indicator.modulate = Color(1, 1, 1, 0)
	)
	
	timer.start()
	print("Indicator", indicator_index, "开始闪烁")

func _on_back_button_pressed():
	get_tree().change_scene_to_file("res://screne/Main.tscn")
