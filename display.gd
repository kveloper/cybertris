extends "res://effects.gd"

const HOLD_RECT := Rect2(181,140,250,134)
const PADS := [Rect2(18,270,138,108), Rect2(18,392,138,108), Rect2(18,514,138,108),
	Rect2(1124,270,138,108), Rect2(1124,392,138,108), Rect2(1124,514,138,108),
	Rect2(18,148,138,108)]
const PAD_LABELS := ["LEFT","RIGHT","DOWN","CW","CCW","DROP","HOLD"]


func _draw() -> void:
	draw_set_transform(shake_offset())
	backdrop()
	if ui.in_run:
		_hud()
		_board()
		effects()
	draw_set_transform(Vector2.ZERO)
	if ui.mode == "title":
		_title()
	elif ui.mode != "play" and (ui.mode != "over" or over_time >= 0.65):
		_dialog()
	if ui.mode != "play" and (ui.mode != "over" or over_time >= 0.65):
		_buttons()
		_hints()
	footer()


func button_rect(i: int) -> Rect2:
	match ui.mode:
		"title":
			if ui.OPTIONS.title[i] == "Language":
				return Rect2(1056,32,188,52)
			return Rect2(458,347 + i * 72,364,57)
		"controls": return Rect2(376,159 + i * 49,528,40)
		"display": return Rect2(348,275 + i * 65,584,51)
		"sound": return Rect2(348,237 + i * 65,584,51)
		"settings": return Rect2(456,266 + i * 67,368,52)
		"credits": return Rect2(480,515,320,52)
		"pause": return Rect2(458,303 + i * 68,364,52)
		_: return Rect2(458,390 + i * 68,364,52)


func _title() -> void:
	var y := 12 + sin(time * 1.65) * 3
	glow(Vector2(640,153),Vector2(540,207),Color("03051be3"))
	glow(Vector2(640,200),Vector2(462,92),Color(PINK,0.28))
	draw_texture_rect(LOGO,Rect2(241,y,798,266),false)
	glow(Vector2(640,293), Vector2(300,68), Color(INK,0.95))
	plate(Rect2(471,272,338,45), Color(INK,0.91), Color(GOLD,0.45), 10, 1)
	for side in [-1,1]:
		var a := Vector2(640 + 176 * side,295)
		draw_line(a, a + Vector2(51 * side, 0), GOLD, 2)
		for i in 3:
			var p := a + Vector2((57 + i * 8) * side,0)
			draw_line(p - Vector2(2,4), p + Vector2(2,4), Color(GOLD,0.95 - i*0.25), 3, true)
	icon("Best",Vector2(500,295),GOLD,3)
	label("HIGH SCORE", Vector2(527,295),22,GOLD,1)
	label("%07d" % ui.high, Vector2(789,295),29,WHITE,-1,132)


func _buttons() -> void:
	for i in ui.OPTIONS[ui.mode].size():
		var rect := button_rect(i)
		var center := rect.get_center()
		var selected: bool = ui.selection == i
		var title: String = ui.OPTIONS[ui.mode][i]
		var value: String = ui.value_at(i)
		var accent := PINK if title == "Exit" else CYAN
		var text_color := WHITE
		if selected:
			text_color = INK
			glow(center, Vector2(rect.size.x * 0.85, rect.size.y * 1.65), Color(accent,0.46))
			plate(rect.grow(4),Color(INK,0.95), Color(accent,0.72 + 0.25 * sin(time * 5)),16)
			plate(rect,accent,accent.lightened(0.7))
			for j in 3:
				var p := Vector2(rect.end.x - 19 - j*9, center.y)
				if value.is_empty() and title != "Language":
					draw_line(p + Vector2(4,-11), p + Vector2(-4,11), Color(INK,0.23 + j*0.22),5,true)
		else:
			plate(rect, Color("04091bf5"), Color(accent,0.65))
			draw_line(rect.position + Vector2(0,16), Vector2(rect.position.x,rect.end.y - 4), accent,3)
		if title == "Language":
			label("ENGLISH" if ui.language == "ko" else "한국어",center,24,text_color)
			continue
		if ui.mode == "title":
			icon(title, Vector2(rect.position.x+40,center.y), INK if selected else accent, 3)
		if value.is_empty():
			label(title.to_upper(), center, 22 if ui.mode == "controls" else 28, text_color)
		else:
			label(title, Vector2(rect.position.x+40,center.y),24,text_color,1)
			if ui.mode == "controls":
				label(value,Vector2(rect.end.x-25,center.y),22,INK if selected else CYAN,-1,230)
			else:
				var col := INK if selected else CYAN
				if title in ["BGM volume", "SFX volume"]:
					var level: int = ui.volume if title == "BGM volume" else ui.sfx_volume
					for segment in 20:
						var bar := Rect2(556 + segment * 12, center.y - 8, 9, 16)
						draw_rect(bar, col if segment * 5 < level else Color(col, 0.2))
				chevron(Vector2(rect.position.x+18,center.y),-1,col,5)
				chevron(Vector2(rect.end.x-18,center.y),1,col,5)
				label(value,Vector2(rect.end.x-39,center.y),23,col,-1,303)


func _hints() -> void:
	var help := "[UP/DOWN]  Navigate     [ENTER]  Select"
	match ui.mode:
		"display","sound": help = "[LEFT/RIGHT]  Change     [ESC]  Back"
		"controls":
			help = "[ESC]  Cancel" if ui.binding else "[ENTER]  Rebind     [ESC]  Back"
		"credits": help = "[ESC]  Back"
		"settings","pause": help += "     [ESC]  Back"
	label(help,Vector2(1244,687),18,WHITE,-1,680,4)


func _dialog() -> void:
	draw_rect(Rect2(0,0,1280,720), Color(INK,0.67 if ui.in_run else 0.27))
	var rect := Rect2(392,138,496,444)
	var title: String = ui.mode.to_upper()
	var tint := CYAN
	match ui.mode:
		"pause":
			title = "PAUSED"
			rect = Rect2(402,175,476,370)
		"over":
			rect = Rect2(393,146,494,428)
			title = "GAME OVER"
			tint = PINK
		"credits": rect = Rect2(332,92,616,536)
		"controls": rect = Rect2(319,49,642,622)
		"display": rect = Rect2(296,146,688,428)
		"sound": rect = Rect2(296,111,688,498)
	panel(rect,tint)
	var y := rect.position.y + 59
	label(title,Vector2(640,y),48,tint)
	draw_line(Vector2(533,y+38),Vector2(747,y+38),Color(tint,0.55),2)
	if ui.mode == "credits":
		draw_texture_rect(LOGO,Rect2(469,187,342,114),false)
		label("CREATED BY",Vector2(640,326),21,CYAN)
		label("Sanghyeok Jeong",Vector2(640,362),34)
		label("MUSIC BY",Vector2(640,421),21,PINK)
		label("DavidKBD",Vector2(640,457),34)
	elif ui.mode == "over":
		var record: bool = ui.high > ui.previous_best
		label("NEW HIGH SCORE" if record else "FINAL SCORE", Vector2(640,276),23,GOLD)
		label("%07d" % ui.game.score,Vector2(640,312),40)
		label(localize("LEVEL %02d     LINES %03d") % [ui.game.level,ui.game.lines], Vector2(640,352),20,CYAN)


func _board() -> void:
	var game: Game = ui.game
	var bounds := Rect2(ORIGIN,Vector2(320,640))
	plate(bounds.grow(11), Color("04071bf5"), Color("326080"),10,2)
	draw_rect(bounds,Color("03071a"))
	for x in range(1,10):
		var top := ORIGIN + Vector2(x*TILE,0)
		draw_line(top, top + Vector2(0,640), Color("14233a"),1)
	for y in range(1,20):
		var left := ORIGIN + Vector2(0,y*TILE)
		draw_line(left, left + Vector2(320,0),Color("14233a"),1)
	for side in [0,1]:
		var edge := ORIGIN + Vector2(side * 320,0)
		var tint := CYAN if side == 0 else PINK
		draw_line(edge - Vector2(0,4),edge + Vector2(0,644),tint,3)
		glow(edge + Vector2(0,320),Vector2(29,493),Color(tint,0.23))
		for row in 21:
			var p := edge + Vector2(0,row*TILE)
			draw_line(p, p + Vector2((2*side - 1) * (9 if row%5==0 else 4),0),tint,2)
	draw_line(ORIGIN,ORIGIN + Vector2(320,0),Color("8bdbf6"),2)
	draw_line(ORIGIN + Vector2(0,640),bounds.end,Color("e6baff"),2)
	for y in Game.HEIGHT:
		for x in Game.WIDTH:
			var id: int = game.board[y][x]
			if id == Game.EMPTY:
				continue
			if y in game.clearing and absf(x-4.5) < clear_time * 21:
				continue
			tile(ORIGIN + Vector2(x,y) * TILE, id)
	if game.delay > 0 or game.over:
		return
	var distance := game.distance_to_floor()
	var tint: Color = COLORS[game.piece]
	for p in Game.cells(game.piece,game.pivot,game.rotation):
		var at := ORIGIN + Vector2(p) * TILE
		if ui.ghost and distance > 0 and p.y + distance >= 0:
			var rect := Rect2(at + Vector2(0,distance*TILE), Vector2.ONE*TILE).grow(-2)
			draw_rect(rect, Color(tint,0.10))
			draw_rect(rect, Color(tint,0.55),false,1.5)
		if p.y >= 0:
			tile(at, game.piece,TILE,true)


func _preview(id: int, center: Vector2, active := true) -> void:
	if id == Game.EMPTY:
		label("EMPTY",center,20,MUTED)
		return
	var shape := Game.cells(id,Vector2i.ZERO,0)
	var extent := Rect2i(shape[0],Vector2i.ZERO)
	for cell in shape:
		extent = extent.expand(cell)
	var offset := (Vector2(extent.position) + Vector2(extent.size + Vector2i.ONE)*0.5) * TILE
	for cell in shape:
		var pos := center - offset + Vector2(cell)*TILE
		tile(pos,id,TILE,active)
		if not active:
			draw_rect(Rect2(pos,Vector2.ONE*TILE),Color(INK,0.42))


func _hud() -> void:
	var game: Game = ui.game
	draw_texture_rect(LOGO,Rect2(165,24,282,94),false)
	var ready := game.can_hold()
	var accent := CYAN if ready else MUTED
	panel(HOLD_RECT,accent)
	label("HOLD",Vector2(206,170),23,accent,1)
	label("[" + ui.key_name(ui.HOLD) + "]" if ready else "LOCKED",Vector2(383,170),18,accent,-1,95)
	_preview(game.reserve,Vector2(306,224),ready)
	panel(Rect2(181,294,250,103))
	label("SCORE",Vector2(206,322),23,CYAN,1)
	label("%07d" % game.score,Vector2(206,364),43,WHITE,1,204)
	panel(Rect2(181,417,250,88),GOLD)
	icon("Best",Vector2(216,444),GOLD)
	label("HIGH SCORE",Vector2(237,445),20,GOLD,1)
	label("%07d" % ui.high,Vector2(206,478),31,WHITE,1,204)
	panel(Rect2(181,525,250,129),PINK)
	label("LEVEL",Vector2(206,561),22,PINK,1)
	label("%02d" % game.level,Vector2(405,561),28,WHITE,-1)
	label("LINES",Vector2(206,597),22,PINK,1)
	label("%03d" % game.lines,Vector2(405,597),28,WHITE,-1)
	for i in 10:
		draw_rect(Rect2(206 + i * 20,625,16,12), PINK if i < game.lines%10 else Color("36213f"))
	panel(Rect2(848,89,250,162),PINK)
	label("NEXT",Vector2(872,121),23,PINK,1)
	_preview(game.preview,Vector2(973,184))
	panel(Rect2(848,274,250,269))
	label("CONTROLS",Vector2(872,307),22,CYAN,1)
	for i in range(ui.PAUSE):
		var y := 347 + 28 * i
		label(ui.CONTROLS[i],Vector2(869,y),19,WHITE,1)
		label(ui.key_name(i),Vector2(1079,y),19,CYAN,-1,82)
	plate(PAUSE_RECT,Color(INK,0.95),Color(CYAN,0.75))
	icon("Pause",Vector2(877,593),CYAN)
	label("PAUSE",Vector2(900,593),21,WHITE,1)
	label(ui.key_name(ui.PAUSE),Vector2(1077,593),19,CYAN,-1,85)
	if ui.touch_controls:
		for i in PADS.size():
			var color := CYAN if i < 3 else PINK
			if i == ui.HOLD:
				color = accent
			var pressed: bool = ui.touch_actions.values().has(i)
			plate(PADS[i],color if pressed else Color(INK,0.96),color,14,3)
			var text_color := MUTED if i == ui.HOLD and not ready else WHITE
			label(PAD_LABELS[i],PADS[i].get_center(),32,INK if pressed else text_color,0,120)
