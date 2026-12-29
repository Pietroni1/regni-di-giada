shader_type spatial;
// Il bagliore di un colpo (Effetti.bagliore): un alone tondo, sempre rivolto a chi guarda, che si spegne avvicinandosi a terra. È un quadrato in piedi: il pavimento lo tagliava di netto, e sotto ogni
// scoppio restava una riga dritta; con dieci insieme, un riquadro. (La profondità della scena non si può leggere: si sa la quota del suolo sotto il centro, e basta quella.)
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 colore : source_color = vec3(1.0);
uniform float forza = 0.5;
uniform float suolo = -1000.0;          // quota del terreno sotto il centro; molto in basso = non c'è niente da sfumare
varying float alto;
varying float morbido;

void vertex() {
	float largo = length(MODEL_MATRIX[0].xyz);
	vec3 centro = MODEL_MATRIX[3].xyz, qui = centro + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * largo;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * largo, INV_VIEW_MATRIX[1] * largo, INV_VIEW_MATRIX[2] * largo, vec4(centro, 1.0));
	alto = qui.y - suolo;
	morbido = clamp(centro.y - suolo, 0.05, largo * 0.32);          // il centro resta sempre pieno: uno scoppio raso terra non si spegne
}

void fragment() {
	// la curva di Equip.alone(): piena al centro, tre quarti a un quarto del raggio, un quinto a sei decimi, niente all'orlo
	float r = length(UV - 0.5) * 2.0;
	float a = r < 0.25 ? mix(1.0, 0.75, r / 0.25) : r < 0.6 ? mix(0.75, 0.18, (r - 0.25) / 0.35) : mix(0.18, 0.0, clamp((r - 0.6) / 0.4, 0.0, 1.0));
	ALBEDO = colore;
	ALPHA = a * forza * smoothstep(0.0, morbido, alto);
}
