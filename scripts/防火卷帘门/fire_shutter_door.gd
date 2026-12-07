class_name FireShutterDoor
extends Control

@onready var back_button: Button = $BackButton
@onready var description_label: Label = $DescriptionLabel
@onready var key_icon: TextureRect = $ControlPanelImage/KeyIcon
@onready var button_reset: Button = $ControlPanelImage/KeyIcon/ButtonReset
@onready var button_up: Button = $ControlPanelImage/ButtonUp
@onready var button_down: Button = $ControlPanelImage/ButtonDown
@onready var button_stop: Button = $ControlPanelImage/ButtonStop
@onready var door_curtain: TextureRect = $DoorFrameImage/CurtainClipper/DoorCurtainImage

# 钥匙档位状态
var key_state: bool = false  # false=关闭位(0°), true=开启位(90°)

# 门帘移动状态
var curtain_state: int = 0  # 0=停止, 1=上升(收起), 2=下降(放下)
var move_speed: float = 3.0  # 移动速度（像素/帧）
var initial_curtain_offset: float = 0.0  # 门帘初始位置（下降时不能超过此位置）
var max_curtain_offset: float = 700.0  # 门帘完全收起时的偏移（向上移动700像素，完全收起）
var current_curtain_offset: float = 0.0  # 当前门帘向上偏移量

func _ready() -> void:
	print("【诊断】防火卷帘门模块脚本开始执行")
	
	# 设置为竖屏
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
	
	# 连接返回按钮
	if back_button:
		back_button.pressed.connect(_on_back_button_pressed)
	
	# 连接钥匙按钮点击事件
	if button_reset:
		button_reset.pressed.connect(_on_key_button_pressed)
	
	# 连接控制按钮点击事件
	if button_up:
		button_up.pressed.connect(_on_button_up_pressed)
	if button_down:
		button_down.pressed.connect(_on_button_down_pressed)
	if button_stop:
		button_stop.pressed.connect(_on_button_stop_pressed)
	
	# 初始化钥匙角度
	_update_key_rotation()
	
	# 记录门帘初始位置（从场景中的 offset_top 读取）
	if door_curtain:
		initial_curtain_offset = 0.0 - door_curtain.offset_top
		current_curtain_offset = initial_curtain_offset
		print("门帘初始位置已记录:", initial_curtain_offset)

func _process(_delta: float) -> void:
	# 只在游戏运行时（非编辑器模式）执行卷帘逻辑
	if not Engine.is_editor_hint():
		_update_curtain_position()

func _on_back_button_pressed() -> void:
	get_tree().change_scene_to_file("res://screne/Main.tscn")

func _on_key_button_pressed() -> void:
	# 切换钥匙档位状态
	key_state = !key_state
	_update_key_rotation()
	print("钥匙切换到:", "开启位" if key_state else "关闭位")

func _update_key_rotation() -> void:
	if key_icon:
		# 关闭位: 0°, 开启位: 90°
		var target_angle: float = deg_to_rad(90.0) if key_state else 0.0
		key_icon.rotation = target_angle

func _on_button_up_pressed() -> void:
	if not key_state:
		print("钥匙未开启，无法操作")
		return
	curtain_state = 1
	print("上升按钮被点击 - 门帘上升")

func _on_button_down_pressed() -> void:
	if not key_state:
		print("钥匙未开启，无法操作")
		return
	curtain_state = 2
	print("下降按钮被点击 - 门帘下降")

func _on_button_stop_pressed() -> void:
	if not key_state:
		print("钥匙未开启，无法操作")
		return
	curtain_state = 0
	print("停止按钮被点击 - 门帘停止")

func _update_curtain_position() -> void:
	if not door_curtain or curtain_state == 0:
		return
	
	# 获取当前的向上偏移量（从初始位置0开始计算，因为相对CurtainClipper）
	var current_offset: float = 0.0 - door_curtain.offset_top
	
	if curtain_state == 1:  # 上升（收起）- 门帘整体向上移动
		current_offset += move_speed
		if current_offset >= max_curtain_offset:
			current_offset = max_curtain_offset
			curtain_state = 0  # 到达顶部自动停止
			print("门帘已完全收起")
	elif curtain_state == 2:  # 下降（放下）- 门帘整体向下移动
		current_offset -= move_speed
		if current_offset <= initial_curtain_offset:
			current_offset = initial_curtain_offset
			curtain_state = 0  # 到达初始位置自动停止
			print("门帘已回到初始位置")
	
	# 通过修改门帘的 offset_top 来实现向上卷动效果
	# offset 越大，offset_top 越小（越向上），门帘向上移动越多
	door_curtain.offset_top = 0.0 - current_offset
	current_curtain_offset = current_offset
