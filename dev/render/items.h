// The models of items, for icons and for the halves of the sabot that fall off. Included by render.cpp.
// They lie around the origin, the long axis is u. itemColour: colour of the load.
static V itemColour{.3f, .3f, .3f};
static int itemKind = 0;  // 0 nothing, 1 grenade, 2 cluster grenade, 3 capsule with a fluid, 4 capsule with a robot, 5 land mine, 6 mine on the ground

// One half of the casing: a split tube with a pointed nose and a brass band. side: 1 upper, -1 lower half, gap: how far it is open
static void sabotHalf(H& h, V p, float side, float gap) {
  p.z = p.z * side - gap; if (side < 0) p.y = -p.y;
  float r = hypotf(p.y, p.z), R = 15 - 9 * sstep(14, 34, p.x);
  float shell = max(max(r - R, R - 2.8f - r), fabsf(p.x - 2) - 28) * .85f;
  shell = max(shell, .6f - p.z);
  h.add(shell, IRON);
  h.add(max(max(max(r - R - 1.8f, R - 1 - r), fabsf(p.x + 14) - 3.4f), .6f - p.z) * .85f, BRASS);
  h.add(max(max(max(r - R - 1, R - 1 - r), fabsf(p.x - 9) - 1.4f), .6f - p.z) * .85f, DARK);
  V a{p.x + 2, fabsf(p.y), p.z};  // lugs that hold the halves together
  h.add(box({a.x, a.y, a.z}, {-1, R + .5f, 2.4f}, {4, 1.6f, 2}, .6f), METAL);
}
static void load(H& h, V p) {
  float r = hypotf(p.y, p.z), an = atan2f(p.z, p.y);
  if (itemKind == 1 || itemKind == 2) {
    float egg = (len({(p.x - 6) * .68f, p.y, p.z}) - 11.6f) * .8f;
    float su = fabsf(p.x / 6.5f - roundf(p.x / 6.5f)) * 6.5f, sa = fabsf(an / .785f - roundf(an / .785f)) * .785f * r;
    h.add(egg + .9f * (1 - sstep(.3f, 1.5f, min(su, sa))), LOAD);
    h.add(cylx(p, {24, 0, 0}, 4.6f, 3.5f), METAL);
    h.add(beam(p, {27, 0, 3}, {12, 0, 14}, 2, 1, .4f), METAL);
    h.add(max(fabsf(hypotf(p.x - 28, p.z + 5) - 4.2f) - .9f, fabsf(p.y) - .9f), BRASS);
  } else if (itemKind == 3) {
    h.add(cylx(p, {5, 0, 0}, 10.5f, 15, 3), FLUID);
    for (float u : {-9.f, 5.f, 19.f}) h.add(cylx(p, {u, 0, 0}, 11.6f, 2.1f, .8f), METAL);
    h.add(max(cylx(p, {5, 0, 0}, 12, 15, 1), min(fabsf(p.y), fabsf(p.z)) - 1.1f), IRON);
    h.add(cylx(p, {25, 0, 0}, 5, 4, 1), DARK);
  } else if (itemKind == 4) {
    h.add(cylx(p, {-1, 0, 0}, 11.5f, 11, 2), IRON);
    h.add(max(ball({p.x * .8f, p.y, p.z}, {10 * .8f, 0, 0}, 12), 9 - p.x) * .9f, LOAD);
    h.add(cylx(p, {10, 0, 0}, 12.6f, 1.8f, .8f), METAL);
    float six = an - PI / 3 * roundf(an / (PI / 3));
    h.add(len(p - V{17, 9.4f * cosf(an - six), 9.4f * sinf(an - six)}) - 1.6f, METAL);
    h.add(caps(p, {22, 0, 0}, {30, 0, 0}, 2), METAL);
    h.add(ball(p, {31, 0, 0}, 2.8f), LOAD);
  } else if (itemKind == 5) {  // standing on edge, its flat side to the front
    h.add(cylx(p, {8, 0, 0}, 15.5f, 5, 2), LOAD);
    h.add(cylx(p, {14, 0, 0}, 8, 2.4f, 1), METAL);
    h.add(cylx(p, {17, 0, 0}, 4, 1.6f, .8f), BRASS);
    float q = an - PI / 2 * roundf(an / (PI / 2));
    h.add(caps({p.x, r * cosf(q), r * sinf(q)}, {12.5f, 12, 0}, {14, 12, 0}, 1.5f), METAL);
  }
}
// A mine that a turret throws, as it lies on the ground: a flat three-sided pyramid, so that nobody takes it for the round mine of the game. armed: dug in
static V around(V p, int n, float shift) {  // the same for n directions, x points outwards
  float step = 2 * PI / n, r = hypotf(p.x, p.y), q = atan2f(p.y, p.x) - shift; q -= step * roundf(q / step);
  return {r * cosf(q), r * sinf(q), p.z};
}
static void groundMine(H& h, V p, bool armed) {
  if (armed) p.z += 2.5f;
  h.cur = p;
  V s = around(p, 3, PI / 2 + PI / 3), c = around(p, 3, PI / 2), i = around(p, 6, 0); float r = hypotf(p.x, p.y);  // s: to a side, c: to a corner
  float slope = s.x * .78f + p.z * .626f, seam = fabsf(c.x - 13.2f);
  h.add(max(max(s.x - 13.4f, slope - 11.6f + .7f * (1 - sstep(.3f, 1, seam))), fabsf(p.z - 5.5f) - 5.5f), LOAD);
  h.add(max(max(s.x - 13.9f, slope - 12.1f), max(fabsf(p.z - 5) - 5, 14 - c.x)) * .9f, PAINT);  // the corners
  h.add(max(max(s.x - 14.8f, 12 - s.x), fabsf(p.z - 1.4f) - 1.3f), IRON);  // foot plate
  h.add(max(hypotf(c.x - 18.5f, c.y) - 1.3f, fabsf(p.z - 2) - 3), METAL);  // bolts
  h.add(max(i.x - 7.4f, fabsf(p.z - 10.6f) - .9f), DARK);
  h.add(max(max(i.x - 6.4f, i.x * .6f + p.z * .8f - 13.8f), fabsf(p.z - 12) - 2.6f), METAL);
  h.add(max(max(r - 3.2f, 2 - r), fabsf(p.z - 14.4f) - .7f), DARK);
  h.add(max(r - 2, fabsf(p.z - 14.8f) - 1.2f), BRASS);
  h.d = max(h.d, armed ? 2.5f - p.z : -p.z);  // nothing below the ground
}
static void mineSafe(H& h, V p, int) { groundMine(h, p, false); }
static void mineSet(H& h, V p, int) { groundMine(h, p, true); }
static V turned(V p, float yaw, float pitch, float roll) {
  float s = sinf(yaw), c = cosf(yaw); p = {p.x * c + p.y * s, p.y * c - p.x * s, p.z};
  s = sinf(pitch); c = cosf(pitch); p = {p.x * c + p.z * s, p.y, p.z * c - p.x * s};
  return spin(p, roll);
}
static void casingItem(H& h, V p, int) { p = turned(p, -.6f, .15f, -.35f); h.cur = p; sabotHalf(h, p, 1, 6); sabotHalf(h, p, -1, 6); }
static void ammoItem(H& h, V p, int) { p = turned(p, -.75f, .25f, -.5f); h.cur = p; load(h, p); sabotHalf(h, p - V{-9, 0, 0}, -1, 0); }
// A half that tumbles: 16 frames for a full turn
static void petal(H& h, V p, int f) { float a = 2 * PI * f / 16; p = turned(p, .5f + a, .35f * sinf(a), a * 2); p.z += 6; h.cur = p; sabotHalf(h, p, 1, 0); }

// The closed casing as it flies, nose to the top of the picture. The game turns it to the direction of the shot
static void flight(H& h, V p, int) { p = turned(p, -PI / 2, PI / 4, PI / 2); h.cur = p; sabotHalf(h, p, 1, 0); sabotHalf(h, p, -1, 0); }

static void launcherItem(H& h, V p, int) {
  p = turned(p, -.62f, .25f, -.3f); h.cur = p; V a{p.x, fabsf(p.y), p.z};
  float bore = cylx(p, {46, 0, 8}, 6.4f, 20, 0), an = atan2f(p.z - 8, p.y), rad = hypotf(p.y, p.z - 8);
  h.add(max(cylx(p, {26, 0, 8}, 8.6f, 24, 1), -bore), IRON);
  h.add(max(cylx(p, {47, 0, 8}, 10.6f, 4, 1.2f), -bore), METAL);
  h.add(cylx(p, {34, 0, 8}, 6.4f, 2, 0), HOLE);
  for (float u : {16.f, 23.f, 30.f}) h.add(cylx(p, {u, 0, 8}, 10, 1.3f, .6f), DARK);
  float six = an - PI / 3 * roundf(an / (PI / 3)), off = fabsf(six) - PI / 6;
  h.add(max(cylx(p, {-3, 0, 8}, 15.5f, 9.5f, 1.8f), -caps({p.x, rad * cosf(off), rad * sinf(off)}, {-20, 18.6f, 0}, {20, 18.6f, 0}, 4.8f)) * .85f, METAL);
  h.add(box(a, {-3, 0, 25}, {17, 4.5f, 2.2f}, 1), PAINT);
  h.add(box(a, {12, 0, 16}, {2.6f, 6.5f, 10}, 1.2f), PAINT);
  h.add(box(a, {-20, 0, 9}, {6.5f, 7.5f, 13}, 2.4f), PAINT);
  h.add(box(a, {-42, 0, 4}, {17, 3.6f, 3.4f}, 1.4f), IRON);
  h.add(box(a, {-60, 0, -1}, {4.5f, 5, 13}, 2), RUBBER);
  h.add(beam(a, {-20, 0, -4}, {-28, 0, -24}, 3.6f, 5, 1.6f), RUBBER);
  h.add(beam(a, {27, 0, 0}, {25, 0, -17}, 3.4f, 4.2f, 1.6f), RUBBER);
  h.add(max(fabsf(hypotf(p.x + 14, p.z + 8) - 6) - 1, a.y - 1.4f), DARK);
  h.add(box(a, {-4, 0, 31}, {10, 3.4f, 3.6f}, 1.2f), DARK);
  h.add(cylx(p, {7, 0, 31}, 2.8f, 1.2f, .4f), GLASS);
}
// A whole turret, looking to the south east
static void turretItem(H& h, V p, int) {
  p.z += 46; h.cur = p; T->base(h, p); V m{(p.x + p.y) * K, (p.y - p.x) * K, p.z}; h.cur = m;
  T->head(h, m, T->shooting(0));
}
struct Item { const char* name; void (*f)(H&, V, int); int frames, kind; V colour; float zoom; };
static const Item ITEMS[] = {
  {"sabot-casing", casingItem, 1, 0, {0, 0, 0}, 1}, {"capsule-launcher", launcherItem, 1, 0, {0, 0, 0}, .78f}, {"petal", petal, 16, 0, {0, 0, 0}, .32f}, {"flight", flight, 1, 0, {0, 0, 0}, .32f},
  {"projectile-turret", turretItem, 1, -1, {0, 0, 0}, .44f}, {"drone-turret", turretItem, 1, -2, {0, 0, 0}, .44f}, {"mine-turret", turretItem, 1, -3, {0, 0, 0}, .44f},
  {"grenade-sabot", ammoItem, 1, 1, {.075f, .13f, .085f}, 1}, {"cluster-grenade-sabot", ammoItem, 1, 2, {.42f, .04f, .02f}, 1},
  {"poison-capsule-sabot", ammoItem, 1, 3, {.02f, .30f, .62f}, 1}, {"slowdown-capsule-sabot", ammoItem, 1, 3, {.70f, .33f, .01f}, 1},
  {"defender-capsule-sabot", ammoItem, 1, 4, {.05f, .20f, .40f}, 1}, {"distractor-capsule-sabot", ammoItem, 1, 4, {.27f, .38f, .02f}, 1},
  {"destroyer-capsule-sabot", ammoItem, 1, 4, {.45f, .035f, .015f}, 1}, {"land-mine-sabot", ammoItem, 1, 5, {.10f, .15f, .06f}, 1},
  {"mine", mineSafe, 1, 6, {.165f, .165f, .062f}, 1}, {"mine-set", mineSet, 1, 6, {.165f, .165f, .062f}, 1},
};
