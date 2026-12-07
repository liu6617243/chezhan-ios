extends Control

# 信号
signal confirmed  # 确认按钮点击

# 节点引用
@onready var overlay: ColorRect = $Overlay
@onready var panel: Panel = $Panel
@onready var title_label: Label = $Panel/Title
@onready var score_label: Label = $Panel/ScoreLabel
@onready var confirm_button: Button = $Panel/ConfirmButton

func _ready() -> void:
	# 初始隐藏
	visible = false
	
	# 连接按钮信号
	confirm_button.pressed.connect(_on_confirm_pressed)
	
	# 禁用遮罩的鼠标输入，防止点击关闭
	if overlay:
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

# 显示成绩弹窗
# score: 得分
func show_dialog(score: int) -> void:
	title_label.text = "成绩"
	score_label.text = "得分：" + str(score) + "分"
	visible = true
	print("显示成绩弹窗，得分：" + str(score))

# 隐藏弹窗
func hide_dialog() -> void:
	visible = false
	print("隐藏成绩弹窗")

# 确认按钮点击
func _on_confirm_pressed() -> void:
	print("用户点击：确认")
	hide_dialog()
	confirmed.emit()
