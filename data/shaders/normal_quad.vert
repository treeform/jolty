#version 410

layout(location = 0) in vec3 vertexPosition;
layout(location = 1) in vec4 vertexColor;
layout(location = 2) in vec3 vertexNormal;
layout(location = 3) in vec2 vertexUV;

uniform mat4 model;
uniform mat4 view;
uniform mat4 proj;

out vec4 vColor;
out vec3 vNormal;
out vec3 vViewPos;

void main() {
  vColor = vertexColor;

  mat4 modelRotation = model;
  modelRotation[3].xyz = vec3(0, 0, 0);
  mat4 viewRotation = view;
  viewRotation[3].xyz = vec3(0, 0, 0);
  
  vNormal = normalize((viewRotation * modelRotation * vec4(vertexNormal, 1.0)).xyz);
  
  vec4 viewPos = view * model * vec4(vertexPosition, 1.0);
  vViewPos = viewPos.xyz;

  gl_Position = proj * viewPos;
}

