extends Control

# 站点位置配置（根据你的路线图调整这些坐标）
# 注意：这些位置是相对于TextureRect的坐标
@export var station_a_pos: Vector2 = Vector2(250, 297)  # A站位置（与场景中的初始位置一致）
@export var station_b_pos: Vector2 = Vector2(810, 297)  # B站位置（请根据实际路线图调整）
@export var station_c_pos: Vector2 = Vector2(1330, 297)  # C站位置

# 移动速度
@export var move_speed: float = 25.0

# 当前状态
enum TrainState { AT_A, MOVING_TO_B, AT_B, MOVING_TO_C, AT_C }
var current_state: TrainState = TrainState.AT_A

# B站train状态（用于B站到C站的移动）
var is_train_b_moving_to_c: bool = false

# 节点引用
@onready var train_container: Node2D = $TextureRect/TrainAContainer
@onready var train: Sprite2D = $TextureRect/TrainAContainer/Train
@onready var train_b_container: Node2D = $TextureRect/TrainBContainer
@onready var train_b: Sprite2D = $TextureRect/TrainBContainer/TrainB
@onready var back_button: Button = $BackButton
@onready var phone: TextureButton = $Phone
@onready var dialog: Control = $Dialog
@onready var phone_call_dialog: Control = $PhoneCallDialog
@onready var bise_operation_dialog: Control = $BiseOperationDialog
@onready var m800_button: TextureButton = $M800Button
@onready var m800_dialog: Control = $M800Dialog
@onready var a_station_report_dialog: Control = $AStationReportDialog
@onready var station_arrival_dialog: Control = $StationArrivalDialog
@onready var c_station_bise_dialog: Control = $CStationBiseDialog
@onready var train_arrival_report_dialog: Control = $TrainArrivalReportDialog
@onready var train_departed_dialog: Control = $TrainDepartedDialog
@onready var c_station_report_dialog: Control = $CStationReportDialog
@onready var c_station_departure_dialog: Control = $CStationDepartureDialog
@onready var c_station_release_dialog: Control = $CStationReleaseDialog
@onready var a_station_report_to_a_dialog: Control = $AStationReportToADialog
@onready var a_station_release_dialog: Control = $AStationReleaseDialog
@onready var score_dialog: Control = $ScoreDialog
@onready var deduction_reasons_dialog: Control = $DeductionReasonsDialog

# 音频播放器
@onready var phone_audio: AudioStreamPlayer = AudioStreamPlayer.new()
@onready var tts_audio: AudioStreamPlayer = AudioStreamPlayer.new()
@onready var jinzhan_audio: AudioStreamPlayer = AudioStreamPlayer.new()
@onready var bfache_audio: AudioStreamPlayer = AudioStreamPlayer.new()

# Phone动态效果变量
var is_phone_animating: bool = false
var phone_animation_time: float = 0.0
var phone_base_scale: Vector2 = Vector2(1.0, 1.0)

# phone.mp3是否已播放过
var has_phone_played: bool = false

# 电话拨打弹窗是否正在显示
var is_phone_call_dialog_showing: bool = false

# 闭塞操作弹窗（与A站/C站通话弹窗）是否正在显示
var is_bise_dialog_showing: bool = false

# 电话相关弹窗打开计数器（处理嵌套弹窗：只有所有弹窗都关闭后才恢复phone铃声）
var phone_dialog_open_count: int = 0

# A站是否有train
var has_train_at_a: bool = false

# 是否需要在弹窗关闭后播放phone.mp3
var should_play_phone_after_dialog: bool = false

# 是否已经同意过闭塞
var has_agreed_bise: bool = false

# 是否停止phone.mp3播放（当B站有train且点击不同意闭塞时）
var should_stop_phone_audio: bool = false

# B站是否有train
var has_train_at_b: bool = false

# 初始时B站是否有独立的102列车（用于最终检查是否向C站报发车时间点）
var had_b_station_train_at_start: bool = false

# B站列车是否已经到达C站
var has_train_b_arrived_at_c: bool = false

# 是否处于A站报发点状态（同意闭塞后train移动中）
var is_a_station_reporting: bool = false

# 是否点击了不同意闭塞（B站有train时）
var has_disagreed_bise_with_b_train: bool = false

# C站是否已经同意闭塞
var has_c_station_agreed_bise: bool = false

# 是否处于C站报到点状态（train到达C站后）
var is_c_station_reporting: bool = false

# 是否处于向A站报到点状态（A站train到达B站后）
var is_a_station_report_to_a: bool = false

# C站报到点的列车类型（"101"或"102"）
var c_station_train_number: String = ""

# 是否需要显示C站解除闭塞弹窗（点击phone后显示）
var should_show_c_station_release: bool = false
# C站解除闭塞弹窗的参数
var c_station_release_details: Dictionary = {}

# C站是否已向B站报101列车到达
var has_c_station_reported_arrival_for_101: bool = false

# C站是否已向B站解除101列车闭塞
var has_c_station_released_bise_for_101: bool = false

# C站是否已向B站报102列车到达
var has_c_station_reported_arrival_for_102: bool = false

# C站是否已向B站解除102列车闭塞
var has_c_station_released_bise_for_102: bool = false

# 列车是否已从B站开始移动（用于控制与A站通话时的"解除闭塞"按钮）
var has_train_departed_from_b: bool = false

# A站是否已通知列车出发（用于控制800M弹窗的"通知站台接车"按钮）
var has_a_station_notified_departure: bool = false

# B站是否已向A站报101列车到点
var has_reported_arrival_to_a: bool = false

# B站是否已解除与A站的闭塞
var has_released_bise_with_a: bool = false

# B站是否已通知站台对101列车接车
var has_notified_receive_train: bool = false

# B站是否已向C站报101列车发车时间点
var has_reported_departure_to_c_for_101: bool = false

# B站是否已向C站报102列车发车时间点
var has_reported_departure_to_c_for_102: bool = false

# Afache.mp3音频播放器
@onready var afache_audio: AudioStreamPlayer = AudioStreamPlayer.new()

# 是否是第一次播放phone.mp3（第一次进入场景时）
var is_first_phone_play: bool = true

# 训练是否已结束（一票否决后停止所有逻辑）
var is_training_ended: bool = false

func _ready() -> void:
	# 强制设为横屏
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE)
	
	# A站和B站train随机出现，确保至少有一个站有train
	_randomize_trains()
	
	# 设置音频播放器
	_setup_audio()
	
	# 连接弹窗信号
	if dialog:
		dialog.agreed.connect(_on_dialog_agreed)
		dialog.disagreed.connect(_on_dialog_disagreed)
	
	# 连接电话拨打弹窗信号
	if phone_call_dialog:
		phone_call_dialog.call_station_a.connect(_on_call_station_a)
		phone_call_dialog.call_station_c.connect(_on_call_station_c)
		phone_call_dialog.closed.connect(_on_phone_call_dialog_closed)
	
	# 连接闭塞操作弹窗信号
	if bise_operation_dialog:
		bise_operation_dialog.request_bise.connect(_on_request_bise)
		bise_operation_dialog.release_bise.connect(_on_release_bise)
		bise_operation_dialog.train_arrived.connect(_on_train_arrived)
		bise_operation_dialog.train_departed.connect(_on_train_departed)
		bise_operation_dialog.training_failed.connect(_on_training_failed)
		bise_operation_dialog.closed.connect(_on_bise_operation_closed)
	
	# 连接800M按钮点击信号
	if m800_button:
		m800_button.pressed.connect(_on_m800_button_pressed)
	
	# 连接800M弹窗信号
	if m800_dialog:
		m800_dialog.notify_receive_train.connect(_on_notify_receive_train)
		m800_dialog.notify_dispatch_train.connect(_on_notify_dispatch_train)
		m800_dialog.training_failed.connect(_on_training_failed)
		m800_dialog.closed.connect(_on_m800_dialog_closed)
	
	# 连接A站报发点弹窗信号
	if a_station_report_dialog:
		a_station_report_dialog.closed.connect(_on_a_station_report_closed)
	
	# 连接站台报到点弹窗信号
	if station_arrival_dialog:
		station_arrival_dialog.closed.connect(_on_station_arrival_closed)
	
	# 连接C站闭塞弹窗信号
	if c_station_bise_dialog:
		c_station_bise_dialog.closed.connect(_on_c_station_bise_closed)
		c_station_bise_dialog.agreed.connect(_on_c_station_agreed_bise)
	
	# 连接列车到达报告弹窗信号
	if train_arrival_report_dialog:
		train_arrival_report_dialog.closed.connect(_on_train_arrival_report_closed)
	
	# 连接列车已启动弹窗信号
	if train_departed_dialog:
		train_departed_dialog.closed.connect(_on_train_departed_dialog_closed)
	
	# 连接C站报到点弹窗信号
	if c_station_report_dialog:
		c_station_report_dialog.closed.connect(_on_c_station_report_closed)
	
	# 连接B站向C站报列车出发弹窗信号
	if c_station_departure_dialog:
		c_station_departure_dialog.closed.connect(_on_c_station_departure_closed)
	
	# 连接C站解除闭塞弹窗信号
	if c_station_release_dialog:
		c_station_release_dialog.closed.connect(_on_c_station_release_closed)
	
	# 连接向A站报到点弹窗信号
	if a_station_report_to_a_dialog:
		a_station_report_to_a_dialog.closed.connect(_on_a_station_report_to_a_closed)
	
	# 连接向A站解除闭塞弹窗信号
	if a_station_release_dialog:
		a_station_release_dialog.closed.connect(_on_a_station_release_closed)
	
	# 连接成绩弹窗信号
	if score_dialog:
		score_dialog.confirmed.connect(_on_score_confirmed)
		score_dialog.show_deduction_reasons.connect(_on_show_deduction_reasons)
		print("roadMap: 成绩弹窗信号已连接")
	else:
		print("roadMap: 成绩弹窗未找到")
	
	# 连接扣分原因弹窗信号
	if deduction_reasons_dialog:
		deduction_reasons_dialog.closed.connect(_on_deduction_reasons_closed)
		print("roadMap: 扣分原因弹窗信号已连接")
	else:
		print("roadMap: 扣分原因弹窗未找到")
	
	# 初始化评分系统
	Global.init_scoring("电话闭塞", 100)
	# 开始训练录像（帧捕获）
	Global.start_video_capture()
	
	# 2秒后播放phone.mp3
	get_tree().create_timer(2.0).timeout.connect(func():
		if is_training_ended:
			return
		if is_inside_tree() and not Global.is_training_scored():
			_play_phone_sound()
	)

# 随机设置A站和B站train，确保至少有一个站有train
func _randomize_trains() -> void:
	if not train or not train_b:
		return
	
	# 随机决定哪个站有train
	# 0 = 只有A站，1 = 只有B站，2 = 两个站都有
	var random_choice = randi() % 3
	
	match random_choice:
		0:
			# 只有A站有train
			train_container.visible = true
			has_train_at_a = true
			has_train_at_b = false
			train_container.position = station_a_pos
			train_b_container.visible = false
			print("只有A站出现Train")
		1:
			# 只有B站有train
			train_container.visible = false
			has_train_at_a = false
			has_train_at_b = true
			had_b_station_train_at_start = true
			train_b_container.visible = true
			train_b_container.position = station_b_pos
			print("只有B站出现Train")
		2:
			# 两个站都有train
			train_container.visible = true
			has_train_at_a = true
			has_train_at_b = true
			had_b_station_train_at_start = true
			train_container.position = station_a_pos
			train_b_container.visible = true
			train_b_container.position = station_b_pos
			print("A站和B站都出现Train")

# 随机设置A站train是否可见（已废弃，使用_randomize_trains替代）
func _randomize_train_a_visibility() -> void:
	pass

# 随机设置B站train是否可见（已废弃，使用_randomize_trains替代）
func _randomize_train_b_visibility() -> void:
	pass

func _process(delta: float) -> void:
	# 检查节点是否在场景树中
	if not is_inside_tree():
		return
	
	# 训练已结束，停止所有更新
	if is_training_ended:
		return
	
	match current_state:
		TrainState.MOVING_TO_B:
			_move_train_to(station_b_pos, delta, TrainState.AT_B)
		TrainState.MOVING_TO_C:
			_move_train_to(station_c_pos, delta, TrainState.AT_C)
	
	# 处理B站train向C站移动
	if is_train_b_moving_to_c:
		_move_train_b_to_c(delta)
	
	# 更新phone动态效果
	_update_phone_animation(delta)

# 移动train到目标位置
func _move_train_to(target_pos: Vector2, delta: float, arrival_state: TrainState) -> void:
	if not train_container:
		return
	
	# 如果是从B站向C站移动，标记B站无train并播放phone.mp3
	if arrival_state == TrainState.AT_C and current_state == TrainState.MOVING_TO_C:
		if has_train_at_b:
			# 标记B站没有train了（A站的train正在离开B站）
			has_train_at_b = false
			print("A站train开始从B站移动，标记B站无train")
			# B站无train，A站有train时，播放phone.mp3
			if has_train_at_a:
				print("A站train开始从B站移动，B站已没有train，A站有train，播放phone.mp3")
				_play_phone_sound()
		
	var direction = (target_pos - train_container.position).normalized()
	var distance = train_container.position.distance_to(target_pos)
	var move_distance = move_speed * delta
	
	# 使用阈值判断是否到达目标，避免浮点数精度问题
	if move_distance >= distance or distance < 1.0:
		# 到达目标
		train_container.position = target_pos
		current_state = arrival_state
		
		# 如果到达B站，播放jinzhan.mp3并弹出站台报到点弹窗
		if arrival_state == TrainState.AT_B:
			print("A站train已到达B站，播放jinzhan.mp3并弹出弹窗")
			# 播放jinzhan.mp3
			if jinzhan_audio and jinzhan_audio.stream:
				jinzhan_audio.play()
				print("播放jinzhan.mp3")
			# 显示站台报到点弹窗
			if station_arrival_dialog:
				Global.log_event("列车进站，站台报到点")
				station_arrival_dialog.show_dialog()
			# 标记可以向A站报列车到达
			is_a_station_report_to_a = true
		
		# 如果到达C站，2秒后播放phone.mp3，然后5秒后让train消失
		if arrival_state == TrainState.AT_C:
			print("A站train已到达C站，2秒后将播放phone.mp3")
			is_c_station_reporting = true
			c_station_train_number = "101"  # A站train是101次
			get_tree().create_timer(2.0).timeout.connect(func():
				if is_training_ended:
					return
				if is_inside_tree() and not Global.is_training_scored():
					print("2秒到，开始播放phone.mp3")
					_play_phone_sound()
			)
			# 5秒后让train消失
			print("5秒后C站train将消失")
			get_tree().create_timer(5.0).timeout.connect(func():
				if is_training_ended:
					return
				if is_inside_tree() and not Global.is_training_scored() and train_container.visible:
					# 检查A站101列车相关操作是否已完成，未完成则扣分
					_check_a_station_train_operations()
					train_container.visible = false
					print("C站train已消失")
					# 检查是否所有列车都已消失
					_check_all_trains_gone()
			)
	else:
		# 继续移动
		train_container.position += direction * move_distance

# 移动B站train到C站（使用与A站train相同的移动方式）
func _move_train_b_to_c(delta: float) -> void:
	if not train_b_container:
		return
	
	# 移动逻辑由按钮点击时处理，这里只处理移动动画
	# phone.mp3 的播放也在按钮点击时处理
	
	var direction = (station_c_pos - train_b_container.position).normalized()
	var distance = train_b_container.position.distance_to(station_c_pos)
	var move_distance = move_speed * delta
	
	if move_distance >= distance:
		# 到达C站
		train_b_container.position = station_c_pos
		is_train_b_moving_to_c = false
		# 标记B站列车已到达C站
		has_train_b_arrived_at_c = true
		print("B站train已到达C站")
		# 标记C站报到点状态
		is_c_station_reporting = true
		c_station_train_number = "102"  # B站train是102次
		# 2秒后播放phone.mp3（用户点击phone后显示C站报到点弹窗）
		print("2秒后将播放phone.mp3")
		get_tree().create_timer(2.0).timeout.connect(func():
			if is_training_ended:
				return
			if is_inside_tree() and not Global.is_training_scored():
				print("2秒到，开始播放phone.mp3")
				_play_phone_sound(true)  # 传入true跳过A站检查
				_start_phone_animation()
		)
		# 5秒后让train消失
		print("5秒后C站train将消失")
		get_tree().create_timer(5.0).timeout.connect(func():
			if is_training_ended:
				return
			if is_inside_tree() and not Global.is_training_scored() and train_b_container.visible:
				# 检查是否已向C站报发车时间点，未报则扣分
				_check_b_station_train_operations()
				train_b_container.visible = false
				print("C站train已消失")
				# 检查是否所有列车都已消失
				_check_all_trains_gone()
		)
	else:
		# 继续移动
		train_b_container.position += direction * move_distance

# 公开方法：让train移动到B站
func move_to_b() -> void:
	if current_state == TrainState.AT_A:
		current_state = TrainState.MOVING_TO_B

# 公开方法：让train移动到C站
func move_to_c() -> void:
	if current_state == TrainState.AT_B:
		current_state = TrainState.MOVING_TO_C
		# 标记列车已从B站开始移动
		has_train_departed_from_b = true
		print("列车从B站开始移动，标记has_train_departed_from_b = true")

# 公开方法：直接设置train位置（用于初始化或跳跃）
func set_train_position(pos: Vector2) -> void:
	if train_container:
		train_container.position = pos

# 获取当前train位置
func get_train_position() -> Vector2:
	if train_container:
		return train_container.position
	return Vector2.ZERO

# 检查A站101列车相关操作是否已完成，未完成则扣分
func _check_a_station_train_operations() -> void:
	print("检查A站101列车相关操作")
	# 只有A站有101列车时才检查
	if has_train_at_a:
		if not has_notified_receive_train:
			print("B站未通知站台对101列车接车，扣5分")
			Global.deduct_score(5, "B站未通知站台对101列车接车")
		if not has_reported_arrival_to_a:
			print("B站未向A站报101列车到点，扣5分")
			Global.deduct_score(5, "B站未向A站报101列车到点")
		if not has_released_bise_with_a:
			print("B站未解除A站101列车闭塞，扣5分")
			Global.deduct_score(5, "B站未解除A站101列车闭塞")
		if not has_reported_departure_to_c_for_101:
			print("B站未向C站报101列车发车时间点，扣5分")
			Global.deduct_score(5, "B站未向C站报101列车发车时间点")

# 检查B站102列车相关操作是否已完成，未完成则扣分
func _check_b_station_train_operations() -> void:
	print("检查B站102列车相关操作")
	# 只有初始时B站有102列车时才检查
	if had_b_station_train_at_start:
		if not has_reported_departure_to_c_for_102:
			print("B站未向C站报102列车发车时间点，扣5分")
			Global.deduct_score(5, "B站未向C站报102列车发车时间点")

# 检查是否所有列车都已消失，如果是则显示评分系统
func _check_all_trains_gone() -> void:
	var train_a_gone = not train_container.visible
	var train_b_gone = not train_b_container.visible
	print("检查列车状态：A站列车已消失=" + str(train_a_gone) + ", B站列车已消失=" + str(train_b_gone))
	if train_a_gone and train_b_gone:
		print("所有列车已消失，10秒后显示评分系统")
		get_tree().create_timer(10.0).timeout.connect(func():
			if is_training_ended:
				return
			if is_inside_tree() and not Global.is_training_scored():
				print("10秒到，显示评分系统")
				_finish_training_with_score()
		)

# 结束训练并显示成绩
func _finish_training_with_score() -> void:
	# 标记训练结束
	Global.finish_training()
	# 显示成绩弹窗
	if score_dialog:
		var score = Global.get_score()
		var has_reasons = Global.has_deduction_reasons()
		print("_finish_training_with_score: 得分=" + str(score) + ", 有扣分原因=" + str(has_reasons))
		var reasons = Global.get_deduction_reasons()
		print("_finish_training_with_score: 扣分原因数量=" + str(reasons.size()))
		for i in range(reasons.size()):
			print("_finish_training_with_score: 原因[" + str(i) + "]=" + reasons[i])
		Global.save_training_record(Global.current_task, score, reasons)
		score_dialog.show_dialog(score, has_reasons)

# 成绩弹窗确认按钮点击
func _on_score_confirmed() -> void:
	print("成绩弹窗确认，跳转到main场景")
	# 重置评分系统
	Global.reset_scoring()
	# 跳转到main场景
	get_tree().change_scene_to_file("res://screne/Main.tscn")

# 显示扣分原因
func _on_show_deduction_reasons() -> void:
	print("roadMap: 接收到show_deduction_reasons信号")
	if deduction_reasons_dialog:
		var reasons = Global.get_deduction_reasons()
		print("roadMap: 从Global获取扣分原因，数量：" + str(reasons.size()))
		for i in range(reasons.size()):
			print("roadMap: 扣分原因[" + str(i) + "] = " + reasons[i])
		deduction_reasons_dialog.show_dialog(reasons)
	else:
		print("roadMap: 扣分原因弹窗未找到")

# 扣分原因弹窗关闭
func _on_deduction_reasons_closed() -> void:
	print("扣分原因弹窗关闭")

# 停止所有训练相关活动（一票否决后调用）
func _stop_all_training_activity() -> void:
	if is_training_ended:
		return
	is_training_ended = true
	print("训练结束，停止所有列车运行、音效和动画")
	
	# 停止所有音频
	_stop_phone_sound()
	_stop_qingqiubise_sound()
	if afache_audio and afache_audio.playing:
		afache_audio.stop()
		print("停止Afache.mp3")
	if jinzhan_audio and jinzhan_audio.playing:
		jinzhan_audio.stop()
		print("停止jinzhan.mp3")
	if bfache_audio and bfache_audio.playing:
		bfache_audio.stop()
		print("停止Bfache.mp3")
	
	# 停止phone动画
	_stop_phone_animation()
	
	# 停止A站列车移动（保持当前位置）
	if current_state == TrainState.MOVING_TO_B:
		current_state = TrainState.AT_A
	elif current_state == TrainState.MOVING_TO_C:
		current_state = TrainState.AT_B
	
	# 停止B站列车移动
	is_train_b_moving_to_c = false

# 训练失败处理
func _on_training_failed() -> void:
	print("训练失败，得分：0")
	_stop_all_training_activity()
	Global.set_final_score(0)
	_finish_training_with_score()

# 按钮点击处理函数
# 返回按钮点击处理函数
func _on_back_button_pressed() -> void:
	# 返回main场景（不评分）
	Global.reset_scoring()
	get_tree().change_scene_to_file("res://screne/Main.tscn")

# Phone按钮点击处理
func _on_phone_pressed() -> void:
	if is_training_ended:
		return
	print("Phone按钮被点击")
	# 播放点击效果
	_play_phone_click_effect()
	# 处理phone点击逻辑
	_on_phone_clicked()

# Phone点击效果
func _play_phone_click_effect() -> void:
	if phone:
		# 创建缩放动画
		var tween = create_tween()
		# 先缩小到0.9
		tween.tween_property(phone, "scale", Vector2(0.9, 0.9), 0.1)
		# 再恢复原始大小
		tween.tween_property(phone, "scale", Vector2(1.0, 1.0), 0.1)

# Phone点击后的处理逻辑
func _on_phone_clicked() -> void:
	print("打开phone界面...")
	
	# 判断当前是否有来电（phone正在播放铃声或动画）
	var is_phone_ringing = phone_audio.playing or is_phone_animating
	
	if is_phone_ringing:
		print("phone正在响起，优先处理来电")
		_stop_phone_sound()
		_stop_phone_animation()
		
		# 如果需要显示C站解除闭塞弹窗（C站报到点弹窗关闭后点击phone）
		if should_show_c_station_release:
			print("需要显示C站解除闭塞弹窗")
			should_show_c_station_release = false
			if c_station_release_dialog:
				Global.log_event("C站办理闭塞解除")
				c_station_release_dialog.show_dialog_with_details(
					c_station_release_details["train"],
					c_station_release_details["record"],
					c_station_release_details["time"]
				)
			return
		
		# 如果处于C站报到点状态，显示C站报到点弹窗
		var is_at_c_station = has_train_b_arrived_at_c or (current_state == TrainState.AT_C)
		if is_c_station_reporting and is_at_c_station:
			print("处于C站报到点状态，显示C站报到点弹窗")
			if c_station_report_dialog:
				if c_station_train_number == "101":
					Global.log_event("C站报到点（101次）")
					c_station_report_dialog.show_dialog_with_time("101", "20点29分")
				else:
					Global.log_event("C站报到点（102次）")
					c_station_report_dialog.show_dialog_with_time("102", "20点26分")
			return
		
		# 如果处于A站报发点状态（同意闭塞后train移动中），显示A站报发点弹窗并播放Afache.mp3
		if is_a_station_reporting:
			print("处于A站报发点状态，显示A站报发点弹窗并播放Afache.mp3")
			if afache_audio and afache_audio.stream:
				afache_audio.play()
				print("播放Afache.mp3")
			if a_station_report_dialog:
				Global.log_event("A站报发点")
				a_station_report_dialog.show_dialog()
			return
		
		# 如果A站有101列车且还未同意闭塞，接听初始闭塞请求来电
		if has_train_at_a and not has_agreed_bise:
			print("接听初始闭塞请求来电")
			_play_qingqiubise_sound()
			if dialog:
				Global.log_event("接听A站闭塞请求来电")
				dialog.show_dialog("A站请求闭塞", "A站上行101次列车请求闭塞")
			return
		
		# 没有匹配的来电事件，兜底显示拨打选择弹窗
		print("无匹配来电事件，显示电话拨打选择弹窗")
		_show_phone_call_dialog()
		return
	
	# phone未响起，主动拨打电话，显示电话拨打选择弹窗
	print("phone未响起，主动显示电话拨打选择弹窗")
	_show_phone_call_dialog()

# 显示电话拨打选择弹窗
func _show_phone_call_dialog() -> void:
	_stop_phone_sound()
	_stop_phone_animation()
	should_play_phone_after_dialog = true
	if phone_call_dialog:
		is_phone_call_dialog_showing = true
		Global.log_event("接听电话")
		phone_call_dialog.show_dialog()

# 设置音频播放器
func _setup_audio() -> void:
	add_child(phone_audio)
	add_child(tts_audio)
	add_child(afache_audio)
	add_child(jinzhan_audio)
	add_child(bfache_audio)
	
	# 设置phone音频
	var phone_stream = load("res://audio/电话闭塞/phone.mp3")
	if phone_stream:
		phone_audio.stream = phone_stream
		phone_audio.volume_db = linear_to_db(0.08)
		phone_audio.finished.connect(_on_phone_audio_finished)
		print("phone.mp3 加载成功")
	else:
		print("phone.mp3 加载失败")
	
	# 设置请求闭塞音频
	var tts_stream = load("res://audio/电话闭塞/qingqiubise.mp3")
	if tts_stream:
		tts_audio.stream = tts_stream
		tts_audio.volume_db = linear_to_db(0.3)
		print("qingqiubise.mp3 加载成功")
	
	# 设置Afache音频
	var afache_stream = load("res://audio/电话闭塞/Afache.mp3")
	if afache_stream:
		afache_audio.stream = afache_stream
		afache_audio.volume_db = linear_to_db(0.3)
		print("Afache.mp3 加载成功")
	else:
		print("Afache.mp3 加载失败")
	
	# 设置进站音频
	var jinzhan_stream = load("res://audio/电话闭塞/jinzhan.mp3")
	if jinzhan_stream:
		jinzhan_audio.stream = jinzhan_stream
		jinzhan_audio.volume_db = linear_to_db(0.3)
		print("jinzhan.mp3 加载成功")
	else:
		print("jinzhan.mp3 加载失败")
	
	# 设置Bfache音频
	var bfache_stream = load("res://audio/电话闭塞/Bfache.mp3")
	if bfache_stream:
		bfache_audio.stream = bfache_stream
		bfache_audio.volume_db = linear_to_db(0.3)
		print("Bfache.mp3 加载成功")
	else:
		print("Bfache.mp3 加载失败")

# 音频播放结束回调（用于循环播放）
func _on_phone_audio_finished() -> void:
	# 如果训练已结束或标记了停止phone音频，不再循环播放
	if is_training_ended:
		return
	if should_stop_phone_audio:
		print("phone.mp3已标记停止，不再循环播放")
		return
	# 如果电话弹窗正在显示，不循环播放，标记为弹窗关闭后播放
	if is_phone_call_dialog_showing or is_bise_dialog_showing:
		print("电话弹窗正在显示，phone.mp3循环播放暂停")
		should_play_phone_after_dialog = true
		return
	if phone_audio and phone_audio.stream:
		phone_audio.play()

# 播放phone音效
func _play_phone_sound(skip_a_check: bool = false) -> void:
	# 如果训练已结束或标记了停止phone音频，不再播放
	if is_training_ended:
		return
	if should_stop_phone_audio:
		print("phone.mp3已标记停止，跳过播放")
		return
	
	# 第一次进入场景时，只判断A站是否有train
	# 后续播放时，判断A站有train且B站没有train
	# 如果skip_a_check为true，跳过A站检查（用于C站报到点）
	if not skip_a_check and not has_train_at_a:
		print("A站没有train，跳过播放phone.mp3")
		return
	
	if not is_first_phone_play and has_train_at_b:
		print("B站有train，跳过播放phone.mp3")
		return
	
	# 如果电话拨打弹窗或闭塞操作弹窗正在显示，标记为需要延迟播放
	if is_phone_call_dialog_showing or is_bise_dialog_showing:
		print("电话弹窗正在显示，标记为弹窗关闭后播放phone.mp3")
		should_play_phone_after_dialog = true
		return
	
	if phone_audio and phone_audio.stream:
		phone_audio.play()
		has_phone_played = true
		# 标记第一次播放已完成
		if is_first_phone_play:
			is_first_phone_play = false
			print("第一次phone.mp3播放完成，后续将判断B站是否有train")
		print("播放phone.mp3")
		_start_phone_animation()
	else:
		print("音频未准备好")

# 停止phone音效
func _stop_phone_sound() -> void:
	if phone_audio and phone_audio.playing:
		phone_audio.stop()
		print("停止phone.mp3")

# 停止请求闭塞音效
func _stop_qingqiubise_sound() -> void:
	if tts_audio and tts_audio.playing:
		tts_audio.stop()
		print("停止qingqiubise.mp3")

# 播放请求闭塞音效
func _play_qingqiubise_sound() -> void:
	if tts_audio and tts_audio.stream:
		tts_audio.play()
		print("播放qingqiubise.mp3")
	else:
		print("请求闭塞音频未准备好")

# 弹窗同意信号处理
func _on_dialog_agreed() -> void:
	print("用户选择：同意闭塞")
	# 停止qingqiubise.mp3播放
	_stop_qingqiubise_sound()
	
	# 如果B站有train，结束训练并显示0分
	if has_train_at_b:
		print("B站有train时点击同意闭塞，结束训练，得分：0")
		# 记录扣分原因
		Global.add_deduction_reason("B站有列车时同意闭塞")
		_stop_all_training_activity()
		Global.set_final_score(0)
		_finish_training_with_score()
		return
	
	# 标记已同意闭塞
	has_agreed_bise = true
	print("已标记同意闭塞，后续不再播放qingqiubise.mp3")
	
	# 3秒后A站train开始移动，并再次播放phone.mp3
	print("3秒后A站train开始移动，并再次播放phone.mp3")
	get_tree().create_timer(3.0).timeout.connect(func():
		if is_training_ended:
			return
		if is_inside_tree() and not Global.is_training_scored():
			# A站train开始移动
			if current_state == TrainState.AT_A and train_container.visible:
				print("3秒到，A站train开始移动到B站")
				move_to_b()
			
			# 再次播放phone.mp3
			print("再次播放phone.mp3")
			is_a_station_reporting = true  # 标记进入A站报发点状态
			_play_phone_sound()
	)

# 弹窗不同意信号处理
func _on_dialog_disagreed() -> void:
	print("用户选择：不同意闭塞")
	# 停止qingqiubise.mp3播放
	_stop_qingqiubise_sound()
	# 如果B站有train，停止phone.mp3播放，并标记状态
	if has_train_at_b:
		print("B站有train，停止phone.mp3播放，标记不同意闭塞状态")
		should_stop_phone_audio = true
		_stop_phone_sound()
		_stop_phone_animation()
		# 标记已点击不同意闭塞（B站有train时）
		has_disagreed_bise_with_b_train = true
	else:
		print("B站没有train，phone.mp3将继续播放")
		# 重置停止标志，允许phone.mp3播放
		should_stop_phone_audio = false
		# 如果A站有train且phone.mp3没有在播放，延迟1秒后重新启动播放
		if has_train_at_a and not phone_audio.playing:
			print("1秒后重新启动phone.mp3播放")
			get_tree().create_timer(1.0).timeout.connect(func():
				if is_training_ended:
					return
				if is_inside_tree() and not Global.is_training_scored() and has_train_at_a and not phone_audio.playing:
					_play_phone_sound()
			)
	# 在这里添加不同意后的逻辑

# 拨打A站电话处理
func _on_call_station_a(_station_name: String) -> void:
	if is_training_ended:
		return
	print("拨打A站电话")
	# 检查A站列车是否在B站（只有A站train在B站才算，B站独立train不算）
	var a_train_at_b = false
	if current_state == TrainState.AT_B:
		a_train_at_b = true
		print("A站train已在B站")
	
	# 电话弹窗（闭塞操作弹窗）即将显示，暂停phone铃声和动画
	is_bise_dialog_showing = true
	_pause_phone_effects_for_dialog()
	
	# 显示闭塞操作弹窗，传入目标站点"A"、A站列车是否在B站、列车是否从B站出发、B站是否同意过闭塞
	if bise_operation_dialog:
		Global.log_event("与A站办理闭塞操作")
		bise_operation_dialog.show_dialog("与A站通话 - 选择操作", "A", a_train_at_b, has_train_departed_from_b, has_agreed_bise)

# 拨打C站电话处理
func _on_call_station_c(_station_name: String) -> void:
	if is_training_ended:
		return
	print("拨打C站电话")
	# 检查A站train是否在B站（AT_B状态）
	var a_train_at_b = (current_state == TrainState.AT_B)
	print("A站列车在B站：" + str(a_train_at_b) + "，当前状态：" + str(current_state))
	
	# 电话弹窗（闭塞操作弹窗）即将显示，暂停phone铃声和动画
	is_bise_dialog_showing = true
	_pause_phone_effects_for_dialog()
	
	# 显示闭塞操作弹窗，传入目标站点"C"和A站train是否在B站
	if bise_operation_dialog:
		Global.log_event("与C站办理闭塞操作")
		bise_operation_dialog.show_dialog("与C站通话 - 选择操作", "C", a_train_at_b)

# 闭塞操作弹窗 - 请求闭塞
func _on_request_bise() -> void:
	if is_training_ended:
		return
	print("执行请求闭塞操作")
	# 功能按钮点击后闭塞操作弹窗实际上已关闭，手动重置标志
	is_bise_dialog_showing = false
	print("当前状态：" + str(current_state) + "，目标站点：" + bise_operation_dialog.target_station)
	
	# 检查当前通话的目标站点，如果是A站，不能请求闭塞
	if bise_operation_dialog and bise_operation_dialog.target_station == "A":
		print("当前正在与A站通话，B站不能向A站请求闭塞")
		return
	
	# 检查C站是否已经同意闭塞，如果已同意则不能再次请求
	if has_c_station_agreed_bise:
		print("C站已经同意过闭塞，无法再次请求闭塞")
		return
	
	# 检查B站是否有train（A站train在B站或B站有独立train）
	var has_train_at_b_station = false
	var train_number = "101"  # 默认车次
	
	# 如果A站train已在B站（AT_B状态），B站有train
	if current_state == TrainState.AT_B:
		has_train_at_b_station = true
		train_number = "101"
		print("A站train（101次）在B站，可以向C站请求闭塞")
	# 如果B站有独立的train，B站有train
	elif train_b_container.visible and not is_train_b_moving_to_c:
		has_train_at_b_station = true
		train_number = "102"
		print("B站train（102次）在B站，可以向C站请求闭塞")
	
	# 如果B站没有train，不能请求闭塞
	if not has_train_at_b_station:
		print("B站没有train，无法向C站请求闭塞")
		return
	
	# 显示向C站请求闭塞弹窗前暂停phone效果
	_pause_phone_effects_for_dialog()
	# 显示向C站请求闭塞弹窗
	if c_station_bise_dialog:
		Global.log_event("向C站请求闭塞")
		c_station_bise_dialog.show_dialog(train_number)

# 闭塞操作弹窗 - 解除闭塞
func _on_release_bise() -> void:
	if is_training_ended:
		return
	print("执行解除闭塞操作")
	# 功能按钮点击后闭塞操作弹窗实际上已关闭，手动重置标志
	is_bise_dialog_showing = false
	
	# 检查当前通话的目标站点，如果是C站，不能发送解除闭塞
	if bise_operation_dialog and bise_operation_dialog.target_station == "C":
		print("当前正在与C站通话，B站不能向C站发送解除闭塞")
		return
	
	# 检查当前通话的目标站点，如果是A站，显示向A站解除闭塞弹窗
	if bise_operation_dialog and bise_operation_dialog.target_station == "A":
		print("当前正在与A站通话，显示向A站解除闭塞弹窗")
		# 标记已解除与A站的闭塞
		has_released_bise_with_a = true
		print("标记已解除与A站的闭塞：has_released_bise_with_a = true")
		# 显示弹窗前暂停phone效果
		_pause_phone_effects_for_dialog()
		if a_station_release_dialog:
			Global.log_event("A站办理闭塞解除")
			a_station_release_dialog.show_dialog("101")
		return
	
	# 在这里添加解除闭塞的逻辑

# 闭塞操作弹窗 - 列车到达
func _on_train_arrived() -> void:
	if is_training_ended:
		return
	print("执行列车到达操作")
	# 功能按钮点击后闭塞操作弹窗实际上已关闭，手动重置标志
	is_bise_dialog_showing = false
	
	# 检查当前通话的目标站点，如果是C站，不能发送列车到达
	if bise_operation_dialog and bise_operation_dialog.target_station == "C":
		print("当前正在与C站通话，B站不能向C站发送列车到达")
		return
	
	# 检查当前通话的目标站点，如果是A站，显示向A站报到点弹窗
	if bise_operation_dialog and bise_operation_dialog.target_station == "A":
		print("当前正在与A站通话，显示向A站报到点弹窗")
		# 标记已向A站报101列车到点
		has_reported_arrival_to_a = true
		print("标记已向A站报101列车到点：has_reported_arrival_to_a = true")
		# 显示弹窗前暂停phone效果
		_pause_phone_effects_for_dialog()
		if a_station_report_to_a_dialog:
			Global.log_event("向A站报101次到点")
			a_station_report_to_a_dialog.show_dialog("101")
		return
	
	# 当A站train到达B站后，显示列车到达报告弹窗
	if current_state == TrainState.AT_B:
		print("A站train已到达B站，显示列车到达报告弹窗")
		# 显示弹窗前暂停phone效果
		_pause_phone_effects_for_dialog()
		if train_arrival_report_dialog:
			Global.log_event("列车到达B站报告")
			train_arrival_report_dialog.show_dialog("101")  # A站train是101次

# 闭塞操作弹窗 - 列车出发（A站通知B站列车出发）
func _on_train_departed() -> void:
	if is_training_ended:
		return
	print("执行列车出发操作")
	# 功能按钮点击后闭塞操作弹窗实际上已关闭，手动重置标志
	is_bise_dialog_showing = false
	
	# 检查当前通话的目标站点
	if bise_operation_dialog:
		if bise_operation_dialog.target_station == "A":
			print("当前正在与A站通话，A站通知B站列车出发")
			# 标记A站已通知列车出发
			has_a_station_notified_departure = true
			print("标记A站已通知列车出发：has_a_station_notified_departure = true")
			return
		elif bise_operation_dialog.target_station == "C":
			print("当前正在与C站通话，B站向C站报列车出发时间点")
			# 显示弹窗前暂停phone效果
			_pause_phone_effects_for_dialog()
			# 显示B站向C站报列车出发弹窗
			if c_station_departure_dialog:
				# 电话报出发必须在列车实际从B站出发之后才成立
				var is_a_train_departed = (
					current_state == TrainState.MOVING_TO_C or
					current_state == TrainState.AT_C
				)
				var is_b_train_departed = is_train_b_moving_to_c or has_train_b_arrived_at_c
				if is_a_train_departed:
					# A站101列车已从B站出发
					Global.log_event("C站101次发车")
					c_station_departure_dialog.show_dialog("101")
					has_reported_departure_to_c_for_101 = true
					print("标记已向C站报101列车发车时间点：has_reported_departure_to_c_for_101 = true")
				elif is_b_train_departed:
					# B站102列车已从B站出发
					Global.log_event("C站102次发车")
					c_station_departure_dialog.show_dialog("102")
					has_reported_departure_to_c_for_102 = true
					print("标记已向C站报102列车发车时间点：has_reported_departure_to_c_for_102 = true")
				else:
					print("列车尚未从B站出发，电话报出发不成立")
			return
	
	# 在这里添加列车出发的逻辑

# 闭塞操作弹窗关闭处理
func _on_bise_operation_closed() -> void:
	if is_training_ended:
		is_bise_dialog_showing = false
		return
	print("闭塞操作弹窗已关闭")
	is_bise_dialog_showing = false
	# 恢复phone铃声和动画
	_resume_phone_effects_after_dialog()

# 800M按钮点击处理
func _on_m800_button_pressed() -> void:
	if is_training_ended:
		return
	print("800M按钮被点击")
	# 播放点击动画效果
	_play_m800_click_effect()
	# 显示800M弹窗，传入C站是否同意闭塞的状态和A站是否已通知列车出发
	if m800_dialog:
		Global.log_event("800M操作")
		m800_dialog.show_dialog("800M - 选择操作", has_c_station_agreed_bise, has_a_station_notified_departure)

# 800M按钮点击效果
func _play_m800_click_effect() -> void:
	if m800_button:
		# 创建缩放动画
		var tween = create_tween()
		# 先缩小到0.9
		tween.tween_property(m800_button, "scale", Vector2(0.9, 0.9), 0.1)
		# 再恢复原始大小
		tween.tween_property(m800_button, "scale", Vector2(1.0, 1.0), 0.1)
		print("800M按钮点击效果播放完成")

# 800M弹窗 - 通知站台接车
func _on_notify_receive_train() -> void:
	if is_training_ended:
		return
	print("执行通知站台接车操作")
	# 标记已通知站台对101列车接车
	has_notified_receive_train = true
	print("标记已通知站台对101列车接车：has_notified_receive_train = true")
	# 在这里添加通知站台接车的逻辑

# 800M弹窗 - 通知站台填写路票并发车
func _on_notify_dispatch_train() -> void:
	if is_training_ended:
		return
	print("执行通知站台填写路票并发车操作")
	
	# 2秒后列车出发
	print("2秒后列车将出发")
	get_tree().create_timer(2.0).timeout.connect(func():
		if is_training_ended:
			return
		if not is_inside_tree() or Global.is_training_scored():
			return
		print("2秒到，列车出发")
		
		# 判断哪列车需要出发
		var has_train_departed = false
		
		# 情况1：A站train在B站（AT_B状态），移动到C站
		if current_state == TrainState.AT_B and train_container.visible:
			print("A站train从B站出发移动到C站")
			move_to_c()
			has_train_departed = true
		# 情况2：B站有独立的train，移动到C站
		elif train_b_container.visible and not is_train_b_moving_to_c:
			print("B站train出发移动到C站")
			# 重置phone.mp3停止标志，允许自动播放
			should_stop_phone_audio = false
			# 标记B站没有train了
			has_train_at_b = false
			# 重置不同意闭塞状态（如果之前有）
			has_disagreed_bise_with_b_train = false
			# 开始移动B站train到C站
			is_train_b_moving_to_c = true
			has_train_departed = true
			# 注意：B站独立train出发，不应设置has_train_departed_from_b
			# has_train_departed_from_b只表示A站列车（101车）是否从B站出发
			print("B站独立train从B站开始移动，不标记has_train_departed_from_b（这只是B站列车，不是A站列车）")
			# B站列车启动后，如果A站有车，2秒后播放phone.mp3（C站报到点预告）
			if has_train_at_a:
				print("B站列车启动，A站有车，2秒后将播放phone.mp3（C站报到点预告）")
				c_station_train_number = "102"
				# 2秒后播放phone.mp3
				get_tree().create_timer(2.0).timeout.connect(func():
					if is_training_ended:
						return
					if is_inside_tree() and not Global.is_training_scored():
						print("2秒到，开始播放phone.mp3（C站报到点预告）")
						# 检查电话拨打弹窗是否正在显示
						if is_phone_call_dialog_showing:
							print("电话拨打弹窗正在显示，标记为弹窗关闭后播放phone.mp3")
							should_play_phone_after_dialog = true
						else:
							_play_phone_sound()
							_start_phone_animation()
				)
			else:
				print("B站列车启动，但A站无车，不播放phone.mp3")
		else:
			print("没有可出发的列车")
		
		# 如果有列车出发，显示弹窗并播放Bfache.mp3
		if has_train_departed:
			print("显示列车已启动弹窗并播放Bfache.mp3")
			# 播放Bfache.mp3
			if bfache_audio and bfache_audio.stream:
				bfache_audio.play()
				print("播放Bfache.mp3")
			# 显示弹窗
			if train_departed_dialog:
				Global.log_event("列车出发")
				train_departed_dialog.show_dialog()
	)

# 800M弹窗关闭处理
func _on_m800_dialog_closed() -> void:
	print("800M弹窗已关闭")

# A站报发点弹窗关闭处理
func _on_a_station_report_closed() -> void:
	print("A站报发点弹窗已关闭")
	# 停止Afache.mp3播放
	if afache_audio and afache_audio.playing:
		afache_audio.stop()
		print("停止Afache.mp3")
	# 标记A站已通知列车出发
	has_a_station_notified_departure = true
	print("标记A站已通知列车出发：has_a_station_notified_departure = true")
	# 重置A站报发点状态
	is_a_station_reporting = false
	print("重置A站报发点状态")

# 站台报到点弹窗关闭处理
func _on_station_arrival_closed() -> void:
	print("站台报到点弹窗已关闭")
	# 停止jinzhan.mp3播放
	if jinzhan_audio and jinzhan_audio.playing:
		jinzhan_audio.stop()
		print("停止jinzhan.mp3")

# C站闭塞弹窗关闭处理
func _on_c_station_bise_closed() -> void:
	print("C站闭塞弹窗已关闭")
	# 弹窗关闭后恢复phone铃声（如果有延迟播放的phone.mp3）
	_resume_phone_effects_after_dialog()

# 列车已启动弹窗关闭处理
func _on_train_departed_dialog_closed() -> void:
	print("列车已启动弹窗已关闭")
	# 停止Bfache.mp3播放
	if bfache_audio and bfache_audio.playing:
		bfache_audio.stop()
		print("停止Bfache.mp3")

# B站向C站报列车出发弹窗关闭处理
func _on_c_station_departure_closed() -> void:
	if is_training_ended:
		is_bise_dialog_showing = false
		return
	print("B站向C站报列车出发弹窗已关闭")
	# 该弹窗属于电话通话流程，关闭后重置电话弹窗状态并恢复phone效果
	is_bise_dialog_showing = false
	_resume_phone_effects_after_dialog()

# C站报到点弹窗关闭处理
func _on_c_station_report_closed() -> void:
	print("C站报到点弹窗已关闭")
	# 标记C站已向B站报列车到达
	if c_station_train_number == "101":
		has_c_station_reported_arrival_for_101 = true
		print("标记C站已向B站报101列车到达")
	else:
		has_c_station_reported_arrival_for_102 = true
		print("标记C站已向B站报102列车到达")
	# 3秒后播放phone.mp3，点击phone后显示C站解除闭塞弹窗
	print("3秒后将播放phone.mp3")
	get_tree().create_timer(3.0).timeout.connect(func():
		if is_training_ended:
			return
		if is_inside_tree() and not Global.is_training_scored():
			print("3秒到，播放phone.mp3")
			# 设置标记，表示需要显示C站解除闭塞弹窗
			should_show_c_station_release = true
			# 保存弹窗参数
			if c_station_train_number == "101":
				c_station_release_details = {"train": "101", "record": "10301", "time": "20点30分"}
			else:
				c_station_release_details = {"train": "102", "record": "10301", "time": "20点27分"}
			# 播放phone.mp3（C站解除闭塞，跳过A站检查）
			_play_phone_sound(true)
			# 启动phone动画
			_start_phone_animation()
	)

# C站解除闭塞弹窗关闭处理
func _on_c_station_release_closed() -> void:
	print("C站解除闭塞弹窗已关闭")
	# 标记C站已向B站解除列车闭塞
	if c_station_train_number == "101":
		has_c_station_released_bise_for_101 = true
		print("标记C站已向B站解除101列车闭塞")
	else:
		has_c_station_released_bise_for_102 = true
		print("标记C站已向B站解除102列车闭塞")
	# 重置C站报到点状态
	is_c_station_reporting = false
	# 重置B站列车到达C站标记
	has_train_b_arrived_at_c = false
	# 重置C站同意闭塞状态（解除闭塞后可以再次请求闭塞）
	has_c_station_agreed_bise = false
	print("重置C站报到点状态，C站同意闭塞状态已重置")

# 向A站报到点弹窗关闭处理
func _on_a_station_report_to_a_closed() -> void:
	print("向A站报到点弹窗已关闭")
	# 弹窗关闭后恢复phone铃声（如果有延迟播放的phone.mp3）
	_resume_phone_effects_after_dialog()

# 向A站解除闭塞弹窗关闭处理
func _on_a_station_release_closed() -> void:
	print("向A站解除闭塞弹窗已关闭")
	# 重置向A站报到点状态
	is_a_station_report_to_a = false
	print("重置向A站报到点状态")
	# 弹窗关闭后恢复phone铃声（如果有延迟播放的phone.mp3）
	_resume_phone_effects_after_dialog()

# C站同意闭塞处理
func _on_c_station_agreed_bise() -> void:
	if is_training_ended:
		return
	print("C站已同意闭塞，标记状态")
	has_c_station_agreed_bise = true

# 列车到达报告弹窗关闭处理
func _on_train_arrival_report_closed() -> void:
	print("列车到达报告弹窗已关闭")

# 电话拨打弹窗关闭处理
func _on_phone_call_dialog_closed() -> void:
	if is_training_ended:
		is_phone_call_dialog_showing = false
		return
	print("电话拨打弹窗已关闭")
	is_phone_call_dialog_showing = false
	
	# 如果接下来要打开闭塞操作弹窗，不在这里恢复phone效果，由闭塞弹窗关闭后统一恢复
	if is_bise_dialog_showing:
		print("闭塞操作弹窗即将显示，不在此处恢复phone效果")
		return
	
	# 弹窗关闭后恢复phone铃声（如果有延迟播放的phone.mp3）
	_resume_phone_effects_after_dialog()

# 开始phone动态效果
func _start_phone_animation() -> void:
	if phone:
		# 只有从未在动画中时才保存基础缩放，避免用已经放大的scale覆盖原始值
		if not is_phone_animating:
			phone_base_scale = phone.scale
		is_phone_animating = true
		phone_animation_time = 0.0
		print("开始phone动态效果")

# 停止phone动态效果
func _stop_phone_animation() -> void:
	is_phone_animating = false
	if phone:
		phone.scale = phone_base_scale
	print("停止phone动态效果")

# 电话弹窗显示时暂停phone铃声和动画，并标记弹窗关闭后恢复
func _pause_phone_effects_for_dialog() -> void:
	phone_dialog_open_count += 1
	print("电话弹窗打开计数+1，当前=" + str(phone_dialog_open_count))
	_stop_phone_sound()
	_stop_phone_animation()
	should_play_phone_after_dialog = true
	print("电话弹窗显示，暂停phone铃声和动画")

# 检查是否仍有电话相关弹窗处于可见状态
func _is_any_phone_dialog_visible() -> bool:
	if phone_call_dialog and phone_call_dialog.visible:
		return true
	if bise_operation_dialog and bise_operation_dialog.visible:
		return true
	if c_station_bise_dialog and c_station_bise_dialog.visible:
		return true
	if a_station_report_to_a_dialog and a_station_report_to_a_dialog.visible:
		return true
	if a_station_release_dialog and a_station_release_dialog.visible:
		return true
	if c_station_departure_dialog and c_station_departure_dialog.visible:
		return true
	if c_station_report_dialog and c_station_report_dialog.visible:
		return true
	if c_station_release_dialog and c_station_release_dialog.visible:
		return true
	if dialog and dialog.visible:
		return true
	if a_station_report_dialog and a_station_report_dialog.visible:
		return true
	if train_arrival_report_dialog and train_arrival_report_dialog.visible:
		return true
	return false

# 电话弹窗关闭后恢复phone铃声和动画
func _resume_phone_effects_after_dialog() -> void:
	phone_dialog_open_count -= 1
	print("电话弹窗打开计数-1，当前=" + str(phone_dialog_open_count))
	if phone_dialog_open_count > 0:
		print("仍有电话弹窗打开，不恢复phone铃声")
		return
	# 兜底：如果还有任何电话弹窗可见，不恢复
	if _is_any_phone_dialog_visible():
		print("仍有电话弹窗可见，不恢复phone铃声")
		return
	if should_play_phone_after_dialog and not phone_audio.playing:
		# 只有在真的有未处理来电事件时才恢复铃声
		# 初始闭塞请求来电：只有A站确实有101列车且未同意闭塞时才恢复
		var has_initial_bise_call = has_train_at_a and not has_agreed_bise
		if is_a_station_reporting or is_c_station_reporting or has_initial_bise_call or should_show_c_station_release:
			print("电话弹窗关闭，恢复phone铃声和动画")
			should_play_phone_after_dialog = false
			if phone_audio and phone_audio.stream:
				phone_audio.play()
				has_phone_played = true
				print("播放phone.mp3")
				_start_phone_animation()

# 更新phone动态效果（缩放动画）
func _update_phone_animation(delta: float) -> void:
	if not is_phone_animating or not phone:
		return
	
	# 如果电话弹窗正在显示，暂停动画并恢复原始缩放
	if is_phone_call_dialog_showing or is_bise_dialog_showing:
		phone.scale = phone_base_scale
		return
	
	phone_animation_time += delta
	var scale_factor = 1.0 + 0.2 * sin(phone_animation_time * 4.0 * PI)
	
	phone.scale = phone_base_scale * scale_factor
