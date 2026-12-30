extends "res://art.gd"

const CALLS := ["", "Hit", "Dual", "Triple", "Cybertris"]
const FLASH := [WHITE, CYAN, GOLD, PINK, CYAN]
var rows: Array[int] = []
var reward := 0
var clear_time := 2.0
var over_time := 2.0
var drop_time := 2.0
var drop_cells: Array[Vector2i] = []
var trail := 0
var shake_power := 0.0
var sparks: Array[Dictionary] = []
var random := RandomNumberGenerator.new()


func reset() -> void:
	sparks.clear()
	rows.clear()
	shake_power = 0
	drop_time = 2
	clear_time = 2
	over_time = 2


func _spray(at: Vector2, count: int, power: float, tint: Color) -> void:
	for i in count:
		var v := Vector2.from_angle(random.randf_range(-PI, PI)) * random.randf_range(65, power)
		sparks.append({
			"at": at, "v": v * Vector2(1.22,0.8) - Vector2(0,65),
			"tint": WHITE if i % 6 == 0 else tint,
			"life": random.randf_range(0.22,0.76), "age": 0.0, "width": random.randf_range(1,4)
		})


func impact(locked: Array[Vector2i], distance: int) -> void:
	drop_cells = locked
	drop_time = 0
	trail = maxi(distance, 0)
	if distance >= 0:
		shake_power = 8 + minf(distance * 0.24, 5)
		for p in locked:
			_spray(ORIGIN + Vector2(p) * TILE + Vector2(16,28), 8, 240, COLORS[ui.game.piece])


func burst(lines: Array[int], points: int) -> void:
	rows = lines
	reward = points
	clear_time = 0
	var n := rows.size()
	shake_power = 9 + n * 4
	for y in rows:
		for x in Game.WIDTH:
			var tint: Color = COLORS[x % 7] if n == 4 else FLASH[n]
			_spray(ORIGIN + Vector2(x + 0.5, y + 0.5) * TILE, 4 + 2 * n, 240 + n * 125, tint)


func end_run() -> void:
	over_time = 0
	shake_power = 24
	for y in 20:
		for x in 10:
			if ui.game.board[y][x] != Game.EMPTY:
				_spray(ORIGIN + Vector2(x+0.5, y+0.5) * TILE, 2, 415, PINK)


func _process(delta: float) -> void:
	time += delta
	if ui.mode in ["play", "over"]:
		clear_time += delta
		over_time += delta
		drop_time += delta
		shake_power *= exp(-delta * 9.0)
		for i in range(sparks.size() - 1, -1, -1):
			var s := sparks[i]
			s.age += delta
			if s.age >= s.life:
				sparks.remove_at(i)
			else:
				s.at += s.v * delta
				s.v.y += 410 * delta
				s.v *= exp(-delta * 1.7)
	queue_redraw()


func shake_offset() -> Vector2:
	if shake_power < 0.1 or ui.mode not in ["play", "over"]:
		return Vector2.ZERO
	return (Vector2(random.randf_range(-0.8,0.8), random.randf_range(-1,1)) * shake_power * ui.shake * 0.01).round()


func effects() -> void:
	if drop_time < 0.19:
		var fade := pow(1 - drop_time / 0.19, 2)
		for cell in drop_cells:
			var at := ORIGIN + Vector2(cell) * TILE
			draw_rect(Rect2(at, Vector2.ONE*TILE), Color(WHITE, fade * 0.65))
			if trail > 0:
				var rise := minf(trail * TILE, at.y - ORIGIN.y)
				draw_rect(Rect2(at - Vector2(0,rise), Vector2(TILE,rise)), Color(CYAN,0.2 * fade))
				draw_line(at, at - Vector2(0,rise), Color(WHITE,0.7 * fade), 2)
	for s in sparks:
		var color := Color(s.tint, 1 - s.age / s.life)
		draw_line(s.at, s.at - s.v * 0.032, color, s.width, true)
		glow(s.at, Vector2.ONE * s.width * 3, Color(color,color.a * 0.5))
	if over_time < 0.65:
		draw_rect(Rect2(-30,-30,1340,780), Color(PINK,0.38 * exp(-over_time * 9)))
		var y := 680 - 640 * over_time / 0.65
		draw_rect(Rect2(480,y,320,680-y), Color(INK,0.88))
		glow(Vector2(640,y), Vector2(300,58), PINK)
		draw_line(Vector2(480,y), Vector2(800,y), WHITE, 4)
	if not rows.is_empty() and clear_time < 1.18:
		_draw_clear()


func _draw_clear() -> void:
	var n := rows.size()
	var tint: Color = FLASH[n]
	var t := clear_time
	var center := Vector2(640, ORIGIN.y + (rows[0] + rows[-1] + 1) * 16)
	if t < 0.54:
		var fade := pow(1.0 - t / 0.54, 2)
		for row in rows:
			var at := Vector2(640, ORIGIN.y + row * TILE + 16)
			var radius := 162 + t * (430 + 180 * n)
			glow(at, Vector2(radius * 1.8, 80), Color(tint,fade))
			draw_rect(Rect2(at - Vector2(160,16), Vector2(320,32)), Color(WHITE, fade))
			draw_line(at - Vector2(radius,0), at + Vector2(radius,0), Color(WHITE,fade), 2 + 13 * fade)
		for i in n:
			var r := (t * 720 - i * 38)
			if r > 0:
				draw_arc(center, r, 0, TAU, 80, Color(tint if i%2 == 0 else PINK, fade), 2 + 5 * fade, true)
		if n >= 3:
			for i in 18 * n:
				var v := Vector2.from_angle(i * TAU / (18 * n))
				var start := center + v * (65 + 490 * t + (i * 47) % 103)
				draw_line(start, start + v * (28 + (i * 13) % 149), Color(CYAN if i % 2 else PINK,fade), 2, true)
	var alpha := clampf((0.78 + n * 0.1 - t) * 3.5, 0, 1)
	var pos := Vector2(640, clampf(center.y - 90,225,465) - t * 52)
	var pop := 1.0 + exp(-t*13) * 0.43
	glow(pos, Vector2(325,120), Color(INK,alpha))
	glow(pos, Vector2(195,50), Color(tint,alpha * 0.5))
	if n == 4:
		var size := Vector2(550,550/3.0) * pop
		draw_texture_rect(LOGO, Rect2(pos - size/2, size), false, Color(WHITE,alpha))
	else:
		var size := roundi((53 + 13 * n) * pop)
		var offset := 3 + 11 * exp(-t * 8)
		label(CALLS[n],pos + Vector2(offset,5),size,Color(PINK,alpha),0,0,10)
		label(CALLS[n],pos - Vector2(offset,1),size,Color(tint,alpha))
		label(CALLS[n],pos,size,Color(WHITE,alpha),0,0,3)
	label("+%d" % reward, pos + Vector2(0,95 if n == 4 else 60),34,Color(GOLD,alpha),0,0,6)
