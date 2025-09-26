// Injected by engine
//
// attribute vec3 position;
//
// uniform sampler2D inputBuffer;
// uniform sampler2D depthBuffer;
//
// uniform vec2 resolution;
// uniform vec2 texelSize;
// uniform float cameraNear;
// uniform float cameraFar;
// uniform float aspect;
// uniform float time;

uniform vec3 camera;
uniform mat4 invProjection;
uniform mat4 invView;
uniform vec3 sunPos;
uniform vec3 planetPos;
uniform float surface; // distance from center to surface
uniform float scaleHeightRlh; // height above surface when density scales by 1/e
uniform float scaleHeightMie;
uniform float density0; // surface-level density

// Abramowitz–Stegun 7.1.26 (Hastings)
float erfc(float x) {
    float ax = abs(x);
    float t = 1.0 / (1.0 + 0.3275911 * ax);
    float p = (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t;
    float y = p * exp(-x * x); // this directly approximates erfc(ax) for ax>=0
    return (x >= 0.0) ? y : (2.0 - y);
}

/// Atmosphere optical density
float atmoDensity(float r, float scaleHeight) {
    float ss_minus_rr = (surface + r) * (surface - r);
    float two_s_H = 2.0 * surface * scaleHeight;
    return density0 * exp(ss_minus_rr / two_s_H);
}

// Optical depth from distance r to infinity, along ray with zenith angle z.
float opticalDepth(float r, float cosz, float scaleHeight) {
    const float SQRTPI2 = sqrt(PI) / 2.0;
    float rcosz = r * cosz;
    float _2sH = 2.0 * surface * scaleHeight;
    float sqrt_2sH = sqrt(_2sH);
    float ss_minus_rr = (surface + r) * (surface - r);
    float y = exp((ss_minus_rr + rcosz * rcosz) / _2sH) * erfc(rcosz / sqrt_2sH);
    return density0 * SQRTPI2 * sqrt_2sH * y;
}

// Optical depth from radius r, along ray segment with zenith angle z.
float opticalDepthSegment(float r, float cosz, float len, float scaleHeight) {
    const float SQRTPI2 = sqrt(PI) / 2.0;
    float rcosz = r * cosz;
    float _2sH = 2.0 * surface * scaleHeight;
    float sqrt_2sH = sqrt(_2sH);
    float ss_minus_rr = (surface + r) * (surface - r);

    float density = density0 * exp((ss_minus_rr + rcosz * rcosz) / _2sH);
    float diff = erfc(rcosz / sqrt_2sH) - erfc((rcosz + len) / sqrt_2sH);
    return density * SQRTPI2 * sqrt_2sH * diff;
}

// Ray intersection with a sphere centered at the origin.
vec2 raySphere(vec3 r0, vec3 rd, float radius) {
    float a = dot(rd, rd);
    float b = 2.0 * dot(rd, r0);
    float c = dot(r0, r0) - (radius * radius);
    float d = (b * b) - 4.0 * a * c;
    if(d < 0.0)
        return vec2(1e5, -1e5);
    return vec2((-b - sqrt(d)) / (2.0 * a), (-b + sqrt(d)) / (2.0 * a));
}

void mainImage(
    const in vec4 inputColor,
    const in vec2 uv,
    const in float depth,
    out vec4 outputColor
) {
    // Copy color to output
    outputColor = inputColor;

    // Compute pixel world pos
    vec4 clip = vec4(vec3(uv, depth) * 2.0 - 1.0, 1.0);
    vec4 viewPos = invProjection * clip;
    viewPos /= viewPos.w;
    vec3 worldPos = (invView * viewPos).xyz;
    vec3 iDir = normalize(-camera + worldPos);
    vec3 sunDir = normalize(-sunPos + planetPos);

    // Intersect the bounding sphere
    vec2 hit = raySphere(camera, iDir, surface + 3. * max(scaleHeightMie, scaleHeightRlh));
    if(hit.x > hit.y) {
        return; // missed -> exit early
    }
    hit.x = max(hit.x, 0.0); // so that ray doesn't start behind camera
    hit.y = min(hit.y, length(camera - worldPos)); // ray doesn't end past depth buffer

    // Initialize primary ray
    vec3 iPos = camera + hit.x * iDir;
    const int iSteps = 10;
    float iStepSize = length(hit) / float(iSteps);

    // Initialize accumulators for Rayleigh and Mie scattering.
    vec3 totalRlh = vec3(0, 0, 0);
    vec3 totalMie = vec3(0, 0, 0);

    // Initialize optical depth accumulators for the primary ray.
    float iDepthRlh = 0.0;
    float iDepthMie = 0.0;

    // Calculate the Rayleigh and Mie phases.
    float mu = dot(iDir, sunDir);
    float mumu = mu * mu;
    const float g = 0.7; // average cosine of Mie scattering angle
    float gg = g * g;
    float pRlh = 3.0 / (16.0 * PI) * (1.0 + mumu);
    float pMie = 3.0 / (8.0 * PI) * ((1.0 - gg) * (mumu + 1.0)) / (pow(1.0 + gg - 2.0 * mu * g, 1.5) * (2.0 + gg));

    // Scattering gains, based on color
    const vec3 gainMie = vec3(0.0);
    const vec3 gainRlh = vec3(0.004, 0.02, 0.1);

    // Sample the primary ray.
    for(int i = 0; i < iSteps; i++) {
        // Calculate the height of the sample.
        float iRadius = length(iPos);
        vec3 iUp = iPos / iRadius;

        // Accumulate optical depths
        float iDepthStepRlh = atmoDensity(iRadius, scaleHeightRlh) * iStepSize;
        float iDepthStepMie = atmoDensity(iRadius, scaleHeightMie) * iStepSize;
        iDepthRlh += iDepthStepRlh;
        iDepthMie += iDepthStepMie;

        // Shoot ray from sample point into the sun
        vec2 iHit = raySphere(iPos, -sunDir, surface);
        if(iHit.x > iHit.y) { // sun is visible
            // Compute optical density to sun
            float cosZenith = dot(iUp, sunDir);
            float jDepthRlh = opticalDepth(iRadius, cosZenith, scaleHeightRlh);
            float jDepthMie = opticalDepth(iRadius, cosZenith, scaleHeightMie);

            // Calculate attenuation
            vec3 attn = exp(-(gainMie * (iDepthMie + jDepthMie) + gainRlh * (iDepthRlh + jDepthRlh)));

            // Accumulate scattering
            totalRlh += iDepthStepRlh * attn;
            totalMie += iDepthStepMie * attn;
        }

        // Advance ray
        iPos += iDir * iStepSize;
    }

    // Apply phase
    totalRlh *= pRlh * gainRlh;
    totalMie *= pMie * gainMie;

    // Calculate transmitted color
    vec3 transmitted = inputColor.rgb * exp(-(gainMie * iDepthMie + gainRlh * iDepthRlh));

    outputColor.rgb = transmitted + totalMie + totalRlh;
}