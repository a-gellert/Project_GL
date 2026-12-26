-- Переводит желания игрока в действия бойца: движение от камеры, захват цели, удары, защита, броски.
-- Мышь: боец смотрит туда же, куда камера, и чуть доворачивает на врага в прицеле.
-- Касания: боец сам держит лицом ближайшего врага, камера помогает его не терять.
local C = require("modules.battle.combat")

local M = {}
M.LOCK_FAR, M.LOCK_LOSE = 7.5, 10

function M.new() return { target = nil, buffer = nil, throw = false } end

local function score(u, t, yaw)
	local dx, dz = t.x - u.x, t.z - u.z
	local d = math.sqrt(dx * dx + dz * dz)
	return d, math.abs(C.wrap(math.atan2(dx, dz) - yaw))
end

--- Кого держим в прицеле. yaw — куда смотрит камера или куда тянут стик.
function M.pick(w, u, yaw, cur, far)
	local best, best_s
	for _, t in ipairs(w.units) do
		if t.alive and t.team ~= u.team and t.state ~= "fall" then
			local d, a = score(u, t, yaw)
			if d <= (t == cur and M.LOCK_LOSE or far or M.LOCK_FAR) then
				local s = d + a * 3.2 - (t == cur and 1.3 or 0)
				if not best_s or s < best_s then best, best_s = t, s end
			end
		end
	end
	return best
end

local BUFFER = 0.28 -- нажал чуть раньше, чем боец освободился, — действие не пропадает

local function try(w, u, act, mx, mz)
	local n = act.name
	if n == "attack" then return C.attack(w, u, act.dir, act.hold) or u.queue ~= nil or u.state == "bash"
	elseif n == "dodge" then return C.dodge(w, u, mx, mz)
	elseif n == "kick" then return C.kick(w, u)
	elseif n == "aim" then return C.aim(w, u) end
	return true
end

--- c — modules/controls.lua, yaw — направление камеры, opt: { touch, assist }.
function M.update(p, w, u, c, yaw, dt, opt)
	local fx, fz = C.forward(yaw)
	local rx, rz = C.right(yaw)
	local mx, mz = rx * c.mx + fx * c.my, rz * c.mx + fz * c.my
	local moving = c.mx * c.mx + c.my * c.my > 0.02
	u.mx, u.mz = mx, mz
	if not u.alive then p.target = nil return end

	local look = (opt.touch and moving and u.state ~= "aim") and math.atan2(mx, mz) or yaw
	p.target = M.pick(w, u, look, p.target, u.state == "aim" and 30 or nil)
	local t = p.target
	local want = opt.touch and (moving and math.atan2(mx, mz) or u.want) or yaw
	if t then
		local d, a = score(u, t, yaw)
		local at = math.atan2(t.x - u.x, t.z - u.z)
		if opt.touch then
			if d < M.LOCK_FAR or u.state == "aim" then want = at end
		elseif opt.assist and (d < 4.2 and a < 0.75 or u.state == "aim" and a < 0.22) then want = at end
	end
	u.want = want

	local acts = c.take()
	for _, q in ipairs(acts) do
		local n, arg = q[1], q[2]
		if n == "attack" then p.buffer = { name = "attack", dir = arg, hold = true, t = BUFFER } p.held = true
		elseif n == "release" then
			p.held = false
			if p.buffer and p.buffer.name == "attack" then p.buffer.hold = false end
			C.release(w, u)
		elseif n == "side" then
			if p.buffer and p.buffer.name == "attack" then p.buffer.dir = arg
			elseif u.queue then u.queue.dir = arg
			else C.redirect(w, u, arg) end
		elseif n == "dodge" or n == "kick" then p.buffer = { name = n, t = BUFFER }
		elseif n == "aim" then p.throw = true p.buffer = { name = "aim", t = BUFFER * 2 }
		elseif n == "fire" then p.throw = "fire"
		elseif n == "cancel" then p.throw = false C.cancel_aim(w, u) end
	end
	local b = p.buffer
	if b then
		b.t = b.t - dt
		if try(w, u, b, mx, mz) or b.t <= 0 then p.buffer = nil end
	end
	if p.throw == "fire" then
		if u.state == "aim" then
			local aim_at = p.target
			if aim_at and not opt.touch then
				local _, a = score(u, aim_at, yaw)
				if a > 0.30 then aim_at = nil end -- мышью целятся сами
			end
			C.fire(w, u, aim_at)
			p.throw = false
		elseif not p.buffer then p.throw = false end
	end
	if c.block ~= (u.block_on or false) or (c.block and u.state == "idle") then C.block(w, u, c.block) end
end

return M
