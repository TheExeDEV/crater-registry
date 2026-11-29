--!strict
--!native
--!optimize 2

-- Algorithmic credit:
-- https://www.euclideanspace.com/maths/algebra/realNormedAlgebra/quaternions/index.htm
--
-- Implementation/build reference:
-- https://github.com/Sleitnick/RbxUtil/blob/main/modules/quaternion/init.luau

--[=[
    Quaternion object based on the implementation of "sleitnick/quaternion" version 0.2.3

    Specially modified to be the fastest. Independent of any other types outside of Luau itself

    The library does not actually create quaternions, it uses the luau buildin type to represent rotation
    It is incomplete and implies that vector has a representation in the form of 3 components inside,
    not 4. 
    
    If available .w as component of vector (LuauVM special flag vector4), this library will be useless and
    even less profitable than implementing a suitable version.

	Remember: `w = sqrt(max(0, 1 - x^2 - y^2 - z^2))`, so `w >= 0` and every rotation
	is stored in its shortest form. In addition, the quaternion uses the left-hand coordinate system ZYX(+X +Y +Z). Therefore,
	always do `-Z` in the case of, for example, Roblox. Learn more from the documentation of your API.
]=]
export type quaternion = vector

export type library = {
	--[[
		Builds a quaternion from raw components. When `w` is passed, the vector part is
		normalized and rescaled to `sqrt(1 - w * w)`; a zero vector part yields the
		identity. Without `w`, the vector part is used as-is unless it is longer than
		unit length.

		```luau
		local identity = Quat.create(0, 0, 0, 1)
		local half_turn = Quat.create(0, 1, 0, 0)
		```
	]]
	read create: (x: number?, y: number?, z: number?, w: number?) -> quaternion,

	--[[
		Builds a quaternion from Euler angles in radians, composed as `qy * qx * qz`:
		the `z` rotation is applied first, then `x`, then `y`.

		```luau
		local q = Quat.from_euler(0, math.rad(45), 0)
		```
	]]
	read from_euler: (x: number?, y: number?, z: number?) -> quaternion,

	--[[
		Builds a quaternion from a rotation axis and an angle in radians. Angles are
		expected within `[-pi, pi]`; beyond that the sign of `w` is lost and the
		rotation may be stored as its conjugate. A `nil` or zero axis falls back to
		`+Y`, and a `nil` angle is `0`, so `from_axis()` is the identity rotation.

		```luau
		local q = Quat.from_axis(vector.create(0, 1, 0), math.pi / 2)
		```
	]]
	read from_axis: (axis: vector?, angle: number?) -> quaternion,

	--[[
		Builds a quaternion from a look direction and an up direction. `forward` uses the
		`+Z` convention, so a Roblox `CFrame` passes `-cframe.LookVector`. The up direction
		is projected onto the plane perpendicular to `forward`, and a fallback axis is used
		when it is collinear, so the result is always a valid rotation instead of NaN.

		```luau
		local q = Quat.from_looked(-cframe.LookVector, cframe.UpVector)
		```
	]]
	read from_looked: (forward: vector?, upwards: vector?) -> quaternion,

	--[[
		Builds a quaternion from the 12 numbers returned by `CFrame:GetComponents()`.
		The position components are ignored, so the call can be passed the result as-is.

		```luau
		local q = Quat.from_components(cframe:GetComponents())
		```
	]]
	read from_components: (
		x: number,
		y: number,
		z: number,
		r00: number,
		r01: number,
		r02: number,
		r10: number,
		r11: number,
		r12: number,
		r20: number,
		r21: number,
		r22: number
	) -> quaternion,

	--[[
		Builds a quaternion from three orthonormal basis vectors used as the matrix
		columns: `right`, `up` and `back` (`-LookVector` in Roblox terms). A `nil`
		vector falls back to `+X`, `+Y` or `+Z`, so `from_matrix()` is the identity.
		The vectors are assumed to be orthonormal and are not normalized here.

		```luau
		-- CFrame uses a right-hand coordinate system, where -Z is in front and +Z is behind.
		local q = Quat.from_matrix(CF.RightVector, CF.UpVector, -CF.LookVector)
		```
	]]
	read from_matrix: (right: vector?, up: vector?, back: vector?) -> quaternion,

	--[[
		Returns the 9 rotation components in `CFrame.new` order, so a quaternion can be
		turned back into a `CFrame` without leaving the component representation.

		```luau
		local cf = CFrame.new(position.X, position.Y, position.Z, Quat.to_components(q))
		```
	]]
	read to_components: (this: quaternion) -> (
		number,
		number,
		number,
		number,
		number,
		number,
		number,
		number,
		number
	),

	--[[
		Returns the rotation matrix as three column vectors: `Right`, `Up` and `Back`
		(`Back` is `-LookVector` in Roblox terms).

		```luau
		local right, up, back = Quat.to_matrix(q)
		```
	]]
	read to_matrix: (this: quaternion) -> (vector, vector, vector),

	--[[
		Returns the 4D dot product of two rotations. Use it to measure how aligned two
		orientations are or to choose the shortest path between them.

		```luau
		local aligned = Quat.dot(current, target) > 0.99
		```
	]]
	read dot: (this: quaternion, at: quaternion) -> number,

	--[[
		Spherically interpolates between two rotations. Use it for smooth camera,
		character or turret turning.

		```luau
		local q = Quat.slerp(from, to, dt * speed)
		```
	]]
	read slerp: (this: quaternion, towards: quaternion, alpha: number) -> quaternion,

	--[[
		Returns the smallest angle in radians between two rotations. Use it for tolerance
		checks such as "is the aim close enough to the target".

		```luau
		local aimed = Quat.angle(current, target) < math.rad(5)
		```
	]]
	read angle: (this: quaternion, towards: quaternion) -> number,

	--[[
		Rotates towards another rotation by at most `maxRadiansDelta`. Use it for joints,
		turrets and limbs that have a limited turn speed.

		```luau
		local q = Quat.rotate_towards(current, target, turn_speed * dt)
		```
	]]
	read rotate_towards: (this: quaternion, towards: quaternion, maxRadiansDelta: number) -> quaternion,

	--[[
		Extracts Euler angles in radians, the inverse of `from_euler` (`qy * qx * qz`).
		Use it to display a rotation or to hand it to systems that only accept Euler
		angles. Rotations are stored canonically (`w >= 0`), so an equivalent angle
		triple may be returned when the scalar part is negative; near gimbal lock the
		`z` angle is returned as `0`.

		```luau
		local angles = Quat.euler(q)
		local x, y, z = angles.x, angles.y, angles.z
		```
	]]
	read euler: (this: quaternion, x: number?, y: number?, z: number?) -> vector,

	--[[
		Extracts the rotation axis and angle in radians. Use it to drive a hinge, animate
		a spin or log how a rotation is built.

		```luau
		local axis, angle = Quat.axis(q)
		```
	]]
	read axis: (this: quaternion) -> (vector, number),

	--[[
		Returns the inverse rotation. Use it to undo a rotation or to move world-space
		directions into the local space of an oriented object.

		```luau
		local local_direction = Quat.apply(q, world_direction, true)
		```
	]]
	read inverse: (this: quaternion) -> quaternion,

	--[[
		Renormalizes a quaternion. Use it after accumulating or interpolating rotations to
		remove the drift that builds up over many frames.

		```luau
		local q = Quat.normalize(Quat.slerp(a, b, alpha))
		```
	]]
	read normalize: (this: quaternion) -> quaternion,

	--[[
		Returns the length of the 4D quaternion, which is `1` for a valid rotation. Pass
		`sqr` to skip the square root when only comparisons matter.

		```luau
		local valid = math.abs(Quat.magnitude(q) - 1) < 1e-5
		```
	]]
	read magnitude: (this: quaternion, sqr: boolean?) -> number,

	--[[
		Rotates the vector `to` by this quaternion. Pass `inverse` to apply the
		opposite rotation, which maps world-space vectors back into the quaternion's
		local frame. Assumes this quaternion is a unit rotation.

		```luau
		local forward = Quat.apply(q, vector.create(0, 0, 1))
		local local_dir = Quat.apply(q, world_dir, true)
		```
	]]
	read apply: (this: quaternion, to: vector, inverse: boolean?) -> vector,

	--[[
		Composes two rotations, applying `with` first and then `this`. Equivalent
		to `Quat.apply(this, Quat.apply(with, v))`. Not commutative — the order
		encodes which rotation is local and which is world.

		```luau
		local world = Quat.multiply(parent_rot, local_rot)
		local q = Quat.multiply(q, Quat.from_axis(axis, speed * dt))
		```
	]]
	read multiply: (this: quaternion, with: quaternion) -> quaternion,

	--[[
		Reconstructs the scalar part `w` from the vector part of a unit quaternion.
		The result is always non-negative, matching the canonical form used by this
		library; prefer storing `w` explicitly when interpolating rotations, since
		the sign cannot be recovered from `(x, y, z)` alone.

		```luau
		local w = Quat.canonical_w(q)
		local w = Quat.canonical_w(q.x, q.y, q.z)
		```
	]]
	read canonical_w: ((x: number, y: number, z: number) -> number) & ((v: vector) -> number),

	--[[
		Returns the reconstructed `w` component, which the vector representation does not
		store. Use it when a full four-component quaternion has to be passed elsewhere.

		```luau
		local x, y, z, w = q.x, q.y, q.z, Quat.scalar(q)
		```
	]]
	read scalar: (this: quaternion) -> number,
}

const EPSILON: number = 1e-5
const X_AXIS: vector = vector.create(1, 0, 0)
const Y_AXIS: vector = vector.create(0, 1, 0)
const Z_AXIS: vector = vector.create(0, 0, 1)

const private = {}
const library: library = {
	create = function(x: number?, y: number?, z: number?, w: number?): quaternion
		const v = vector.create(x or 0, y or 0, z or 0)
		const mag_sq = vector.dot(v, v)

		if w then
			w = math.clamp(w, -1, 1)

			if mag_sq < EPSILON * EPSILON then
				return vector.zero
			end

			const scale = math.sqrt(math.max(0, 1 - w * w) / mag_sq)
			return v * (if w < 0 then -scale else scale)
		end

		if mag_sq > 1 then
			return v / math.sqrt(mag_sq)
		end

		return v
	end,

	canonical_w = function(v1: any, v2: any, v3: any): number
		const T = type(v1)

		if T == "vector" then
			return math.sqrt(math.max(0, 1 - v1.x^2 - v1.y^2 - v1.z^2))
		elseif T == "number" then
			return math.sqrt(math.max(0, 1 - v1^2 - v2^2 - v3^2))
		end

		error(`received unsupported type for Quat.canonical_w() '{T}'`)
	end,

	from_euler = function(x: number?, y: number?, z: number?): quaternion
		x = x or 0
		y = y or 0
		z = z or 0

		const cx = math.cos(x * 0.5)
		const cy = math.cos(y * 0.5)
		const cz = math.cos(z * 0.5)

		const sx = math.sin(x * 0.5)
		const sy = math.sin(y * 0.5)
		const sz = math.sin(z * 0.5)

		const w = cx * cy * cz + sx * sy * sz
		const qx = cx * sy * sz + cy * cz * sx
		const qy = cx * cz * sy - cy * sx * sz
		const qz = cx * cy * sz - cz * sx * sy

		return if w < 0 then vector.create(-qx, -qy, -qz) else vector.create(qx, qy, qz)
	end,

	from_matrix = function(right: vector?, up: vector?, back: vector?): quaternion
		right = right or X_AXIS
		up = up or Y_AXIS
		back = back or Z_AXIS

		return private.self.from_components(
			0, 0, 0,
			right.x, up.x, back.x,
			right.y, up.y, back.y,
			right.z, up.z, back.z
		)
	end,

	from_axis = function(axis: vector?, angle: number?): quaternion
		const direction = if axis and vector.magnitude(axis) > EPSILON then vector.normalize(axis) else Y_AXIS
		const half = (angle or 0) / 2
		const sin = math.sin(half)

		return vector.create(sin * direction.x, sin * direction.y, sin * direction.z)
	end,

	from_looked = function(forward: vector?, upwards: vector?): quaternion
		const direction = forward

		if direction == nil or vector.magnitude(direction) < EPSILON then
			return vector.zero
		end

		const normalized_forward = vector.normalize(direction)

		local up = upwards

		if up == nil or vector.magnitude(up) < EPSILON then
			up = Y_AXIS
		else
			up = vector.normalize(up)
		end

		local right = vector.cross(up, normalized_forward)
		const right_magnitude = vector.magnitude(right)

		if right_magnitude < EPSILON then
			up = if math.abs(normalized_forward.y) > (1 - EPSILON) then Z_AXIS else Y_AXIS
			right = vector.normalize(vector.cross(up, normalized_forward))
		else
			right = right / right_magnitude
		end

		const corrected_up = vector.cross(normalized_forward, right)

		return private.self.from_components(
			0,
			0,
			0,
			right.x,
			corrected_up.x,
			normalized_forward.x,
			right.y,
			corrected_up.y,
			normalized_forward.y,
			right.z,
			corrected_up.z,
			normalized_forward.z
		)
	end,

	from_components = function(
		x: number,
		y: number,
		z: number,
		r00: number,
		r01: number,
		r02: number,
		r10: number,
		r11: number,
		r12: number,
		r20: number,
		r21: number,
		r22: number
	): quaternion
		local qx = 0
		local qy = 0
		local qz = 0
		local qw = 0

		const trace = r00 + r11 + r22

		if trace > 0 then
			const s = math.sqrt(trace + 1) * 2

			qx = (r21 - r12) / s
			qy = (r02 - r20) / s
			qz = (r10 - r01) / s
			qw = 0.25 * s
		elseif r00 > r11 and r00 > r22 then
			const s = math.sqrt(1 + r00 - r11 - r22) * 2

			qx = 0.25 * s
			qy = (r01 + r10) / s
			qz = (r02 + r20) / s
			qw = (r21 - r12) / s
		elseif r11 > r22 then
			const s = math.sqrt(1 + r11 - r00 - r22) * 2

			qx = (r01 + r10) / s
			qy = 0.25 * s
			qz = (r12 + r21) / s
			qw = (r02 - r20) / s
		else
			const s = math.sqrt(1 + r22 - r00 - r11) * 2

			qx = (r02 + r20) / s
			qy = (r12 + r21) / s
			qz = 0.25 * s
			qw = (r10 - r01) / s
		end

		if qw < 0 then
			qx = -qx
			qy = -qy
			qz = -qz
		end

		return vector.create(qx, qy, qz)
	end,

	to_components = function(this: quaternion): (
		number,
		number,
		number,
		number,
		number,
		number,
		number,
		number,
		number
	)
		const x = this.x
		const y = this.y
		const z = this.z
		const w = math.sqrt(math.max(0, 1 - (x * x + y * y + z * z)))

		const xx = x * x
		const yy = y * y
		const zz = z * z

		const xy = x * y
		const xz = x * z
		const yz = y * z

		const wx = w * x
		const wy = w * y
		const wz = w * z

		const right_x = 1 - 2 * (yy + zz)
		const right_y = 2 * (xy + wz)
		const right_z = 2 * (xz - wy)

		const up_x = 2 * (xy - wz)
		const up_y = 1 - 2 * (xx + zz)
		const up_z = 2 * (yz + wx)

		const back_x = 2 * (xz + wy)
		const back_y = 2 * (yz - wx)
		const back_z = 1 - 2 * (xx + yy)

		return right_x, up_x, back_x, right_y, up_y, back_y, right_z, up_z, back_z
	end,

	to_matrix = function (this: quaternion) : (vector, vector, vector)
		const	r01, r02, r03,
				r11, r12, r13,
				r21, r22, r23 = private.self.to_components(this)

		return	vector.create(r01, r11, r21),
				vector.create(r02, r12, r22),
				vector.create(r03, r13, r23)
	end,

	scalar = function(this: quaternion): number
		return math.sqrt(math.max(0, 1 - ((this.x * this.x) + (this.y * this.y) + (this.z * this.z))))
	end,

	dot = function(this: quaternion, at: quaternion): number
		const this_w = math.sqrt(math.max(0, 1 - ((this.x * this.x) + (this.y * this.y) + (this.z * this.z))))
		const at_w = math.sqrt(math.max(0, 1 - ((at.x * at.x) + (at.y * at.y) + (at.z * at.z))))

		return this.x * at.x + this.y * at.y + this.z * at.z + this_w * at_w
	end,

	apply = function (this: quaternion, to: vector, inverse: boolean?): vector
		const v = inverse and -this or this
		const w = math.sqrt(math.max(0, 1 - (this.x^2 + this.y^2 + this.z^2)))
		const t = 2 * vector.cross(v, to)

		return to + w * t + vector.cross(v, t)
	end,

	slerp = function(this: quaternion, towards: quaternion, alpha: number): quaternion
		const this_w =
			math.sqrt(math.max(0, 1 - (
				this.x * this.x +
				this.y * this.y +
				this.z * this.z
			)))

		const towards_w =
			math.sqrt(math.max(0, 1 - (
				towards.x * towards.x +
				towards.y * towards.y +
				towards.z * towards.z
			)))

		local cosOmega =
			this.x * towards.x +
			this.y * towards.y +
			this.z * towards.z +
			this_w * towards_w

		local flip = false

		if cosOmega < 0 then
			flip = true
			cosOmega = -cosOmega
		end

		local s1 = 0
		local s2 = 0

		if cosOmega > (1 - EPSILON) then
			s1 = 1 - alpha
			s2 = if flip then -alpha else alpha
		else
			const omega = math.acos(cosOmega)
			const invSinOmega = 1 / math.sin(omega)

			s1 = math.sin((1 - alpha) * omega) * invSinOmega

			s2 =
				if flip
				then -math.sin(alpha * omega) * invSinOmega
				else math.sin(alpha * omega) * invSinOmega
		end

		local x = s1 * this.x + s2 * towards.x
		local y = s1 * this.y + s2 * towards.y
		local z = s1 * this.z + s2 * towards.z

		const w = s1 * this_w + s2 * towards_w

		if w < 0 then
			x = -x
			y = -y
			z = -z
		end

		return vector.create(x, y, z)
	end,

	angle = function(this: quaternion, towards: quaternion): number
		const this_w = math.sqrt(math.max(0, 1 - ((this.x * this.x) + (this.y * this.y) + (this.z * this.z))))
		const at_w =
			math.sqrt(math.max(0, 1 - ((towards.x * towards.x) + (towards.y * towards.y) + (towards.z * towards.z))))
		const raw_dot = this.x * towards.x + this.y * towards.y + this.z * towards.z + this_w * at_w

		const dot = math.min(math.abs(raw_dot), 1)
		return if dot > (1 - EPSILON) then 0 else math.acos(dot) * 2
	end,

	rotate_towards = function(this: quaternion, towards: quaternion, maxRadiansDelta: number): quaternion
		const angle = private.self.angle(this, towards)
		if angle == 0 then
			return this
		end

		return private.self.slerp(this, towards, math.min(maxRadiansDelta / angle, 1))
	end,

	multiply = function(this: quaternion, with: quaternion): quaternion
		const x1, y1, z1 = this.x, this.y, this.z
		const x2, y2, z2 = with.x, with.y, with.z

		const w1 = math.sqrt(math.max(0, 1 - (x1 * x1 + y1 * y1 + z1 * z1)))
		const w2 = math.sqrt(math.max(0, 1 - (x2 * x2 + y2 * y2 + z2 * z2)))

		const x = w1 * x2 + x1 * w2 + y1 * z2 - z1 * y2
		const y = w1 * y2 - x1 * z2 + y1 * w2 + z1 * x2
		const z = w1 * z2 + x1 * y2 - y1 * x2 + z1 * w2
		const w = w1 * w2 - x1 * x2 - y1 * y2 - z1 * z2

		if w < 0 then
			return vector.create(-x, -y, -z)
		end

		return vector.create(x, y, z)
	end,

	euler = function(this: quaternion, x: number?, y: number?, z: number?): vector
		const this_x = this.x
		const this_y = this.y
		const this_z = this.z
		const this_w = math.sqrt(math.max(0, 1 - (this_x * this_x + this_y * this_y + this_z * this_z)))

		const sin_x = 2 * (this_w * this_x - this_y * this_z)
		const angle_x = math.asin(math.clamp(sin_x, -1, 1))

		if math.abs(sin_x) > (1 - 1e-8) then
			const r00 = 1 - 2 * (this_y * this_y + this_z * this_z)
			const r01 = 2 * (this_x * this_y - this_w * this_z)

			return vector.create(angle_x, if sin_x > 0 then math.atan2(r01, r00) else math.atan2(-r01, r00), 0)
		end

		return vector.create(
			angle_x,
			math.atan2(2 * (this_x * this_z + this_w * this_y), 1 - 2 * (this_x * this_x + this_y * this_y)),
			math.atan2(2 * (this_x * this_y + this_w * this_z), 1 - 2 * (this_x * this_x + this_z * this_z))
		)
	end,

	axis = function(this: quaternion): (vector, number)
		const this_w = math.sqrt(math.max(0, 1 - ((this.x * this.x) + (this.y * this.y) + (this.z * this.z))))
		const scale = math.sqrt(this.x * this.x + this.y * this.y + this.z * this.z)

		if math.abs(scale) < EPSILON or this_w > 1 or this_w < -1 then
			return Y_AXIS, 0
		end

		const inverted_scale = 1 / scale
		const axis = vector.create(this.x * inverted_scale, this.y * inverted_scale, this.z * inverted_scale)
		const angle = 2 * math.acos(this_w)

		return axis, angle
	end,

	inverse = function(this: quaternion): quaternion
		const this_w = math.sqrt(math.max(0, 1 - ((this.x * this.x) + (this.y * this.y) + (this.z * this.z))))
		const dot = this.x * this.x + this.y * this.y + this.z * this.z + this_w * this_w
		const inverted_normal = 1 / dot

		return -this * inverted_normal
	end,

	normalize = function(this: quaternion): quaternion
		const this_w = math.sqrt(math.max(0, 1 - ((this.x * this.x) + (this.y * this.y) + (this.z * this.z))))
		const dot = this.x * this.x + this.y * this.y + this.z * this.z + this_w * this_w

		if dot < EPSILON then
			return vector.zero
		else
			return vector.clamp(this / math.sqrt(dot), -vector.one, vector.one)
		end
	end,

	magnitude = function(this: quaternion, sqr: boolean?): number
		const this_w = math.sqrt(math.max(0, 1 - ((this.x * this.x) + (this.y * this.y) + (this.z * this.z))))
		const dot = this.x * this.x + this.y * this.y + this.z * this.z + this_w * this_w

		return sqr and dot or math.sqrt(dot)
	end,
}

do
	private.self = library

	table.freeze(private)
	table.freeze(library)
end

return library
