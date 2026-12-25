shader_type canvas_item;
render_mode unshaded;

// One shader draws every level's ground as a single solid mass.
// The mask is a 2 px grid: R = solid (has collision), G = visual-only rock (island undersides).
// Everything else (caps, strata, stones, edges, grass, roots, icicles) is worked out per pixel,
// so pieces of terrain that touch merge with no seams, and all biomes share one look.

uniform sampler2D mask : filter_nearest, repeat_disable;
uniform sampler2D depth_map : filter_linear, repeat_disable;   // px to the open air / 128, 16 px grid
uniform vec2 origin;          // world position of mask cell (pad, pad)
uniform vec2 draw_origin;     // world position of this chunk rect's top-left pixel
uniform int pad = 16;         // mask cells of padding around the chunk
uniform int style = 0;        // 0 grass, 1 sand, 2 snow, 3 cave moss, 4 sky ruins
uniform vec4 cap_hi : source_color;
uniform vec4 cap_mid : source_color;
uniform vec4 cap_lo : source_color;
uniform vec4 fill_hi : source_color;
uniform vec4 fill_mid : source_color;
uniform vec4 fill_lo : source_color;
uniform vec4 rock_hi : source_color;
uniform vec4 rock_lo : source_color;
uniform vec4 edge : source_color;
uniform vec4 deco : source_color;   // roots / icicles / stalactites / vines
uniform vec4 deco2 : source_color;  // accents (flowers, shells, crystals)

// the open world: places without grass (caves, cellars) and the sandy shore
uniform vec4 bare[24];        // x, y, right, bottom in world px
uniform int bare_count = 0;
uniform float sand_from = 1000000.0;

varying vec2 lp;

void vertex() {
	lp = VERTEX;
}

float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

int cell(ivec2 w) {
	ivec2 o = ivec2(floor(origin));
	ivec2 c = (w - o);
	c = ivec2(floor(vec2(c) / 2.0)) + ivec2(pad);
	ivec2 sz = textureSize(mask, 0);
	if (c.x < 0 || c.y < 0 || c.x >= sz.x || c.y >= sz.y) return 0;
	vec4 m = texelFetch(mask, c, 0);
	if (m.r > 0.5) return 2;
	if (m.g > 0.5) return 1;
	return 0;
}
float bayer(ivec2 p) {
	int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return float(m[(p.y & 3) * 4 + (p.x & 3)]) / 16.0;
}
bool S(ivec2 w) { return cell(w) > 0; }

void fragment() {
	ivec2 p = ivec2(floor(draw_origin + lp));
	vec2 pf = vec2(p);
	int here = cell(p);
	vec4 col = vec4(0.0);
	int look = style;
	vec3 top_hi = cap_hi.rgb;
	vec3 top_mid = cap_mid.rgb;
	vec3 top_lo = cap_lo.rgb;
	bool stone = false;
	for (int k = 0; k < bare_count; k++) {
		if (pf.x >= bare[k].x && pf.x <= bare[k].z && pf.y >= bare[k].y && pf.y <= bare[k].w) stone = true;
	}
	if (stone) {
		look = 5;
		top_hi = mix(rock_hi.rgb, fill_hi.rgb, 0.35);
		top_mid = mix(rock_lo.rgb, fill_hi.rgb, 0.4);
		top_lo = mix(rock_lo.rgb, fill_lo.rgb, 0.5);
	} else if (pf.x > sand_from + h1(floor(pf.y / 2.0)) * 14.0) {
		look = 1;
		top_hi = mix(cap_hi.rgb, vec3(1.0, 0.93, 0.7), 0.7);
		top_mid = mix(cap_hi.rgb, vec3(0.86, 0.74, 0.48), 0.65) * (0.5 + 0.5 * cap_hi.r);
		top_lo = mix(fill_hi.rgb, top_mid, 0.4);
	}
	if (here > 0) {
		// distance to the open air above / below / to each side (1 px steps)
		int dt = 99;
		for (int k = 1; k <= 14; k++) { if (!S(p - ivec2(0, k))) { dt = k - 1; break; } }
		int db = 99;
		for (int k = 1; k <= 6; k++) { if (!S(p + ivec2(0, k))) { db = k - 1; break; } }
		int dl = 99;
		for (int k = 1; k <= 6; k++) { if (!S(p - ivec2(k, 0))) { dl = k - 1; break; } }
		int dr = 99;
		for (int k = 1; k <= 6; k++) { if (!S(p + ivec2(k, 0))) { dr = k - 1; break; } }
		int ds = min(dl, dr);
		// coarse depth below the surface, for the darkening that makes it read as one mass
		float deep = 0.0;
		for (int k = 1; k <= 12; k++) { if (S(p - ivec2(0, 14 + k * 8))) deep += 1.0; else break; }
		bool erase = false;
		// rounded corners
		float rt = 3.0;
		if (dt < 3 && ds < 3) {
			vec2 d = vec2(rt - float(dt) - 0.5, rt - float(ds) - 0.5);
			if (dot(d, d) > rt * rt) erase = true;
		}
		float rb = 5.0;
		if (db < 5 && ds < 5) {
			vec2 d = vec2(rb - float(db) - 0.5, rb - float(ds) - 0.5);
			if (dot(d, d) > rb * rb) erase = true;
		}
		// rough sides and underside (never the walking surface)
		if (ds == 0 && dt > 3 && h2(vec2(floor(pf.y / 3.0), float(dl == 0) + floor(pf.x / 64.0))) < 0.35) erase = true;
		if (db == 0 && ds > 2 && h2(vec2(floor(pf.x / 3.0), 9.0)) < 0.4) erase = true;
		if (!erase) {
			// ---- body: calm soil. Soft patches, dithered, darker the deeper it is
			float around = texture(depth_map, (pf - floor(origin) + float(pad) * 2.0) / (vec2(textureSize(depth_map, 0)) * 16.0)).r * 128.0;
			float fdepth = dt < 14 ? float(dt) : max(14.0, around);
			float patchy = mix(mix(h2(floor(pf / vec2(26.0, 13.0))), h2(floor(pf / vec2(26.0, 13.0)) + vec2(1.0, 0.0)), smoothstep(0.0, 1.0, fract(pf.x / 26.0))),
				mix(h2(floor(pf / vec2(26.0, 13.0)) + vec2(0.0, 1.0)), h2(floor(pf / vec2(26.0, 13.0)) + vec2(1.0, 1.0)), smoothstep(0.0, 1.0, fract(pf.x / 26.0))), smoothstep(0.0, 1.0, fract(pf.y / 13.0)));
			float lum = clamp(1.0 - fdepth / 80.0, 0.0, 1.0) * (0.55 + 0.75 * patchy);
			float lv = floor(lum * 5.0 + bayer(p)) / 5.0;
			vec3 c = lv < 0.5 ? mix(fill_lo.rgb, fill_mid.rgb, lv * 2.0) : mix(fill_mid.rgb, fill_hi.rgb, lv * 2.0 - 1.0);
			if (look == 4) {
				// carved stone blocks for the sky ruins
				float row = floor(pf.y / 8.0);
				float bx = floor((pf.x + mod(row, 2.0) * 7.0) / 14.0);
				vec2 inb = vec2(mod(pf.x + mod(row, 2.0) * 7.0, 14.0), mod(pf.y, 8.0));
				c = mix(fill_mid.rgb, fill_hi.rgb, h2(vec2(bx, row)) * 0.5);
				if (inb.y < 1.0 || inb.x < 1.0) c = fill_lo.rgb;
				else if (inb.y < 2.0) c = mix(c, fill_hi.rgb, 0.5);
				if (h2(vec2(bx, row) + 3.0) < 0.12) c = mix(c, rock_lo.rgb, 0.5); // weathered block
			}
			// a few big stones close to the surface, fewer below
			vec2 g = vec2(46.0, 26.0);
			vec2 gi = floor(vec2(pf.x + floor(pf.y / g.y) * 17.0, pf.y) / g);
			float pick = h2(gi);
			if (look != 4 && pick > (fdepth < 46.0 ? 0.52 : 0.8)) {
				vec2 ctr = (gi + vec2(0.35 + 0.3 * h2(gi + 1.7), 0.35 + 0.3 * h2(gi + 5.1))) * g;
				ctr.x -= floor(pf.y / g.y) * 17.0;
				vec2 rad = vec2(5.0 + 6.0 * h2(gi + 2.2), 3.5 + 2.5 * h2(gi + 8.3));
				vec2 q = (pf - ctr) / rad;
				float e = pow(abs(q.x), 2.6) + pow(abs(q.y), 2.6);
				if (e < 1.0) {
					float l = -q.y * 0.8 + q.x * 0.35;
					c = l > 0.62 ? rock_hi.rgb : (l > 0.05 ? mix(rock_lo.rgb, rock_hi.rgb, 0.45) : (l > -0.6 ? rock_lo.rgb : mix(rock_lo.rgb, edge.rgb, 0.55)));
					c = mix(c, fill_lo.rgb, clamp(fdepth / 130.0, 0.0, 0.6));
				}
			}
			// cap layer on exposed tops
			float capT = 4.0 + floor(2.4 * abs(sin(pf.x * 0.21)) + 2.0 * abs(sin(pf.x * 0.071 + 1.0)));
			if (look == 3) capT = 2.0 + floor(h1(floor(pf.x / 4.0)) * 2.0);
			if (look == 4 || look == 5) capT = 3.0;
			float fdt = float(dt);
			if (fdt < capT) {
				c = top_mid;
				if (dt == 0) c = top_hi;
				else if (fdt >= capT - 1.0) c = top_lo;
				if (look == 0 && dt == 1 && h2(pf + 4.0) < 0.06) c = deco2.rgb; // tiny flowers
			} else if (fdt < capT + 3.0 && h1(floor(pf.x / 2.0) + 17.0) < (look == 2 ? 0.45 : 0.3)) {
				c = top_lo; // drips of the cap into the soil
			} else if (fdt < capT + 4.0) {
				c = mix(c, fill_lo.rgb, 0.55); // shadow under the cap
			}
			// shading: depth, rims
			float shade = clamp(deep / 9.0, 0.0, 1.0);
			if (dt < 14) shade = 0.0;
			if (look == 4) c = mix(c, fill_lo.rgb * 0.8, shade * 0.6);
			if (fdt >= capT) {
				if (ds == 0 || db == 0) c = edge.rgb;
				else if (ds == 1 || db == 1) c = mix(c, edge.rgb, 0.5);
				else if (db < 4) c = mix(c, fill_lo.rgb, 0.4);
			}
			if (here == 1) c = mix(c, fill_lo.rgb, 0.25);
			col = vec4(c, 1.0);
		}
	} else {
		// ---- open air: blades on top surfaces, things hanging under undersides
		int below = 0;
		for (int k = 1; k <= 7; k++) { if (cell(p + ivec2(0, k)) == 2) { below = k; break; } }
		if (below > 0 && !S(p + ivec2(0, below - 1))) {
			float colx = floor(pf.x);
			float hgt;
			if (look == 0) hgt = (mod(colx, 2.0) < 1.0) ? max(0.0, floor(1.0 + 2.6 * sin(colx * 0.09) + 2.4 * sin(colx * 0.31 + 2.0) + h1(colx) * 3.0)) : 0.0;
			else if (look == 1) hgt = (h1(floor(colx / 9.0)) < 0.18 && h1(colx) < 0.7) ? 1.0 + floor(h1(colx + 3.1) * 5.0) : 0.0;
			else if (look == 2) hgt = (h1(floor(colx / 3.0)) < 0.35) ? 1.0 : 0.0;
			else if (look == 5) hgt = 0.0;
			else if (look == 3) hgt = (h1(colx) < 0.25) ? 1.0 + floor(h1(colx + 3.1) * 2.0) : 0.0;
			else hgt = (h1(colx) < 0.35) ? 1.0 + floor(h1(colx + 3.1) * 3.0) : 0.0;
			// edges of a surface get no blades so ledges read crisply
			if (!S(p + ivec2(-3, below)) || !S(p + ivec2(3, below))) hgt = 0.0;
			if (float(below) <= hgt) {
				col = vec4(float(below) == hgt ? top_hi : top_mid, 1.0);
				if (look == 0 && float(below) == hgt && h1(colx + 9.0) < 0.08) col = vec4(deco2.rgb, 1.0);
			}
		}
		if (col.a == 0.0) {
			int above = 0;
			for (int k = 1; k <= 22; k++) { if (S(p - ivec2(0, k))) { above = k; break; } }
			if (above > 0) {
				float colx = floor(pf.x);
				float len = 0.0;
				float wid = 1.0;
				if (look == 0) { len = (h1(colx * 0.37) < 0.12) ? 4.0 + floor(h1(colx + 7.0) * 12.0) : 0.0; }
				else if (look == 1) { len = (h1(colx * 0.37) < 0.08) ? 3.0 + floor(h1(colx + 7.0) * 8.0) : 0.0; }
				else if (look == 2) {
					// icicles: 5 px wide groups that taper to a point
					float gx = floor(pf.x / 6.0);
					float off = abs(mod(pf.x, 6.0) - 2.5);
					float L = (h1(gx * 1.3) < 0.45) ? 4.0 + floor(h1(gx + 2.0) * 12.0) : 0.0;
					len = L * (1.0 - off / 3.0);
				}
				else if (look == 3) {
					float gx = floor(pf.x / 8.0);
					float off = abs(mod(pf.x, 8.0) - 3.5);
					float L = (h1(gx * 1.7) < 0.4) ? 4.0 + floor(h1(gx + 2.0) * 16.0) : 0.0;
					len = L * (1.0 - off / 4.0);
				}
				else { len = (h1(colx * 0.37) < 0.1) ? 6.0 + floor(h1(colx + 7.0) * 14.0) : 0.0; }
				if (float(above) <= len) {
					vec3 dc = deco.rgb;
					if (float(above) > len - 2.0) dc = mix(deco.rgb, top_hi, 0.4);
					if (look == 0 || look == 4) {
						// roots / vines sway a pixel sideways
						if (mod(float(above) + colx, 5.0) < 1.0) dc = mix(dc, edge.rgb, 0.5);
					}
					col = vec4(dc, 1.0);
				}
			}
		}
	}
	COLOR = col;
}
