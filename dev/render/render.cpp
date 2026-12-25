// Renders the turrets of the mod as Factorio draws them. See README.md.
// Usage: render <projectile|drone> <base|raise|shoot> <out dir> <samples per axis> <threads> [every n-th direction]
// Writes for each frame raw files <mode>-<direction>-<frame>.rgba (picture), .mask (player colour) and .shadow (half size).
// Units: 64 = one tile. World: x to the east, y to the south, z up. Head: u forward, v to its side, z up.
#include <atomic>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <thread>
#include <vector>
using namespace std;
struct V { float x, y, z; };
static V operator+(V a, V b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; }
static V operator-(V a, V b) { return {a.x - b.x, a.y - b.y, a.z - b.z}; }
static V operator*(V a, float k) { return {a.x * k, a.y * k, a.z * k}; }
static V operator*(V a, V b) { return {a.x * b.x, a.y * b.y, a.z * b.z}; }
static float dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static V cross(V a, V b) { return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x}; }
static float len(V a) { return sqrtf(dot(a, a)); }
static V norm(V a) { return a * (1 / len(a)); }
static float cl(float x, float a = 0, float b = 1) { return x < a ? a : x > b ? b : x; }
static float sstep(float a, float b, float x) { x = cl((x - a) / (b - a)); return x * x * (3 - 2 * x); }
static V mix(V a, V b, float t) { return a * (1 - t) + b * t; }

// ---- noise
static float hash3(int x, int y, int z) {
  unsigned h = (unsigned)x * 374761393u + (unsigned)y * 668265263u + (unsigned)z * 2147483647u;
  h = (h ^ (h >> 13)) * 1274126177u; h ^= h >> 16;
  return (h & 0xffffff) / 16777215.f;
}
static float noise(V p) {
  int x = floorf(p.x), y = floorf(p.y), z = floorf(p.z);
  float fx = p.x - x, fy = p.y - y, fz = p.z - z;
  fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy); fz = fz * fz * (3 - 2 * fz);
  auto L = [](float a, float b, float t) { return a + (b - a) * t; };
  return L(L(L(hash3(x, y, z), hash3(x + 1, y, z), fx), L(hash3(x, y + 1, z), hash3(x + 1, y + 1, z), fx), fy),
           L(L(hash3(x, y, z + 1), hash3(x + 1, y, z + 1), fx), L(hash3(x, y + 1, z + 1), hash3(x + 1, y + 1, z + 1), fx), fy), fz);
}
static float fbm(V p) { return noise(p) * .55f + noise(p * 2.1f + V{7, 3, 1}) * .3f + noise(p * 4.3f + V{1, 9, 4}) * .15f; }

// ---- distance functions
static float box(V p, V c, V h, float r = 1.2f) {
  p = p - c; V q{fabsf(p.x) - h.x + r, fabsf(p.y) - h.y + r, fabsf(p.z) - h.z + r};
  V m{max(q.x, 0.f), max(q.y, 0.f), max(q.z, 0.f)};
  return len(m) + min(max(q.x, max(q.y, q.z)), 0.f) - r;
}
static float cylz(V p, V c, float r, float h, float rd = 1) {
  p = p - c; float a = sqrtf(p.x * p.x + p.y * p.y) - r + rd, b = fabsf(p.z) - h + rd;
  return min(max(a, b), 0.f) + sqrtf(max(a, 0.f) * max(a, 0.f) + max(b, 0.f) * max(b, 0.f)) - rd;
}
static float caps(V p, V a, V b, float r) { V d = b - a, q = p - a; return len(q - d * cl(dot(q, d) / dot(d, d))) - r; }
// Square beam from a to b, half width w, half height h
static float beam(V p, V a, V b, float w, float h, float r = 1) {
  V d = b - a; float L = len(d); d = d * (1 / L);
  V s = norm(cross(d, fabsf(d.z) > .95f ? V{1, 0, 0} : V{0, 0, 1})), t = cross(s, d), q = p - (a + b) * .5f;
  return box({dot(q, d), dot(q, s), dot(q, t)}, {0, 0, 0}, {L / 2, w, h}, r);
}

static float cylx(V p, V c, float r, float l, float rd = 1) { return cylz({p.z, p.y, p.x}, {c.z, c.y, c.x}, r, l, rd); }  // along u
static float cyly(V p, V c, float r, float l, float rd = 1) { return cylz({p.x, p.z, p.y}, {c.x, c.z, c.y}, r, l, rd); }  // along v
static V spin(V p, float a) { float s = sinf(a), c = cosf(a); return {p.x, p.y * c - p.z * s, p.y * s + p.z * c}; }       // around u
static const float PI = 3.14159265f, K = .70710678f;

enum { NONE, IRON, PAINT, TEAM, METAL, DARK, BRASS, RUBBER, GLASS, GREEN, HOLE };
// d: distance, m: material, q: the point as the part sees it at rest, so that dirt moves with the part, of: 0 base, 1 head
struct H {
  float d = 1e9f; int m = NONE; V q{0, 0, 0}; int of = 0; V cur{0, 0, 0}; int part = 0;
  void add(float e, int k) { if (e < d) { d = e; m = k; q = cur; of = part; } }
};
struct Pose { float raise = 0, pitch = 0, recoil = 0, turn = 0; };  // raise: 0 up, 1 down in the base

#include "turrets.h"

struct Turret { const char* name; void (*base)(H&, V); void (*head)(H&, V, const Pose&); Pose (*raising)(float); Pose (*shooting)(int); int frames; V paint; };
static const Turret TURRETS[] = {
  {"projectile", projectileBase, projectileHead, projectileRaising, projectileShooting, 7, {.34f, .052f, .026f}},
  {"drone", droneBase, droneHead, droneRaising, droneShooting, 4, {.052f, .060f, .066f}},
};
static const Turret* T = TURRETS;

struct Shot { float s, c; Pose pose; bool head, base; };
static H scene(const Shot& w, V p) {
  H h; h.cur = p;
  if (w.base) T->base(h, p);
  if (w.head) { h.part = 1; V m{p.x * w.s - p.y * w.c, p.x * w.c + p.y * w.s, p.z}; h.cur = m; T->head(h, m, w.pose); }
  return h;
}
struct RGBA { float r, g, b, a; };
static float shadowRay(const Shot& w, V p, V l, float k, float tmax) {
  float res = 1, t = 2;
  for (int i = 0; i < 50 && t < tmax; i++) {
    V q = p + l * t; if (q.z > 140) break;
    float d = scene(w, q).d; res = min(res, k * d / t);
    if (res < .01f) return 0;
    t += cl(d, 1, 22);
  }
  return cl(res);
}
// Colour of one point of the screen, x and y from the middle of the turret; mask gets the player colour part
static RGBA shade(const Shot& w, float sx, float sy, RGBA& mask) {
  mask = {0, 0, 0, 0};
  V o{sx, sy / K + 140, 140}, d{0, -K, -K}, p = o; float t = 0; H h; bool hit = false;
  for (int i = 0; i < 200; i++) {
    p = o + d * t; if (p.z < 0) break;
    h = scene(w, p); if (h.d < .1f) { hit = true; break; }
    t += h.d * .85f;
  }
  if (!hit) {  // dirt and contact shadow around the base
    if (w.head) return {0, 0, 0, 0};
    V g{sx, sy / K, 0}; float e = max(0.f, scene(w, g).d);
    return {.02f, .017f, .013f, cl(.85f * expf(-e / 5.5f) * (.55f + .9f * noise(g * .5f)) - .03f)};
  }
  if (w.head && !h.of) return {0, 0, 0, 0};  // hidden behind the base
  const float e = .3f; auto D = [&](V q) { return scene(w, q).d; };
  V n = norm({D(p + V{e, 0, 0}) - D(p - V{e, 0, 0}), D(p + V{0, e, 0}) - D(p - V{0, e, 0}), D(p + V{0, 0, e}) - D(p - V{0, 0, e})});
  const V L = norm({-.62f, .22f, .78f});
  float sh = shadowRay(w, p + n * .6f, L, 9, 130), k = 1, acc = 0;
  for (int i = 1; i <= 4; i++) { float r = i * 2.8f; acc += max(0.f, r - D(p + n * r)) / r * k; k *= .72f; }
  float ao = cl(1 - acc * .46f);
  V m = h.q; float grime = fbm(m * .09f), fine = fbm(m * .55f), tiny = noise(m * 1.3f), edge = cl((D(p - n * 1.6f) + 1.6f) / 1.3f);
  V alb, bare{.42f, .40f, .37f}; float spec = .3f, gloss = 24, metal = 0; bool paint = false;
  switch (h.m) {
    case IRON: alb = mix({.062f, .050f, .040f}, {.165f, .138f, .108f}, fine); spec = .5f; metal = .5f; bare = {.33f, .31f, .28f}; break;
    case DARK: alb = mix({.018f, .017f, .016f}, {.05f, .046f, .042f}, fine); spec = .5f; metal = .4f; bare = {.16f, .15f, .14f}; break;
    case METAL: alb = mix({.17f, .16f, .15f}, {.36f, .34f, .31f}, fine); spec = .9f; gloss = 34; metal = .8f; bare = {.7f, .68f, .64f}; break;
    case BRASS: alb = mix({.50f, .29f, .08f}, {.30f, .16f, .045f}, grime); spec = .9f; metal = .8f; bare = {.70f, .46f, .18f}; break;
    case PAINT: alb = mix(T->paint, T->paint * .5f, grime); paint = true; break;
    case TEAM: alb = mix({.60f, .27f, .03f}, {.38f, .16f, .02f}, grime); paint = true; break;
    case GREEN: alb = mix({.10f, .15f, .06f}, {.05f, .08f, .03f}, grime); paint = true; break;
    case RUBBER: alb = {.022f, .021f, .020f}; spec = .15f; gloss = 9; bare = alb * 2; break;
    case GLASS: alb = {.03f, .09f, .12f}; spec = 1.6f; gloss = 60; bare = alb; break;
    default: alb = {.004f, .004f, .004f}; bare = alb; spec = 0;
  }
  float chip = sstep(.57f, .76f, edge * .55f + fine * .62f) * .85f;
  alb = mix(alb, bare, chip);
  float rust = h.m == GLASS || h.m == HOLE || h.m == RUBBER ? 0 : sstep(.47f, .61f, fbm(m * .27f + V{30, 5, 9})) * (paint ? .78f : .6f);
  alb = mix(alb, mix({.21f, .080f, .024f}, {.095f, .040f, .017f}, tiny), rust); spec *= 1 - rust * .7f;
  alb = alb * (((h.of ? .34f : .62f) + 1.05f * grime) * (.70f + .6f * tiny));
  alb = mix(alb, {.026f, .021f, .017f}, (1 - ao) * .75f);
  alb = mix(alb, {.10f, .072f, .045f}, (1 - sstep(4, 26, p.z)) * .32f * fine * (h.of ? 0 : 1));  // mud on the feet
  const V F = norm({.35f, .75f, .55f}), C{0, K, K};
  float dif = cl(dot(n, L)) * sh, fil = cl(dot(n, F)), sky = .5f + .5f * n.z;
  float sp = powf(cl(dot(n, norm(L + C))), gloss) * sh, rim = powf(cl(1 - dot(n, C)), 3) * cl(n.z);
  V light = V{2.75f, 2.6f, 2.35f} * dif + V{.46f, .45f, .46f} * (fil * (.25f + .75f * ao)) + V{.24f, .27f, .33f} * (sky * ao * ao);
  V sc = metal > 0 ? mix({1, 1, 1}, alb * 2.4f, .4f) : V{1, 1, 1};
  V lit = alb * light + sc * (sp * spec * 1.5f + rim * .10f * ao);
  lit = lit * (h.of ? V{1.18f, 1.10f, 1.0f} : V{1.75f, 1.52f, 1.26f});  // the game shows sprites darker and greyer, most of all near the ground
  auto tone = [](float x) { x = x * (1 + x * .12f) / (1 + x * .62f); return powf(cl(x), 1 / 2.2f); };
  if (h.m == TEAM) {  // grey, the game multiplies it with the colour of the player
    float g = tone((.42f * light.y * (.45f + .9f * grime) * (.75f + .5f * tiny) + sp * spec) * 1.25f);
    mask = {g, g, g, cl(1 - chip - rust)};
  }
  return {tone(lit.x), tone(lit.y), tone(lit.z), 1};
}
// Shadow on the ground, light from the west
static float ground(const Shot& w, float sx, float sy) {
  V p{sx, sy / K, 0}, l = norm({-1, 0, 2}); float t = 0;
  for (int i = 0; i < 90; i++) {
    V q = p + l * t; if (q.z > 140) return 0;
    float d = scene(w, q).d; if (d < .5f) return 1;
    t += max(d * .9f, .8f);
  }
  return 0;
}

int main(int c, char** v) {
  if (c < 6) return 1;
  for (auto& t : TURRETS) if (!strcmp(t.name, v[1])) T = &t;
  string mode = v[2], out = v[3]; int ss = atoi(v[4]), th = atoi(v[5]), step = c > 6 ? atoi(v[6]) : 1;
  int dirs = mode == "base" ? 1 : mode == "raise" ? 4 : 64, frames = mode == "base" ? 1 : mode == "raise" ? 8 : T->frames;
  if (mode != "shoot") step = 1;
  const int W = 224, HH = 224, ox = 112, oy = 152, SW = 144, SH = 104, sx0 = 56, sy0 = 56;  // the same in pack.py
  atomic<int> next{0}; vector<thread> pool;
  for (int i = 0; i < th; i++) pool.emplace_back([&] {
    for (int j; (j = next++) < dirs / step * frames;) {
      int dir = j / frames * step, f = j % frames; float a = 2 * PI * dir / dirs;
      Shot w{sinf(a), cosf(a), mode == "raise" ? T->raising(f / (frames - 1.f)) : mode == "shoot" ? T->shooting(f) : Pose{}, mode != "base", true};
      vector<unsigned char> b(W * HH * 4), k(W * HH * 4), g(SW * SH);
      auto put = [&](vector<unsigned char>& t, int at, RGBA s, int n) {
        if (s.a <= 0) return;
        t[at] = 255 * cl(s.r / s.a); t[at + 1] = 255 * cl(s.g / s.a); t[at + 2] = 255 * cl(s.b / s.a); t[at + 3] = 255 * s.a / n;
      };
      for (int y = 0; y < HH; y++) for (int x = 0; x < W; x++) {
        RGBA s{0, 0, 0, 0}, u = s, q, mk;
        for (int n = 0; n < ss * ss; n++) {
          q = shade(w, x + (n % ss + .5f) / ss - ox, y + (n / ss + .5f) / ss - oy, mk);
          s.r += q.r * q.a; s.g += q.g * q.a; s.b += q.b * q.a; s.a += q.a;
          u.r += mk.r * mk.a; u.g += mk.g * mk.a; u.b += mk.b * mk.a; u.a += mk.a;
        }
        put(b, (y * W + x) * 4, s, ss * ss); put(k, (y * W + x) * 4, u, ss * ss);
      }
      Shot only = w; only.base = !w.head;
      for (int y = 0; y < SH; y++) for (int x = 0; x < SW; x++) {
        float s = 0; for (int n = 0; n < 4; n++) s += ground(only, (x + n % 2 * .5f + .25f - sx0) * 2, (y + n / 2 * .5f + .25f - sy0) * 2);
        g[y * SW + x] = 255 * s / 4;
      }
      char name[64]; snprintf(name, 64, "/%s-%02d-%d.", mode.c_str(), dir, f);
      auto save = [&](const char* e, vector<unsigned char>& t) { FILE* o = fopen((out + name + e).c_str(), "wb"); fwrite(t.data(), 1, t.size(), o); fclose(o); };
      save("rgba", b); save("mask", k); save("shadow", g);
    }
  });
  for (auto& t : pool) t.join();
}
