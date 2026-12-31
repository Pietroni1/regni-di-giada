shader_type spatial;
// La frangia del selciato fuori dalle tre porte, dove i sassi si diradano nella strada: vedi approdo_terra.gdshaderinc.
render_mode diffuse_burley, specular_schlick_ggx;
#define ORLO
#include "res://shader/approdo_terra.gdshaderinc"
