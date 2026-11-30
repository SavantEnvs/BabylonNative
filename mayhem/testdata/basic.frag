#version 300 es
precision highp float;
in vec2 vUV;
in vec4 vColor;
uniform sampler2D diffuseSampler;
uniform float alpha;
out vec4 glFragColor;
void main(void) {
    vec4 c = texture(diffuseSampler, vUV) * vColor;
    glFragColor = vec4(c.rgb, c.a * alpha);
}
