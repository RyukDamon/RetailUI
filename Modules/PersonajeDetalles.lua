-- Detalles de cada pieza para la vista 3 de Personaje (Personaje.lua): si es heroica, el
-- texto de su encantamiento y lo que dan sus gemas, leídos de la descripción del objeto.
-- El encantamiento sale de comparar la descripción con y sin él (la línea que sobra).
-- Se puede quitar: la vista 3 muestra entonces solo si falta encantamiento o gemas.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Personaje = DF.Personaje
if not Personaje then return end

local Detalles = {}
DF.PersonajeDetalles = Detalles

local COLOR_HUECO = { Red = 'roja', Yellow = 'amarilla', Blue = 'azul', Meta = 'meta', Prismatic = 'prismática' }

-- Color del texto de cada gema según su tipo (el subtipo del objeto, en español o inglés);
-- azules y moradas en tonos pastel claros para que se lean sobre el fondo oscuro
local COLOR_GEMA = {
    rojo = 'ff6464', red = 'ff6464',
    amarillo = 'ffe060', yellow = 'ffe060',
    azul = '9ccfff', blue = '9ccfff',
    morado = 'd8b0ff', purple = 'd8b0ff',
    verde = '8ee88e', green = '8ee88e',
    naranja = 'ffad5c', orange = 'ffad5c',
    meta = 'e8e8e8', ['prismático'] = 'ffffff', prismatic = 'ffffff', centelleante = 'ffffff', simple = 'ffffff',
}
local COLOR_RANURA = { Red = 'rojo', Yellow = 'amarillo', Blue = 'azul', Meta = 'meta', Prismatic = 'prismático' }
function Detalles.ColorGema(tipo)
    return COLOR_GEMA[string.lower(tipo or '')] or 'ffffff'
end

-- Nombres cortos de las estadísticas para que quepan en la ficha (de más largo a más corto)
local CORTOS = {
    { 'índice de penetración de armadura', 'Arpen' },
    { 'índice penetración de armadura', 'Arpen' }, -- así, sin «de», viene alguna gema
    { 'penetración de armadura', 'Arpen' },
    { 'penetración de hechizos', 'SPen' },
    { 'penetración del hechizo', 'SPen' },
    { 'penetración de hechizo', 'SPen' },
    { 'índice de golpe crítico', 'crítico' },
    { 'índice de golpe', 'golpe' },
    { 'poder con hechizos', 'hechizo' },
    { 'todas las estadísticas', 'estadísticas' },
    { 'índice de celeridad', 'celeridad' },
    { 'índice de pericia', 'pericia' },
    { 'índice de defensa', 'defensa' },
    { 'índice de esquivar', 'esquivar' },
    { 'índice esquivar', 'esquivar' },
    { 'índice de esquiva', 'esquiva' },
    { 'índice de parada', 'parada' },
    { 'índice de bloqueo', 'bloqueo' },
    { 'índice de temple', 'temple' },
    { 'poder de ataque', 'ataque' },
    { 'maná cada 5 segundos', 'MP5' },
    { 'maná cada 5 s', 'MP5' },
    { 'maná cada 5 seg%.', 'MP5' },
}
-- Efectos largos (casi todos de las gemas meta). Son patrones: (%d+) es el número
local FRASES = {
    { '(%d+%%) de daño crítico aumentado', '%1 daño crítico' },
    { '(%d+%%) daño crítico aumentado', '%1 daño crítico' },
    { 'aumento mín%. de velocidad de carrera', 'velocidad' },
    { 'reducción de duración de efectos de frenado y raíces u?n? ?(%d+%%)', '-%1 frenado y raíces' },
    { 'reduce la duración de efectos de frenado y raíces en un (%d+%%)', '-%1 frenado y raíces' },
    { 'reducción de duración de (%a+) un (%d+%%)', '-%2 %1' },
    { '(%d+%%) amenaza reducida', '-%1 amenaza' },
    { 'aumenta (%d+%%) de valor de armadura de objetos', '+%1 armadura' },
    { 'daño con hechizos recibido reducido un (%d+%%)', '-%1 daño mágico' },
    { '(%d+%%) reflejo de hechizos', '%1 reflejo' },
    { '(%d+%%) refracción de hechizos', '%1 reflejo' },
    { '(%d+%%) más de efecto de sanación crítica', '%1 sanación crítica' },
    { 'valor de bloqueo de escudo', 'bloqueo' },
    { 'prob%. de restaurar maná al lanzar hechizo', 'prob. de maná' },
    { 'prob%. de restaurar la salud con golpe', 'prob. de salud' },
    { '(%d+%%) resistencia al aturdimiento', '%1 resistir aturdir' },
    { 'a veces sana con tus golpes críticos', 'sana con críticos' },
    { 'Probabilidad de aumentar la velocidad de ataque cuerpo a cuerpo y a distancia', 'prob. vel. de ataque' },
    { 'Probabilidad de aumentar la velocidad de lanzamiento de hechizos', 'prob. vel. de hechizos' },
    { 'resistencia a todo', 'resistencias' },
}
local function Mayuscula(s) return s:sub(1, 1):upper() .. s:sub(2) end
function Detalles.Resumir(texto)
    if not texto then return texto end
    for _, f in ipairs(FRASES) do texto = texto:gsub(f[1], f[2]) end
    for _, c in ipairs(CORTOS) do
        local largo = c[1]
        texto = texto:gsub(largo, c[2])
        -- Al principio de la línea suele ir con mayúscula (la «í» se cambia a mano: son dos bytes)
        if largo:sub(1, 1):match('%a') then texto = texto:gsub(Mayuscula(largo), c[2])
        elseif largo:find('^í') then texto = texto:gsub('Í' .. largo:sub(3), c[2]) end
    end
    return texto
end

-- Quita los códigos de color que el juego mete dentro del texto (las gemas vienen en blanco
-- así, y ese blanco tapaba el color de la ficha)
function Detalles.Liso(texto)
    return (texto:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', ''):gsub('%s+', ' '):gsub('^ ', ''):gsub(' $', ''))
end

local lector
local function Lineas(enlace)
    local item = enlace and enlace:match('item:[%-%d:]+')
    if not item then return {} end
    if not lector then
        lector = CreateFrame('GameTooltip', 'DFPersonajeLector', nil, 'GameTooltipTemplate')
    end
    -- El dueño se pone en cada lectura: sin él la descripción queda vacía
    lector:SetOwner(WorldFrame or UIParent, 'ANCHOR_NONE')
    lector:ClearLines()
    lector:SetHyperlink(item)
    local r = {}
    for i = 2, (lector:NumLines() or 0) do
        local t = _G['DFPersonajeLectorTextLeft' .. i]
        local texto = t and t:GetText()
        if texto and texto ~= '' then r[#r + 1] = Detalles.Liso(texto) end
    end
    return r
end
Detalles.Lineas = Lineas

-- Lo que da una gema: la primera línea de su descripción que empieza con «+»
local function EfectoGema(enlaceGema, nombre)
    for _, l in ipairs(Detalles.Lineas(enlaceGema)) do
        if l:find('^%+') then return l end
    end
    return nombre
end

-- Color de una gema por lo que da, para cuando el juego aún no tiene sus datos (los pide al
-- servidor): las mezclas de rojo, amarillo y azul dan naranja, morado y verde
local ATRIBUTO = {
    rojo = { 'fuerza', 'agilidad', 'hechizo', 'ataque', 'arpen', 'pericia', 'esquiva', 'parada',
        'strength', 'agility', 'spell power', 'attack power', 'armor penetration', 'expertise', 'dodge', 'parry' },
    amarillo = { 'intelecto', 'crítico', 'golpe', 'celeridad', 'defensa', 'temple',
        'intellect', 'critical', 'hit rating', 'haste', 'defense', 'resilience' },
    azul = { 'aguante', 'espíritu', 'spen', 'mp5', 'stamina', 'spirit', 'spell penetration', 'mana' },
}
function Detalles.TipoPorTexto(texto)
    texto = string.lower(texto or '')
    if texto:find('%%') then return 'meta' end
    local hay = {}
    for color, lista in pairs(ATRIBUTO) do
        for _, a in ipairs(lista) do
            if texto:find(a, 1, true) then hay[color] = true end
        end
    end
    if hay.rojo and hay.amarillo then return 'naranja' end
    if hay.rojo and hay.azul then return 'morado' end
    if hay.amarillo and hay.azul then return 'verde' end
    return hay.rojo and 'rojo' or hay.amarillo and 'amarillo' or hay.azul and 'azul' or 'simple'
end

-- La primera línea que tiene la pieza y que no tiene la misma pieza sin ese dato del enlace
-- (2: encantamiento; 3 a 6: gemas). No necesita nada del servidor aparte de la pieza
local function LineaDe(con, enlace, campo)
    local n = 0
    local sinDato = enlace:gsub('item:[%-%d:]+', function(item)
        return (item:gsub('%-?%d+', function(v)
            n = n + 1
            if n == campo then return '0' end
            return v
        end))
    end, 1)
    local vistas = {}
    for _, l in ipairs(Detalles.Lineas(sinDato)) do vistas[l] = (vistas[l] or 0) + 1 end
    for _, l in ipairs(con) do
        if (vistas[l] or 0) > 0 then vistas[l] = vistas[l] - 1 else return l end
    end
end

local cache = {}

-- { heroico = true|nil, encantamiento = texto|nil, gemas = { { icono, texto, vacia, color } } }
function Detalles.De(hueco, enlace)
    if not enlace then return end
    local clave = hueco .. enlace
    if cache[clave] then return cache[clave] end
    local con = Detalles.Lineas(enlace)
    if #con == 0 then return end -- el objeto aún no está en la caché del juego
    local d = { gemas = {} }
    d.heroico = ITEM_HEROIC and con[1] == ITEM_HEROIC or nil
    -- Encantamiento: la línea que tiene la pieza y no tiene la misma pieza sin encantar
    local campos = { enlace:match('item:(%-?%d+):(%-?%d+):(%-?%d+):(%-?%d+):(%-?%d+):(%-?%d+)') }
    if tonumber(campos[2] or 0) ~= 0 then
        local l = LineaDe(con, enlace, 2)
        d.encantamiento = l and Detalles.Resumir((l:gsub('^[^:]*[Ee]ncantad[oa]: ', ''):gsub('^Enchanted: ', '')))
    end
    -- Gemas puestas y huecos vacíos (en el mismo orden que los cuadritos)
    local k, campo = 0, 2
    for _, m in ipairs(Personaje.Mejoras(hueco, enlace)) do
        if m.tipo == 'gema' then
            if m[2] then
                k = k + 1
                repeat campo = campo + 1 until campo > 6 or tonumber(campos[campo] or 0) ~= 0
                local nombre, enlaceGema
                if GetItemGem then nombre, enlaceGema = GetItemGem(enlace, k) end
                local texto = LineaDe(con, enlace, campo) or enlaceGema and EfectoGema(enlaceGema, nombre) or nombre
                if not texto then d.incompleto = true end
                texto = Detalles.Resumir(texto or 'Gema')
                local tipo = enlaceGema and GetItemInfo and select(7, GetItemInfo(enlaceGema))
                d.gemas[#d.gemas + 1] = { m[1], texto, nil, m.color or Detalles.ColorGema(tipo or Detalles.TipoPorTexto(texto)) }
            else
                local color = m[1]:match('EmptySocket%-(%a+)')
                d.gemas[#d.gemas + 1] = { m[1], 'Ranura ' .. (COLOR_HUECO[color] or '') .. ' vacía', true, Detalles.ColorGema(COLOR_RANURA[color]) }
            end
        end
    end
    -- Incompleto no se guarda: quien lo pidió lo vuelve a mirar al rato
    if not d.incompleto then cache[clave] = d end
    return d
end
