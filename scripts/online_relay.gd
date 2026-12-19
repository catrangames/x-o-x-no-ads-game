extends Node

signal room_created(room_code: String, rule_mode: String)
signal room_join_started(room_code: String)
signal quick_match_tick(seconds_elapsed: int)
signal quick_match_slow()
signal match_ready(my_mark: String, room_code: String, rule_mode: String, is_blitz: bool, series_target: int, peer_elo: int)
signal remote_move_received(cell_index: int, mark: String, sub_index: int)
signal remote_timeout_received(loser_mark: String)
signal rematch_state_changed(my_ready: bool, peer_ready: bool)
signal rematch_agreed(starter_mark: String)
signal remote_reaction_received(react_id: String)
signal opponent_left()
signal opponent_timed_out()
signal reconnecting_changed(is_reconnecting: bool)
signal relay_error(message: String)

const RELAY_WS_BASE := "wss://ntfy.sh"
const RELAY_HTTP_BASE := "https://ntfy.sh"
const TOPIC_PREFIX := "xox_noads_v3_"
const MM_PREFIX := "xox_noads_mm3_"
const CODE_CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

const HEARTBEAT_INTERVAL := 4.5
const PEER_TIMEOUT := 15.5
const MAX_RECONNECTS := 3

var client_id: String = ""
var peer_id: String = ""
var peer_elo: int = 800
var room_code: String = ""
var rule_mode: String = "classic" # "classic" | "infinite" | "ultimate"
var is_blitz: bool = false
var series_target: int = 1        # 1 = single match, 3 = First to 3 series
var is_host: bool = false
var my_mark: String = "X"
var is_connected_to_match: bool = false

var move_seq: int = 0
var my_rematch_ready: bool = false
var peer_rematch_ready: bool = false

var _ws: WebSocketPeer = null
var _ws_active: bool = false
var _ws_opened: bool = false
var _topic: String = ""
var _seen_ids: Dictionary = {}
var _last_remote_seq: int = 0
var _pending_starter: String = "X"

# Room join timers
var _join_retry_timer: float = 0.0
var _join_timeout_timer: float = 0.0
var _waiting_join_accept: bool = false

# Matchmaking state
var _is_matchmaking: bool = false
var _mm_elapsed: float = 0.0
var _mm_last_sec: int = -1
var _mm_seek_timer: float = 0.0
var _mm_slow_emitted: bool = false

# Heartbeat & auto-reconnect
var _heartbeat_timer: float = 0.0
var _peer_silence_timer: float = 0.0
var _reconnect_attempts: int = 0
var _reconnect_delay: float = 0.0
var _is_reconnecting: bool = false


func _ready() -> void:
	randomize()
	client_id = _generate_random_id(12)


func create_room(p_rule_mode: String = "classic", p_blitz: bool = false, p_series_target: int = 1) -> String:
	leave_room(false)
	is_host = true
	my_mark = "X"
	rule_mode = p_rule_mode
	is_blitz = p_blitz
	series_target = p_series_target
	peer_id = ""
	peer_elo = RankManager.START_ELO
	is_connected_to_match = false
	_waiting_join_accept = false
	_reset_timers()
	reset_round_sync()
	room_code = _generate_room_code(5)
	_start_ws(TOPIC_PREFIX + room_code, false)
	room_created.emit(room_code, rule_mode)
	return room_code


func join_room(code_input: String) -> void:
	var cleaned := code_input.strip_edges().to_upper()
	if cleaned.length() < 4:
		relay_error.emit(I18n.t("invalid_code"))
		return

	leave_room(false)
	is_host = false
	my_mark = "O"
	peer_id = ""
	peer_elo = RankManager.START_ELO
	is_connected_to_match = false
	room_code = cleaned
	_waiting_join_accept = true
	_join_retry_timer = 0.35
	_join_timeout_timer = 14.0
	_reset_timers()
	reset_round_sync()
	_start_ws(TOPIC_PREFIX + room_code, true)
	room_join_started.emit(room_code)


func start_quick_match(p_rule_mode: String, p_blitz: bool, p_series_target: int) -> void:
	leave_room(false)
	rule_mode = p_rule_mode
	is_blitz = p_blitz
	series_target = p_series_target
	_is_matchmaking = true
	_mm_elapsed = 0.0
	_mm_last_sec = -1
	_mm_seek_timer = 0.25
	_mm_slow_emitted = false
	_reset_timers()
	reset_round_sync()

	var blitz_tag := "b1" if p_blitz else "b0"
	var mm_topic := "%s%s_%s_s%d" % [MM_PREFIX, p_rule_mode, blitz_tag, p_series_target]
	_start_ws(mm_topic, true, "16s")
	quick_match_tick.emit(0)


func cancel_quick_match() -> void:
	if _is_matchmaking:
		leave_room(false)


func reset_round_sync() -> void:
	move_seq = 0
	_last_remote_seq = 0
	my_rematch_ready = false
	peer_rematch_ready = false


func send_move(cell_index: int, mark: String, sub_index: int = -1) -> void:
	if room_code == "" or not is_connected_to_match:
		return
	move_seq += 1
	_publish({
		"type": "move",
		"cell": cell_index,
		"sub": sub_index,
		"mark": mark,
		"seq": move_seq
	})


func send_timeout(loser_mark: String) -> void:
	if room_code == "" or not is_connected_to_match:
		return
	_publish({
		"type": "timeout",
		"loser": loser_mark
	})


func request_rematch(next_starter: String) -> void:
	if room_code == "" or not is_connected_to_match:
		return
	my_rematch_ready = true
	if is_host:
		_pending_starter = next_starter
	_publish({
		"type": "rematch_req",
		"starter": next_starter
	})
	if peer_rematch_ready:
		var chosen := next_starter if is_host else _pending_starter
		reset_round_sync()
		rematch_agreed.emit(chosen)
	else:
		rematch_state_changed.emit(my_rematch_ready, peer_rematch_ready)


func send_reaction(react_id: String) -> void:
	if room_code == "" or not is_connected_to_match:
		return
	_publish({
		"type": "react",
		"id": react_id
	})


func leave_room(notify_peer: bool = true) -> void:
	if notify_peer and room_code != "" and (is_connected_to_match or is_host):
		_publish({"type": "leave"})
	_close_ws()
	room_code = ""
	peer_id = ""
	is_connected_to_match = false
	_waiting_join_accept = false
	_is_matchmaking = false
	_is_reconnecting = false
	_reconnect_attempts = 0
	_seen_ids.clear()
	reset_round_sync()


func _reset_timers() -> void:
	_heartbeat_timer = 0.0
	_peer_silence_timer = 0.0
	_reconnect_attempts = 0
	_reconnect_delay = 0.0
	_is_reconnecting = false


func _start_ws(full_topic: String, fetch_recent: bool, since_window: String = "90s") -> void:
	_close_ws()
	_topic = full_topic
	_ws = WebSocketPeer.new()
	var url := "%s/%s/ws" % [RELAY_WS_BASE, _topic]
	if fetch_recent:
		url += "?since=" + since_window
	var err := _ws.connect_to_url(url)
	if err != OK:
		relay_error.emit(I18n.t("conn_lost"))
		return
	_ws_active = true
	_ws_opened = false


func _close_ws() -> void:
	if _ws != null:
		_ws.close()
		_ws = null
	_ws_active = false
	_ws_opened = false


func _process(delta: float) -> void:
	if _is_reconnecting and room_code != "":
		_reconnect_delay -= delta
		if _reconnect_delay <= 0.0:
			_is_reconnecting = false
			_start_ws(TOPIC_PREFIX + room_code, true)
		return

	if not _ws_active or _ws == null:
		return

	_ws.poll()
	var state := _ws.get_ready_state()

	if state == WebSocketPeer.STATE_OPEN:
		if not _ws_opened:
			_ws_opened = true
			if _reconnect_attempts > 0:
				_reconnect_attempts = 0
				reconnecting_changed.emit(false)
			if _is_matchmaking:
				_publish({"type": "mm_seek", "elo": RankManager.elo})
				_mm_seek_timer = 2.6
			elif is_host and not is_connected_to_match:
				_publish({
					"type": "host_open",
					"rule": rule_mode,
					"blitz": is_blitz,
					"series": series_target,
					"elo": RankManager.elo
				})
			elif _waiting_join_accept and not is_connected_to_match:
				_publish({"type": "join_req", "elo": RankManager.elo})
				_join_retry_timer = 2.2
			elif is_connected_to_match:
				_publish({"type": "ping"})

		while _ws.get_available_packet_count() > 0:
			var raw := _ws.get_packet().get_string_from_utf8()
			_handle_ws_frame(raw)

		if _is_matchmaking:
			_mm_elapsed += delta
			var whole_sec := int(_mm_elapsed)
			if whole_sec != _mm_last_sec:
				_mm_last_sec = whole_sec
				quick_match_tick.emit(whole_sec)
			if not _mm_slow_emitted and _mm_elapsed >= 9.0:
				_mm_slow_emitted = true
				quick_match_slow.emit()
			_mm_seek_timer -= delta
			if _mm_seek_timer <= 0.0:
				_mm_seek_timer = 2.8
				_publish({"type": "mm_seek", "elo": RankManager.elo})

		elif _waiting_join_accept and not is_connected_to_match:
			_join_retry_timer -= delta
			_join_timeout_timer -= delta
			if _join_retry_timer <= 0.0:
				_join_retry_timer = 2.4
				_publish({"type": "join_req", "elo": RankManager.elo})
			if _join_timeout_timer <= 0.0:
				_waiting_join_accept = false
				leave_room(false)
				relay_error.emit(I18n.t("room_timeout"))

		elif is_connected_to_match:
			_heartbeat_timer += delta
			_peer_silence_timer += delta
			if _heartbeat_timer >= HEARTBEAT_INTERVAL:
				_heartbeat_timer = 0.0
				_publish({"type": "ping"})
			if _peer_silence_timer >= PEER_TIMEOUT:
				is_connected_to_match = false
				_close_ws()
				opponent_timed_out.emit()

	elif state == WebSocketPeer.STATE_CLOSED:
		var had_room := room_code != ""
		var was_mm := _is_matchmaking
		_ws_active = false
		if was_mm:
			_is_matchmaking = false
			relay_error.emit(I18n.t("conn_lost"))
		elif had_room and _reconnect_attempts < MAX_RECONNECTS:
			_reconnect_attempts += 1
			_is_reconnecting = true
			_reconnect_delay = 1.6
			reconnecting_changed.emit(true)
		elif had_room:
			is_connected_to_match = false
			reconnecting_changed.emit(false)
			relay_error.emit(I18n.t("conn_lost"))


func _handle_ws_frame(raw_text: String) -> void:
	for line in raw_text.split("\n", false):
		var envelope: Variant = JSON.parse_string(line)
		if typeof(envelope) != TYPE_DICTIONARY:
			continue
		var env_dict: Dictionary = envelope
		var msg_id: String = str(env_dict.get("id", ""))
		if msg_id != "" and _seen_ids.has(msg_id):
			continue
		if msg_id != "":
			_seen_ids[msg_id] = true

		if str(env_dict.get("event", "")) != "message":
			continue

		var inner_raw: String = str(env_dict.get("message", ""))
		var payload: Variant = JSON.parse_string(inner_raw)
		if typeof(payload) != TYPE_DICTIONARY:
			continue
		_handle_payload(payload)


func _handle_payload(data: Dictionary) -> void:
	var sender: String = str(data.get("sender", ""))
	if sender == "" or sender == client_id:
		return

	if sender == peer_id:
		_peer_silence_timer = 0.0

	var msg_type: String = str(data.get("type", ""))

	# Matchmaking lobby pairing (deterministic host election via client_id > sender)
	if _is_matchmaking:
		if msg_type == "mm_seek":
			if client_id > sender:
				var fresh_code := _generate_room_code(5)
				_publish({
					"type": "mm_pair",
					"target": sender,
					"code": fresh_code,
					"elo": RankManager.elo
				})
				_is_matchmaking = false
				_enter_paired_room(fresh_code, true, sender, int(data.get("elo", RankManager.START_ELO)))
		elif msg_type == "mm_pair":
			if str(data.get("target", "")) == client_id:
				var assigned_code: String = str(data.get("code", ""))
				if assigned_code != "":
					_is_matchmaking = false
					_enter_paired_room(assigned_code, false, sender, int(data.get("elo", RankManager.START_ELO)))
		return

	match msg_type:
		"join_req":
			if is_host:
				if peer_id == "" or peer_id == sender:
					peer_id = sender
					peer_elo = int(data.get("elo", RankManager.START_ELO))
					_peer_silence_timer = 0.0
					var first_connect := not is_connected_to_match
					is_connected_to_match = true
					_publish({
						"type": "join_ack",
						"target": sender,
						"rule": rule_mode,
						"blitz": is_blitz,
						"series": series_target,
						"elo": RankManager.elo
					})
					if first_connect:
						match_ready.emit(my_mark, room_code, rule_mode, is_blitz, series_target, peer_elo)

		"join_ack":
			if not is_host and _waiting_join_accept:
				var target: String = str(data.get("target", ""))
				if target == client_id:
					peer_id = sender
					peer_elo = int(data.get("elo", RankManager.START_ELO))
					rule_mode = str(data.get("rule", "classic"))
					is_blitz = bool(data.get("blitz", false))
					series_target = int(data.get("series", 1))
					_peer_silence_timer = 0.0
					_waiting_join_accept = false
					is_connected_to_match = true
					match_ready.emit(my_mark, room_code, rule_mode, is_blitz, series_target, peer_elo)

		"ping":
			if is_connected_to_match and sender == peer_id:
				_peer_silence_timer = 0.0

		"move":
			if is_connected_to_match and sender == peer_id:
				var seq: int = int(data.get("seq", 0))
				if seq > 0 and seq <= _last_remote_seq:
					return
				if seq > 0:
					_last_remote_seq = seq
				var cell_idx: int = int(data.get("cell", -1))
				var sub_idx: int = int(data.get("sub", -1))
				var mark_str: String = str(data.get("mark", ""))
				if cell_idx >= 0 and cell_idx < 9 and (mark_str == "X" or mark_str == "O"):
					remote_move_received.emit(cell_idx, mark_str, sub_idx)

		"timeout":
			if is_connected_to_match and sender == peer_id:
				var loser: String = str(data.get("loser", ""))
				if loser == "X" or loser == "O":
					remote_timeout_received.emit(loser)

		"rematch_req":
			if is_connected_to_match and sender == peer_id:
				peer_rematch_ready = true
				var starter: String = str(data.get("starter", "X"))
				if not is_host:
					_pending_starter = starter
				if my_rematch_ready:
					var chosen := _pending_starter if is_host else starter
					reset_round_sync()
					rematch_agreed.emit(chosen)
				else:
					rematch_state_changed.emit(my_rematch_ready, peer_rematch_ready)

		"react":
			if is_connected_to_match and sender == peer_id:
				var rid: String = str(data.get("id", ""))
				if rid != "":
					remote_reaction_received.emit(rid)

		"leave":
			if sender == peer_id or (not is_host and peer_id == ""):
				is_connected_to_match = false
				opponent_left.emit()


func _enter_paired_room(code: String, as_host: bool, matched_peer: String, matched_elo: int) -> void:
	_seen_ids.clear()
	room_code = code
	is_host = as_host
	my_mark = "X" if as_host else "O"
	peer_id = matched_peer
	peer_elo = matched_elo
	_waiting_join_accept = not as_host
	_join_retry_timer = 0.25
	_join_timeout_timer = 10.0
	is_connected_to_match = false
	_reset_timers()
	reset_round_sync()
	_start_ws(TOPIC_PREFIX + code, true)


func _publish(body: Dictionary) -> void:
	if _topic == "":
		return
	var packet := body.duplicate()
	packet["sender"] = client_id
	packet["ts"] = Time.get_ticks_msec()

	var req := HTTPRequest.new()
	add_child(req)
	req.timeout = 8.0
	req.request_completed.connect(func(_result: int, _code: int, _headers: PackedStringArray, _body_bytes: PackedByteArray) -> void:
		req.queue_free()
	)
	var url := "%s/%s" % [RELAY_HTTP_BASE, _topic]
	var headers := PackedStringArray(["Content-Type: text/plain; charset=utf-8"])
	var err := req.request(url, headers, HTTPClient.METHOD_POST, JSON.stringify(packet))
	if err != OK:
		req.queue_free()


func _generate_room_code(length: int) -> String:
	var out := ""
	for i in range(length):
		out += CODE_CHARS[randi() % CODE_CHARS.length()]
	return out


func _generate_random_id(length: int) -> String:
	var chars := "abcdefghijklmnopqrstuvwxyz0123456789"
	var out := ""
	for i in range(length):
		out += chars[randi() % chars.length()]
	return out
