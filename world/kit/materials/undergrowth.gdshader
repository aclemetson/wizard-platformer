shader_type spatial;
// Foliage tall enough to get between the camera and the mage.
render_mode cull_disabled, specular_disabled;

#define SEE_THROUGH
#include "foliage.gdshaderinc"
