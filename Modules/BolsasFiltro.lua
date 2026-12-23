-- Lo que entiende el buscador de la mochila y del banco:
--  * texto: nombre, tipo o subtipo del objeto, o una profesión (Oficios.lua);
--  * «profesión»: lo que sirve para cualquier profesión;
--  * una casilla del personaje (anillo o dedo, capa o espalda...), «arma» o «armadura»;
--  * «conjunto»: lo de algún conjunto; «conjunto tanque», solo lo del que se llame así;
--  * «boe» (se liga al equiparlo y aún no lo está), «boa» (de la cuenta) y «ligado»;
--  * nivel de objeto: «264», «ilvl 80», «>=251», «200-232»;
--  * «heroico», «tier» (piezas y sus fichas) y la calidad («épico», «raro», «gris»...);
--  * consumibles (poción, frasco, elixir, comida, venda, pergamino), gemas, glifos,
--    munición, flechas, balas, monturas, mascotas, recetas, llaves y misión;
--  * «mejora» (lo que se pone a otro objeto) y «mejora piernas», «encantamientos capa»...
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

local fichas = {} -- [idObjeto] = renglones de su ficha
local lector

-- El juego no dice el conjunto de un objeto, si es heroico ni qué hace: hay que
-- leerlo de su ficha
local function Ficha(enlace, id)
    if fichas[id] then return fichas[id] end
    if not lector then
        lector = CreateFrame('GameTooltip', 'DFFiltroFicha', nil, 'GameTooltipTemplate')
    end
    local l = {}
    if not lector.SetHyperlink then return l end
    lector:SetOwner(UIParent, 'ANCHOR_NONE')
    lector:ClearLines()
    lector:SetHyperlink(enlace)
    for i = 1, lector:NumLines() or 0 do
        local linea = _G['DFFiltroFichaTextLeft' .. i]
        local texto = linea and linea:GetText()
        if texto then l[#l + 1] = texto end
    end
    if #l > 0 and GetItemInfo(enlace) then fichas[id] = l end
    return l
end

local function Id(enlace) return tonumber(enlace:match('item:(%d+)')) end

-- El conjunto del juego al que pertenece, de su renglón «Nombre (2/5)»
local function ConjuntoDelJuego(enlace, id)
    for _, linea in ipairs(Ficha(enlace, id)) do
        local nombre = linea:match('^(.-) %(%d+/%d+%)$')
        if nombre then return Normal(nombre) end
    end
    return false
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
-- Nivel de objeto, heroico, tier y categorías

local function EsHeroico(enlace)
    local buscado = Normal(ITEM_HEROIC or 'Heroico')
    for _, linea in ipairs(Ficha(enlace, Id(enlace))) do
        if Normal(linea) == buscado then return true end
    end
    return false
end

-- Piezas de tier (de un conjunto y solo para una clase) y las fichas que las dan
local DE_TIER = Tipos('HEAD', 'SHOULDER', 'CHEST', 'ROBE', 'HAND', 'LEGS')

local function EsTier(enlace)
    local _, _, calidad, _, _, _, _, _, casilla = GetItemInfo(enlace)
    local id = Id(enlace)
    casilla = casilla or ''
    local prefijo = Normal((ITEM_CLASSES_ALLOWED or 'Clases: %s'):match('^(.-)%%') or 'Clases: ')
    local deClase = false
    for _, linea in ipairs(Ficha(enlace, id)) do
        if Normal(linea):sub(1, #prefijo) == prefijo then deClase = true break end
    end
    if not deClase then return false end
    if casilla == '' then
        local clase = DF.Datos and DF.Datos.Objeto and DF.Datos.Objeto(id)
        return calidad == 4 and (not clase or clase == 15)
    end
    local conjunto = DE_TIER[casilla] and ConjuntoDelJuego(enlace, id)
    return conjunto and not conjunto:find('gladiador', 1, true) and true or false
end

-- Lo escrito como nivel: devuelve el mínimo y el máximo que valen
local function Niveles(t)
    local a, b = t:match('^(%d%d%d)%s*%-%s*(%d%d%d)$')
    if a then return tonumber(a), tonumber(b) end
    local resto = t:match('^ilvl%s*(.+)$') or t:match('^nivel%s*(.+)$')
    local signo, n = (resto or t):match('^([<>]?=?)%s*(%d+)$')
    -- Un número suelto de menos de tres cifras sigue siendo texto
    if not n or (not resto and signo == '' and #n < 3) then return end
    n = tonumber(n)
    if signo == '>' then return n + 1, 9999 end
    if signo == '>=' then return n, 9999 end
    if signo == '<' then return 1, n - 1 end
    if signo == '<=' then return 1, n end
    return n, n
end

local CALIDADES = { gris = 0, chatarra = 0, comun = 1, ['poco comun'] = 2, raro = 3, epico = 4, legendario = 5,
    ['reliquia de familia'] = 7 }

-- { clase, subclase } de la base de objetos del addon
local CATEGORIAS = {}
local function Categoria(clase, subclase, ...)
    for i = 1, select('#', ...) do CATEGORIAS[select(i, ...)] = { clase, subclase } end
end
Categoria(0, nil, 'consumible', 'consumibles')
Categoria(0, 1, 'pocion', 'pociones', 'posion', 'posiones')
Categoria(0, 2, 'elixir', 'elixires')
Categoria(0, 3, 'frasco', 'frascos')
Categoria(0, 4, 'pergamino', 'pergaminos')
Categoria(0, 5, 'comida', 'comidas')
Categoria(0, 6, 'mejora', 'mejoras', 'encantamientos')
Categoria(0, 7, 'venda', 'vendas')
Categoria(3, nil, 'gema', 'gemas')
Categoria(16, nil, 'glifo', 'glifos')
Categoria(6, nil, 'municion', 'municiones')
Categoria(6, 2, 'flecha', 'flechas')
Categoria(6, 3, 'bala', 'balas')
Categoria(9, nil, 'receta', 'recetas')
Categoria(12, nil, 'mision')
Categoria(13, nil, 'llave', 'llaves')
Categoria(15, 2, 'mascota', 'mascotas')
Categoria(15, 5, 'montura', 'monturas')

-- «mejora piernas», «encantamientos de capa»: mejoras cuya ficha nombra esa parte
local function MejoraDe(t)
    local parte = t:match('^mejoras?%s+(.+)$') or t:match('^encantamientos?%s+(.+)$')
    if not parte then return end
    parte = parte:gsub('^de%s+', '')
    for _, c in ipairs(CASILLAS) do
        for _, n in ipairs(c[1]) do
            if n == parte then return c[1] end
        end
    end
end

local function EnMejora(enlace, palabras)
    local id = Id(enlace)
    local clase, subclase
    if DF.Datos and DF.Datos.Objeto then clase, subclase = DF.Datos.Objeto(id) end
    if clase and not (clase == 0 and subclase == 6) then return false end
    for _, linea in ipairs(Ficha(enlace, id)) do
        local texto = ' ' .. Normal(linea) .. ' '
        for _, n in ipairs(palabras) do
            if texto:find('[^%a]' .. n:gsub('s$', '') .. 'e?s?[^%a]') then return true end
        end
    end
    return false
end

-----------------------------------
-- Un término suelto y la expresión entera

local PROFESIONES = { 'sastreria', 'peleteria', 'herreria', 'ingenieria', 'joyeria', 'alquimia', 'inscripcion',
    'encantamiento', 'mineria', 'herboristeria', 'desuello', 'cocina', 'primeros auxilios', 'pesca' }

-- Cómo está ligado: lo dice la ficha de cada objeto de la bolsa, no su enlace
local LIGADURAS = { boe = 'boe', boa = 'cuenta', ['ligado a la cuenta'] = 'cuenta', ligado = 'ligado', ligados = 'ligado' }

local function Termino(enlace, t, ligadura)
    t = t:gsub('^posion', 'pocion') -- se escribe mucho así
    if LIGADURAS[t] then return ligadura == LIGADURAS[t] end
    local conjunto = PideConjunto(t)
    if conjunto then return EnConjunto(enlace, conjunto) end
    local nombre, _, calidad, nivel, _, tipo, subtipo, _, casilla = GetItemInfo(enlace)
    local desde, hasta = Niveles(t)
    if desde then -- solo lo que se equipa: en lo demás el nivel no dice nada
        return (casilla or '') ~= '' and casilla ~= 'INVTYPE_BAG' and nivel >= desde and nivel <= hasta
    end
    if CALIDADES[t] then return calidad == CALIDADES[t] end
    if t == 'heroico' or t == 'heroicos' then return EsHeroico(enlace) end
    if t == 'tier' then return EsTier(enlace) end
    local mejora = MejoraDe(t)
    if mejora then return EnMejora(enlace, mejora) end
    local categoria = CATEGORIAS[t]
    if categoria and DF.Datos and DF.Datos.Objeto then
        local clase, subclase = DF.Datos.Objeto(Id(enlace))
        -- Si la base no lo conoce (propio del servidor), se busca por el texto
        if clase then return clase == categoria[1] and (not categoria[2] or subclase == categoria[2]) end
    end
    local tipos = Casilla(t)
    if tipos then return tipos[casilla or ''] == true end
    local Oficios = DF.Oficios
    if Oficios and #t >= 4 and ('profesiones'):sub(1, #t) == t then
        for _, p in ipairs(PROFESIONES) do
            if Oficios.Coincide(enlace, p) then return true end
        end
        return false
    end
    -- En plural también («hebillas», «festines»)
    local formas = { t }
    if #t >= 5 then
        if t:sub(-1) == 's' then formas[#formas + 1] = t:sub(1, -2) end
        if t:sub(-2) == 'es' then formas[#formas + 1] = t:sub(1, -3) end
    end
    for _, s in pairs({ nombre, tipo, subtipo }) do
        for _, forma in ipairs(formas) do
            if Normal(s):find(forma, 1, true) then return true end
        end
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
    ficha:AddDoubleLine('264, >=251, 200-232', 'nivel de objeto', 1, 1, 1, 0.7, 0.7, 0.7)
    ficha:AddDoubleLine('épico, raro, gris', 'calidad', 1, 1, 1, 0.7, 0.7, 0.7)
    ficha:AddDoubleLine('heroico, tier', '', 1, 1, 1, 0.7, 0.7, 0.7)
    ficha:AddDoubleLine('poción, frasco, comida, gema', 'consumibles y gemas', 1, 1, 1, 0.7, 0.7, 0.7)
    ficha:AddDoubleLine('mejora, mejora piernas', 'para otro objeto', 1, 1, 1, 0.7, 0.7, 0.7)
    ficha:AddDoubleLine('flecha, montura, mascota', '', 1, 1, 1, 0.7, 0.7, 0.7)
    ficha:AddDoubleLine('boe, boa, ligado', 'cómo está ligado', 1, 1, 1, 0.7, 0.7, 0.7)
    ficha:AddDoubleLine('conjunto, conjunto tanque', 'de un conjunto', 1, 1, 1, 0.7, 0.7, 0.7)
    ficha:AddDoubleLine('cocina, pesca', 'una u otra', 1, 1, 1, 0.7, 0.7, 0.7)
    ficha:AddDoubleLine('armadura & conjunto', 'las dos cosas', 1, 1, 1, 0.7, 0.7, 0.7)
    ficha:AddDoubleLine('!cocina', 'todo menos eso', 1, 1, 1, 0.7, 0.7, 0.7)
end
