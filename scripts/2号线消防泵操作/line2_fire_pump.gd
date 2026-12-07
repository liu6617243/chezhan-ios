class_name Line2FirePump
extends Control

@onready var back_button: Button = $BackButton

# 消防泵控制器元素
@onready var key_button: TextureRect = $ControllerImage/KeyButton
@onready var key_button_click: Button = $ControllerImage/KeyButton/Button

# ISCS图片中的手动模式图标
@onready var shoudong_model: TextureRect = $ISCSImage/shoudong_model

# ISCS图片中的消防泵图标
@onready var fire_pump1: TextureRect = $ISCSImage/fire_pump1
@onready var fire_pump2: TextureRect = $ISCSImage/fire_pump2

# IBP盘控制按钮和指示灯
@onready var start_button: Button = $ControlPanelImage/StartButton
@onready var stop_button: Button = $ControlPanelImage/StopButton
@onready var ibp_indicator1: Panel = $ControlPanelImage/Indicator1
@onready var ibp_indicator2: Panel = $ControlPanelImage/Indicator2

# 手动报警按钮
@onready var manual_report_button: Button = $ManualReportImage/ManualReportButton

# 指示灯
@onready var indicator_power: Panel = $ControllerImage/IndicatorPower
@onready var indicator_auto: Panel = $ControllerImage/IndicatorAuto
@onready var indicator_linkage: Panel = $ControllerImage/IndicatorLinkage
@onready var indicator_equipment_fault: Panel = $ControllerImage/IndicatorEquipmentFault
@onready var indicator_power_fault: Panel = $ControllerImage/IndicatorPowerFault
@onready var indicator_water_shortage: Panel = $ControllerImage/IndicatorWaterShortage
@onready var indicator_frequency_fault: Panel = $ControllerImage/IndicatorFrequencyFault

# 泵1指示灯
@onready var pump1_start_indicator: Panel = $ControllerImage/Pump1StartIndicator
@onready var pump1_run_indicator: Panel = $ControllerImage/Pump1RunIndicator
@onready var pump1_inspection_indicator: Panel = $ControllerImage/Pump1InspectionIndicator
@onready var pump1_fault_indicator: Panel = $ControllerImage/Pump1FaultIndicator

# 泵2指示灯
@onready var pump2_start_indicator: Panel = $ControllerImage/Pump2StartIndicator
@onready var pump2_run_indicator: Panel = $ControllerImage/Pump2RunIndicator
@onready var pump2_inspection_indicator: Panel = $ControllerImage/Pump2InspectionIndicator
@onready var pump2_fault_indicator: Panel = $ControllerImage/Pump2FaultIndicator

# 控制按钮
@onready var pump1_start_button: Button = $ControllerImage/Pump1StartButton
@onready var pump1_stop_button: Button = $ControllerImage/Pump1StopButton
@onready var pump2_start_button: Button = $ControllerImage/Pump2StartButton
@onready var pump2_stop_button: Button = $ControllerImage/Pump2StopButton
@onready var inspection_button: Button = $ControllerImage/InspectionButton
@onready var fault_reset_button: Button = $ControllerImage/FaultResetButton

# 钥匙旋钮状态：0=II主I备(0°), 1=手动(-50°), 2=I主II备(-100°)
var key_state: int = 0
# 切换方向：true=递增(0->1->2), false=递减(2->1->0)
var key_direction: bool = true

# 泵状态
var pump1_running: bool = false
var pump2_running: bool = false
var inspection_mode: bool = false

func _ready() -> void:
	print("【诊断】2号线消防泵操作脚本开始执行")
	
	# 设置为横屏
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE)
	
	# 连接返回按钮
	if back_button:
		back_button.pressed.connect(_on_back_button_pressed)
	
	# 连接钥匙按钮点击事件
	if key_button_click:
		key_button_click.pressed.connect(_on_key_button_pressed)
	
	# 连接控制按钮
	if pump1_start_button:
		pump1_start_button.pressed.connect(_on_pump1_start_pressed)
	if pump1_stop_button:
		pump1_stop_button.pressed.connect(_on_pump1_stop_pressed)
	if pump2_start_button:
		pump2_start_button.pressed.connect(_on_pump2_start_pressed)
	if pump2_stop_button:
		pump2_stop_button.pressed.connect(_on_pump2_stop_pressed)
	if inspection_button:
		inspection_button.pressed.connect(_on_inspection_pressed)
	if fault_reset_button:
		fault_reset_button.pressed.connect(_on_fault_reset_pressed)
	
	# 连接IBP盘按钮
	if start_button:
		start_button.pressed.connect(_on_ibp_start_pressed)
	if stop_button:
		stop_button.pressed.connect(_on_ibp_stop_pressed)
	
	# 连接手动报警按钮（与StartButton逻辑相同）
	if manual_report_button:
		manual_report_button.pressed.connect(_on_ibp_start_pressed)
	
	# 初始化
	_update_key_rotation()
	_update_indicators()

func _on_back_button_pressed() -> void:
	get_tree().change_scene_to_file("res://screne/Main.tscn")

func _on_key_button_pressed() -> void:
	# 循环切换档位: 0->1->2->1->0 (II主I备 -> 手动 -> I主II备 -> 手动 -> II主I备)
	if key_direction:
		# 递增方向
		if key_state == 2:
			key_state = 1
			key_direction = false
		else:
			key_state += 1
	else:
		# 递减方向
		if key_state == 0:
			key_state = 1
			key_direction = true
		else:
			key_state -= 1
	_update_key_rotation()
	var state_names = ["II主I备", "手动", "I主II备"]
	print("钥匙切换到:", state_names[key_state])

func _update_key_rotation() -> void:
	if key_button:
		# II主I备: 0°, 手动: -50°, I主II备: -100°
		var angles = [0.0, -50.0, -100.0]
		var target_angle: float = deg_to_rad(angles[key_state])
		key_button.rotation = target_angle
	
	# 更新shoudong_model显示状态：手动位时显示，其他位时隐藏
	if shoudong_model:
		shoudong_model.modulate = Color(1, 1, 1, 1) if key_state == 1 else Color(1, 1, 1, 0)
	
	# Indicator3和Indicator4已删除，不需要更新

func _on_pump1_start_pressed() -> void:
	if key_state == 1:  # 手动模式
		pump1_running = true
		# 同步设置Pump1StartIndicator、Pump1RunIndicator、Indicator1红色高亮，fire_pump1显示
		_set_indicator(pump1_start_indicator, true, Color(1, 0, 0, 1))
		_set_indicator(pump1_run_indicator, true, Color(1, 0, 0, 1))
		_set_indicator(ibp_indicator1, true, Color(1, 0, 0, 1))
		if fire_pump1:
			fire_pump1.modulate = Color(1, 1, 1, 1)
		print("1号泵启动")

func _on_pump1_stop_pressed() -> void:
	if key_state == 1:  # 手动模式
		pump1_running = false
		# 同步设置Pump1StartIndicator、Pump1RunIndicator、Indicator1不亮，fire_pump1隐藏
		_set_indicator(pump1_start_indicator, false)
		_set_indicator(pump1_run_indicator, false)
		_set_indicator(ibp_indicator1, false)
		if fire_pump1:
			fire_pump1.modulate = Color(1, 1, 1, 0)
		print("1号泵停止")

func _on_pump2_start_pressed() -> void:
	if key_state == 1:  # 手动模式
		pump2_running = true
		# 同步设置Pump2StartIndicator、Pump2RunIndicator、Indicator2红色高亮，fire_pump2显示
		_set_indicator(pump2_start_indicator, true, Color(1, 0, 0, 1))
		_set_indicator(pump2_run_indicator, true, Color(1, 0, 0, 1))
		_set_indicator(ibp_indicator2, true, Color(1, 0, 0, 1))
		if fire_pump2:
			fire_pump2.modulate = Color(1, 1, 1, 1)
		print("2号泵启动")

func _on_pump2_stop_pressed() -> void:
	if key_state == 1:  # 手动模式
		pump2_running = false
		# 同步设置Pump2StartIndicator、Pump2RunIndicator、Indicator2不亮，fire_pump2隐藏
		_set_indicator(pump2_start_indicator, false)
		_set_indicator(pump2_run_indicator, false)
		_set_indicator(ibp_indicator2, false)
		if fire_pump2:
			fire_pump2.modulate = Color(1, 1, 1, 0)
		print("2号泵停止")

func _on_inspection_pressed() -> void:
	inspection_mode = !inspection_mode
	_update_indicators()
	print("巡检模式:", "开启" if inspection_mode else "关闭")

func _on_fault_reset_pressed() -> void:
	print("故障复位")
	# 复位故障指示灯
	_set_indicator(pump1_fault_indicator, false)
	_set_indicator(pump2_fault_indicator, false)
	_set_indicator(indicator_equipment_fault, false)
	_set_indicator(indicator_power_fault, false)
	_set_indicator(indicator_water_shortage, false)
	_set_indicator(indicator_frequency_fault, false)

func _update_indicators() -> void:
	# 更新电源指示灯（常亮绿色）
	_set_indicator(indicator_power, true, Color(0, 1, 0, 1))
	
	# 更新自动指示灯（常亮绿色）
	_set_indicator(indicator_auto, true, Color(0, 1, 0, 1))
	
	# 更新联动指示灯
	_set_indicator(indicator_linkage, false, Color(1, 0, 0, 1))
	
	# 更新泵1指示灯（巡检和故障灯）
	_set_indicator(pump1_inspection_indicator, inspection_mode && !pump1_running, Color(1, 0, 0, 1))
	
	# 更新泵2指示灯
	_set_indicator(pump2_start_indicator, pump2_running, Color(1, 0, 0, 1))
	_set_indicator(pump2_run_indicator, pump2_running, Color(1, 0, 0, 1))
	_set_indicator(pump2_inspection_indicator, inspection_mode && !pump2_running, Color(1, 0, 0, 1))

func _set_indicator(indicator: Panel, active: bool, color: Color = Color(1, 0, 0, 1)) -> void:
	if indicator:
		if active:
			indicator.modulate = Color(1, 1, 1, 1)
			var style = StyleBoxFlat.new()
			style.bg_color = color
			style.corner_radius_top_left = 50
			style.corner_radius_top_right = 50
			style.corner_radius_bottom_right = 50
			style.corner_radius_bottom_left = 50
			indicator.add_theme_stylebox_override("panel", style)
		else:
			indicator.modulate = Color(1, 1, 1, 0)
			indicator.remove_theme_stylebox_override("panel")

func _on_ibp_start_pressed() -> void:
	# II主I备位时，点击StartButton
	if key_state == 0:
		# 同步设置Pump2StartIndicator、Pump2RunIndicator、Indicator2红色高亮，fire_pump2显示
		_set_indicator(pump2_start_indicator, true, Color(1, 0, 0, 1))
		_set_indicator(pump2_run_indicator, true, Color(1, 0, 0, 1))
		_set_indicator(ibp_indicator2, true, Color(1, 0, 0, 1))
		if fire_pump2:
			fire_pump2.modulate = Color(1, 1, 1, 1)
		print("IBP盘启动")
	# I主II备位时，点击StartButton
	elif key_state == 2:
		# 同步设置Pump1StartIndicator、Pump1RunIndicator、Indicator1红色高亮，fire_pump1显示
		_set_indicator(pump1_start_indicator, true, Color(1, 0, 0, 1))
		_set_indicator(pump1_run_indicator, true, Color(1, 0, 0, 1))
		_set_indicator(ibp_indicator1, true, Color(1, 0, 0, 1))
		if fire_pump1:
			fire_pump1.modulate = Color(1, 1, 1, 1)
		print("IBP盘启动-1号泵")

func _on_ibp_stop_pressed() -> void:
	# II主I备位时，点击StopButton
	if key_state == 0:
		# 同步设置Pump2StartIndicator、Pump2RunIndicator、Indicator2不亮，fire_pump2隐藏
		_set_indicator(pump2_start_indicator, false)
		_set_indicator(pump2_run_indicator, false)
		_set_indicator(ibp_indicator2, false)
		if fire_pump2:
			fire_pump2.modulate = Color(1, 1, 1, 0)
		print("IBP盘停止")
	# I主II备位时，点击StopButton
	elif key_state == 2:
		# 同步设置Pump1StartIndicator、Pump1RunIndicator、Indicator1不亮，fire_pump1隐藏
		_set_indicator(pump1_start_indicator, false)
		_set_indicator(pump1_run_indicator, false)
		_set_indicator(ibp_indicator1, false)
		if fire_pump1:
			fire_pump1.modulate = Color(1, 1, 1, 0)
		print("IBP盘停止-1号泵")
