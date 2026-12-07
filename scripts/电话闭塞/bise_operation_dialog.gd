extends Control

# 信号
signal request_bise      # 请求闭塞
signal release_bise      # 解除闭塞
signal train_arrived     # 列车到达
signal train_departed    # 列车出发
signal training_failed   # 训练失败，需要结束
signal closed            # 弹窗关闭

# 节点引用
@onready var overlay: ColorRect = $Overlay
@onready var panel: Panel = $Panel
@onready var title_label: Label = $Panel/Title
@onready var request_bise_button: Button = $Panel/RequestBiseButton
@onready var release_bise_button: Button = $Panel/ReleaseBiseButton
@onready var train_arrived_button: Button = $Panel/TrainArrivedButton
@onready var train_departed_button: Button = $Panel/TrainDepartedButton
@onready var close_button: Button = $Panel/CloseButton

# 当前通话的目标站点："A" 或 "C"
var target_station: String = ""

# 是否可以解除闭塞（与A站通话时，需要满足两个条件：列车从B站开始移动 + B站同意过闭塞）
var can_release_bise: bool = false

# A站列车是否到达B站（用于控制"列车到达"按钮）
var can_report_train_arrived: bool = false

# 存储的状态变量，用于错误提示
var _has_train_departed: bool = false
var _b_station_agreed: bool = false

func _ready() -> void:
	# 初始隐藏
	visible = false
	
	# 连接按钮信号
	request_bise_button.pressed.connect(_on_request_bise_pressed)
	release_bise_button.pressed.connect(_on_release_bise_pressed)
	train_arrived_button.pressed.connect(_on_train_arrived_pressed)
	train_departed_button.pressed.connect(_on_train_departed_pressed)
	close_button.pressed.connect(_on_close_pressed)
	
	# 禁用遮罩的鼠标输入，防止点击关闭
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

# 显示弹窗
# target: 目标站点 "A" 或 "C"
# a_train_at_b: A站列车是否在B站（用于控制"列车到达"按钮）
# has_train_departed: 列车是否从B站开始移动
# b_station_agreed: B站是否同意过闭塞（与A站通话时，解除闭塞的前提条件）
func show_dialog(title: String = "", target: String = "", a_train_at_b: bool = false, has_train_departed: bool = false, b_station_agreed: bool = false) -> void:
	if title:
		title_label.text = title
	target_station = target
	# 存储状态变量，用于错误提示
	_has_train_departed = has_train_departed
	_b_station_agreed = b_station_agreed
	# 可以解除闭塞的条件：列车从B站开始移动 且 B站同意过闭塞
	# 关键：只有当A站列车从B站出发后，才能解除闭塞
	can_release_bise = has_train_departed and b_station_agreed
	# 可以报告列车到达的条件：A站列车到达B站 或 列车已经从B站出发（曾经到达过B站）
	can_report_train_arrived = a_train_at_b or has_train_departed
	
	# 如果与A站通话，根据状态启用/禁用按钮
	if target == "A":
		# 按钮不禁用，但点击后会检查条件
		train_arrived_button.disabled = false
		release_bise_button.disabled = false
		if not a_train_at_b:
			print("A站列车未到达B站，点击'列车到达'将跳转main场景")
		if not has_train_departed:
			print("A站列车未从B站出发，点击'解除闭塞'将跳转main场景")
		if not b_station_agreed:
			print("B站未同意闭塞，点击'解除闭塞'将跳转main场景")
	else:
		# 与C站通话时，启用所有按钮
		request_bise_button.disabled = false
		release_bise_button.disabled = false
		train_arrived_button.disabled = false
		train_departed_button.disabled = false
	
	visible = true
	print("显示闭塞操作弹窗，目标站点：" + target + "，A站列车在B站：" + str(a_train_at_b) + "，列车已出发：" + str(has_train_departed) + "，B站同意闭塞：" + str(b_station_agreed))

# 隐藏弹窗
func hide_dialog() -> void:
	visible = false
	print("隐藏闭塞操作弹窗")

# 请求闭塞按钮点击
func _on_request_bise_pressed() -> void:
	print("用户点击：请求闭塞")
	# 如果与A站通话，B站不能向A站请求闭塞（方向错误）
	if target_station == "A":
		print("与A站通话中，B站不能向A站请求闭塞，方向错误，扣5分")
		Global.deduct_score(5, "B站不应向A站请求闭塞，方向错误，扣5分")
		hide_dialog()
		closed.emit()
		return
	hide_dialog()
	request_bise.emit()
	closed.emit()

# 解除闭塞按钮点击
func _on_release_bise_pressed() -> void:
	print("用户点击：解除闭塞")
	# 如果与C站通话，B站不能向C站解除闭塞（方向错误）
	if target_station == "C":
		print("与C站通话中，B站不能向C站解除闭塞，方向错误，扣5分")
		Global.deduct_score(5, "B站不应向C站解除闭塞，方向错误，扣5分")
		hide_dialog()
		closed.emit()
		return
	# 如果与A站通话且不满足解除闭塞条件，训练失败
	if target_station == "A" and not can_release_bise:
		print("与A站通话中，不满足解除闭塞条件（A站列车未到达B站、B站无车或B站未同意闭塞），训练失败")
		# 记录扣分原因 - 区分不同情况
		if not _b_station_agreed:
			Global.add_deduction_reason("A站与B站之间不存在已办理的闭塞（B站未同意闭塞）")
		else:
			Global.add_deduction_reason("不满足闭塞解除条件，不能解除闭塞，一票否决（A站列车未到达B站并从B站出发）")
		hide_dialog()
		training_failed.emit()
		return
	hide_dialog()
	release_bise.emit()
	closed.emit()

# 列车到达按钮点击
func _on_train_arrived_pressed() -> void:
	print("用户点击：列车到达")
	# 如果与C站通话，B站不能向C站报列车到达时间（方向错误）
	if target_station == "C":
		print("与C站通话中，B站不能向C站报列车到达时间，方向错误，扣5分")
		Global.deduct_score(5, "B站不应向C站报列车到达时间，方向错误，扣5分")
		hide_dialog()
		closed.emit()
		return
	# 如果与A站通话且A站列车未到达B站，扣5分
	if target_station == "A" and not can_report_train_arrived:
		print("与A站通话中，A站列车未到达B站，点击无效，扣5分")
		Global.deduct_score(5, "A站列车未到达B站，错误点击'列车到达'按钮，扣5分")
		hide_dialog()
		closed.emit()
		return
	hide_dialog()
	train_arrived.emit()
	closed.emit()

# 列车出发按钮点击
func _on_train_departed_pressed() -> void:
	print("用户点击：列车出发")
	# 如果与A站通话，B站不能向A站报列车出发时间（方向错误）
	if target_station == "A":
		print("与A站通话中，B站不能向A站报列车出发时间，方向错误，扣5分")
		Global.deduct_score(5, "B站不应向A站报列车出发时间，方向错误，扣5分")
		hide_dialog()
		closed.emit()
		return
	hide_dialog()
	train_departed.emit()
	closed.emit()

# 关闭按钮点击
func _on_close_pressed() -> void:
	print("用户点击：关闭弹窗")
	hide_dialog()
	closed.emit()
