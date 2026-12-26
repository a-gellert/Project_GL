-- Частицы: объекты берутся по кругу, картинка всегда лицом к камере.
local cam = require("modules.view.camera")
local M = {}
local pool, at, N = {}, 0, 16

function M.init(factory_url)
	for i = 1, N do pool[i] = factory.create(factory_url) end
end

--- dx, dy, dz — куда летят осколки (в мире); без направления — вверх.
function M.play(name, x, y, z, dx, dy, dz, scale)
	if #pool == 0 or not cam.c.rot then return end
	at = at % N + 1
	local id = pool[at]
	local rot = cam.c.rot
	if dx then
		local c = cam.c
		local r = dx * c.rx + dz * c.rz
		local u = dx * c.ux + (dy or 0) * c.uy + dz * c.uz
		if r * r + u * u > 0.0001 then rot = rot * vmath.quat_rotation_z(math.atan2(-r, u)) end
	end
	go.set_position(vmath.vector3(x, y, z), id)
	go.set_rotation(rot, id)
	go.set_scale(scale or 1, id)
	particlefx.play(msg.url(nil, id, name))
end

--- Постоянный огонь поворачивается за камерой.
function M.face(id) if cam.c.rot then go.set_rotation(cam.c.rot, id) end end

return M
