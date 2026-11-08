-- Combat particle / trail / shockwave director.
-- One object pool, no runtime allocations in the hot path. All effects are
-- faceted shards or cubes tinted from the palette, matching the POLYGON look.
local pool = require("modules.pool_manager")
local palette = require("modules.palette")

local M = {}

local function color(name)
	return palette.get(name)
end

function M.new(shard_factory, cube_factory, size)
	local state = {
		shards = pool.new_model_pool(shard_factory, size),
		cubes = pool.new_model_pool(cube_factory, math.max(16, math.floor(size / 2))),
		parts = {},
		quality = 1,
	}
	return state
end

local function spawn(state, is_cube, x, y, z, color_name, count, speed, size, opts)
	opts = opts or {}
	local c = color(color_name)
	local n = math.max(1, math.floor(count * (state.quality or 1) + 0.5))
	for _ = 1, n do
		local obj = pool.acquire(is_cube and state.cubes or state.shards)
		if not obj then break end
		pool.set_tint(obj, opts.color and opts.color or c)
		local a = math.random() * math.pi * 2
		local up = (opts.up or 0.5) + math.random() * (opts.up_var or 1.0)
		local s = speed * (0.45 + math.random() * 0.8)
		local p = {
			obj = obj, cube = is_cube,
			x = x, y = y, z = z,
			vx = math.cos(a) * s, vy = up * s, vz = math.sin(a) * s,
			life = (opts.life or 0.40) + math.random() * (opts.life_var or 0.25),
			size = (size or 0.09) * (0.6 + math.random() * 0.8),
			gravity = opts.gravity or 14,
			drag = opts.drag or 0.98,
			spin = (math.random() - 0.5) * (opts.spin or 10),
			color = c,
		}
		p.max = p.life
		go.set_scale(p.size, obj.id)
		go.set_position(vmath.vector3(x, y, z), obj.id)
		state.parts[#state.parts + 1] = p
	end
end

function M.burst(state, x, y, z, color_name, count, speed, size, opts)
	spawn(state, false, x, y, z, color_name, count, speed, size, opts)
end

function M.sparks(state, x, y, z, count, opts)
	spawn(state, false, x, y, z, "spark", count, opts and opts.speed or 5, 0.06,
		{ up = 0.35, up_var = 1.1, life = 0.28, life_var = 0.18, gravity = 10, color = opts and opts.color or nil })
end

function M.dust(state, x, z, count, radius)
	radius = radius or 0.6
	for _ = 1, math.max(1, math.floor((count or 8) * (state.quality or 1))) do
		local a = math.random() * math.pi * 2
		local d = math.random() * radius
		spawn(state, true, x + math.cos(a) * d, 0.08, z + math.sin(a) * d,
			"sand_dark", 1, 1.6, 0.14,
			{ up = 0.1, up_var = 0.4, life = 0.5, life_var = 0.4, gravity = 2, drag = 0.9 })
	end
end

-- Ground shockwave: expanding ring of shards + dust.
function M.shockwave(state, x, y, z, color_name, radius, count)
	local n = count or 22
	for i = 1, n do
		local a = i / n * math.pi * 2
		local obj = pool.acquire(state.cubes)
		if obj then
			pool.set_tint(obj, color(color_name or "sand_dark"))
			local p = {
				obj = obj, cube = true, x = x, y = y or 0.1, z = z,
				vx = math.cos(a) * radius * 3.2, vy = 0.4 + math.random() * 0.5, vz = math.sin(a) * radius * 3.2,
				life = 0.38, max = 0.38, size = 0.12 + radius * 0.02, gravity = 3, drag = 0.86, spin = 4,
			}
			go.set_scale(p.size, obj.id)
			go.set_position(vmath.vector3(x, p.y, z), obj.id)
			state.parts[#state.parts + 1] = p
		end
	end
end

-- Weapon arc: two layers of shards along the swing path.
-- `style` is slash / backhand / thrust / overhead; combo is kept as fallback.
function M.slash(state, u, combo, style)
	local fx, fz = -math.sin(u.face or 0), -math.cos(u.face or 0)
	local rx, rz = -fz, fx
	style = style or ((combo == 3 and "overhead") or (combo == 2 and "backhand") or "slash")
	local side = (style == "backhand") and -1 or 1
	local reach = (u.cur_reach or u.reach or 2.0) * 0.9
	local y = 1.35 * (u.scale or 1)

	if style == "thrust" then
		for i = 1, 10 do
			local obj = pool.acquire(state.shards)
			if not obj then break end
			pool.set_tint(obj, color(i % 3 == 0 and "spark" or "white"))
			local spread = (math.random() - 0.5) * 0.16
			local px = u.x + fx * reach * (0.5 + i * 0.05) + rx * spread
			local pz = u.z + fz * reach * (0.5 + i * 0.05) + rz * spread
			local py = y + (math.random() - 0.5) * 0.12
			local p = {
				obj = obj, x = px, y = py, z = pz,
				vx = fx * 3.8, vy = 0.1, vz = fz * 3.8,
				life = 0.10, max = 0.10, size = 0.045, gravity = 4, drag = 0.88, spin = 8,
			}
			go.set_scale(p.size, obj.id)
			go.set_position(vmath.vector3(px, py, pz), obj.id)
			state.parts[#state.parts + 1] = p
		end
		return
	end

	local heavy = style == "overhead"
	local layers = {
		{ color = heavy and "spark" or "white", count = heavy and 12 or 8, size = 0.055, life = 0.13, speed = heavy and 3.4 or 2.2 },
		{ color = "sand_dark", count = heavy and 8 or 4, size = 0.09, life = 0.2, speed = 1.2 },
	}
	for _, layer in ipairs(layers) do
		for i = 1, layer.count do
			local t = (i / layer.count - 0.5) * (heavy and 0.42 or 1.55) * side
			local ct, st = math.cos(t), math.sin(t)
			local dx, dz = fx * ct + rx * st, fz * ct + rz * st
			local px, pz = u.x + dx * reach, u.z + dz * reach
			local py = y + (heavy and (0.55 - i * 0.11) or ((i - layer.count * 0.5) * 0.035 * -side))
			local obj = pool.acquire(state.shards)
			if not obj then break end
			pool.set_tint(obj, color(layer.color))
			local p = {
				obj = obj, x = px, y = py, z = pz,
				vx = dx * layer.speed, vy = heavy and -1.4 or 0.25, vz = dz * layer.speed,
				life = layer.life, max = layer.life, size = layer.size,
				gravity = heavy and 20 or 5, drag = 0.9, spin = 12,
			}
			go.set_scale(p.size, obj.id)
			go.set_position(vmath.vector3(px, py, pz), obj.id)
			state.parts[#state.parts + 1] = p
		end
	end
end

function M.hit(state, x, y, z, blocked, dir_x, dir_z, damage_type)
	if blocked then
		M.sparks(state, x, y, z, 9, { speed = 4.5 })
	else
		if damage_type == "blunt" then
			M.dust(state, x, z, 7, 0.55)
		end
		-- directional blood: a cone away from the hit
		local dx, dz = dir_x or 0, dir_z or 0
		local len = math.sqrt(dx * dx + dz * dz)
		if len > 0.01 then dx, dz = dx / len, dz / len end
		local blood = damage_type == "blunt" and 5 or (damage_type == "pierce" and 6 or 8)
		for i = 1, blood do
			local a = (math.random() - 0.5) * 0.9
			local ct, st = math.cos(a), math.sin(a)
			local obj = pool.acquire(state.shards)
			if not obj then break end
			pool.set_tint(obj, color("blood"))
			local sp = 2.0 + math.random() * 2.5
			local p = {
				obj = obj, x = x, y = y, z = z,
				vx = (dx * ct - dz * st) * sp, vy = 0.7 + math.random(), vz = (dz * ct + dx * st) * sp,
				life = 0.30 + math.random() * 0.2, max = 0.5, size = 0.05 + math.random() * 0.04,
				gravity = 16, drag = 0.94, spin = 8,
			}
			go.set_scale(p.size, obj.id)
			go.set_position(vmath.vector3(x, y, z), obj.id)
			state.parts[#state.parts + 1] = p
		end
	end
end

function M.feint(state, u)
	local fx, fz = -math.sin(u.face or 0), -math.cos(u.face or 0)
	local reach = (u.cur_reach or u.reach or 2.0) * 0.55
	local x, z = u.x + fx * reach, u.z + fz * reach
	M.dust(state, x, z, 4, 0.35)
	if state.quality > 0.7 then
		M.sparks(state, x, 1.2 * (u.scale or 1), z, 3, { speed = 2.2 })
	end
end

function M.kick(state, u, target)
	local fx, fz = -math.sin(u.face or 0), -math.cos(u.face or 0)
	local x = u.x + fx * ((u.cur_reach or u.reach or 2.0) * 0.35)
	local z = u.z + fz * ((u.cur_reach or u.reach or 2.0) * 0.35)
	M.dust(state, x, z, 6, 0.5)
	if target then
		M.sparks(state, target.x, 1.0 * (target.scale or 1), target.z, 6, { speed = 3.5 })
	end
end

function M.guard_break(state, x, y, z)
	M.sparks(state, x, y, z, 16, { speed = 6 })
	M.shockwave(state, x, 0.2, z, "spark", 0.9, 14)
end

function M.death(state, x, y, z)
	M.burst(state, x, y, z, "blood", 10, 4, 0.07)
	M.dust(state, x, z, 6, 0.8)
end

function M.update(state, dt)
	local parts = state.parts
	for i = #parts, 1, -1 do
		local p = parts[i]
		p.life = p.life - dt
		if p.life <= 0 then
			pool.release(p.cube and state.cubes or state.shards, p.obj)
			table.remove(parts, i)
		else
			p.vy = p.vy - p.gravity * dt
			p.vx, p.vz = p.vx * p.drag, p.vz * p.drag
			p.x, p.y, p.z = p.x + p.vx * dt, math.max(0.02, p.y + p.vy * dt), p.z + p.vz * dt
			go.set_position(vmath.vector3(p.x, p.y, p.z), p.obj.id)
			local k = p.life / p.max
			go.set_scale(p.size * (0.4 + k * 0.8), p.obj.id)
			if p.spin then
				go.set_rotation(vmath.quat_rotation_z(p.spin * (1 - k) * 0.4) * vmath.quat_rotation_x(p.spin * (1 - k) * 0.3), p.obj.id)
			end
		end
	end
end

function M.set_quality(state, quality)
	state.quality = quality or 1
end

return M
