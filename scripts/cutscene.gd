extends Control
## A short film, shown over everything: the one that opens Mission 5.
##
## The film is an Ogg Theora file, which is the kind the engine plays on every device
## without help. It is 16 by 9 and is scaled to cover the screen, so on a squarer tablet a
## little is lost off each side and nothing is ever stretched. A Skip button comes up after
## a moment, for the second time of seeing it. When the film ends, or is skipped, whatever
## was asked for next happens.

const Ui := preload("res://scripts/ui.gd")

const SHAPE := Vector2(1280.0, 720.0)

var game = null
var film: VideoStreamPlayer = null
var then: Callable = Callable()
var age := 0.0
var active := false
var font: Font
var top: Control = null  # what is drawn over the film: the Skip button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	font = ThemeDB.fallback_font
	get_viewport().size_changed.connect(_layout)
	top = Control.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.draw.connect(_draw_top)
	add_child(top)


func play(path: String, when_done: Callable) -> void:
	stop()
	then = when_done
	age = 0.0
	active = true
	visible = true
	game.mode = "film"
	game.sound.hush()
	var stream = load(path) if ResourceLoader.exists(path) else null
	if stream == null:
		_end.call_deferred()  # no film in this build: the story simply goes on
		return
	film = VideoStreamPlayer.new()
	film.stream = stream
	film.expand = true
	film.volume_db = -80.0 if game.sound.muted else -1.0
	add_child(film)
	move_child(top, get_child_count() - 1)
	_layout()
	film.finished.connect(_end)
	film.play()


func stop() -> void:
	if film != null and is_instance_valid(film):
		film.stop()
		film.queue_free()
	film = null
	active = false
	visible = false


func skip_rect() -> Rect2:
	var s := get_viewport_rect().size
	return Rect2(s.x - 176.0, s.y - 92.0, 140.0, 56.0)


func _layout() -> void:
	if film == null or not is_instance_valid(film):
		return
	var s := get_viewport_rect().size
	var k := maxf(s.x / SHAPE.x, s.y / SHAPE.y)
	film.size = SHAPE * k
	film.position = (s - SHAPE * k) / 2.0


func _end() -> void:
	if not active:
		return
	var next := then
	then = Callable()
	stop()
	if next.is_valid():
		next.call()


func _process(delta: float) -> void:
	if not active:
		return
	age += delta
	if film != null and is_instance_valid(film):
		film.volume_db = -80.0 if game.sound.muted else -1.0
		film.paused = game.menu != ""
	if age > 60.0:
		_end()  # never left stuck on a film that will not finish
	queue_redraw()
	top.queue_redraw()


func _input(event: InputEvent) -> void:
	if not active or game.menu != "":
		return
	if event is InputEventScreenTouch:
		if event.pressed and age > 1.2 and skip_rect().has_point(event.position):
			game.sound.play("pop", -8.0)
			_end()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and age > 1.2:
		_end()
		get_viewport().set_input_as_handled()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color.BLACK)


func _draw_top() -> void:
	if active and age > 1.2:
		var fade := clampf((age - 1.2) / 0.4, 0.0, 1.0)
		top.modulate.a = 0.85 * fade
		Ui.button(top, font, skip_rect(), "Skip", 24, Color(0.09, 0.11, 0.24, 0.6))
