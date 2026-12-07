class_name PSLModule
extends Control

@onready var psl_image: TextureRect = $PSL_Image
@onready var back_button: Button = $BackButton
@onready var lcb_button_1: TextureRect = $PSL_Image/LCBButton1
@onready var lcb_button_1_click: Button = $PSL_Image/LCBButton1/LCBButton1_Click
@onready var lcb_button_2: TextureRect = $PSL_Image/LCBButton2
@onready var lcb_button_2_click: Button = $PSL_Image/LCBButton2/LCBButton2_Click

# 指示灯
@onready var indicator_light_1: Panel = $PSL_Image/IndicatorLight1
@onready var indicator_light_2: Panel = $PSL_Image/IndicatorLight2
@onready var indicator_light_3: Panel = $PSL_Image/IndicatorLight3
@onready var indicator_light_4: Panel = $PSL_Image/IndicatorLight4
@onready var indicator_light_5: Panel = $PSL_Image/IndicatorLight5
@onready var indicator_light_6: Button = $PSL_Image/IndicatorLight6
@onready var indicator_light_7: Button = $PSL_Image/IndicatorLight7
@onready var indicator_light_8: Button = $PSL_Image/IndicatorLight8

# 档位角度（弧度）
const ANGLE_FORBIDDEN: float = 2.268928  # 130° 禁止位
const ANGLE_ALLOWED: float = 3.141593   # 180° 允许位/互锁解除位

# 当前档位状态
var lcb_button_1_state: bool = false  # false=禁止位(130°), true=允许位(180°)
var lcb_button_2_state: bool = false  # false=禁止位(130°), true=互锁解除位(180°)

# 指示灯原始状态（可见性）
# [Light1, Light2, Light3, Light4, Light5, Light6, Light7, Light8]
# Light1, Light5: 始终可见
# Light2: LCBButton1允许位时可见
# Light3: LCBButton2互锁解除位时可见
# Light4: 默认隐藏
# Light6, Light7: LCBButton1允许位时可点击（按住高亮，松开隐藏）
# Light8: 测试按钮（按住点亮所有灯）
var indicator_states: Array[bool] = [true, false, false, false, true, false, false, false]
var is_button_8_pressed: bool = false

func _ready() -> void:
	print("【诊断】psl_module.gd 脚本开始执行")
	
	# 设置为竖屏
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
	
	# 连接按钮点击事件
	if lcb_button_1:
		lcb_button_1.rotation = ANGLE_FORBIDDEN
	if lcb_button_1_click:
		lcb_button_1_click.pressed.connect(_on_lcb_button_1_pressed)
		
	if lcb_button_2:
		lcb_button_2.rotation = ANGLE_FORBIDDEN
	if lcb_button_2_click:
		lcb_button_2_click.pressed.connect(_on_lcb_button_2_pressed)
	
	# 连接IndicatorLight8按钮事件
	if indicator_light_8:
		indicator_light_8.button_down.connect(_on_indicator_light_8_pressed)
		indicator_light_8.button_up.connect(_on_indicator_light_8_released)
	
	# 连接IndicatorLight6按钮事件（按住高亮，松开不亮）
	if indicator_light_6:
		indicator_light_6.button_down.connect(_on_indicator_light_6_pressed)
		indicator_light_6.button_up.connect(_on_indicator_light_6_released)
		indicator_light_6.disabled = true  # 初始禁用，LCBButton1允许位时启用
		indicator_light_6.modulate = Color(1, 1, 1, 0)  # 初始完全透明不可见
	
	# 连接IndicatorLight7按钮事件（按住高亮，松开不亮）
	if indicator_light_7:
		indicator_light_7.button_down.connect(_on_indicator_light_7_pressed)
		indicator_light_7.button_up.connect(_on_indicator_light_7_released)
		indicator_light_7.disabled = true  # 初始禁用，LCBButton1允许位时启用
		indicator_light_7.modulate = Color(1, 1, 1, 0)  # 初始完全透明不可见
	
	# IndicatorLight8 始终不亮（透明但可点击）
	if indicator_light_8:
		indicator_light_8.modulate = Color(1, 1, 1, 0)
		indicator_light_8.visible = true
	
	print("站台门PSL模块场景加载完成")

func _on_lcb_button_1_pressed() -> void:
	# 切换档位
	lcb_button_1_state = !lcb_button_1_state
	
	# 创建旋转动画
	var tween = create_tween()
	var target_angle = ANGLE_ALLOWED if lcb_button_1_state else ANGLE_FORBIDDEN
	tween.tween_property(lcb_button_1, "rotation", target_angle, 0.3)
	
	# 更新指示灯2状态（允许位时高亮）
	indicator_states[1] = lcb_button_1_state
	if not is_button_8_pressed:
		_update_indicator_visibility(1, indicator_states[1])
	
	# 启用/禁用IndicatorLight6和IndicatorLight7的按钮（允许位时可点击，但灯不亮）
	if indicator_light_6:
		indicator_light_6.disabled = not lcb_button_1_state
	if indicator_light_7:
		indicator_light_7.disabled = not lcb_button_1_state
	
	if lcb_button_1_state:
		print("LCBButton1 切换到允许位(180°)，IndicatorLight2高亮，IndicatorLight6和7可点击")
	else:
		print("LCBButton1 切换到禁止位(130°)，IndicatorLight2熄灭，IndicatorLight6和7不可点击")

func _on_lcb_button_2_pressed() -> void:
	# 切换档位
	lcb_button_2_state = !lcb_button_2_state
	
	# 创建旋转动画
	var tween = create_tween()
	var target_angle = ANGLE_ALLOWED if lcb_button_2_state else ANGLE_FORBIDDEN
	tween.tween_property(lcb_button_2, "rotation", target_angle, 0.3)
	
	# 更新指示灯3状态（互锁解除位时高亮）
	indicator_states[2] = lcb_button_2_state
	if not is_button_8_pressed:
		_update_indicator_visibility(2, indicator_states[2])
	
	if lcb_button_2_state:
		print("LCBButton2 切换到互锁解除位(180°)，IndicatorLight3高亮")
	else:
		print("LCBButton2 切换到禁止位(130°)，IndicatorLight3熄灭")

func _on_back_button_pressed() -> void:
	get_tree().change_scene_to_file("res://screne/Main.tscn")

func _on_indicator_light_6_pressed() -> void:
	# 按下时高亮显示
	if indicator_light_6:
		indicator_light_6.modulate = Color(1, 1, 1, 1)
	print("IndicatorLight6 按住：高亮")

func _on_indicator_light_6_released() -> void:
	# 松开时恢复不可见
	if indicator_light_6:
		indicator_light_6.modulate = Color(1, 1, 1, 0)
	# 松开时：IndicatorLight4高亮，IndicatorLight1和5不亮
	indicator_states[0] = false
	indicator_states[3] = true
	indicator_states[4] = false
	if not is_button_8_pressed:
		_update_indicator_visibility(0, false)
		_update_indicator_visibility(3, true)
		_update_indicator_visibility(4, false)
	print("IndicatorLight6 松开：不可见，IndicatorLight4高亮，IndicatorLight1和5不亮")

func _on_indicator_light_7_pressed() -> void:
	# 按下时高亮显示
	if indicator_light_7:
		indicator_light_7.modulate = Color(1, 1, 1, 1)
	print("IndicatorLight7 按住：高亮")

func _on_indicator_light_7_released() -> void:
	# 松开时恢复不可见
	if indicator_light_7:
		indicator_light_7.modulate = Color(1, 1, 1, 0)
	# 松开时：IndicatorLight1和5高亮，IndicatorLight4不亮
	indicator_states[0] = true
	indicator_states[3] = false
	indicator_states[4] = true
	if not is_button_8_pressed:
		_update_indicator_visibility(0, true)
		_update_indicator_visibility(3, false)
		_update_indicator_visibility(4, true)
	print("IndicatorLight7 松开：不可见，IndicatorLight1和5高亮，IndicatorLight4不亮")

func _on_indicator_light_8_pressed() -> void:
	is_button_8_pressed = true
	# 点亮所有指示灯（IndicatorLight8始终不亮）
	_update_indicator_visibility(0, true)
	_update_indicator_visibility(1, true)
	_update_indicator_visibility(2, true)
	_update_indicator_visibility(3, true)
	_update_indicator_visibility(4, true)
	# IndicatorLight6和7显示高亮（临时启用并使用modulate）
	if indicator_light_6:
		indicator_light_6.disabled = false
		indicator_light_6.modulate = Color(1, 1, 1, 1)
	if indicator_light_7:
		indicator_light_7.disabled = false
		indicator_light_7.modulate = Color(1, 1, 1, 1)
	# IndicatorLight8始终不亮（保持透明）
	if indicator_light_8:
		indicator_light_8.modulate = Color(1, 1, 1, 0)
	print("IndicatorLight8 按下：所有指示灯高亮（IndicatorLight8除外）")

func _on_indicator_light_8_released() -> void:
	is_button_8_pressed = false
	# 恢复原始状态
	_update_indicator_visibility(0, indicator_states[0])
	_update_indicator_visibility(1, indicator_states[1])
	_update_indicator_visibility(2, indicator_states[2])
	_update_indicator_visibility(3, indicator_states[3])
	_update_indicator_visibility(4, indicator_states[4])
	# IndicatorLight6和7恢复不可见（并恢复禁用状态）
	if indicator_light_6:
		indicator_light_6.modulate = Color(1, 1, 1, 0)
		indicator_light_6.disabled = not lcb_button_1_state
	if indicator_light_7:
		indicator_light_7.modulate = Color(1, 1, 1, 0)
		indicator_light_7.disabled = not lcb_button_1_state
	# IndicatorLight8始终不亮（保持透明）
	if indicator_light_8:
		indicator_light_8.modulate = Color(1, 1, 1, 0)
	print("IndicatorLight8 松开：恢复指示灯状态")

func _update_indicator_visibility(index: int, is_on: bool) -> void:
	var indicator: Control = null
	match index:
		0: indicator = indicator_light_1
		1: indicator = indicator_light_2
		2: indicator = indicator_light_3
		3: indicator = indicator_light_4
		4: indicator = indicator_light_5
		5: indicator = indicator_light_6
		6: indicator = indicator_light_7
		7: indicator = indicator_light_8
	
	if indicator:
		indicator.visible = is_on
