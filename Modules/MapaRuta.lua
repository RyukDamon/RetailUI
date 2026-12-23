-- Barra de ruta del mapa grande (como Retail): Mundo › Azeroth › Rasganorte ›
-- Bosque Canto de Cristal › piso. Cada parte lleva a ese mapa y la flecha
-- muestra los mapas hermanos. Reemplaza los menús de continente, zona y piso.
-- También el botón de filtros de la esquina del mapa.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Mapa = DF.Mapa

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
    if Mapa.propio then return string.format(FLOOR_NUMBER or 'Piso %d', i) end
    local mapa = strupper(GetMapInfo and GetMapInfo() or '')
    local n = i
    if DungeonUsesTerrainMap and DungeonUsesTerrainMap() then n = i - 1 end
    return _G['DUNGEON_FLOOR_' .. mapa .. n] or string.format(FLOOR_NUMBER or 'Piso %d', i)
end
Mapa.NombrePiso = NombrePiso

-- Partes de la ruta del mapa que se ve: { texto, ir = función, menu = mapas hermanos }
-- Como en Retail, la flecha de cada parte despliega los mapas de su mismo nivel.
-- Continente y zona de la entrada del mapa de mazmorra que se ve
-- (el juego los da como -1 y 0 dentro de una mazmorra)
local function DeInstancia()
    local datos = DF.DatosMapas
    local id = Mapa.MapaActual()
    local inst = datos and id and datos.instancias[id]
    if not inst then return end
    local zona = inst[2] and datos.zonas[inst[2]]
    if not zona then return nil, nil, inst[1] end
    local c = zona[1]
    for i, nombre in ipairs(Lista(GetMapZones(c))) do
        if nombre == zona[2] then return c, i, inst[1] end
    end
    return c, 0, inst[1]
end

-- Bandas y mazmorras de Rasganorte al final del desplegable de sus zonas (la lista es la de la
-- Guía de aventuras, Datos\Guia.lua; sin ella quedan solo las zonas)
local RASGANORTE = 4
local function AgregarInstancias(opciones)
    local actual = Mapa.MapaActual()
    for _, expansion in ipairs(DF.DatosGuia or {}) do
        if expansion.fondo == 'FondoRasganorte' then
            for _, seccion in ipairs({ { 'Bandas', expansion.bandas }, { 'Mazmorras', expansion.mazmorras } }) do
                opciones[#opciones + 1] = { texto = seccion[1], titulo = true }
                for _, m in ipairs(seccion[2]) do
                    local id = m[1]
                    opciones[#opciones + 1] = { texto = m[2], marcado = id == actual, ir = function() Mapa.IrAMapa(id) end }
                end
            end
        end
    end
end

function Mapa.Ruta()
    local c = GetCurrentMapContinent and GetCurrentMapContinent() or COSMICO
    local z = GetCurrentMapZone and GetCurrentMapZone() or 0
    local instancia
    if Mapa.propio then
        local ci, zi, nombre = DeInstancia()
        c, z, instancia = ci or COSMICO, zi or 0, nombre or '?'
    elseif c == COSMICO and (GetMapInfo and GetMapInfo() or 'Cosmic') ~= 'Cosmic' then
        local ci, zi, nombre = DeInstancia()
        instancia = nombre or (GetRealZoneText and GetRealZoneText()) or '?'
        if ci then c, z = ci, zi end
    end
    local continentes = Lista(GetMapContinents())
    local function Opcion(texto, marcado, ir) return { texto = texto, marcado = marcado, ir = ir } end

    local enAzeroth = c == MUNDO or (c > 0 and c ~= TERRALLENDE)
    local mundos = {
        Opcion('Azeroth', enAzeroth, function() SetMapZoom(MUNDO) end),
        Opcion(continentes[TERRALLENDE] or 'Terrallende', c == TERRALLENDE, function() SetMapZoom(TERRALLENDE) end),
    }
    local partes = {}
    partes[1] = { texto = 'Mundo', inicio = true, ir = function() SetMapZoom(COSMICO) end }
    if enAzeroth then
        partes[#partes + 1] = { texto = 'Azeroth', ir = function() SetMapZoom(MUNDO) end, menu = mundos }
    end
    if c > 0 then
        local hermanos
        if c == TERRALLENDE then
            hermanos = mundos
        else
            hermanos = {}
            for i, nombre in ipairs(continentes) do
                if i ~= TERRALLENDE then hermanos[#hermanos + 1] = Opcion(nombre, i == c, function() SetMapZoom(i) end) end
            end
        end
        partes[#partes + 1] = { texto = continentes[c] or '?', ir = function() SetMapZoom(c) end, menu = hermanos }
        if z > 0 then
            local zonas = Lista(GetMapZones(c))
            local menuZonas = {}
            for i, nombre in ipairs(zonas) do
                menuZonas[i] = Opcion(nombre, i == z and not instancia, function() SetMapZoom(c, i) end)
            end
            if c == RASGANORTE then AgregarInstancias(menuZonas) end
            partes[#partes + 1] = { texto = zonas[z] or '?', ir = function() SetMapZoom(c, z) end, menu = menuZonas }
        end
    end
    if instancia then
        -- Mapa de una mazmorra o banda
        partes[#partes + 1] = { texto = instancia }
    end
    local propio = Mapa.propio
    if propio and Mapa.Propio then
        local lista = Mapa.Propio.Pisos(propio.id)
        if #lista > 1 then
            local menu = {}
            for _, i in ipairs(lista) do
                menu[#menu + 1] = Opcion(NombrePiso(i), i == propio.piso, function() Mapa.IrAMapa(propio.id, i) end)
            end
            partes[#partes + 1] = { texto = NombrePiso(math.max(propio.piso, 1)), menu = menu }
        end
        return partes
    end
    local pisos = GetNumDungeonMapLevels and GetNumDungeonMapLevels() or 0
    if pisos > 1 then
        local actual = GetCurrentMapDungeonLevel()
        local menu = {}
        for i = 1, pisos do menu[i] = Opcion(NombrePiso(i), i == actual, function() SetDungeonMapLevel(i) end) end
        partes[#partes + 1] = { texto = NombrePiso(math.max(actual, 1)), menu = menu }
    end
    return partes
end

-----------------------------------
-- Menú desplegable

local menu = CreateFrame('Frame', 'RetailUIMapaRutaMenu', UIParent, 'UIDropDownMenuTemplate')
local opcionesMenu
local anclaAbierta -- dónde se abrió el menú (pulsar otra vez ahí lo cierra)
local vistaActiva, elegido -- menú con vista previa abierto, y si se eligió algo
local function IniciarMenu()
    for _, o in ipairs(opcionesMenu or {}) do
        local info = UIDropDownMenu_CreateInfo()
        info.text = o.texto
        info.checked = o.marcado
        info.isNotRadio = o.casilla
        info.keepShownOnClick = o.casilla
        info.notCheckable = o.marcado == nil and not o.casilla
        info.isTitle = o.titulo
        info.func = function()
            if not o.casilla then
                elegido = true
                CloseDropDownMenus(); anclaAbierta = nil
            end
            if o.ir then o.ir() end
        end
        UIDropDownMenu_AddButton(info)
    end
end

-- Vista previa: una opción puede traer «vista» (se llama al pasar el ratón por
-- ella) y la lista «alSalir» (se llama si el menú se cierra sin elegir nada)
local conVista
local function ActivarVista()
    if conVista ~= nil then return end
    conVista = true
    for i = 1, UIDROPDOWNMENU_MAXBUTTONS or 32 do
        local b = _G['DropDownList1Button' .. i]
        if b then
            b:HookScript('OnEnter', function(self)
                if not vistaActiva then return end
                if self.retailVista then self.retailVista()
                elseif vistaActiva.alSalir then vistaActiva.alSalir() end
            end)
        end
    end
    DropDownList1:HookScript('OnHide', function()
        local v = vistaActiva
        vistaActiva = nil
        for i = 1, UIDROPDOWNMENU_MAXBUTTONS or 32 do
            local b = _G['DropDownList1Button' .. i]
            if b then b.retailVista = nil end
        end
        if v and not elegido and v.alSalir then v.alSalir() end
    end)
end

-- El fondo del menú del juego deja ver lo de detrás (las filas del panel se leían a través)
local opaco
local function FondoOpaco()
    local marco = DropDownList1MenuBackdrop
    if not marco then return end
    if not opaco then
        opaco = marco:CreateTexture(nil, 'BACKGROUND')
        opaco:SetPoint('TOPLEFT', 4, -4)
        opaco:SetPoint('BOTTOMRIGHT', -4, 4)
        opaco:SetTexture(0.04, 0.04, 0.05, 1)
        DropDownList1:HookScript('OnHide', function() opaco:Hide() end)
    end
    opaco:Show()
end

function Mapa.AbrirMenu(ancla, opciones)
    -- Pulsar otra vez donde se abrió lo cierra
    if DropDownList1 and DropDownList1:IsShown() and anclaAbierta == ancla then
        CloseDropDownMenus()
        anclaAbierta = nil
        return
    end
    anclaAbierta = ancla
    opcionesMenu = opciones
    UIDropDownMenu_Initialize(menu, IniciarMenu, 'MENU')
    ToggleDropDownMenu(1, nil, menu, ancla, 0, 0)
    FondoOpaco()
    -- Cada botón del menú sabe su vista previa (el botón i es la opción i)
    elegido = false
    local hayVista = opciones.alSalir ~= nil
    for _, o in ipairs(opciones) do hayVista = hayVista or o.vista ~= nil end
    if hayVista and DropDownList1 then
        ActivarVista()
        for i = 1, UIDROPDOWNMENU_MAXBUTTONS or 32 do
            local b = _G['DropDownList1Button' .. i]
            if b then b.retailVista = opciones[i] and opciones[i].vista or nil end
        end
        vistaActiva = opciones
    end
end

-----------------------------------
-- Barra de ruta

-- Pestaña con punta de flecha (Textures\\Mapa\\Ruta, 128 x 32 por fila):
-- fila 1 marrón, fila 2 roja (Mundo), fila 3 brillo al pasar el ratón
local RUTA_TEX = 'Interface\\AddOns\\RetailUI\\Textures\\Mapa\\Ruta'
local PUNTA = 14
local function TresPiezas(b, capa, fila, modo)
    local t0, t1 = fila * 0.25, fila * 0.25 + 0.25
    local p = {}
    for k, c in ipairs({ { 0, 8 / 128 }, { 8 / 128, 100 / 128 }, { 100 / 128, 1 } }) do
        local t = b:CreateTexture(nil, capa)
        t:SetTexture(RUTA_TEX)
        t:SetTexCoord(c[1], c[2], t0, t1)
        if modo then t:SetBlendMode(modo) end
        p[k] = t
    end
    p[1]:SetWidth(8); p[3]:SetWidth(28)
    p[1]:SetPoint('TOPLEFT'); p[1]:SetPoint('BOTTOMLEFT')
    p[3]:SetPoint('TOPRIGHT'); p[3]:SetPoint('BOTTOMRIGHT')
    p[2]:SetPoint('TOPLEFT', p[1], 'TOPRIGHT'); p[2]:SetPoint('BOTTOMRIGHT', p[3], 'BOTTOMLEFT')
    return p
end
local function Placa(b)
    b.piezas = TresPiezas(b, 'BACKGROUND', 0)
    b.luz = TresPiezas(b, 'HIGHLIGHT', 2, 'ADD')
end
local function ColorPlaca(b, rojo)
    local t0 = rojo and 0.25 or 0
    for k, c in ipairs({ { 0, 8 / 128 }, { 8 / 128, 100 / 128 }, { 100 / 128, 1 } }) do
        b.piezas[k]:SetTexCoord(c[1], c[2], t0, t0 + 0.25)
    end
end

local function NuevaParte(barra)
    local b = CreateFrame('Button', nil, barra)
    b:SetHeight(26)
    Placa(b)
    b.texto = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    b.texto:SetFont(FUENTE, 11)
    b.texto:SetPoint('LEFT', 10, 0)
    -- Flecha de los mapas hermanos
    b.flecha = CreateFrame('Button', nil, b)
    b.flecha:SetWidth(18); b.flecha:SetHeight(24)
    b.flecha:SetPoint('RIGHT', -PUNTA, 0)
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
    barra:SetPoint('TOPLEFT', ventana, 'TOPLEFT', 60, -29)
    barra:SetPoint('RIGHT', ventana, 'RIGHT', -6, 0)
    barra:SetHeight(30)
    -- Franja oscura hundida detrás de las pestañas, como en Retail
    local fondo = barra:CreateTexture(nil, 'BACKGROUND')
    fondo:SetPoint('TOPLEFT', 0, 0)
    fondo:SetPoint('BOTTOMRIGHT', 0, 0)
    fondo:SetTexture(0, 0, 0, 0.55)
    local H = DF.Herramientas
    if H and H.Borde9 then H.Borde9(barra, 'interior') end
    barra:SetFrameLevel(ventana:GetFrameLevel() + 10)
    barra.partes = {}

    -- Botón « : sube un nivel (zona → continente → mundo), como Retail
    local subir = CreateFrame('Button', 'RetailUIMapaSubir', barra)
    subir:SetWidth(24); subir:SetHeight(24)
    subir:SetPoint('LEFT', barra, 'LEFT', 3, 0)
    subir:SetNormalTexture('Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up')
    subir:SetPushedTexture('Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Down')
    subir:SetDisabledTexture('Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Disabled')
    subir:SetHighlightTexture('Interface\\Buttons\\UI-Common-MouseHilight', 'ADD')
    subir:SetScript('OnClick', function()
        CloseDropDownMenus()
        if WorldMapZoomOutButton_OnClick then WorldMapZoomOutButton_OnClick() end
    end)
    subir:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_BOTTOM')
        GameTooltip:SetText('Subir un nivel', 1, 1, 1)
        GameTooltip:Show()
    end)
    subir:SetScript('OnLeave', function() GameTooltip:Hide() end)
    barra.subir = subir

    -- Botón «…»: junta las primeras partes cuando la ruta no cabe (como Retail)
    local mas = NuevaParte(barra)
    mas.texto:SetText('...')
    mas.texto:ClearAllPoints(); mas.texto:SetPoint('LEFT', PUNTA + 8, 0)
    ColorPlaca(mas, false)
    mas.flecha:Show()
    mas:Hide()
    barra.mas = mas

    -- Ancho de una parte según su texto y si lleva flecha
    local function Ancho(b, i, conFlecha)
        local ancho = math.ceil(b.texto:GetStringWidth()) + (i > 1 and PUNTA + 8 or 10) + PUNTA + 10
        if conFlecha then ancho = ancho + 16 end
        return math.max(ancho, 60)
    end

    function barra:Refrescar()
        local ruta = Mapa.Ruta()
        local anchos, total = {}, 0
        for i, r in ipairs(ruta) do
            local b = self.partes[i] or NuevaParte(self)
            self.partes[i] = b
            b.texto:SetText(r.texto)
            b:SetFrameLevel(self:GetFrameLevel() + 20 - i) -- la punta tapa a la siguiente
            b.flecha:SetFrameLevel(b:GetFrameLevel() + 1) -- la flecha, encima de su pestaña
            ColorPlaca(b, r.inicio)
            b.texto:ClearAllPoints()
            b.texto:SetPoint('LEFT', i > 1 and PUNTA + 8 or 10, 0)
            -- La última parte es el mapa que se ve: no lleva a ningún lado
            b.ir = i < #ruta and r.ir or nil
            b.opciones = r.menu
            if b.opciones then b.flecha:Show() else b.flecha:Hide() end
            if i == #ruta then b.texto:SetTextColor(1, 0.82, 0) else b.texto:SetTextColor(1, 1, 1) end
            anchos[i] = Ancho(b, i, b.opciones)
            b:SetWidth(anchos[i])
            total = total + anchos[i] - (i > 1 and PUNTA or 0)
        end
        -- Si no cabe, se esconden las partes desde la segunda (Mundo y la última siempre se ven)
        local libre = (self:GetWidth() or 0) - 34
        local escondidas = {}
        if libre > 0 and total > libre then
            total = total + Ancho(self.mas, 2, true) - PUNTA
            local k = 2
            while total > libre and k < #ruta do
                escondidas[#escondidas + 1] = { texto = ruta[k].texto, ir = ruta[k].ir }
                total = total - anchos[k] + PUNTA
                k = k + 1
            end
        end
        local anterior
        local function Poner(b)
            b:ClearAllPoints()
            if anterior then b:SetPoint('LEFT', anterior, 'RIGHT', -PUNTA, 0) else b:SetPoint('LEFT', self.subir, 'RIGHT', 2, 0) end
            b:Show()
            anterior = b
        end
        for i = 1, #ruta do
            local b = self.partes[i]
            if i > 1 and i <= #escondidas + 1 then
                b:Hide()
            else
                Poner(b)
                if i == 1 and #escondidas > 0 then
                    self.mas.opciones = escondidas
                    self.mas:SetWidth(Ancho(self.mas, 2, true))
                    self.mas:SetFrameLevel(self:GetFrameLevel() + 19)
                    self.mas.flecha:SetFrameLevel(self.mas:GetFrameLevel() + 1)
                    Poner(self.mas)
                end
            end
        end
        if #escondidas == 0 then self.mas:Hide() end
        for i = #ruta + 1, #self.partes do self.partes[i]:Hide() end
        -- En el mapa del mundo ya no hay a dónde subir
        if #ruta <= 1 then self.subir:Disable() else self.subir:Enable() end
    end

    -- Al cambiar el tamaño de la ventana (mapa chico o grande) se vuelve a acomodar
    barra:SetScript('OnSizeChanged', function(self) if self:IsVisible() then self:Refrescar() end end)

    barra:RegisterEvent('WORLD_MAP_UPDATE')
    barra:SetScript('OnEvent', function(self) if self:IsVisible() then self:Refrescar() end end)
    Mapa.AlCambiarMapa(function() if barra:IsVisible() then barra:Refrescar() end end)
    barra:SetScript('OnShow', function(self) self:Refrescar() end)
    return barra
end

-----------------------------------
-- Botón de filtros (esquina de arriba a la derecha del mapa)

-- Casillas del botón de filtros: { texto, campo de los ajustes } o { titulo = ... }.
-- Otros módulos del mapa agregan las suyas (MapaPuntos.lua).
Mapa.OPCIONES_FILTRO = {
    { 'Misiones en el mapa', 'objetivos' },
    { 'Registro de misiones al lado', 'panel' },
    { 'Coordenadas', 'coordenadas' },
    { 'Transparente al moverte', 'transparencia' },
}

function Mapa.CrearFiltro()
    local b = CreateFrame('Button', 'RetailUIMapaFiltro', WorldMapFrame)
    b:SetWidth(32); b:SetHeight(32)
    b:SetPoint('TOPRIGHT', Mapa.Marco(), 'TOPRIGHT', -6, -6)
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
        local opciones = {}
        for _, o in ipairs(Mapa.OPCIONES_FILTRO) do
            if o.titulo then
                opciones[#opciones + 1] = { texto = o.titulo, titulo = true }
            else
                local campo = o[2]
                opciones[#opciones + 1] = { texto = o[1], casilla = true, marcado = db[campo] and true or false,
                    ir = function() Mapa.Cambiar(campo, not db[campo]) end }
            end
        end
        Mapa.AbrirMenu(self, opciones)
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
