-- Lector de las bases de datos de Retail UI (carpeta Datos, generadas de los archivos
-- del cliente). Se decodifican la primera vez que se piden, no al entrar al juego.
--  * DF.Datos.Objeto(id) -> clase, subclase, ranura: números del juego, aunque el
--    objeto aún no esté en la caché (GetItemInfo vacío).
--  * DF.Datos.Oficio(clave) -> { fabrica = {[id]=true}, usa = {[id]=true} }: lo que
--    fabrican las recetas de esa profesión y los materiales que piden.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Datos = DF.Datos or {}
DF.Datos = Datos

-- Clases de objeto del juego (Item.dbc)
Datos.CLASE = {
    CONSUMIBLE = 0, RECIPIENTE = 1, ARMA = 2, GEMA = 3, ARMADURA = 4, COMPONENTE = 5, PROYECTIL = 6,
    COMERCIABLE = 7, RECETA = 9, CARCAJ = 11, MISION = 12, LLAVE = 13, MISCELANEA = 15, GLIFO = 16,
}

-- Ranura de equipo: número del juego -> nombre que da GetItemInfo
Datos.RANURAS = {
    'INVTYPE_HEAD', 'INVTYPE_NECK', 'INVTYPE_SHOULDER', 'INVTYPE_BODY', 'INVTYPE_CHEST', 'INVTYPE_WAIST',
    'INVTYPE_LEGS', 'INVTYPE_FEET', 'INVTYPE_WRIST', 'INVTYPE_HAND', 'INVTYPE_FINGER', 'INVTYPE_TRINKET',
    'INVTYPE_WEAPON', 'INVTYPE_SHIELD', 'INVTYPE_RANGED', 'INVTYPE_CLOAK', 'INVTYPE_2HWEAPON', 'INVTYPE_BAG',
    'INVTYPE_TABARD', 'INVTYPE_ROBE', 'INVTYPE_WEAPONMAINHAND', 'INVTYPE_WEAPONOFFHAND', 'INVTYPE_HOLDABLE',
    'INVTYPE_AMMO', 'INVTYPE_THROWN', 'INVTYPE_RANGEDRIGHT', 'INVTYPE_QUIVER', 'INVTYPE_RELIC',
}

local objetos
local function Cargar()
    objetos = {}
    local id = 0
    for r in (Datos.OBJETOS or ''):gmatch('[^,]+') do
        local n = #r
        id = id + tonumber(r:sub(1, n - 3), 36)
        -- clase, subclase y ranura en un solo número
        objetos[id] = tonumber(r:sub(n - 2), 36)
    end
    Datos.OBJETOS = nil -- ya no hace falta el texto
end

function Datos.Objeto(id)
    id = tonumber(id)
    if not id then return end
    if not objetos then Cargar() end
    local v = objetos[id]
    if not v then return end
    return math.floor(v / 1296), math.floor(v / 36) % 36, v % 36
end

function Datos.NumObjetos()
    if not objetos then Cargar() end
    local n = 0
    for _ in pairs(objetos) do n = n + 1 end
    return n
end

local oficios = {}
local function Conjunto(texto)
    local t = {}
    for x in (texto or ''):gmatch('[^,]+') do t[tonumber(x, 36)] = true end
    return t
end

function Datos.Oficio(clave)
    if oficios[clave] == nil then
        local o = Datos.OFICIOS and Datos.OFICIOS[clave]
        oficios[clave] = o and { fabrica = Conjunto(o.fabrica), usa = Conjunto(o.usa) } or false
    end
    return oficios[clave] or nil
end
