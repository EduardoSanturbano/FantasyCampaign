--!strict
-- Flat-top hex grid math for the travel board (axial coordinates q, r; "odd-q" offset columns
-- for laying out a rectangle of hexes). Shared by the server (rules) and the client (highlights).

local HexGrid = {}

HexGrid.DIRS = { { 1, 0 }, { 1, -1 }, { 0, -1 }, { -1, 0 }, { -1, 1 }, { 0, 1 } }

function HexGrid.key(q: number, r: number): string
	return `{q},{r}`
end

-- offset (column, row; row 0 at the north) -> axial
function HexGrid.fromOffset(col: number, row: number): (number, number)
	return col, row - (col - col % 2) / 2
end

function HexGrid.toOffset(q: number, r: number): (number, number)
	return q, r + (q - q % 2) / 2
end

-- the centre of a hex in board space (+X east, +Z south), circumradius R
function HexGrid.center(q: number, r: number, R: number): Vector3
	return Vector3.new(R * 1.5 * q, 0, R * math.sqrt(3) * (r + q / 2))
end

function HexGrid.distance(q1: number, r1: number, q2: number, r2: number): number
	return (math.abs(q1 - q2) + math.abs(q1 + r1 - q2 - r2) + math.abs(r1 - r2)) / 2
end

local function round(q: number, r: number): (number, number)
	local s = -q - r
	local rq, rr, rs = math.round(q), math.round(r), math.round(s)
	local dq, dr, ds = math.abs(rq - q), math.abs(rr - r), math.abs(rs - s)
	if dq > dr and dq > ds then
		rq = -rr - rs
	elseif dr > ds then
		rr = -rq - rs
	end
	return rq, rr
end

-- the hexes on a straight line between two hexes, both ends included
function HexGrid.line(q1: number, r1: number, q2: number, r2: number): { { number } }
	local n = HexGrid.distance(q1, r1, q2, r2)
	local out = {}
	for i = 0, n do
		local t = if n == 0 then 0 else i / n
		local q, r = round(q1 + (q2 - q1) * t + 1e-6, r1 + (r2 - r1) * t + 1e-6)
		table.insert(out, { q, r })
	end
	return out
end

-- Everything reachable from (q, r) in at most `steps` moves. A hex where `stops` is true can be
-- entered but not crossed (an event or a destination). Returns the distance and the previous
-- hex of each reachable key.
function HexGrid.reach(q: number, r: number, steps: number, passable: (number, number) -> boolean,
	stops: (number, number) -> boolean): ({ [string]: number }, { [string]: { number } })
	local start = HexGrid.key(q, r)
	local dist: { [string]: number } = { [start] = 0 }
	local prev: { [string]: { number } } = {}
	local queue = { { q, r } }
	local head = 1
	while queue[head] do
		local cur = queue[head]
		head += 1
		local ck = HexGrid.key(cur[1], cur[2])
		local d = dist[ck]
		if d < steps and (ck == start or not stops(cur[1], cur[2])) then
			for _, dir in HexGrid.DIRS do
				local nq, nr = cur[1] + dir[1], cur[2] + dir[2]
				local nk = HexGrid.key(nq, nr)
				if dist[nk] == nil and passable(nq, nr) then
					dist[nk] = d + 1
					prev[nk] = cur
					table.insert(queue, { nq, nr })
				end
			end
		end
	end
	return dist, prev
end

-- The steps from the start to (q, r), start excluded, following `prev` from HexGrid.reach.
function HexGrid.path(prev: { [string]: { number } }, q: number, r: number): { { number } }
	local out = {}
	local cur: { number }? = { q, r }
	while cur and prev[HexGrid.key(cur[1], cur[2])] do
		table.insert(out, 1, cur)
		cur = prev[HexGrid.key(cur[1], cur[2])]
	end
	return out
end

return HexGrid
