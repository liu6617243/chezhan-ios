extends Control

# 训练过程页（三级优先）：
# 1) 有真实视频文件（mp4/webm/ogv）→ VideoStreamPlayer 播放
#    （查找顺序：记录关联视频 → user://videos/<任务>.<ext> → res://videos/<任务>.<ext>）
# 2) 有训练时捕获的帧录像 → 应用内逐帧播放（进度条/暂停/拖动定位），即“过程视频”
# 3) 都没有 → 操作过程回放：事件按真实时间间隔（0.5s~2s）逐条揭示，可跳过/重新回放

var _events: Array = []
var _rows: Array = []
var _reveal_index := 0
var _replay_running := false
var _wait_t := 0.0

# ---- 帧录像播放状态 ----
var _vmode := false
var _vframes: Array = []
var _vindex := 0
var _vplaying := false
var _vtimer := 0.0
var _vcache: Dictionary = {}
var _vseeking := false


func _ready() -> void:
	var rec := Global.selected_record
	if rec.is_empty():
		get_tree().change_scene_to_file("res://screne/records_page.tscn")
		return
	$TaskLabel.text = String(rec.get("task", "")) + " · 训练过程"
	var has_real_video := _try_play_video(rec)
	if not has_real_video:
		_setup_frame_video(rec)
	_prepare_replay(rec)


# ==================== 1) 真实视频文件 ====================

func _try_play_video(rec: Dictionary) -> bool:
	var vp: VideoStreamPlayer = $VideoFrame/VideoPlayer
	var candidates: Array = []
	var v := String(rec.get("video", ""))
	if v != "":
		candidates.append(v)
	var task := String(rec.get("task", ""))
	var ts := int(rec.get("ts", 0))
	for ext in ["mp4", "webm", "ogv"]:
		candidates.append("user://videos/" + task + "." + ext)
		candidates.append("user://videos/" + task + "_" + str(ts) + "." + ext)
		candidates.append("res://videos/" + task + "." + ext)
	for path in candidates:
		if not (ResourceLoader.exists(path) or FileAccess.file_exists(path)):
			continue
		var res = load(path)
		if res is VideoStream:
			vp.stream = res
			vp.visible = true
			vp.play()
			$VideoFrame/NoVideoLabel.visible = false
			$VideoFrame/NoVideoHint.visible = false
			print("训练过程：播放视频文件 " + path)
			return true
	return false


# ==================== 2) 帧录像播放 ====================

func _setup_frame_video(rec: Dictionary) -> bool:
	var vdir := String(rec.get("vdir", ""))
	if vdir == "" or int(rec.get("frames", 0)) <= 0:
		return false
	var da := DirAccess.open(vdir)
	if da == null:
		return false
	var names: Array = []
	for f in da.get_files():
		if f.begins_with("frame_") and f.ends_with(".png"):
			names.append(f)
	names.sort()
	if names.is_empty():
		return false
	_vframes.clear()
	for n in names:
		_vframes.append(vdir + "/" + n)
	_vmode = true
	# 切换 UI：隐藏“暂无视频”提示，显示帧画面与播放控制条
	$VideoFrame/NoVideoLabel.visible = false
	$VideoFrame/NoVideoHint.visible = false
	$VideoFrame/FrameTexture.visible = true
	$VideoFrame/VideoControls.visible = true
	var slider: HSlider = $VideoFrame/VideoControls/SeekSlider
	slider.min_value = 0
	slider.max_value = _vframes.size() - 1
	slider.value = 0
	$ReplayButton.visible = false
	$SkipButton.visible = false
	$ReplayStatus.text = "录像回放 · %d 帧" % _vframes.size()
	_vindex = 0
	_vtimer = 0.0
	_show_video_frame(0)
	_vplaying = true
	_update_video_ui()
	print("训练过程：进入帧录像回放，共 %d 帧" % _vframes.size())
	return true


func _show_video_frame(i: int) -> void:
	if i < 0 or i >= _vframes.size():
		return
	var tex: Texture2D = null
	if _vcache.has(i):
		tex = _vcache[i]
	else:
		var img := Image.new()
		if img.load(_vframes[i]) != OK:
			return
		tex = ImageTexture.create_from_image(img)
		_vcache[i] = tex
		# 只缓存当前帧前后各一帧，控制内存
		var keep := [i - 1, i, i + 1]
		for k in _vcache.keys():
			if not keep.has(k):
				_vcache.erase(k)
	$VideoFrame/FrameTexture.texture = tex
	_vindex = i
	_update_video_ui()


func _update_video_ui() -> void:
	if not _vmode:
		return
	_vseeking = true
	$VideoFrame/VideoControls/SeekSlider.value = _vindex
	_vseeking = false
	$VideoFrame/VideoControls/TimeLabel.text = _fmt_clock(_vindex) + " / " + _fmt_clock(_vframes.size() - 1)
	$VideoFrame/VideoControls/PlayPauseButton.text = "暂停" if _vplaying else "播放"


func _fmt_clock(frame_index: int) -> String:
	var total_sec := int(float(frame_index) / Global.VIDEO_FPS)
	var m: int = int(float(total_sec) / 60.0)
	var s: int = total_sec % 60
	var s_str := str(s)
	if s < 10:
		s_str = "0" + s_str
	return str(m) + ":" + s_str


# 播放/暂停
func _on_play_pause_click() -> void:
	if not _vmode:
		return
	if _vplaying:
		_vplaying = false
	else:
		if _vindex >= _vframes.size() - 1:
			_show_video_frame(0)
		_vplaying = true
		_vtimer = 0.0
	_update_video_ui()


# 拖动进度条定位
func _on_seek_changed(value: float) -> void:
	if not _vmode or _vseeking:
		return
	_show_video_frame(int(value))


# ==================== 3) 操作过程回放（无任何录像时） ====================

func _prepare_replay(rec: Dictionary) -> void:
	_events = rec.get("events", [])
	var box := $ScrollContainer/VBoxContainer
	for c in box.get_children():
		c.queue_free()
	_rows.clear()
	if _events.is_empty():
		$ReplayStatus.text = "暂无过程记录"
		$ReplayButton.visible = false
		$SkipButton.visible = false
		var l := Label.new()
		l.text = "暂无过程记录"
		l.add_theme_color_override("font_color", Color(0.6, 0.67, 0.76, 1))
		l.add_theme_font_size_override("font_size", 15)
		box.add_child(l)
		return
	if not _vmode:
		$ReplayStatus.text = "共 %d 步" % _events.size()
	for e in _events:
		var row := _make_event_row(e)
		row.visible = _vmode  # 录像模式直接全部展示；回放模式逐条揭示
		box.add_child(row)
		_rows.append(row)
	if not _vmode:
		_start_replay()


func _make_event_row(e: Dictionary) -> Panel:
	var row := Panel.new()
	row.custom_minimum_size = Vector2(0, 44)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE  # 允许滑动滚动内容区
	row.add_theme_stylebox_override("panel", _row_style(false))

	var t_l := Label.new()
	t_l.text = _fmt_time(float(e.get("t", 0.0)))
	t_l.add_theme_color_override("font_color", Color(0.45, 0.68, 0.9, 1))
	t_l.add_theme_font_size_override("font_size", 14)
	t_l.position = Vector2(12, 11)
	t_l.size = Vector2(64, 22)
	row.add_child(t_l)

	var text_l := Label.new()
	text_l.text = String(e.get("text", ""))
	text_l.add_theme_color_override("font_color", Color(0.9, 0.94, 0.98, 1))
	text_l.add_theme_font_size_override("font_size", 16)
	text_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text_l.position = Vector2(84, 4)
	text_l.size = Vector2(332, 36)
	row.add_child(text_l)
	return row


func _fmt_time(t: float) -> String:
	return str(snappedf(t, 0.1)) + "s"


# 开始/重新回放
func _start_replay() -> void:
	_reveal_index = 0
	_wait_t = 0.4
	_replay_running = true
	for row in _rows:
		row.visible = false
		row.add_theme_stylebox_override("panel", _row_style(false))
	$ReplayStatus.text = "回放中 0/%d" % _events.size()
	$ReplayButton.text = "重新回放"
	$SkipButton.visible = true


# 跳过动画，全部展开
func _skip_replay() -> void:
	_replay_running = false
	for row in _rows:
		row.visible = true
		row.add_theme_stylebox_override("panel", _row_style(false))
	$ReplayStatus.text = "共 %d 步（已全部展开）" % _events.size()
	$SkipButton.visible = false


func _process(_delta: float) -> void:
	# 帧录像播放
	if _vmode:
		if _vplaying:
			_vtimer += _delta
			if _vtimer >= 1.0 / Global.VIDEO_FPS:
				_vtimer = 0.0
				if _vindex >= _vframes.size() - 1:
					_vplaying = false
					_update_video_ui()
				else:
					_show_video_frame(_vindex + 1)
		return
	# 文本回放
	if not _replay_running:
		return
	_wait_t -= _delta
	if _wait_t > 0.0:
		return
	if _reveal_index >= _events.size():
		_replay_running = false
		$ReplayStatus.text = "回放结束 · 共 %d 步" % _events.size()
		$SkipButton.visible = false
		return
	_reveal_event(_reveal_index)
	_reveal_index += 1
	var gap := 0.8
	if _reveal_index < _events.size():
		var prev_t := float(_events[_reveal_index - 1].get("t", 0.0))
		var next_t := float(_events[_reveal_index].get("t", 0.0))
		gap = clampf(next_t - prev_t, 0.5, 2.0)
	_wait_t = gap
	$ReplayStatus.text = "回放中 %d/%d" % [_reveal_index, _events.size()]


func _reveal_event(i: int) -> void:
	if i < 0 or i >= _rows.size():
		return
	if i > 0:
		_rows[i - 1].add_theme_stylebox_override("panel", _row_style(false))
	var row = _rows[i]
	row.visible = true
	row.add_theme_stylebox_override("panel", _row_style(true))
	var sc: ScrollContainer = $ScrollContainer
	sc.scroll_vertical = 100000


func _row_style(highlight: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.17, 0.27, 0.88)
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_right = 10
	sb.corner_radius_bottom_left = 10
	if highlight:
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		sb.border_color = Color(0.35, 0.66, 0.9, 1)
	return sb


# ==================== 导航 ====================

# 返回扣分点详情
func _on_back_click() -> void:
	get_tree().change_scene_to_file("res://screne/deduction_detail.tscn")


# 重新回放
func _on_replay_click() -> void:
	_start_replay()


# 跳过回放动画
func _on_skip_click() -> void:
	_skip_replay()
