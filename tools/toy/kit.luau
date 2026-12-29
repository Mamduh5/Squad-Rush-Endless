-- A small modelling kit for molded-plastic toys (Studio Edit). Shapes are closed, slightly
-- overlapping solids with smooth normals; soft shading is baked into vertex colours.
-- Every shape: b:shape(cframe, ..., color, options). Units are studs, models face -Z.
local AssetService = game:GetService("AssetService")
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local Kit = {}
local B = {}
B.__index = B

function Kit.new() return setmetatable({ p = {}, t = {}, at = C() }, B) end

-- Adds one closed solid. warp bends points in the shape's own space.
function B:solid(cf, points, tris, color, o)
	o = o or {}
	local base, volume = #self.p, 0
	local local_ = {}
	for i, q in points do
		if o.taper then
			local k = math.clamp((q.Y - o.low) / (o.high - o.low), 0, 1)
			q = V(q.X * (1 + (o.taper[1] - 1) * k), q.Y, q.Z * (1 + (o.taper[2] - 1) * k))
		end
		if o.warp then q = o.warp(q) end
		local_[i] = q
		self.p[base + i] = self.at * (cf * q)
	end
	for _, t in tris do volume += local_[t[1]]:Dot(local_[t[2]]:Cross(local_[t[3]])) end
	for _, t in tris do
		local shade = t[4] or color
		if volume >= 0 then table.insert(self.t, { base + t[1], base + t[2], base + t[3], shade, o.glow })
		else table.insert(self.t, { base + t[1], base + t[3], base + t[2], shade, o.glow }) end
	end
	return self
end

-- Box with a soft edge: 44 triangles, or 108 with o.round.
function B:box(cf, size, r, color, o)
	o = table.clone(o or {})
	local h = size / 2
	o.low, o.high = -h.Y, h.Y
	r = math.min(r, h.X * 0.98, h.Y * 0.98, h.Z * 0.98)
	local pts, tris, index = {}, {}, {}
	if o.round then
		local function get(q)
			local inner = V(math.clamp(q.X, r - h.X, h.X - r), math.clamp(q.Y, r - h.Y, h.Y - r), math.clamp(q.Z, r - h.Z, h.Z - r))
			local d = q - inner
			local at = inner + d.Unit * r
			local key = string.format("%.4f,%.4f,%.4f", at.X, at.Y, at.Z)
			if not index[key] then table.insert(pts, at) index[key] = #pts end
			return index[key]
		end
		for axis = 1, 3 do
			for _, side in { -1, 1 } do
				local e = { h.X, h.Y, h.Z }
				local a1, a2 = axis % 3 + 1, (axis + 1) % 3 + 1
				local l1, l2 = { -e[a1], r - e[a1], e[a1] - r, e[a1] }, { -e[a2], r - e[a2], e[a2] - r, e[a2] }
				local function at(i, j)
					local c = {}
					c[axis], c[a1], c[a2] = side * e[axis], l1[i], l2[j]
					return get(V(c[1], c[2], c[3]))
				end
				for i = 1, 3 do for j = 1, 3 do
					local p, q, s, t = at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1)
					if side < 0 then q, t = t, q end
					table.insert(tris, { p, q, s }) table.insert(tris, { p, s, t })
				end end
			end
		end
	else
		-- Three vertices per corner, one on each face.
		local id = {}
		for c = 0, 7 do
			local s = V(if c % 2 == 1 then 1 else -1, if c // 2 % 2 == 1 then 1 else -1, if c // 4 == 1 then 1 else -1)
			local e, k = s * h, s * (h - V(r, r, r))
			id[c] = {}
			for axis, q in { V(e.X, k.Y, k.Z), V(k.X, e.Y, k.Z), V(k.X, k.Y, e.Z) } do table.insert(pts, q) id[c][axis] = #pts end
		end
		local function out(a, b2, c2, d2) -- orient by position: the solid is convex
			local function add(i, j, k)
				local n = (pts[j] - pts[i]):Cross(pts[k] - pts[i])
				if n:Dot(pts[i] + pts[j] + pts[k]) < 0 then j, k = k, j end
				table.insert(tris, { i, j, k })
			end
			add(a, b2, c2)
			if d2 then add(a, c2, d2) end
		end
		local bit = { 1, 2, 4 }
		for axis = 1, 3 do
			local u, w = bit[axis % 3 + 1], bit[(axis + 1) % 3 + 1]
			for _, f in { 0, bit[axis] } do out(id[f][axis], id[f + u][axis], id[f + u + w][axis], id[f + w][axis]) end
			local a1, a2 = axis % 3 + 1, (axis + 1) % 3 + 1
			for _, e in { 0, u, w, u + w } do
				local e2 = e + bit[axis]
				out(id[e][a1], id[e2][a1], id[e2][a2], id[e][a2])
			end
		end
		for c = 0, 7 do out(id[c][1], id[c][2], id[c][3]) end
	end
	return self:solid(cf, pts, tris, color, o)
end

-- Solid of revolution around Y. profile: { {radius, y, color?, hard?}, ... } from bottom to top;
-- a point's colour paints the band above it, hard makes a crisp edge.
function B:lathe(cf, profile, sides, color, o)
	local pts, tris = {}, {}
	local function ring(r, y)
		local ids = {}
		if r < 1e-4 then table.insert(pts, V(0, y, 0)) for i = 1, sides do ids[i] = #pts end return ids end
		for i = 1, sides do
			local a = (i - 0.5) / sides * math.pi * 2
			table.insert(pts, V(math.cos(a) * r, y, math.sin(a) * r)) ids[i] = #pts
		end
		return ids
	end
	local rows = {}
	local list = table.clone(profile)
	if list[1][1] > 0 then table.insert(list, 1, { 0, list[1][2], nil, true }) list[2] = { list[2][1], list[2][2], list[2][3], true } end
	local last = list[#list]
	if last[1] > 0 then list[#list] = { last[1], last[2], last[3], true } table.insert(list, { 0, last[2] }) end
	for i, q in list do rows[i] = { low = ring(q[1], q[2]) } rows[i].high = if q[4] then ring(q[1], q[2]) else rows[i].low end
	local shade
	for i = 1, #list - 1 do
		shade = list[i][3] or shade
		local a, b2 = rows[i].high, rows[i + 1].low
		for s = 1, sides do
			local n = s % sides + 1
			if list[i][1] > 1e-4 then table.insert(tris, { a[s], b2[s], a[n], shade }) end
			if list[i + 1][1] > 1e-4 then table.insert(tris, { a[n], b2[s], b2[n], shade }) end
		end
	end
	return self:solid(cf, pts, tris, color, o)
end

-- Tapered limb with round ends.
function B:limb(from, to, r1, r2, color, sides, o)
	local d = to - from
	local len = d.Magnitude
	local up = d.Unit
	local side = if math.abs(up.Y) > 0.98 then V(1, 0, 0) else up:Cross(V(0, 1, 0)).Unit
	local cf = CFrame.fromMatrix(from, side, up)
	local k = 0.72
	return self:lathe(cf, { { 0, -r1 }, { r1 * k, -r1 * k }, { r1, 0 }, { r2, len }, { r2 * k, len + r2 * k }, { 0, len + r2 } }, sides or 8, color, o)
end

function B:ball(cf, size, color, sides, o)
	local n = math.max(3, math.floor((sides or 10) / 2))
	local prof = {}
	for i = 0, n do local a = -math.pi / 2 + math.pi * i / n table.insert(prof, { if i == 0 or i == n then 0 else math.cos(a), math.sin(a) }) end
	local s = if typeof(size) == "number" then V(size, size, size) else size
	o = table.clone(o or {})
	local more = o.warp
	o.warp = function(q) q = q * s return if more then more(q) else q end
	return self:lathe(cf, prof, sides or 10, color, o)
end

-- Round bar with a crisp end, along the frame's Y axis.
function B:drum(cf, r, height, color, sides, bevel, o)
	local h, e = height / 2, bevel or math.min(r, height) * 0.18
	return self:lathe(cf, { { r - e, -h, nil, true }, { r, e - h }, { r, h - e }, { r - e, h, nil, true } }, sides or 10, color, o)
end

-- A flat outline (x, y) given thickness along Z with beveled edges. Outlines may be concave.
function B:cut(cf, outline, depth, bevel, color, o)
	local n, area = #outline, 0
	for i, p in outline do local q = outline[i % n + 1] area += p[1] * q[2] - q[1] * p[2] end
	local line = {}
	for i = 1, n do line[i] = if area > 0 then outline[i] else outline[n + 1 - i] end
	local pts, tris, h = {}, {}, depth / 2
	local rings = {}
	for r = 1, 4 do
		rings[r] = {}
		local inset, z = if r == 1 or r == 4 then bevel else 0, ({ -h, bevel - h, h - bevel, h })[r]
		for i = 1, n do
			local a, p, c = line[(i - 2) % n + 1], line[i], line[i % n + 1]
			local d1, d2 = Vector2.new(p[1] - a[1], p[2] - a[2]).Unit, Vector2.new(c[1] - p[1], c[2] - p[2]).Unit
			local m = Vector2.new(-d1.Y - d2.Y, d1.X + d2.X)
			m = m / math.max(0.35, m.Magnitude ^ 2 / 2)
			table.insert(pts, V(p[1] + m.X * inset, p[2] + m.Y * inset, z)) rings[r][i] = #pts
		end
	end
	for r = 1, 3 do for i = 1, n do
		local j = i % n + 1
		table.insert(tris, { rings[r][i], rings[r][j], rings[r + 1][j] }) table.insert(tris, { rings[r][i], rings[r + 1][j], rings[r + 1][i] })
	end end
	local left = {} for i = 1, n do left[i] = i end
	local function cross(a, b2, c) return (b2[1] - a[1]) * (c[2] - a[2]) - (b2[2] - a[2]) * (c[1] - a[1]) end
	local guard = 0
	while #left > 2 and guard < 400 do
		guard += 1
		for k = 1, #left do
			local ia, ib, ic = left[(k - 2) % #left + 1], left[k], left[k % #left + 1]
			local a, b2, c = line[ia], line[ib], line[ic]
			local ok = cross(a, b2, c) > 1e-9
			if ok then for _, m in left do if m ~= ia and m ~= ib and m ~= ic then
				local q = line[m]
				if cross(a, b2, q) >= 0 and cross(b2, c, q) >= 0 and cross(c, a, q) >= 0 then ok = false break end
			end end end
			if ok then
				table.insert(tris, { rings[4][ia], rings[4][ib], rings[4][ic] }) table.insert(tris, { rings[1][ia], rings[1][ic], rings[1][ib] })
				table.remove(left, k)
				break
			end
		end
	end
	return self:solid(cf, pts, tris, color, o)
end

-- A bent round wire through points (springs, handles).
function B:wire(points, r, color, sides)
	for i = 1, #points - 1 do self:limb(points[i], points[i + 1], r, r, color, sides or 5) end
	return self
end

function Kit.star(r, inner)
	local out = {}
	for i = 0, 9 do local a, k = math.pi / 2 + i * math.pi / 5, if i % 2 == 0 then r else r * (inner or 0.46) table.insert(out, { math.cos(a) * k, math.sin(a) * k }) end
	return out
end

local RAYS = {}
for i = 1, 18 do
	local z, a = 1 - (i - 0.5) / 18, i * 2.399963
	local s = math.sqrt(1 - z * z)
	RAYS[i] = V(math.cos(a) * s, math.sin(a) * s, z)
end

-- o: reach (how far soft shadows spread), dark (0 none, 1 strong), material, reflect
function B:finish(name, parent, o)
	o = o or {}
	local low, high = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
	for _, q in self.p do low, high = low:Min(q), high:Max(q) end
	local center = (low + high) / 2
	local mesh = AssetService:CreateEditableMesh()
	local vid, normal = {}, {}
	for i, q in self.p do vid[i] = mesh:AddVertex(q - center) normal[i] = Vector3.zero end
	local kept = {}
	for _, t in self.t do
		local n = (self.p[t[2]] - self.p[t[1]]):Cross(self.p[t[3]] - self.p[t[1]])
		if n.Magnitude > 1e-7 then
			for k = 1, 3 do normal[t[k]] += n end
			table.insert(kept, t)
		end
	end
	for _, t in kept do t.face = mesh:AddTriangle(vid[t[1]], vid[t[2]], vid[t[3]]) end
	local nid, shade = {}, {}
	local reach, dark = o.reach or 0.9, o.dark or 0.62
	for i, n in normal do
		n = if n.Magnitude > 0 then n.Unit else V(0, 1, 0)
		normal[i], nid[i] = n, mesh:AddNormal(n)
		local open = 1
		if dark > 0 then
			local frame = CFrame.lookAt(Vector3.zero, -n, if math.abs(n.Y) > 0.9 then V(1, 0, 0) else V(0, 1, 0))
			local shut = 0
			for _, ray in RAYS do
				local dir = frame:VectorToWorldSpace(ray)
				local face, hit = mesh:RaycastLocal(self.p[i] - center + n * 0.012, dir * reach)
				if face and hit then shut += 1 - (hit - (self.p[i] - center)).Magnitude / reach end
			end
			open = 1 - shut / #RAYS
		end
		shade[i] = (1 - dark * (1 - open)) * (0.93 + 0.07 * n.Y)
	end
	local colors = {}
	for _, t in kept do
		local ids = {}
		for k = 1, 3 do
			local s = if t[5] then 1 else shade[t[k]]
			local c = t[4]
			-- Shadows keep their colour instead of going grey, like light inside plastic.
			local q = Color3.new(math.clamp(c.R * s ^ (1.25 - 0.4 * c.R), 0, 1), math.clamp(c.G * s ^ (1.25 - 0.4 * c.G), 0, 1), math.clamp(c.B * s ^ (1.25 - 0.4 * c.B), 0, 1))
			local key = q:ToHex()
			colors[key] = colors[key] or mesh:AddColor(q, 1)
			ids[k] = colors[key]
		end
		mesh:SetFaceColors(t.face, ids)
		mesh:SetFaceNormals(t.face, { nid[t[1]], nid[t[2]], nid[t[3]] })
	end
	local part = AssetService:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Box })
	part.Name, part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = name, true, false, false, false
	part.Material, part.Reflectance = o.material or Enum.Material.SmoothPlastic, o.reflect or 0
	part.Color = Color3.new(1, 1, 1)
	part.CFrame = C(center)
	part:SetAttribute("Rest", C(center))
	part:SetAttribute("Tris", #kept)
	local old = parent:FindFirstChild(name)
	if old then part:SetAttribute("Asset", old:GetAttribute("Asset")) old:Destroy() end
	part.Parent = parent
	return #kept, mesh
end

return Kit
