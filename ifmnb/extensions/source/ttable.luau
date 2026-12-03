--[[
	Представляет статистику, полученную через `ttable.analyze()`.
]]
export type tstats = {
	--[[
		Длинна всего массива с учетом дыр, подсчитанная вручную.
	]]
	read length: number,

	--[[
		Количество реально существующих элементов в массиве, то есть не `nil`.
	]]
	read count: number,

	--[[
		Количество несуществующих элементов в массиве, то есть дыр.
	]]
	read holes: number,

	--[[
		Конечный индекс в массиве.
	]]
	read max: number,

	--[[
		Флаг, при котором в массиве нет дыр.
	]]
	read contiguous: boolean,
}

--[==[
    Расширение стандартной библиотеки `table`

    Для всех массивов считается, что их каноническая форма это `i >= abs(1) ... +inf` ,
    все что не подходит под эту форму не будет учитываться в функциях.

    Все операции с дырами идут только для тех дыр, что считаются внутренними. Внешние и хвостовые дыры
    игнорируются.
]==]
export type library = {
	--[==[
        Соединяет две независимые таблицы. Левое - основание, правое перезапишет данные из левой части на свои,
        если у него есть конфликтующие поля.

        Возвращает независимую таблицу, которая является поверхностной копией.
    ]==]
	read combine: <T, U>(t0: T, t1: U) -> T & U,

	--[==[
		Анализирует таблицу на количество, качество и размерность. Заменяет собой 3 вызова `count + length + holes`
	]==]
	read analyze: (tbl: tbl) -> tstats,

	--[==[
        Проходится по массиву и убирает любую дыру в нем, тем самым делая его однородным.

        Это модифицирует оригинальный массив
    ]==]
	read fix: <T>(t0: { T? }) -> { T & isnt<nil> },

	--[==[
        Проходится по всему массиву в поисках этого значения. Если оно есть, то удаляет его, иначе вставляет
    ]==]
	read toggle: <T>(t0: { T }, ...T?) -> (),

	--[==[
        Проходится по массиву и убирает любую дыру в нем, тем самым делая его однородным.

        Это вернет копию
    ]==]
	read fixed: <T>(t0: { T? }) -> { T & isnt<nil> },

	--[==[
        Вручную считает все поля полным обходом через цикл. Это гораздо медленней чем использование `#table`,
        но гарантирует количество именно что существующих внутри таблицы объектов.

        В рантайме у оператора длинны есть множество способов определить границы: он может использовать подсказки,
        смотреть ближайшие элементы за и после подсказки на +1 или -1, либо искать бинарным поиском. В общем случае,
        возврат границы оператором точно не гарантирован при дырах.
    ]==]
	read count: (t0: tbl) -> number,

	--[==[
        При помощи цикла проходит по всей таблице и считает именно что длинну всей таблицы, даже если элементов внутри
        по факту меньше из-за дыр. Вернется самый большой индекс массива.

        Медленней чем оператор `#`, но гарантированно вернет длинну.
    ]==]
	read length: (t0: tbl) -> number,

	--[==[
        Вернет точное количество дырок в таблице. По скорости наравне с `library.count()` и `library.length()`.
    ]==]
	read holes: (t0: tbl) -> number,

	--[==[
        Вернет точные места где в массиве находятся дыры.
    ]==]
	read dump: (t0: tbl) -> { number },

	--[==[
        Более универсальный аналог `table.find(table, value)`, который ищет уже и среди словарей. 
    ]==]
	read find: (t0: tbl, ...tbl) -> ...boolean,

	--[==[
        Проверяет именно наличие ключей из правой части в левом основании. Наличие ключа - потенциальный конфликт.
        Факт нормального соединения проверяется через метод `equals(t0, ...)`.
    ]==]
	read conflictable: (t0: tbl, ...tbl) -> boolean,

	--[==[
        Проверяет совпадение типов в правой части с данными левого основания. Если они отличаются, то
        эквивалент будет отрицательным. Отсутствие данных из основания в правой части не считается поводом для
        отказа в эквиваленте.
    ]==]
	read equals: (t0: tbl, ...tbl) -> boolean,

	--[==[
        Все данные из правой части обязаны иметь только то, что есть в левом основании. Если отсутствует какой-то ключ,
        то это игнорируется и не считается ошибкой. Только лишние ключи являются поводом отклониться.
    ]==]
	read same: (t0: tbl, ...tbl) -> boolean,

	--[==[
        Рекурсивная копия. Без метатаблицы.
    ]==]
	read copy: <T>(t0: T, root: T?) -> T,

	--[==[
        Рекурсивная копия. С метатаблицой.
    ]==]
	read scan: <T>(t0: T, root: T?) -> T,

	--[==[
		Ищет и удаляет указанный элемент. Если успешно, то вернет true.
	]==]
	read frem: (t0: tbl, ...any) -> ...boolean,

	read merge: <T, U>(t0: T, t1: U) -> T & U,

	read cursor: (
		tbl: { any }?,
		f: (i: number) -> (),
		batch: number?,
		i: number?,
		m: number?,
		step: number?
	) -> () -> boolean?,

	read vtype_all: (tbl: tbl, is: string) -> boolean,

	read struct_equal: (tbl: tbl, tbl2: tbl, visit: tbl?) -> boolean,

	read struct_compare: (tbl: tbl, tbl2: tbl, visit: tbl?) -> boolean,

	--[==[
		Глубокая заморозка по всем слоям
	]==]
	read lock: <T> (tbl: T, visit: tbl?) -> T,

	read soft_freeze: <T> (tbl: T) -> T,

	--[=[
		Безопасное извлечение значений из таблицы по ключам.
		Возвращает `nil`, если ключ отсутствует.
	]=]
	read pickof: <T, U> (from: {[U]: T}, ...U?) -> ...T?,

	--[=[
		Извлекает значение по ключу и применяет к нему функцию-трансформер.
		Полезно для получения обработанных данных без изменения исходной таблицы.
	]=]
	read pickdo: <E, U, T> (from: {[U]: T}, f: (T) -> E, ...U?) -> ...E,

	--[=[
		Выполняет цепочку поиска (ключ -> промежуточное значение -> финальное значение) 
		и применяет функцию к результату. Используется для сложных маппингов.
	]=]
	read pickmap: <E,U,T> (from: {[U]: T}, f: (T) -> E, ...U?) -> ...E,

	--[=[
		Ленивое вычисление с обратным отображением.
		Если ключа нет, вычисляет значение и записывает в таблицу пару [результат] = [ключ].
		Подходит для создания двунаправленных связей или кэша с поиском по результату.
	]=]
	read putmap: <T,U> (from: {[U]: T}, f: (T) -> U, ...U?) -> ...U,

	--[=[
		Ленивое вычисление с прямым кэшированием.
		Если ключа нет, вычисляет значение и сохраняет его как [ключ] = [результат].
		Стандартный паттерн для мемоизации результатов функций.
	]=]
	read putdo: <T,U> (from: {[U]: T}, f: (T) -> U, ...U?) -> ...U,

	--[=[
		Модификация существующих значений в таблице.
		Применяет функцию только к тем ключам, которые уже присутствуют в таблице.
		Используется для обновления состояния без создания новых записей.
	]=]
	read moddo: <T,U> (from: {[U]: T}, f: (U) -> T, ...U?) -> ...T,

	--[=[
		Универсальная запись с генерацией пары ключ-значение.
		Функция возвращает два значения: новый ключ и соответствующее ему значение.
		Идеально для аллокации уникальных идентификаторов (например, через newproxy).
	]=]
	read write: <E, T, U> (from: {[U]: T}, f: (E) -> (U, T), ...U?) -> ...U,

	--[=[
		Читает и возвращает значения из любой таблицы, включая словарь.
		Не выгодно использовать для dense-массивов и в принципе массивной части.
	]=]
	read readv: <T,U> (from: {[U]: T}) -> ...T & isnt<nil>,

	--[=[
		Читает и возвращает ключи из любой таблицы, включая словарь.
		Не выгодно использовать для dense-массивов и в принципе массивной части.
	]=]
	read readk: <T,U> (from: {[U]: T}) -> ...U & isnt<nil>

}

type work = {
	root: tbl?,
	[tbl]: tbl?,
}

local tbl_pull = setmetatable({}, table.freeze {__mode = "kvs"})
const private = {}
const library: library = {
	soft_freeze = function <T> (tbl: T) : T
		if not table.isfrozen(tbl) then
			return table.freeze(tbl)
		else
			return tbl		
		end
	end,

	pickof = function (from, ...)
				assert(type(from) == "table")
		

		const n = select("#", ...)
		const out = {...}

		for i = 1, n do
			out[i] = from[out[i]]
		end

		return table.unpack(out, 1, n)
	end,


	readk = function <T,U> (from: { [U]: T }): ...any
		if #tbl_pull > 128 then
			tbl_pull = setmetatable({}, getmetatable(tbl_pull))
		else 
			table.clear(tbl_pull)
		end

		local i = 1
		for v, _ in next, from do
			tbl_pull[i] = v
			i+=1
		end

		return table.unpack(tbl_pull)
	end,

	readv = function <T,U> (from: { [U]: T }): ...any
		if #tbl_pull > 128 then
			tbl_pull = setmetatable({}, getmetatable(tbl_pull))
		else 
			table.clear(tbl_pull)
		end

		local i = 1
		for _, v in next, from do
			tbl_pull[i] = v
			i+=1
		end

		return table.unpack(tbl_pull)
	end,

	pickmap = function(from, f, ...)
				assert(type(from) == "table", "from is not a table")
		assert(type(f) == "function", "f is not a function")
		
		const n = select("#", ...)
		const out = {...}

		for i = 1, n do
			const v = out[i]
			const fv = from[v] :: any
			const mv = from[fv] :: any

			if mv == nil then
				out[i] = nil
				continue
			end

			out[i] = f(mv)
		end

		return table.unpack(out, 1, n)
	end,

	pickdo = function (from, f , ...)
				assert(type(from) == "table", "tbl is not a table")
		assert(type(f) == "function", "f is not a function")
		
		const n = select("#", ...)
		const out = {...}

		for i = 1, n do
			const v = out[i]
			const fv = from[v] :: any

			if fv == nil then
				out[i] = nil
				continue
			end

			out[i] = f(fv)
		end

		return table.unpack(out, 1, n)
	end,

	putmap  = function <T,U> (from: {[U]: T}, f: (T) -> U, ...: U?) : ...U
				assert(type(from) == "table")
		assert(type(f) == "function")
		
		const n = select("#", ...)
		const out: tbl = {...}

		for i = 1, n do
			const k = out[i]
			const v = from[k] :: any
			if v ~= nil then
				out[i] = nil
				continue
			end

			const r = f(k)
			out[i] = r
			from[r] = k
		end

		return table.unpack(out, 1, n)
	end,

	putdo = function <T,U> (from: {[U]: T}, f: (T) -> U, ...: U?) : ...U
				assert(type(from) == "table")
		assert(type(f) == "function")
		
		const n = select("#", ...)
		const out: tbl = {...}

		for i = 1, n do
			const k = out[i]
			const v = from[k] :: any
			if v ~= nil then
				out[i] = nil
				continue
			end

			const r = f(k)
			out[i] = r
			from[k] = r
		end

		return table.unpack(out, 1, n)
	end,

	moddo = function <T, U> (from: {[U]: T}, f: (U) -> T, ...: U?) : ...T
				assert(type(from) == "table")
		assert(type(f) == "function")
		
		const n = select("#", ...)
		const out = {...}

		for i = 1, n do
			const k = out[i]
			const v = from[k] :: any
			
			if v == nil then
				out[i] = nil
				continue
			end

			const r = f(v)
			out[i] = r
			from[k] = r
		end

		return table.unpack(out, 1, n)
	end,

	write = function <E, T, U> (from: {[U]: T}, f: (E) -> (U, T), ...: U?) : ...U
				assert(type(from) == "table")
		assert(type(f) == "function")
		
		const n = select("#", ...)
		const out = {...}

		for i = 1, n do
			const k = out[i] :: any
			const v = from[k] :: any
			
			if v ~= nil then
				out[i] = nil
				continue
			end

			const r ,r2 = f(k)
			out[i] = r
			from[r] = r2
		end

		return table.unpack(out, 1, n)
	end,

	lock = function <T>(tbl: any, seen: tbl?): T
				assert(type(tbl) == "table", "tbl is not a table")
		assert(seen == nil or type(seen) == "table", "seen is not a table")
		
		seen = seen or {}
		if seen[tbl] then return tbl end
		seen[tbl] = true

		for i, v in tbl :: tbl do
			if type(v) == "table" and not table.isfrozen(v) then
				private.self.lock(v, seen)
			end
			if type(i) == "table" and not table.isfrozen(v) then
				private.self.lock(i, seen)
			end
		end

		private.self.soft_freeze(tbl)

		return tbl
	end,
	
	combine = function(t0: any, t1: any): any
				assert(type(t0) == "table", "t0 is not a table")
		assert(t1 == nil or type(t1) == "table", "t1 is not a table")
		
		const r0: any = table.clone(t0)
		for i, v in t1 do
			r0[i] = v
		end

		return r0
	end,

	vtype_all = function(t0: tbl, is: string): boolean
				assert(type(t0) == "table", "t0 is not a table")
		assert(type(is) == "string", "'is' is not a string")
		
		for _, v in t0 do
			if typeof(v) ~= is then
				return false
			end
		end

		return true
	end,

	analyze = function(t0: tbl): tstats
				assert(type(t0) == "table", "t0 is not a table")
		
		local max = 0
		local count = 0

		for i, _ in next, t0 do
			if type(i) == "number" and i >= 1 and i % 1 == 0 then
				if i > max then
					max = i
				end
				count += 1
			end
		end

		const holes = max - count
		return table.freeze {
			length = max,
			count = count,
			holes = holes,
			max = max,
			contiguous = holes == 0,
		}
	end,

	cursor = function(tbl, f, b, ia, m, sa)
				assert(tbl == nil or type(tbl) == "table", "tbl is not a table")
		assert(type(f) == "function", "f is not a function")
		assert(b == nil or type(b) == "number", "batch is not a number")
		assert(ia == nil or type(ia) == "number", "i is not a number")
		assert(m == nil or type(m) == "number", "m is not a number")
		assert(sa == nil or type(sa) == "number", "step is not a number")
		
		local i = (ia or 1) :: number
		local s = ((sa == nil or sa == 0) and 1 or sa) :: number
		local m_val: number

		if m ~= nil then
			m_val = m
		elseif tbl ~= nil then
			local mx = 0
			for k, _ in next, tbl do
				if type(k) == "number" and k >= 1 and k % 1 == 0 and k > mx then
					mx = k
				end
			end
			m_val = mx
		else
			m_val = 0
		end

		const m_final = m_val
		const b_final = b or (tbl ~= nil and m_final or 0)

		return function(): boolean?
			local bi = 0
			if (s > 0 and i > m_final) or (s < 0 and i < m_final) then
				return true
			end

			for j = i, m_final, s do
				i = j + s

				if f(j) == false then
					return false
				end

				bi += 1
				if bi >= b_final then
					return nil
				end
			end

			return nil
		end
	end,

	fix = function(t0: tbl): any
				assert(type(t0) == "table", "t0 is not a table")
		
		local max = 0
		local count = 0
		for i, _ in next, t0 do
			if type(i) == "number" and i >= 1 and i % 1 == 0 then
				if i > max then
					max = i
				end
				count += 1
			end
		end

		if max == count then
			return t0
		end

		const keys = table.create(count)
		local k = 0
		for i, _ in next, t0 do
			if type(i) == "number" and i >= 1 and i % 1 == 0 then
				k += 1
				keys[k] = i
			end
		end

		local write = 1

		if max <= count * 2 then
			for i = 1, max do
				const v = t0[i]
				if v ~= nil then
					if write ~= i then
						t0[write] = v
						t0[i] = nil
					end
					write += 1
				end
			end
		else
			table.sort(keys)
			for j = 1, count do
				const i = keys[j]
				if write ~= i then
					t0[write] = t0[i]
					t0[i] = nil
				end
				write += 1
			end
		end

		return t0
	end,

	toggle = function(t0: tbl, ...: unknown): ()
				assert(type(t0) == "table", "t0 is not a table")
		
		const existing: { [any]: number } = {}
		local max = 0

		for i, v in next, t0 do
			if type(i) == "number" and i >= 1 and i % 1 == 0 then
				if i > max then
					max = i
				end
				if existing[v] == nil then
					existing[v] = i
				end
			end
		end

		const count = select("#", ...)
		for k = 1, count do
			const that = select(k, ...)

			if that == nil or that ~= that then
				continue
			end

			const hit = existing[that]
			if hit ~= nil then
				t0[hit] = nil
				existing[that] = nil
			else
				max += 1
				t0[max] = that
				existing[that] = max
			end
		end
	end,

	fixed = function(t0: tbl)
				assert(type(t0) == "table", "t0 is not a table")
		
		const clone = {}

		for i, v in t0 do
			if type(i) == "number" and i >= 1 and i % 1 == 0 then
				table.insert(clone, v)
			else
				clone[i] = v
			end
		end

		return clone
	end,

	dump = function(t0: tbl): { number }
				assert(type(t0) == "table", "t0 is not a table")
		
		local max = 0
		local count = 0
		for i, _ in next, t0 do
			if type(i) == "number" and i >= 1 and i % 1 == 0 then
				if i > max then
					max = i
				end
				count += 1
			end
		end

		const holes = max - count
		if holes <= 0 then
			return {} :: { number }
		end

		if max <= count * 4 then
			const list = table.create<<number>>(holes)
			local w = 0
			for i = 1, max do
				if t0[i] == nil then
					w += 1
					list[w] = i
				end
			end
			return list
		end

		const keys = table.create<<number>>(count)
		local k = 0
		for i, _ in next, t0 do
			if type(i) == "number" and i >= 1 and i % 1 == 0 then
				k += 1
				keys[k] = i
			end
		end
		table.sort(keys)

		const list = table.create<<number>>(holes)
		local w = 0
		local prev = 0
		for j = 1, count do
			const key = keys[j]
			for gap = prev + 1, key - 1 do
				w += 1
				list[w] = gap
			end
			prev = key
		end

		return list
	end,

	count = function(t0: tbl): number
				assert(type(t0) == "table", "t0 is not a table")
				local c = 0
		for i, _ in next, t0 do
			if type(i) == "number" and i >= 1 and i % 1 == 0 then
				c += 1
			end
		end
		return c
	end,

	length = function(t0: tbl): number
				assert(type(t0) == "table", "t0 is not a table")
				local max = 0
		for i, _ in next, t0 do
			if type(i) == "number" and i >= 1 and i % 1 == 0 then
				if i > max then
					max = i
				end
			end
		end
		return max
	end,

	holes = function(t0: tbl): number
				assert(type(t0) == "table", "t0 is not a table")
				local max = 0
		local c = 0
		for i, _ in next, t0 do
			if type(i) == "number" and i >= 1 and i % 1 == 0 then
				if i > max then
					max = i
				end
				c += 1
			end
		end
		return max - c
	end,

	conflictable = function(t0: any, ...: any): boolean
				assert(type(t0) == "table", "t0 is not a table")
		
		for _, v in { ... } do
						assert(type(v) == "table", "value is not a table")
			
			for i, _ in v do
				if t0[i] ~= nil then
					return true
				end
			end
		end

		return false
	end,

	find = function(t0: tbl, ...: any): ...boolean
				assert(type(t0) == "table", "t0 is not a table")
		
		const n = select("#", ...)
		const list = table.create(n, false)
		if n == 0 then
			return table.unpack(list)
		end

		const targets: { [any]: { number } } = {}
		for k = 1, n do
			const v = select(k, ...)
			const entry = targets[v]
			if entry then
				entry[#entry + 1] = k
			else
				targets[v] = { k }
			end
		end

		local remaining = n

		for _, d in next, t0 do
			const entry = targets[d]
			if entry then
				for j = 1, #entry do
					list[entry[j]] = true
				end
				remaining -= #entry
				targets[d] = nil
				if remaining == 0 then
					break
				end
			end
		end

		return table.unpack(list)
	end,

	copy = function(t0: tbl, root: tbl?): any
				assert(type(t0) == "table", "t0 is not a table")
		assert(root == nil or type(root) == "table", "root is not a table")
		
		const point: any = root or t0

		if t0 == point then
			table.clear(private.copy_worklist)
		end

		const work = private.copy_worklist[point] or { root = point }
		private.copy_worklist[point] = work

		const clone: tbl = work[t0] or table.clone(t0)
		work[t0] = clone

		for i, v in next, t0 do
			const i1 = if type(i) == "table" then private.self.copy(i, point) else i
			const v1 = if type(v) == "table" then private.self.copy(v, point) else v

			if i1 ~= i then
				clone[i] = nil
			end
			clone[i1] = v1
		end

		if t0 == point then
			table.clear(private.copy_worklist)
		end

		return clone
	end,

	scan = function(t0: tbl, root: tbl?): any
				assert(type(t0) == "table", "t0 is not a table")
		assert(root == nil or type(root) == "table", "root is not a table")
		
		const point: any = root or t0
		if point == t0 then
			table.clear(private.scan_worklist)
		end

		const work = private.scan_worklist[point] or { root = point }
		private.scan_worklist[point] = work

		const clone: tbl = work[t0] or table.clone(t0)
		const mt = getmetatable(t0) :: unknown

		work[t0] = clone

		for i, v in next, t0 :: { [unknown]: unknown } do
			local i1: any = i
			local v1: any = v

			if type(i) == "table" then
				const mi: unknown = getmetatable(i :: tbl)
				i1 = private.self.scan(i, point)

				if type(mi) == "table" then
					setmetatable(i1, private.self.scan(mi, point))
				end
			end

			if type(v) == "table" then
				const mi: unknown = getmetatable(v :: tbl)
				v1 = private.self.scan(v, point)

				if type(mi) == "table" then
					setmetatable(v1, private.self.scan(mi, point))
				end
			end

			if i1 ~= i then
				clone[i] = nil
			end
			clone[i1] = v1
		end

		if type(mt) == "table" then
			setmetatable(clone, private.self.scan(mt, point))
		end

		if t0 == point then
			table.clear(private.scan_worklist)
		end

		return clone
	end,

	frem = function(t0: any, ...: any): ...boolean
				assert(type(t0) == "table", "t0 is not a table")
		
		const n = select("#", ...)
		if n == 0 then
			return
		end

		const args = table.create(n)
		for k = 1, n do
			args[k] = select(k, ...)
		end

		local max = 0
		for i, _ in next, t0 do
			if type(i) == "number" and i >= 1 and i % 1 == 0 then
				if i > max then
					max = i
				end
			end
		end

		const found = table.create(n, false)

		for k = 1, n do
			const v = args[k]
			for i = 1, max do
				if t0[i] == v then
					t0[i] = nil
					found[k] = true
					break
				end
			end
		end

		local write = 1
		for i = 1, max do
			const v = t0[i]
			if v ~= nil then
				if write ~= i then
					t0[write] = v
					t0[i] = nil
				end
				write += 1
			end
		end

		return table.unpack(found)
	end,

	equals = function(t0: any, ...: any): boolean
				assert(type(t0) == "table", "t0 is not a table")
		
		for _, v in { ... } do
						assert(type(v) == "table", "value is not a table")
			
			for j, d in next, t0 do
				const vv = v[j]
				if vv ~= nil then
					const td = typeof(d)
					const tv = typeof(vv)
					if td ~= tv then
						return false
					end
				end
			end
		end

		return true
	end,

	same = function(t0: tbl, ...: tbl): boolean
				assert(type(t0) == "table", "t0 is not a table")
		
		for _, v in { ... } do
						assert(type(v) == "table", "value is not a table")
			
			for i, _ in v do
				if t0[i] == nil then
					return false
				end
			end
		end

		return true
	end,

	merge = function(t0: any, t1: any): any
				assert(type(t0) == "table", "t0 is not a table")
		assert(type(t1) == "table", "t1 is not a table")
		
		const result = table.clone(t0)

		for k, v in t1 do
			const current = result[k]

			if
				type(current) == "table"
				and type(v) == "table"
				and getmetatable(current) == nil
				and getmetatable(v) == nil
			then
				result[k] = private.self.merge(current, v)
			else
				result[k] = v
			end
		end

		if table.isfrozen(t0) then
			table.freeze(result)
		end

		return result
	end,

	struct_equal = function(a: any, b: any, visited: { [any]: { [any]: true } }?): boolean
				assert(visited ~= nil or (type(a) == "table" and type(b) == "table"), "a or b is not a table")
		assert(visited == nil or type(visited) == "table", "visited is not a table")
		
		if a == b then
			return true
		end

		if typeof(a) == "number" and typeof(b) == "number" and a ~= a and b ~= b then
			return true
		end

		if typeof(a) ~= "table" or typeof(b) ~= "table" then
			return false
		end

		visited = visited or {}
		local seen = visited[a]
		if seen and seen[b] then
			return true
		end

		if not seen then
			seen = {}
			visited[a] = seen
		end

		seen[b] = true
		if getmetatable(a) ~= getmetatable(b) then
			return false
		end

		local count = 0
		for k, v in a do
			count += 1
			const bv = b[k]
			if bv == nil and v ~= nil then
				return false
			end
			if not private.self.struct_equal(v, bv, visited) then
				return false
			end
		end

		for _ in b do
			count -= 1
		end

		return count == 0
	end,

	struct_compare = function(a: tbl, b: tbl, visited: tbl?): boolean
				assert(visited ~= nil or (type(a) == "table" and type(b) == "table"), "a or b is not a table")
		assert(visited == nil or type(visited) == "table", "visited is not a table")
		
		if typeof(a) ~= typeof(b) then
			return false
		end

		if typeof(a) ~= "table" then
			return true
		end

		visited = visited or {}
		local seen = visited[a]
		if seen and seen[b] then
			return true
		end
		if not seen then
			seen = {}
			visited[a] = seen
		end

		seen[b] = true

		for k, v in a do
			local bv = b[k]
			if typeof(bv) ~= typeof(v) then
				return false
			end
			if not private.self.struct_compare(v, bv, visited) then
				return false
			end
		end

		for k in b do
			if a[k] == nil then
				return false
			end
		end

		return true
	end,
}

do
	private.copy_worklist = {} :: work
	private.scan_worklist = {} :: work
	private.self = library

	table.freeze(private)
	table.freeze(library)
end

return library
