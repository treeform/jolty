#version 410

in vec4 vColor;
in vec3 vNormal;
in vec3 vViewPos;

uniform vec4 tint;
uniform bool flatNormal = true;
uniform bool normalColoring = true;

layout(location = 0) out vec4 fragColor;

void main() {
  vec3 N;
  if (flatNormal) {
    vec3 dx = dFdx(vViewPos);
    vec3 dy = dFdy(vViewPos);
    N = normalize(cross(dx, dy));
  } else {
    N = normalize(vNormal);
  }

  if (normalColoring) {
    fragColor.rgb = N * 0.5 + 0.5;
  } else {
    fragColor.rgb = vColor.rgb;
    vec3 lightDir = normalize(vec3(1.0, 0.0, 3.0));
    float intensity = clamp(dot(lightDir, N), 0.1, 1.0);
    fragColor.rgb *= intensity;
  }

  fragColor.a = 1.0;
  fragColor *= tint;
}

