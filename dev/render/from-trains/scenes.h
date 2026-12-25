// The machines of the other wagons. Included by render.cpp.
// a = mirrored in both axes, r = folded by a 180 degree turn at u = 0, s = the same at v = 0. Front must equal back.
struct P3 { V a, r, s; explicit P3(V p) : a{fabsf(p.x), fabsf(p.y), p.z}, r(p.x < 0 ? V{-p.x, -p.y, p.z} : p), s(p.y < 0 ? V{-p.x, -p.y, p.z} : p) {} };
// Skips a group of parts when the point is far from its bounding box
static bool nearBox(H& h, V p, V c, V b) { float g = box(p, c, b, 0); if (g > 12) { h.add(g, STEEL); return false; } return true; }
static float cylx(V p, V c, float r, float l, float rd = 1) { return cylz({p.z, p.y, p.x}, {c.z, c.y, c.x}, r, l, rd); }  // along the wagon
static float cyly(V p, V c, float r, float l, float rd = 1) { return cylz({p.x, p.z, p.y}, {c.x, c.z, c.y}, r, l, rd); }  // across it
static float ball(V p, V c, float r) { return len(p - c) - r; }
static float ring(V p, V c, float R, float r) { p = p - c; return hypotf(hypotf(p.x, p.y) - R, p.z) - r; }

// Steel deck with a coloured edge and straps down the sides of the wagon, around u = c
static void deck(H& h, V a, float c, float hu, float hv, int trim) {
  V q{fabsf(a.x - c), a.y, a.z};
  if (!nearBox(h, q, {0, 0, 88}, {hu + 6, 72, 40})) return;
  h.add(box(q, {0, 0, 113}, {hu, hv, 5}, 1.5f), STEEL);
  h.add(box(q, {hu, 0, 115}, {2.5f, hv + 1, 5.5f}), trim);
  h.add(box(q, {0, hv, 114}, {hu, 1.8f, 4}), trim);
  h.add(beam(q, {hu - 8, 33, 113}, {hu - 8, 66, 56}, 2.6f, 6), STEEL);
  h.add(beam(q, {hu - 8, 50, 86}, {hu - 8, 60, 68}, 4, 4.5f), trim);
}

static H tender(V p) {
  H h{1e9f, NONE}; P3 q(p); V a = q.a;
  if (!iconOnly) hopper(h, p, 125, COAL, RED);
  deck(h, a, 0, 57, 36, RED);
  if (nearBox(h, p, {0, 0, 145}, {60, 40, 34})) {
    // drums of fuel in a rack, and a bunker of coal between them
    for (int i = 0; i < 2; i++) {
      V c{40, 0, i ? 142.f : 125.f}; float d = cyly(a, c, 9.5f, 27, 2);
      h.add(d, i ? YELLOW : RED);
      h.add(max(cyly(a, c, 10.4f, 21), -cyly(a, c, 20, 18, 0)), METAL);
      h.add(max(cyly(a, c, 10.4f, 9), -cyly(a, c, 20, 6, 0)), METAL);
      h.add(cyly(a, c, 4, 28.5f), BLACK);
    }
    h.add(box(a, {53, 22, 136}, {2, 3, 20}), STEEL);
    h.add(box(a, {27, 22, 136}, {2, 3, 20}), STEEL);
    h.add(beam(a, {27, 22, 155}, {53, 22, 155}, 3, 2), RED);
    float in = max(max(a.x - 21, a.y - 27), 116 - p.z);
    h.add(max(max(max(a.x - 24, a.y - 30), fabsf(p.z - 130) - 14), -in), STEEL);
    h.add(max(max(max(a.x - 26, a.y - 32), fabsf(p.z - 143) - 2.2f), -max(a.x - 21, a.y - 27)), YELLOW);
    if (in < 12) h.add(max(lumps(q.r, {0, 0}, 24, 30, 147, 9), max(a.x - 21.5f, a.y - 27.5f)) * .8f, COAL);
  }
  return h;
}

static H burner(V p) {
  H h{1e9f, NONE}; P3 q(p); V a = q.a;
  if (!iconOnly) hopper(h, p, 125, ORE, YELLOW);
  deck(h, a, 0, 57, 36, YELLOW);
  if (nearBox(h, p, {0, 0, 165}, {58, 42, 58})) {
    // brick furnace with a glowing mouth on both sides and two chimneys
    float taper = (p.z - 118) * .16f, body = max(max(a.x + taper - 44, a.y + taper - 32) * .97f, fabsf(p.z - 138) - 21);
    float mouth = max(max(hypotf(a.x, max(p.z - 128, 0.f)) - 15, 119 - p.z), 24 - a.y);
    h.add(max(body, -mouth), BRICK);
    h.add(box(a, {0, 20, 130}, {17, 5, 14}), FIRE);
    float arch = max(max(fabsf(hypotf(a.x, max(p.z - 128, 0.f)) - 16.5f) - 2.2f, 118 - p.z), fabsf(a.y - 31) - 3);
    h.add(arch, STEEL);
    for (int i = -1; i <= 1; i++) h.add(caps({p.x, a.y, p.z}, {i * 7.f, 30, 118}, {i * 7.f, 28.5f, 143}, 1), BLACK);
    h.add(box(a, {0, 0, 160}, {39, 27, 3}, 1.5f), STEEL);
    h.add(box(a, {39, 24, 138}, {4, 4, 21}), STEEL);
    h.add(max(cylz(a, {21, 0, 183}, 11, 24), -cylz(a, {21, 0, 200}, 8, 12)), STEEL);
    h.add(max(cylz(a, {21, 0, 205}, 13, 3.5f), -cylz(a, {21, 0, 205}, 8, 9)), YELLOW);
    h.add(cylz(a, {21, 0, 170}, 13, 3), METAL);
    h.add(cylz(a, {21, 0, 196}, 8, 3), FIRE);
    h.add(cylx(a, {0, 0, 178}, 4, 21), METAL);
  }
  return h;
}

static H furnace(V p) {
  H h{1e9f, NONE}; P3 q(p); V a = q.a;
  deck(h, a, 0, 57, 36, YELLOW);
  if (nearBox(h, p, {0, 0, 145}, {58, 42, 36})) {
    float ch = max(max(a.x - 48, a.y - 32), (a.x - 48 + p.z - 158) * .707f + 5);
    h.add(max(max(ch, fabsf(p.z - 138) - 20), (a.y - 32 + p.z - 158) * .707f + 4), WHITE);
    // glowing heater slots on the sides
    h.add(box(a, {0, 32, 134}, {32, 2, 10}), BLACK);
    float bx = a.x - 7 * roundf(a.x / 7); if (a.x < 30) h.add(max(fabsf(bx) - 1.6f, box(a, {0, 34, 134}, {30, 1.2f, 8.5f})), FIRE);
    // two fans on the roof
    V c{22, 0, 159}; float ro = hypotf(a.x - c.x, a.y), an = atan2f(q.r.y, q.r.x - c.x);
    h.add(max(fabsf(ro - 17) - 2.2f, fabsf(p.z - 160) - 4), YELLOW);
    h.add(cylz(a, {22, 0, 158.5f}, 15, 1), BLACK);
    float bl = fabsf(sinf(an * 2.5f)) * ro * .35f - 2.2f; h.add(max(max(bl, ro - 14.5f), fabsf(p.z - 161.5f) - 1.2f) * .7f, METAL);
    h.add(cylz(a, {22, 0, 162}, 4.5f, 2.5f), YELLOW);
    h.add(box(a, {0, 0, 163}, {3.5f, 24, 5}), STEEL);
    h.add(box(a, {50, 0, 132}, {5, 20, 12}), STEEL);
  }
  if (iconOnly) return h;
  deck(h, a, 125, 46, 30, YELLOW);
  if (nearBox(h, a, {125, 0, 130}, {48, 34, 22})) {
    // copper coils between white end caps
    for (int i = 0; i < 2; i++) {
      V c{108.f + i * 34, 0, 131};
      h.add(cyly(a, c, 11 + .9f * cosf(a.y * 2.0f), 19) * .6f, COPPER);
      h.add(cyly({a.x, a.y - 21, a.z}, c, 14, 3), WHITE);
      h.add(cyly({a.x, a.y - 24, a.z}, c, 5, 2.5f), METAL);
    }
    h.add(caps(a, {62, 12, 126}, {97, 12, 126}, 3), RED);
    h.add(box(a, {125, 0, 121}, {40, 22, 4}), STEEL);
  }
  return h;
}

static float gear(V p, V c, float R, float hz, int n) {
  V d = p - c; float ro = hypotf(d.x, d.y), an = atan2f(d.y, d.x);
  float rim = R + 2.6f * cl(cosf(an * n) * 2.2f, -1, 1);
  return max(max(ro - rim, fabsf(d.z) - hz), R * .30f - ro) * .75f;
}
static H assembler(V p) {
  H h{1e9f, NONE}; P3 q(p); V a = q.a;
  deck(h, a, 0, 57, 36, GREEN);
  if (nearBox(h, p, {0, 0, 145}, {58, 42, 38})) {
    // housing with cut corners, a big gear on top
    float b = max(max(a.x - 48, a.y - 33), (a.x + a.y - 66) * .707f);
    h.add(max(b, fabsf(p.z - 132) - 14), GREEN);
    h.add(max(b + 3, fabsf(p.z - 148) - 3), STEEL);
    h.add(max(b - 1.5f, fabsf(p.z - 124) - 2), STEEL);
    h.add(gear(p, {0, 0, 156}, 26, 4, 12), METAL);
    h.add(gear(p, {0, 0, 161}, 15, 3, 8), YELLOW);
    h.add(cylz(p, {0, 0, 163}, 6, 6), STEEL);
    h.add(gear(q.r, {37, 0, 155}, 8, 3, 6), METAL);
    h.add(cylz(a, {37, 0, 157}, 3, 4), STEEL);
    h.add(box(a, {0, 33, 135}, {17, 2, 7}), BLACK);
    h.add(box(a, {0, 34, 135}, {14, 1.6f, 4.5f}), GLASS);
    h.add(cylz(a, {38, 23, 150}, 4, 10), METAL);
  }
  if (iconOnly) return h;
  deck(h, a, 125, 46, 30, GREEN);
  if (nearBox(h, a, {118, 0, 145}, {56, 34, 38})) {
    // robot arm, crates and a stack of plates
    V r = q.r;
    h.add(cylz(r, {92, 0, 121}, 11, 5), YELLOW);
    h.add(caps(r, {92, 0, 124}, {100, 6, 152}, 5), YELLOW);
    h.add(cyly(r, {100, 6, 152}, 6, 7), STEEL);
    h.add(caps(r, {100, 6, 152}, {126, 2, 146}, 3.6f), YELLOW);
    h.add(cylz(r, {126, 2, 142}, 4, 6), METAL);
    h.add(box(r, {148, -10, 128}, {15, 13, 11}), CRATE);
    h.add(box(r, {148, -10, 128}, {16, 3, 12}), STEEL);
    h.add(box(r, {149, 15, 124}, {12, 9, 7}), CRATE);
    for (int i = 0; i < 4; i++) h.add(box(r, {122.f + (i & 1), 3, 120.f + i * 4}, {9, 13, 1.6f}, .6f), i & 1 ? COPPER : METAL);
  }
  return h;
}

static H power(V p) {
  H h{1e9f, NONE}; P3 q(p); V a = q.a;
  deck(h, a, 0, 57, 36, YELLOW);
  if (nearBox(h, p, {0, 0, 148}, {60, 44, 40})) {
    // steam engine: cylinder along the wagon, flywheels on both sides
    h.add(cylx(a, {0, 0, 142}, 20, 42, 3), STEEL);
    h.add(max(cylx(a, {30, 0, 142}, 22, 4), 0.f - 1e3f), YELLOW);
    h.add(cylx(a, {0, 0, 142}, 22, 5), YELLOW);
    h.add(cylx(a, {46, 0, 142}, 13, 7), METAL);
    h.add(box(a, {0, 0, 122}, {46, 14, 6}), STEEL);
    float ro = hypotf(a.x, p.z - 140);
    h.add(max(fabsf(ro - 19) - 2.8f, fabsf(a.y - 33) - 3), RED);
    float an = atan2f(p.z - 140, p.x); h.add(max(max(fabsf(sinf(an * 3)) * ro * .33f - 1.5f, ro - 18), fabsf(a.y - 33) - 1.5f) * .7f, METAL);
    h.add(cyly(a, {0, 28, 140}, 4.5f, 10), METAL);
    h.add(cylz(a, {15, 0, 166}, 5, 9), COPPER);
    h.add(cylz(a, {15, 0, 175}, 7, 2.5f), YELLOW);
  }
  if (iconOnly) return h;
  deck(h, a, 125, 46, 30, YELLOW);
  if (nearBox(h, a, {122, 0, 150}, {52, 34, 50})) {
    // boiler with a chimney
    h.add(cylx(a, {125, 0, 135}, 18, 33, 5), COPPER);
    for (int i = -1; i <= 1; i++) h.add(cylx(a, {125.f + i * 22, 0, 135}, 19.2f, 2), STEEL);
    h.add(box(a, {125, 0, 121}, {30, 20, 4}), STEEL);
    h.add(max(cylz(a, {143, 0, 167}, 8, 20), -cylz(a, {143, 0, 190}, 5.5f, 9)), STEEL);
    h.add(max(cylz(a, {143, 0, 185}, 10, 3), -cylz(a, {143, 0, 190}, 5.5f, 9)), YELLOW);
    h.add(cylz(a, {112, 0, 155}, 6, 4), METAL);
    h.add(caps(a, {112, 0, 160}, {78, 0, 160}, 3.2f), METAL);
    h.add(caps(a, {78, 0, 160}, {56, 0, 146}, 3.2f), METAL);
    h.add(cylx(a, {159, 0, 134}, 8, 2.5f), FIRE);
  }
  return h;
}

// The turning head of the defense wagon: a laser with one barrel, facing u+. Drawn by the game as the animations of the hidden turret,
// so it may differ between front and back.
static H turret(V p) {
  H h{1e9f, NONE};
  if (!nearBox(h, p, {4, 0, 164}, {52, 30, 36})) return h;
  V a{p.x, fabsf(p.y), p.z};
  h.add(cylz(p, {0, 0, 135}, 19, 3), STEEL);
  h.add(box(a, {-2, 17, 150}, {10, 4, 20}, 2), STEEL);  // yoke
  h.add(cyly(a, {0, 20, 160}, 7, 4), METAL);
  h.add(max(ball({p.x * .8f, p.y, p.z}, {-2, 0, 160}, 20), a.y - 14) * .9f, RED);
  h.add(box(a, {-4, 0, 176}, {15, 9, 6}, 2.5f), STEEL);
  h.add(box(a, {-4, 0, 182}, {9, 5, 2}, 1), YELLOW);
  // barrel with cooling rings, a muzzle and the lens
  h.add(cylx(a, {28, 0, 162}, 7.5f, 14), METAL);
  for (int i = 0; i < 3; i++) h.add(cylx(a, {21.f + i * 6, 0, 162}, 9.5f, 1.4f, .6f), STEEL);
  h.add(cylx(a, {41, 0, 162}, 10.5f, 4), RED);
  h.add(cylx(a, {45, 0, 162}, 7.5f, 1.5f), LASER);
  // capacitor pack behind, two cables and an aerial
  h.add(box(a, {-28, 0, 160}, {8, 12, 10}, 2), STEEL);
  for (int i = 0; i < 3; i++) h.add(box(a, {-23.f - i * 5, 0, 160}, {1.2f, 13.5f, 11.5f}, .6f), METAL);
  h.add(caps(a, {-24, 7, 170}, {8, 9, 173}, 1.8f), COPPER);
  h.add(caps(p, {-16, 8, 178}, {-22, 9, 197}, 1), METAL);
  return h;
}

static H defense(V p) {
  H h{1e9f, NONE}; P3 q(p); V a = q.a;
  deck(h, a, 0, 57, 36, RED);
  if (nearBox(h, p, {0, 0, 155}, {60, 42, 50})) {
    // base of the turret; the turning head is a separate animation
    h.add(cylz(p, {0, 0, 122}, 30, 6, 2), STEEL);
    h.add(cylz(p, {0, 0, 130}, 22, 4), METAL);
    float an = atan2f(a.y, a.x); h.add(max(cylz(p, {0, 0, 124}, 32, 3), 4 - fabsf(sinf(an * 2)) * 12) * .8f, YELLOW);
  }
  if (iconOnly || part == WHOLE) {  // looking to the south east
    const float k = .70710678f; H d = turret({(p.x + p.y) * k, (p.y - p.x) * k, p.z}); h.add(d.d, d.m);
  }
  if (iconOnly) return h;
  deck(h, a, 125, 46, 30, RED);
  if (nearBox(h, a, {125, 0, 135}, {50, 36, 26})) {
    // sandbags around an ammunition stack
    float bz = p.z - 122, row = bz > 9 ? 1.f : 0.f;
    V o{fabsf(a.x - 125), a.y, 0};
    float sx = o.x + row * 7, k = sx - 15 * roundf(sx / 15), z = bz - row * 10 - 1;
    h.add((len({k * .72f, (o.y - 25) * 1.1f, z * 1.25f}) - 6.3f) * .7f + (o.x > 42 ? o.x - 42 : 0), SAND);
    float sy = o.y + row * 6, ky = sy - 13 * roundf(sy / 13);
    h.add((len({(o.x - 38) * 1.1f, ky * .85f, z * 1.25f}) - 6.3f) * .7f + (o.y > 27 ? o.y - 27 : 0), SAND);
    h.add(box(o + V{0, 0, p.z}, {12, 0, 126}, {10, 14, 9}), GREEN);
    h.add(box(o + V{0, 0, p.z}, {12, 0, 128}, {11, 3, 9}), YELLOW);
  }
  return h;
}

static H lab(V p) {
  H h{1e9f, NONE}; P3 q(p); V a = q.a;
  deck(h, a, 0, 57, 36, PURPLE);
  if (nearBox(h, p, {0, 0, 145}, {58, 42, 42})) {
    h.add(cylz(p, {0, 0, 124}, 34, 8, 2), WHITE);
    h.add(cylz(p, {0, 0, 133}, 31, 3), STEEL);
    float dome = ball(p, {0, 0, 136}, 27); h.add(max(dome, 134 - p.z), GLASS);
    // ribs over the dome
    float rib = min(fabsf(p.x), fabsf(p.y)); h.add(max(max(fabsf(ball(p, {0, 0, 136}, 28)) - 1.2f, rib - 1.8f), 134 - p.z), WHITE);
    h.add(max(fabsf(ring(p, {0, 0, 150}, 23.5f, 2)), -1.f) , WHITE);
    h.add(cylz(p, {0, 0, 164}, 7, 3), PURPLE);
    h.add(caps(p, {0, 0, 164}, {0, 0, 183}, 1.3f), METAL);
    h.add(ball(p, {0, 0, 184}, 3), LASER);
    h.add(box(a, {46, 0, 126}, {8, 17, 9}), WHITE);
    h.add(box(a, {46, 0, 135.5f}, {5, 13, 1}), GLASS);
  }
  if (iconOnly) return h;
  deck(h, a, 125, 46, 30, PURPLE);
  if (nearBox(h, a, {125, 0, 134}, {46, 32, 24})) {
    // racks of science flasks
    h.add(box(a, {125, 0, 120}, {40, 24, 4}), WHITE);
    V r = q.r; static const int col[4] = {RED, GREEN, CYAN, PURPLE};
    int i = (int)cl(roundf((r.x - 98) / 18), 0, 3), j = (int)cl(roundf(r.y / 16), -1, 1);
    V c{98.f + i * 18, j * 16.f, 0};
    float ro = hypotf(r.x - c.x, r.y - c.y), cone = max((ro - 7.2f + (p.z - 124) * .26f) * .95f, fabsf(p.z - 133) - 10);
    h.add(cone * .85f, col[(i + j + 4) & 3]);
    h.add(cylz(r, {c.x, c.y, 145}, 3.2f, 2.5f), METAL);
    h.add(max(max(fabsf(p.z - 134) - 1.3f, max(fabsf(a.x - 125) - 40, a.y - 25)), 7 - ro) * .9f, METAL);
  }
  return h;
}

static H refinery(V p) {
  H h{1e9f, NONE}; P3 q(p); V a = q.a, r = q.r;
  deck(h, a, 0, 57, 36, YELLOW);
  if (nearBox(h, p, {0, 0, 165}, {60, 44, 56})) {
    // two tall columns, two shorter ones, platforms and pipes
    h.add(cylz(r, {24, 13, 164}, 12, 47, 4), WHITE);
    for (int i = 0; i < 3; i++) h.add(cylz(r, {24, 13, 134.f + i * 28}, 13.4f, 1.8f), i == 1 ? RED : STEEL);
    h.add(cylz(r, {24, -16, 145}, 10, 28, 4), METAL);
    h.add(cylz(r, {24, -16, 158}, 11.3f, 1.8f), YELLOW);
    h.add(cylz(r, {24, -16, 134}, 11.3f, 1.8f), STEEL);
    h.add(max(cylz(r, {24, 13, 182}, 19, 1.3f), -cylz(r, {24, 13, 182}, 11, 9)), STEEL);
    h.add(ring(r, {24, 13, 190}, 18.5f, 1), YELLOW);
    h.add(caps(r, {24, 13, 208}, {24, 13, 216}, 3), METAL);
    h.add(caps(r, {24, 13, 214}, {46, 4, 206}, 2.4f), METAL);
    h.add(caps(r, {46, 4, 206}, {46, 4, 120}, 2.4f), METAL);
    h.add(caps(r, {24, -16, 174}, {4, -16, 178}, 2.6f), COPPER);
    h.add(caps(r, {4, -16, 178}, {4, -16, 120}, 2.6f), COPPER);
    h.add(box(a, {48, 25, 123}, {7, 8, 7}), YELLOW);
  }
  if (iconOnly) return h;
  deck(h, a, 125, 46, 30, YELLOW);
  if (nearBox(h, a, {115, 0, 134}, {60, 34, 26})) {
    // two storage tanks lying side by side
    h.add(cylx(a, {127, 14, 133}, 12.5f, 36, 6), WHITE);
    for (int i = -1; i <= 1; i++) h.add(cylx(a, {127.f + i * 22, 14, 133}, 13.4f, 1.6f), i ? STEEL : RED);
    h.add(box(a, {127, 0, 121}, {34, 24, 4}), STEEL);
    h.add(cylz(a, {116, 14, 147}, 4, 3), YELLOW);
    h.add(caps(a, {138, 14, 146}, {138, 0, 152}, 2.4f), COPPER);
    h.add(caps(a, {138, 0, 152}, {60, 0, 152}, 2.4f), COPPER);
    h.add(caps(a, {60, 0, 152}, {50, 0, 122}, 2.4f), COPPER);
  }
  return h;
}

static H chemical(V p) {
  H h{1e9f, NONE}; P3 q(p); V a = q.a, r = q.r;
  deck(h, a, 0, 57, 36, GREEN);
  if (nearBox(h, p, {0, 0, 152}, {60, 44, 46})) {
    // reactor with a window, two side vessels
    h.add(cylz(p, {0, 0, 146}, 23, 28, 7), WHITE);
    h.add(max(fabsf(hypotf(p.x, p.y) - 23) - 1.4f, fabsf(p.z - 145) - 9), GLOW);
    float an = atan2f(p.y, p.x), ro = hypotf(p.x, p.y);
    h.add(max(max(fabsf(ro - 24) - 1.6f, fabsf(p.z - 145) - 10), fabsf(sinf(an * 5)) * 24 / 5 - 1.4f) * .7f, STEEL);
    h.add(cylz(p, {0, 0, 157}, 25, 2.2f), GREEN);
    h.add(cylz(p, {0, 0, 133}, 25, 2.2f), GREEN);
    h.add(cylz(p, {0, 0, 177}, 9, 5), STEEL);
    h.add(cylz(p, {0, 0, 183}, 11, 1.8f), YELLOW);
    h.add(cylz(a, {43, 0, 134}, 10, 17, 5), METAL);
    h.add(cylz(a, {43, 0, 139}, 11, 1.6f), GREEN);
    h.add(caps(a, {43, 0, 150}, {43, 0, 168}, 2.8f), COPPER);
    h.add(caps(a, {43, 0, 168}, {14, 0, 168}, 2.8f), COPPER);
    h.add(caps(r, {24, 26, 120}, {24, 26, 158}, 2.4f), RED);
    h.add(caps(r, {24, 26, 158}, {12, 12, 166}, 2.4f), RED);
  }
  if (iconOnly) return h;
  deck(h, a, 125, 46, 30, GREEN);
  if (nearBox(h, a, {118, 0, 132}, {56, 34, 24})) {
    // open vats
    for (int i = 0; i < 2; i++) {
      V c{104.f + i * 42, 0, 0};
      h.add(max(cylz(a, {c.x, 0, 130}, 19, 13, 1.5f), -cylz(a, {c.x, 0, 142}, 16, 9)), STEEL);
      h.add(max(cylz(a, {c.x, 0, 142}, 20.5f, 2), -cylz(a, {c.x, 0, 142}, 16, 9)), i ? GREEN : YELLOW);
      h.add(cylz(a, {c.x, 0, 137}, 16.5f, 1), GLOW);
      h.add(box(a, {c.x, 0, 146}, {2, 20, 1.6f}), STEEL);
      h.add(cylz(a, {c.x, 0, 149}, 5, 4), METAL);
    }
    h.add(caps(a, {54, 0, 126}, {88, 0, 126}, 3.4f), COPPER);
  }
  return h;
}

static H radar(V p) {
  H h{1e9f, NONE}; P3 q(p); V a = q.a, r = q.r;
  deck(h, a, 0, 57, 36, CYAN);
  if (nearBox(h, p, {0, 0, 165}, {54, 52, 56})) {
    // mast with a dish that looks straight up
    h.add(cylz(p, {0, 0, 124}, 22, 7, 2), STEEL);
    h.add(cylz(p, {0, 0, 133}, 13, 4), YELLOW);
    h.add(cylz(p, {0, 0, 146}, 7, 14), METAL);
    h.add(beam(a, {26, 16, 118}, {5, 4, 150}, 2.4f, 2.4f), STEEL);
    float ro = hypotf(p.x, p.y), bowl = 160 + ro * ro / 78;
    float d = max(fabsf(p.z - bowl) - 1.5f, ro - 45) * .6f; h.add(d, WHITE);
    float an = atan2f(p.y, p.x); h.add(max(max(fabsf(p.z - bowl + 3.5f) - 2.6f, ro - 43), fabsf(sinf(an * 4)) * ro / 4 - 1.3f) * .6f, STEEL);
    h.add(ring(p, {0, 0, 186}, 45, 1.8f), CYAN);
    h.add(ring(p, {0, 0, 166.5f}, 20, .9f), STEEL);
    h.add(caps(a, {23, 23, 174}, {0, 0, 205}, 1.3f), METAL);
    h.add(cylz(p, {0, 0, 204}, 5.5f, 5), RED);
    h.add(ball(p, {0, 0, 211}, 2.5f), LASER);
  }
  if (iconOnly) return h;
  deck(h, a, 125, 46, 30, CYAN);
  if (nearBox(h, a, {125, 0, 145}, {50, 34, 42})) {
    // electronics cabinets with screens, and an aerial
    h.add(box(a, {104, 0, 129}, {14, 22, 12}, 2), WHITE);
    h.add(box(a, {142, 0, 126}, {17, 22, 9}, 2), WHITE);
    h.add(box(a, {104, 0, 141.5f}, {9, 16, 1}), GLASS);
    float gx = a.x - 5 * roundf(a.x / 5); h.add(max(box(a, {142, 0, 135.5f}, {13, 17, 1.2f}), fabsf(gx) - 1.4f), BLACK);
    h.add(box(a, {104, 22, 130}, {9, 1.2f, 6}), GLASS);
    h.add(caps(r, {154, 14, 134}, {154, 14, 182}, 1.4f), METAL);
    for (int i = 0; i < 3; i++) h.add(caps(r, {154, 5.f + i * 2, 162.f + i * 8}, {154, 23.f - i * 2, 162.f + i * 8}, 1), METAL);
    h.add(caps(a, {58, 10, 121}, {92, 10, 121}, 2.6f), BLACK);
  }
  return h;
}

// Two small pumpjacks side by side, facing opposite ways, over the middle tank of a fluid wagon
static H pumpjack(V p) {
  H h{1e9f, NONE}; P3 q(p); V a = q.a, s = q.s;
  if (nearBox(h, a, {0, 0, 104}, {62, 68, 28})) {
    h.add(max(box(a, {0, 0, 124}, {57, 54, 4}, 1.5f), 0.f - 1e3f), STEEL);
    h.add(box(a, {57, 0, 125}, {2.5f, 55, 5.5f}), YELLOW);
    h.add(box(a, {0, 54, 125}, {57, 2, 4.5f}), YELLOW);
    h.add(beam(a, {48, 54, 122}, {48, 58, 66}, 2.6f, 5), STEEL);
  }
  if (nearBox(h, p, {0, 0, 170}, {64, 52, 48})) {
    const float y = 25;
    // A frame
    V m{s.x, fabsf(s.y - y), s.z};
    h.add(beam({fabsf(s.x + 2), m.y, m.z}, {15, 11, 128}, {2, 6, 176}, 2.4f, 2.6f), GREEN);
    h.add(caps({fabsf(s.x + 2), m.y, m.z}, {0, 9, 150}, {9, 9, 150}, 1.6f), GREEN);
    h.add(cyly(s, {-2, y, 178}, 5, 10), METAL);
    // walking beam with the horse head at one end and the crank at the other
    V b0{-38, y, 172}, b1{36, y, 186};
    h.add(beam(s, b0, b1, 4, 4.5f), GREEN);
    h.add(beam(s, {-20, y, 179.5f}, {16, y, 186.5f}, 2.6f, 2), YELLOW);
    float hd = max(max(hypotf(s.x + 2, s.z - 178) - 52, 38 - hypotf(s.x + 2, s.z - 178)), max(fabsf(s.y - y) - 5, max(34 - s.x, fabsf(s.z - 180) - 17)));
    h.add(hd, GREEN);
    h.add(caps(s, {49, y, 166}, {49, y, 128}, 1.3f), METAL);
    h.add(cylz(s, {49, y, 132}, 6, 6), RED);
    h.add(cylz(s, {49, y, 141}, 3.6f, 4), METAL);
    // crank, counterweight and motor
    h.add(caps(s, {-38, y, 172}, {-36, y, 146}, 2), METAL);
    h.add(max(cyly({s.x, m.y, s.z}, {-36, 8, 143}, 12, 2.5f), 139 - s.z), RED);
    h.add(cyly(s, {-36, y, 143}, 3.5f, 12), METAL);
    h.add(box(s, {-37, y, 133}, {14, 7, 6}), GREEN);
    h.add(caps(s, {49, y, 134}, {49, 4, 131}, 2.4f), COPPER);
  }
  return h;
}
