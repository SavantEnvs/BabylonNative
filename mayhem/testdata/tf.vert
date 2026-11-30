#version 300 es
precision highp float;
in vec3 position;
in float age;
uniform float dt;
out vec3 outPosition;
out float outAge;
void main(void) {
    outPosition = position + vec3(0.0, dt, 0.0);
    outAge = age + dt;
    gl_Position = vec4(outPosition, 1.0);
}
