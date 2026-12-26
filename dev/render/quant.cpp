// Reduces an RGBA image to 256 colours, alpha included, so the PNG is about a third of the size.
// Usage: quant <raw rgba in> <out: 1024 bytes of palette, then one index per pixel> [colours, 256 unless given]
#include <algorithm>
#include <cstdio>
#include <cstdlib>
#include <thread>
#include <unordered_map>
#include <vector>
using namespace std;
struct C { float v[4]; float w; };
int main(int c, char** a) {
  if (c < 3) return 1;
  const size_t colours = c > 3 ? atoi(a[3]) : 256;
  FILE* f = fopen(a[1], "rb"); if (!f) return 2;
  fseek(f, 0, SEEK_END); size_t n = ftell(f) / 4; rewind(f);
  vector<unsigned char> px(n * 4); if (fread(px.data(), 4, n, f) != n) return 3; fclose(f);
  // premultiplied colour, so nearly transparent pixels do not use up the palette
  auto key = [&](size_t i) { const unsigned char* p = &px[i * 4]; unsigned k = p[3]; for (int j = 0; j < 3; j++) k = k << 8 | (p[j] * p[3] / 255); return ((k >> 24) >> 2) << 18 | ((k >> 18) & 63) << 12 | ((k >> 10) & 63) << 6 | ((k >> 2) & 63); };
  unordered_map<unsigned, int> id; vector<C> h; vector<int> cell(n);
  for (size_t i = 0; i < n; i++) {
    if (px[i * 4 + 3] == 0) { cell[i] = -1; continue; }
    auto r = id.emplace(key(i), (int)h.size()); if (r.second) h.push_back({{0, 0, 0, 0}, 0});
    C& q = h[cell[i] = r.first->second]; const unsigned char* p = &px[i * 4];
    for (int j = 0; j < 3; j++) q.v[j] += p[j] * p[3] / 255.f; q.v[3] += p[3]; q.w++;
  }
  for (auto& q : h) for (float& v : q.v) v /= q.w;
  // median cut for the start, then k-means. Entry 0 stays fully transparent.
  vector<pair<int, int>> b{{0, (int)h.size()}};
  auto spread = [&](pair<int, int> r, int& ax) { float best = 0; ax = 0; for (int j = 0; j < 4; j++) { double s = 0, m = 0, w = 0; for (int i = r.first; i < r.second; i++) { s += h[i].v[j] * h[i].w; w += h[i].w; } m = s / w; s = 0; for (int i = r.first; i < r.second; i++) s += (h[i].v[j] - m) * (h[i].v[j] - m) * h[i].w; if (s > best) best = s, ax = j; } return best; };
  vector<C> hOrig = h; vector<float> sp; int ax; sp.push_back(spread(b[0], ax));
  while (b.size() < colours - 1) {
    int k = max_element(sp.begin(), sp.end()) - sp.begin(); if (sp[k] <= 0) break;
    auto r = b[k]; spread(r, ax);
    sort(h.begin() + r.first, h.begin() + r.second, [&](const C& x, const C& y) { return x.v[ax] < y.v[ax]; });
    double t = 0, w = 0; for (int i = r.first; i < r.second; i++) t += h[i].w;
    int m = r.first; while (m < r.second - 1 && w < t / 2) w += h[m++].w; m = max(m, r.first + 1);
    b[k] = {r.first, m}; b.push_back({m, r.second}); sp[k] = spread(b[k], ax); sp.push_back(spread(b.back(), ax));
  }
  vector<C> pal; for (auto r : b) { C q{{0, 0, 0, 0}, 0}; for (int i = r.first; i < r.second; i++) { for (int j = 0; j < 4; j++) q.v[j] += h[i].v[j] * h[i].w; q.w += h[i].w; } for (float& v : q.v) v /= q.w; pal.push_back(q); }
  h = hOrig; vector<int> at(h.size());
  for (int it = 0; it < 8; it++) {
    const int T = 4; vector<thread> th;
    for (int t = 0; t < T; t++) th.emplace_back([&, t] { for (size_t i = t; i < h.size(); i += T) { float best = 1e9f; for (size_t k = 0; k < pal.size(); k++) { float d = 0; for (int j = 0; j < 4; j++) d += (h[i].v[j] - pal[k].v[j]) * (h[i].v[j] - pal[k].v[j]); if (d < best) best = d, at[i] = k; } } });
    for (auto& t : th) t.join();
    if (it == 7) break;
    vector<C> s(pal.size(), C{{0, 0, 0, 0}, 0});
    for (size_t i = 0; i < h.size(); i++) { C& q = s[at[i]]; for (int j = 0; j < 4; j++) q.v[j] += h[i].v[j] * h[i].w; q.w += h[i].w; }
    for (size_t k = 0; k < pal.size(); k++) if (s[k].w > 0) for (int j = 0; j < 4; j++) pal[k].v[j] = s[k].v[j] / s[k].w;
  }
  vector<unsigned char> out(1024 + n);
  for (size_t k = 0; k < pal.size(); k++) { float al = max(pal[k].v[3], 1.f); for (int j = 0; j < 3; j++) out[k * 4 + 4 + j] = min(255.f, pal[k].v[j] * 255 / al + .5f); out[k * 4 + 7] = min(255.f, al + .5f); }
  for (size_t i = 0; i < n; i++) out[1024 + i] = cell[i] < 0 ? 0 : at[cell[i]] + 1;
  f = fopen(a[2], "wb"); fwrite(out.data(), 1, out.size(), f); fclose(f);
}
