shader_type spatial;
// Il cielo: una cupola che segue la visuale, di giorno e di notte (i colori li mescola tenebra.gd secondo l'ora e il
// tempo che fa). Di giorno: sole con l'alone, nubi con il lato in ombra, fascia calda all'orizzonte all'alba e al
// tramonto. Di notte («notte incantata»): stelle su due piani che tremolano, un astro grande (luna con i suoi mari e
// l'alone colorato, oppure un'eclissi con l'anello di fuoco), una galassia a spirale, un'aurora a cortine di tutti i
// colori e, se si vuole, catene di monti velati e guglie nere all'orizzonte. `coperto` chiude il cielo di nubi, `lampo` le accende.
render_mode unshaded, cull_front, fog_disabled, shadows_disabled;
#include "res://shader/comune.gdshaderinc"

#include "res://shader/cielo.gdshaderinc"

varying vec3 dir;

void vertex() { dir = VERTEX; }

void fragment() { ALBEDO = cielo(normalize(dir)); }
