--!native
--!optimize 2
--!strict

local types = require("@self/types")

export type Bloom = types.Bloom
export type Options = types.Options
export type Stats = types.Stats
export type TextureDrawOptions = types.TextureDrawOptions
export type FontOptions = types.FontOptions
export type SchedulerOptions = types.SchedulerOptions
export type SubmitOptions = types.SubmitOptions
export type UniformMap = types.UniformMap
export type SupportReport = types.SupportReport
export type Task = types.Task
export type Viewport = types.Viewport
export type CommandBuffer = types.CommandBuffer

local color4_module = require("@self/color4")
local core = require("@self/core")
local clip = require("@self/clip")
local damage = require("@self/damage")
local upload = require("@self/upload")
local pixel = require("@self/elements/pixel")
local line = require("@self/elements/line")
local rect = require("@self/elements/rect")
local triangle = require("@self/elements/triangle")
local circle = require("@self/elements/circle")
local texture_module = require("@self/texture")
local font_module = require("@self/font")
local shader_module = require("@self/shader")
local each = require("@self/each")
local async_module = require("@self/async")
local support_module = require("@self/support")

local floor = math.floor
local max = math.max
local min = math.min
local clamp = math.clamp
local band = bit32.band
local lshift = bit32.lshift
local bor = bit32.bor
local extract = bit32.extract
local buf_create = buffer.create
local buf_copy = buffer.copy
local readu8 = buffer.readu8
local writeu8 = buffer.writeu8
local readi16 = buffer.readi16
local writei16 = buffer.writei16
local readi32 = buffer.readi32
local writei32 = buffer.writei32
local readu32 = buffer.readu32
local writeu32 = buffer.writeu32
local readf32 = buffer.readf32
local writef32 = buffer.writef32

local CMD_STRIDE = 32
local OP_PIXEL = 1
local OP_RECT = 2
local OP_LINE = 3
local OP_CIRCLE = 4
local OP_SPRITE = 5
local OP_TRIANGLE_GRAD = 6

local clamp_i16 = function(v: number): number
	local n = floor(v + 0.5)
	if n < -32768 then
		return -32768
	elseif n > 32767 then
		return 32767
	end
	return n
end

local ensure_cmd_capacity = function(self: any): number
	local count = self._count
	local cap = self._capacity
	if count >= cap then
		local new_cap = max(4, cap * 2)
		local new_buf = buf_create(new_cap * CMD_STRIDE)
		buf_copy(new_buf, 0, self._buf, 0, count * CMD_STRIDE)
		self._buf = new_buf
		self._capacity = new_cap
	end
	local offset = count * CMD_STRIDE
	self._count = count + 1
	return offset
end

local command_buffer_methods = {}
command_buffer_methods.__index = command_buffer_methods

command_buffer_methods.WritePixel = function(self: any, x: number, y: number, color: number, additive: boolean?): ()
	local offset = ensure_cmd_capacity(self)
	local buf = self._buf
	writeu8(buf, offset, OP_PIXEL)
	writeu8(buf, offset + 1, if additive then 1 else 0)
	writei32(buf, offset + 4, floor(x + 0.5))
	writei32(buf, offset + 8, floor(y + 0.5))
	writeu32(buf, offset + 12, color)
end

command_buffer_methods.WriteRect = function(self: any, x: number, y: number, w: number, h: number, color: number): ()
	local offset = ensure_cmd_capacity(self)
	local buf = self._buf
	writeu8(buf, offset, OP_RECT)
	writei32(buf, offset + 4, floor(x + 0.5))
	writei32(buf, offset + 8, floor(y + 0.5))
	writei32(buf, offset + 12, floor(w + 0.5))
	writei32(buf, offset + 16, floor(h + 0.5))
	writeu32(buf, offset + 20, color)
end

command_buffer_methods.WriteLine = function(
	self: any,
	x0: number,
	y0: number,
	x1: number,
	y1: number,
	color: number,
	aa: boolean?,
	thickness: number?
): ()
	local offset = ensure_cmd_capacity(self)
	local buf = self._buf
	writeu8(buf, offset, OP_LINE)
	writeu8(buf, offset + 1, if aa then 1 else 0)
	writei32(buf, offset + 4, floor(x0 + 0.5))
	writei32(buf, offset + 8, floor(y0 + 0.5))
	writei32(buf, offset + 12, floor(x1 + 0.5))
	writei32(buf, offset + 16, floor(y1 + 0.5))
	writeu32(buf, offset + 20, color)
	writef32(buf, offset + 24, thickness or 1)
end

command_buffer_methods.WriteCircle = function(
	self: any,
	cx: number,
	cy: number,
	radius: number,
	color: number,
	aa: boolean?
): ()
	local offset = ensure_cmd_capacity(self)
	local buf = self._buf
	writeu8(buf, offset, OP_CIRCLE)
	writeu8(buf, offset + 1, if aa then 1 else 0)
	writei32(buf, offset + 4, floor(cx + 0.5))
	writei32(buf, offset + 8, floor(cy + 0.5))
	writei32(buf, offset + 12, max(0, floor(radius + 0.5)))
	writeu32(buf, offset + 16, color)
end

command_buffer_methods.WriteSprite = function(
	self: any,
	tex_handle: number,
	x: number,
	y: number,
	tint: number?,
	scale: number?,
	additive: boolean?
): ()
	local offset = ensure_cmd_capacity(self)
	local buf = self._buf
	writeu8(buf, offset, OP_SPRITE)
	writeu8(buf, offset + 1, if additive then 1 else 0)
	writeu32(buf, offset + 4, max(0, floor(tex_handle)))
	writei32(buf, offset + 8, floor(x + 0.5))
	writei32(buf, offset + 12, floor(y + 0.5))
	writeu32(buf, offset + 16, tint or 0xFFFFFFFF)
	writef32(buf, offset + 20, scale or 1)
end

command_buffer_methods.WriteTriangleGradient = function(
	self: any,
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
	local offset = ensure_cmd_capacity(self)
	local buf = self._buf
	writeu8(buf, offset, OP_TRIANGLE_GRAD)
	writei16(buf, offset + 2, clamp_i16(x1))
	writei16(buf, offset + 4, clamp_i16(y1))
	writei16(buf, offset + 6, clamp_i16(x2))
	writei16(buf, offset + 8, clamp_i16(y2))
	writei16(buf, offset + 10, clamp_i16(x3))
	writei16(buf, offset + 12, clamp_i16(y3))
	writeu32(buf, offset + 16, c1)
	writeu32(buf, offset + 20, c2)
	writeu32(buf, offset + 24, c3)
end

command_buffer_methods.GetCount = function(self: any): number
	return self._count
end

command_buffer_methods.Reset = function(self: any): ()
	self._count = 0
end

local create_command_buffer = function(initial_capacity: number?): any
	local cap = max(1, floor(initial_capacity or 64))
	return setmetatable({
		_buf = buf_create(cap * CMD_STRIDE),
		_count = 0,
		_capacity = cap,
	}, command_buffer_methods)
end

local execute_commands = function(context: any, cmd_buffer: any): ()
	if context._destroyed or cmd_buffer == nil then
		return
	end
	local count = cmd_buffer._count
	if type(count) ~= "number" or count <= 0 then
		return
	end
	local buf = cmd_buffer._buf
	local vx0, vy0, vx1, vy1 = clip.Viewport(context)
	local pixels = context.pixel_buffer
	local width = context.res_x
	local textures = context._bindless_textures
	local dmin_x = vx1 + 1
	local dmin_y = vy1 + 1
	local dmax_x = vx0 - 1
	local dmax_y = vy0 - 1

	for i = 0, count - 1 do
		local base = i * CMD_STRIDE
		local op = readu8(buf, base)

		if op == OP_PIXEL then
			local additive = readu8(buf, base + 1) == 1
			local x = readi32(buf, base + 4)
			local y = readi32(buf, base + 8)
			local color = readu32(buf, base + 12)
			if x >= vx0 and x <= vx1 and y >= vy0 and y <= vy1 and color >= 0x01000000 then
				local off = ((y - 1) * width + (x - 1)) * 4
				if additive then
					local sa = extract(color, 24, 8)
					local sr = (extract(color, 0, 8) * sa + 127) // 255
					local sg = (extract(color, 8, 8) * sa + 127) // 255
					local sb = (extract(color, 16, 8) * sa + 127) // 255
					local dst = readu32(pixels, off)
					local r = min(255, extract(dst, 0, 8) + sr)
					local g = min(255, extract(dst, 8, 8) + sg)
					local b = min(255, extract(dst, 16, 8) + sb)
					local a = min(255, extract(dst, 24, 8) + sa)
					writeu32(pixels, off, r + g * 256 + b * 65536 + a * 16777216)
				elseif color >= 0xFF000000 then
					writeu32(pixels, off, color)
				else
					writeu32(pixels, off, color4_module.BlendOver(color, readu32(pixels, off)))
				end
				if x < dmin_x then dmin_x = x end
				if y < dmin_y then dmin_y = y end
				if x > dmax_x then dmax_x = x end
				if y > dmax_y then dmax_y = y end
			end
		elseif op == OP_RECT then
			local x = readi32(buf, base + 4)
			local y = readi32(buf, base + 8)
			local w = readi32(buf, base + 12)
			local h = readi32(buf, base + 16)
			local color = readu32(buf, base + 20)
			if w > 0 and h > 0 then
				rect.Draw(context, x, y, x + w - 1, y + h - 1, color)
			end
		elseif op == OP_LINE then
			local aa = readu8(buf, base + 1) == 1
			local x0 = readi32(buf, base + 4)
			local y0 = readi32(buf, base + 8)
			local x1 = readi32(buf, base + 12)
			local y1 = readi32(buf, base + 16)
			local color = readu32(buf, base + 20)
			local thickness = readf32(buf, base + 24)
			if aa then
				line.DrawAA(context, x0, y0, x1, y1, thickness, color)
			else
				line.Draw(context, x0, y0, x1, y1, color)
			end
		elseif op == OP_CIRCLE then
			local aa = readu8(buf, base + 1) == 1
			local cx = readi32(buf, base + 4)
			local cy = readi32(buf, base + 8)
			local radius = readi32(buf, base + 12)
			local color = readu32(buf, base + 16)
			if aa then
				circle.DrawAA(context, cx, cy, radius, color)
			else
				circle.Draw(context, cx, cy, radius, color)
			end
		elseif op == OP_SPRITE then
			local additive = readu8(buf, base + 1) == 1
			local tex_handle = readu32(buf, base + 4)
			local tex = textures[tex_handle]
			if tex ~= nil and not tex.destroyed then
				local x = readi32(buf, base + 8)
				local y = readi32(buf, base + 12)
				local tint = readu32(buf, base + 16)
				local scale = readf32(buf, base + 20)
				local bx0, by0, bx1, by1 = texture_module.DrawSprite(context, tex, x, y, tint, scale, additive)
				if bx1 >= bx0 and by1 >= by0 then
					if bx0 < dmin_x then dmin_x = bx0 end
					if by0 < dmin_y then dmin_y = by0 end
					if bx1 > dmax_x then dmax_x = bx1 end
					if by1 > dmax_y then dmax_y = by1 end
				end
			end
		elseif op == OP_TRIANGLE_GRAD then
			local x1 = readi16(buf, base + 2)
			local y1 = readi16(buf, base + 4)
			local x2 = readi16(buf, base + 6)
			local y2 = readi16(buf, base + 8)
			local x3 = readi16(buf, base + 10)
			local y3 = readi16(buf, base + 12)
			local c1 = readu32(buf, base + 16)
			local c2 = readu32(buf, base + 20)
			local c3 = readu32(buf, base + 24)
			triangle.DrawGradient(context, x1, y1, c1, x2, y2, c2, x3, y3, c3)
		end
	end

	if dmax_x >= dmin_x and dmax_y >= dmin_y then
		context._clear_color_applied = math.huge
		damage.MarkRect(context, dmin_x, dmin_y, dmax_x, dmax_y)
	end
end

local new32_bit = function(red: number, green: number, blue: number, alpha: number?): number
	local a = alpha or 255

	return bor(
		band(floor(red), 0xFF),
		lshift(band(floor(green), 0xFF), 8),
		lshift(band(floor(blue), 0xFF), 16),
		lshift(band(floor(a), 0xFF), 24)
	)
end

local blend_over = function(destination: number, source: number): number
	return color4_module.BlendOver(source, destination)
end

local color4 = {
	New = color4_module.New,
	New32Bit = new32_bit,
	FromRGBA = new32_bit,
	From32Bit = color4_module.New32Bit,
	FromColor3 = color4_module.FromColor3,
	Unpack = color4_module.Unpack,
	Pack = color4_module.Pack,
	SetR = color4_module.SetR,
	SetG = color4_module.SetG,
	SetB = color4_module.SetB,
	SetA = color4_module.SetA,
	BlendOver = blend_over,
	BlendAdd = color4_module.BlendAdd,
	Lerp = color4_module.Lerp,
	To32Bit = color4_module.Pack,
	Zero = color4_module.Zero,
}

local texture = {
	New = texture_module.New,
	FromEditableImage = texture_module.FromEditableImage,
	FromContent = texture_module.FromContent,
	GetPixel = texture_module.GetPixel,
	Destroy = texture_module.Destroy,
	Draw = texture_module.Draw,
	DrawSprite = texture_module.DrawSprite,
}

local shader = {
	New = shader_module.New,
	Invert = shader_module.Invert,
	Grayscale = shader_module.Grayscale,
	Brightness = shader_module.Brightness,
	Apply = shader_module.Apply,
}

local font = {
	New = font_module.New,
	Default = font_module.Default,
	FromString = font_module.FromString,
	FromBuffer = font_module.FromBuffer,
	FromBytes = font_module.FromBytes,
	FromModule = font_module.FromModule,
	DrawText = font_module.DrawText,
	MeasureText = font_module.MeasureText,
	Destroy = font_module.Destroy,
}

local async = {
	New = async_module.New,
	Yield = async_module.Yield,
	Submit = async_module.Submit,
	SubmitWithOptions = async_module.SubmitWithOptions,
	Step = async_module.Step,
	Start = async_module.Start,
	Stop = async_module.Stop,
	Clear = async_module.Clear,
	PendingCount = async_module.PendingCount,
	GetStats = async_module.GetStats,
	Destroy = async_module.Destroy,
}

local support = {
	Check = support_module.Check,
	IsSupported = support_module.IsSupported,
	Assert = support_module.AssertSupported,
}

local methods: { [string]: any } = {}

methods.BeginFrame = function(self: any, color: number?): ()
	if color ~= nil then
		core.Clear(self, color)
	end

	self.pipeline:Run(self, "beginFrame")
end

methods.EndFrame = function(self: any, use_async: boolean?): ()
	local cmd = self._command_buffer
	if cmd ~= nil and cmd:GetCount() > 0 then
		execute_commands(self, cmd)
		cmd:Reset()
	end

	self.pipeline:Run(self, "endFrame")

	if use_async then
		upload.UpdateAsync(self)
	else
		upload.Update(self)
	end
end

methods.Clear = core.Clear
methods.Fade = core.Fade
methods.SetViewport = core.SetViewport
methods.ResetViewport = core.ResetViewport
methods.SetClearColor = function(self: any, color: number): ()
	self.state.clear_color = color
end
methods.Resize = function(self: any, resolution: any, height: number?): ()
	if type(resolution) == "number" and type(height) == "number" then
		core.Resize(self, { X = resolution, Y = height })
	else
		core.Resize(self, resolution)
	end
end
methods.GetState = core.GetState
methods.GetBuffer = core.GetBuffer
methods.MarkDirty = core.MarkDirty
methods.EachPixel = each.EachPixel
methods.Update = upload.Update
methods.UpdateAsync = upload.UpdateAsync
methods.DrawPixel = pixel.Draw
methods.DrawPixelUnsafe = pixel.DrawUnsafe
methods.ReadPixel = pixel.Read
methods.ReadPixelUnsafe = pixel.ReadUnsafe
methods.DrawLine = function(
	self: any,
	x0: number,
	y0: number,
	x1: number,
	y1: number,
	color: number,
	aa: boolean?,
	thickness: number?
): ()
	if aa then
		line.DrawAA(self, x0, y0, x1, y1, thickness or 1, color)
	else
		line.Draw(self, x0, y0, x1, y1, color)
	end
end
methods.DrawLineAA = line.DrawAA
methods.DrawHorizontalLine = line.Horizontal
methods.DrawVerticalLine = line.Vertical
methods.DrawRectangle = rect.Draw
methods.DrawRect = function(self: any, x: number, y: number, width: number, height: number, color: number): ()
	if width <= 0 or height <= 0 then
		return
	end
	rect.Draw(self, x, y, x + width - 1, y + height - 1, color)
end
methods.DrawTriangle = triangle.Draw
methods.DrawTriangleGradient = triangle.DrawGradient
methods.DrawPolygon = triangle.Polygon
methods.DrawCircle = function(self: any, cx: number, cy: number, radius: number, color: number, aa: boolean?): ()
	if aa then
		circle.DrawAA(self, cx, cy, radius, color)
	else
		circle.Draw(self, cx, cy, radius, color)
	end
end
methods.DrawCircleAA = circle.DrawAA
methods.DrawTexture = texture_module.Draw
methods.DrawText = font_module.DrawText
methods.MeasureText = function(self: any, font: any, text: string, scale: number?): (number, number)
	return font_module.MeasureText(font, text, scale)
end
methods.GetDefaultFont = function(_self: any): any
	return font_module.Default()
end
methods.RegisterTexture = core.RegisterTexture
methods.RegisterFont = core.RegisterFont
methods.RegisterShader = core.RegisterShader
methods.GetTextureByHandle = core.GetTexture
methods.GetFontByHandle = core.GetFont
methods.GetShaderByHandle = core.GetShader
methods.DrawTextureBindless = function(
	self: any,
	tex_handle: number,
	x: number,
	y: number,
	width_or_options: any?,
	height: number?,
	options: any?
): ()
	local tex = core.GetTexture(self, tex_handle)
	if tex == nil then
		return
	end
	if type(width_or_options) == "table" then
		local opts: any = width_or_options
		local scale = if type(opts.scale) == "number" and opts.scale > 0 then opts.scale else 1
		local w = floor(tex.width * scale + 0.5)
		local h = floor(tex.height * scale + 0.5)
		texture_module.Draw(self, tex, x, y, w, h, opts)
	else
		local w = if type(width_or_options) == "number" then width_or_options else tex.width
		local h = if type(height) == "number" then height else tex.height
		texture_module.Draw(self, tex, x, y, w, h, options)
	end
end
methods.DrawTextBindless = function(
	self: any,
	font_handle: number,
	text: string,
	x: number,
	y: number,
	color: number?,
	scale: number?
): (number, number)
	local font = core.GetFont(self, font_handle)
	if font == nil then
		return 0, 0
	end
	return font_module.DrawText(self, font, text, x, y, color, scale)
end
methods.ApplyShaderBindless = function(
	self: any,
	shader_handle: number,
	x0: number?,
	y0: number?,
	x1: number?,
	y1: number?,
	uniforms: any?
): number
	local shader = core.GetShader(self, shader_handle)
	if shader == nil then
		return 0
	end
	return shader_module.Apply(self, shader, x0 or 1, y0 or 1, x1 or self.res_x, y1 or self.res_y, uniforms)
end
methods.CreateCommandBuffer = function(_self: any, initial_capacity: number?): any
	return create_command_buffer(initial_capacity)
end
methods.ExecuteCommands = execute_commands
methods.GetCommandBuffer = function(self: any): any
	local cmd = self._command_buffer
	if cmd == nil then
		cmd = create_command_buffer(128)
		self._command_buffer = cmd
	end
	return cmd
end
methods.QueuePixel = function(self: any, x: number, y: number, color: number, additive: boolean?): ()
	self:GetCommandBuffer():WritePixel(x, y, color, additive)
end
methods.QueueRect = function(self: any, x: number, y: number, w: number, h: number, color: number): ()
	self:GetCommandBuffer():WriteRect(x, y, w, h, color)
end
methods.QueueLine = function(
	self: any,
	x0: number,
	y0: number,
	x1: number,
	y1: number,
	color: number,
	aa: boolean?,
	thickness: number?
): ()
	self:GetCommandBuffer():WriteLine(x0, y0, x1, y1, color, aa, thickness)
end
methods.QueueCircle = function(self: any, cx: number, cy: number, radius: number, color: number, aa: boolean?): ()
	self:GetCommandBuffer():WriteCircle(cx, cy, radius, color, aa)
end
methods.QueueSprite = function(
	self: any,
	tex_handle: number,
	x: number,
	y: number,
	tint: number?,
	scale: number?,
	additive: boolean?
): ()
	self:GetCommandBuffer():WriteSprite(tex_handle, x, y, tint, scale, additive)
end
methods.QueueTriangleGradient = function(
	self: any,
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
	self:GetCommandBuffer():WriteTriangleGradient(x1, y1, c1, x2, y2, c2, x3, y3, c3)
end
methods.FlushCommands = function(self: any): ()
	local cmd = self._command_buffer
	if cmd ~= nil and cmd:GetCount() > 0 then
		execute_commands(self, cmd)
		cmd:Reset()
	end
end
methods.ApplyShader = shader_module.Apply
methods.RunShader = function(self: any, shader: any, uniforms: any?): number
	return shader_module.Apply(self, shader, 1, 1, self.res_x, self.res_y, uniforms)
end
methods.RegisterStage = function(self: any, name: string, callback: any, order: number?): ()
	self.pipeline:Register(name, callback, order)
end
methods.RemoveStage = function(self: any, name: string): boolean
	return self.pipeline:Remove(name)
end
methods.Submit = function(self: any, callback: any, ...: any): any
	return self.async:Submit(callback, ...)
end
methods.SubmitWithOptions = function(self: any, callback: any, options: any, ...: any): any
	return self.async:SubmitWithOptions(callback, options, ...)
end
methods.GetStats = core.GetStats
methods.ResetStats = core.ResetStats
methods.Destroy = core.Destroy

local methods_meta: any = { __index = methods }

local attach = function(context: any): any
	setmetatable(context, methods_meta)
	return context
end

local bloom = {
	Create = function(resolution: any, parent: any?, reference: any?, options: any?): any
		return attach(core.Create(resolution, parent, reference, options))
	end,
	FromEditableImage = function(editable: any, holder: any): any
		local context = core.FromEditable(editable)
		context.parent = holder.Parent
		context.reference = holder
		context.tiles[0].image = holder

		return attach(context)
	end,
	CheckSupport = support_module.Check,
	IsSupported = support_module.IsSupported,
	Color4 = color4,
	Texture = texture,
	Shader = shader,
	Font = font,
	Async = async,
	Support = support,
	GetColor4 = function(): any
		return color4
	end,
	CreateShader = shader_module.New,
}

return bloom
