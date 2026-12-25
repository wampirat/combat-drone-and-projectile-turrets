// The models of the turrets. Included by render.cpp.
// The base stands in world coordinates and looks the same from all four sides. The head faces u+.

// Folds a point into one quarter turn, so that a part at x+ appears on all four sides
static V quarter(V p) { float a = atan2f(p.y, p.x), r = hypotf(p.x, p.y); a -= PI / 2 * roundf(a / (PI / 2)); return {r * cosf(a), r * sinf(a), p.z}; }
static V diagonal(V p) { return quarter({(p.x + p.y) * K, (p.y - p.x) * K, p.z}); }  // the same for the corners
static float ball(V p, V c, float r) { return len(p - c) - r; }
static float bolt(V p, V c, float r = 1.9f) { return caps(p, c, c + V{0, 0, 1.2f}, r); }

// ---- projectile turret: a grenade launcher with a revolver drum
static const float RING = 46, PIT = 37;

static void projectileBase(H& h, V p) {
  float r = hypotf(p.x, p.y), an = atan2f(p.y, p.x);
  // tub with a dark pit, a toothed ring on top
  float tub = max(cylz(p, {0, 0, 18}, RING - 3 + 5 * cl(1 - p.z / 34), 17, 2) * .9f, -cylz(p, {0, 0, 30}, PIT, 27, 0));
  h.add(tub, r < PIT + 1 && p.z < 33 ? DARK : IRON);
  h.add(max(cylz(p, {0, 0, 35}, RING, 3.2f, 1), -cylz(p, {0, 0, 35}, PIT, 9, 0)), METAL);
  h.add((max(cylz(p, {0, 0, 35}, PIT + 1.5f, 2.6f, 0), -(r - PIT + 2.5f - 1.6f * cosf(an * 40)))) * .55f, METAL);
  // armour plates between the legs, with bolts
  V a = quarter(p); a.y = fabsf(a.y);
  h.add(max(max(cylz(p, {0, 0, 18}, RING + 3.5f, 11, 1.5f), -cylz(p, {0, 0, 18}, RING - 1, 20, 0)), a.y - 17) * .9f, TEAM);
  for (float z : {11.f, 25.f}) h.add(caps(a, {RING + 2, 12.5f, z}, {RING + 4.6f, 13.2f, z}, 1.8f), METAL);
  // legs on the corners: beam, hydraulic ram, foot
  V d = diagonal(p), s{d.x, fabsf(d.y), d.z};
  h.add(beam(s, {42, 0, 33}, {71, 0, 7}, 8, 4.5f, 1.5f), IRON);
  h.add(beam(s, {46, 0, 35}, {63, 0, 19.5f}, 5, 4.2f, 1), TEAM);
  h.add(box(s, {42, 0, 33}, {7, 11, 6}, 2), IRON);
  h.add(cyly(s, {42, 0, 36}, 4.2f, 13), METAL);
  h.add(caps(s, {48, 11.5f, 14}, {60, 11.5f, 9}, 3), METAL);
  h.add(caps(s, {44, 11.5f, 16}, {53, 11.5f, 12}, 4.4f), DARK);
  h.add(box(s, {73, 0, 3}, {11, 14, 3.2f}, 1.5f), IRON);
  h.add(bolt(s, {77, 9, 6}), METAL);
  h.add(cyly(s, {71, 0, 8}, 4, 10), METAL);
  // cable from the ground into the tub, on the south side
  V c0{12, 74, 2}, c1{17, 61, 7}, c2{16, 49, 24};
  h.add(min(caps(p, c0, c1, 2.6f), caps(p, c1, c2, 2.6f)), RUBBER);
  h.add(box(p, {16, 47, 25}, {5.5f, 5, 5}, 1), IRON);
}

static void projectileHead(H& h, V p, const Pose& o) {
  p.z += o.raise * 29; h.cur = p;
  float g = box(p, {4, 0, 70}, {66, 36, 58}, 0); if (g > 14) { h.add(g, IRON); return; }
  V a{p.x, fabsf(p.y), p.z};
  // turntable and yoke
  h.add(cylz(p, {0, 0, 41}, 34, 3.5f), IRON);
  h.add(cylz(p, {0, 0, 45}, 27, 2.5f), METAL);
  h.add(box(a, {-3, 25, 56}, {15, 3.6f, 13}, 1.2f), IRON);
  h.add(beam(a, {-14, 25, 46}, {-3, 25, 80}, 3.4f, 5), IRON);
  h.add(beam(a, {13, 25, 46}, {-1, 25, 80}, 3.4f, 5), IRON);
  h.add(box(a, {-2, 29, 59}, {10, 2.2f, 8}, 1), TEAM);
  for (float u : {-9.f, 5.f}) h.add(caps(a, {u, 30, 64.5f}, {u, 31.8f, 64.5f}, 1.5f), METAL);
  h.add(cyly(a, {0, 27, 78}, 7.5f, 5), METAL);
  h.add(cyly(a, {0, 32, 78}, 4, 2.5f), DARK);
  // ammo box at the back of the turntable, with a belt of spare grenades
  h.add(box(p, {-26, 13, 53}, {8, 9, 8}, 1.2f), GREEN);
  h.add(box(p, {-26, 13, 61}, {8.8f, 9.8f, 1.4f}, .6f), IRON);

  // everything below tilts around the trunnion; m: the gun lying flat
  float s = sinf(o.pitch), c = cosf(o.pitch), x = p.x, z = p.z - 78;
  V m{x * c + z * s, p.y, z * c - x * s}; h.cur = m;
  V b{m.x, fabsf(m.y), m.z};
  // receiver, frame over the drum
  h.add(box(b, {-25, 0, 1}, {8, 13, 14}, 3), PAINT);
  h.add(box(b, {-34, 0, 0}, {3, 8, 9}, 1.5f), IRON);
  h.add(box(b, {-4, 0, 22.5f}, {24, 7, 2.6f}, 1), PAINT);
  h.add(box(b, {17, 0, 10}, {3.4f, 9, 14}, 1.5f), PAINT);
  h.add(box(b, {-4, 0, -21}, {24, 6, 2.4f}, 1), IRON);
  for (float u : {-20.f, -4.f, 12.f}) h.add(caps(b, {u, 4, 24.5f}, {u, 4, 25.8f}, 1.4f), METAL);
  // sight on the left, with a hood
  h.add(box(m, {4, -11, 27}, {11, 4, 4.4f}, 1), IRON);
  h.add(cylx(m, {15.5f, -11, 27}, 3, 1.6f, .4f), GLASS);

  // the parts that recoil
  V q{m.x + o.recoil, m.y, m.z}; h.cur = q;
  V w = spin(q, o.turn); float ang = atan2f(w.z, w.y), rad = hypotf(w.y, w.z);
  float six = ang - PI / 3 * roundf(ang / (PI / 3)); V e{w.x, rad * cosf(six), rad * sinf(six)};
  h.cur = w;
  float drum = max(cylx(w, {-4, 0, 0}, 19.5f, 11.5f, 2), -caps({e.x, rad * cosf(fabsf(six) - PI / 6), rad * sinf(fabsf(six) - PI / 6)}, {-20, 23.5f, 0}, {4, 23.5f, 0}, 6.2f));
  h.add(drum * .85f, METAL);
  h.add(cylx(e, {8, 12.2f, 0}, 4.9f, 1.2f, .5f), BRASS);
  h.add(cylx(e, {-15.8f, 12.2f, 0}, 5.4f, 1, .4f), BRASS);
  h.cur = q;
  float bore = cylx(q, {58, 0, 0}, 8.4f, 16, 0);
  h.add(max(cylx(q, {33, 0, 0}, 11, 20, 1), -bore), IRON);
  h.add(max(cylx(q, {55, 0, 0}, 14, 5, 1.6f), -bore), METAL);
  h.add(cylx(q, {46, 0, 0}, 8.4f, 3, 0), HOLE);
  for (int i = 0; i < 3; i++) h.add(cylx(q, {25.f + 8 * i, 0, 0}, 12.8f, 1.7f, .8f), DARK);
  h.add(cylx(q, {47, 0, 0}, 11.9f, 2, .3f), TEAM);
  // recoil cylinders stay with the frame, their rods move
  V n{b.x, b.y, b.z}; h.cur = m;
  h.add(caps(n, {18, 8, 14.5f}, {33, 8, 14.5f}, 3.4f), DARK);
  h.cur = q; h.add(caps({q.x, fabsf(q.y), q.z}, {30, 8, 14.5f}, {49, 8, 14.5f}, 1.7f), METAL);
  // hose from the receiver down to the turntable
  h.cur = p;
  V f0{-30, -9, 78}, f1{-43, -13, 66}, f2{-33, -15, 50}, f3{-22, -14, 45};
  h.add(min(caps(p, f0, f1, 2.4f), min(caps(p, f1, f2, 2.4f), caps(p, f2, f3, 2.4f))), RUBBER);
}
static const float AIM = .40f;  // the barrel points up a little, as a grenade launcher does
static Pose projectileRaising(float t) { t = sstep(0, 1, t); return {1 - t, AIM * sstep(.45f, 1, t), 0, 0}; }
// Frame 0 at rest, 1 to 3 recoil, 4 to 6 the drum turns to the next grenade
static Pose projectileShooting(int f) {
  static const float back[7] = {0, 8, 5, 2, 0, 0, 0}, drum[7] = {0, 0, 0, 0, .2f, .55f, .85f};
  return {0, AIM, back[f], drum[f] * PI / 3};
}

// ---- drone turret: a box with four launch tubes that tilts up, and an antenna to lead the drones
static void droneBase(H& h, V p) {
  V a = quarter(p), s{a.x, fabsf(a.y), a.z}, d = diagonal(p), e{d.x, fabsf(d.y), d.z};
  float r = hypotf(p.x, p.y);
  // square plinth with cut corners, dark well in the middle
  float well = cylz(p, {0, 0, 30}, 38, 25, 0);
  float body = max(box(s, {0, 0, 14}, {50 - .22f * p.z, 50 - .22f * p.z, 13}, 2.5f), d.x - 60);
  h.add(max(body * .95f, -well), r < 39 && p.z < 26.5f ? DARK : PAINT);
  h.add(max(max(box(s, {0, 0, 28}, {47, 47, 2.4f}, 1), d.x - 56), -well), IRON);
  h.add(max(cylz(p, {0, 0, 31}, 43, 3, 1), -cylz(p, {0, 0, 31}, 37, 9, 0)), METAL);
  // louvres and ribs on each side
  for (float v : {5.f, 13.f}) h.add(beam(s, {51, v, 7}, {46, v, 22}, 1.5f, 3), DARK);
  h.add(beam(s, {52, 25, 2}, {44.5f, 25, 30}, 4, 2.6f, 1), IRON);
  h.add(caps(s, {51.5f, 25, 9}, {54.5f, 25, 9}, 1.7f), METAL);
  h.add(caps(s, {49, 25, 22}, {51.5f, 25, 22}, 1.7f), METAL);
  h.add(beam(s, {52.5f, 35.5f, 6}, {47, 35.5f, 25}, 5, 1.8f, .8f), TEAM);
  // short feet on the corners, with a stripe in the colour of the player
  h.add(beam(e, {50, 0, 20}, {74, 0, 5}, 9, 4.5f, 1.5f), IRON);
  h.add(beam(e, {55, 0, 21.5f}, {67, 0, 14}, 5.5f, 3.4f, 1), TEAM);
  h.add(cylz(e, {76, 0, 3.5f}, 12, 3.5f, 1.2f), IRON);
  h.add(cylz(e, {76, 0, 8}, 5.5f, 2.5f, 1), METAL);
  // battery with a cable, on the south side
  h.add(cylx(p, {-12, 57, 9}, 7, 13, 2), GREEN);
  for (float u : {-22.f, -2.f}) h.add(cylx(p, {u, 57, 9}, 7.9f, 2, .5f), METAL);
  V c0{1, 57, 9}, c1{14, 63, 5}, c2{25, 50, 16};
  h.add(min(caps(p, c0, c1, 2.3f), caps(p, c1, c2, 2.3f)), RUBBER);
}

static void droneHead(H& h, V p, const Pose& o) {
  p.z += o.raise * 24; h.cur = p;
  float g = box(p, {0, 0, 72}, {58, 44, 60}, 0); if (g > 14) { h.add(g, IRON); return; }
  V a{p.x, fabsf(p.y), p.z};
  h.add(cylz(p, {0, 0, 36}, 35, 4), IRON);
  h.add(cylz(p, {0, 0, 41}, 25, 3), METAL);
  // two arms that carry the box, rams that lift it
  h.add(beam(a, {-12, 30, 38}, {-10, 30, 70}, 4, 9, 1.2f), IRON);
  h.add(cyly(a, {-10, 31, 70}, 8, 5.5f), METAL);
  h.add(cyly(a, {-10, 36.5f, 70}, 4.5f, 2), DARK);
  h.add(box(a, {-11, 34.6f, 50}, {6, 1.6f, 8}, .8f), TEAM);
  float s = sinf(o.pitch), c = cosf(o.pitch);
  V lift{-10 + 22 * c + 12 * s, 14, 70 + 22 * s - 12 * c};
  h.add(caps(a, {18, 14, 42}, lift, 2.2f), METAL);
  h.add(caps(a, {18, 14, 42}, V{18, 14, 42} + (lift - V{18, 14, 42}) * .55f, 3.8f), DARK);

  // the box tilts around the arms and jumps back with a shot
  float x = p.x + 10, z = p.z - 70; V m{x * c + z * s + o.recoil, p.y, z * c - x * s}, b{m.x, fabsf(m.y), m.z}; h.cur = m;
  const float Z = 6;  // height of the box over the axis
  V t{m.x, b.y - 10.8f, fabsf(m.z - Z) - 9.6f};  // the four tubes folded into one
  float bore = cylx(t, {40, 0, 0}, 7.2f, 22, 0);
  h.add(max(box(b, {8, 0, Z}, {25, 22.5f, 20}, 2.5f), -bore), PAINT);
  h.add(max(box(b, {31, 0, Z}, {3, 24, 21.5f}, 1.2f), -bore), IRON);
  h.add(max(cylx(t, {35, 0, 0}, 9.4f, 3, .8f), -bore), METAL);
  h.add(cylx(t, {17, 0, 0}, 7.2f, 2, 0), HOLE);
  for (float u : {-10.f, 12.f}) h.add(box(b, {u, 0, Z}, {2.2f, 23.8f, 21.3f}, .8f), IRON);
  h.add(box(b, {1, 0, Z + 20}, {6.5f, 15, 1.4f}, .5f), TEAM);
  h.add(box(b, {21, 8, Z + 20}, {4.5f, 5, 1.6f}, .5f), DARK);
  for (float v : {4.f, 20.f}) for (float u : {-10.f, 12.f}) h.add(caps(b, {u, v, Z + 21}, {u, v, Z + 22.4f}, 1.4f), METAL);
  // drones waiting in the tubes: round noses with a brass ring
  h.add(ball(t, {27 - o.recoil * .6f, 0, 0}, 6.6f), BRASS);
  h.add(cylx(t, {24 - o.recoil * .6f, 0, 0}, 7, 1.6f, .4f), METAL);
  // back: cooling block and cables
  h.add(box(b, {-20, 0, Z}, {4, 16, 14}, 1.5f), DARK);
  for (int i = -2; i <= 2; i++) h.add(box(b, {-23, 0, Z + i * 5.5f}, {3, 17.5f, 1.1f}, .5f), METAL);
  h.cur = p;
  V k0{-10 - 22 * c, -9, 70 - 22 * s}, k1{-38, -14, 54}, k2{-24, -15, 41};
  h.add(min(caps(p, k0, k1, 2.4f), caps(p, k1, k2, 2.4f)), RUBBER);
  // antenna on the turntable, with a small dish
  V m0{-24, 20, 40}, m1{-26, 22, 88};
  h.add(caps(p, m0, m1, 1.7f), METAL);
  h.add(box(p, {-24, 20, 45}, {5, 5, 5}, 1), IRON);
  V f = p - V{-24, 22, 90}, n = norm({.8f, 0, .6f}); float along = dot(f, n), across = len(f - n * along);
  h.add(max(fabsf(along - across * across / 26) - .9f, across - 10.5f) * .6f, METAL);
  h.add(caps(f, {0, 0, 0}, n * 7, 1), DARK);
  h.add(ball(f, n * 7.5f, 1.9f), BRASS);
}
static const float TILT = .72f;
static Pose droneRaising(float t) { return {1 - sstep(0, .7f, t), TILT * sstep(.3f, 1, t), 0, 0}; }
static Pose droneShooting(int f) { static const float back[4] = {0, 6, 3.5f, 1.5f}; return {0, TILT, back[f], 0}; }
