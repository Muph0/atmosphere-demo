#include "hash.glsl"

vec3 grad3(vec3 v) {
    return normalize(hash33(v) * 2. - 1.);
}

// Simple fade curve for smoother interpolation
vec3 fade(vec3 t) {
    return t * t * (3.0 - 2.0 * t);
}

float valueNoise(vec3 v) {
    // Integer and fractional part
    vec3 i = floor(v);
    vec3 f = fract(v);

    // Fetch random values at 8 cube corners
    float v000 = hash13(i + vec3(0.0, 0.0, 0.0));
    float v100 = hash13(i + vec3(1.0, 0.0, 0.0));
    float v010 = hash13(i + vec3(0.0, 1.0, 0.0));
    float v110 = hash13(i + vec3(1.0, 1.0, 0.0));
    float v001 = hash13(i + vec3(0.0, 0.0, 1.0));
    float v101 = hash13(i + vec3(1.0, 0.0, 1.0));
    float v011 = hash13(i + vec3(0.0, 1.0, 1.0));
    float v111 = hash13(i + vec3(1.0, 1.0, 1.0));

    // Smoothstep the interpolation weights
    vec3 u = fade(f);

    // Trilinear interpolation
    float x00 = mix(v000, v100, u.x);
    float x10 = mix(v010, v110, u.x);
    float x01 = mix(v001, v101, u.x);
    float x11 = mix(v011, v111, u.x);

    float y0 = mix(x00, x10, u.y);
    float y1 = mix(x01, x11, u.y);

    return mix(y0, y1, u.z);
}

float perlin(vec3 v) {
    // lattice coordinates
    vec3 i = floor(v);
    vec3 f = fract(v);

    // fade curves
    vec3 u = fade(f);

    // dot products at 8 corners
    float n000 = dot(grad3(i + vec3(0, 0, 0)), f - vec3(0, 0, 0));
    float n100 = dot(grad3(i + vec3(1, 0, 0)), f - vec3(1, 0, 0));
    float n010 = dot(grad3(i + vec3(0, 1, 0)), f - vec3(0, 1, 0));
    float n110 = dot(grad3(i + vec3(1, 1, 0)), f - vec3(1, 1, 0));
    float n001 = dot(grad3(i + vec3(0, 0, 1)), f - vec3(0, 0, 1));
    float n101 = dot(grad3(i + vec3(1, 0, 1)), f - vec3(1, 0, 1));
    float n011 = dot(grad3(i + vec3(0, 1, 1)), f - vec3(0, 1, 1));
    float n111 = dot(grad3(i + vec3(1, 1, 1)), f - vec3(1, 1, 1));

    // interpolate along x
    float nx00 = mix(n000, n100, u.x);
    float nx10 = mix(n010, n110, u.x);
    float nx01 = mix(n001, n101, u.x);
    float nx11 = mix(n011, n111, u.x);

    // interpolate along y
    float nxy0 = mix(nx00, nx10, u.y);
    float nxy1 = mix(nx01, nx11, u.y);

    // interpolate along z
    return mix(nxy0, nxy1, u.z);
}

float noise3(vec3 v, int layers) {
    const float e = 2.0;
    float sum = 0.0;
    float amp = 1.0;
    float freq = 1.0;
    float mag = 0.0;

    for(int i = 0; i < layers; i++) {
        sum += amp * perlin(v * freq);
        freq *= e;
        mag += amp;
        amp /= e;
    }

    return sum / mag;
}
void main() {
    vec2 uv = gl_FragCoord.xy / iResolution.yy - .5;

    float scale = uv.y > 0. ? 30. : 3.;

    float dust = noise3(vec3(scale * uv, 0.1 * iTime), 6) * 2.;
    gl_FragColor = vec4(vec3(dust), 1.);
}