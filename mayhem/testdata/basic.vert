#version 300 es
precision highp float;
in vec3 position;
in vec2 uv;
uniform mat4 worldViewProjection;
uniform vec4 tint;
out vec2 vUV;
out vec4 vColor;
void main(void) {
    vUV = uv;
    vColor = tint;
    gl_Position = worldViewProjection * vec4(position, 1.0);
}
