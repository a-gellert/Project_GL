-- Камера: за плечом в бою, перелёты между местами лагеря, тряска, наезд. yaw — куда смотрит (как face у бойца).
local M = {}
M.FOV = 0.92
M.FOV_MAX = 1.42 -- вертикальный телефон: шире картинка уже гнётся
local sin, cos, exp, sqrt, min, max = math.sin, math.cos, math.exp, math.sqrt, math.min, math.max

M.PITCH = 0.44 -- обычный наклон в бою
local c = { yaw = 0, pitch = 0.44, dist = 6.0, fov = M.FOV, trauma = 0, t = 0, kx = 0, ky = 0, kz = 0, zoom = 0,
	pos = vmath.vector3(0, 3, -6), look = vmath.vector3(0, 1.4, 0), aspect = 1.78, back = 0 }
M.c = c

function M.shake(n) c.trauma = min(1, c.trauma + n) end
function M.kick(x, y, z) c.kx, c.ky, c.kz = c.kx + x, c.ky + y, c.kz + z end
function M.zoom(n) c.zoom = n end

local function wrap(a)
	while a > math.pi do a = a - 2 * math.pi end
	while a < -math.pi do a = a + 2 * math.pi end
	return a
end

local function apply(id, comp, dt)
	c.t = c.t + dt
	c.trauma = max(0, c.trauma - dt * 1.7)
	local e = exp(-9 * dt)
	c.kx, c.ky, c.kz = c.kx * e, c.ky * e, c.kz * e
	local s = c.trauma * c.trauma
	local t = c.t * 31
	local p = vmath.vector3(c.pos.x + c.kx, c.pos.y + c.ky, c.pos.z + c.kz)
	local d = c.look - p
	local flat = sqrt(d.x * d.x + d.z * d.z)
	local yaw, pitch = math.atan2(-d.x, -d.z), math.atan2(d.y, flat)
	yaw = yaw + s * 0.045 * (sin(t * 1.1) + sin(t * 2.3 + 1)) * 0.5
	pitch = pitch + s * 0.045 * (sin(t * 1.3 + 2) + sin(t * 2.7)) * 0.5
	local roll = s * 0.05 * sin(t * 1.7 + 4)
	local rot = vmath.quat_rotation_y(yaw) * vmath.quat_rotation_x(pitch) * vmath.quat_rotation_z(roll)
	go.set_position(p, id)
	go.set_rotation(rot, id)
	c.rot, c.eye = rot, p
	c.fx, c.fy, c.fz = -sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch)
	c.rx, c.rz = cos(yaw), -sin(yaw)
	c.ux, c.uy, c.uz = sin(yaw) * sin(pitch), cos(pitch), cos(yaw) * sin(pitch)
	c.fov = c.fov + (M.FOV * (1 - c.zoom) - c.fov) * (1 - exp(-8 * dt))
	-- на узком экране держим ширину обзора
	local fov = c.fov
	if c.aspect < 1.5 then fov = min(c.fov_max or M.FOV_MAX, 2 * math.atan(math.tan(fov / 2) * 1.5 / c.aspect)) end
	c.fov_now = fov
	if c.set_fov ~= fov then c.set_fov = fov go.set(comp, "fov", fov) end
end

--- Бой: focus — боец, radius — стена арены.
function M.follow(id, comp, u, radius, dt, opt)
	opt = opt or {}
	local shoulder = opt.shoulder or 1.05
	local rx, rz = -cos(c.yaw), sin(c.yaw)
	local tx, ty, tz = u.x + rx * shoulder, 1.42 * (u.scale or 1) + (u.y or 0) * 0.3, u.z + rz * shoulder
	local k = 1 - exp(-16 * dt)
	c.tx, c.ty, c.tz = (c.tx or tx) + (tx - (c.tx or tx)) * k, (c.ty or ty) + (ty - (c.ty or ty)) * k, (c.tz or tz) + (tz - (c.tz or tz)) * k
	local dist = c.dist * (opt.dist or 1)
	local cp = cos(c.pitch)
	local px, py, pz = c.tx - sin(c.yaw) * cp * dist, c.ty + sin(c.pitch) * dist, c.tz - cos(c.yaw) * cp * dist
	-- у стены камера не уходит за неё, а поднимается над бойцом
	local R, d = radius - 0.55, sqrt(px * px + pz * pz)
	local lift = 0
	if d > R then
		local lost = d - R
		px, pz = px / d * R, pz / d * R
		lift = min(2.6, lost * 0.55)
	end
	c.lift = (c.lift or 0) + (lift - (c.lift or 0)) * (1 - exp(-7 * dt))
	c.pos = vmath.vector3(px, max(0.4, py + c.lift), pz)
	c.look = vmath.vector3(c.tx, c.ty + (opt.up or 0.62), c.tz)
	apply(id, comp, dt)
end

--- Лагерь и заставки: плавно перелететь к точке. pos, look — vector3, speed — резкость.
function M.fly(id, comp, pos, look, dt, speed)
	local k = 1 - exp(-(speed or 3.2) * dt)
	c.pos = c.pos + (pos - c.pos) * k
	c.look = c.look + (look - c.look) * k
	apply(id, comp, dt)
end

function M.jump(pos, look) c.pos, c.look = vmath.vector3(pos), vmath.vector3(look) c.tx = nil end

function M.turn(dx, dy)
	c.yaw = wrap(c.yaw - dx)
	c.pitch = max(-0.12, min(0.85, c.pitch - dy))
end

--- Довернуть к направлению: rate — доля в секунду.
function M.ease(yaw, rate, dt)
	local d = wrap(yaw - c.yaw)
	c.yaw = wrap(c.yaw + d * (1 - exp(-rate * dt)))
end

--- Точка мира → доли экрана 0…1 и глубина (nil — позади).
function M.project(x, y, z)
	if not c.eye then return nil end
	local dx, dy, dz = x - c.eye.x, y - c.eye.y, z - c.eye.z
	local depth = dx * c.fx + dy * c.fy + dz * c.fz
	if depth < 0.2 then return nil end
	local h = math.tan((c.fov_now or M.FOV) / 2) * depth
	local u = (dx * c.rx + dz * c.rz) / (h * c.aspect)
	local v = (dx * c.ux + dy * c.uy + dz * c.uz) / h
	return 0.5 + u * 0.5, 0.5 + v * 0.5, depth
end

return M
