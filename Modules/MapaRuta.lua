-- Barra de ruta del mapa grande (como Retail): Mundo › Azeroth › Rasganorte ›
-- Bosque Canto de Cristal › piso. Cada parte lleva a ese mapa y la flecha
-- muestra los mapas hermanos. Reemplaza los menús de continente, zona y piso.
-- También el botón de filtros de la esquina del mapa.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Mapa = DF.Mapa

local HOJA = 'Interface\\AddOns\\RetailUI\\Textures\\Mapa\\RegistroMisiones'
local PESTANA = { 0.001953, 0.126953, 0.289062, 0.332031 } -- placa oscura 64 x 22, bordes de 18
local FUENTE = 'Fonts\\FRIZQT__.TTF'
local COSMICO, MUNDO, TERRALLENDE = -1, 0, 3

-----------------------------------
-- Datos de la ruta

local function Lista(...)
    local t = {}
    for i = 1, select('#', ...) do t[i] = select(i, ...) end
    return t
end

local function NombrePiso(i)
    local mapa = strupper(GetMapInfo and GetMapInfo() or '')
    local n = i
    if DungeonUsesTerrainMap and DungeonUsesTerrainMap() then n = i - 1 end
    return _G['DUNGEON_FLOOR_' .. mapa .. n] or string.format(FLOOR_NUMBER or 'Piso %d', i)
end

-- Partes de la ruta del mapa que se ve: { texto, ir = función, menu = mapas hijos }
-- Como en Retail, la flecha de cada parte despliega los mapas que tiene dentro.
function Mapa.Ruta()
    local c = GetCurrentMapContinent and GetCurrentMapContinent() or COSMICO
    local z = GetCurrentMapZone and GetCurrentMapZone() or 0
    local continentes = Lista(GetMapContinents())
    local function Opcion(texto, marcado, ir) return { texto = texto, marcado = marcado, ir = ir } end

    local enAzeroth = c == MUNDO or (c > 0 and c ~= TERRALLENDE)
    local partes = {}
    partes[1] = { texto = 'Mundo', ir = function() SetMapZoom(COSMICO) end, menu = {
        Opcion('Azeroth', enAzeroth, function() SetMapZoom(MUNDO) end),
        Opcion(continentes[TERRALLENDE] or 'Terrallende', c == TERRALLENDE, function() SetMapZoom(TERRALLENDE) end),
    } }
    if enAzeroth then
        local menu = {}
        for i, nombre in ipairs(continentes) do
            if i ~= TERRALLENDE then menu[#menu + 1] = Opcion(nombre, i == c, function() SetMapZoom(i) end) end
        end
        partes[#partes + 1] = { texto = 'Azeroth', ir = function() SetMapZoom(MUNDO) end, menu = menu }
    end
    local pisos = GetNumDungeonMapLevels and GetNumDungeonMapLevels() or 0
    local menuPisos
    if pisos > 0 then
        local actual = GetCurrentMapDungeonLevel()
        menuPisos = {}
        for i = 1, pisos do menuPisos[i] = Opcion(NombrePiso(i), i == actual, function() SetDungeonMapLevel(i) end) end
    end
    if c > 0 then
        local zonas = Lista(GetMapZones(c))
        local menuZonas = {}
        for i, nombre in ipairs(zonas) do
            menuZonas[i] = Opcion(nombre, i == z, function() SetMapZoom(c, i) end)
        end
        partes[#partes + 1] = { texto = continentes[c] or '?', ir = function() SetMapZoom(c) end,
            menu = #menuZonas > 0 and menuZonas or nil }
        if z > 0 then
            partes[#partes + 1] = { texto = zonas[z] or '?', ir = function() SetMapZoom(c, z) end, menu = menuPisos }
        end
    elseif c == COSMICO and (GetMapInfo and GetMapInfo() or 'Cosmic') ~= 'Cosmic' then
        -- Mapa de una mazmorra o banda
        partes[#partes + 1] = { texto = GetRealZoneText and GetRealZoneText() or '?', menu = menuPisos }
    end
    if menuPisos then
        -- El piso que se ve, al final
        partes[#partes + 1] = { texto = NombrePiso(math.max(GetCurrentMapDungeonLevel(), 1)) }
    end
    return partes
end

-----------------------------------
-- Menú desplegable

local menu = CreateFrame('Frame', 'RetailUIMapaRutaMenu', UIParent, 'UIDropDownMenuTemplate')
local opcionesMenu
local function IniciarMenu()
    for _, o in ipairs(opcionesMenu or {}) do
        local info = UIDropDownMenu_CreateInfo()
        info.text = o.texto
        info.checked = o.marcado
        info.isNotRadio = o.casilla
        info.keepShownOnClick = o.casilla
        info.notCheckable = o.marcado == nil and not o.casilla
        info.func = function() if o.ir then o.ir() end end
        UIDropDownMenu_AddButton(info)
    end
end

function Mapa.AbrirMenu(ancla, opciones)
    opcionesMenu = opciones
    UIDropDownMenu_Initialize(menu, IniciarMenu, 'MENU')
    ToggleDropDownMenu(1, nil, menu, ancla, 0, 0)
end

-----------------------------------
-- Barra de ruta

local function Placa(b)
    local corte = (PESTANA[2] - PESTANA[1]) * 18 / 64
    local izq = b:CreateTexture(nil, 'BACKGROUND')
    local med = b:CreateTexture(nil, 'BACKGROUND')
    local der = b:CreateTexture(nil, 'BACKGROUND')
    izq:SetTexture(HOJA); izq:SetTexCoord(PESTANA[1], PESTANA[1] + corte, PESTANA[3], PESTANA[4])
    med:SetTexture(HOJA); med:SetTexCoord(PESTANA[1] + corte, PESTANA[2] - corte, PESTANA[3], PESTANA[4])
    der:SetTexture(HOJA); der:SetTexCoord(PESTANA[2] - corte, PESTANA[2], PESTANA[3], PESTANA[4])
    izq:SetWidth(18); der:SetWidth(18)
    izq:SetPoint('TOPLEFT'); izq:SetPoint('BOTTOMLEFT')
    der:SetPoint('TOPRIGHT'); der:SetPoint('BOTTOMRIGHT')
    med:SetPoint('TOPLEFT', izq, 'TOPRIGHT'); med:SetPoint('BOTTOMRIGHT', der, 'BOTTOMLEFT')
end

local function NuevaParte(barra)
    local b = CreateFrame('Button', nil, barra)
    b:SetHeight(24)
    Placa(b)
    b.texto = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    b.texto:SetFont(FUENTE, 11)
    b.texto:SetPoint('LEFT', 10, 0)
    local luz = b:CreateTexture(nil, 'HIGHLIGHT')
    luz:SetPoint('TOPLEFT', 3, -3)
    luz:SetPoint('BOTTOMRIGHT', -3, 3)
    luz:SetTexture(1, 0.82, 0, 0.12)
    -- Flecha de los mapas hermanos
    b.flecha = CreateFrame('Button', nil, b)
    b.flecha:SetWidth(18); b.flecha:SetHeight(24)
    b.flecha:SetPoint('RIGHT', -4, 0)
    local t = b.flecha:CreateTexture(nil, 'ARTWORK')
    t:SetTexture('Interface\\Buttons\\Arrow-Down-Up')
    t:SetWidth(12); t:SetHeight(12)
    t:SetPoint('CENTER', 0, -2)
    b.flecha:SetHighlightTexture('Interface\\Buttons\\UI-Common-MouseHilight', 'ADD')
    b.flecha:SetScript('OnClick', function(self) Mapa.AbrirMenu(self, b.opciones) end)
    b:RegisterForClicks('LeftButtonUp')
    b:SetScript('OnClick', function(self)
        if self.ir then
            CloseDropDownMenus()
            self.ir()
        elseif self.opciones then
            Mapa.AbrirMenu(self.flecha, self.opciones)
        end
    end)
    return b
end

function Mapa.CrearRuta(ventana)
    local barra = CreateFrame('Frame', 'RetailUIMapaRuta', ventana)
    barra:SetPoint('TOPLEFT', ventana, 'TOPLEFT', 60, -31)
    barra:SetHeight(24)
    barra:SetWidth(600)
    barra:SetFrameLevel(ventana:GetFrameLevel() + 10)
    barra.partes = {}

    function barra:Refrescar()
        local ruta = Mapa.Ruta()
        local anterior
        for i, r in ipairs(ruta) do
            local b = self.partes[i] or NuevaParte(self)
            self.partes[i] = b
            b.texto:SetText(r.texto)
            -- La última parte es el mapa que se ve: no lleva a ningún lado
            b.ir = i < #ruta and r.ir or nil
            b.opciones = r.menu
            local ancho = math.ceil(b.texto:GetStringWidth()) + 22
            if b.opciones then b.flecha:Show(); ancho = ancho + 16 else b.flecha:Hide() end
            if i == #ruta then b.texto:SetTextColor(1, 0.82, 0) else b.texto:SetTextColor(1, 1, 1) end
            b:SetWidth(math.max(ancho, 50))
            b:ClearAllPoints()
            if anterior then b:SetPoint('LEFT', anterior, 'RIGHT', -2, 0) else b:SetPoint('LEFT', self, 'LEFT', 0, 0) end
            b:Show()
            anterior = b
        end
        for i = #ruta + 1, #self.partes do self.partes[i]:Hide() end
    end

    barra:RegisterEvent('WORLD_MAP_UPDATE')
    barra:SetScript('OnEvent', function(self) if self:IsVisible() then self:Refrescar() end end)
    barra:SetScript('OnShow', function(self) self:Refrescar() end)
    return barra
end

-----------------------------------
-- Botón de filtros (esquina de arriba a la derecha del mapa)

function Mapa.CrearFiltro()
    local b = CreateFrame('Button', 'RetailUIMapaFiltro', WorldMapFrame)
    b:SetWidth(32); b:SetHeight(32)
    b:SetPoint('TOPRIGHT', WorldMapDetailFrame, 'TOPRIGHT', -6, -6)
    b:SetFrameLevel((WORLDMAP_POI_FRAMELEVEL or 100) + 5)
    local fondo = b:CreateTexture(nil, 'BACKGROUND')
    fondo:SetTexture('Interface\\Minimap\\UI-Minimap-Background')
    fondo:SetWidth(20); fondo:SetHeight(20)
    fondo:SetPoint('TOPLEFT', 7, -5)
    local icono = b:CreateTexture(nil, 'ARTWORK')
    icono:SetTexture('Interface\\AddOns\\RetailUI\\Textures\\Mapa\\Filtro')
    icono:SetTexCoord(0, 0.75, 0, 0.75)
    icono:SetWidth(20); icono:SetHeight(20)
    icono:SetPoint('TOPLEFT', 7, -5)
    local aro = b:CreateTexture(nil, 'OVERLAY')
    aro:SetTexture('Interface\\Minimap\\MiniMap-TrackingBorder')
    aro:SetWidth(54); aro:SetHeight(54)
    aro:SetPoint('TOPLEFT')
    b:SetHighlightTexture('Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight', 'ADD')

    b:SetScript('OnClick', function(self)
        local db = Mapa.Ajustes() or {}
        Mapa.AbrirMenu(self, {
            { texto = 'Misiones en el mapa', casilla = true, marcado = db.objetivos and true or false,
                ir = function() Mapa.Cambiar('objetivos', not db.objetivos) end },
            { texto = 'Registro de misiones al lado', casilla = true, marcado = db.panel ~= false,
                ir = function() Mapa.Cambiar('panel', db.panel == false) end },
            { texto = 'Coordenadas', casilla = true, marcado = db.coordenadas and true or false,
                ir = function() Mapa.Cambiar('coordenadas', not db.coordenadas) end },
            { texto = 'Transparente al moverte', casilla = true, marcado = db.transparencia and true or false,
                ir = function() Mapa.Cambiar('transparencia', not db.transparencia) end },
        })
    end)
    b:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_LEFT')
        GameTooltip:SetText('Qué mostrar en el mapa', 1, 1, 1)
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    b:Hide()
    return b
end
