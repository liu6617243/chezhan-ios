extends Control

# 进入训练任务按钮（入口接口）
@onready var start_button: Button = $EntryCard/StartButton


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# 强制设为竖屏 (Portrait)
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
	# 丢弃未归档的训练录像（中途退出不留帧）
	Global.discard_unfinalized_video()

	# 整体淡入入场动画
	modulate.a = 0.0
	var fade_tween := create_tween()
	fade_tween.tween_property(self, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	# 入口按钮呼吸动画（轻微缩放，提示可点击）
	_start_button_pulse()


# 入口按钮呼吸动画
func _start_button_pulse() -> void:
	var tween := create_tween()
	tween.set_loops()
	tween.tween_property(start_button, "scale", Vector2(1.03, 1.03), 0.9) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(start_button, "scale", Vector2(1.0, 1.0), 0.9) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


# 进入训练任务按钮点击后执行的功能（跳转到“选择训练任务”场景）
func _on_start_click():
	get_tree().change_scene_to_file("res://screne/Main.tscn")


# 训练记录查询按钮点击后执行的功能
func _on_records_click():
	get_tree().change_scene_to_file("res://screne/records_page.tscn")
