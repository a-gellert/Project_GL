-- Third-person camera rig: smooth follow, arena clamp, trauma shake, punch
-- offsets and finisher FOV kicks. Pure state machine; the arena owns input.
local M = {}

local UP = vmath.vector3(0, 1, 0)
local MOVE_RESPONSE = 12

function M.new(camera_id, fov)
	return {
		camera_id = camera_id or "camera",
		yaw = 0, pitch = 0.32, dist = 6.2,
		fov = fov or 0.9, fov_target = fov or 0.9,
		shake = 0, kick = vmath.vector3(),
		target = nil,
	}
end

function M.shake(cam, amount)
	cam.shake = math.max(cam.shake, amount)
end

function M.punch(cam, x, y, z)
	cam.kick = cam.kick + vmath.vector3(x or 0, y or 0, z or 0)
end

function M.fov_punch(cam, amount)
	cam.fov_target = math.max(0.7, math.min(1.15, cam.fov + amount))
end

function M.update(cam, target, radius, dt)
	local yaw, pitch = cam.yaw, cam.pitch
	local focus = vmath.vector3(target.x, target.y or 1.45, target.z)
	focus.x = focus.x + math.cos(yaw) * 0.45
	focus.z = focus.z - math.sin(yaw) * 0.45

	local cp = math.cos(pitch)
	local back = vmath.vector3(math.sin(yaw) * cp, math.sin(pitch), math.cos(yaw) * cp)
	local dist = cam.dist
	local R = (radius or 18) - 0.5
	for _ = 1, 8 do
		local pos = focus + back * dist
		if pos.x * pos.x + pos.z * pos.z <= R * R then break end
		dist = dist * 0.85
	end

	cam.target = cam.target and vmath.lerp(math.min(1, dt * MOVE_RESPONSE), cam.target, focus) or focus
	local pos = cam.target + back * dist + cam.kick

	if cam.shake > 0 then
		local s = cam.shake
		pos = pos + vmath.vector3((math.random() - 0.5) * s, (math.random() - 0.5) * s, (math.random() - 0.5) * s)
		cam.shake = math.max(0, cam.shake - dt * 1.6)
	end
	cam.kick = cam.kick * math.max(0, 1 - dt * 8)
	cam.fov = cam.fov + (cam.fov_target - cam.fov) * math.min(1, dt * 10)
	cam.fov_target = cam.fov_target + (0.9 - cam.fov_target) * math.min(1, dt * 3)

	local rot = vmath.quat_rotation_y(yaw) * vmath.quat_rotation_x(-pitch)
	go.set_position(pos, cam.camera_id)
	go.set_rotation(rot, cam.camera_id)
	pcall(go.set, cam.camera_id .. "#camera", "fov", cam.fov)
	cam.pos = pos
	cam.rot = rot
	return pos, rot
end

function M.view_proj(cam, w, h)
	local rot = cam.rot or vmath.quat()
	local forward = vmath.rotate(rot, vmath.vector3(0, 0, -1))
	local view = vmath.matrix4_look_at(cam.pos, cam.pos + forward, UP)
	local proj = vmath.matrix4_perspective(cam.fov, w / h, 0.1, 200)
	return proj * view
end

return M
