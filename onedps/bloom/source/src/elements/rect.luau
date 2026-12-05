--!native
--!optimize 2
--!strict

local types = require("../types")
local clip = require("../clip")
local damage = require("../damage")
local row = require("../row")

type Context = types.Context

local rect = {}

local floor = math.floor
local min = math.min
local max = math.max
local copy = buffer.copy

rect.Draw = function(context: Context, x0: number, y0: number, x1: number, y1: number, color: number): ()
	local clip_x0, clip_y0, clip_x1, clip_y1 = clip.Viewport(context)

	if clip_x1 < clip_x0 or clip_y1 < clip_y0 then
		return
	end

	local left = max(clip_x0, floor(min(x0, x1)))
	local top = max(clip_y0, floor(min(y0, y1)))
	local right = min(clip_x1, floor(max(x0, x1)))
	local bottom = min(clip_y1, floor(max(y0, y1)))

	if left > right or top > bottom then
		return
	end

	local width = right - left + 1
	local row_bytes = width * 4
	local stride = context.res_x * 4
	local offset = (top - 1) * stride + (left - 1) * 4
	local pixels = context.pixel_buffer
	local row_buffer = row.Get(context, width, color)

	for _ = top, bottom do
		copy(pixels, offset, row_buffer, 0, row_bytes)
		offset += stride
	end

	damage.MarkRect(context, left, top, right, bottom)
end

return rect
