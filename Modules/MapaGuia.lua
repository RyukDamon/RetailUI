-- La Guía de aventuras dentro de la ventana del mapa. Dos vistas además del mapa: la cuadrícula
-- (tapa el mapa y el panel, con las pestañas Mazmorras y Bandas) y la portada de una mazmorra
-- (ilustración y descripción sobre el mapa, con los jefes del panel al lado). Al pulsar un jefe se
-- ve el mapa. Se abre con Mayús+J o con el botón del libro, al costado. En combate, con el mapa pequeño o sin
-- el módulo del mapa, la guía sigue abriendo en su propia ventana.
-- Se puede quitar este archivo: quedan las dos ventanas por separado.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Guia, Mapa = DF.Guia, DF.Mapa
if not (Guia and Mapa) then return end

local Vista = {}
DF.MapaGuia = Vista

local ANCHO, ALTO = 784, 428          -- lo que ocupan las páginas de la guía
local sueltaAlternar = Guia.Alternar
local tapa, marco, dentro, boton
local portada, hueco, viendo           -- la portada y el mapa que enseña
local puntos = {}                      -- dónde estaba cada pieza en su ventana

local function Sonido() if PlaySound then PlaySound('igCharacterInfoTab') end end
local function EnCombate() return InCombatLockdown and InCombatLockdown() end

local function MapaGrande()
    return not WORLDMAP_SETTINGS or WORLDMAP_SETTINGS.size ~= WORLDMAP_WINDOWED_SIZE
end

local function SePuede()
    if not Mapa.ventana or Mapa.desactivadoPor or not MapaGrande() then return false end
    return WorldMapFrame:IsShown() or not EnCombate()
end

function Vista.Activa() return dentro and true or false end

local function Piezas(f)
    local lista = { f.pagina }
    if f.libro then lista[#lista + 1] = f.libro end
    for _, p in ipairs(f.pestanas) do lista[#lista + 1] = p end
    return lista
end

-- Cuelga las piezas del marco de dentro del mapa
local function Meter(f)
    for i, p in ipairs(Piezas(f)) do
        if not puntos[p] then
            puntos[p] = {}
            for k = 1, p:GetNumPoints() do puntos[p][k] = { p:GetPoint(k) } end
        end
        p:SetParent(marco)
        p:SetFrameLevel(marco:GetFrameLevel() + 2)
        if i <= (f.libro and 2 or 1) then
            p:ClearAllPoints()
            p:SetAllPoints(marco)
        end
    end
    -- Mazmorras y Bandas cuelgan del borde de la ventana
    f.pestanas[1]:ClearAllPoints()
    f.pestanas[1]:SetPoint('TOPLEFT', marco, 'BOTTOMLEFT', 11, 2)
    for i = 2, #f.pestanas do
        f.pestanas[i]:ClearAllPoints()
        f.pestanas[i]:SetPoint('TOPLEFT', f.pestanas[i - 1], 'TOPRIGHT', -16, 0)
    end
end

local function Devolver(f)
    for _, p in ipairs(Piezas(f)) do
        if puntos[p] then
            p:SetParent(f)
            p:SetFrameLevel(f:GetFrameLevel() + 2)
            p:ClearAllPoints()
            for _, a in ipairs(puntos[p]) do p:SetPoint(unpack(a)) end
        end
    end
    for _, p in ipairs(f.pestanas) do p:SetFrameLevel(math.max(1, f:GetFrameLevel() - 1)) end
end

-- Las páginas llenan el hueco del mapa: se escalan por el alto y se ensanchan lo que sobre
local function Escalar()
    local izq, der = tapa:GetLeft(), tapa:GetRight()
    local arriba, fondo = tapa:GetTop(), tapa:GetBottom()
    local escala, ancho = 0.9, ANCHO
    if izq and der and arriba and fondo then
        escala = math.max(0.5, math.min((der - izq) / ANCHO, (arriba - fondo) / ALTO))
        ancho = math.max(ANCHO, math.floor((der - izq) / escala))
    end
    marco:SetScale(escala)
    marco:SetWidth(ancho)
    if Guia.Acomodar then Guia.Acomodar(ancho) end
end

-- En la cuadrícula no van los botones del costado
local function Costado()
    local c = Mapa.pestanas
    if not c then return end
    if dentro then c:Hide() elseif Mapa.panel and Mapa.panel:IsShown() then c:Show() end
end

-----------------------------------
-- La portada de una mazmorra

local function OcultarPortada()
    if not viendo then return end
    viendo = nil
    local d = Guia.Ventana().libro.derecha
    d:SetParent(Guia.Ventana().libro)
    d:SetScale(1)
    d:ClearAllPoints()
    for _, a in ipairs(puntos[d] or {}) do d:SetPoint(unpack(a)) end
    portada:Hide()
    if boton then boton:SetChecked(false) end
end

local function RefrescarBarra()
    if Mapa.ruta and Mapa.ruta:IsShown() then Mapa.ruta:Refrescar() end
end

-- Vuelve a la vista del mapa
function Vista.VerMapa()
    OcultarPortada()
    if not dentro then return end
    dentro = false
    Devolver(Guia.Ventana())
    if Guia.Acomodar then Guia.Acomodar() end
    tapa:Hide()
    Costado()
    if CloseDropDownMenus then CloseDropDownMenus() end
    if Mapa.ventana and Mapa.ventana:IsShown() then
        Mapa.ventana.titulo:SetText(Mapa.panel and Mapa.panel:IsShown() and 'Mapa y registro de misiones' or 'Mapa del mundo')
    end
    RefrescarBarra()
end

local function VerGuia()
    local f = Guia.Ventana()
    if not f then
        -- La primera vez la ventana no existe: se crea abriéndola y cerrándola
        sueltaAlternar()
        f = Guia.Ventana()
    end
    f:Hide()
    OcultarPortada()
    if not WorldMapFrame:IsShown() then ShowUIPanel(WorldMapFrame) end
    if not WorldMapFrame:IsShown() then return false end
    dentro = true
    tapa:Show()
    Escalar()
    Meter(f)
    Guia.Inicio()
    Guia.Elegir()
    Costado()
    RefrescarBarra()
    return true
end
Vista.VerGuia = VerGuia

-- La ilustración y la descripción sobre el mapa; los jefes, en el panel de al lado
function Vista.VerPortada(mapa)
    local f = Guia.Ventana()
    local P = DF.GuiaMazmorra
    if not (f and P and portada) then return end
    Vista.VerMapa()
    if not WorldMapFrame:IsShown() then ShowUIPanel(WorldMapFrame) end
    if Mapa.IrAMapa then Mapa.IrAMapa(mapa) end
    if Mapa.CambiarModo then Mapa.CambiarModo('jefes') end
    -- Se rellena la página de la mazmorra y se le toma prestado el lado derecho
    P.Abrir(f, mapa)
    f.libro:Hide()
    f.pagina:Show()
    local d = f.libro.derecha
    if not puntos[d] then
        puntos[d] = {}
        for k = 1, d:GetNumPoints() do puntos[d][k] = { d:GetPoint(k) } end
    end
    viendo = mapa
    portada:Show()
    local arriba, abajo = portada:GetTop(), portada:GetBottom()
    local escala = arriba and abajo and math.max(0.5, (arriba - abajo) / ALTO) or 1
    d:SetParent(hueco)
    d:SetScale(escala)
    d:ClearAllPoints()
    d:SetPoint('CENTER', hueco, 'CENTER', 0, 0)
    d:SetFrameLevel(hueco:GetFrameLevel() + 2)
    d:Show()
    if boton then boton:SetChecked(true) end
end

-- El botón del libro: portada de la mazmorra que se mira, o la cuadrícula
local function Librito()
    Sonido()
    if dentro then Vista.VerMapa() return end
    local mapa = Mapa.MapaActual and Mapa.MapaActual()
    if not viendo and mapa and Guia.DondeEsta(mapa) and MapaGrande() then
        if not Guia.Ventana() then sueltaAlternar(); Guia.Ventana():Hide() end
        Vista.VerPortada(mapa)
    elseif MapaGrande() then VerGuia()
    else sueltaAlternar() end
end

-- Una tarjeta, o las flechas de la barra, abren la portada de la mazmorra
local abrirSuelta = Guia.Abrir
function Guia.Abrir(mapa)
    if dentro then Sonido(); Vista.VerPortada(mapa) else abrirSuelta(mapa) end
end

function Guia.Alternar()
    if dentro then HideUIPanel(WorldMapFrame); Vista.VerMapa() return end
    local f = Guia.Ventana()
    if f and f:IsShown() then f:Hide() return end
    if SePuede() and VerGuia() then return end
    sueltaAlternar()
end
RetailUIGuia = Guia.Alternar

-----------------------------------
-- La barra de ruta del mapa

local rutaDelMapa = Mapa.Ruta

local function Hermanas(mapa)
    local _, tipo, exp = Guia.DondeEsta(mapa)
    local menu = {}
    for _, d in ipairs(exp and DF.DatosGuia[exp][tipo] or {}) do
        local id = d[1]
        menu[#menu + 1] = { texto = d[2], marcado = id == mapa, ir = function() Guia.Abrir(id); RefrescarBarra() end }
    end
    return menu
end

function Mapa.Ruta()
    if dentro and not MapaGrande() then Vista.VerMapa() end
    if not dentro then return rutaDelMapa() end
    Mapa.ventana.titulo:SetText('Guía de aventuras')
    local partes = { { texto = 'Principal', inicio = true, ir = function() Guia.Inicio(); RefrescarBarra() end } }
    local libro = Guia.Ventana().libro
    local d = libro and libro:IsShown() and Guia.DondeEsta(libro.mapa)
    if d then partes[#partes + 1] = { texto = d[2], menu = Hermanas(libro.mapa) } end
    return partes
end

-- Al entrar o salir de una mazmorra, la barra se entera
for _, nombre in ipairs({ 'Abrir', 'Inicio', 'Elegir' }) do hooksecurefunc(Guia, nombre, function()
    if dentro then RefrescarBarra() end
end) end

-----------------------------------
-- Piezas dentro del mapa

local function Crear()
    if tapa or not Mapa.ventana then return end
    local v = Mapa.ventana
    tapa = CreateFrame('Frame', 'RetailUIMapaGuia', WorldMapFrame)
    tapa:SetPoint('TOPLEFT', v, 'TOPLEFT', 3, -62)
    tapa:SetPoint('BOTTOMRIGHT', v, 'BOTTOMRIGHT', -3, 3)
    -- Una capa por encima: tapa el mapa, sus puntos y el panel
    tapa:SetFrameStrata('DIALOG')
    tapa:SetFrameLevel(1)
    tapa:EnableMouse(true)
    local fondo = tapa:CreateTexture(nil, 'BACKGROUND')
    fondo:SetAllPoints()
    fondo:SetTexture(0.05, 0.045, 0.04, 1)
    tapa:Hide()
    marco = CreateFrame('Frame', nil, tapa)
    marco:SetWidth(ANCHO); marco:SetHeight(ALTO)
    marco:SetPoint('CENTER')

    portada = CreateFrame('Frame', 'RetailUIMapaPortada', WorldMapFrame)
    portada:SetPoint('TOPLEFT', v, 'TOPLEFT', 3, -62)
    if Mapa.panel then portada:SetPoint('BOTTOMRIGHT', Mapa.panel, 'BOTTOMLEFT', 0, 0)
    else portada:SetPoint('BOTTOMRIGHT', v, 'BOTTOMRIGHT', -3, 3) end
    portada:SetFrameStrata('DIALOG')
    portada:SetFrameLevel(1)
    portada:EnableMouse(true)
    local hoja = portada:CreateTexture(nil, 'BACKGROUND')
    hoja:SetAllPoints()
    hoja:SetTexture('Interface\\AddOns\\RetailUI\\Textures\\Guia\\Libro')
    hoja:SetTexCoord(0.3833, 0.7666, 0, 0.830078125)
    hueco = CreateFrame('Frame', nil, portada)
    hueco:SetAllPoints()
    portada:Hide()

    -- El botón del libro, con los del costado
    local c = Mapa.pestanas
    if c and c.botones then
        boton = CreateFrame('CheckButton', 'RetailUIMapaPestanaGuia', c)
        boton:SetWidth(32); boton:SetHeight(32)
        local orilla = boton:CreateTexture(nil, 'BACKGROUND')
        orilla:SetTexture('Interface\\SpellBook\\SpellBook-SkillLineTab')
        orilla:SetWidth(64); orilla:SetHeight(64)
        orilla:SetPoint('TOPLEFT', -3, 11)
        boton:SetNormalTexture('Interface\\Icons\\INV_Misc_Book_09')
        boton:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')
        boton:SetCheckedTexture('Interface\\Buttons\\CheckButtonHilight', 'ADD')
        boton.modo, boton.nombre = 'guia', 'Guía de aventuras'
        boton:SetScript('OnEnter', function(self)
            GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
            GameTooltip:SetText(self.nombre, 1, 1, 1)
            GameTooltip:Show()
        end)
        boton:SetScript('OnLeave', function() GameTooltip:Hide() end)
        boton:SetScript('OnClick', Librito)
        -- Otra pestaña del costado vuelve al mapa
        for _, b in ipairs(c.botones) do b:HookScript('OnClick', OcultarPortada) end
        c.botones[#c.botones + 1] = boton
        if Mapa.AcomodarPestanas then Mapa.AcomodarPestanas() end
    end

    -- Pulsar un jefe, o cambiar de mapa, enseña el mapa
    if Mapa.ElegirJefe then hooksecurefunc(Mapa, 'ElegirJefe', OcultarPortada) end
    local cambios = CreateFrame('Frame', 'RetailUIMapaGuiaAvisos')
    cambios:RegisterEvent('WORLD_MAP_UPDATE')
    cambios:SetScript('OnEvent', function()
        if viendo and Mapa.MapaActual and Mapa.MapaActual() ~= viendo then OcultarPortada() end
    end)

    if Mapa.pestanas then
        Mapa.pestanas:HookScript('OnShow', function(self) if dentro then self:Hide() end end)
    end

    -- El botón « de la barra vuelve a las tarjetas
    local subir = Mapa.ruta and Mapa.ruta.subir
    if subir then
        local original = subir:GetScript('OnClick')
        subir:SetScript('OnClick', function(...)
            if dentro then Vista.VerMapa() else original(...) end
        end)
    end
    -- Cerrar el mapa devuelve la vista normal
    WorldMapFrame:HookScript('OnHide', Vista.VerMapa)
end
Vista.Crear = Crear

-- El mapa se arma al entrar al mundo; las piezas se agregan la primera vez que hacen falta
local alternar = Guia.Alternar
function Guia.Alternar() Crear(); return alternar() end
RetailUIGuia = Guia.Alternar
WorldMapFrame:HookScript('OnShow', Crear)
