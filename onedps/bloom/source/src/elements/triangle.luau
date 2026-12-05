--!native
--!optimize 2
--!strict

local types = require("../types")
local clip = require("../clip")
local color4 = require("../color4")
local damage = require("../damage")
local row = require("../row")

type Context = types.Context

local triangle = {}

local floor = math.floor
local min = math.min
local max = math.max
local clamp = math.clamp
local huge = math.huge
local extract = bit32.extract
local band = bit32.band
local rshift = bit32.rshift
local copy = buffer.copy
local writeu32 = buffer.writeu32
local readu32 = buffer.readu32
local blend_over = color4.BlendOver

triangle.Draw = function(
	context: Context,
	x0: number,
	y0: number,
	x1: number,
	y1: number,
	x2: number,
	y2: number,
	color: number
): ()
	local ax, ay = floor(x0), floor(y0)
	local bx, by = floor(x1), floor(y1)
	local cx, cy = floor(x2), floor(y2)

	if ay > by or (ay == by and ax > bx) then
		ax, ay, bx, by = bx, by, ax, ay
	end

	if by > cy or (by == cy and bx > cx) then
		bx, by, cx, cy = cx, cy, bx, by
	end

	if ay > by or (ay == by and ax > bx) then
		ax, ay, bx, by = bx, by, ax, ay
	end

	local clip_x0, clip_y0, clip_x1, clip_y1 = clip.Viewport(context)

	if clip_x1 < clip_x0 or clip_y1 < clip_y0 then
		return
	end

	if ay == cy then
		if ay < clip_y0 or ay > clip_y1 then
			return
		end

		local left = max(clip_x0, ax)
		local right = min(clip_x1, cx)

		if left <= right then
			local width = right - left + 1
			local row_buffer = row.Get(context, width, color)
			copy(context.pixel_buffer, (ay - 1) * context.res_x * 4 + (left - 1) * 4, row_buffer, 0, width * 4)
			damage.MarkRect(context, left, ay, right, ay)
		end

		return
	end

	local first_row = max(ay, clip_y0)
	local last_row = min(cy, clip_y1)

	if first_row > last_row then
		return
	end

	local inv_ac = (cx - ax) / (cy - ay)
	local inv_ab = if by > ay then (bx - ax) / (by - ay) else 0
	local inv_bc = if cy > by then (cx - bx) / (cy - by) else 0

	local pixels = context.pixel_buffer
	local stride = context.res_x * 4
	local mark_left, mark_top = huge, huge
	local mark_right, mark_bottom = -huge, -huge

	for y = first_row, last_row do
		local x_ac = ax + (y - ay) * inv_ac
		local other = if by > ay and y <= by then ax + (y - ay) * inv_ab else bx + (y - by) * inv_bc
		local left = floor(min(x_ac, other) + 0.5)
		local right = floor(max(x_ac, other) + 0.5)

		if left < clip_x0 then
			left = clip_x0
		end
		if right > clip_x1 then
			right = clip_x1
		end

		if left <= right then
			local width = right - left + 1
			local row_buffer = row.Get(context, width, color)
			copy(pixels, (y - 1) * stride + (left - 1) * 4, row_buffer, 0, width * 4)

			if left < mark_left then
				mark_left = left
			end
			if right > mark_right then
				mark_right = right
			end
			if y < mark_top then
				mark_top = y
			end
			if y > mark_bottom then
				mark_bottom = y
			end
		end
	end

	if mark_left <= mark_right then
		damage.MarkRect(context, mark_left, mark_top, mark_right, mark_bottom)
	end
end

triangle.Polygon = function(context: Context, points: { any }, color: number): ()
	local count = #points

	if count < 3 then
		return
	end

	local flat: { number } = {}

	if type(points[1]) == "table" then
		for index = 1, count do
			local point = points[index]
			local x = point.x or point.X
			local y = point.y or point.Y

			if x == nil then
				x = point[1]
				y = point[2]
			end

			if type(x) ~= "number" or type(y) ~= "number" then
				return
			end

			flat[#flat + 1] = x
			flat[#flat + 1] = y
		end
	else
		for index = 1, count do
			local value = points[index]

			if type(value) ~= "number" then
				return
			end

			flat[index] = value
		end
	end

	local vertices = #flat // 2

	if vertices < 3 then
		return
	end

	local x0 = flat[1]
	local y0 = flat[2]

	for index = 2, vertices - 1 do
		triangle.Draw(
			context,
			x0,
			y0,
			flat[index * 2 - 1],
			flat[index * 2],
			flat[index * 2 + 1],
			flat[index * 2 + 2],
			color
		)
	end
end

triangle.DrawGradient = function(
	context: Context,
	x1: number,
	y1: number,
	c1: number,
	x2: number,
	y2: number,
	c2: number,
	x3: number,
	y3: number,
	c3: number
): ()
	local ax, ay = floor(x1 + 0.5), floor(y1 + 0.5)
	local bx, by = floor(x2 + 0.5), floor(y2 + 0.5)
	local cx, cy = floor(x3 + 0.5), floor(y3 + 0.5)
	local color_a, color_b, color_c = c1, c2, c3
	local area2 = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)

	if area2 == 0 then
		return
	end

	if area2 < 0 then
		bx, by, color_b, cx, cy, color_c = cx, cy, color_c, bx, by, color_b
		area2 = -area2
	end

	local min_x = min(ax, bx, cx)
	local max_x = max(ax, bx, cx)
	local min_y = min(ay, by, cy)
	local max_y = max(ay, by, cy)
	local view_x0, view_y0, view_x1, view_y1 = clip.Viewport(context)

	if view_x1 < view_x0 or view_y1 < view_y0 then
		return
	end

	if min_x < view_x0 then
		min_x = view_x0
	end
	if max_x > view_x1 then
		max_x = view_x1
	end
	if min_y < view_y0 then
		min_y = view_y0
	end
	if max_y > view_y1 then
		max_y = view_y1
	end

	if min_x > max_x or min_y > max_y then
		return
	end

	local r1, g1, b1, a1 =
		extract(color_a, 0, 8), extract(color_a, 8, 8), extract(color_a, 16, 8), extract(color_a, 24, 8)
	local r2, g2, b2, a2 =
		extract(color_b, 0, 8), extract(color_b, 8, 8), extract(color_b, 16, 8), extract(color_b, 24, 8)
	local r3, g3, b3, a3 =
		extract(color_c, 0, 8), extract(color_c, 8, 8), extract(color_c, 16, 8), extract(color_c, 24, 8)
	local inv_area = 1 / area2
	local pixels = context.pixel_buffer
	local stride = context.res_x * 4
	local dw1_dx = by - cy
	local dw1_dy = cx - bx
	local dw2_dx = cy - ay
	local dw2_dy = ax - cx
	local dw3_dx = ay - by
	local dw3_dy = bx - ax

	local dr_dx = (dw1_dx * r1 + dw2_dx * r2 + dw3_dx * r3) * inv_area
	local dg_dx = (dw1_dx * g1 + dw2_dx * g2 + dw3_dx * g3) * inv_area
	local db_dx = (dw1_dx * b1 + dw2_dx * b2 + dw3_dx * b3) * inv_area
	local da_dx = (dw1_dx * a1 + dw2_dx * a2 + dw3_dx * a3) * inv_area
	local all_opaque = a1 == 255 and a2 == 255 and a3 == 255

	local w1_row = (cx - bx) * (min_y - by) - (cy - by) * (min_x - bx)
	local w2_row = (ax - cx) * (min_y - cy) - (ay - cy) * (min_x - cx)
	local w3_row = area2 - w1_row - w2_row
	local max_dx = max_x - min_x

	local drawn_min_x, drawn_min_y = huge, huge
	local drawn_max_x, drawn_max_y = -huge, -huge

	for y = min_y, max_y do
		local dx_min = 0
		local dx_max = max_dx

		if dw1_dx > 0 then
			if w1_row < 0 then
				local need = (-w1_row + dw1_dx - 1) // dw1_dx
				if need > dx_min then
					dx_min = need
				end
			end
		elseif dw1_dx < 0 then
			if w1_row < 0 then
				dx_min = dx_max + 1
			else
				local lim = w1_row // -dw1_dx
				if lim < dx_max then
					dx_max = lim
				end
			end
		elseif w1_row < 0 then
			dx_min = dx_max + 1
		end

		if dx_min <= dx_max then
			if dw2_dx > 0 then
				if w2_row < 0 then
					local need = (-w2_row + dw2_dx - 1) // dw2_dx
					if need > dx_min then
						dx_min = need
					end
				end
			elseif dw2_dx < 0 then
				if w2_row < 0 then
					dx_min = dx_max + 1
				else
					local lim = w2_row // -dw2_dx
					if lim < dx_max then
						dx_max = lim
					end
				end
			elseif w2_row < 0 then
				dx_min = dx_max + 1
			end
		end

		if dx_min <= dx_max then
			if dw3_dx > 0 then
				if w3_row < 0 then
					local need = (-w3_row + dw3_dx - 1) // dw3_dx
					if need > dx_min then
						dx_min = need
					end
				end
			elseif dw3_dx < 0 then
				if w3_row < 0 then
					dx_min = dx_max + 1
				else
					local lim = w3_row // -dw3_dx
					if lim < dx_max then
						dx_max = lim
					end
				end
			elseif w3_row < 0 then
				dx_min = dx_max + 1
			end
		end

		if dx_min <= dx_max then
			local x_start = min_x + dx_min
			local x_end = min_x + dx_max

			if x_start < drawn_min_x then
				drawn_min_x = x_start
			end
			if x_end > drawn_max_x then
				drawn_max_x = x_end
			end
			if y < drawn_min_y then
				drawn_min_y = y
			end
			if y > drawn_max_y then
				drawn_max_y = y
			end

			local w1 = w1_row + dw1_dx * dx_min
			local w2 = w2_row + dw2_dx * dx_min
			local w3 = w3_row + dw3_dx * dx_min

			local r = (w1 * r1 + w2 * r2 + w3 * r3) * inv_area + 0.5
			local g = (w1 * g1 + w2 * g2 + w3 * g3) * inv_area + 0.5
			local b = (w1 * b1 + w2 * b2 + w3 * b3) * inv_area + 0.5

			local row_base = (y - 1) * stride
			local start_offset = row_base + (x_start - 1) * 4
			local end_offset = row_base + (x_end - 1) * 4

			if all_opaque then
				for offset = start_offset, end_offset, 4 do
					local ri = clamp(floor(r), 0, 255)
					local gi = clamp(floor(g), 0, 255)
					local bi = clamp(floor(b), 0, 255)
					writeu32(pixels, offset, ri + gi * 256 + bi * 65536 + 0xFF000000)
					r += dr_dx
					g += dg_dx
					b += db_dx
				end
			else
				local a = (w1 * a1 + w2 * a2 + w3 * a3) * inv_area + 0.5
				for offset = start_offset, end_offset, 4 do
					local ai = clamp(floor(a), 0, 255)
					if ai > 0 then
						local ri = clamp(floor(r), 0, 255)
						local gi = clamp(floor(g), 0, 255)
						local bi = clamp(floor(b), 0, 255)
						if ai == 255 then
							writeu32(pixels, offset, ri + gi * 256 + bi * 65536 + 0xFF000000)
						else
							local dst = readu32(pixels, offset)
							if dst >= 0xFF000000 then
								local inv = 255 - ai
								local dr = band(dst, 0xFF)
								local dg = band(rshift(dst, 8), 0xFF)
								local db = band(rshift(dst, 16), 0xFF)
								local or_c = (ri * ai + dr * inv + 127) // 255
								local og_c = (gi * ai + dg * inv + 127) // 255
								local ob_c = (bi * ai + db * inv + 127) // 255
								writeu32(pixels, offset, or_c + og_c * 256 + ob_c * 65536 + 0xFF000000)
							else
								writeu32(pixels, offset, blend_over(ri + gi * 256 + bi * 65536 + ai * 16777216, dst))
							end
						end
					end
					r += dr_dx
					g += dg_dx
					b += db_dx
					a += da_dx
				end
			end
		end

		w1_row += dw1_dy
		w2_row += dw2_dy
		w3_row += dw3_dy
	end

	if drawn_max_x >= drawn_min_x then
		context._clear_color_applied = huge
		damage.MarkRect(context, drawn_min_x, drawn_min_y, drawn_max_x, drawn_max_y)
	end
end

return triangle
