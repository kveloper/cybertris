extends RefCounted

signal moved
signal rotated
signal held
signal landed(cells: Array[Vector2i], distance: int)
signal cleared(rows: Array[int], points: int)
signal topped_out

const WIDTH := 10
const HEIGHT := 20
const EMPTY := -1
const GRAVITY := [48, 43, 38, 33, 28, 23, 18, 13, 8, 6, 5, 5, 5, 4, 4, 4,
	3, 3, 3, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1]
const REWARD := [0, 40, 100, 300, 1200]
const MAX_ADJUSTMENTS := 15
# Milliseconds for level 19 and below, then 20 through 30 and above.
const LOCK_MS := [500, 450, 400, 350, 300, 250, 200, 190, 180, 170, 160, 150]
const I := 0
const O := 1
const S := 2
const Z := 3
# Each offset is relative to the piece's pivot, in screen coordinates.
const SHAPES := [
	[Vector2i(-2,0), Vector2i(-1,0), Vector2i.ZERO, Vector2i(1,0)],
	[Vector2i(-1,0), Vector2i.ZERO, Vector2i(-1,1), Vector2i(0,1)],
	[Vector2i.ZERO, Vector2i(1,0), Vector2i(-1,1), Vector2i(0,1)],
	[Vector2i(-1,0), Vector2i.ZERO, Vector2i(0,1), Vector2i(1,1)],
	[Vector2i(-1,0), Vector2i.ZERO, Vector2i(1,0), Vector2i(0,1)],
	[Vector2i(-1,0), Vector2i.ZERO, Vector2i(1,0), Vector2i(1,1)],
	[Vector2i(-1,0), Vector2i.ZERO, Vector2i(1,0), Vector2i(-1,1)]
]

var board: Array[Array] = []
var piece: int
var preview: int
var reserve := EMPTY
var hold_used := false
var pivot: Vector2i
var rotation: int
var score := 0
var lines := 0
var level := 0
var over := false
var delay := 0
var clearing: Array[int] = []
var gravity_tick := 0
var lock_ticks := 0
var adjustments := 0
var contact_y := -1
var soft_rows := 0
var direction := 0
var repeat_in := 0
var rng := RandomNumberGenerator.new()


static func empty_row() -> Array:
	var row := []
	row.resize(WIDTH)
	row.fill(EMPTY)
	return row


func start() -> void:
	board.clear()
	for y in HEIGHT:
		board.append(empty_row())
	score = 0
	lines = 0
	level = 0
	delay = 0
	clearing.clear()
	over = false
	reserve = EMPTY
	preview = rng.randi_range(0, 6)
	_spawn()


func _spawn() -> void:
	hold_used = false
	_take_next()


func _take_next() -> void:
	var next := preview
	# A duplicate or the unused eighth roll gets one unrestricted reroll.
	preview = rng.randi_range(0, 7)
	if preview == 7 or preview == next:
		preview = rng.randi_range(0, 6)
	_activate(next)


func _activate(id: int) -> void:
	piece = id
	pivot = Vector2i(5, 0)
	rotation = 0
	gravity_tick = 0
	_reset_contact()
	soft_rows = 0
	direction = 0
	repeat_in = 0
	if not fits(pivot, rotation):
		over = true
		topped_out.emit()


func can_hold() -> bool:
	return not hold_used and not over and delay == 0


func hold() -> void:
	if not can_hold():
		return
	hold_used = true
	var incoming := reserve
	reserve = piece
	if incoming == EMPTY:
		_take_next()
	else:
		_activate(incoming)
	if not over:
		held.emit()


static func cells(id: int, center: Vector2i, angle: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if id == O:
		angle = 0
	elif id == I or id == S or id == Z:
		angle %= 2
	for offset: Vector2i in SHAPES[id]:
		for turn in angle:
			offset = Vector2i(-offset.y, offset.x)
		result.append(center + offset)
	return result


func fits(at: Vector2i, angle: int) -> bool:
	for p in cells(piece, at, angle):
		if p.x < 0 or p.x >= WIDTH or p.y >= HEIGHT:
			return false
		if p.y >= 0 and board[p.y][p.x] != EMPTY:
			return false
	return true


func distance_to_floor() -> int:
	var distance := 0
	while fits(pivot + Vector2i(0, distance + 1), rotation):
		distance += 1
	return distance


func lock_delay_ticks() -> int:
	var ms: int = LOCK_MS[clampi(level - 19, 0, LOCK_MS.size() - 1)]
	return ceili(ms * 60.0 / 1000.0)


func _reset_contact() -> void:
	lock_ticks = 0
	adjustments = 0
	contact_y = -1


func _grounded() -> bool:
	return not fits(pivot + Vector2i.DOWN, rotation)


func _adjust(candidate: Vector2i, angle: int) -> void:
	# Count successful inputs even if the previous one lifted us off the stack.
	if _grounded():
		contact_y = maxi(contact_y, pivot.y)
	if contact_y >= 0:
		adjustments += 1
		lock_ticks = 0
	var turning := angle != rotation
	pivot = candidate
	rotation = angle
	if turning:
		rotated.emit()
	else:
		moved.emit()
	if adjustments >= MAX_ADJUSTMENTS and _grounded():
		_lock(-1)


func turn(step: int) -> void:
	if delay > 0 or over:
		return
	var angle := posmod(rotation + step, 4)
	# Push only the overhanging columns inside the well. Never jump over the stack.
	var candidate := pivot
	for cell in cells(piece, pivot, angle):
		if cell.x < 0:
			candidate.x = maxi(candidate.x, pivot.x - cell.x)
		elif cell.x >= WIDTH:
			candidate.x = mini(candidate.x, pivot.x + WIDTH - 1 - cell.x)
	if not fits(candidate, angle):
		# A flat piece (notably I) may need one row of clearance to stand up.
		# Only lift when the new bottom row is what blocks the rotation.
		if not _grounded():
			return
		for cell in cells(piece, candidate, angle):
			if cell.y <= pivot.y and cell.y >= 0 and board[cell.y][cell.x] != EMPTY:
				return
		candidate.y -= 1
		if not fits(candidate, angle):
			return
	_adjust(candidate, angle)


func slide(step: int) -> void:
	direction = step
	repeat_in = 16
	if delay == 0 and not over:
		_step_sideways()


func _step_sideways() -> void:
	var candidate := pivot + Vector2i(direction, 0)
	if direction != 0 and fits(candidate, rotation):
		_adjust(candidate, rotation)


func hard_drop() -> void:
	if delay > 0 or over:
		return
	var travel := distance_to_floor()
	pivot.y += travel
	score += travel * 2
	_lock(travel)


# One fixed 60 Hz step. Animation and refresh rate never determine gravity.
func tick(horizontal: int, soft: bool) -> void:
	if over:
		return
	if delay > 0:
		delay -= 1
		if delay == 0:
			for y in clearing:
				board.remove_at(y)
				board.push_front(empty_row())
			clearing.clear()
			_spawn()
		return
	if horizontal != direction:
		slide(horizontal)
	elif direction != 0:
		repeat_in -= 1
		if repeat_in <= 0:
			repeat_in = 6
			_step_sideways()
	# Auto-repeat may have used the last adjustment and locked this piece.
	if delay > 0 or over:
		return
	if _grounded():
		contact_y = maxi(contact_y, pivot.y)
		lock_ticks += 1
		if lock_ticks >= lock_delay_ticks():
			_lock(-1)
		return
	if not soft:
		soft_rows = 0
	var interval: int = GRAVITY[mini(level, GRAVITY.size() - 1)]
	gravity_tick += 1
	if gravity_tick < (mini(2, interval) if soft else interval):
		return
	gravity_tick = 0
	pivot.y += 1
	if soft:
		soft_rows += 1
	if contact_y >= 0 and pivot.y > contact_y:
		_reset_contact()
	elif adjustments >= MAX_ADJUSTMENTS and _grounded():
		_lock(-1)


func _lock(distance: int) -> void:
	var locked := cells(piece, pivot, rotation)
	for p in locked:
		if p.y < 0:
			over = true
			topped_out.emit()
			return
	for p in locked:
		board[p.y][p.x] = piece
	score += soft_rows
	delay = 10 + 2 * clampi(floori((20 - pivot.y) / 4.0), 0, 4)
	landed.emit(locked, distance)
	for y in HEIGHT:
		if not board[y].has(EMPTY):
			clearing.append(y)
	var count := clearing.size()
	if count:
		lines += count
		level = floori(lines / 10.0)
		var points: int = REWARD[count] * (level + 1)
		score += points
		delay += 18 + count * 3
		cleared.emit(clearing.duplicate(), points)
