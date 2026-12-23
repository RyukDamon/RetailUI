-- Lo que entiende el buscador de la mochila y del banco:
--  * texto: nombre, tipo o subtipo del objeto, o una profesión (Oficios.lua);
--  * «profesión»: lo que sirve para cualquier profesión;
--  * una casilla del personaje (anillo o dedo, capa o espalda...), «arma» o «armadura»;
--  * «conjunto»: lo de algún conjunto; «conjunto tanque», solo lo del que se llame así;
--  * «boe» (se liga al equiparlo y aún no lo está), «boa» (de la cuenta) y «ligado»;
--  * se combinan: «a, b» es a o b; «a & b», las dos cosas; «!a», lo que no es a.
--    La «&» se resuelve antes que la coma.
-- Se puede quitar este archivo: el buscador se queda con el texto y las profesiones.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Filtro = {}
DF.BolsasFiltro = Filtro

local function Normal(texto)
    if DF.Oficios then return DF.Oficios.Normal(texto) end
    return (texto or ''):lower()
end

local function Recortar(t) return (t:gsub('^%s+', ''):gsub('%s+$', '')) end

-----------------------------------
-- Casillas del personaje

local function Tipos(...)
    local t = {}
    for i = 1, select('#', ...) do t['INVTYPE_' .. select(i, ...)] = true end
    return t
end

-- El orden decide lo que gana mientras se escribe («pie» es pies antes que piernas)
local CASILLAS = {
    { { 'cabeza', 'yelmo', 'casco' }, Tipos('HEAD') },
    { { 'cuello', 'collar' }, Tipos('NECK') },
    { { 'hombros', 'hombro', 'hombreras' }, Tipos('SHOULDER') },
    { { 'capa', 'espalda' }, Tipos('CLOAK') },
    { { 'pecho', 'torso' }, Tipos('CHEST', 'ROBE') },
    { { 'camisa' }, Tipos('BODY') },
    { { 'tabardo' }, Tipos('TABARD') },
    { { 'brazal', 'brazales', 'muneca', 'munecas' }, Tipos('WRIST') },
    { { 'manos', 'guantes', 'guante' }, Tipos('HAND') },
    { { 'cintura', 'cinturon' }, Tipos('WAIST') },
    { { 'pies', 'botas', 'bota' }, Tipos('FEET') },
    { { 'piernas', 'pantalones', 'pantalon' }, Tipos('LEGS') },
    { { 'anillo', 'anillos', 'dedo' }, Tipos('FINGER') },
    { { 'abalorio', 'abalorios' }, Tipos('TRINKET') },
    { { 'arma', 'armas' }, Tipos('WEAPON', '2HWEAPON', 'WEAPONMAINHAND', 'WEAPONOFFHAND', 'RANGED', 'RANGEDRIGHT', 'THROWN') },
    { { 'armadura', 'armaduras' }, Tipos('HEAD', 'SHOULDER', 'CHEST', 'ROBE', 'WAIST', 'LEGS', 'FEET', 'WRIST', 'HAND', 'CLOAK', 'SHIELD') },
    { { 'escudo', 'escudos' }, Tipos('SHIELD') },
    { { 'mano izquierda' }, Tipos('HOLDABLE', 'SHIELD', 'WEAPONOFFHAND') },
    { { 'una mano' }, Tipos('WEAPON', 'WEAPONMAINHAND', 'WEAPONOFFHAND') },
    { { 'dos manos' }, Tipos('2HWEAPON') },
    { { 'distancia' }, Tipos('RANGED', 'RANGEDRIGHT', 'THROWN') },
    { { 'reliquia', 'reliquias' }, Tipos('RELIC') },
}

-- La casilla que se nombra: entera, o por su principio (al menos 3 letras)
local function Casilla(t)
    local porPrincipio
    for _, c in ipairs(CASILLAS) do
        for _, n in ipairs(c[1]) do
            if n == t then return c[2] end
            if not porPrincipio and #t >= 3 and n:sub(1, #t) == t then porPrincipio = c[2] end
        end
    end
    return porPrincipio
end

-----------------------------------
-- Conjuntos: los guardados en el personaje y los de equipo del juego (los de rango)

local nombres = {} -- [idObjeto] = nombre de su conjunto del juego, o false
local lector

-- El juego no da el conjunto de un objeto: hay que leerlo de su ficha, «Nombre (2/5)»
local function ConjuntoDelJuego(enlace, id)
    if nombres[id] ~= nil then return nombres[id] end
    if not lector then
        lector = CreateFrame('GameTooltip', 'DFFiltroFicha', nil, 'GameTooltipTemplate')
    end
    lector:SetOwner(UIParent, 'ANCHOR_NONE')
    lector:ClearLines()
    lector:SetHyperlink(enlace)
    local hallado = false
    for i = 1, lector:NumLines() or 0 do
        local linea = _G['DFFiltroFichaTextLeft' .. i]
        local nombre = linea and (linea:GetText() or ''):match('^(.-) %(%d+/%d+%)$')
        if nombre then
            hallado = Normal(nombre)
            break
        end
    end
    nombres[id] = hallado
    return hallado
end

-- buscado: parte del nombre del conjunto, o '' para cualquiera
local function EnConjunto(enlace, buscado)
    local id = tonumber(enlace:match('item:(%d+)'))
    local casilla = select(9, GetItemInfo(enlace))
    if not id or not casilla or casilla == '' then return false end
    for i = 1, GetNumEquipmentSets and GetNumEquipmentSets() or 0 do
        local nombre = GetEquipmentSetInfo(i)
        if nombre and Normal(nombre):find(buscado, 1, true) then
            for _, pieza in pairs(GetEquipmentSetItemIDs(nombre) or {}) do
                if pieza == id then return true end
            end
        end
    end
    local suyo = ConjuntoDelJuego(enlace, id)
    return suyo and suyo:find(buscado, 1, true) and true or false
end

-- Si el término pide conjuntos, devuelve el nombre buscado ('' si es cualquiera)
local function PideConjunto(t)
    local resto = t:match('^conjuntos?%s+(.+)$')
    if resto then return resto end
    if #t >= 4 and ('conjuntos'):sub(1, #t) == t then return '' end
end

-----------------------------------
-- Un término suelto y la expresión entera

local PROFESIONES = { 'sastreria', 'peleteria', 'herreria', 'ingenieria', 'joyeria', 'alquimia', 'inscripcion',
    'encantamiento', 'mineria', 'herboristeria', 'desuello', 'cocina', 'primeros auxilios', 'pesca' }

-- Cómo está ligado: lo dice la ficha de cada objeto de la bolsa, no su enlace
local LIGADURAS = { boe = 'boe', boa = 'cuenta', ['ligado a la cuenta'] = 'cuenta', ligado = 'ligado', ligados = 'ligado' }

local function Termino(enlace, t, ligadura)
    if LIGADURAS[t] then return ligadura == LIGADURAS[t] end
    local conjunto = PideConjunto(t)
    if conjunto then return EnConjunto(enlace, conjunto) end
    local nombre, _, _, _, _, tipo, subtipo, _, casilla = GetItemInfo(enlace)
    local tipos = Casilla(t)
    if tipos then return tipos[casilla or ''] == true end
    local Oficios = DF.Oficios
    if Oficios and #t >= 4 and ('profesiones'):sub(1, #t) == t then
        for _, p in ipairs(PROFESIONES) do
            if Oficios.Coincide(enlace, p) then return true end
        end
        return false
    end
    for _, s in pairs({ nombre, tipo, subtipo }) do
        if Normal(s):find(t, 1, true) then return true end
    end
    return Oficios and Oficios.Coincide(enlace, t) and true or false
end

-- ¿El objeto cumple lo escrito? Los trozos a medio escribir («cocina,», «!») no cuentan
function Filtro.Coincide(enlace, texto, ligadura)
    local hayAlgo = false
    for grupo in Normal(texto):gmatch('[^,]+') do
        local terminos, cumple = 0, true
        for trozo in grupo:gmatch('[^&]+') do
            local t, niega = Recortar(trozo), false
            while t:sub(1, 1) == '!' do
                t, niega = Recortar(t:sub(2)), not niega
            end
            if t ~= '' then
                terminos = terminos + 1
                if cumple and Termino(enlace, t, ligadura) == niega then cumple = false end
            end
        end
        if terminos > 0 then
            hayAlgo = true
            if cumple then return true end
        end
    end
    return not hayAlgo
end

-- Ayuda al pasar el ratón por el buscador
function Filtro.Ayuda(ficha)
    ficha:SetText('Buscador', 1, 0.82, 0)
    ficha:AddLine('Nombre o tipo del objeto, o una profesión.', 1, 1, 1)
    ficha:AddDoubleLine('profesión', 'sirve para alguna', 1, 1, 1, 0.7, 0.7, 0.7)
    ficha:AddDoubleLine('anillo, capa, pecho...', 'lo de esa casilla', 1, 1, 1, 0.7, 0.7, 0.7)
    ficha:AddDoubleLine('arma, armadura', '', 1, 1, 1, 0.7, 0.7, 0.7)
    ficha:AddDoubleLine('boe, boa, ligado', 'cómo está ligado', 1, 1, 1, 0.7, 0.7, 0.7)
    ficha:AddDoubleLine('conjunto, conjunto tanque', 'de un conjunto', 1, 1, 1, 0.7, 0.7, 0.7)
    ficha:AddDoubleLine('cocina, pesca', 'una u otra', 1, 1, 1, 0.7, 0.7, 0.7)
    ficha:AddDoubleLine('armadura & conjunto', 'las dos cosas', 1, 1, 1, 0.7, 0.7, 0.7)
    ficha:AddDoubleLine('!cocina', 'todo menos eso', 1, 1, 1, 0.7, 0.7, 0.7)
end
