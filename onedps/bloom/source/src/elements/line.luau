--!native
--!optimize 2
--!strict

local types = require("../types")
local clip = require("../clip")
local color4 = require("../color4")
local damage = require("../damage")
local row = require("../row")

type Context = types.Context

type BrushRow = {
	y: number,
	min_x: number,
	count: number,
	alphas: { number },
	solid: boolean,
}

local line = {}

local floor = math.floor
local ceil = math.ceil
local abs = math.abs
local sqrt = math.sqrt
local min = math.min
local max = math.max
local clamp = math.clamp
local extract = bit32.extract
local band = bit32.band
local copy = buffer.copy
local fill = buffer.fill
local create = buffer.create
local len = buffer.len
local readu8 = buffer.readu8
local writeu8 = buffer.writeu8
local readu32 = buffer.readu32
local writeu32 = buffer.writeu32

local clip_test = function(p: number, q: number, t0: number, t1: number): (boolean, number, number)
	if p == 0 then
		return q >= 0, t0, t1
	end

	local ratio = q / p

	if p < 0 then
		if ratio > t1 then
			return false, t0, t1
		end

		if ratio > t0 then
			t0 = ratio
		end

		return true, t0, t1
	end

	if ratio < t0 then
		return false, t0, t1
	end

	if ratio < t1 then
		t1 = ratio
	end

	return true, t0, t1
end

local clip_segment = function(
	x0: number,
	y0: number,
	x1: number,
	y1: number,
	left: number,
	top: number,
	right: number,
	bottom: number
): (boolean, number, number, number, number)
	local dx, dy = x1 - x0, y1 - y0
	local t0, t1 = 0, 1
	local visible

	visible, t0, t1 = clip_test(-dx, x0 - left, t0, t1)

	if not visible then
		return false, 0, 0, 0, 0
	end

	visible, t0, t1 = clip_test(dx, right - x0, t0, t1)

	if not visible then
		return false, 0, 0, 0, 0
	end

	visible, t0, t1 = clip_test(-dy, y0 - top, t0, t1)

	if not visible then
		return false, 0, 0, 0, 0
	end

	visible, t0, t1 = clip_test(dy, bottom - y0, t0, t1)

	if not visible then
		return false, 0, 0, 0, 0
	end

	return true, x0 + t0 * dx, y0 + t0 * dy, x0 + t1 * dx, y0 + t1 * dy
end

local build_brush = function(radius: number): { BrushRow }
	local brush: { BrushRow } = {}
	local reach = radius + 0.5

	for offset_y = -radius, radius do
		local alphas: { number } = {}
		local count = 0
		local first_x = 0

		for offset_x = -radius, radius do
			local distance = sqrt(offset_x * offset_x + offset_y * offset_y)

			if distance <= reach then
				if count == 0 then
					first_x = offset_x
				end

				count += 1
				alphas[count] = floor(255 * clamp(radius + 1 - distance, 0, 1) + 0.5)
			end
		end

		if count > 0 then
			brush[#brush + 1] = {
				y = offset_y,
				min_x = first_x,
				count = count,
				alphas = alphas,
				solid = alphas[1] == 255,
			}
		end
	end

	return brush
end

line.Horizontal = function(context: Context, x0: number, y: number, x1: number, color: number): ()
	local left, top, right, bottom = clip.Viewport(context)
	y = floor(y)

	if left > right or top > bottom or y < top or y > bottom then
		return
	end

	local start_x = floor(x0)
	local end_x = floor(x1)

	if start_x > end_x then
		start_x, end_x = end_x, start_x
	end

	if start_x < left then
		start_x = left
	end

	if end_x > right then
		end_x = right
	end

	if start_x > end_x then
		return
	end

	local width = end_x - start_x + 1
	copy(
		context.pixel_buffer,
		((y - 1) * context.res_x + start_x - 1) * 4,
		row.Get(context, width, color),
		0,
		width * 4
	)
	damage.MarkRect(context, start_x, y, end_x, y)
end

line.Vertical = function(context: Context, x: number, y0: number, y1: number, color: number): ()
	local left, top, right, bottom = clip.Viewport(context)
	x = floor(x)

	if left > right or top > bottom or x < left or x > right then
		return
	end

	local start_y = floor(y0)
	local end_y = floor(y1)

	if start_y > end_y then
		start_y, end_y = end_y, start_y
	end

	if start_y < top then
		start_y = top
	end

	if end_y > bottom then
		end_y = bottom
	end

	if start_y > end_y then
		return
	end

	local pixels = context.pixel_buffer
	local offset = (start_y - 1) * context.res_x * 4 + (x - 1) * 4
	local stride = context.res_x * 4

	for _ = start_y, end_y do
		writeu32(pixels, offset, color)
		offset += stride
	end

	damage.MarkRect(context, x, start_y, x, end_y)
end

line.Draw = function(context: Context, x0: number, y0: number, x1: number, y1: number, color: number): ()
	local left, top, right, bottom = clip.Viewport(context)

	if left > right or top > bottom then
		return
	end

	local clipped_x0, clipped_y0, clipped_x1, clipped_y1 = x0, y0, x1, y1

	if
		not (
			x0 >= left
			and x0 <= right
			and y0 >= top
			and y0 <= bottom
			and x1 >= left
			and x1 <= right
			and y1 >= top
			and y1 <= bottom
		)
	then
		local visible
		visible, clipped_x0, clipped_y0, clipped_x1, clipped_y1 =
			clip_segment(x0, y0, x1, y1, left, top, right, bottom)

		if not visible then
			return
		end
	end

	local x, y = floor(clipped_x0 + 0.5), floor(clipped_y0 + 0.5)
	local end_x, end_y = floor(clipped_x1 + 0.5), floor(clipped_y1 + 0.5)

	if y == end_y then
		line.Horizontal(context, x, y, end_x, color)
		return
	end

	if x == end_x then
		line.Vertical(context, x, y, end_y, color)
		return
	end

	if x > end_x then
		x, end_x = end_x, x
		y, end_y = end_y, y
	end

	local step_y = if y < end_y then 1 else -1
	local dx, dy = abs(end_x - x), abs(end_y - y)
	local err = dx - dy
	local pixels = context.pixel_buffer
	local stride = context.res_x * 4
	local step_offset_y = step_y * stride
	local offset = (y - 1) * stride + (x - 1) * 4

	for _ = 1, max(dx, dy) do
		writeu32(pixels, offset, color)

		local doubled = err * 2

		if doubled > -dy then
			err -= dy
			offset += 4
		end

		if doubled < dx then
			err += dx
			offset += step_offset_y
		end
	end

	writeu32(pixels, offset, color)
	damage.MarkRect(context, min(x, end_x), min(y, end_y), max(x, end_x), max(y, end_y))
end

line.DrawAA = function(
	context: Context,
	x0: number,
	y0: number,
	x1: number,
	y1: number,
	thickness: number,
	color: number
): ()
	local radius = max(0, floor(thickness / 2))
	local color_alpha = extract(color, 24, 8)

	if color_alpha == 0 then
		return
	end

	if radius == 0 and color_alpha == 255 then
		line.Draw(context, x0, y0, x1, y1, color)
		return
	end

	local left, top, right, bottom = clip.Viewport(context)

	if left > right or top > bottom then
		return
	end

	local visible, clipped_x0, clipped_y0, clipped_x1, clipped_y1 =
		clip_segment(x0, y0, x1, y1, left, top, right, bottom)

	if not visible then
		return
	end

	local center_min_x = floor(min(clipped_x0, clipped_x1) + 0.5)
	local center_max_x = floor(max(clipped_x0, clipped_x1) + 0.5)
	local center_min_y = floor(min(clipped_y0, clipped_y1) + 0.5)
	local center_max_y = floor(max(clipped_y0, clipped_y1) + 0.5)

	local stamp_left = max(left, center_min_x - radius)
	local stamp_top = max(top, center_min_y - radius)
	local stamp_right = min(right, center_max_x + radius)
	local stamp_bottom = min(bottom, center_max_y + radius)

	if stamp_left > stamp_right or stamp_top > stamp_bottom then
		return
	end

	local stamp_width = stamp_right - stamp_left + 1
	local stamp_height = stamp_bottom - stamp_top + 1
	local area = stamp_width * stamp_height
	local coverage = context._coverage

	if coverage == nil or len(coverage) < area then
		local previous = if coverage == nil then 0 else len(coverage)
		local capacity = max(area, floor(previous * 1.5), 1024)
		coverage = create(capacity)
		context._coverage = coverage
	end

	local coverage_buffer = coverage :: buffer
	local brush: { BrushRow } = context._brush[radius]

	if brush == nil then
		brush = build_brush(radius)
		context._brush[radius] = brush
	end

	local row_min, row_max = context._aa_min, context._aa_max

	for row_key = 1, stamp_height do
		row_min[row_key] = stamp_width
		row_max[row_key] = -1
	end

	local length_x, length_y = clipped_x1 - clipped_x0, clipped_y1 - clipped_y0
	local spacing = if radius > 1 then radius else 1
	local steps = ceil(max(abs(length_x), abs(length_y)) / spacing)
	local brush_count = #brush
	local inv_steps = if steps == 0 then 0 else 1 / steps
	local step_dx = length_x * inv_steps
	local step_dy = length_y * inv_steps
	local cur_x = clipped_x0 + 0.5
	local cur_y = clipped_y0 + 0.5
	local fully_inside = (center_min_x - radius >= stamp_left)
		and (center_max_x + radius <= stamp_right)
		and (center_min_y - radius >= stamp_top)
		and (center_max_y + radius <= stamp_bottom)

	if fully_inside and radius == 1 then
		for _ = 0, steps do
			local cx = floor(cur_x) - stamp_left
			local cy = floor(cur_y) - stamp_top
			cur_x += step_dx
			cur_y += step_dy

			local lx = cx - 1
			local rx = cx + 1

			local r0 = cy
			if lx < row_min[r0] then
				row_min[r0] = lx
			end
			if rx > row_max[r0] then
				row_max[r0] = rx
			end
			local o0 = (cy - 1) * stamp_width + lx
			if 149 > readu8(coverage_buffer, o0) then
				writeu8(coverage_buffer, o0, 149)
			end
			writeu8(coverage_buffer, o0 + 1, 255)
			if 149 > readu8(coverage_buffer, o0 + 2) then
				writeu8(coverage_buffer, o0 + 2, 149)
			end

			local r1 = cy + 1
			if lx < row_min[r1] then
				row_min[r1] = lx
			end
			if rx > row_max[r1] then
				row_max[r1] = rx
			end
			local o1 = o0 + stamp_width
			writeu8(coverage_buffer, o1, 255)
			writeu8(coverage_buffer, o1 + 1, 255)
			writeu8(coverage_buffer, o1 + 2, 255)

			local r2 = cy + 2
			if lx < row_min[r2] then
				row_min[r2] = lx
			end
			if rx > row_max[r2] then
				row_max[r2] = rx
			end
			local o2 = o1 + stamp_width
			if 149 > readu8(coverage_buffer, o2) then
				writeu8(coverage_buffer, o2, 149)
			end
			writeu8(coverage_buffer, o2 + 1, 255)
			if 149 > readu8(coverage_buffer, o2 + 2) then
				writeu8(coverage_buffer, o2 + 2, 149)
			end
		end
	elseif fully_inside then
		for _ = 0, steps do
			local center_x = floor(cur_x)
			local center_y = floor(cur_y)
			cur_x += step_dx
			cur_y += step_dy

			for brush_index = 1, brush_count do
				local brush_row = brush[brush_index]
				local local_row = center_y + brush_row.y - stamp_top
				local row_key = local_row + 1
				local left_x = center_x + brush_row.min_x - stamp_left
				local count = brush_row.count
				local right_x = left_x + count - 1

				if left_x < row_min[row_key] then
					row_min[row_key] = left_x
				end

				if right_x > row_max[row_key] then
					row_max[row_key] = right_x
				end

				local coverage_offset = local_row * stamp_width + left_x

				if brush_row.solid then
					fill(coverage_buffer, coverage_offset, 255, count)
				else
					local alphas = brush_row.alphas

					for sample = 1, count do
						local alpha = alphas[sample]

						if alpha > readu8(coverage_buffer, coverage_offset) then
							writeu8(coverage_buffer, coverage_offset, alpha)
						end

						coverage_offset += 1
					end
				end
			end
		end
	else
		for _ = 0, steps do
			local center_x = floor(cur_x)
			local center_y = floor(cur_y)
			cur_x += step_dx
			cur_y += step_dy

			for brush_index = 1, brush_count do
				local brush_row = brush[brush_index]
				local py = center_y + brush_row.y

				if py >= stamp_top and py <= stamp_bottom then
					local first_px = center_x + brush_row.min_x
					local last_px = first_px + brush_row.count - 1

					if last_px >= stamp_left and first_px <= stamp_right then
						local row_left = max(first_px, stamp_left)
						local row_right = min(last_px, stamp_right)
						local local_row = py - stamp_top
						local row_key = local_row + 1
						local left_x, right_x = row_left - stamp_left, row_right - stamp_left

						if left_x < row_min[row_key] then
							row_min[row_key] = left_x
						end

						if right_x > row_max[row_key] then
							row_max[row_key] = right_x
						end

						local coverage_offset = local_row * stamp_width + left_x

						if brush_row.solid then
							fill(coverage_buffer, coverage_offset, 255, right_x - left_x + 1)
						else
							local alphas = brush_row.alphas
							local sample = row_left - first_px + 1

							for _ = left_x, right_x do
								local alpha = alphas[sample]

								if alpha > readu8(coverage_buffer, coverage_offset) then
									writeu8(coverage_buffer, coverage_offset, alpha)
								end

								sample += 1
								coverage_offset += 1
							end
						end
					end
				end
			end
		end
	end

	local pixels = context.pixel_buffer
	local stride = context.res_x * 4
	local base_rgb = band(color, 0x00FFFFFF)
	local sr = band(color, 0xFF)
	local sg = extract(color, 8, 8)
	local sb = extract(color, 16, 8)
	local opaque_color = base_rgb + 0xFF000000

	for local_row = 0, stamp_height - 1 do
		local row_key = local_row + 1
		local first_x, last_x = row_min[row_key], row_max[row_key]

		if first_x <= last_x then
			local pixel_offset = (stamp_top + local_row - 1) * stride + (stamp_left + first_x - 1) * 4
			local coverage_offset = local_row * stamp_width + first_x

			for _ = first_x, last_x do
				local cov = readu8(coverage_buffer, coverage_offset)

				if cov ~= 0 then
					local alpha = if color_alpha == 255 then cov else (cov * color_alpha + 127) // 255

					if alpha == 255 then
						writeu32(pixels, pixel_offset, opaque_color)
					elseif alpha ~= 0 then
						local dst = readu32(pixels, pixel_offset)
						if dst >= 0xFF000000 then
							local inv = 255 - alpha
							local r = (sr * alpha + band(dst, 0xFF) * inv + 127) // 255
							local g = (sg * alpha + extract(dst, 8, 8) * inv + 127) // 255
							local b = (sb * alpha + extract(dst, 16, 8) * inv + 127) // 255
							writeu32(pixels, pixel_offset, r + g * 256 + b * 65536 + 0xFF000000)
						else
							writeu32(
								pixels,
								pixel_offset,
								color4.BlendOver(base_rgb + alpha * 16777216, dst)
							)
						end
					end
				end

				pixel_offset += 4
				coverage_offset += 1
			end

			fill(coverage_buffer, local_row * stamp_width + first_x, 0, last_x - first_x + 1)
		end
	end

	damage.MarkRect(context, stamp_left, stamp_top, stamp_right, stamp_bottom)
end

return line
