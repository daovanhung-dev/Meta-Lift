#include <flutter/runtime_effect.glsl>

// Uniform 0..1: Impeller tự nạp kích thước texture của backdrop.
uniform vec2 u_size;
// Uniform 2: bán kính bo góc tính theo physical pixel.
uniform float u_radius;
// Uniform 3: bề rộng dải khúc xạ sát viền (bezel) tính theo physical pixel.
uniform float u_bezel;
// Uniform 4: biên độ kéo ảnh vào trong lớn nhất tính theo physical pixel.
uniform float u_shift;
// Uniform 5: hệ số tán sắc màu nhẹ giữa 3 kênh RGB ở mép thấu kính.
uniform float u_dispersion;

// Sampler 0: Impeller tự gắn backdrop texture.
uniform sampler2D u_texture;

out vec4 frag_color;

void main() {
  vec2 size = max(u_size, vec2(1.0));
  vec2 frag = FlutterFragCoord().xy;
  vec2 halfSize = size * 0.5;
  vec2 p = frag - halfSize;

  float r = clamp(u_radius, 0.0, min(halfSize.x, halfSize.y));
  float bezel = clamp(u_bezel, 4.0, min(size.x, size.y) * 0.34);

  // Trường khoảng cách có dấu (SDF) của hình chữ nhật bo góc / capsule
  // và vector pháp tuyến hướng ra ngoài — port trực tiếp từ refraction.js.
  vec2 ap = abs(p);
  vec2 q = ap - (halfSize - vec2(r));
  vec2 s = vec2(p.x < 0.0 ? -1.0 : 1.0, p.y < 0.0 ? -1.0 : 1.0);

  float dist;
  vec2 normal;
  if (q.x > 0.0 && q.y > 0.0) {
    float len = max(length(q), 0.0001);
    dist = len - r;
    normal = (q / len) * s;
  } else if (q.x > q.y) {
    dist = q.x - r;
    normal = vec2(s.x, 0.0);
  } else {
    dist = q.y - r;
    normal = vec2(0.0, s.y);
  }

  float inside = -dist;
  vec2 offset = vec2(0.0);
  if (inside < bezel && inside > -2.0) {
    float t = 1.0 - clamp(inside, 0.0, bezel) / bezel;
    float m = t * t * (3.0 - 2.0 * t);
    m = pow(m, 1.6);
    offset = -normal * m * u_shift;
  }

  vec2 baseUv = frag / size;
  vec2 uvR = clamp(baseUv + (offset / size), vec2(0.001), vec2(0.999));
  vec2 uvG = clamp(
    baseUv + ((offset * (1.0 - u_dispersion)) / size),
    vec2(0.001),
    vec2(0.999)
  );
  vec2 uvB = clamp(
    baseUv + ((offset * (1.0 - 2.0 * u_dispersion)) / size),
    vec2(0.001),
    vec2(0.999)
  );

#ifdef IMPELLER_TARGET_OPENGLES
  uvR.y = 1.0 - uvR.y;
  uvG.y = 1.0 - uvG.y;
  uvB.y = 1.0 - uvB.y;
#endif

  vec4 sampleG = texture(u_texture, uvG);
  float rCh = texture(u_texture, uvR).r;
  float bCh = texture(u_texture, uvB).b;

  frag_color = vec4(rCh, sampleG.g, bCh, sampleG.a);
}
