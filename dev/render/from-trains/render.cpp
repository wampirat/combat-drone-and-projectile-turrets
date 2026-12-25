// Renders the machine that sits on top of a vanilla cargo wagon, seen by Factorio's train camera.
// Usage: render <wagon> <outdir> <samples per axis> <threads> <frame,frame,...|all> <body|motion|whole|icon|shadow|slope|head|lens>
// head: the turning head of the defense wagon, 64 directions over a full turn; lens: only its lens, as a mask for the glow.
// body with X0,Y0,X1,Y1 in the environment variable WINDOW renders only that part of the canvas
// Writes raw RGBA frames; pack.py turns them into sprite sheets.
// Units: 64 = one tile. u = along the wagon, v = across it, z = up. The roof of the wagon is at z = 109.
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

enum { NONE, WAGON, STEEL, YELLOW, METAL, CYAN, ORE, BLACK, RED, LAMP, COAL, BRICK, FIRE, WHITE, COPPER, GREEN, GLASS, CRATE, LASER, SAND, PURPLE, GLOW, MOVING = 32 };  // MOVING is added to the material of animated parts
struct H { float d; int m; void add(float e, int k) { if (e < d) { d = e; m = k; } } };

// The vanilla wagon body, used only to hide what is behind it and to catch shadows
static bool fluid = false;
static float wagonBody(V p) {
  if (fluid) {  // three tanks in a frame
    float u = fabsf(p.x), t = hypotf(u - 128 * roundf(min(u / 128, 1.f)), p.y);
    return min(max(max(t - 57, p.z - 112), (t + p.z - 157) * .707f), max(max(u - 200, fabsf(p.y) - 56), p.z - 72));
  }
  float u = fabsf(p.x), v = fabsf(p.y);
  float side = (v - 30) * .866f + (p.z - 109) * .5f;  // sloped side panels
  float end = (u - 187) * .92f + (p.z - 109) * .39f;
  return max(max(side, end), max(p.z - 109, max(v - 64, u - 212)));
}

static bool iconOnly = false;    // only the centre machine, without the wagon
enum { BODY, MOTION, WHOLE };    // body without the moving part, only the moving part, both
static int part = WHOLE;
static bool lensOnly = false;
static thread_local float turn;  // angle of the moving part

// Jittered lumps on a grid, heaped around c. du, dv = size of the heap
static float lumps(V r, V c, float du, float dv, float top, float heap) {
  const float G = 10.5f;
  int gx = floorf(r.x / G), gy = floorf(r.y / G);
  float e = 1e9f;
  for (int i = -1; i <= 1; i++) for (int j = -1; j <= 1; j++) {
    int X = gx + i, Y = gy + j;
    float hr = hash3(X, Y, 3);
    V m{(X + .25f + .5f * hash3(X, Y, 1)) * G, (Y + .25f + .5f * hash3(X, Y, 2)) * G, 0};
    float x = (m.x - c.x) / du, y = (m.y - c.y) / dv;
    m.z = top - heap * (x * x + y * y) + 3 * hr;
    V n = r - m;
    float R2 = 6 + 2.6f * hr, cut = max(fabsf(n.x * .8f + n.y * .6f), max(fabsf(n.y * .8f - n.z * .6f), fabsf(n.z * .8f + n.x * .5f)));
    e = min(e, max(len(n) - R2, cut - R2 * .8f));
  }
  return e;
}
// An open bin on each end of the wagon, with a chute from the middle
static void hopper(H& h, V p, float c, int load, int trim) {
  V a{fabsf(p.x), fabsf(p.y), p.z}, r = p.x < 0 ? V{-p.x, -p.y, p.z} : p;
  float g = box(a, {c, 0, 122}, {52, 48, 22}, 0);
  if (g > 12) { h.add(g, STEEL); return; }
  float fl = (p.z - 121) * .22f;
  V o{fabsf(a.x - c), a.y, p.z};
  float outer = max(max((o.x - 40 - fl) * .97f, (o.y - 27 - fl) * .97f), fabsf(p.z - 121) - 11);
  float inner = max(max((o.x - 36 - fl) * .97f, (o.y - 23 - fl) * .97f), 114 - p.z);
  h.add(max(outer, -inner), STEEL);
  h.add(max(max(max(o.x - 44, o.y - 31), fabsf(p.z - 132) - 2.2f), -max(o.x - 38.5f, o.y - 25.5f)), trim);
  for (int i = 0; i < 2; i++) h.add(beam(o, {i ? 32.f : 11.f, 27, 111}, {i ? 32.f : 11.f, 31, 131}, 1.8f, 2.2f), trim);
  h.add(beam(a, {c, 30, 111}, {c, 47, 82}, 2.4f, 7), STEEL);
  if (inner < 12) h.add(max(lumps(r, {c, 0}, 36, 24, 135, 8), max(o.x - 38, o.y - 25)) * .8f, load);
  h.add(beam(a, {c - 63, 0, 124}, {c - 35, 0, 139}, 13, 2), STEEL);
  h.add(beam(a, {c - 65, 13, 126}, {c - 35, 13, 142}, 1.8f, 4), trim);
}

static H mining(V p) {
  H h{1e9f, NONE};
  V a{fabsf(p.x), fabsf(p.y), p.z};
  V r = p.x < 0 ? V{-p.x, -p.y, p.z} : p;  // 180 degree symmetry: front equals back
  float g = box(p, {0, 0, 150}, {66, 72, 78}, 0);
  if (g > 12) h.add(g, STEEL);
  else {
    // deck with a round collar for the drill
    float deck = box(a, {0, 0, 113}, {57, 36, 5}, 1.5f);
    deck = max(deck, -cylz(p, {0, 0, 118}, 19, 9, 0));
    h.add(deck, STEEL);
    h.add(max(cylz(p, {0, 0, 119}, 25, 4), -cylz(p, {0, 0, 119}, 19, 9, 0)), YELLOW);
    h.add(box(a, {57, 0, 115}, {2.5f, 37, 6}), YELLOW);
    // straps down the sides of the wagon
    h.add(beam(a, {49, 33, 113}, {49, 66, 56}, 2.6f, 6), STEEL);
    h.add(beam(a, {49, 50, 86}, {49, 60, 68}, 4, 4.5f), YELLOW);
    // legs
    V f{47, 31, 118}, t{17, 13, 187};
    h.add(box(a, {47, 31, 121}, {8, 7, 5}), STEEL);
    h.add(beam(a, f, t, 4.2f, 4.8f), YELLOW);
    h.add(beam(a, f + (t - f) * .02f, f + (t - f) * .4f, 5.6f, 6), STEEL);
    h.add(beam(a, f + (t - f) * .62f, f + (t - f) * .7f, 5.4f, 5.8f), METAL);
    // braces between the legs
    V k = f + (t - f) * .52f;
    h.add(caps(a, {k.x, 0, k.z}, k, 1.8f), METAL);
    // crown, motor
    h.add(box(a, {0, 0, 191}, {25, 17, 7}, 2.5f), YELLOW);
    h.add(box(a, {25, 0, 191}, {5, 10, 5}, 1.5f), CYAN);
    h.add(box(a, {0, 17, 191}, {11, 3.5f, 4.5f}, 1.5f), CYAN);
    h.add(cylz(p, {0, 0, 203}, 13, 7, 1.5f), STEEL);
    float ang = atan2f(p.y, p.x);
    h.add((cylz(p, {0, 0, 204}, 14.5f, 4, .5f) + .45f * (1 + cosf(ang * 16))) * .7f, METAL);
    h.add(cylz(p, {0, 0, 211.5f}, 8, 2.5f), YELLOW);
    // hydraulic rams
    h.add(caps(a, {33, 0, 118}, {27, 0, 152}, 3.4f), STEEL);
    h.add(caps(a, {27, 0, 150}, {21, 0, 184}, 1.9f), METAL);
    // drill: chuck and a double screw, narrower at the bottom
    h.add(cylz(p, {0, 0, 180}, 11, 6), STEEL);
    h.add(cylz(p, {0, 0, 172.5f}, 8.5f, 3), RED);
    float rad = sqrtf(p.x * p.x + p.y * p.y), R = 11 + 7 * cl((p.z - 108) / 50);
    if (rad < 30) {
      const float pitch = 21;
      float w = p.z - (ang + turn) / 6.2831853f * pitch * 2;
      w -= pitch * roundf(w / pitch);
      float blade = max(max(fabsf(w) - 2.f - .16f * (R - rad), rad - R), max(p.z - 170, 100 - p.z));
      if (part != BODY) h.add(blade * .55f, METAL + MOVING);
      h.add(cylz(p, {0, 0, 138}, R * .48f, 34), STEEL + MOVING);
    }
    // hoses
    h.add(caps(r, {12, 14, 196}, {34, 25, 178}, 2.1f), RED);
    h.add(caps(r, {34, 25, 178}, {40, 12, 150}, 2.1f), RED);
    h.add(caps(r, {40, 12, 150}, {44, 14, 116}, 2.1f), RED);
    h.add(box(r, {44, -14, 121}, {6, 8, 6}), CYAN);
  }
  if (iconOnly) return h;
  hopper(h, p, 125, ORE, YELLOW);
  // work lamps on the deck corners
  h.add(box(a, {58, 26, 124}, {3, 5, 3.5f}), BLACK);
  h.add(box(a, {61, 26, 124}, {1, 3.6f, 2.4f}, .5f), LAMP);
  return h;
}

#include "scenes.h"

struct Named { const char* name; H (*f)(V); };
static const Named SCENES[] = {
  {"mining-wagon", mining}, {"tender-wagon", tender}, {"burner-wagon", burner}, {"furnace-wagon", furnace}, {"assembler-wagon", assembler},
  {"power-plant-wagon", power}, {"defense-wagon", defense}, {"lab-wagon", lab}, {"refinery-wagon", refinery}, {"chemical-wagon", chemical},
  {"radar-wagon", radar}, {"pumpjack-wagon", pumpjack}
};
static H (*scene)(V) = mining;
static const int PHASES = 8;

// Sloped pictures for ramps, numbered like the vanilla ones: 0-39 north and 40-79 east, each from 25 degrees up to 25 degrees down
static bool sloped = false;
static float slopeOf(int i) { i %= 40; return (i < 20 ? 25 - 1.25f * i : -1.25f * (i - 19)) * 3.14159265f / 180; }
struct View {
  float s, c, st, dy, ps, pc, pt;  // p*: sine, cosine and tangent of the slope
  explicit View(int i, int n = 128) {
    float t = 3.14159265f * i / n, a = 0;
    if (sloped) { t = i < 40 ? 0 : 3.14159265f / 2; a = slopeOf(i); }
    s = sinf(t); c = cosf(t); ps = sinf(a); pc = cosf(a); pt = tanf(a);
    st = 1 + .245f * c * c;  // vanilla wagons are drawn longer when they point north; fitted to the vanilla sprites
    // The vanilla fluid wagon is drawn higher when it points north, its shadow is not. Measured from the lid of the middle tank
    dy = !fluid ? 0 : !sloped ? -9 * fabsf(c * c * c) : i < 40 ? cl(-9 + .3f * a * 57.2958f, -12, -5) : 0;  // for the cargo wagon this was -10 * |c|, which put the machine beside the middle of the roof on diagonal track
  }
  static View head(int i) {  // a turn on the spot, without the stretching of the wagons
    View w(0); float t = 2 * 3.14159265f * i / 64;
    w.s = sinf(t); w.c = cosf(t); w.st = 1; w.dy = 0;
    return w;
  }
  // The slope turns the wagon around a point 3 above the ground, measured from the vanilla sprites
  V model(V p) const {
    float u = p.x * s - p.y * c, z = p.z - 3;
    return {(u * pc + z * ps) / st, p.x * c + p.y * s, 3 + z * pc - u * ps};
  }
  // A direction given for level track, turned with the wagon
  V tilt(V d) const {
    float u = d.x * s - d.y * c, v = d.x * c + d.y * s, r = u * pc - d.z * ps;
    return {r * s + v * c, v * s - r * c, u * ps + d.z * pc};
  }
  float top() const { return sloped ? 330 : 222; }
  float bottom() const { return sloped ? -120 : 0; }
};
static H mapAll(const View& w, V p) { V m = w.model(p); H h = scene(m); if (!iconOnly) h.add(wagonBody(m), WAGON); return h; }
static const float K = .70710678f;
struct RGBA { float r, g, b, a; };

static float shadowRay(const View& w, V p, V l, float k, float tmax, bool body) {
  float res = 1, t = 2.5f;
  for (int i = 0; i < 48 && t < tmax; i++) {
    V q = p + l * t;
    if (q.z > w.top()) break;
    float d = body ? mapAll(w, q).d : scene(w.model(q)).d;
    res = min(res, k * d / t);
    if (res < .01f) return 0;
    t += cl(d, 1.2f, 25);
  }
  return cl(res);
}
static RGBA shade(const View& w, float sx, float sy) {
  sy -= w.dy;
  V o{sx, sy / K + w.top(), w.top()}, d{0, -K, -K}, p = o;
  float t = 0; H h{0, NONE}; bool hit = false;
  for (int i = 0; i < 160; i++) {
    p = o + d * t;
    if (p.z < w.bottom()) break;
    h = mapAll(w, p);
    if (h.d < .12f) { hit = true; break; }
    t += h.d * .9f;
  }
  if (!hit) return {0, 0, 0, 0};
  bool moving = h.m & MOVING;
  h.m &= MOVING - 1;
  if (part == MOTION && !moving) return {0, 0, 0, 0};
  if (lensOnly) return {1, 1, 1, h.m == LASER ? 1.f : 0.f};
  const float e = .35f;
  auto D = [&](V q) { return mapAll(w, q).d; };
  V n = norm({D(p + V{e, 0, 0}) - D(p - V{e, 0, 0}), D(p + V{0, e, 0}) - D(p - V{0, e, 0}), D(p + V{0, 0, e}) - D(p - V{0, 0, e})});
  const V L = norm({-.62f, .22f, .78f});
  float sh = shadowRay(w, p + n * .6f, L, 9, 160, h.m != WAGON), ao, k = 1, acc = 0;
  for (int i = 1; i <= 4; i++) {
    float r = i * 3.2f, dd = h.m == WAGON ? scene(w.model(p + n * r)).d : D(p + n * r);
    acc += max(0.f, r - dd) / r * k; k *= .72f;
  }
  ao = cl(1 - acc * .42f);
  if (h.m == WAGON) return {0, 0, 0, cl((1 - (.38f + .62f * sh) * (.3f + .7f * ao)) * .9f) * sstep(52, 66, w.model(p).z) * (1 - sstep(176, 190, fabsf(w.model(p).x)))};

  V m = w.model(p);
  if (moving) { float a = cosf(turn), b = sinf(turn); m = {m.x * a - m.y * b, m.x * b + m.y * a, m.z}; }
  float grime = fbm(m * .09f), fine = fbm(m * .55f), tiny = noise(m * 1.3f);
  float edge = cl((D(p - n * 1.8f) + 1.8f) / 1.4f);  // > 0 close to outer edges
  V alb, bare{.40f, .38f, .36f}; V glow{0, 0, 0}; float spec = .3f, gloss = 24, metal = 0;
  switch (h.m) {
    case STEEL: alb = mix({.040f, .036f, .034f}, {.105f, .088f, .074f}, fine); spec = .5f; metal = .5f; bare = {.27f, .25f, .23f}; break;
    case YELLOW: alb = mix({.74f, .34f, .018f}, {.46f, .19f, .014f}, grime); spec = .28f; break;
    case METAL: alb = mix({.17f, .165f, .16f}, {.36f, .34f, .32f}, fine); spec = .9f; gloss = 34; metal = .8f; bare = {.7f, .68f, .65f}; break;
    case CYAN: alb = mix({.03f, .25f, .32f}, {.02f, .14f, .19f}, grime); break;
    case ORE: alb = mix({.035f, .065f, .095f}, {.15f, .22f, .28f}, fine); spec = .3f; gloss = 10; bare = {.26f, .33f, .38f}; break;
    case RED: alb = {.42f, .075f, .03f}; spec = .4f; break;
    case COAL: alb = mix({.012f, .012f, .013f}, {.028f, .028f, .031f}, fine); spec = .22f; gloss = 9; bare = {.045f, .045f, .05f}; break;
    case BRICK: {
      float bz = m.z / 5.5f, row = floorf(bz), bu = (fabsf(w.model(n).y) > fabsf(w.model(n).x) ? m.x : m.y) / 11 + .5f * (((int)row) & 1);
      alb = mix({.23f, .155f, .10f}, {.36f, .27f, .19f}, hash3(floorf(bu), row, 5));
      if (bz - row < .16f || bu - floorf(bu) < .09f) alb = alb * .35f;
      bare = alb; spec = .06f; break;
    }
    case WHITE: alb = mix({.58f, .57f, .54f}, {.36f, .34f, .31f}, grime); spec = .25f; bare = {.22f, .20f, .18f}; break;
    case COPPER: alb = mix({.46f, .17f, .07f}, {.28f, .10f, .045f}, grime); spec = .8f; metal = .8f; bare = {.62f, .30f, .16f}; break;
    case GREEN: alb = mix({.10f, .27f, .06f}, {.05f, .15f, .035f}, grime); break;
    case CRATE: alb = mix({.30f, .18f, .08f}, {.17f, .10f, .045f}, fine); spec = .05f; if (fabsf(m.x / 7 - roundf(m.x / 7)) < .09f) alb = alb * .4f; bare = alb * 1.3f; break;
    case SAND: alb = mix({.33f, .26f, .15f}, {.22f, .17f, .10f}, fine); spec = .03f; bare = alb; break;
    case PURPLE: alb = mix({.26f, .06f, .36f}, {.14f, .03f, .21f}, grime); break;
    case GLASS: alb = {.03f, .10f, .15f}; spec = 1.6f; gloss = 60; bare = alb; glow = {.02f, .11f, .16f}; break;
    case GLOW: alb = {.05f, .20f, .03f}; spec = 1; gloss = 50; bare = alb; glow = V{.10f, .42f, .04f} * (.6f + .8f * fine); break;
    case FIRE: alb = {.3f, .08f, .02f}; bare = alb; glow = V{2.4f, .50f, .035f} * (.35f + 1.1f * fine); break;
    case LASER: alb = {.3f, .03f, .02f}; bare = alb; glow = {1.6f, .16f, .08f}; break;
    case BLACK: alb = {.05f, .05f, .05f}; break;
    default: return {1, .95f, .75f, 1};  // lamp
  }
  alb = mix(alb, bare, sstep(.62f, .80f, edge * .55f + fine * .62f) * .85f);
  if (h.m == YELLOW || h.m == CYAN || h.m == GREEN || h.m == PURPLE || h.m == WHITE) {
    float rust = sstep(.54f, .68f, fbm(m * .27f + V{30, 5, 9}));
    alb = mix(alb, {.13f, .065f, .03f}, rust * (h.m == WHITE ? .4f : .75f)); spec *= 1 - rust * .7f;
  }
  alb = alb * ((.45f + .9f * grime) * (.78f + .44f * tiny));
  if (h.m != ORE && fabsf(n.z) > .8f) {  // panel seams on flat tops
    float su = fabsf(m.x) / 19, sv = fabsf(m.y + 9) / 18; su = fabsf(su - roundf(su)) * 19; sv = fabsf(sv - roundf(sv)) * 18;
    if (h.m == STEEL && min(su, sv) < .8f) alb = alb * .35f;
    else if (h.m == STEEL && hypotf(su - 3.5f, sv - 3.5f) < 1.3f) alb = alb * 2.6f;  // rivets
  }
  alb = mix(alb, {.028f, .022f, .018f}, (1 - ao) * .75f);

  const V F = norm({.35f, .75f, .55f}), C{0, K, K};
  float dif = cl(dot(n, L)) * sh, fil = cl(dot(n, F)), sky = .5f + .5f * n.z;
  float sp = powf(cl(dot(n, norm(L + C))), gloss) * sh, rim = powf(cl(1 - dot(n, C)), 3) * cl(n.z);
  V lit = alb * (V{2.75f, 2.6f, 2.35f} * dif + V{.46f, .45f, .46f} * (fil * (.25f + .75f * ao)) + V{.24f, .27f, .33f} * (sky * ao * ao));
  V sc = metal > 0 ? mix({1, 1, 1}, alb * 2.4f, .4f) : V{1, 1, 1};
  lit = lit + sc * (sp * spec * 1.5f + rim * .10f * ao) + glow;
  auto tone = [](float x) { x = x * (1 + x * .12f) / (1 + x * .62f); return powf(cl(x), 1 / 2.2f); };
  return {tone(lit.x), tone(lit.y), tone(lit.z), 1};
}
// Shadow on the ground: light from the west. The slope is measured from the vanilla wagon, so both shadows match
static float ground(const View& w, float sx, float sy) {
  float gy = (sy / K + w.pt * sx * w.s) / (1 + w.pt * w.c);  // on a ramp the ground is as steep as the wagon
  V p{sx, gy, w.pt * (sx * w.s - gy * w.c)}, l = w.tilt(norm({-1, 0, 2})); float t = 0;
  for (int i = 0; i < 90; i++) {
    V q = p + l * t;
    if (w.model(q).z > 222) return 0;
    float d = scene(w.model(q)).d;
    if (d < .5f) return 1;
    t += max(d, .8f);
  }
  return 0;
}

static void save(const string& dir, int f, const char* ext, const vector<unsigned char>& b) {
  char n[32]; snprintf(n, 32, "/%03d.%s", f, ext);
  FILE* o = fopen((dir + n).c_str(), "wb"); fwrite(b.data(), 1, b.size(), o); fclose(o);
}
int main(int c, char** v) {
  if (c < 7) return 1;
  string out = v[2]; int ss = atoi(v[3]), th = atoi(v[4]); string mode = v[6];
  vector<int> fr;
  if (!strcmp(v[5], "all")) for (int i = 0; i < (mode == "head" || mode == "lens" ? 64 : 128); i++) fr.push_back(i);
  else for (char* t = strtok(v[5], ","); t; t = strtok(0, ",")) fr.push_back(atoi(t));
  sloped = mode == "slope";
  if (sloped && !strcmp(v[5], "all")) { fr.clear(); for (int i = 0; i < 80; i++) fr.push_back(i); }  // ramps need nearly all: 23.5 degrees, because heights are not shortened on the screen
  bool found = false;
  for (auto& w : SCENES) if (w.name == string(v[1])) { scene = w.f; found = true; }
  if (!found) return 2;
  fluid = !strcmp(v[1], "pumpjack-wagon");
  // body: canvas 480 x 448, wagon origin at (240, 310), and a shadow of 400 x 224 at half resolution, origin at (140, 110)
  // motion: PHASES canvases of 48 x 112 stacked in one file, origin at (24, 160)
  lensOnly = mode == "lens";
  const bool turning = mode == "head" || lensOnly; if (turning) scene = turret;
  // the turret of the defense wagon is an entity of its own, also on ramps
  iconOnly = mode == "icon" || turning; part = mode == "body" || (sloped && scene == defense) ? BODY : mode == "motion" ? MOTION : WHOLE;
  float zoom = mode == "icon" ? 2 : 1;
  int W = 480 * zoom, Hh = 448 * zoom, ox = 240, oy = 310, phases = 1;
  int sW = 400, sH = 224, sy0 = 110, sx0 = 140;
  if (sloped) { Hh = 512; sH = 320; sy0 = 160; }  // slope: canvas 480 x 512, origin (240, 310); shadow 400 x 320, origin (140, 160); moving parts included
  if (part == MOTION) { W = 48; Hh = 112; ox = 24; oy = 160; phases = PHASES; }
  // head: canvas 160 x 224, axis at (80, 200), z = 0; shadow of 200 x 112 at half resolution, origin at (30, 60)
  if (turning) { W = 160; Hh = 224; ox = 80; oy = 200; sW = 200; sH = 112; sx0 = 30; sy0 = 60; }
  int wx0 = 0, wy0 = 0, wx1 = W, wy1 = 1 << 30;
  if (const char* e = getenv("WINDOW")) sscanf(e, "%d,%d,%d,%d", &wx0, &wy0, &wx1, &wy1);
  atomic<int> next{0}; vector<thread> pool;
  for (int k = 0; k < th; k++) pool.emplace_back([&] {
    for (int j; (j = next++) < (int)fr.size();) {
      View w = turning ? View::head(fr[j]) : View(fr[j]);
      vector<unsigned char> b(W * Hh * phases * 4);
      if (mode != "shadow") for (int y = 0; y < Hh * phases; y++) for (int x = 0; x < W; x++) {
        turn = 3.14159265f * (y / Hh) / phases;  // the double screw looks the same after half a turn
        if (x < wx0 || x >= wx1 || y < wy0 || y >= wy1) continue;
        RGBA s{0, 0, 0, 0};
        int cnt = 0;
        for (int k = 0; k < ss * ss; k++) {
          if (ss == 3 && k == 4 && s.a < 1e-3f) break;  // corners first: skip the rest where nothing is there
          static const int order[9] = {0, 2, 6, 8, 1, 3, 4, 5, 7};
          int a = ss == 3 ? order[k] : k; cnt++;
          RGBA q = shade(w, (x + (a % ss + .5f) / ss) / zoom - ox, (y % Hh + (a / ss + .5f) / ss) / zoom - oy);
          s.r += q.r * q.a; s.g += q.g * q.a; s.b += q.b * q.a; s.a += q.a;
        }
        if (s.a <= 0) continue;
        unsigned char* o = &b[(y * W + x) * 4];
        o[0] = 255 * cl(s.r / s.a); o[1] = 255 * cl(s.g / s.a); o[2] = 255 * cl(s.b / s.a); o[3] = 255 * s.a / cnt;
      }
      if (mode != "shadow") save(out, fr[j], part == MOTION ? "motion" : "rgba", b);
      if (part == MOTION || mode == "icon" || lensOnly) continue;
      vector<unsigned char> g(sW * sH);
      for (int y = 0; y < sH; y++) for (int x = 0; x < sW; x++) {
        float s = 0;
        for (int a = 0; a < 4; a++) s += ground(w, (x + a % 2 * .5f + .25f - sx0) * 2, (y + a / 2 * .5f + .25f - sy0) * 2);
        g[y * sW + x] = 255 * s / 4;
      }
      save(out, fr[j], "shadow", g);
    }
  });
  for (auto& t : pool) t.join();
}
