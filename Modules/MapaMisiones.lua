-- Panel de misiones del mapa grande, como el registro de misiones de Retail:
--  * Va a la derecha del mapa y agranda la ventana (no tapa el mapa).
--  * Pestañas por zona que se pliegan solo aquí (no esconden las misiones del
--    seguimiento en pantalla), número de la misión en el mapa, casilla para
--    seguirla y objetivos debajo.
--  * Al elegir una misión, el panel muestra su detalle: objetivos, descripción y
--    recompensas, con botones para abandonarla, compartirla o seguirla.
-- Arte del registro de misiones de Retail (tomado de New Era UI, de Ashgaroth).
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Mapa = DF.Mapa

local RUTA = 'Interface\\AddOns\\RetailUI\\Textures\\Mapa\\'
local HOJA = RUTA .. 'RegistroMisiones'
local FONDO = RUTA .. 'RegistroFondo'
local PUNTOS = RUTA .. 'PuntosMision'
local TIPOS = RUTA .. 'TiposMision'
local FUENTE = 'Fonts\\FRIZQT__.TTF'

-- Recortes de las hojas (izquierda, derecha, arriba, abajo)
local R = {
    marco      = { 0.001953, 0.210938, 0.076172, 0.285156 }, -- 107 x 107, esquinas de 53
    filigrana  = { 0.001953, 0.095703, 0.035156, 0.072266 }, -- 48 x 19
    sombra     = { 0.214844, 0.814453, 0.076172, 0.205078 }, -- 307 x 66
    pestana    = { 0.001953, 0.126953, 0.289062, 0.332031 }, -- 64 x 22, bordes de 18
    abrir      = { 0.099609, 0.134766, 0.035156, 0.070312 }, -- 18 x 18
    cerrar     = { 0.171875, 0.207031, 0.035156, 0.070312 },
    casilla    = { 0.224609, 0.251953, 0.001953, 0.029297 }, -- 14 x 14
    marca      = { 0.187500, 0.220703, 0.001953, 0.029297 }, -- 17 x 14
    brillo     = { 0.214844, 0.791016, 0.322266, 0.419922 }, -- 295 x 50
    fondo      = { 0.302734, 0.602539, 0.001953, 0.998047 }, -- 307 x 510 (en RegistroFondo)
    numero     = { 0.261719, 0.386719, 0.273438, 0.523438 }, -- 32 x 32 (en PuntosMision)
    numeroSel  = { 0.394531, 0.519531, 0.273438, 0.523438 },
}
local ICONOS = { -- en TiposMision
    grupo    = { 0.007812, 0.148438, 0.820312, 0.960938 },
    mazmorra = { 0.007812, 0.148438, 0.664062, 0.804688 },
    banda    = { 0.320312, 0.460938, 0.664062, 0.804688 },
    jcj      = { 0.789062, 0.929688, 0.195312, 0.335938 },
    diaria   = { 0.007812, 0.148438, 0.351562, 0.492188 },
    heroica  = { 0.164062, 0.304688, 0.195312, 0.335938 },
    fallida  = { 0.320312, 0.460938, 0.507812, 0.648438 },
}

Mapa.RECORTES, Mapa.ICONOS = R, ICONOS -- para la leyenda del mapa

local ANCHO = 330       -- ancho del panel, como en Retail
local BANDA = 29        -- franja de arriba (título del panel)
local FILA = 290        -- ancho de las filas
local GRIS = { 0.8, 0.8, 0.8 }

local function Recorte(t, archivo, c)
    t:SetTexture(archivo)
    t:SetTexCoord(c[1], c[2], c[3], c[4])
end

-- Marco de nueve piezas a partir de un recorte con esquinas de «borde» píxeles
local function NuevePiezas(f, archivo, c, ancho, alto, borde, capa)
    local l, r, t, b = c[1], c[2], c[3], c[4]
    local bx = (r - l) * borde / ancho
    local by = (b - t) * borde / alto
    local xs = { l, l + bx, r - bx, r }
    local ys = { t, t + by, b - by, b }
    local piezas = {}
    for fila = 1, 3 do
        for col = 1, 3 do
            local p = f:CreateTexture(nil, capa or 'BORDER')
            p:SetTexture(archivo)
            p:SetTexCoord(xs[col], xs[col + 1], ys[fila], ys[fila + 1])
            piezas[#piezas + 1] = p
        end
    end
    local tl, tc, tr, ml, mc, mr, bl, bc, br = unpack(piezas)
    for _, p in ipairs({ tl, tr, bl, br }) do p:SetWidth(borde); p:SetHeight(borde) end
    tl:SetPoint('TOPLEFT'); tr:SetPoint('TOPRIGHT'); bl:SetPoint('BOTTOMLEFT'); br:SetPoint('BOTTOMRIGHT')
    tc:SetPoint('TOPLEFT', tl, 'TOPRIGHT'); tc:SetPoint('BOTTOMRIGHT', tr, 'BOTTOMLEFT')
    bc:SetPoint('TOPLEFT', bl, 'TOPRIGHT'); bc:SetPoint('BOTTOMRIGHT', br, 'BOTTOMLEFT')
    ml:SetPoint('TOPLEFT', tl, 'BOTTOMLEFT'); ml:SetPoint('BOTTOMRIGHT', bl, 'TOPRIGHT')
    mr:SetPoint('TOPLEFT', tr, 'BOTTOMLEFT'); mr:SetPoint('BOTTOMRIGHT', br, 'TOPRIGHT')
    mc:SetPoint('TOPLEFT', tl, 'BOTTOMRIGHT'); mc:SetPoint('BOTTOMRIGHT', br, 'TOPLEFT')
    return piezas
end

-- Tipo de misión a partir de la etiqueta del juego (en español o inglés)
local function Tipo(etiqueta, diaria, completa)
    if completa == -1 then return 'fallida' end
    if diaria then return 'diaria' end
    if not etiqueta then return nil end
    local e = etiqueta:lower()
    if e:find('banda') or e:find('raid') then return 'banda' end
    if e:find('jcj') or e:find('pvp') then return 'jcj' end
    if e:find('heroic') then return 'heroica' end
    if e:find('mazmorra') or e:find('dungeon') then return 'mazmorra' end
    if e:find('grupo') or e:find('group') then return 'grupo' end
    return nil
end

-----------------------------------
-- Datos

local plegadas = {} -- zonas plegadas en el panel (por nombre), solo de esta sesión

-- Número de cada misión en el mapa actual: el mismo del punto del mapa
-- (las completas llevan «?»)
local function NumerosDelMapa()
    local numeros = {}
    for i = 1, (WorldMapFrame and WorldMapFrame.numQuests) or 0 do
        local f = _G['WorldMapQuestFrame' .. i]
        if f and f.questId and f.questId ~= 0 then
            local poi = f.poiIcon
            if f.completed then
                numeros[f.questId] = '?'
            elseif poi and poi.index then
                numeros[f.questId] = poi.index
            end
        end
    end
    return numeros
end

-- Con texto en el buscador: quedan las misiones cuyo título, objetivos o zona
-- lo contienen, y solo las pestañas que tienen alguna (desplegadas)
local function Coincide(texto, buscado)
    return texto and strlower(texto):find(buscado, 1, true) ~= nil
end
local function Filtrar(lista, buscado)
    local salida, cabecera = {}, nil
    for _, e in ipairs(lista) do
        if e.cabecera then
            cabecera = e
        else
            local si = Coincide(e.titulo, buscado) or Coincide(e.zona, buscado)
            for _, o in ipairs(e.objetivos) do si = si or Coincide(o.texto, buscado) end
            if si then
                if cabecera then
                    cabecera.plegada = nil
                    salida[#salida + 1] = cabecera
                    cabecera = nil
                end
                salida[#salida + 1] = e
            end
        end
    end
    return salida
end

function Mapa.EntradasPanel()
    local lista, misiones = {}, 0
    local zona
    local dinero = GetMoney and GetMoney() or 0
    for i = 1, GetNumQuestLogEntries() do
        local titulo, nivel, etiqueta, _, cabecera, plegada, completa, diaria, id = GetQuestLogTitle(i)
        if titulo then
            if cabecera then
                zona = titulo
                lista[#lista + 1] = { cabecera = true, indice = i, titulo = titulo,
                    plegada = plegada or plegadas[titulo] }
            else
                misiones = misiones + 1
                if Mapa.busqueda or not (zona and plegadas[zona]) then
                    local e = { indice = i, titulo = titulo, nivel = nivel, id = id,
                        tipo = Tipo(etiqueta, diaria, completa), objetivos = {} }
                    local cuantos = GetNumQuestLeaderBoards(i) or 0
                    local requerido = GetQuestLogRequiredMoney and GetQuestLogRequiredMoney(i) or 0
                    -- Igual que el mapa del juego: sin objetivos y con el dinero, está completa
                    e.completa = completa == 1 or (cuantos == 0 and dinero >= requerido and completa ~= -1)
                    if not e.completa then
                        for j = 1, cuantos do
                            local texto, _, hecho = GetQuestLogLeaderBoard(j, i)
                            if texto then e.objetivos[#e.objetivos + 1] = { texto = texto, hecho = hecho } end
                        end
                        if requerido > dinero and GetMoneyString then
                            e.objetivos[#e.objetivos + 1] = { texto = GetMoneyString(dinero) .. ' / ' .. GetMoneyString(requerido) }
                        end
                    end
                    e.zona = zona
                    lista[#lista + 1] = e
                end
            end
        end
    end
    if Mapa.busqueda then lista = Filtrar(lista, Mapa.busqueda) end
    return lista, misiones
end

local function IndicePorId(id)
    if not id then return nil end
    for i = 1, GetNumQuestLogEntries() do
        local _, _, _, _, cabecera, _, _, _, qid = GetQuestLogTitle(i)
        if not cabecera and qid == id then return i end
    end
end

-----------------------------------
-- Acciones

local function Seguir(indice)
    if IsQuestWatched(indice) then
        RemoveQuestWatch(indice)
    else
        local maximo = MAX_WATCHABLE_QUESTS or 25
        if GetNumQuestWatches and GetNumQuestWatches() >= maximo then
            if UIErrorsFrame and QUEST_WATCH_TOO_MANY then
                UIErrorsFrame:AddMessage(format(QUEST_WATCH_TOO_MANY, maximo), 1, 0.1, 0.1, 1)
            end
            return
        end
        AddQuestWatch(indice)
    end
    if WatchFrame_Update then WatchFrame_Update() end
    if Mapa.panel then Mapa.panel:Refrescar() end
end

-- Elegir una misión: si está en el mapa que se ve, se marca su punto;
-- si no, el mapa va a su zona
function Mapa.ElegirMision(e)
    Mapa.elegida = e.id
    local marcada
    for i = 1, (WorldMapFrame.numQuests or 0) do
        local f = _G['WorldMapQuestFrame' .. i]
        if f and f.questId == e.id and WorldMapFrame_SelectQuestFrame then
            WorldMapFrame_SelectQuestFrame(f)
            marcada = true
            break
        end
    end
    if not marcada and e.id and GetQuestWorldMapAreaID and WorldMap_OpenToQuest then
        local zona = GetQuestWorldMapAreaID(e.id)
        if zona and zona ~= 0 then WorldMap_OpenToQuest(e.id) end
    end
    if Mapa.panel then Mapa.panel:Refrescar() end
end

local function ClicMision(e, boton)
    if IsShiftKeyDown() then
        -- Con el chat abierto, enlaza la misión; si no, la sigue o deja de seguir
        local caja = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
        local enlace = GetQuestLink and GetQuestLink(e.indice)
        if caja and enlace then
            caja:Insert(enlace)
        else
            Seguir(e.indice)
        end
        return
    end
    -- Mientras se abre su mapa, la misión está «abriéndose»: si es una mazmorra o banda,
    -- el mapa no salta a la lista de jefes
    Mapa.abriendoMision = e.id
    Mapa.ElegirMision(e)
    if Mapa.panel then Mapa.panel:MostrarDetalle(e.id) end
    Mapa.abriendoMision = nil
end

local function ClicCabecera(e)
    local _, _, _, _, _, plegadaJuego = GetQuestLogTitle(e.indice)
    if plegadaJuego then
        -- Plegada en el registro del juego: se despliega allí
        plegadas[e.titulo] = nil
        ExpandQuestHeader(e.indice)
    else
        plegadas[e.titulo] = not plegadas[e.titulo] or nil
    end
    if Mapa.panel then Mapa.panel:Refrescar() end
end

-----------------------------------
-- Filas

local function NuevaCabecera(hijo)
    local b = CreateFrame('Button', nil, hijo)
    b:SetWidth(FILA - 1)
    b:SetHeight(22)
    -- Placa de la pestaña en tres piezas (los bordes de 18 no se estiran)
    local izq = b:CreateTexture(nil, 'BACKGROUND')
    local med = b:CreateTexture(nil, 'BACKGROUND')
    local der = b:CreateTexture(nil, 'BACKGROUND')
    local c = R.pestana
    local corte = (c[2] - c[1]) * 18 / 64
    izq:SetTexture(HOJA); izq:SetTexCoord(c[1], c[1] + corte, c[3], c[4])
    med:SetTexture(HOJA); med:SetTexCoord(c[1] + corte, c[2] - corte, c[3], c[4])
    der:SetTexture(HOJA); der:SetTexCoord(c[2] - corte, c[2], c[3], c[4])
    izq:SetWidth(18); der:SetWidth(18)
    izq:SetPoint('TOPLEFT'); izq:SetPoint('BOTTOMLEFT')
    der:SetPoint('TOPRIGHT'); der:SetPoint('BOTTOMRIGHT')
    med:SetPoint('TOPLEFT', izq, 'TOPRIGHT'); med:SetPoint('BOTTOMRIGHT', der, 'BOTTOMLEFT')

    b.texto = b:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    b.texto:SetPoint('LEFT', 9, 0)
    b.texto:SetPoint('RIGHT', -28, 0)
    b.texto:SetJustifyH('LEFT')
    b.flecha = b:CreateTexture(nil, 'ARTWORK')
    b.flecha:SetWidth(18); b.flecha:SetHeight(18)
    b.flecha:SetPoint('RIGHT', -6, 0)
    local luz = b:CreateTexture(nil, 'HIGHLIGHT')
    luz:SetAllPoints(med)
    luz:SetTexture(1, 1, 1, 0.08)
    b:RegisterForClicks('LeftButtonUp')
    b:SetScript('OnClick', function(self) ClicCabecera(self.entrada) end)
    return b
end

local function NuevaMision(hijo)
    local b = CreateFrame('Button', nil, hijo)
    b:SetWidth(FILA)
    b:RegisterForClicks('LeftButtonUp')

    b.brillo = b:CreateTexture(nil, 'BACKGROUND')
    Recorte(b.brillo, HOJA, R.brillo)
    b.brillo:SetBlendMode('ADD')
    b.brillo:SetPoint('TOPLEFT', -4, 2)
    b.brillo:SetPoint('BOTTOMRIGHT', 4, -2)
    b.brillo:Hide()

    -- Número de la misión en el mapa
    b.punto = b:CreateTexture(nil, 'ARTWORK')
    b.punto:SetWidth(32); b.punto:SetHeight(32)
    b.punto:SetPoint('TOPLEFT', -1, 7)
    b.numero = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    b.numero:SetFont(STANDARD_TEXT_FONT, 10, 'OUTLINE')
    b.numero:SetPoint('CENTER', b.punto, 'CENTER', 0, 1)

    b.titulo = b:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    b.titulo:SetPoint('TOPLEFT', 31, -2)
    b.titulo:SetWidth(FILA - 31 - 42)
    b.titulo:SetJustifyH('LEFT')

    b.tipo = b:CreateTexture(nil, 'ARTWORK')
    b.tipo:SetWidth(18); b.tipo:SetHeight(18)
    b.tipo:SetTexture(TIPOS)
    b.tipo:SetPoint('TOPRIGHT', -24, 0)

    -- Casilla de seguimiento
    b.casilla = CreateFrame('Button', nil, b)
    b.casilla:SetWidth(18); b.casilla:SetHeight(18)
    b.casilla:SetPoint('TOPRIGHT', -4, 0)
    local cuadro = b.casilla:CreateTexture(nil, 'ARTWORK')
    cuadro:SetWidth(14); cuadro:SetHeight(14)
    cuadro:SetPoint('CENTER')
    Recorte(cuadro, HOJA, R.casilla)
    b.marca = b.casilla:CreateTexture(nil, 'OVERLAY')
    b.marca:SetWidth(17); b.marca:SetHeight(14)
    b.marca:SetPoint('CENTER', 1, 1)
    Recorte(b.marca, HOJA, R.marca)
    b.casilla:SetScript('OnClick', function() Seguir(b.entrada.indice) end)
    b.casilla:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText(IsQuestWatched(b.entrada.indice) and 'Dejar de seguir' or 'Seguir en pantalla', 1, 1, 1)
        GameTooltip:Show()
    end)
    b.casilla:SetScript('OnLeave', function() GameTooltip:Hide() end)

    b.objetivos = {}
    b:SetScript('OnClick', function(self, boton) ClicMision(self.entrada, boton) end)
    b:SetScript('OnEnter', function(self)
        if self.entrada.id ~= Mapa.elegida then self.brillo:SetAlpha(0.5); self.brillo:Show() end
    end)
    b:SetScript('OnLeave', function(self)
        if self.entrada.id ~= Mapa.elegida then self.brillo:Hide() end
    end)
    return b
end

local function Objetivo(b, n)
    local o = b.objetivos[n]
    if not o then
        o = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
        o:SetJustifyH('LEFT')
        o:SetWidth(FILA - 31 - 20)
        b.objetivos[n] = o
    end
    return o
end

-----------------------------------
-- Panel

function Mapa.CrearPanel(nivel)
    local p = CreateFrame('Frame', 'RetailUIMapaMisiones', WorldMapFrame)
    p:SetWidth(ANCHO)
    p:SetFrameLevel(nivel)
    p:EnableMouse(true)
    p.factor = 1

    -- Engranaje: plegar o desplegar todas las zonas (solo en este panel)
    local engranaje = CreateFrame('Button', 'RetailUIMapaEngranaje', p)
    engranaje:SetWidth(16); engranaje:SetHeight(16)
    engranaje:SetPoint('TOPRIGHT', -10, -7)
    local icono = engranaje:CreateTexture(nil, 'ARTWORK')
    icono:SetAllPoints()
    icono:SetTexture(RUTA .. 'PanelFlechas')
    icono:SetTexCoord(0, 0.125, 0.25, 0.375)
    engranaje:SetHighlightTexture('Interface\\Buttons\\UI-Common-MouseHilight', 'ADD')
    engranaje:SetScript('OnClick', function(self)
        local cabeceras = {}
        for i = 1, GetNumQuestLogEntries() do
            local titulo, _, _, _, cabecera = GetQuestLogTitle(i)
            if cabecera and titulo then cabeceras[#cabeceras + 1] = titulo end
        end
        Mapa.AbrirMenu(self, {
            { texto = 'Plegar todas las zonas', ir = function()
                for _, t in ipairs(cabeceras) do plegadas[t] = true end
                p:Pedir()
            end },
            { texto = 'Desplegar todas las zonas', ir = function()
                for k in pairs(plegadas) do plegadas[k] = nil end
                for i = GetNumQuestLogEntries(), 1, -1 do
                    local _, _, _, _, cabecera, plegada = GetQuestLogTitle(i)
                    if cabecera and plegada then ExpandQuestHeader(i) end
                end
                p:Pedir()
            end },
        })
    end)
    engranaje:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText('Opciones del registro', 1, 1, 1)
        GameTooltip:Show()
    end)
    engranaje:SetScript('OnLeave', function() GameTooltip:Hide() end)
    p.engranaje = engranaje

    p.titulo = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    p.titulo:SetPoint('RIGHT', engranaje, 'LEFT', -6, 0)

    local caja = CreateFrame('EditBox', 'RetailUIMapaBuscar', p, 'InputBoxTemplate')
    caja:SetPoint('TOPLEFT', 14, -5)
    caja:SetPoint('RIGHT', p.titulo, 'LEFT', -12, 0)
    caja:SetHeight(20)
    caja:SetAutoFocus(false)
    caja:SetTextInsets(16, 16, 0, 0)
    caja:SetFontObject(GameFontHighlightSmall)
    local lupa = caja:CreateTexture(nil, 'OVERLAY')
    lupa:SetTexture('Interface\\Common\\UI-Searchbox-Icon')
    lupa:SetWidth(14); lupa:SetHeight(14)
    lupa:SetPoint('LEFT', 1, -1)
    lupa:SetVertexColor(0.6, 0.6, 0.6)
    caja.aviso = caja:CreateFontString(nil, 'ARTWORK', 'GameFontDisableSmall')
    caja.aviso:SetPoint('LEFT', 17, 0)
    caja.aviso:SetText('Buscar: misión, objetivo o zona')
    local borrar = CreateFrame('Button', nil, caja)
    borrar:SetWidth(14); borrar:SetHeight(14)
    borrar:SetPoint('RIGHT', -3, 0)
    borrar:SetNormalTexture('Interface\\FriendsFrame\\ClearBroadcastIcon')
    borrar:SetScript('OnClick', function() caja:SetText(''); caja:ClearFocus() end)
    borrar:Hide()
    caja:SetScript('OnTextChanged', function(self)
        local t = strtrim(self:GetText() or '')
        if t == '' then
            Mapa.busqueda = nil
            if not self:HasFocus() then self.aviso:Show() end
            borrar:Hide()
        else
            Mapa.busqueda = strlower(t)
            self.aviso:Hide()
            borrar:Show()
        end
        p:Pedir()
    end)
    caja:SetScript('OnEditFocusGained', function(self) self.aviso:Hide() end)
    caja:SetScript('OnEditFocusLost', function(self)
        if (self:GetText() or '') == '' then self.aviso:Show() end
    end)
    caja:SetScript('OnEscapePressed', function(self) self:ClearFocus() end)
    caja:SetScript('OnEnterPressed', function(self) self:ClearFocus() end)
    p.buscar = caja

    -- Zona de la lista, con el fondo del registro de Retail
    local area = CreateFrame('Frame', nil, p)
    area:SetPoint('TOPLEFT', 4, -BANDA - 2)
    area:SetPoint('BOTTOMRIGHT', -24, 8)
    p.area = area
    p.fondo = area:CreateTexture(nil, 'BACKGROUND')
    p.fondo:SetAllPoints()
    p.fondo:SetTexture(FONDO)
    local sombra = area:CreateTexture(nil, 'BORDER')
    Recorte(sombra, HOJA, R.sombra)
    sombra:SetPoint('BOTTOMLEFT'); sombra:SetPoint('BOTTOMRIGHT')
    sombra:SetHeight(66)

    -- Marco del registro alrededor de la lista
    local marco = CreateFrame('Frame', nil, area)
    marco:SetPoint('TOPLEFT', -3, 7)
    marco:SetPoint('BOTTOMRIGHT', 3, -6)
    marco:SetFrameLevel(area:GetFrameLevel() + 5)
    NuevePiezas(marco, HOJA, R.marco, 107, 107, 53, 'BORDER')
    local filigrana = marco:CreateTexture(nil, 'ARTWORK')
    Recorte(filigrana, HOJA, R.filigrana)
    filigrana:SetWidth(48); filigrana:SetHeight(19)
    filigrana:SetPoint('TOP', 0, 1)

    p.vacio = area:CreateFontString(nil, 'OVERLAY', 'GameFontDisable')
    p.vacio:SetPoint('CENTER')
    p.vacio:SetText('No tienes misiones.')

    -- Lista desplazable; la barra cae en el hueco de la derecha
    local desplazar = CreateFrame('ScrollFrame', 'RetailUIMapaMisionesDesplazar', area, 'UIPanelScrollFrameTemplate')
    desplazar:SetPoint('TOPLEFT', 6, -6)
    desplazar:SetPoint('BOTTOMRIGHT', -2, 6)
    desplazar.scrollBarHideable = true
    local hijo = CreateFrame('Frame', nil, desplazar)
    hijo:SetWidth(FILA)
    hijo:SetHeight(10)
    desplazar:SetScrollChild(hijo)
    desplazar:SetFrameLevel(marco:GetFrameLevel() + 1)
    p.desplazar, p.hijo = desplazar, hijo
    if DF.Herramientas and DF.Herramientas.FondoBarra then DF.Herramientas.FondoBarra(desplazar) end

    p.cabeceras, p.misiones = {}, {}

    -- Detalle de una misión: la plantilla del registro del juego (título,
    -- objetivos, descripción y recompensas) dentro del panel
    local det = CreateFrame('Frame', nil, area)
    det:SetAllPoints()
    det:SetFrameLevel(desplazar:GetFrameLevel())
    det:Hide()
    p.det = det
    local detDesplazar = CreateFrame('ScrollFrame', 'RetailUIMapaDetalleDesplazar', det, 'UIPanelScrollFrameTemplate')
    detDesplazar:SetPoint('TOPLEFT', 6, -6)
    detDesplazar:SetPoint('BOTTOMRIGHT', -2, 34)
    detDesplazar.scrollBarHideable = true
    local detHijo = CreateFrame('Frame', 'RetailUIMapaDetalleHijo', detDesplazar)
    detHijo:SetWidth(FILA)
    detHijo:SetHeight(10)
    detDesplazar:SetScrollChild(detHijo)
    p.detDesplazar, p.detHijo = detDesplazar, detHijo
    if DF.Herramientas and DF.Herramientas.FondoBarra then DF.Herramientas.FondoBarra(detDesplazar) end

    local function Boton(texto, ancho, alClic, ayuda)
        local H = DF.Herramientas
        if H and H.BotonTexto then return H.BotonTexto(det, texto, ancho, alClic, ayuda) end
        local b = CreateFrame('Button', nil, det, 'UIPanelButtonTemplate')
        b:SetWidth(ancho); b:SetHeight(22); b:SetText(texto); b:SetScript('OnClick', alClic)
        return b
    end
    local function Elegida() return IndicePorId(Mapa.detalleId) end
    p.abandonar = Boton('Abandonar', 92, function()
        local i = Elegida(); if not i then return end
        SelectQuestLogEntry(i)
        SetAbandonQuest()
        local objetos = GetAbandonQuestItems and GetAbandonQuestItems()
        if objetos then
            StaticPopup_Hide('ABANDON_QUEST')
            StaticPopup_Show('ABANDON_QUEST_WITH_ITEMS', GetAbandonQuestName(), objetos)
        else
            StaticPopup_Hide('ABANDON_QUEST_WITH_ITEMS')
            StaticPopup_Show('ABANDON_QUEST', GetAbandonQuestName())
        end
    end)
    p.abandonar:SetPoint('BOTTOMLEFT', det, 'BOTTOMLEFT', 6, 7)
    p.compartir = Boton('Compartir', 92, function()
        local i = Elegida(); if not i then return end
        SelectQuestLogEntry(i)
        QuestLogPushQuest()
    end, 'Compartir la misión con tu grupo')
    p.compartir:SetPoint('LEFT', p.abandonar, 'RIGHT', 4, 0)
    p.seguir = Boton('Seguir', 92, function()
        local i = Elegida(); if i then Seguir(i) end
    end)
    p.seguir:SetPoint('LEFT', p.compartir, 'RIGHT', 4, 0)

    -- Volver a la lista
    p.volver = CreateFrame('Button', nil, p, 'UIPanelButtonTemplate')
    p.volver:SetWidth(80); p.volver:SetHeight(20)
    p.volver:SetPoint('TOPLEFT', 6, -5)
    p.volver:SetText('< Volver')
    p.volver:SetScript('OnClick', function() p:MostrarDetalle(nil) end)
    p.volver:Hide()

    function p:MostrarDetalle(id)
        if id ~= Mapa.detalleId then self.irArriba = true end
        Mapa.detalleId = id
        self:Refrescar()
    end

    function p:RefrescarDetalle(indice)
        self.desplazar:Hide()
        self.vacio:Hide()
        self.titulo:Hide()
        self.buscar:Hide()
        self.engranaje:Hide()
        self.volver:Show()
        self.det:Show()
        SelectQuestLogEntry(indice)
        if QuestInfo_Display and QUEST_TEMPLATE_LOG then
            -- 'Stone': letra clara sobre el fondo oscuro del panel
            QuestInfo_Display(QUEST_TEMPLATE_LOG, self.detHijo, nil, nil, 'Stone')
        end
        self.seguir:SetText(IsQuestWatched(indice) and 'No seguir' or 'Seguir')
        local enGrupo = (GetNumPartyMembers and GetNumPartyMembers() or 0) > 0
        if enGrupo and GetQuestLogPushable and GetQuestLogPushable() then
            self.compartir:Enable()
        else
            self.compartir:Disable()
        end
        if self.irArriba then
            self.irArriba = nil
            local barra = _G['RetailUIMapaDetalleDesplazarScrollBar']
            if barra then barra:SetValue(0) end
        end
        -- La altura del contenido se mide en el cuadro siguiente, ya colocado
        self.medir = true
    end

    function p:Tamano(factor)
        self.factor = factor or 1
        if self:IsShown() then self:Refrescar() end
    end

    function p:Refrescar()
        self.pendiente = nil
        if Mapa.detalleId then
            local indice = IndicePorId(Mapa.detalleId)
            if indice then return self:RefrescarDetalle(indice) end
            Mapa.detalleId = nil -- se abandonó o se entregó
        end
        self.det:Hide()
        self.volver:Hide()
        self.titulo:Show()
        self.buscar:Show()
        self.engranaje:Show()
        self.desplazar:Show()
        local f = self.factor or 1
        local lista, cuantas = Mapa.EntradasPanel()
        local numeros = NumerosDelMapa()
        self.titulo:SetFont(FUENTE, math.floor(13 * f + 0.5))
        self.titulo:SetFormattedText('%d/%d', cuantas, MAX_QUESTLOG_QUESTS or 25)

        -- El fondo se recorta a la altura de la lista (no se estira)
        local alto = self.area:GetHeight()
        if type(alto) == 'number' and alto > 0 then
            local c = R.fondo
            local parte = math.min(alto / 510, 1)
            self.fondo:SetTexCoord(c[1], c[2], c[3], c[3] + (c[4] - c[3]) * parte)
        end

        local y, nc, nm = 0, 0, 0
        local anterior = 'nada'
        for _, e in ipairs(lista) do
            if e.cabecera then
                nc = nc + 1
                local b = self.cabeceras[nc] or NuevaCabecera(self.hijo)
                self.cabeceras[nc] = b
                b.entrada = e
                if anterior == 'mision' then y = y + 8 end
                b:ClearAllPoints()
                b:SetPoint('TOPLEFT', 0, -y)
                b.texto:SetFont(FUENTE, math.floor(12 * f + 0.5))
                b.texto:SetText(e.titulo)
                Recorte(b.flecha, HOJA, e.plegada and R.abrir or R.cerrar)
                b:Show()
                y = y + 24
                anterior = 'cabecera'
            else
                nm = nm + 1
                local b = self.misiones[nm] or NuevaMision(self.hijo)
                self.misiones[nm] = b
                b.entrada = e
                b.titulo:SetFont(FUENTE, math.floor(12 * f + 0.5))
                b.titulo:SetText(e.titulo)
                local color = GetQuestDifficultyColor and GetQuestDifficultyColor(e.nivel or 0)
                if color then b.titulo:SetTextColor(color.r, color.g, color.b) else b.titulo:SetTextColor(1, 0.82, 0) end
                -- Número del mapa, el signo de entrega si está completa, o un
                -- punto apagado si la misión es de otro mapa (al pulsarla se abre)
                local n = numeros[e.id] or (e.completa and '?')
                Recorte(b.punto, PUNTOS, e.id == Mapa.elegida and R.numeroSel or R.numero)
                b.numero:SetText(n or '•')
                if n == '?' then b.numero:SetTextColor(1, 0.82, 0) else b.numero:SetTextColor(1, 1, 1) end
                b.punto:SetAlpha(n and 1 or 0.55)
                b.numero:SetAlpha(n and 1 or 0.7)
                b.punto:Show(); b.numero:Show()
                if e.tipo and ICONOS[e.tipo] then
                    local c = ICONOS[e.tipo]
                    b.tipo:SetTexCoord(c[1], c[2], c[3], c[4])
                    b.tipo:Show()
                else
                    b.tipo:Hide()
                end
                if IsQuestWatched(e.indice) then b.marca:Show() else b.marca:Hide() end

                -- Objetivos debajo del título
                local alto = math.max(b.titulo:GetHeight(), 14) + 4
                local lineas = e.objetivos
                local n2 = 0
                if e.completa then
                    n2 = 1
                    local o = Objetivo(b, 1)
                    o:SetFont(FUENTE, math.floor(11 * f + 0.5))
                    o:SetText('Lista para entregar')
                    o:SetTextColor(0.2, 1, 0.2)
                    o:ClearAllPoints()
                    o:SetPoint('TOPLEFT', 31, -alto)
                    o:Show()
                    alto = alto + o:GetHeight() + 2
                else
                    for j, ob in ipairs(lineas) do
                        n2 = j
                        local o = Objetivo(b, j)
                        o:SetFont(FUENTE, math.floor(11 * f + 0.5))
                        o:SetText('- ' .. ob.texto)
                        if ob.hecho then o:SetTextColor(0.2, 1, 0.2) else o:SetTextColor(GRIS[1], GRIS[2], GRIS[3]) end
                        o:ClearAllPoints()
                        o:SetPoint('TOPLEFT', 31, -alto)
                        o:Show()
                        alto = alto + o:GetHeight() + 2
                    end
                end
                for j = n2 + 1, #b.objetivos do b.objetivos[j]:Hide() end
                alto = math.max(alto + 4, 26)
                b:SetHeight(alto)
                b:ClearAllPoints()
                b:SetPoint('TOPLEFT', 0, -y)
                if e.id and e.id == Mapa.elegida then b.brillo:SetAlpha(1); b.brillo:Show() else b.brillo:Hide() end
                b:Show()
                y = y + alto
                anterior = 'mision'
            end
        end
        for i = nc + 1, #self.cabeceras do self.cabeceras[i]:Hide() end
        for i = nm + 1, #self.misiones do self.misiones[i]:Hide() end
        self.hijo:SetHeight(math.max(y, 10))
        if self.vacio then
            self.vacio:SetText(Mapa.busqueda and 'Ninguna misión coincide con la búsqueda.' or 'No tienes misiones.')
            if #lista == 0 then self.vacio:Show() else self.vacio:Hide() end
        end
        if ScrollFrame_OnScrollRangeChanged then ScrollFrame_OnScrollRangeChanged(self.desplazar) end
    end

    -- Varias actualizaciones seguidas se juntan en una (al siguiente cuadro)
    function p:Pedir()
        if not self:IsVisible() then return end
        self.pendiente = true
    end
    p:SetScript('OnUpdate', function(self)
        if self.pendiente then self:Refrescar() end
        if self.medir then
            self.medir = nil
            local arriba = self.detHijo:GetTop()
            local abajo = QuestInfoSpacerFrame and QuestInfoSpacerFrame:GetBottom()
            if arriba and abajo then
                self.detHijo:SetHeight(math.max(arriba - abajo + 10, 10))
                if ScrollFrame_OnScrollRangeChanged then ScrollFrame_OnScrollRangeChanged(self.detDesplazar) end
            end
        end
    end)
    p:SetScript('OnShow', function(self) self:Refrescar() end)
    p:RegisterEvent('QUEST_LOG_UPDATE')
    p:RegisterEvent('QUEST_WATCH_UPDATE')
    p:SetScript('OnEvent', function(self) self:Pedir() end)
    p:Hide()

    -- Al cambiar el mapa cambian los números; al elegir un punto en el mapa se marca aquí
    if WorldMapFrame_UpdateQuests then
        hooksecurefunc('WorldMapFrame_UpdateQuests', function() p:Pedir() end)
    end
    -- Clic en el número de una misión sobre el mapa: su descripción en el panel (aunque se esté
    -- mirando la lista de jefes)
    if WorldMapFrame_DisplayQuestPOI then
        hooksecurefunc('WorldMapFrame_DisplayQuestPOI', function(f)
            local b = f and f.poiIcon
            if not b or b.retailClic then return end
            b.retailClic = true
            b:HookScript('OnClick', function()
                local id = WORLDMAP_SETTINGS and WORLDMAP_SETTINGS.selectedQuestId
                if not id or id == 0 then return end
                if Mapa.modo ~= 'misiones' then Mapa.CambiarModo('misiones') end
                if Mapa.panel and Mapa.panel.MostrarDetalle then Mapa.panel:MostrarDetalle(id) end
            end)
        end)
    end
    if WorldMapFrame_SelectQuestFrame then
        hooksecurefunc('WorldMapFrame_SelectQuestFrame', function(f)
            if f and f.questId and f.questId ~= 0 then
                Mapa.elegida = f.questId
                p:Pedir()
            end
        end)
    end
    -- Al cerrar el mapa se cierra el detalle: al volver a abrirlo sale la lista de tu zona
    WorldMapFrame:HookScript('OnHide', function()
        Mapa.detalleId = nil
        p.irArriba = true
    end)
    return p
end
