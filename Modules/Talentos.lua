-- Talentos al estilo del juego actual (maqueta del usuario del 12-12): los tres árboles
-- lado a lado con su fondo (el principal, con borde dorado), los glifos a la derecha con
-- lo que hacen, las especializaciones debajo de los árboles, y códigos para compartir,
-- importar y copiar de otros personajes.
--  * Los puntos se ponen en vista previa (clic suma, clic derecho quita) y se
--    confirman con «Aprender».
--  * Los códigos son los de la calculadora de Wowhead (WotLK): se pueden pegar
--    allí o traer de allí. Al importar, los puntos se colocan solos en vista previa.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Talentos = {}
DF.Talentos = Talentos

local PREDETERMINADO = {
    profile = { activado = true, escala = 0.9, posicion = nil },
    global = { personajes = {} },
}
local db, global

local Aviso = DF.Herramientas.Aviso

-- Árboles grandes: ocupan casi todo el alto; debajo, los botones de especialización
local ICONO, PASO_X, PASO_Y = 36, 60, 46
local COLUMNAS, POR_NIVEL = 4, 5
local ANCHO_ARBOL = COLUMNAS * PASO_X + 22
local ARRIBA_ARBOL = 34      -- cabecera del árbol
local ALTO_ARBOL = ARRIBA_ARBOL + 6 + 10 * PASO_Y + ICONO + 12
-- Margen a los lados para que las 4 columnas queden centradas en el árbol
local MARGEN_ARBOL = (ANCHO_ARBOL - (COLUMNAS - 1) * PASO_X - ICONO) / 2
local MAX_PUNTOS_ARBOL = 71
local ARRIBA_VENTANA = 36    -- los árboles y el panel empiezan justo debajo de la barra del título
-- Misma medida que el libro de hechizos abierto (Hechizos.MedidaGrande), como en Retail
local ANCHO_VENTANA, ALTO_VENTANA = 1152, 634

-- Arte de Retail (de New Era UI y de Blizzard): fondo de cada árbol con el personaje
-- de la especialización, y los marcos de los nodos (amarillo, verde, gris)
local ARTE = 'Interface\\AddOns\\RetailUI\\Textures\\Talentos\\'
local FONDOS_RETAIL = {}
for _, n in ipairs({ 'WarriorArms', 'WarriorFury', 'WarriorProtection', 'PaladinHoly', 'PaladinProtection',
    'PaladinCombat', 'HunterBeastMastery', 'HunterMarksmanship', 'HunterSurvival', 'RogueAssassination',
    'RogueCombat', 'RogueSubtlety', 'PriestDiscipline', 'PriestHoly', 'PriestShadow', 'DeathKnightBlood',
    'DeathKnightFrost', 'DeathKnightUnholy', 'ShamanElementalCombat', 'ShamanEnhancement', 'ShamanRestoration',
    'MageArcane', 'MageFire', 'MageFrost', 'WarlockCurses', 'WarlockSummoning', 'WarlockDestruction',
    'DruidBalance', 'DruidFeralCombat', 'DruidRestoration' }) do
    FONDOS_RETAIL[n] = true
end
local NODO = { amarillo = 0, verde = 1, gris = 2 } -- celda del atlas (64 px cada una)
local MARCO_NODO = math.floor(ICONO * 1.25 + 0.5) -- el marco (40 sobre 32) a escala del botón

-- Nombre de la clase en las direcciones de Wowhead
local SLUG = {
    WARRIOR = 'warrior', PALADIN = 'paladin', HUNTER = 'hunter', ROGUE = 'rogue', PRIEST = 'priest',
    DEATHKNIGHT = 'death-knight', SHAMAN = 'shaman', MAGE = 'mage', WARLOCK = 'warlock', DRUID = 'druid',
}
local CLASE_DE_SLUG = {}
for k, v in pairs(SLUG) do CLASE_DE_SLUG[v] = k end

-----------------------------------
-- Datos de los talentos

local grupoVisto -- especialización que se está mirando (1 o 2)

-- Personaje inspeccionado cuyos talentos se están mirando (nil: los tuyos).
-- Mientras se mira a otro, la ventana solo muestra: no se ponen ni se aprenden puntos.
local insp
local function Insp() return insp ~= nil end

-- Talentos guardados de cada inspeccionado (por GUID): al llegar del servidor se copian y desde
-- entonces la ventana los lee de la copia, así no se pierden si se aleja, si cambias de
-- objetivo o si otro addon inspecciona a otro. Las funciones del juego que la ventana usa
-- se cubren aquí: con «inspeccionado» y copia, contestan desde la copia.
local fotos = {}
local API = _G
local function Foto() return insp and insp.foto end
local function Empaquetar(...) return { n = select('#', ...), ... } end
local function Abrir(t) if t then return unpack(t, 1, t.n) end end
local function Juego(nombre, ...)
    local f = API[nombre]
    if f then return f(...) end
end
local function GetNumTalentTabs(i, p)
    if i and Foto() then return #Foto().arboles end
    return Juego('GetNumTalentTabs', i, p)
end
local function GetNumTalents(t, i, p)
    if i and Foto() then local a = Foto().arboles[t]; return a and #a.talentos or 0 end
    return Juego('GetNumTalents', t, i, p)
end
local function GetTalentTabInfo(t, i, p, g)
    if i and Foto() then local a = Foto().arboles[t]; return Abrir(a and a.info) end
    return Juego('GetTalentTabInfo', t, i, p, g)
end
local function GetTalentInfo(t, k, i, p, g)
    if i and Foto() then local a = Foto().arboles[t]; local x = a and a.talentos[k]; return Abrir(x and x.info) end
    return Juego('GetTalentInfo', t, k, i, p, g)
end
local function GetTalentPrereqs(t, k, i, p, g)
    if i and Foto() then local a = Foto().arboles[t]; local x = a and a.talentos[k]; return Abrir(x and x.req) end
    return Juego('GetTalentPrereqs', t, k, i, p, g)
end
local function GetUnspentTalentPoints(i, p, g)
    if i and Foto() then return Foto().libres end
    return Juego('GetUnspentTalentPoints', i, p, g)
end
local function GetActiveTalentGroup(i, p)
    if i and Foto() then return Foto().grupo end
    return Juego('GetActiveTalentGroup', i, p)
end

-- Copia los talentos que acaban de llegar del inspeccionado (nada si no son de su clase)
local function Fotografiar()
    local g = Juego('GetActiveTalentGroup', true) or 1
    local n = Juego('GetNumTalentTabs', true, false) or 0
    if n == 0 then return end
    local f = { grupo = g, arboles = {}, libres = Juego('GetUnspentTalentPoints', true, false, g) or 0 }
    for t = 1, n do
        local a = { info = Empaquetar(Juego('GetTalentTabInfo', t, true, false, g)), talentos = {} }
        for k = 1, (Juego('GetNumTalents', t, true, false) or 0) do
            a.talentos[k] = { info = Empaquetar(Juego('GetTalentInfo', t, k, true, false, g)),
                req = Empaquetar(Juego('GetTalentPrereqs', t, k, true, false, g)) }
        end
        f.arboles[t] = a
    end
    -- El fondo del árbol dice la clase («DeathKnightBlood»): si no es la suya, son de otro
    local fondo = f.arboles[1].info[4]
    local clase = insp and insp.clase and insp.clase:gsub('_', '')
    if type(fondo) == 'string' and clase and not fondo:upper():find('^' .. clase) then return end
    return f
end

-- ¿Sigue siendo el inspeccionado quien está en esa unidad?
local function InspVivo()
    return insp and UnitExists(insp.unidad) and (not insp.guid or UnitGUID(insp.unidad) == insp.guid)
end

local function Grupo()
    if insp then return (GetActiveTalentGroup and GetActiveTalentGroup(true)) or 1 end
    return grupoVisto or (GetActiveTalentGroup and GetActiveTalentGroup()) or 1
end
local function EsActivo()
    if insp then return false end
    return Grupo() == ((GetActiveTalentGroup and GetActiveTalentGroup()) or 1)
end

-- Talentos de un árbol ordenados por nivel y columna (el orden de los códigos)
local function Ordenados(arbol)
    local lista = {}
    for i = 1, GetNumTalents(arbol, Insp(), false) do
        local nombre, _, nivel, columna = GetTalentInfo(arbol, i, Insp(), false, Grupo())
        if nombre then lista[#lista + 1] = { i = i, nivel = nivel, columna = columna } end
    end
    table.sort(lista, function(a, b)
        if a.nivel ~= b.nivel then return a.nivel < b.nivel end
        return a.columna < b.columna
    end)
    return lista
end

-- Rango de un talento; con vista previa incluye los puntos sin confirmar
local function Rango(arbol, i, conVista, grupo)
    local _, _, _, _, rango, maximo, _, _, vista = GetTalentInfo(arbol, i, Insp(), false, grupo or Grupo())
    if conVista and vista then return vista, maximo end
    return rango or 0, maximo or 0
end

local function PuntosArbol(arbol, conVista, grupo)
    local _, _, gastados, _, vista = GetTalentTabInfo(arbol, Insp(), false, grupo or Grupo())
    if conVista and vista then return (gastados or 0) + vista end
    return gastados or 0
end

local function Restantes()
    if insp then return GetUnspentTalentPoints(true, false, Grupo()) or 0, 0 end
    local libres = GetUnspentTalentPoints(false, false, Grupo()) or 0
    local vista = GetGroupPreviewTalentPointsSpent and GetGroupPreviewTalentPointsSpent(false, Grupo()) or 0
    return libres - vista, vista
end

-----------------------------------
-- Códigos (formato de Wowhead)

-- Código de una especialización: «druid/-5522...-2055...»
function Talentos.Codigo(conVista, grupo)
    local partes = {}
    for arbol = 1, GetNumTalentTabs(Insp(), false) do
        local digitos = {}
        local anterior = grupoVisto
        grupoVisto = grupo or grupoVisto
        for _, t in ipairs(Ordenados(arbol)) do digitos[#digitos + 1] = tostring(Rango(arbol, t.i, conVista, grupo)) end
        grupoVisto = anterior
        partes[arbol] = (table.concat(digitos):gsub('0+$', ''))
    end
    local clase = insp and insp.clase or select(2, UnitClass('player'))
    -- Sin guiones al final (árboles vacíos), como Wowhead
    return (SLUG[clase] or 'clase') .. '/' .. (table.concat(partes, '-'):gsub('%-+$', ''))
end

function Talentos.Enlace(conVista, grupo)
    return 'https://www.wowhead.com/wotlk/talent-calc/' .. Talentos.Codigo(conVista, grupo)
end

-- Lee un código: dirección de Wowhead, «clase/a-b-c» o solo «a-b-c». Devuelve clase y árboles
function Talentos.Leer(texto)
    if type(texto) ~= 'string' then return end
    texto = texto:gsub('%s', '')
    local slug, cuerpo = texto:match('talent%-calc/([%a%-]+)/([%d%-]*)')
    if not slug then slug, cuerpo = texto:match('^([%a%-]+)/([%d%-]*)') end
    if not cuerpo then cuerpo = texto:match('^([%d%-]+)$') end
    if not cuerpo or cuerpo == '' then return end
    local clase = slug and CLASE_DE_SLUG[slug:lower()]
    if slug and not clase then return end
    local arboles = {}
    for parte in (cuerpo .. '-'):gmatch('([%d]*)%-') do arboles[#arboles + 1] = parte end
    if #arboles > 3 then return end
    return clase, arboles
end

-- Coloca un código en vista previa. Devuelve true o un texto con el problema
function Talentos.Importar(texto)
    if insp then return 'primero vuelve a tus talentos (botón «Mis talentos»).' end
    local clase, arboles = Talentos.Leer(texto)
    if not arboles then return 'el código no es válido.' end
    local _, miClase = UnitClass('player')
    if clase and clase ~= miClase then return 'ese código es de otra clase.' end
    if not EsActivo() then return 'solo se pueden poner talentos en la especialización activa.' end
    if ResetGroupPreviewTalentPoints then ResetGroupPreviewTalentPoints(false, Grupo()) end
    -- Lo que hay que agregar a cada talento (sin poder quitar lo ya aprendido)
    local cambios, necesarios = {}, 0
    for arbol = 1, GetNumTalentTabs(Insp(), false) do
        local digitos = arboles[arbol] or ''
        for n, t in ipairs(Ordenados(arbol)) do
            local quiere = tonumber(digitos:sub(n, n)) or 0
            local tiene, maximo = Rango(arbol, t.i, false)
            if quiere > maximo then return 'el código no corresponde a estos talentos.' end
            if quiere < tiene then
                return 'ya tienes aprendidos talentos distintos. Reinícialos con un instructor de tu clase y vuelve a importar.'
            end
            if quiere > tiene then
                cambios[#cambios + 1] = { arbol, t.i, quiere - tiene }
                necesarios = necesarios + quiere - tiene
            end
        end
    end
    local libres = GetUnspentTalentPoints(false, false, Grupo()) or 0
    if necesarios > libres then
        return 'ese código necesita ' .. necesarios .. ' puntos y tienes ' .. libres .. ' libres.'
    end
    -- Árbol por árbol y de arriba abajo: así se cumplen los requisitos de cada nivel
    for _, c in ipairs(cambios) do AddPreviewTalentPoints(c[1], c[2], c[3], false, Grupo()) end
    return true
end

-- Nombre de una especialización: la rama con más puntos («Protección»)
function Talentos.NombreEsp(g)
    local mejor, nombre = 0, nil
    for arbol = 1, (GetNumTalentTabs and GetNumTalentTabs(Insp(), false) or 3) do
        local n = PuntosArbol(arbol, false, g)
        if n > mejor then mejor, nombre = n, (GetTalentTabInfo(arbol, Insp(), false, g)) end
    end
    return nombre or ('Especialización ' .. g)
end

-- Guarda los códigos de este personaje para poder copiarlos desde otros
local function Guardar()
    -- Mirando a otro personaje, las consultas devuelven sus talentos: no se guarda nada
    if insp or not global or not GetNumTalentTabs then return end
    local clave = (GetRealmName() or '?') .. ' - ' .. (UnitName('player') or '?')
    local p = global.personajes[clave] or {}
    global.personajes[clave] = p
    p.nombre, p.reino = UnitName('player'), GetRealmName()
    p.clase = select(2, UnitClass('player'))
    p.codigos, p.reparto = {}, {}
    for g = 1, (GetNumTalentGroups and GetNumTalentGroups(false, false) or 1) do
        p.codigos[g] = Talentos.Codigo(false, g)
        local r = {}
        for arbol = 1, GetNumTalentTabs(Insp(), false) do r[arbol] = PuntosArbol(arbol, false, g) end
        p.reparto[g] = table.concat(r, '/')
    end
end
Talentos.Guardar = Guardar

-----------------------------------
-- Ventana

local ventana

-- Dos ventanas con el mismo dibujo: la tuya y la del inspeccionado, que se abre aparte. Lo que
-- cambia de una a otra es ventana, insp y grupoVisto. Todo corre en la tuya, salvo lo que pasa
-- por EnInspeccion y los botones de la otra ventana (Envolver los pasa solos por ahí).
local enInspeccion = false
local guardado = { propia = {}, inspeccion = {} }
local function Nom(nombre) return enInspeccion and nombre .. 'Insp' or nombre end
local Envolver

local function Cambiarse(si)
    local de, a = guardado[enInspeccion and 'inspeccion' or 'propia'], guardado[si and 'inspeccion' or 'propia']
    de.ventana, de.insp, de.grupoVisto = ventana, insp, grupoVisto
    ventana, insp, grupoVisto = a.ventana, a.insp, a.grupoVisto
    enInspeccion = si
end

local function En(si, fn, ...)
    if enInspeccion == si then return fn(...) end
    Cambiarse(si)
    local bien, r = pcall(fn, ...)
    if si and ventana then pcall(Envolver, ventana) end
    Cambiarse(not si)
    if not bien then error(r, 0) end
    return r
end
function Talentos.EnInspeccion(fn, ...) return En(true, fn, ...) end
function Talentos.EnPropia(fn, ...) return En(false, fn, ...) end
function Talentos.EsInspeccion() return enInspeccion end
-- fn para llamarla más tarde (un menú): correrá en la ventana en la que se está ahora
function Talentos.Atar(fn)
    local si = enInspeccion
    return function(...) return En(si, fn, ...) end
end

-- Los botones de la ventana del inspeccionado (y los que se van creando dentro) corren en ella
local GUIONES = { 'OnClick', 'OnEnter', 'OnLeave', 'OnShow', 'OnHide', 'OnDragStop' }
local envueltos = setmetatable({}, { __mode = 'k' })
function Envolver(f)
    if not envueltos[f] then
        envueltos[f] = true
        for _, n in ipairs(GUIONES) do
            local fn = f:HasScript(n) and f:GetScript(n)
            if fn then f:SetScript(n, function(...) return En(true, fn, ...) end) end
        end
    end
    for _, hijo in ipairs({ f:GetChildren() }) do Envolver(hijo) end
end

local function ColorClase()
    local clase = insp and insp.clase or select(2, UnitClass('player'))
    return RAID_CLASS_COLORS[clase or ''] or { r = 1, g = 0.82, b = 0 }
end

-- Línea recta (para las flechas de requisitos)
local function Linea(arbol, n)
    arbol.lineas[n] = arbol.lineas[n] or arbol.capaLineas:CreateTexture(nil, 'ARTWORK')
    return arbol.lineas[n]
end

-- Medidas de un árbol: las normales o las de la ventana contraída (TalentosContraida.lua)
local MEDIDA = { ancho = ANCHO_ARBOL, alto = ALTO_ARBOL, pasoX = PASO_X, pasoY = PASO_Y, margen = MARGEN_ARBOL }
function Talentos.MedirArbol(a, ancho, alto)
    if not ancho then
        a.medida = MEDIDA
        a:SetWidth(ANCHO_ARBOL); a:SetHeight(ALTO_ARBOL)
        a:ClearAllPoints()
        a:SetPoint('TOPLEFT', 12 + (a.arbol - 1) * (ANCHO_ARBOL + 8), -ARRIBA_VENTANA)
        a:Show()
        return
    end
    -- Las columnas se separan con el ancho y los once niveles se reparten el alto
    local pasoX = math.min(110, math.floor((ancho - 40 - ICONO) / (COLUMNAS - 1)))
    a.medida = { ancho = ancho, alto = alto, pasoX = pasoX, recorte = true,
        pasoY = math.floor((alto - ARRIBA_ARBOL - 18 - ICONO) / 10),
        margen = (ancho - (COLUMNAS - 1) * pasoX - ICONO) / 2 }
    a:SetWidth(ancho); a:SetHeight(alto)
end

local function Centro(a, nivel, columna)
    local m = a.medida
    return m.margen + (columna - 1) * m.pasoX + ICONO / 2, -(ARRIBA_ARBOL + 6 + (nivel - 1) * m.pasoY + ICONO / 2)
end

local function CrearBotonTalento(a, i)
    local b = CreateFrame('Button', nil, a)
    b:SetWidth(ICONO)
    b:SetHeight(ICONO)
    b:SetFrameLevel(a:GetFrameLevel() + 3)
    b:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    b.icono = b:CreateTexture(nil, 'ARTWORK')
    b.icono:SetPoint('TOPLEFT', 1, -1)
    b.icono:SetPoint('BOTTOMRIGHT', -1, 1)
    -- (30 px: el hueco del marco del nodo)
    -- Marco del nodo de Retail, encima del icono (por dentro es transparente)
    b.nodo = b:CreateTexture(nil, 'OVERLAY')
    b.nodo:SetTexture(ARTE .. 'Nodos')
    b.nodo:SetWidth(MARCO_NODO)
    b.nodo:SetHeight(MARCO_NODO)
    b.nodo:SetPoint('CENTER')
    b.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')
    b.fondoRango = b:CreateTexture(nil, 'OVERLAY')
    b.fondoRango:SetTexture(0, 0, 0, 0.85)
    b.rango = b:CreateFontString(nil, 'OVERLAY', 'NumberFontNormalSmall')
    b.rango:SetPoint('BOTTOMRIGHT', b, 'BOTTOMRIGHT', 5, -4)
    b.fondoRango:SetPoint('TOPLEFT', b.rango, 'TOPLEFT', -2, 1)
    b.fondoRango:SetPoint('BOTTOMRIGHT', b.rango, 'BOTTOMRIGHT', 2, -1)
    b.rango:SetDrawLayer('OVERLAY', 7)
    b:SetScript('OnClick', function(self, boton)
        if not EsActivo() then return end
        local cuanto = boton == 'RightButton' and -1 or 1
        AddPreviewTalentPoints(a.arbol, self.indice, cuanto, false, Grupo())
    end)
    b:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        if Insp() and Foto() and not InspVivo() then
            -- De lejos el juego ya no tiene sus talentos: nombre y rango de la copia
            local nombre, _, _, _, rango, maximo = GetTalentInfo(a.arbol, self.indice, true, false, Grupo())
            GameTooltip:SetText(nombre or '?', 1, 1, 1)
            GameTooltip:AddLine('Rango ' .. (rango or 0) .. '/' .. (maximo or 0), 1, 0.82, 0)
        else
            GameTooltip:SetTalent(a.arbol, self.indice, Insp(), false, Grupo(), true)
        end
        if EsActivo() then
            GameTooltip:AddLine(' ')
            GameTooltip:AddLine('Clic: poner un punto  -  Clic derecho: quitarlo', 0.6, 0.6, 0.6)
        end
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    return b
end

-- Color del marco del nodo: amarillo, verde o gris
local function PonerNodo(b, color)
    local x = NODO[color] * 64
    b.nodo:SetTexCoord(x / 256, (x + 40) / 256, 0, 40 / 64)
end
Talentos.PonerNodo = PonerNodo

local function CrearArbol(v, n)
    local a = CreateFrame('Frame', nil, v)
    a.arbol = n
    Talentos.MedirArbol(a)
    -- Fondo del árbol: las cuatro piezas de la imagen del juego
    a.piezas = {}
    for k, pieza in ipairs({ 'TopLeft', 'TopRight', 'BottomLeft', 'BottomRight' }) do
        local t = a:CreateTexture(nil, 'BACKGROUND')
        a.piezas[pieza] = t
    end
    a.sombra = a:CreateTexture(nil, 'BORDER')
    a.sombra:SetPoint('TOPLEFT', 4, -4)
    a.sombra:SetPoint('BOTTOMRIGHT', -4, 4)
    a.sombra:SetTexture(0, 0, 0, 0.25)
    a.retail = a:CreateTexture(nil, 'BACKGROUND')
    a.retail:SetPoint('TOPLEFT', 4, -4)
    a.retail:SetPoint('BOTTOMRIGHT', -4, 4)
    -- Borde fino de los recuadros de Retail (el de tooltip si no está la herramienta)
    if DF.Herramientas.Borde9 then
        DF.Herramientas.Borde9(a, 'interior')
    else
        a:SetBackdrop({ edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border', edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
        a:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
    end
    -- Cabecera: icono, nombre y puntos
    a.cabeza = a:CreateTexture(nil, 'ARTWORK')
    a.cabeza:SetPoint('TOPLEFT', 4, -4)
    a.cabeza:SetPoint('TOPRIGHT', -4, -4)
    a.cabeza:SetHeight(ARRIBA_ARBOL - 6)
    a.cabeza:SetTexture(0, 0, 0, 0.55)
    a.icono = a:CreateTexture(nil, 'OVERLAY')
    a.icono:SetWidth(22)
    a.icono:SetHeight(22)
    a.icono:SetPoint('TOPLEFT', 9, -8)
    a.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    -- «ARMAS (15)» y debajo «15 puntos invertidos»
    a.nombre = a:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    a.nombre:SetPoint('TOPLEFT', a.icono, 'TOPRIGHT', 6, 1)
    a.sub = a:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
    a.sub:SetPoint('BOTTOMLEFT', a.icono, 'BOTTOMRIGHT', 6, -1)
    -- Borde dorado del árbol principal (el de más puntos)
    a.resalte = CreateFrame('Frame', nil, a)
    a.resalte:SetPoint('TOPLEFT', -3, 3)
    a.resalte:SetPoint('BOTTOMRIGHT', 3, -3)
    a.resalte:SetBackdrop({ edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border', edgeSize = 16 })
    a.resalte:SetBackdropBorderColor(1, 0.8, 0.2, 1)
    -- Capa de las líneas, debajo de los botones
    a.capaLineas = CreateFrame('Frame', nil, a)
    a.capaLineas:SetAllPoints()
    a.capaLineas:SetFrameLevel(a:GetFrameLevel() + 1)
    a.lineas = {}
    a.botones = {}
    -- Restablecer (botón redondo en la cabecera): quita los puntos sin confirmar de este árbol
    a.restablecer = CreateFrame('Button', nil, a)
    a.restablecer:SetWidth(18)
    a.restablecer:SetHeight(18)
    a.restablecer:SetPoint('TOPRIGHT', -9, -10)
    a.restablecer.tex = a.restablecer:CreateTexture(nil, 'ARTWORK')
    a.restablecer.tex:SetAllPoints()
    a.restablecer.tex:SetTexture('Interface\\Buttons\\UI-RefreshButton')
    a.restablecer:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')
    a.puntos = a:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    a.puntos:SetPoint('RIGHT', a.restablecer, 'LEFT', -6, 0)
    a.restablecer:SetScript('OnClick', function()
        if not EsActivo() then return end
        local lista = Ordenados(n)
        for k = #lista, 1, -1 do
            local t = lista[k]
            local vista, _ = Rango(n, t.i, true)
            local real = Rango(n, t.i, false)
            if vista > real then AddPreviewTalentPoints(n, t.i, real - vista, false, Grupo()) end
        end
    end)
    a.restablecer:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_TOP')
        GameTooltip:SetText('Quita los puntos sin aprender de este árbol', 1, 1, 1)
        GameTooltip:AddLine('Los ya aprendidos solo se quitan con un instructor de tu clase.', 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    a.restablecer:SetScript('OnLeave', function() GameTooltip:Hide() end)
    return a
end

-- Fondo del árbol con las piezas de la imagen del juego (256+64 x 256+128)
local function PonerFondo(a, fondo)
    local p = a.piezas
    -- Árboles de las clases: el fondo de Retail de esa especialización
    if fondo and FONDOS_RETAIL[fondo] then
        for _, t in pairs(p) do t:Hide() end
        a.retail:SetTexture(ARTE .. 'Fondos\\' .. fondo)
        -- El dibujo es alto y angosto: en el árbol ancho se ve su parte de arriba, sin deformarlo
        local m = a.medida
        a.retail:SetTexCoord(0, 1, 0, m.recorte and math.min(1, (m.alto - 8) / (m.ancho - 8) * (ANCHO_ARBOL - 8) / (ALTO_ARBOL - 8)) or 1)
        a.retail:Show()
        return
    end
    -- Los demás (las mascotas): el fondo del juego
    a.retail:Hide()
    for _, t in pairs(p) do t:Show() end
    local base = 'Interface\\TalentFrame\\' .. (fondo or '')
    -- La imagen útil mide 300 x 331 (256+44 de ancho, 256+75 de alto)
    local ancho, alto = a.medida.ancho - 8, a.medida.alto - 8
    local izq, arriba = ancho * 256 / 300, alto * 256 / 331
    for _, t in pairs(p) do t:ClearAllPoints() end
    p.TopLeft:SetTexture(base .. '-TopLeft')
    p.TopLeft:SetPoint('TOPLEFT', 4, -4); p.TopLeft:SetWidth(izq); p.TopLeft:SetHeight(arriba)
    p.TopRight:SetTexture(base .. '-TopRight')
    p.TopRight:SetPoint('TOPLEFT', p.TopLeft, 'TOPRIGHT'); p.TopRight:SetWidth(ancho - izq); p.TopRight:SetHeight(arriba)
    p.TopRight:SetTexCoord(0, 44 / 64, 0, 1)
    p.BottomLeft:SetTexture(base .. '-BottomLeft')
    p.BottomLeft:SetPoint('TOPLEFT', p.TopLeft, 'BOTTOMLEFT'); p.BottomLeft:SetWidth(izq); p.BottomLeft:SetHeight(alto - arriba)
    p.BottomLeft:SetTexCoord(0, 1, 0, 75 / 128)
    p.BottomRight:SetTexture(base .. '-BottomRight')
    p.BottomRight:SetPoint('TOPLEFT', p.TopLeft, 'BOTTOMRIGHT'); p.BottomRight:SetWidth(ancho - izq); p.BottomRight:SetHeight(alto - arriba)
    p.BottomRight:SetTexCoord(0, 44 / 64, 0, 75 / 128)
end

local function DibujarArbol(a)
    local n = a.arbol
    local nombre, icono, _, fondo = GetTalentTabInfo(n, Insp(), false, Grupo())
    local enArbol = PuntosArbol(n, true)
    a.icono:SetTexture(icono)
    a.nombre:SetText(string.upper(nombre or ''))
    a.sub:SetText(enArbol == 1 and '1 punto invertido' or (enArbol .. ' puntos invertidos'))
    a.puntos:SetText(enArbol .. ' / ' .. MAX_PUNTOS_ARBOL)
    -- El árbol con más puntos lleva el borde dorado y la cabecera dorada
    local principal = enArbol > 0
    for otro = 1, 3 do
        local p = PuntosArbol(otro, true)
        if otro ~= n and (p > enArbol or (p == enArbol and otro < n)) then principal = false end
    end
    if principal then
        a.resalte:Show()
        a.cabeza:SetTexture(0.35, 0.25, 0.02, 0.75)
        a.nombre:SetTextColor(1, 0.82, 0)
    else
        a.resalte:Hide()
        a.cabeza:SetTexture(0, 0, 0, 0.55)
        a.nombre:SetTextColor(1, 1, 1)
    end
    PonerFondo(a, fondo)
    local restantes = Restantes()
    local activo = EsActivo()
    local usadas = 0
    local porPosicion = {}
    for i = 1, GetNumTalents(n, Insp(), false) do
        local nom, tex, nivel, columna, rango, maximo, _, _, vista, cumpleVista = GetTalentInfo(n, i, Insp(), false, Grupo())
        local b = a.botones[i] or CrearBotonTalento(a, i)
        a.botones[i] = b
        if nom then
            b.indice = i
            porPosicion[nivel .. ':' .. columna] = { rango = vista or rango, maximo = maximo }
            local x, y = Centro(a, nivel, columna)
            b:ClearAllPoints()
            b:SetPoint('CENTER', a, 'TOPLEFT', x, y)
            b.icono:SetTexture(tex)
            local r = vista or rango or 0
            local nivelAbierto = (nivel - 1) * POR_NIVEL <= enArbol
            local disponible = activo and nivelAbierto and cumpleVista and restantes > 0 and r < maximo
            b.rango:SetText(r .. '/' .. maximo)
            if r > 0 then
                b.icono:SetDesaturated(false)
                if r >= maximo then
                    PonerNodo(b, 'amarillo')
                    b.rango:SetTextColor(1, 0.82, 0)
                else
                    PonerNodo(b, 'verde')
                    b.rango:SetTextColor(0.1, 1, 0.1)
                end
                b.rango:Show(); b.fondoRango:Show()
            elseif disponible then
                b.icono:SetDesaturated(false)
                PonerNodo(b, 'verde')
                b.rango:SetTextColor(0.1, 1, 0.1)
                b.rango:Show(); b.fondoRango:Show()
            else
                b.icono:SetDesaturated(true)
                PonerNodo(b, 'gris')
                b.rango:Hide(); b.fondoRango:Hide()
            end
            b:Show()
            -- Flechas de requisitos (en línea recta o en L)
            local req = { GetTalentPrereqs(n, i, Insp(), false, Grupo()) }
            for k = 1, #req, 4 do
                local rn, rc, _, aprendible = req[k], req[k + 1], req[k + 2], req[k + 3]
                if rn and rc then
                    local x1, y1 = Centro(a, rn, rc)
                    local cumplido = aprendible and true or false
                    local cr, cg, cb = 0.45, 0.45, 0.45
                    if cumplido then cr, cg, cb = 1, 0.82, 0 end
                    local function Tramo(ax, ay, bx, by)
                        usadas = usadas + 1
                        local t = Linea(a, usadas)
                        t:ClearAllPoints()
                        t:SetTexture(cr, cg, cb, 0.95)
                        local izq, der = math.min(ax, bx), math.max(ax, bx)
                        local arr, aba = math.max(ay, by), math.min(ay, by)
                        t:SetPoint('TOPLEFT', a, 'TOPLEFT', izq - 1.5, arr + 1.5)
                        t:SetPoint('BOTTOMRIGHT', a, 'TOPLEFT', der + 1.5, aba - 1.5)
                        t:Show()
                    end
                    if rc == columna then
                        Tramo(x, y1 - ICONO / 2, x, y + ICONO / 2)
                    elseif rn == nivel then
                        local signo = columna > rc and 1 or -1
                        Tramo(x1 + signo * ICONO / 2, y, x - signo * ICONO / 2, y)
                    else
                        local signo = columna > rc and 1 or -1
                        Tramo(x1 + signo * ICONO / 2, y1, x, y1)
                        Tramo(x, y1, x, y + ICONO / 2)
                    end
                end
            end
        else
            b:Hide()
        end
    end
    for k = usadas + 1, #a.lineas do a.lineas[k]:Hide() end
    for k = GetNumTalents(n, Insp(), false) + 1, #a.botones do a.botones[k]:Hide() end
    -- Restablecer solo sirve si hay puntos sin aprender en este árbol
    local _, _, _, _, vistaArbol = GetTalentTabInfo(n, Insp(), false, Grupo())
    if activo and (vistaArbol or 0) > 0 then
        a.restablecer:Enable(); a.restablecer.tex:SetDesaturated(false); a.restablecer:SetAlpha(1)
    else
        a.restablecer:Disable(); a.restablecer.tex:SetDesaturated(true); a.restablecer:SetAlpha(0.4)
    end
end

-- Icono de la habilidad que mejora un glifo: «Glifo de Golpe mortal» -> icono de Golpe mortal.
-- El juego solo da el icono por nombre de lo que está en tu libro, así que se busca en un
-- índice propio: tus hechizos y TODOS los talentos de la clase (aprendidos o no; así sale
-- Golpe mortal aunque estés en Protección). Orden:
--  1. el nombre del glifo sin «Glifo de», quitando palabras del final si hace falta;
--  2. la descripción del glifo: el nombre más largo del índice que aparezca en ella
--     («Glifo de orden» -> «...tu facultad Grito de orden...» -> Grito de orden).
local PREFIJOS = { '^Glifo de los ', '^Glifo de las ', '^Glifo de la ', '^Glifo del ', '^Glifo de ', '^Glifo ', '^Glyph of the ', '^Glyph of ' }
local iconos = {}
local indice, indiceDe -- nombre en minúsculas -> icono; y de quién es (tú o el inspeccionado)

local function Indice()
    local quien = Insp() and 'insp' or 'yo'
    if indice and indiceDe == quien then return indice end
    indice, indiceDe = {}, quien
    -- Talentos de la clase (de los tres árboles)
    for t = 1, (GetNumTalentTabs and GetNumTalentTabs(Insp(), false) or 3) do
        for k = 1, (GetNumTalents(t, Insp(), false) or 0) do
            local nombre, icono = GetTalentInfo(t, k, Insp(), false, Grupo())
            if nombre and icono then indice[nombre:lower()] = icono end
        end
    end
    -- Tu libro de hechizos (las habilidades que no son talento)
    if not Insp() and GetNumSpellTabs and GetSpellName then
        local total = 0
        for t = 1, GetNumSpellTabs() do
            local _, _, desde, cuantos = GetSpellTabInfo(t)
            total = math.max(total, (desde or 0) + (cuantos or 0))
        end
        for k = 1, total do
            local nombre = GetSpellName(k, BOOKTYPE_SPELL or 'spell')
            local icono = nombre and GetSpellTexture and GetSpellTexture(k, BOOKTYPE_SPELL or 'spell')
            if nombre and icono and not indice[nombre:lower()] then indice[nombre:lower()] = icono end
        end
    end
    return indice
end
Talentos.IndiceHabilidades = function() indice = nil; return Indice() end

function Talentos.IconoHabilidad(nombreGlifo, descripcion)
    if not nombreGlifo then return end
    local clave = nombreGlifo .. (Insp() and '|insp' or '')
    if iconos[clave] then return iconos[clave] end
    local idx = Indice()
    local base = nombreGlifo
    for _, p in ipairs(PREFIJOS) do
        local sin = base:gsub(p, '')
        if sin ~= base then base = sin; break end
    end
    local icono
    while base and base ~= '' do
        icono = idx[base:lower()] or select(3, GetSpellInfo(base))
        if icono then break end
        base = base:match('^(.*)%s+%S+$')
    end
    -- Si el nombre no sirve, la habilidad que nombra su descripción (la más larga)
    if not icono and descripcion and descripcion ~= '' then
        local texto, largo = descripcion:lower(), 0
        for nombre, ic in pairs(idx) do
            if #nombre > largo and #nombre >= 4 and texto:find(nombre, 1, true) then icono, largo = ic, #nombre end
        end
    end
    if icono then iconos[clave] = icono end
    return icono
end

StaticPopupDialogs['DF_QUITAR_GLIFO'] = {
    text = '¿Quitar %s? Se pierde el glifo.', button1 = 'Sí', button2 = 'No',
    OnAccept = function(self) RemoveGlyphFromSocket(self.data) end,
    timeout = 0, whileDead = 1, hideOnEscape = 1,
}
StaticPopupDialogs['DF_CAMBIAR_GLIFO'] = {
    text = '¿Reemplazar %s por el glifo nuevo?', button1 = 'Sí', button2 = 'No',
    OnAccept = function(self) PlaceGlyphInSocket(self.data) end,
    timeout = 0, whileDead = 1, hideOnEscape = 1,
}

local function Apuntando() return SpellIsTargeting and SpellIsTargeting() end

-- Lo que hace un glifo: la última línea de su descripción (con un tooltip oculto)
local lector
function Talentos.DescripcionGlifo(socket)
    if not lector then
        lector = CreateFrame('GameTooltip', 'DFTalentosLector', nil, 'GameTooltipTemplate')
    end
    lector:SetOwner(WorldFrame or UIParent, 'ANCHOR_NONE')
    lector:ClearLines()
    lector:SetGlyph(socket, Grupo())
    for k = 3, (lector:NumLines() or 0) do
        local linea = _G['DFTalentosLectorTextLeft' .. k]
        local texto = linea and linea:GetText()
        if texto and texto ~= '' and texto ~= ' ' and not texto:find('^<') then return texto end
    end
    return ''
end

-- Sublimes grandes, con lo que hacen; menores más chicos, solo el nombre
local GLIFO = {
    sublime = { alto = 46, paso = 50, icono = 38 },
    menor = { alto = 30, paso = 32, icono = 24 },
}

local function CrearGlifo(v, i)
    local m = i <= 3 and GLIFO.sublime or GLIFO.menor
    local g = CreateFrame('Button', Nom('DFTalentosGlifo' .. i), v)
    g:SetHeight(m.alto)
    g:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    g:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
    -- Icono redondo (la textura se recorta en círculo) con su anillo
    g.icono = g:CreateTexture(nil, 'ARTWORK')
    g.icono:SetWidth(m.icono)
    g.icono:SetHeight(m.icono)
    g.icono:SetPoint('LEFT', 4, 0)
    local k = m.icono / 20 -- el anillo del minimapa rodea un círculo de 20 en una textura de 53
    g.anillo = g:CreateTexture(nil, 'OVERLAY')
    g.anillo:SetWidth(53 * k)
    g.anillo:SetHeight(53 * k)
    g.anillo:SetPoint('TOPLEFT', g.icono, 'TOPLEFT', -7 * k, 6 * k)
    g.anillo:SetTexture('Interface\\Minimap\\MiniMap-TrackingBorder')
    -- Sello pequeño del glifo sobre la esquina del icono
    g.sello = g:CreateTexture(nil, 'OVERLAY', nil, 1)
    g.sello:SetWidth(m.icono * 0.4)
    g.sello:SetHeight(m.icono * 0.4)
    g.sello:SetPoint('BOTTOMRIGHT', g.icono, 'BOTTOMRIGHT', 3, -3)
    g.nombre = g:CreateFontString(nil, 'OVERLAY', i <= 3 and 'GameFontHighlight' or 'GameFontHighlightSmall')
    g.nombre:SetPoint('RIGHT', -6, 0)
    g.nombre:SetJustifyH('LEFT')
    -- Lo que hace, en verde y en una línea (se corta con «...»); solo en los sublimes
    g.desc = g:CreateFontString(nil, 'OVERLAY', 'GameFontGreenSmall')
    g.desc:SetPoint('RIGHT', -6, 0)
    g.desc:SetHeight(12)
    g.desc:SetJustifyH('LEFT')
    if i <= 3 then
        g.nombre:SetPoint('TOPLEFT', g.icono, 'TOPRIGHT', 10, -3)
        g.desc:SetPoint('BOTTOMLEFT', g.icono, 'BOTTOMRIGHT', 10, 4)
    else
        g.nombre:SetPoint('LEFT', g.icono, 'RIGHT', 10, 0)
        g.desc:Hide()
    end
    -- Icono redondo: SetPortraitToTexture si se puede, si no el cuadrado recortado
    function g:PonerIcono(tex)
        if tex and SetPortraitToTexture and not tex:find('EmptySlot') then
            SetPortraitToTexture(self.icono, tex)
            self.icono:SetTexCoord(0, 1, 0, 1)
        else
            self.icono:SetTexture(tex)
            self.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        end
    end
    g:SetScript('OnClick', function(self, boton)
        local s = self.socket
        if not s then return end
        if IsModifiedClick and IsModifiedClick('CHATLINK') and boton == 'LeftButton' then
            local enlace = GetGlyphLink and GetGlyphLink(s, Grupo())
            if enlace and ChatEdit_InsertLink then ChatEdit_InsertLink(enlace) end
            return
        end
        if not EsActivo() then
            Aviso('los glifos solo se cambian en la especialización activa.')
            return
        end
        if boton == 'RightButton' then
            if IsShiftKeyDown() and self.hechizo then
                local d = StaticPopup_Show('DF_QUITAR_GLIFO', GetSpellInfo(self.hechizo) or 'este glifo')
                if d then d.data = s end
            end
            return
        end
        if Apuntando() then
            if not GlyphMatchesSocket(s) then
                Aviso('ese glifo no va en este hueco (sublime o menor).')
            elseif self.hechizo then
                local d = StaticPopup_Show('DF_CAMBIAR_GLIFO', GetSpellInfo(self.hechizo) or 'el glifo actual')
                if d then d.data = s end
            else
                PlaceGlyphInSocket(s)
            end
        elseif not self.activo then
            Aviso('este hueco de glifo se desbloquea con más nivel.')
        else
            Aviso('haz clic derecho en un glifo de tus bolsas y luego clic en el hueco.')
        end
    end)
    g:SetScript('OnEnter', function(self)
        if not self.socket then return end
        GameTooltip:SetOwner(self, 'ANCHOR_TOP')
        GameTooltip:SetGlyph(self.socket, Grupo())
        if EsActivo() and self.activo then
            GameTooltip:AddLine(' ')
            if self.hechizo then
                GameTooltip:AddLine('Para cambiarlo: usa otro glifo de tus bolsas y haz clic aquí', 0.6, 0.6, 0.6, true)
                GameTooltip:AddLine('Mayús + clic derecho: quitarlo', 0.6, 0.6, 0.6)
            else
                GameTooltip:AddLine('Usa un glifo de tus bolsas (clic derecho) y haz clic aquí', 0.6, 0.6, 0.6, true)
            end
        end
        GameTooltip:Show()
    end)
    g:SetScript('OnLeave', function() GameTooltip:Hide() end)
    return g
end

-- Mientras se tiene un glifo «en la mano», brillan en verde los huecos donde cabe
local function MarcarHuecos(v)
    local apuntando = Apuntando() and EsActivo()
    for _, g in ipairs(v.glifos) do
        if apuntando and g.socket and g.activo and GlyphMatchesSocket(g.socket) then
            g.anillo:SetVertexColor(0.3, 1, 0.3)
            g:LockHighlight()
        else
            g.anillo:SetVertexColor(1, 1, 1)
            g:UnlockHighlight()
        end
    end
end

local function DibujarGlifos(v)
    indice = nil -- se rehace: puede haber hechizos o talentos nuevos
    local mayores, menores = {}, {}
    for s = 1, (GetNumGlyphSockets and GetNumGlyphSockets() or 6) do
        local activo, tipo, hechizo, icono = GetGlyphSocketInfo(s, Grupo())
        local d = { socket = s, activo = activo, hechizo = hechizo, icono = icono }
        if tipo == 2 then menores[#menores + 1] = d else mayores[#mayores + 1] = d end
    end
    local function Poner(lista, desde)
        for k = 1, 3 do
            local g = v.glifos[desde + k]
            local d = lista[k]
            if d then
                g.socket, g.activo, g.hechizo = d.socket, d.activo or false, d.hechizo or false
                g.sello:Hide()
                g.desc:SetText('')
                if not d.activo then
                    g:PonerIcono('Interface\\PaperDoll\\UI-Backpack-EmptySlot')
                    g.nombre:SetText('|cff777777Bloqueado|r')
                elseif d.hechizo then
                    local nombre, _, iconoGlifo = GetSpellInfo(d.hechizo)
                    local desc = Talentos.DescripcionGlifo(d.socket)
                    local habilidad = Talentos.IconoHabilidad(nombre, desc)
                    -- Sin habilidad: el icono cuadrado del glifo (la runa redondeada se veía vacía)
                    g:PonerIcono(habilidad or iconoGlifo or d.icono)
                    if habilidad then
                        g.sello:SetTexture(d.icono or iconoGlifo)
                        g.sello:Show()
                    end
                    g.nombre:SetText(nombre or '?')
                    g.desc:SetText(desc)
                else
                    g:PonerIcono('Interface\\PaperDoll\\UI-Backpack-EmptySlot')
                    g.nombre:SetText('|cff999999Vacío|r')
                end
                g:Show()
            else
                g:Hide()
            end
        end
    end
    Poner(mayores, 0)
    Poner(menores, 3)
    -- «Glifos sublimes (2/3)»
    local function Puestos(lista)
        local n = 0
        for _, d in ipairs(lista) do if d.hechizo then n = n + 1 end end
        return n .. '/' .. #lista
    end
    v.textosGlifos[1]:SetText('Glifos sublimes (' .. Puestos(mayores) .. ')')
    v.textosGlifos[2]:SetText('Glifos menores (' .. Puestos(menores) .. ')')
    MarcarHuecos(v)
end

-- Enganches para los módulos que se pueden quitar (talentos de la mascota):
-- { AlCrear(v), AlRefrescar(v), AlAprender(), AlCancelar() }
local enganches = {}
function Talentos.Enganchar(m) enganches[#enganches + 1] = m end
local function Avisar(metodo, ...)
    for _, m in ipairs(enganches) do
        if m[metodo] then m[metodo](...) end
    end
end
Talentos.Grupo, Talentos.EsActivo = Grupo, EsActivo
function Talentos.Inspeccionando() return insp ~= nil end
function Talentos.UnidadInspeccionada() return insp and insp.unidad, insp and insp.nombre end
function Talentos.Ventana() return ventana end
function Talentos.Puntos(arbol, conVista) return PuntosArbol(arbol, conVista) end
function Talentos.Arbol(arbol) return GetTalentTabInfo(arbol, Insp(), false, Grupo()) end
function Talentos.Restantes() return Restantes() end
function Talentos.Enganches() return enganches end

local RefrescarTodo
local function Refrescar()
    RefrescarTodo()
    if ventana and ventana:IsShown() then Avisar('AlRefrescar', ventana) end
end

function RefrescarTodo()
    if not ventana or not ventana:IsShown() then return end
    local c = ColorClase()
    local reparto = {}
    for n = 1, 3 do reparto[n] = PuntosArbol(n, true) end
    local nombreClase = insp and insp.nombreClase or UnitClass('player') or ''
    if insp then nombreClase = insp.nombre .. ' (' .. nombreClase .. ')' end
    -- «Guerrero · Nivel 80 — Especialización: Protección (Principal)»
    local nivel = (insp and insp.nivel) or UnitLevel('player') or 0
    Avisar('AlMedir', ventana)
    ventana.clase:SetText(string.format('|cff%02x%02x%02x%s|r · Nivel %d — Especialización: |cffffffff%s|r (%s)',
        c.r * 255, c.g * 255, c.b * 255, nombreClase, nivel, Talentos.NombreEsp(Grupo()), Grupo() == 1 and 'Principal' or 'Secundaria'))
    Talentos.PonerIconoClase()
    local restantes, vista = Restantes()
    local usados = reparto[1] + reparto[2] + reparto[3]
    -- «Puntos totales: 71/71 | Disponibles: 0» (y el nivel que piden los puntos sin aprender)
    ventana.info:SetText('Puntos totales: |cffffffff' .. usados .. '/' .. (usados + restantes) .. '|r   |   Disponibles: |cffffffff' .. restantes .. '|r'
        .. ((vista or 0) > 0 and ('   |   Nivel requerido: |cffffffff' .. math.max(10, 9 + usados) .. '|r') or ''))
    for _, a in ipairs(ventana.arboles) do DibujarArbol(a) end
    -- Los glifos del inspeccionado no se pueden leer: mirando a otro no se muestran
    for _, t in ipairs(ventana.textosGlifos) do if insp then t:Hide() else t:Show() end end
    if insp then ventana.tituloGlifos:Hide() else ventana.tituloGlifos:Show() end
    if insp then
        for _, g in ipairs(ventana.glifos) do g:Hide() end
    else
        for _, g in ipairs(ventana.glifos) do g:Show() end
        DibujarGlifos(ventana)
    end
    Talentos.BotonesInspeccion()
    if insp then
        for _, b in ipairs(ventana.esp) do b:Hide() end
        ventana.activar:Hide()
        ventana.activos:SetText('Talentos de |cffffffff' .. insp.nombre .. '|r: puedes exportarlos o copiarlos a los tuyos')
        ventana.activos:Show()
        return
    end
    -- Aprender / Cancelar solo con puntos sin confirmar
    if vista > 0 and EsActivo() then
        ventana.aprender:Enable(); ventana.cancelar:Enable()
    else
        ventana.aprender:Disable(); ventana.cancelar:Disable()
    end
    -- Especializaciones
    local num = GetNumTalentGroups and GetNumTalentGroups(false, false) or 1
    local activa = GetActiveTalentGroup and GetActiveTalentGroup() or 1
    for g, b in ipairs(ventana.esp) do
        if g <= num then
            -- «Protección (Activa)» o solo «Armas», con el icono de su rama principal
            b:SetText(Talentos.NombreEsp(g) .. (g == activa and ' |cff33ff33(Activa)|r' or ''))
            local mejor, icono = -1, nil
            for arbol = 1, 3 do
                local p = PuntosArbol(arbol, false, g)
                if p > mejor then mejor, icono = p, select(2, GetTalentTabInfo(arbol, false, false, g)) end
            end
            b.icono:SetTexture(icono)
            -- La que se está mirando, con borde dorado
            if g == Grupo() then
                b:SetBackdropBorderColor(1, 0.8, 0.2, 1); b:SetBackdropColor(0.3, 0.22, 0.02, 0.9)
            else
                b:SetBackdropBorderColor(0.45, 0.45, 0.5, 1); b:SetBackdropColor(0.06, 0.06, 0.07, 0.9)
            end
            b:Show()
        else
            b:Hide()
        end
    end
    -- Mirando la otra especialización: «Activar» al lado de los botones
    ventana.activos:Hide()
    if Grupo() ~= activa then ventana.activar:Show() else ventana.activar:Hide() end
end
Talentos.Refrescar = Refrescar

-- Ventana para copiar o pegar un código
local function CrearDialogo()
    local d = CreateFrame('Frame', Nom('DFTalentosCodigo'), ventana)
    d:SetWidth(470)
    d:SetHeight(120)
    d:SetPoint('CENTER', ventana, 'CENTER', 0, 40)
    d:SetFrameStrata('DIALOG')
    d:EnableMouse(true)
    DF.Herramientas.Material(d)
    d.titulo = d:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    d.titulo:SetPoint('TOP', 0, -18)
    d.titulo:SetText('Código de talentos (Ctrl+C para copiar, Ctrl+V para pegar)')
    d.caja = CreateFrame('EditBox', Nom('DFTalentosCodigoCaja'), d, 'InputBoxTemplate')
    d.caja:SetAutoFocus(false)
    d.caja:SetHeight(20)
    d.caja:SetPoint('TOPLEFT', 26, -44)
    d.caja:SetPoint('TOPRIGHT', -26, -44)
    d.caja:SetScript('OnEscapePressed', function() d:Hide() end)
    d.caja:SetScript('OnEditFocusGained', function(self) self:HighlightText() end)
    local importar = CreateFrame('Button', nil, d, 'UIPanelButtonTemplate')
    importar:SetWidth(120)
    importar:SetHeight(22)
    importar:SetPoint('BOTTOMRIGHT', d, 'BOTTOM', -4, 16)
    importar:SetText('Importar')
    importar:SetScript('OnClick', function()
        local r = Talentos.Importar(d.caja:GetText())
        if r == true then
            Aviso('talentos puestos en vista previa. Revisa y pulsa «Aprender».')
            d:Hide()
        else
            Aviso('|cffff5555no se pudo importar:|r ' .. tostring(r))
        end
    end)
    local cerrar = CreateFrame('Button', nil, d, 'UIPanelButtonTemplate')
    cerrar:SetWidth(120)
    cerrar:SetHeight(22)
    cerrar:SetPoint('BOTTOMLEFT', d, 'BOTTOM', 4, 16)
    cerrar:SetText('Cerrar')
    cerrar:SetScript('OnClick', function() d:Hide() end)
    d:Hide()
    return d
end

local function MostrarCodigo(texto)
    ventana.dialogo = ventana.dialogo or CrearDialogo()
    ventana.dialogo:Show()
    ventana.dialogo.caja:SetText(texto or '')
    ventana.dialogo.caja:SetFocus()
    ventana.dialogo.caja:HighlightText()
end
Talentos.MostrarCodigo = MostrarCodigo

-- Menú «Copiar de...»: los códigos guardados de tus otros personajes de la misma clase
local function MenuCopiar(ancla)
    local _, miClase = UnitClass('player')
    local yo = (GetRealmName() or '?') .. ' - ' .. (UnitName('player') or '?')
    local opciones = { { text = 'Copiar talentos de...', isTitle = true, notCheckable = true } }
    local claves = {}
    for clave in pairs(global.personajes) do claves[#claves + 1] = clave end
    table.sort(claves)
    for _, clave in ipairs(claves) do
        local p = global.personajes[clave]
        if p.clase == miClase and clave ~= yo then
            for g, codigo in ipairs(p.codigos or {}) do
                opciones[#opciones + 1] = {
                    text = (p.nombre or '?') .. ' - Esp. ' .. g .. '  |cff999999(' .. (p.reparto and p.reparto[g] or '') .. ')|r',
                    notCheckable = true,
                    func = function() MostrarCodigo('https://www.wowhead.com/wotlk/talent-calc/' .. codigo) end,
                }
            end
        end
    end
    if #opciones == 1 then
        opciones[#opciones + 1] = { text = '|cff999999No hay otros personajes de tu clase guardados|r', notCheckable = true, disabled = true }
    end
    opciones[#opciones + 1] = { text = 'Cerrar', notCheckable = true, func = function() end }
    ventana.menu = ventana.menu or CreateFrame('Frame', Nom('DFTalentosMenu'), ventana, 'UIDropDownMenuTemplate')
    EasyMenu(opciones, ventana.menu, ancla, 0, 0, 'MENU')
end

local BotonAbajo = DF.Herramientas.BotonTexto

-- Fila de abajo: especializaciones a la izquierda, «Activar» y los botones a la derecha
local ABAJO_FILA, ANCHO_ESP = 38, 190

-- Pone los botones de la lista seguidos, pegados a la derecha de la ventana
function Talentos.OrdenarBotones(lista)
    local anterior
    for k = #lista, 1, -1 do
        local b = lista[k]
        b:ClearAllPoints()
        if anterior then b:SetPoint('RIGHT', anterior, 'LEFT', -4, 0)
        else b:SetPoint('BOTTOMRIGHT', ventana, 'BOTTOMRIGHT', -12, 12 + (ABAJO_FILA - 6 - 22) / 2) end
        anterior = b
    end
end

-- Los glifos uno debajo de otro. amplio: con toda la ventana para ellos (contraída), más
-- separados y con lo que hacen en varias líneas, también los menores
function Talentos.ColocarGlifos(v, amplio)
    v.textosGlifos[2]:ClearAllPoints()
    v.textosGlifos[2]:SetPoint('TOPLEFT', 14, amplio and -268 or -208)
    for i, g in ipairs(v.glifos) do
        local sublime, fila = i <= 3, (i - 1) % 3
        local m = sublime and GLIFO.sublime or GLIFO.menor
        local paso = amplio and 70 or m.paso
        g:ClearAllPoints()
        g:SetHeight(amplio and 64 or m.alto)
        g:SetPoint('TOPLEFT', v.panel, 'TOPLEFT', 12, (sublime and -54 or (amplio and -288 or -226)) - fila * paso)
        g:SetPoint('RIGHT', v.panel, 'RIGHT', -12, 0)
        g.nombre:ClearAllPoints(); g.desc:ClearAllPoints()
        if amplio then
            g.nombre:SetPoint('TOPRIGHT', -6, -8); g.desc:SetPoint('TOPRIGHT', -6, -24)
            g.nombre:SetPoint('TOPLEFT', g, 'TOPLEFT', 14 + GLIFO.sublime.icono, -8)
            g.desc:SetPoint('TOPLEFT', g, 'TOPLEFT', 14 + GLIFO.sublime.icono, -24)
            g.desc:SetHeight(36); g.desc:SetJustifyV('TOP')
            g.desc:Show()
        elseif sublime then
            g.nombre:SetPoint('RIGHT', -6, 0); g.desc:SetPoint('RIGHT', -6, 0)
            g.nombre:SetPoint('TOPLEFT', g.icono, 'TOPRIGHT', 10, -3)
            g.desc:SetPoint('BOTTOMLEFT', g.icono, 'BOTTOMRIGHT', 10, 4)
            g.desc:SetHeight(12)
            g.desc:Show()
        else
            g.nombre:SetPoint('RIGHT', -6, 0)
            g.nombre:SetPoint('LEFT', g.icono, 'RIGHT', 10, 0)
            g.desc:Hide()
        end
    end
end

-- Deja el panel de la derecha y los botones de especialización en su sitio de la ventana grande
function Talentos.ColocarGrande(v)
    v.panel:ClearAllPoints()
    v.panel:SetPoint('TOPLEFT', 12 + 3 * (ANCHO_ARBOL + 8), -ARRIBA_VENTANA)
    v.panel:SetPoint('BOTTOMRIGHT', -12, 12 + ABAJO_FILA)
    v.panel:Show(); v.hojaGlifos:Show()
    for g, b in ipairs(v.esp) do
        b:SetWidth(ANCHO_ESP)
        b:SetPoint('BOTTOMLEFT', v, 'BOTTOMLEFT', 12 + (g - 1) * (ANCHO_ESP + 6), 12)
    end
    v.activar:SetWidth(170)
    v.aprender:SetWidth(100); v.cancelar:SetWidth(90)
end
function Talentos.MedidaGrande()
    if DF.Hechizos and DF.Hechizos.MedidaGrande then return DF.Hechizos.MedidaGrande() end
    return ANCHO_VENTANA, ALTO_VENTANA
end

local function CrearVentana()
    local v = CreateFrame('Frame', Nom('DFTalentos'), UIParent)
    ventana = v
    v.dialogo, v.menu = false, false
    local ancho, alto = ANCHO_VENTANA, ALTO_VENTANA
    if DF.Hechizos and DF.Hechizos.MedidaGrande then ancho, alto = DF.Hechizos.MedidaGrande() end
    v:SetWidth(ancho)
    v:SetHeight(alto)
    v:SetScale(db.escala or 0.9)
    v:SetFrameStrata('HIGH')
    v:SetToplevel(true)
    v:SetClampedToScreen(true)
    v:EnableMouse(true)
    v:SetMovable(true)
    v:RegisterForDrag('LeftButton')
    v.retrato = DF.Herramientas.Material(v, true) or false
    v:SetScript('OnDragStart', v.StartMoving)
    v:SetScript('OnDragStop', function(self)
        self:StopMovingOrSizing()
        if enInspeccion then Avisar('AlMover', self) return end
        local punto, _, relativo, x, y = self:GetPoint(1)
        db.posicion = { punto, relativo, x, y }
    end)
    tinsert(UISpecialFrames, Nom('DFTalentos'))

    -- Barra superior: clase y reparto; nivel requerido y puntos restantes
    local barra = v:CreateTexture(nil, 'ARTWORK')
    barra:SetTexture(0, 0, 0, 0.45)
    barra:SetPoint('TOPLEFT', 5, -5)
    barra:SetPoint('TOPRIGHT', -5, -5)
    barra:SetHeight(28)
    v.iconoClase = v:CreateTexture(nil, 'OVERLAY')
    v.iconoClase:SetWidth(22)
    v.iconoClase:SetHeight(22)
    v.iconoClase:SetPoint('TOPLEFT', 12, -8)
    v.iconoClase:SetTexture('Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes')
    local _, clase = UnitClass('player')
    local tc = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[clase or '']
    if tc then v.iconoClase:SetTexCoord(tc[1], tc[2], tc[3], tc[4]) end
    v.clase = v:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    v.clase:SetPoint('LEFT', v.iconoClase, 'RIGHT', 8, 0)
    -- Con el marco del parche: la cara del personaje en el retrato redondo
    if v.retrato then
        barra:Hide()
        v.iconoClase:Hide()
        v.clase:ClearAllPoints()
        v.clase:SetPoint('TOPLEFT', 62, -5)
    end
    v.info = v:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    v.info:SetPoint('TOPRIGHT', -36, -14)
    if v.retrato then
        -- Todo en la barra del título
        v.clase:SetFontObject(GameFontNormal)
        v.info:ClearAllPoints()
        v.info:SetPoint('TOPRIGHT', (DF.Contraida and -56 or -30) - (DF.Orden and 24 or 0), -7)
    end
    local cerrar = CreateFrame('Button', nil, v, 'UIPanelCloseButton')
    cerrar:SetPoint('TOPRIGHT', 0, 0)
    v.cerrar = cerrar

    v.arboles = {}
    for n = 1, 3 do v.arboles[n] = CrearArbol(v, n) end

    -- Panel de la derecha: glifos (y debajo, los talentos de la mascota si es cazador).
    -- Acaba donde acaban los árboles; debajo va la fila de botones
    local panel = CreateFrame('Frame', nil, v)
    panel:SetPoint('TOPLEFT', 12 + 3 * (ANCHO_ARBOL + 8), -ARRIBA_VENTANA)
    panel:SetPoint('BOTTOMRIGHT', -12, 12 + ABAJO_FILA)
    DF.Herramientas.Interior(panel)
    -- Fondo de piedra, como las hojas del libro de hechizos
    if DF.Herramientas.Piedra then panel.piedra = DF.Herramientas.Piedra(panel) end
    v.panel = panel
    -- Los glifos van en su propia hoja, para poder cambiarla por otra (la mascota)
    local hoja = CreateFrame('Frame', nil, panel)
    hoja:SetAllPoints(panel)
    hoja:SetFrameLevel(panel:GetFrameLevel() + 1)
    v.hojaGlifos = hoja

    -- Glifos, uno debajo de otro
    local tituloGlifos = hoja:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    tituloGlifos:SetPoint('TOPLEFT', 14, -12)
    tituloGlifos:SetText('GLIFOS')
    v.tituloGlifos = tituloGlifos
    local glifos = hoja:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    glifos:SetPoint('TOPLEFT', 14, -36)
    glifos:SetText('Glifos sublimes')
    local menores = hoja:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    menores:SetPoint('TOPLEFT', 14, -208)
    menores:SetText('Glifos menores')
    v.textosGlifos = { glifos, menores }
    v.glifos = {}
    for i = 1, 6 do
        local g = CrearGlifo(hoja, i)
        g:SetFrameLevel(panel:GetFrameLevel() + 2)
        v.glifos[i] = g
    end
    Talentos.ColocarGlifos(v)

    -- Botones de abajo
    v.aprender = BotonAbajo(v, 'Aprender', 100, function()
        if LearnPreviewTalents then LearnPreviewTalents(false) end
        Avisar('AlAprender')
    end, 'Aprende los puntos puestos en vista previa')
    v.cancelar = BotonAbajo(v, 'Cancelar', 90, function()
        if ResetGroupPreviewTalentPoints then ResetGroupPreviewTalentPoints(false, Grupo()) end
        Avisar('AlCancelar')
    end, 'Quita todos los puntos sin aprender')
    local exportar = BotonAbajo(v, 'Importar / Exportar', 140, function()
        MostrarCodigo(Talentos.Enlace(true))
    end, 'Muestra el código de estos talentos para copiarlo, o pega uno (de Wowhead o de otro jugador) para importarlo')
    v.exportar = exportar
    local copiar = BotonAbajo(v, 'Copiar de...', 100, function(self) MenuCopiar(self) end,
        'Trae los talentos de otro de tus personajes de la misma clase')
    v.copiar = copiar
    local compartir = BotonAbajo(v, 'Compartir', 90, function(self)
        DF.Herramientas.MenuCompartir(self, Talentos.Atar(function()
            local r = {}
            for n = 1, 3 do r[n] = PuntosArbol(n, false) end
            local quien = insp and insp.nombre or UnitName('player')
            return { 'Talentos de ' .. quien .. ' (' .. table.concat(r, '/') .. '): ' .. Talentos.Enlace(false) }
        end))
    end, 'Envía el enlace de estos talentos al chat')
    v.compartir = compartir

    -- Mirando a otro personaje: copiar sus talentos a los tuyos o volver a los tuyos
    v.copiarAMi = BotonAbajo(v, 'Copiar a mis talentos', 150, function() Talentos.CopiarInspeccionado() end,
        'Pone sus talentos en tu vista previa (si sois de la misma clase). Después los revisas y pulsas «Aprender»')
    v.volver = BotonAbajo(v, 'Mis talentos', 100, function() Talentos.SalirInspeccion() end,
        'Abre tus propios talentos en tu ventana')

    -- Especializaciones (doble especialización): dos botones debajo de los árboles, con el
    -- icono de su rama principal; clic: verla (y con «Activar», a su derecha, usarla)
    v.esp = {}
    for g = 1, 2 do
        local b = CreateFrame('Button', Nom('DFTalentosPestana' .. g), v)
        b:SetWidth(ANCHO_ESP)
        b:SetHeight(ABAJO_FILA - 6)
        b:SetBackdrop({ bgFile = 'Interface\\Tooltips\\UI-Tooltip-Background', edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
            tile = true, tileSize = 16, edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        b.icono = b:CreateTexture(nil, 'ARTWORK')
        b.icono:SetWidth(ABAJO_FILA - 12); b.icono:SetHeight(ABAJO_FILA - 12)
        b.icono:SetPoint('LEFT', 6, 0)
        b.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        b.texto = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
        b.texto:SetPoint('LEFT', b.icono, 'RIGHT', 8, 0)
        b.texto:SetPoint('RIGHT', -6, 0)
        b.texto:SetJustifyH('LEFT')
        b:SetFontString(b.texto)
        b:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
        b:SetPoint('BOTTOMLEFT', v, 'BOTTOMLEFT', 12 + (g - 1) * (ANCHO_ESP + 6), 12)
        b:SetScript('OnClick', function()
            PlaySound('igCharacterInfoTab')
            grupoVisto = g
            Refrescar()
        end)
        b:SetScript('OnEnter', function(self)
            GameTooltip:SetOwner(self, 'ANCHOR_TOP')
            GameTooltip:SetText('Ver esta especialización', 1, 1, 1)
            GameTooltip:AddLine('Para usarla, pulsa «Activar» a la derecha.', 0.7, 0.7, 0.7, true)
            GameTooltip:Show()
        end)
        b:SetScript('OnLeave', function() GameTooltip:Hide() end)
        v.esp[g] = b
    end
    -- Mirando a otro: el aviso va donde van las especializaciones
    v.activos = v:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    v.activos:SetPoint('BOTTOMLEFT', v, 'BOTTOMLEFT', 18, 20)
    -- «Activar»: a la derecha de los botones de especialización
    v.activar = CreateFrame('Button', Nom('DFTalentosActivar'), v, 'UIPanelButtonTemplate')
    v.activar:SetWidth(170)
    v.activar:SetHeight(ABAJO_FILA - 6)
    v.activar:SetPoint('LEFT', v.esp[2], 'RIGHT', 8, 0)
    v.activar:SetText('Activar')
    v.activar:SetScript('OnClick', function()
        if SetActiveTalentGroup then SetActiveTalentGroup(Grupo()) end
    end)
    v.activar:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_TOP')
        GameTooltip:SetText('Cambia a estos talentos y glifos', 1, 1, 1)
        GameTooltip:AddLine('Tarda unos segundos y no se puede hacer en combate.', 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    v.activar:SetScript('OnLeave', function() GameTooltip:Hide() end)
    -- Los botones, por encima del panel
    for _, b in ipairs({ v.aprender, v.cancelar, v.exportar, v.copiar, v.compartir,
        v.copiarAMi, v.volver, v.activar }) do
        b:SetFrameLevel(panel:GetFrameLevel() + 2)
    end
    Talentos.OrdenarBotones({ v.aprender, v.cancelar, v.exportar, v.copiar, v.compartir })
    Avisar('AlCrear', v)

    v:ClearAllPoints()
    local p = db.posicion
    if p then v:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else v:SetPoint('CENTER', 0, 20) end
    local espera = 0
    v:SetScript('OnUpdate', function(self, e)
        espera = espera + (e or 0)
        if espera < 0.15 then return end
        espera = 0
        MarcarHuecos(self)
    end)
    v:SetScript('OnShow', function()
        PlaySound('TalentScreenOpen')
        Avisar('AlMostrar', v)
        if v.retrato then SetPortraitTexture(v.retrato, (insp and InspVivo()) and insp.unidad or 'player') end
        grupoVisto = nil
        Refrescar()
    end)
    v:SetScript('OnHide', function()
        PlaySound('TalentScreenClose')
        insp = nil
        if v.dialogo then v.dialogo:Hide() end
        Avisar('AlOcultar', v)
    end)
    v:Hide()
end

-----------------------------------
-- Talentos de otro personaje (al inspeccionarlo)

-- Ícono de la clase de quien se mira (tú o el inspeccionado)
function Talentos.PonerIconoClase()
    if not ventana then return end
    local clase = insp and insp.clase or select(2, UnitClass('player'))
    local tc = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[clase or '']
    if tc then ventana.iconoClase:SetTexCoord(tc[1], tc[2], tc[3], tc[4]) end
end

-- Mirando a otro: se cambian los botones de abajo (no se aprende ni se copia de tus personajes)
function Talentos.BotonesInspeccion()
    local v = ventana
    if not v then return end
    local mirando = insp ~= nil
    for _, b in ipairs({ v.aprender, v.cancelar, v.copiar }) do
        if mirando then b:Hide() else b:Show() end
    end
    if mirando then
        v.copiarAMi:Show(); v.volver:Show()
        Talentos.OrdenarBotones({ v.copiarAMi, v.volver, v.exportar, v.compartir })
        -- Solo se pueden copiar los de tu misma clase
        if insp.clase == select(2, UnitClass('player')) then v.copiarAMi:Enable() else v.copiarAMi:Disable() end
    else
        v.copiarAMi:Hide(); v.volver:Hide()
        Talentos.OrdenarBotones({ v.aprender, v.cancelar, v.exportar, v.copiar, v.compartir })
    end
end

-- Abre la ventana con los talentos de la unidad inspeccionada
-- (en su propia ventana, aparte de la tuya).
-- copia (opcional): { guid, nombre, clase, nombreClase, nivel } para abrirlo de lejos con su copia
local function Inspeccionar(unidad, guardado)
    if not ventana then CrearVentana() end -- antes que insp: al crearse se esconde y lo borraría
    if guardado and guardado.guid and fotos[guardado.guid] and not (UnitExists(unidad) and UnitGUID(unidad) == guardado.guid) then
        insp = { unidad = unidad, guid = guardado.guid, nombre = guardado.nombre or '?', clase = guardado.clase,
            nombreClase = guardado.nombreClase, nivel = guardado.nivel, foto = fotos[guardado.guid] }
    else
        if not UnitExists(unidad) then return end
        local nombreClase, clase = UnitClass(unidad)
        local guid = UnitGUID and UnitGUID(unidad)
        insp = { unidad = unidad, guid = guid, nombre = UnitName(unidad) or '?', clase = clase, nombreClase = nombreClase,
            nivel = UnitLevel(unidad), foto = guid and fotos[guid], esperando = true }
        -- Se piden sus talentos al servidor; al llegar (INSPECT_TALENT_READY) se copian y se dibujan
        if NotifyInspect and CanInspect and CanInspect(unidad) then NotifyInspect(unidad) end
    end
    grupoVisto = nil
    Avisar('AlColocar', ventana)
    if ventana:IsShown() then
        if ventana.retrato and InspVivo() then SetPortraitTexture(ventana.retrato, unidad) end
        Refrescar()
    else
        ventana:Show()
    end
end

function Talentos.Inspeccionar(unidad, copia)
    if db and unidad then En(true, Inspeccionar, unidad, copia) end
end
-- La ventana del inspeccionado, si ya se creó
function Talentos.VentanaInspeccion()
    if enInspeccion then return ventana end
    return guardado.inspeccion.ventana
end

function Talentos.TieneFoto(guid) return guid and fotos[guid] ~= nil end
function Talentos.GuidInspeccionado() return insp and insp.guid end
Talentos.InspVivo = function() return InspVivo() and true or false end

-- Abre los tuyos, en tu ventana; la del inspeccionado se queda como está
local function AbrirPropia()
    if not ventana then CrearVentana() end
    grupoVisto = nil -- en la especialización activa
    if ventana:IsShown() then Refrescar() else ventana:Show() end
end
function Talentos.SalirInspeccion() En(false, AbrirPropia) end

-- Copia los talentos del inspeccionado a tu vista previa
function Talentos.CopiarInspeccionado()
    if not insp then return end
    if insp.clase ~= select(2, UnitClass('player')) then
        Aviso('solo puedes copiar los talentos de alguien de tu misma clase.')
        return
    end
    local codigo, nombre = Talentos.Codigo(false), insp.nombre
    local r = En(false, function()
        AbrirPropia()
        return Talentos.Importar(codigo)
    end)
    if r == true then
        Aviso('talentos de ' .. nombre .. ' puestos en vista previa: revísalos y pulsa «Aprender».')
    else
        Aviso('no se pudieron copiar los talentos de ' .. nombre .. ': ' .. r)
    end
    En(false, Refrescar)
end

-- En la ventana de inspección del juego, la pestaña «Talentos» abre la nuestra
local cambiandoPestana
local function EngancharInspeccion()
    if Talentos.inspeccionEnganchada or not InspectFrameTab3 then return end
    Talentos.inspeccionEnganchada = true
    InspectFrameTab3:HookScript('OnClick', function()
        if cambiandoPestana or not (db and db.activado) then return end
        local unidad = InspectFrame and InspectFrame.unit
        if not unidad then return end
        -- La ventana del juego vuelve a su primera pestaña y se abre la nuestra
        cambiandoPestana = true
        if InspectFrameTab1 then InspectFrameTab1:Click() end
        cambiandoPestana = false
        Talentos.Inspeccionar(unidad)
    end)
end
Talentos.EngancharInspeccion = EngancharInspeccion

-----------------------------------
-- Abrir y cerrar (reemplaza a la ventana del juego)

local original

function Talentos.Clasica()
    if original then original() end
end

function Talentos.Alternar()
    if not db then return end
    if UnitLevel('player') < (SHOW_TALENT_LEVEL or 10) then
        Aviso('los talentos se desbloquean en el nivel ' .. (SHOW_TALENT_LEVEL or 10) .. '.')
        return
    end
    if not ventana then CrearVentana() end
    if ventana:IsShown() then ventana:Hide() else ventana:Show() end
end

local originalGlifos, abrirGlifos

-- Al usar un glifo de las bolsas el juego abre su ventana de glifos: abrimos la nuestra
local function AbrirParaGlifo()
    if not ventana then CrearVentana() end
    grupoVisto = nil
    if not ventana:IsShown() then ventana:Show() else Refrescar() end
    -- Contraída se ve una página a la vez: la de los glifos (al mostrarse vuelve a la rama)
    ventana.elegida = 'glifos'
    Refrescar()
end

local function Reemplazar(si)
    if not original then original, originalGlifos, abrirGlifos = ToggleTalentFrame, ToggleGlyphFrame, OpenGlyphFrame end
    if si then
        ToggleTalentFrame = Talentos.Alternar
        ToggleGlyphFrame = Talentos.Alternar
        OpenGlyphFrame = AbrirParaGlifo
    else
        ToggleTalentFrame, ToggleGlyphFrame, OpenGlyphFrame = original, originalGlifos, abrirGlifos
    end
    -- El botón de talentos del micromenú guardó la función original al cargarse:
    -- se le pone un clic que llama a la actual
    local boton = TalentMicroButton
    if boton and boton.SetScript then
        boton:SetScript('OnClick', function() ToggleTalentFrame() end)
    end
end

-----------------------------------
-- Arranque

local function Iniciar()
    if db or not DF.db then return db end
    local espacio = DF.db:RegisterNamespace('Talentos', PREDETERMINADO)
    db, global = espacio.profile, espacio.global
    return db
end

function Talentos.Ajustes() return Iniciar() end

function Talentos.Cambiar(campo, valor)
    if not Iniciar() then return end
    db[campo] = valor
    if campo == 'activado' then Reemplazar(valor) end
    if campo == 'escala' then
        for _, v in pairs({ ventana, Talentos.VentanaInspeccion() }) do v:SetScale(valor) end
    end
end

SLASH_DFTALENTOS1 = '/talentos'
SlashCmdList['DFTALENTOS'] = function() if Iniciar() then Talentos.Alternar() end end

local eventos = CreateFrame('Frame')
eventos:RegisterEvent('PLAYER_LOGIN')
eventos:RegisterEvent('ADDON_LOADED')
eventos:RegisterEvent('INSPECT_TALENT_READY')
for _, e in ipairs({ 'CHARACTER_POINTS_CHANGED', 'PLAYER_TALENT_UPDATE', 'PREVIEW_TALENT_POINTS_CHANGED',
    'ACTIVE_TALENT_GROUP_CHANGED', 'GLYPH_ADDED', 'GLYPH_REMOVED', 'GLYPH_UPDATED', 'PLAYER_LEVEL_UP' }) do
    eventos:RegisterEvent(e)
end
eventos:SetScript('OnEvent', function(_, evento, arg1)
    if not Iniciar() then return end
    if evento == 'ADDON_LOADED' then
        if arg1 == 'Blizzard_InspectUI' then EngancharInspeccion() end
        return
    end
    -- Llegaron los talentos del inspeccionado: se dibujan
    if evento == 'INSPECT_TALENT_READY' then
        En(true, function()
            if insp and insp.esperando and InspVivo() and not (DF.Inspeccion and DF.Inspeccion.Ajeno()) then
                local f = Fotografiar()
                if f then
                    fotos[insp.guid or insp.unidad] = f
                    insp.foto, insp.esperando = f, nil
                end
            end
            if insp then Refrescar() end
        end)
        return
    end
    if evento == 'PLAYER_LOGIN' then
        if db.activado then Reemplazar(true) end
        if IsAddOnLoaded and IsAddOnLoaded('Blizzard_InspectUI') then EngancharInspeccion() end
        Guardar()
        return
    end
    if evento ~= 'PREVIEW_TALENT_POINTS_CHANGED' then Guardar() end
    Refrescar()
end)

-----------------------------------
-- Pestaña en la ventana de poderes (VentanaPoderes.lua), si está cargada

if DF.Poderes then
    DF.Poderes.Registrar({
        clave = 'talentos', texto = 'Talentos', orden = 3,
        Crear = function()
            if not Iniciar() or not db.activado then return end
            if not ventana then CrearVentana() end
            return ventana
        end,
        Puede = function()
            if UnitLevel('player') < (SHOW_TALENT_LEVEL or 10) then
                return false, 'los talentos se desbloquean en el nivel ' .. (SHOW_TALENT_LEVEL or 10) .. '.'
            end
            return true
        end,
    })
end
