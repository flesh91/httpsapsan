#version 460 core
#include <flutter/runtime_effect.glsl>

// The glass over a page that scrolls under the top of the screen (lib/widgets/hiding_scaffold.dart).
// With the header there it is even; without it the blur is the strongest at the edge of the screen
// and comes to nothing at the end of the band, so the page goes out of focus little by little.
// Two of them, one over the other: across the page, then down it and with the colour.

uniform vec2 uSize;     // the page under it, set by the engine
uniform float uBand;    // the height of the band under the status bar, in pixels
uniform float uSigma;   // the blur at the top of the band, in pixels
uniform float uHeader;  // how much of the header is there: 1 whole, 0 gone
uniform float uTint;    // how much of [uColor] covers the page under the header
uniform vec4 uColor;
uniform float uDown;    // 0 across, 1 down
uniform sampler2D uPage;

out vec4 fragColor;

const int TAPS = 16;     // on each side

vec4 page(vec2 p) {
  vec2 uv = clamp(p / uSize, vec2(0.0), vec2(1.0));
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif
  return texture(uPage, uv);
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  float up = 1.0 - clamp(p.y / uBand, 0.0, 1.0);
  float sigma = mix(uSigma * pow(up, 1.5), uSigma, uHeader);
  float tint = mix(0.62 * up, uTint, uHeader);

  vec4 sum = page(p);
  if (sigma > 0.35) {
    // Two and a half sigmas either way, each tap between two pixels of the page or nearly so.
    vec2 along = (uDown > 0.5 ? vec2(0.0, 1.0) : vec2(1.0, 0.0)) * sigma * 2.5 / float(TAPS);
    float weight = 1.0;
    for (int i = 1; i <= TAPS; i++) {
      float r = 2.5 * float(i) / float(TAPS);
      float w = exp(-0.5 * r * r);
      sum += (page(p + along * float(i)) + page(p - along * float(i))) * w;
      weight += 2.0 * w;
    }
    sum /= weight;
  }
  fragColor = mix(sum, vec4(uColor.rgb, 1.0), tint * uDown);
}
