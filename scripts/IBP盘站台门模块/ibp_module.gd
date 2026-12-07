class_name IBPModule
extends Control

@onready var ibp_image: TextureRect = $IBP_Image
@onready var back_button: Button = $BackButton
@onready var ibp_key1: TextureRect = $IBP_Image/IBPKey1
@onready var ibp_key1_click: Button = $IBP_Image/IBPKey1/IBPKey_Click
@onready var ibp_key2: TextureRect = $IBP_Image/IBPKey2
@onready var ibp_key2_click: Button = $IBP_Image/IBPKey2/IBPKey_Click
@onready var open_door_button1: Button = $IBP_Image/OpenDoorButton1
@onready var open_door_button2: Button = $IBP_Image/OpenDoorButton2
@onready var open_door_button3: Button = $IBP_Image/OpenDoorButton3
@onready var open_door_button4: Button = $IBP_Image/OpenDoorButton4
@onready var open_light: Button = $IBP_Image/OpenLight

# 指示灯
@onready var indicator_light_1: Panel = $IBP_Image/IndicatorLight1
@onready var indicator_light_2: Panel = $IBP_Image/IndicatorLight2
@onready var indicator_light_3: Panel = $IBP_Image/IndicatorLight3
@onready var indicator_light_4: Panel = $IBP_Image/IndicatorLight4
@onready var indicator_light_5: Panel = $IBP_Image/IndicatorLight5
@onready var indicator_light_6: Panel = $IBP_Image/IndicatorLight6
@onready var indicator_light_7: Panel = $IBP_Image/IndicatorLight7
@onready var indicator_light_8: Panel = $IBP_Image/IndicatorLight8

# 档位角度（度）
const ANGLE_FORBIDDEN: float = -45.0   # 禁止位（初始）
const ANGLE_ALLOWED: float = -135.0    # 允许位（逆时针转90°）

# 当前档位状态
var ibp_key1_state: bool = false  # false=禁止位(-45°), true=允许位(-135°)
var ibp_key2_state: bool = false  # false=禁止位(-45°), true=允许位(-135°)

# 开门按钮点击状态
var door1_pressed: bool = false
var door2_pressed: bool = false
var door3_pressed: bool = false
var door4_pressed: bool = false

# 是否正在按住OpenLight
var is_open_light_pressed: bool = false

# 指示灯样式
var style_green: StyleBoxFlat
var style_red: StyleBoxFlat
var style_off: StyleBoxFlat

func _ready() -> void:
	print("【诊断】ibp_module.gd 脚本开始执行")
	
	# 设置为竖屏
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
	
	# 初始化样式
	style_green = StyleBoxFlat.new()
	style_green.bg_color = Color(0, 1, 0, 1)
	style_green.corner_radius_top_left = 30
	style_green.corner_radius_top_right = 30
	style_green.corner_radius_bottom_right = 30
	style_green.corner_radius_bottom_left = 30
	
	style_red = StyleBoxFlat.new()
	style_red.bg_color = Color(1, 0, 0, 1)
	style_red.corner_radius_top_left = 30
	style_red.corner_radius_top_right = 30
	style_red.corner_radius_bottom_right = 30
	style_red.corner_radius_bottom_left = 30
	
	style_off = StyleBoxFlat.new()
	style_off.bg_color = Color(0, 0, 0, 0.3)
	style_off.corner_radius_top_left = 30
	style_off.corner_radius_top_right = 30
	style_off.corner_radius_bottom_right = 30
	style_off.corner_radius_bottom_left = 30
	
	# 连接IBPKey1点击事件
	if ibp_key1_click:
		ibp_key1_click.pressed.connect(_on_ibp_key1_pressed)
	
	# 连接IBPKey2点击事件
	if ibp_key2_click:
		ibp_key2_click.pressed.connect(_on_ibp_key2_pressed)
	
	# 连接开门按钮事件
	if open_door_button1:
		open_door_button1.pressed.connect(_on_open_door1_pressed)
	if open_door_button2:
		open_door_button2.pressed.connect(_on_open_door2_pressed)
	if open_door_button3:
		open_door_button3.pressed.connect(_on_open_door3_pressed)
	if open_door_button4:
		open_door_button4.pressed.connect(_on_open_door4_pressed)
	
	# 连接OpenLight按钮事件（按住和松开）
	if open_light:
		open_light.button_down.connect(_on_open_light_pressed)
		open_light.button_up.connect(_on_open_light_released)
	
	if back_button:
		back_button.pressed.connect(_on_back_button_pressed)
	
	# 初始化钥匙角度为禁止位(-45°)
	if ibp_key1:
		ibp_key1.rotation_degrees = ANGLE_FORBIDDEN
	if ibp_key2:
		ibp_key2.rotation_degrees = ANGLE_FORBIDDEN
	
	# 初始化指示灯状态
	_update_all_indicators()
	
	# 初始化开门按钮状态
	_update_door_buttons_state()
	
	print("IBP盘站台门模块场景加载完成")

func _on_ibp_key1_pressed() -> void:
	# 切换档位
	ibp_key1_state = !ibp_key1_state
	
	# 如果转到禁止位，重置按钮点击状态
	if not ibp_key1_state:
		door1_pressed = false
		door2_pressed = false
	
	# 创建旋转动画
	var tween = create_tween()
	var target_angle = ANGLE_ALLOWED if ibp_key1_state else ANGLE_FORBIDDEN
	tween.tween_property(ibp_key1, "rotation_degrees", target_angle, 0.3)
	
	if ibp_key1_state:
		print("IBPKey1 切换到允许位(-135°)")
	else:
		print("IBPKey1 切换到禁止位(-45°)")
	
	_update_all_indicators()
	_update_door_buttons_state()

func _on_ibp_key2_pressed() -> void:
	# 切换档位
	ibp_key2_state = !ibp_key2_state
	
	# 如果转到禁止位，重置按钮点击状态
	if not ibp_key2_state:
		door3_pressed = false
		door4_pressed = false
	
	# 创建旋转动画
	var tween = create_tween()
	var target_angle = ANGLE_ALLOWED if ibp_key2_state else ANGLE_FORBIDDEN
	tween.tween_property(ibp_key2, "rotation_degrees", target_angle, 0.3)
	
	if ibp_key2_state:
		print("IBPKey2 切换到允许位(-135°)")
	else:
		print("IBPKey2 切换到禁止位(-45°)")
	
	_update_all_indicators()
	_update_door_buttons_state()

func _on_open_door1_pressed() -> void:
	if ibp_key1_state:
		door1_pressed = true
		print("执行开门操作1")
		_update_all_indicators()

func _on_open_door2_pressed() -> void:
	if ibp_key1_state:
		door2_pressed = true
		print("执行开门操作2")
		_update_all_indicators()

func _on_open_door3_pressed() -> void:
	if ibp_key2_state:
		door3_pressed = true
		print("执行开门操作3")
		_update_all_indicators()

func _on_open_door4_pressed() -> void:
	if ibp_key2_state:
		door4_pressed = true
		print("执行开门操作4")
		_update_all_indicators()

func _on_open_light_pressed() -> void:
	is_open_light_pressed = true
	print("OpenLight 按住: 所有按钮和指示灯高亮")
	
	# OpenLight本身高亮（取消透明）
	if open_light:
		open_light.modulate = Color(1, 1, 1, 1)
	
	# IndicatorLight1-2、4-8 红色高亮，IndicatorLight3和7根据状态显示
	if indicator_light_1:
		indicator_light_1.add_theme_stylebox_override("panel", style_red)
	if indicator_light_2:
		indicator_light_2.add_theme_stylebox_override("panel", style_red)
	if indicator_light_3:
		indicator_light_3.add_theme_stylebox_override("panel", style_green)
	if indicator_light_4:
		indicator_light_4.add_theme_stylebox_override("panel", style_red)
	if indicator_light_5:
		indicator_light_5.add_theme_stylebox_override("panel", style_red)
	if indicator_light_6:
		indicator_light_6.add_theme_stylebox_override("panel", style_red)
	if indicator_light_7:
		indicator_light_7.add_theme_stylebox_override("panel", style_green)
	if indicator_light_8:
		indicator_light_8.add_theme_stylebox_override("panel", style_red)

func _on_open_light_released() -> void:
	is_open_light_pressed = false
	print("OpenLight 松开: 恢复原始状态")
	
	# OpenLight本身恢复透明
	if open_light:
		open_light.modulate = Color(1, 1, 1, 0)
	
	# 恢复指示灯状态
	_update_all_indicators()

func _on_back_button_pressed() -> void:
	get_tree().change_scene_to_file("res://screne/Main.tscn")

func _update_all_indicators() -> void:
	# 如果正在按住OpenLight，不更新指示灯（保持高亮状态）
	if is_open_light_pressed:
		return
	
	# ========== IBPKey1 控制区域 ==========
	# IndicatorLight1: OpenDoorButton1点击后红色高亮（仅在IBPKey1允许位时）
	if indicator_light_1:
		if ibp_key1_state and door1_pressed:
			indicator_light_1.add_theme_stylebox_override("panel", style_red)
		else:
			indicator_light_1.add_theme_stylebox_override("panel", style_off)
	
	# IndicatorLight2: OpenDoorButton2点击后红色高亮（仅在IBPKey1允许位时）
	if indicator_light_2:
		if ibp_key1_state and door2_pressed:
			indicator_light_2.add_theme_stylebox_override("panel", style_red)
		else:
			indicator_light_2.add_theme_stylebox_override("panel", style_off)
	
	# IndicatorLight3: IBPKey1允许位且任一按钮被点击后不亮，否则绿色高亮
	if indicator_light_3:
		if ibp_key1_state and (door1_pressed or door2_pressed):
			indicator_light_3.add_theme_stylebox_override("panel", style_off)
		else:
			indicator_light_3.add_theme_stylebox_override("panel", style_green)
	
	# IndicatorLight4: IBPKey1允许位时红色高亮
	if indicator_light_4:
		if ibp_key1_state:
			indicator_light_4.add_theme_stylebox_override("panel", style_red)
		else:
			indicator_light_4.add_theme_stylebox_override("panel", style_off)
	
	# ========== IBPKey2 控制区域 ==========
	# IndicatorLight5: OpenDoorButton3点击后红色高亮（仅在IBPKey2允许位时）
	if indicator_light_5:
		if ibp_key2_state and door3_pressed:
			indicator_light_5.add_theme_stylebox_override("panel", style_red)
		else:
			indicator_light_5.add_theme_stylebox_override("panel", style_off)
	
	# IndicatorLight6: OpenDoorButton4点击后红色高亮（仅在IBPKey2允许位时）
	if indicator_light_6:
		if ibp_key2_state and door4_pressed:
			indicator_light_6.add_theme_stylebox_override("panel", style_red)
		else:
			indicator_light_6.add_theme_stylebox_override("panel", style_off)
	
	# IndicatorLight7: IBPKey2允许位且任一按钮被点击后不亮，否则绿色高亮
	if indicator_light_7:
		if ibp_key2_state and (door3_pressed or door4_pressed):
			indicator_light_7.add_theme_stylebox_override("panel", style_off)
		else:
			indicator_light_7.add_theme_stylebox_override("panel", style_green)
	
	# IndicatorLight8: IBPKey2允许位时红色高亮
	if indicator_light_8:
		if ibp_key2_state:
			indicator_light_8.add_theme_stylebox_override("panel", style_red)
		else:
			indicator_light_8.add_theme_stylebox_override("panel", style_off)

func _update_door_buttons_state() -> void:
	# IBPKey1控制OpenDoorButton1-2
	if open_door_button1:
		open_door_button1.disabled = not ibp_key1_state
	if open_door_button2:
		open_door_button2.disabled = not ibp_key1_state
	
	# IBPKey2控制OpenDoorButton3-4
	if open_door_button3:
		open_door_button3.disabled = not ibp_key2_state
	if open_door_button4:
		open_door_button4.disabled = not ibp_key2_state
