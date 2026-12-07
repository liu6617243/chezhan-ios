extends Control

# 信号
signal confirmed  # 确认按钮点击
signal show_deduction_reasons  # 显示扣分原因按钮点击

# 节点引用
@onready var overlay: ColorRect = $Overlay
@onready var panel: Panel = $Panel
@onready var title_label: Label = $Panel/Title
@onready var score_label: Label = $Panel/ScoreLabel
@onready var deduction_button: Button = $Panel/DeductionButton
@onready var confirm_button: Button = $Panel/ConfirmButton

func _ready() -> void:
	# 初始隐藏
	visible = false
	
	# 连接按钮信号
	if deduction_button:
		deduction_button.pressed.connect(_on_deduction_pressed)
		print("成绩弹窗：扣分按钮信号已连接")
	else:
		print("成绩弹窗：扣分按钮未找到")
	
	if confirm_button:
		confirm_button.pressed.connect(_on_confirm_pressed)
		print("成绩弹窗：确认按钮信号已连接")
	else:
		print("成绩弹窗：确认按钮未找到")
	
	# 禁用遮罩的鼠标输入，防止点击关闭
	if overlay:
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

# 显示成绩弹窗
# score: 得分
# has_reasons: 是否有扣分原因
func show_dialog(score: int, has_reasons: bool = false) -> void:
	print("score_dialog.show_dialog: 被调用，score=" + str(score) + ", has_reasons=" + str(has_reasons))
	title_label.text = "成绩"
	score_label.text = "得分：" + str(score) + "分"
	
	# 根据是否有扣分原因显示/隐藏扣分按钮
	if deduction_button:
		deduction_button.visible = has_reasons
		print("score_dialog.show_dialog: 扣分按钮已" + ("显示" if has_reasons else "隐藏"))
	else:
		print("score_dialog.show_dialog: 错误 - deduction_button 未找到")
	
	visible = true
	print("显示成绩弹窗，得分：" + str(score) + "，有扣分原因：" + str(has_reasons))

# 隐藏弹窗
func hide_dialog() -> void:
	visible = false
	print("隐藏成绩弹窗")

# 扣分原因按钮点击
func _on_deduction_pressed() -> void:
	print("用户点击：扣分点按钮")
	print("成绩弹窗：发射show_deduction_reasons信号")
	show_deduction_reasons.emit()
	print("成绩弹窗：信号已发射")

# 确认按钮点击
func _on_confirm_pressed() -> void:
	print("用户点击：确认")
	hide_dialog()
	confirmed.emit()
