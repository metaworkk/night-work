extends Node2D

# ── 던전 그리드 상수 ───────────────────────────────────────
const GCOLS := 4          # 열 수
const GROWS := 3          # 행 수
const CELL  := 320        # 셀 크기 (px)
const WALL  := 44         # 벽 두께 (px)
const CORR  := 88         # 복도 폭  (px)

const MAP_W := GCOLS * CELL   # 1280
const MAP_H := GROWS * CELL   # 960

# 하위 호환 별칭
const ROOM_W := MAP_W
const ROOM_H := MAP_H
const WALL_T := WALL

# ── 씬 프리로드 ───────────────────────────────────────────
const PlayerScene       := preload("res://scenes/game/player.tscn")
const HudScene          := preload("res://scenes/ui/hud.tscn")
const VignetteShader    := preload("res://assets/shaders/vignette.gdshader")
const WeaponPickupScene := preload("res://scenes/game/weapon_pickup.tscn")
const GuardScene        := preload("res://scenes/game/enemy/guard.tscn")

# ── 런타임 상태 ───────────────────────────────────────────
var _enemies_alive := 0
var _cleared       := false
var _player: Node  = null

var _vignette_mat:  ShaderMaterial = null
var _death_overlay: ColorRect      = null
var _death_label:   Label          = null
var _clear_label:   Label          = null
var _flicker_rect:  ColorRect      = null

# ── 던전 데이터 ───────────────────────────────────────────
var _active:       Dictionary = {}  # Vector2i → true
var _conns:        Dictionary = {}  # "ax,ay>bx,by" → true
var _active_list:  Array[Vector2i] = []  # [Vector2i, ...]
var _player_spawn: Vector2    = Vector2.ZERO


func _process(_delta: float) -> void:
	if is_instance_valid(_flicker_rect):
		var t := Time.get_ticks_msec() * 0.001
		var v: float = 0.26 + sin(t * 3.1) * 0.07 + sin(t * 7.6) * 0.04 + randf() * 0.025
		_flicker_rect.color = Color(0.38, 0.0, 0.03, clampf(v, 0.10, 0.42))


# ══════════════════════════════════════════════════════════
#  던전 생성
# ══════════════════════════════════════════════════════════

func _gen_dungeon() -> void:
	_active      = {}
	_conns       = {}
	_active_list.clear()

	# DFS로 연결 트리 생성 (모든 셀 방문)
	var visited := {}
	_dfs(Vector2i(randi() % GCOLS, 0), visited)
	_active_list.assign(_active.keys())

	# 추가 루프 연결 (~25% 확률)
	var loop_dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1)]
	for c: Vector2i in _active_list:
		for d: Vector2i in loop_dirs:
			var nb: Vector2i = c + d
			if nb.x >= GCOLS or nb.y >= GROWS:
				continue
			if _active.has(nb) and not _conn(c, nb) and randf() < 0.25:
				_link(c, nb)

	# 플레이어 스폰: 가장 아래 행 셀 중 하나
	var bottoms: Array[Vector2i] = []
	for c: Vector2i in _active_list:
		if c.y == GROWS - 1:
			bottoms.append(c)
	if bottoms.is_empty():
		bottoms.assign(_active_list)
	var sc: Vector2i = bottoms[randi() % bottoms.size()]
	_player_spawn = Vector2(sc.x * CELL + CELL / 2.0, sc.y * CELL + CELL - WALL - 28.0)


func _dfs(c: Vector2i, visited: Dictionary) -> void:
	visited[c] = true
	_active[c]  = true
	var dirs: Array[Vector2i] = [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)]
	for i: int in range(3, 0, -1):
		var j: int = randi() % (i + 1)
		var tmp: Vector2i = dirs[i]
		dirs[i] = dirs[j]
		dirs[j] = tmp
	for d: Vector2i in dirs:
		var nb: Vector2i = c + d
		if nb.x < 0 or nb.x >= GCOLS or nb.y < 0 or nb.y >= GROWS:
			continue
		if visited.has(nb):
			continue
		_link(c, nb)
		_dfs(nb, visited)


func _link(a: Vector2i, b: Vector2i) -> void:
	_conns["%d,%d>%d,%d" % [a.x, a.y, b.x, b.y]] = true
	_conns["%d,%d>%d,%d" % [b.x, b.y, a.x, a.y]] = true


func _conn(a: Vector2i, b: Vector2i) -> bool:
	return _conns.has("%d,%d>%d,%d" % [a.x, a.y, b.x, b.y])


func _shuffle(arr: Array) -> void:
	for i: int in range(arr.size() - 1, 0, -1):
		var j: int = randi() % (i + 1)
		var tmp: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


# ══════════════════════════════════════════════════════════
#  던전 빌드 (시각 + 물리)
# ══════════════════════════════════════════════════════════

func _build_dungeon() -> void:
	# 어두운 배경 (복도/공백)
	var bg := ColorRect.new()
	bg.color        = Color(0.04, 0.04, 0.04)
	bg.size         = Vector2(MAP_W, MAP_H)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# 활성 셀 바닥 시각화
	for c: Vector2i in _active_list:
		var cx := c.x * CELL
		var cy := c.y * CELL
		var fl := ColorRect.new()
		fl.color        = Color(0.10, 0.09, 0.08)
		fl.position     = Vector2(cx + WALL, cy + WALL)
		fl.size         = Vector2(CELL - 2 * WALL, CELL - 2 * WALL)
		fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(fl)
		# 복도 바닥
		var corr_dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1)]
		for d: Vector2i in corr_dirs:
			if not _conn(c, c + d):
				continue
			var cr := ColorRect.new()
			cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cr.color = Color(0.07, 0.07, 0.07)
			if d.x == 1:
				cr.position = Vector2(cx + CELL - WALL, cy + (CELL - CORR) / 2.0)
				cr.size     = Vector2(WALL * 2, CORR)
			else:
				cr.position = Vector2(cx + (CELL - CORR) / 2.0, cy + CELL - WALL)
				cr.size     = Vector2(CORR, WALL * 2)
			add_child(cr)

	# 벽 건설
	for row in GROWS:
		for col in GCOLS:
			var c := Vector2i(col, row)
			if not _active.has(c):
				_make_wall(Vector2(col * CELL + CELL * 0.5, row * CELL + CELL * 0.5),
						   Vector2(CELL, CELL))
			else:
				_build_cell_walls(c)


func _build_cell_walls(c: Vector2i) -> void:
	var cx    := c.x * CELL
	var cy    := c.y * CELL
	var hw    := WALL  * 0.5
	var hr    := CELL  * 0.5
	var side  := float(CELL - 2 * WALL)          # 측면 벽 길이 (모서리 제외)
	var pw    := (CELL - CORR) * 0.5             # 복도 있는 벽의 한쪽 조각 너비
	var gp    := (side - CORR) * 0.5             # 측면 복도 조각 높이

	# ── TOP (전폭) ──────────────────────────────────────
	var up := Vector2i(c.x, c.y - 1)
	if not _conn(c, up):
		_make_wall(Vector2(cx + hr, cy + hw), Vector2(CELL, WALL))
	else:
		_make_wall(Vector2(cx + pw * 0.5, cy + hw), Vector2(pw, WALL))
		_make_wall(Vector2(cx + CELL - pw * 0.5, cy + hw), Vector2(pw, WALL))

	# ── BOTTOM (전폭) ────────────────────────────────────
	var dn := Vector2i(c.x, c.y + 1)
	if not _conn(c, dn):
		_make_wall(Vector2(cx + hr, cy + CELL - hw), Vector2(CELL, WALL))
	else:
		_make_wall(Vector2(cx + pw * 0.5, cy + CELL - hw), Vector2(pw, WALL))
		_make_wall(Vector2(cx + CELL - pw * 0.5, cy + CELL - hw), Vector2(pw, WALL))

	# ── LEFT (모서리 제외) ───────────────────────────────
	var lt := Vector2i(c.x - 1, c.y)
	if not _conn(c, lt):
		_make_wall(Vector2(cx + hw, cy + WALL + side * 0.5), Vector2(WALL, side))
	elif gp > 0:
		_make_wall(Vector2(cx + hw, cy + WALL + gp * 0.5), Vector2(WALL, gp))
		_make_wall(Vector2(cx + hw, cy + CELL - WALL - gp * 0.5), Vector2(WALL, gp))

	# ── RIGHT (모서리 제외) ──────────────────────────────
	var rt := Vector2i(c.x + 1, c.y)
	if not _conn(c, rt):
		_make_wall(Vector2(cx + CELL - hw, cy + WALL + side * 0.5), Vector2(WALL, side))
	elif gp > 0:
		_make_wall(Vector2(cx + CELL - hw, cy + WALL + gp * 0.5), Vector2(WALL, gp))
		_make_wall(Vector2(cx + CELL - hw, cy + CELL - WALL - gp * 0.5), Vector2(WALL, gp))


func _make_wall(center: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = center
	add_child(body)
	var col   := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	col.shape  = shape
	body.add_child(col)
	var vis := ColorRect.new()
	vis.color        = Color(0.22, 0.22, 0.22)
	vis.size         = size
	vis.position     = -size * 0.5
	vis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(vis)


# ══════════════════════════════════════════════════════════
#  스폰 헬퍼
# ══════════════════════════════════════════════════════════

func _place_guards(count: int) -> void:
	var spawn_cell := Vector2i(
		int(_player_spawn.x) / CELL,
		int(_player_spawn.y) / CELL
	)
	var rooms: Array[Vector2i] = _active_list.duplicate()
	_shuffle(rooms)
	var inner := CELL - 2 * WALL
	var placed := 0

	while placed < count:
		for c: Vector2i in rooms:
			if placed >= count:
				break
			if c == spawn_cell:
				continue
			var guard: CharacterBody2D = GuardScene.instantiate()
			guard.position = Vector2(
				c.x * CELL + WALL + randf_range(24, inner - 24),
				c.y * CELL + WALL + randf_range(24, inner - 24)
			)
			guard.died.connect(_on_enemy_died)
			add_child(guard)
			_enemies_alive += 1
			placed += 1
		# 다 돌았으나 아직 부족하면 spawn_cell 포함해서 채움
		if placed < count:
			var c := spawn_cell
			var guard: CharacterBody2D = GuardScene.instantiate()
			guard.position = Vector2(
				c.x * CELL + WALL + randf_range(24, inner - 24),
				c.y * CELL + WALL + randf_range(24, inner - 24)
			)
			guard.died.connect(_on_enemy_died)
			add_child(guard)
			_enemies_alive += 1
			placed += 1


func _spawn_weapon_pickup(pos: Vector2, scene: PackedScene, melee: bool) -> void:
	var p: Area2D = WeaponPickupScene.instantiate()
	p.weapon_scene = scene
	p.is_melee     = melee
	p.position     = pos
	add_child(p)


func _random_room_pos(exclude: Vector2i = Vector2i(-1, -1)) -> Vector2:
	var rooms: Array[Vector2i] = _active_list.duplicate()
	_shuffle(rooms)
	for c: Vector2i in rooms:
		if c == exclude:
			continue
		var inner := CELL - 2 * WALL
		return Vector2(
			c.x * CELL + WALL + randf_range(20, inner - 20),
			c.y * CELL + WALL + randf_range(20, inner - 20)
		)
	return _player_spawn + Vector2(60, 0)


func _spawn_player(spawn_pos: Vector2) -> void:
	_player = PlayerScene.instantiate()
	_player.position = spawn_pos
	_player.died.connect(_on_player_died)
	_player.hp_changed.connect(_on_player_hp_changed)
	add_child(_player)
	var cam := Camera2D.new()
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed   = 7.0
	cam.limit_left   = 0
	cam.limit_top    = 0
	cam.limit_right  = MAP_W
	cam.limit_bottom = MAP_H
	_player.add_child(cam)


# ══════════════════════════════════════════════════════════
#  UI 셋업
# ══════════════════════════════════════════════════════════

func _setup_ui() -> void:
	var hud: CanvasLayer = HudScene.instantiate()
	add_child(hud)
	hud.link_player(_player)

	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)

	_vignette_mat        = ShaderMaterial.new()
	_vignette_mat.shader = VignetteShader
	var vr := ColorRect.new()
	vr.material     = _vignette_mat
	vr.set_anchors_preset(Control.PRESET_FULL_RECT)
	vr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(vr)

	_death_overlay = ColorRect.new()
	_death_overlay.color        = Color(0, 0, 0, 0)
	_death_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_death_overlay)

	_death_label = _make_overlay_label("YOU DIED", 52, Color(0.75, 0.1, 0.1))
	layer.add_child(_death_label)
	_clear_label = _make_overlay_label("", 36, Color.WHITE)
	layer.add_child(_clear_label)

	# 붉은 깜빡이는 조명
	var light_layer := CanvasLayer.new()
	light_layer.layer = 4
	add_child(light_layer)
	_flicker_rect = ColorRect.new()
	_flicker_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flicker_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flicker_rect.color = Color(0.38, 0.0, 0.03, 0.26)
	light_layer.add_child(_flicker_rect)


func _make_overlay_label(text: String, size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	lbl.visible = false
	return lbl


# ══════════════════════════════════════════════════════════
#  이벤트
# ══════════════════════════════════════════════════════════

func _on_player_hp_changed(new_hp: int) -> void:
	if new_hp <= 0 or not is_instance_valid(_death_overlay):
		return
	_death_overlay.color = Color(0.85, 0.0, 0.0, 0.50)
	var tween := create_tween()
	tween.tween_property(_death_overlay, "color", Color(0, 0, 0, 0), 0.65)


func _on_player_died() -> void:
	if _cleared:
		return
	_vignette_mat.set_shader_parameter("intensity", 0.85)
	await get_tree().create_timer(0.2, true, false, true).timeout
	Engine.time_scale = 0.1
	_death_overlay.color = Color(0, 0, 0, 0.78)
	_death_label.visible = true
	await get_tree().create_timer(1.4, true, false, true).timeout
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()


func _on_enemy_died() -> void:
	_enemies_alive = maxi(_enemies_alive - 1, 0)
	if _enemies_alive == 0:
		_on_room_cleared()


func _on_room_cleared() -> void:
	pass
