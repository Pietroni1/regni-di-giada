class_name Stemma
extends RefCounted
## Gli stemmi delle casate (shared/casata.js): [figura, scudo, tinta del campo, tinta della figura]. Le forme stanno in una tavola sola, bianche (texture/stemmi.png, dipinta da
## tools/godot/stemmi.py: tre righe di figure, una di cornici, una di campi); qui prendono i colori. Quelli dipinti sulle stoffe li fa vessillo.gdshader, con la stessa tavola.
##   Stemma.disegna(controllo, riquadro, stemma, alfa)      in un `_draw`
##   Stemma.Vista.new(stemma, lato)                          un controllo che lo mostra
##   Stemma.tinta(i)                                        il colore di una tinta

const TAVOLA := preload("res://texture/stemmi.png")
const CELLA := 256.0
## Quanto è grande la figura dentro ogni scudo, e di quanto sale (le stesse di stemmi.py e di vessillo.gdshader)
const GRANDI := [Vector2(0.70, 0.0), Vector2(0.66, 0.0), Vector2(0.56, 0.0), Vector2(0.62, 0.0), Vector2(0.68, 0.0), Vector2(0.66, 0.0), Vector2(0.62, 0.03), Vector2(0.58, 0.0)]


static func valido(s) -> bool:
	return s is Array and (s as Array).size() == 4


static func tinta(i: int) -> Color:
	var t: Array = Dati.gioco.CASATA.tinte
	return Color.html(String(t[clampi(i, 0, t.size() - 1)][1]))


static func disegna(ci: CanvasItem, r: Rect2, s: Array, alfa := 1.0, figura := true) -> void:
	if not valido(s):
		return
	var sc := clampi(int(s[1]), 0, 7)
	var a := tinta(int(s[2]))
	var b := tinta(int(s[3]))
	ci.draw_texture_rect_region(TAVOLA, r, _cella(32 + sc), Color(a, alfa))
	ci.draw_texture_rect_region(TAVOLA, r, _cella(24 + sc), Color(b, alfa))
	if figura:
		var g: Vector2 = GRANDI[sc]
		var l := r.size * g.x
		ci.draw_texture_rect_region(TAVOLA, Rect2(r.get_center() - l * 0.5 - Vector2(0, r.size.y * g.y), l), _cella(int(s[0])), Color(b, alfa))


static func _cella(i: int) -> Rect2:
	return Rect2(Vector2(i % 8, i / 8) * CELLA, Vector2(CELLA, CELLA)).grow(-1.0)


class Vista:
	extends Control
	var s: Array = []

	func _init(stemma: Array = [], lato := 48.0) -> void:
		s = stemma
		custom_minimum_size = Vector2(lato, lato)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func metti(stemma: Array) -> void:
		s = stemma
		queue_redraw()

	func _draw() -> void:
		var l := minf(size.x, size.y)
		Stemma.disegna(self, Rect2((size - Vector2(l, l)) * 0.5, Vector2(l, l)), s)
