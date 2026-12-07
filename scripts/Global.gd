extends Node

# 场景跳转来源标识
var scene_source: String = ""

# ==================== 评分系统 ====================

# 当前训练任务的得分
var current_score: int = 100

# 当前训练任务名称
var current_task: String = ""

# 是否已经评分结束（防止重复评分）
var is_scored: bool = false

# 扣分原因列表
var deduction_reasons: Array[String] = []

# 初始化评分系统
func init_scoring(task_name: String, max_score: int = 100) -> void:
	start_event_log()
	current_task = task_name
	current_score = max_score
	is_scored = false
	deduction_reasons.clear()
	print("初始化评分系统：任务=" + task_name + "，满分=" + str(max_score))

# 扣分
func deduct_score(points: int, reason: String = "") -> void:
	if is_scored:
		return
	log_event("扣 %d 分：%s" % [points, reason if reason != "" else "未注明原因"])
	current_score = max(0, current_score - points)
	if reason != "":
		deduction_reasons.append(reason)
		print("扣分：" + str(points) + "分，原因：" + reason + "，当前得分：" + str(current_score))
	else:
		print("扣分：" + str(points) + "分，当前得分：" + str(current_score))

# 添加扣分原因（不扣分，只记录原因）
func add_deduction_reason(reason: String) -> void:
	print("Global: 尝试记录扣分原因：" + reason + "，is_scored=" + str(is_scored))
	if is_scored:
		print("Global: 训练已评分，无法记录扣分原因")
		return
	if reason != "" and not deduction_reasons.has(reason):
		deduction_reasons.append(reason)
		log_event("记录扣分原因：" + reason)
		print("Global: 成功记录扣分原因：" + reason + "，当前原因数量：" + str(deduction_reasons.size()))
	else:
		print("Global: 扣分原因已存在或为空")

# 设置最终得分
func set_final_score(score: int) -> void:
	if is_scored:
		return
	current_score = clamp(score, 0, 100)
	is_scored = true
	print("设置最终得分：" + str(current_score))

# 结束训练并显示成绩（会标记为已评分）
func finish_training() -> void:
	is_scored = true
	log_event("训练结束，最终得分：" + str(current_score))
	print("训练结束，最终得分：" + str(current_score))

# 重置评分系统
func reset_scoring() -> void:
	current_score = 100
	current_task = ""
	is_scored = false
	deduction_reasons.clear()
	print("重置评分系统")

# 获取当前得分
func get_score() -> int:
	return current_score

# 获取当前任务名称
func get_task_name() -> String:
	return current_task

# 是否已评分结束
func is_training_scored() -> bool:
	return is_scored

# 获取扣分原因列表
func get_deduction_reasons() -> Array[String]:
	return deduction_reasons.duplicate()

# 是否有扣分原因
func has_deduction_reasons() -> bool:
	return deduction_reasons.size() > 0


# ==================== 训练记录系统 ====================

# 记录持久化文件（user:// 目录，跨重启保留）
const RECORDS_FILE := "user://training_records.json"

# 全部训练记录（仅保存非100分），按时间正序
var training_records: Array = []

# 记录查询页选中的记录（扣分点详情页 / 训练过程页 读取）
var selected_record: Dictionary = {}

# 本次训练的事件日志 [{t: float(秒), text: String}]
var event_log: Array = []
var _event_start_ms := 0


func _ready() -> void:
	load_records()


# 开始记录本次训练的事件日志
func start_event_log() -> void:
	event_log.clear()
	_event_start_ms = Time.get_ticks_msec()
	log_event("开始训练")


# 记录一条事件（自动附带相对开始时间的秒数）
func log_event(text: String) -> void:
	var t := 0.0
	if _event_start_ms > 0:
		t = float(Time.get_ticks_msec() - _event_start_ms) / 1000.0
	event_log.append({"t": snappedf(t, 0.1), "text": text})


# 保存一次训练记录（含满分，全部保存）
# reasons: Array，元素可以是 String 或 Dictionary{item, points}
func save_training_record(task_name: String, score: int, reasons: Array) -> void:
	# 自评分任务（站台门故障处置/综合操作）没有事件日志时，用扣分项合成
	if event_log.is_empty():
		log_event("训练完成，得分 " + str(score) + " 分")
		for r in reasons:
			if r is Dictionary:
				var d: Dictionary = r
				var p := int(d.get("points", 0))
				log_event("扣分点：" + String(d.get("item", "")) + ("（-" + str(p) + "分）" if p > 0 else ""))
	var deductions: Array = []
	for r in reasons:
		if r is Dictionary:
			var d2: Dictionary = r
			deductions.append({
				"text": String(d2.get("item", d2.get("text", ""))),
				"points": int(d2.get("points", 0)),
			})
		else:
			deductions.append({"text": String(r), "points": 0})
	var record := {
		"task": task_name,
		"score": int(score),
		"ts": int(Time.get_unix_time_from_system()),
		"time_text": Time.get_datetime_string_from_system(),
		"deductions": deductions,
		"events": event_log.duplicate(),
		"video": "",
	}
	# 归档本次训练的画面录像（帧序列）
	var frames := finalize_video_capture(int(record["ts"]))
	if frames > 0:
		record["frames"] = frames
		record["vdir"] = VIDEO_DIR + "/" + str(int(record["ts"]))
	training_records.append(record)
	_save_records_to_disk()
	print("Global: 已保存训练记录 task=" + task_name + " score=" + str(score) + " 扣分项=" + str(deductions.size()) + " 录像帧=" + str(frames))


# 获取记录列表（最新的在前）
func get_records() -> Array:
	var list := training_records.duplicate()
	list.sort_custom(func(a, b): return int(a.get("ts", 0)) > int(b.get("ts", 0)))
	return list


# 删除一条训练记录（连同其录像目录），返回是否删除成功
func delete_record(record_ts: int) -> bool:
	for i in range(training_records.size()):
		var d: Dictionary = training_records[i]
		if int(d.get("ts", 0)) == record_ts:
			training_records.remove_at(i)
			_save_records_to_disk()
			# 优先删除记录自身关联的录像目录，回退到按时间戳命名的目录
			var vdir := String(d.get("vdir", ""))
			if vdir != "":
				_remove_video_tree(vdir)
			else:
				_remove_video_tree(VIDEO_DIR + "/" + str(record_ts))
			print("Global: 已删除训练记录 ts=" + str(record_ts))
			return true
	return false


# 从磁盘加载记录
func load_records() -> void:
	training_records.clear()
	if not FileAccess.file_exists(RECORDS_FILE):
		return
	var f := FileAccess.open(RECORDS_FILE, FileAccess.READ)
	if not f:
		return
	var text := f.get_as_text()
	f.close()
	var data = JSON.parse_string(text)
	if data is Array:
		for item in data:
			if item is Dictionary:
				var d: Dictionary = item
				d["score"] = int(d.get("score", 0))
				d["ts"] = int(d.get("ts", 0))
				training_records.append(d)


# 写入磁盘
func _save_records_to_disk() -> void:
	var f := FileAccess.open(RECORDS_FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(training_records))
		f.close()


# ==================== 训练录像（帧捕获） ====================
# 说明：Godot 运行时没有视频编码器，无法直接产出 mp4；
# 这里按固定帧率把画面捕获为 PNG 帧序列，由训练过程页逐帧播放（即“过程视频”的应用内实现）。

# 录像根目录
const VIDEO_DIR := "user://videos"
# 捕获帧率（影响磁盘占用与训练时性能）
const VIDEO_FPS := 8.0
# 捕获缩放（0.4 -> 192x288，控制单帧体积）
const VIDEO_SCALE := 0.4
# 最多保留几份录像，超出自动删除最旧
const VIDEO_MAX_KEEP := 3

var _video_recording := false
var _video_dir := ""
var _video_frame := 0
var _video_acc := 0.0
var _video_fail := 0


func _process(delta: float) -> void:
	if not _video_recording:
		return
	_video_acc += delta
	if _video_acc < 1.0 / VIDEO_FPS:
		return
	_video_acc = 0.0
	_capture_video_frame()


# 开始录像（会丢弃上一份未归档的录像）
func start_video_capture() -> void:
	discard_unfinalized_video()
	_video_dir = VIDEO_DIR + "/_current"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_video_dir))
	_video_frame = 0
	_video_acc = 0.0
	_video_fail = 0
	_video_recording = true
	print("Global: 开始训练录像 -> " + _video_dir)


# 捕获一帧
func _capture_video_frame() -> void:
	# headless（无渲染）时跳过，避免 dummy 渲染器报错
	if DisplayServer.get_name() == "headless":
		return
	var vp := get_viewport()
	if vp == null:
		return
	var tex := vp.get_texture()
	if tex == null:
		return
	var img := tex.get_image()
	if img == null or img.is_empty():
		return
	var w := int(float(img.get_width()) * VIDEO_SCALE)
	var h := int(float(img.get_height()) * VIDEO_SCALE)
	if w < 2 or h < 2:
		return
	img.resize(w, h, Image.INTERPOLATE_BILINEAR)
	var path := _video_dir + "/frame_%05d.png" % _video_frame
	var err := img.save_png(path)
	if err != OK:
		_video_fail += 1
		if _video_fail >= 5:
			printerr("Global: 录像连续保存失败，已停止录像")
			_video_recording = false
		return
	_video_fail = 0
	_video_frame += 1


# 归档当前录像到 records 目录，返回帧数（0 表示无录像可归档）
func finalize_video_capture(record_ts: int) -> int:
	if not _video_recording:
		return 0
	_video_recording = false
	if _video_frame <= 0:
		discard_unfinalized_video()
		return 0
	var target := VIDEO_DIR + "/" + str(record_ts)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(VIDEO_DIR))
	var da := DirAccess.open(VIDEO_DIR)
	if da:
		var err := da.rename_absolute(ProjectSettings.globalize_path(_video_dir), ProjectSettings.globalize_path(target))
		if err != OK:
			printerr("Global: 录像归档失败 err=" + str(err))
			_video_dir = ""
			return 0
	_video_dir = ""
	var frames := _video_frame
	_video_frame = 0
	_prune_videos()
	print("Global: 录像已归档 " + target + " 共 " + str(frames) + " 帧")
	return frames


# 丢弃当前（未归档）录像
func discard_video_capture() -> void:
	_video_recording = false
	if _video_dir != "":
		_remove_video_tree(_video_dir)
	_video_dir = ""
	_video_frame = 0
	_video_acc = 0.0


# 离开训练场景时调用：丢弃未归档录像 + 清理残留的 _current 目录
func discard_unfinalized_video() -> void:
	if _video_recording or _video_dir != "":
		discard_video_capture()
	_remove_video_tree(VIDEO_DIR + "/_current")


# 只保留最近 N 份录像
func _prune_videos() -> void:
	var da := DirAccess.open(VIDEO_DIR)
	if da == null:
		return
	var dirs: Array = []
	for d in da.get_directories():
		if d != "_current":
			dirs.append(d)
	dirs.sort()
	while dirs.size() > VIDEO_MAX_KEEP:
		var old: String = dirs.pop_front()
		_remove_video_tree(VIDEO_DIR + "/" + old)
		print("Global: 清理旧录像 " + old)


# 递归删除目录
func _remove_video_tree(path: String) -> void:
	var abs_path := ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(abs_path):
		return
	var da := DirAccess.open(path)
	if da == null:
		return
	for f in da.get_files():
		da.remove_absolute(abs_path.path_join(f))
	for d in da.get_directories():
		_remove_video_tree(path.path_join(d))
	var parent := DirAccess.open(abs_path.get_base_dir())
	if parent:
		parent.remove(abs_path.get_file())
