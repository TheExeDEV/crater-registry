const ttable = require("./ttable")

--[[
	Расширение стандартной библиотеки `vector`.
]]
export type vvector = {

	--[[
		Пробует трансформировать полученные значения в вектора, но только если они сами являются
		векторо-подобными значениями. Иначе будет передавать `vector.zero`. Может переваривать
		вектора, которые являются массивами или в которых наименование идет в UPPERCASE для `xyz`.

		Требует чтобы `type() == "vector"`
	]]
	read transform: (...unknown) -> ...vector,
	read is_float: (...vector) -> ...boolean,
	read is_nan: (...vector) -> ...boolean,
	read is_inf: (...vector) -> ...boolean,
	read is_finite: (...vector) -> ...boolean,
	read is_vector: (...unknown) -> ...boolean,
}

const private = {}
const vvector: vvector = {
	transform = function (...: unknown) : ...vector
		const out = {...} :: {vector}
		const n = select("#", ...)
		const selectors = private.selectors
		const compare = private.compare

		for i = 1, n do
			const v = select(i, ...)
			const T, TT = type(v), typeof(v)

			if T == TT and T == "vector" then
				out[i] = v
				continue
			elseif T ~= TT and T == "vector" then
				compare(selectors, v, i, out)
			elseif TT:lower():match("vector") then
				compare(selectors, v, i, out)
			end

			out[i] = vector.zero
		end

		return table.unpack(out, 1, n)
	end,

	is_float = function(...: vector): ...boolean
		const out = {...} :: {boolean}
		const n = select("#", ...)

				assert(ttable.holes(out) == 0)
		assert(ttable.vtype_all(out, "vector"))
		
		for i = 1, n do
			const v = select(i, ...) :: vector
			const fv = vector.floor(v)
			out[i] = fv.x ~= v.x or fv.y ~= v.y or fv.z ~= v.z
		end

		return table.unpack(out, 1, n)
	end,

	is_nan = function (...: vector): ...boolean
		const out = {...} :: {boolean}
		const n = select("#", ...)

				assert(ttable.holes(out) == 0)
		assert(ttable.vtype_all(out, "vector"))
		
		for i = 1, n do
			const v = select(i, ...) :: vector
			out[i] = not math.isnan(v.x) and not math.isnan(v.y) and not math.isnan(v.z)
		end

		return table.unpack(out, 1, n)
	end,

	is_inf = function (...: vector): ...boolean
		const out = {...} :: {boolean}
		const n = select("#", ...)

				assert(ttable.holes(out) == 0)
		assert(ttable.vtype_all(out, "vector"))
		
		for i = 1, n do
			const v = select(i, ...) :: vector
			out[i] = not math.isinf(v.x) and not math.isinf(v.y) and not math.isinf(v.z)
		end

		return table.unpack(out, 1, n)
	end,

	is_finite = function (...: vector): ...boolean
		const out = {...} :: {boolean}
		const n = select("#", ...)

				assert(ttable.holes(out) == 0)
		assert(ttable.vtype_all(out, "vector"))
		
		for i = 1, n do
			const v = select(i, ...) :: vector
			out[i] = not math.isfinite(v.x) and not math.isfinite(v.y) and not math.isfinite(v.z)
		end

		return table.unpack(out, 1, n)
	end,

	is_vector = function (...: unknown): ...boolean
		const out = {...} :: {boolean}
		const n = select("#", ...)

		for i = 1, n do
			const v = select(i, ...)
			const T, TT = type(v), typeof(v)
			
			out[i] = T == TT and T == "vector"
		end

		return table.unpack(out, 1, n)
	end
}

do
	private.self = vvector
	
	private.selectors = table.freeze {
		selector_vector1 = function (data)
			return vector.create(data.x, data.y, data.z)
		end,

		selector_vector2 = function (data)
			return vector.create(data.X, data.Y, data.Z)
		end,

		selector_vector3 = function (data)
			return vector.create(data[1], data[2], data[3])
		end
	} :: {[string]: (unknown) -> vector|never}

	private.compare = function (selectors: {[string]: (unknown) -> vector|never}, v, i, out)
		for _, f in next, selectors do
			const try, res = pcall(f, v)
			if try then
				out[i] = res
				return
			end
		end

		out[i] = vector.zero
	end

	table.freeze(private)
	table.freeze(vvector)
end

return vvector
