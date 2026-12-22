--!native
--!optimize 2
--!strict

export type Color4 = {
	R: number,
	G: number,
	B: number,
	A: number,
	To32Bit: (self: Color4) -> number,
	Lerp: (self: Color4, other: Color4, t: number) -> Color4,
}

local floor = math.floor
local min = math.min
local max = math.max
local clamp = math.clamp
local extract = bit32.extract
local replace = bit32.replace
local band = bit32.band
local rshift = bit32.rshift
local lshift = bit32.lshift

local to_byte = function(value: number): number
	local result = (value + 0.5) // 1

	if result < 0 then
		return 0
	elseif result > 255 then
		return 255
	end

	return result
end

local pack = function(r: number, g: number, b: number, a: number): number
	return to_byte(r) + to_byte(g) * 256 + to_byte(b) * 65536 + to_byte(a) * 16777216
end

local unpack_color = function(color: number): (number, number, number, number)
	return extract(color, 0, 8), extract(color, 8, 8), extract(color, 16, 8), extract(color, 24, 8)
end

local color4_class = {}

local new = function(r: number, g: number, b: number, a: number?): Color4
	local self = setmetatable({
		R = to_byte(r),
		G = to_byte(g),
		B = to_byte(b),
		A = to_byte(a or 255),
	}, color4_class)

	return self :: any
end

local to32_bit = function(self: Color4): number
	return pack(self.R, self.G, self.B, self.A)
end

local lerp = function(self: Color4, other: Color4, t: number): Color4
	t = clamp(t, 0, 1)

	return new(
		self.R + (other.R - self.R) * t,
		self.G + (other.G - self.G) * t,
		self.B + (other.B - self.B) * t,
		self.A + (other.A - self.A) * t
	)
end

color4_class.__index = {
	To32Bit = to32_bit,
	Lerp = lerp,
}

local new32_bit = function(color: number): Color4
	return new(unpack_color(color))
end

local set_r = function(color: number, value: number): number
	return replace(color, value, 0, 8)
end

local set_g = function(color: number, value: number): number
	return replace(color, value, 8, 8)
end

local set_b = function(color: number, value: number): number
	return replace(color, value, 16, 8)
end

local set_a = function(color: number, value: number): number
	return replace(color, value, 24, 8)
end

local blend_over = function(source: number, destination: number): number
	local source_alpha = rshift(source, 24)

	if source_alpha == 255 or destination < 0x01000000 then
		return source
	elseif source_alpha == 0 then
		return destination
	end

	local inv = 255 - source_alpha
	local sr = band(source, 0xFF)
	local sg = band(rshift(source, 8), 0xFF)
	local sb = band(rshift(source, 16), 0xFF)
	local dr = band(destination, 0xFF)
	local dg = band(rshift(destination, 8), 0xFF)
	local db = band(rshift(destination, 16), 0xFF)

	if destination >= 0xFF000000 then
		local r = (sr * source_alpha + dr * inv + 127) // 255
		local g = (sg * source_alpha + dg * inv + 127) // 255
		local b = (sb * source_alpha + db * inv + 127) // 255
		return r + g * 256 + b * 65536 + 0xFF000000
	end

	local destination_alpha = rshift(destination, 24)
	local destination_weight = destination_alpha * inv / 255
	local out_alpha = source_alpha + destination_weight
	local scale = 1 / out_alpha

	local r = floor((sr * source_alpha + dr * destination_weight) * scale + 0.5)
	local g = floor((sg * source_alpha + dg * destination_weight) * scale + 0.5)
	local b = floor((sb * source_alpha + db * destination_weight) * scale + 0.5)

	return r + g * 256 + b * 65536 + floor(out_alpha + 0.5) * 16777216
end

local blend_add = function(destination: number, source: number): number
	if source < 0x01000000 then
		return destination
	end

	local source_alpha = rshift(source, 24)
	local source_r = band(source, 0xFF)
	local source_g = band(rshift(source, 8), 0xFF)
	local source_b = band(rshift(source, 16), 0xFF)
	local destination_r = band(destination, 0xFF)
	local destination_g = band(rshift(destination, 8), 0xFF)
	local destination_b = band(rshift(destination, 16), 0xFF)
	local destination_alpha = rshift(destination, 24)

	local r: number
	local g: number
	local b: number
	local a: number

	if source_alpha == 255 then
		r = min(255, destination_r + source_r)
		g = min(255, destination_g + source_g)
		b = min(255, destination_b + source_b)
		a = min(255, destination_alpha + 255)
	else
		r = min(255, destination_r + (source_r * source_alpha + 127) // 255)
		g = min(255, destination_g + (source_g * source_alpha + 127) // 255)
		b = min(255, destination_b + (source_b * source_alpha + 127) // 255)
		a = min(255, destination_alpha + source_alpha)
	end

	return r + g * 256 + b * 65536 + a * 16777216
end

local from_color3 = function(color3: any, alpha: number?): Color4
	return new(color3.R * 255, color3.G * 255, color3.B * 255, alpha)
end

return {
	Zero = 0,
	Pack = pack,
	New = new,
	New32Bit = new32_bit,
	Unpack = unpack_color,
	SetR = set_r,
	SetG = set_g,
	SetB = set_b,
	SetA = set_a,
	BlendOver = blend_over,
	BlendAdd = blend_add,
	FromColor3 = from_color3,
	Lerp = lerp,
}
