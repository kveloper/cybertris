extends Node2D

const BG := preload("res://assets/bg.png")
const LOGO := preload("res://assets/title.png")
const BLOCK := preload("res://assets/block.png")
const FONT := preload("res://assets/font.ttf")
const Game := preload("res://game.gd")
const CYAN := Color("42faff")
const PINK := Color("ff3eac")
const GOLD := Color("ffe16a")
const WHITE := Color("ecfaff")
const MUTED := Color("a2bbd7")
const INK := Color("04091c")
const COLORS := [Color("24faff"), Color("ffdc3b"), Color("42fe9d"), Color("ff427d"),
	Color("c076ff"), Color("538aff"), Color("ff8c3e")]
const ORIGIN := Vector2(480, 40)
const TILE := 32
const PAUSE_RECT := Rect2(848, 567, 250, 52)
const ICONS := {
	"Start Game": ["110000000","111100000","111111000","111111110","111111111","111111110","111111000","111100000","110000000"],
	"Settings": ["000111000","010111010","111111111","011000110","111000111","011000110","111111111","010111010","000111000"],
	"Credits": ["000111000","001111100","001111100","001111100","000111000","000000000","011111110","111111111","111111111"],
	"Exit": ["000010000","010010010","110010011","100010001","100010001","100000001","110000011","011000110","001111100"],
	"Best": ["011111110","110111011","110111011","011111110","001111100","000111000","000010000","000111000","001111100"],
	"Pause": ["11100111","11100111","11100111","11100111","11100111","11100111","11100111","11100111"]
}

var ui
var time := 0.0
var light := GradientTexture2D.new()


func _ready() -> void:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0, 0.22, 0.6, 1])
	ramp.colors = PackedColorArray([Color.WHITE, Color(1,1,1,0.6), Color(1,1,1,0.16), Color(1,1,1,0)])
	light.gradient = ramp
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(0.5, 0.5)
	light.fill_to = Vector2(1, 0.5)
	light.width = 192
	light.height = 192


func glow(at: Vector2, radius: Vector2, color: Color) -> void:
	draw_texture_rect(light, Rect2(at - radius, radius * 2), false, color)


const KOREAN := {
	"START GAME": "게임 시작", "SETTINGS": "설정", "CREDITS": "만든 사람들", "EXIT": "종료",
	"RESUME": "계속하기", "MAIN MENU": "메인 메뉴", "PLAY AGAIN": "다시 하기",
	"CONTROLS": "조작법", "DISPLAY": "화면", "SOUND": "소리", "BACK": "뒤로",
	"RESET KEYS": "기본 키로 복원", "Press a key": "키를 누르세요",
	"Fullscreen": "전체 화면", "Screen shake": "화면 흔들림", "Ghost piece": "착지 위치 표시",
	"BGM": "배경 음악", "BGM volume": "배경 음악 음량", "SFX volume": "효과음 음량",
	"First track": "첫 곡", "Auto": "자동", "On": "켜짐", "Off": "꺼짐",
	"Move left": "왼쪽 이동", "Move right": "오른쪽 이동", "Soft drop": "빠르게 내리기",
	"Rotate CW": "시계 방향", "Rotate CCW": "반시계 방향", "Hard drop": "즉시 낙하",
	"Hold": "보관", "Pause": "일시 정지",
	"LEFT": "왼쪽", "RIGHT": "오른쪽", "DOWN": "아래", "CW": "시계 방향",
	"CCW": "반시계 방향", "DROP": "낙하", "HOLD": "보관", "LOCKED": "잠김", "EMPTY": "비어 있음",
	"NEXT": "다음", "SCORE": "점수", "HIGH SCORE": "최고 점수", "LEVEL": "레벨", "LINES": "지운 줄",
	"PAUSE": "일시 정지", "PAUSED": "일시 정지", "GAME OVER": "게임 종료",
	"NEW HIGH SCORE": "최고 기록 경신", "FINAL SCORE": "최종 점수",
	"LEVEL %02d     LINES %03d": "레벨 %02d     지운 줄 %03d",
	"CREATED BY": "제작", "MUSIC BY": "음악",
	"Hit": "한 줄", "Dual": "두 줄", "Triple": "세 줄", "Cybertris": "사이버트리스",
	"[UP/DOWN]  Navigate     [ENTER]  Select": "[위/아래]  이동     [Enter]  선택",
	"[UP/DOWN]  Navigate     [ENTER]  Select     [ESC]  Back": "[위/아래]  이동     [Enter]  선택     [Esc]  뒤로",
	"[LEFT/RIGHT]  Change     [ESC]  Back": "[왼쪽/오른쪽]  변경     [Esc]  뒤로",
	"[ESC]  Cancel": "[Esc]  취소", "[ENTER]  Rebind     [ESC]  Back": "[Enter]  키 변경     [Esc]  뒤로",
	"[ESC]  Back": "[Esc]  뒤로"
}


func localize(text: String) -> String:
	return KOREAN.get(text, text) if ui.language == "ko" else text


func label(s: String, pos: Vector2, size: int, color := WHITE, align := 0, limit := 0, outline := 0) -> void:
	s = localize(s)
	var width := FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if limit > 0 and width > limit:
		size = floori(size * limit / width)
		width = FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var baseline := (pos + Vector2(width * (align - 1) / 2, (FONT.get_ascent(size) - FONT.get_descent(size)) / 2)).round()
	if outline:
		draw_string_outline(FONT, baseline, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(INK, color.a))
	draw_string(FONT, baseline, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func icon(id: String, at: Vector2, color: Color, unit := 2.0) -> void:
	var pixels: Array = ICONS[id]
	var start := (at - Vector2(pixels[0].length(), pixels.size()) * unit / 2).round()
	for y in pixels.size():
		for x in pixels[y].length():
			if pixels[y][x] == "1":
				draw_rect(Rect2(start + Vector2(x,y) * unit, Vector2.ONE * unit), color)


func plate(rect: Rect2, fill: Color, edge: Color, cut := 12, stroke := 1.5) -> void:
	var a := rect.position
	var b := rect.end
	var pts := PackedVector2Array([a + Vector2(cut,0), Vector2(b.x,a.y),
		b - Vector2(0,cut), b - Vector2(cut,0), Vector2(a.x,b.y), a + Vector2(0,cut)])
	draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	draw_polyline(pts, edge, stroke, true)


func panel(rect: Rect2, tint := CYAN) -> void:
	plate(rect.grow(4), Color(INK,0.85), Color(tint,0.18), 18)
	plate(rect, Color("060d24ee"), Color(tint,0.56), 16)
	var a := rect.position
	var b := rect.end
	draw_line(a + Vector2(18,0), a + Vector2(84,0), tint, 3)
	draw_line(b - Vector2(48,0), b - Vector2(18,0), tint, 3)
	for i in 3:
		var p := Vector2(b.x - 18 - i * 8, a.y + 12)
		draw_line(p, p + Vector2(-5,9), Color(tint,0.64), 4, true)


func chevron(at: Vector2, facing: int, color: Color, radius := 6) -> void:
	draw_polyline(PackedVector2Array([at + Vector2(-facing * radius * 0.5, -radius),
		at + Vector2(facing * radius * 0.5, 0), at + Vector2(-facing * radius * 0.5, radius)]), color, 3, true)


func backdrop() -> void:
	draw_texture_rect(BG, Rect2(-25,-15,1330,750), false)
	draw_rect(Rect2(-30,-30,1340,780), Color(0.005,0.012,0.07,0.50 if ui.in_run else 0.24))
	if not ui.in_run:
		glow(Vector2(640,352), Vector2(690,680), Color("01031be6"))
	for i in 94:
		var speed := 0.6 + (i % 5) * 0.3
		var x := fposmod(i * 175.23 - time * 23 * speed, 1380) - 50
		var y := fposmod(i * 62.35 + time * 158 * speed, 810) - 46
		var tint := CYAN if i % 3 else PINK
		draw_line(Vector2(x,y), Vector2(x - 2 * speed,y + 14 * speed), Color(tint,0.18), 1, true)
		if i % 4 == 0:
			glow(Vector2(x,y), Vector2(6,8), Color(tint,0.65))
			draw_rect(Rect2(x,y,2,3), WHITE)
	for i in 720 / 4:
		draw_line(Vector2(-24,i*4), Vector2(1304,i*4), Color(0,0,0,0.075), 1)


func footer() -> void:
	var silent: bool = ui.muted or ui.volume == 0
	for i in 5:
		var h := 3 if silent else roundi(11 + 7 * sin(time * (6 + i) + i * 2.1))
		draw_rect(Rect2(37 + i * 5, 687 - h / 2.0, 3, h), MUTED if silent else CYAN)
	label(ui.TRACKS[ui.track], Vector2(74,687), 18, WHITE, 1, 320, 4)


func tile(pos: Vector2, id: int, size := TILE, active := false) -> void:
	var tint: Color = COLORS[id]
	var rect := Rect2(pos + Vector2.ONE, Vector2.ONE * (size - 2))
	if active:
		glow(rect.get_center(), Vector2.ONE * size * 1.25, Color(tint,0.35))
	draw_texture_rect(BLOCK, rect, false, tint * Color(1.48,1.48,1.48))
	draw_rect(rect, Color(tint,0.95 if active else 0.72), false, 1.6)
	draw_line(rect.position + Vector2(2,2), rect.position + Vector2(size-5,2),
		Color(tint.lightened(0.65),0.8), 1.3)
