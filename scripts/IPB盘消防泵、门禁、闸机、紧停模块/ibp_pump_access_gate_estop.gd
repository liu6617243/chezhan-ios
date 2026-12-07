class_name IBPPumpAccessGateEstop
extends Control

@onready var back_button: Button = $BackButton
@onready var key_button_1: TextureRect = $BackgroundImage/KeyButton1
@onready var key_button_1_click: Button = $BackgroundImage/KeyButton1/Button
@onready var key_button_2: TextureRect = $BackgroundImage/KeyButton2
@onready var key_button_2_click: Button = $BackgroundImage/KeyButton2/Button
@onready var indicator_1: Panel = $BackgroundImage/Indicator1
@onready var indicator_2: Panel = $BackgroundImage/Indicator2
@onready var indicator_2_button: Button = $BackgroundImage/Indicator2/Indicator2Button
@onready var indicator_3: Panel = $BackgroundImage/Indicator3
@onready var indicator_3_button: Button = $BackgroundImage/Indicator3/Indicator3Button
@onready var indicator_4: Panel = $BackgroundImage/Indicator4
@onready var indicator_4_button: Button = $BackgroundImage/Indicator4/Indicator4Button
@onready var indicator_5: Panel = $BackgroundImage/Indicator5
@onready var indicator_5_button: Button = $BackgroundImage/Indicator5/Indicator5Button
@onready var action_button_1: Button = $BackgroundImage/ActionButton1
@onready var action_button_2: Button = $BackgroundImage/ActionButton2
@onready var action_button_3: Button = $BackgroundImage/ActionButton3

# KeyButton1 档位状态：false=FAS允许位(45°), true=FAS禁止位(135°)
var key_button_1_state: bool = false

# KeyButton2 档位状态：false=正常位(90°), true=紧急位(0°)
var key_button_2_state: bool = false

# Indicator1 状态：false=熄灭, true=红色高亮
var indicator_1_state: bool = false

# Indicator4 状态：false=熄灭, true=红色高亮
var indicator_4_state: bool = false

# Indicator5 状态：false=熄灭, true=红色高亮（仅在紧急位时可点击，点击后保持红色）
var indicator_5_state: bool = false

func _ready() -> void:
	print("【诊断】IBP盘消防泵、门禁、闸机、紧停模块脚本开始执行")
	
	# 设置为竖屏
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
	
	# 连接返回按钮
	if back_button:
		back_button.pressed.connect(_on_back_button_pressed)
	
	# 连接 KeyButton1 点击事件
	if key_button_1_click:
		key_button_1_click.pressed.connect(_on_key_button_1_pressed)
	
	# 连接 KeyButton2 点击事件
	if key_button_2_click:
		key_button_2_click.pressed.connect(_on_key_button_2_pressed)
	
	# 连接 Indicator4Button 点击事件
	if indicator_4_button:
		indicator_4_button.pressed.connect(_on_indicator_4_button_pressed)
	
	# 连接 ActionButton1 点击事件
	if action_button_1:
		action_button_1.pressed.connect(_on_action_button_1_pressed)
	
	# 连接 Indicator2Button 点击事件
	if indicator_2_button:
		indicator_2_button.pressed.connect(_on_indicator_2_button_pressed)
	
	# 连接 ActionButton2 点击事件
	if action_button_2:
		action_button_2.pressed.connect(_on_action_button_2_pressed)
	
	# 连接 Indicator3Button 点击事件
	if indicator_3_button:
		indicator_3_button.pressed.connect(_on_indicator_3_button_pressed)
	
	# 连接 ActionButton3 点击事件
	if action_button_3:
		action_button_3.pressed.connect(_on_action_button_3_pressed)
	
	# 连接 Indicator5Button 点击事件
	if indicator_5_button:
		indicator_5_button.pressed.connect(_on_indicator_5_button_pressed)
	
	# 初始化 KeyButton1 角度（FAS允许位：0°）
	_update_key_button_1_rotation()
	
	# 初始化 KeyButton2 角度（正常位：90°）
	_update_key_button_2_rotation()

func _on_back_button_pressed() -> void:
	get_tree().change_scene_to_file("res://screne/Main.tscn")

func _on_key_button_1_pressed() -> void:
	# 切换档位
	key_button_1_state = !key_button_1_state
	_update_key_button_1_rotation()
	print("KeyButton1 切换到:", "FAS禁止位" if key_button_1_state else "FAS允许位")

func _update_key_button_1_rotation() -> void:
	if key_button_1:
		# FAS允许位: 0°, FAS禁止位: 90°
		var target_angle: float = deg_to_rad(90.0) if key_button_1_state else deg_to_rad(0.0)
		key_button_1.rotation = target_angle

func _on_key_button_2_pressed() -> void:
	# 切换档位
	key_button_2_state = !key_button_2_state
	_update_key_button_2_rotation()
	print("KeyButton2 切换到:", "紧急位" if key_button_2_state else "正常位")

func _update_key_button_2_rotation() -> void:
	if key_button_2:
		# 正常位: 90°, 紧急位: 0°
		var target_angle: float = deg_to_rad(0.0) if key_button_2_state else deg_to_rad(90.0)
		key_button_2.rotation = target_angle
	
	# 更新 Indicator5 可点击状态：紧急位时可点击，正常位时不可点击
	if indicator_5_button:
		indicator_5_button.disabled = not key_button_2_state

func _on_indicator_4_button_pressed() -> void:
	# 切换 Indicator4 状态
	indicator_4_state = !indicator_4_state
	_update_indicator_4()
	print("Indicator4 状态:", "红色高亮" if indicator_4_state else "熄灭")

func _update_indicator_4() -> void:
	if indicator_4:
		# 红色高亮时取消 modulate 透明，熄灭时保持透明
		if indicator_4_state:
			indicator_4.modulate = Color(1, 1, 1, 1)
			# 创建红色样式
			var style = StyleBoxFlat.new()
			style.bg_color = Color(1, 0, 0, 1)
			style.corner_radius_top_left = 10
			style.corner_radius_top_right = 10
			style.corner_radius_bottom_right = 10
			style.corner_radius_bottom_left = 10
			indicator_4.add_theme_stylebox_override("panel", style)
		else:
			indicator_4.modulate = Color(1, 1, 1, 0)

func _on_action_button_1_pressed() -> void:
	# 切换 Indicator1 状态
	indicator_1_state = !indicator_1_state
	_update_indicator_1()
	print("Indicator1 状态:", "红色高亮" if indicator_1_state else "熄灭")

func _update_indicator_1() -> void:
	if indicator_1:
		# 红色高亮时取消 modulate 透明，熄灭时保持透明
		if indicator_1_state:
			indicator_1.modulate = Color(1, 1, 1, 1)
			var style = StyleBoxFlat.new()
			style.bg_color = Color(1, 0, 0, 1)
			style.corner_radius_top_left = 10
			style.corner_radius_top_right = 10
			style.corner_radius_bottom_right = 10
			style.corner_radius_bottom_left = 10
			indicator_1.add_theme_stylebox_override("panel", style)
		else:
			indicator_1.modulate = Color(1, 1, 1, 0)

func _on_indicator_2_button_pressed() -> void:
	# 点亮 Indicator2（红色高亮）
	if indicator_2:
		indicator_2.modulate = Color(1, 1, 1, 1)
		var style = StyleBoxFlat.new()
		style.bg_color = Color(1, 0, 0, 1)
		style.corner_radius_top_left = 10
		style.corner_radius_top_right = 10
		style.corner_radius_bottom_right = 10
		style.corner_radius_bottom_left = 10
		indicator_2.add_theme_stylebox_override("panel", style)
		print("Indicator2 红色高亮")

func _on_action_button_2_pressed() -> void:
	# 熄灭 Indicator2
	if indicator_2:
		indicator_2.modulate = Color(1, 1, 1, 0)
		print("Indicator2 熄灭")

func _on_indicator_3_button_pressed() -> void:
	# 点亮 Indicator3（红色高亮）
	if indicator_3:
		indicator_3.modulate = Color(1, 1, 1, 1)
		var style = StyleBoxFlat.new()
		style.bg_color = Color(1, 0, 0, 1)
		style.corner_radius_top_left = 10
		style.corner_radius_top_right = 10
		style.corner_radius_bottom_right = 10
		style.corner_radius_bottom_left = 10
		indicator_3.add_theme_stylebox_override("panel", style)
		print("Indicator3 红色高亮")

func _on_action_button_3_pressed() -> void:
	# 熄灭 Indicator3
	if indicator_3:
		indicator_3.modulate = Color(1, 1, 1, 0)
		print("Indicator3 熄灭")

func _on_indicator_5_button_pressed() -> void:
	# Indicator5 点击后变为红色高亮，再次点击不会改变（保持红色）
	if indicator_5 and not indicator_5_state:
		indicator_5_state = true
		indicator_5.modulate = Color(1, 1, 1, 1)
		var style = StyleBoxFlat.new()
		style.bg_color = Color(1, 0, 0, 1)
		style.corner_radius_top_left = 10
		style.corner_radius_top_right = 10
		style.corner_radius_bottom_right = 10
		style.corner_radius_bottom_left = 10
		indicator_5.add_theme_stylebox_override("panel", style)
		print("Indicator5 红色高亮")
