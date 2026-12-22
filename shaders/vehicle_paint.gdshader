shader_type canvas_item;

uniform sampler2D paint_mask : filter_linear, repeat_disable;
uniform vec4 paint_color : source_color = vec4(0.88, 0.22, 0.18, 1.0);

void fragment() {
    vec4 texel = texture(TEXTURE, UV);
    float mask = texture(paint_mask, UV).r;
    float luminance = dot(texel.rgb, vec3(0.2126, 0.7152, 0.0722));
    float shade = 0.42 + luminance * 0.94;
    vec3 painted = clamp(paint_color.rgb * shade, vec3(0.0), vec3(1.0));
    COLOR = vec4(mix(texel.rgb, painted, mask), texel.a);
}
