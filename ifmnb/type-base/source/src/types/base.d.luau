--!nolint CommentDirective
--!priority 999
--!lunaut_show_as_module false

type function negation(t: type): type
	if
		t:is("string")
		or t:value() == nil
		or t:is("boolean")
		or t:is("singleton")
		or t:is("class")
		or t:is("object")
	then
		return types.negationof(t)
	else
		return t
	end
end

export type extend<base = {}, with = {}> = with & base
export type isnt<T = unknown> = negation<T>

export type val = "string" | "number" | "boolean"
export type lnk = "buffer" | "userdata" | "class" | "object" | "vector" | "table" | "function" | "thread"
export type ext = "any" | "never" | "err" | "nan" | "infp" | "infm"

export type userdata = setmetatable<{}, { __metatable: unknown, [unknown]: unknown }>
export type void = setmetatable<tbln, tbln>

export type fn = (...any) -> ...any

export type tbl = { [any]: any }
export type tbln = { [never]: never }
export type tblm = setmetatable<tbl, tbl>

return true
