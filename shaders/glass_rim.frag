#version 460 core
#include <flutter/runtime_effect.glsl>

// انكسار على حرف الكبسولة بس: الصورة اللي ورا الزجاج بتتنقل شوية عند الحرف،
// والنص اللي في النص بيفضل زي ما هو. الباقي كله (الضباب والتلوين) بيتعمل بره.
uniform vec2 uSize;      // مقاس منطقة الفلتر بالبكسل
uniform float uRadius;   // نص قطر الكبسولة
uniform float uBand;     // عرض شريط الحرف
uniform float uStrength; // قوة الانزياح
uniform sampler2D uTex;

out vec4 fragColor;

float sdRoundBox(vec2 p, vec2 hs, float r) {
  vec2 q = abs(p) - hs + vec2(r);
  return min(max(q.x, q.y), 0.0) + length(max(q, vec2(0.0))) - r;
}

void main() {
  vec2 frag = FlutterFragCoord().xy;
  vec2 hs = uSize * 0.5;
  vec2 p = frag - hs;
  float d = sdRoundBox(p, hs, uRadius);
  float band = 1.0 - smoothstep(-uBand, 0.0, d);
  band = clamp(band, 0.0, 1.0);

  // اتجاه العمودي على الحرف (تحليلي، من غير dFdx)
  vec2 q = abs(p) - hs + vec2(uRadius);
  vec2 n;
  if (q.x > 0.0 && q.y > 0.0) {
    n = normalize(p - sign(p) * (hs - vec2(uRadius)));
  } else if (q.x > q.y) {
    n = vec2(sign(p.x), 0.0);
  } else {
    n = vec2(0.0, sign(p.y));
  }
  if (length(n) < 0.5) n = vec2(0.0, 1.0);

  vec2 off = -n * band * band * uStrength;
  vec2 suv = clamp((frag + off) / uSize, vec2(0.0), vec2(1.0));
  vec4 c = texture(uTex, suv);
  c.rgb += band * band * 0.05;
  fragColor = vec4(c.rgb, c.a);
}
