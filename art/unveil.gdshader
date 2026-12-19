shader_type canvas_item;
uniform float progress = 0.0;
uniform bool reveal = false;
uniform vec2 offset = vec2(0.0);
uniform float scale_factor = 1.0;
varying vec2 local;
void vertex() {
    local = (VERTEX * scale_factor + offset) / 253.4;
}
void fragment() {
    float wave = 0.038*sin(local.x*19.0) + 0.016*sin(local.x*51.0+local.y*23.0);
    float edge = 1.12 - 1.25*progress - local.y + wave;
    float glow = 1.0-smoothstep(0.0,0.12,abs(edge));
    COLOR.rgb = mix(COLOR.rgb, vec3(1.,0.62,0.09),glow);
    COLOR.rgb = mix(COLOR.rgb, vec3(1.,0.98,0.76),glow*glow);
    COLOR.a *= reveal ? 1.0-smoothstep(0.01,0.06,edge) : smoothstep(-0.035,0.01,edge);
}
