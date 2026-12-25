shader_type spatial;
// I guerrieri vuoti (tools/effetti/terrecotte.py, Mostri.CAVI): argilla dipinta, bronzo, arenaria, crosta di lava, con la brace dentro.
// Un capo con una materia sua ha uno shader suo (capo_NOME.gdshader): la sua pelle al posto di `pelle_cotta`, e il resto uguale.
render_mode diffuse_burley;
#include "res://shader/cotto_comune.gdshaderinc"
#define PELLE pelle_cotta
#include "res://shader/cotto_corpo.gdshaderinc"
