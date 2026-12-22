export type bbuffer = {
    read max_int_32: number,
    read max_uint_32: number
}

const private = {}
const extension: bbuffer = {
    max_int_32 = 2_147_483_647,
    max_uint_32 = 4_294_967_295
}

do
    private.self = extension
    
    table.freeze(private)
    table.freeze(extension)
end

return extension