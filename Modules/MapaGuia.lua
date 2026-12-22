-- La Guía de aventuras dentro de la ventana del mapa: una sola ventana con dos vistas. Las páginas
-- de la guía (cuadrícula, libro y pestañas) se cuelgan de un marco que tapa el mapa y el panel, y la
-- barra de ruta del mapa pasa a ser «Principal > mazmorra». En combate, con el mapa pequeño o sin
-- el módulo del mapa, la guía sigue abriendo en su propia ventana.
-- Se puede quitar este archivo: quedan las dos ventanas por separado.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Guia, Mapa = DF.Guia, DF.Mapa
if not (Guia and Mapa) then return end

local Vista = {}
DF.MapaGuia = Vista

local ANCHO, ALTO = 784, 428          -- lo que ocupan las páginas de la guía
local sueltaAlternar = Guia.Alternar
local tapa, marco, abajo, dentro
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
    -- Mazmorras y Bandas siguen a las pestañas Mapa y Guía, colgando del borde de la ventana
    for i, p in ipairs(f.pestanas) do
        p:ClearAllPoints()
        if i > 1 then p:SetPoint('TOPLEFT', f.pestanas[i - 1], 'TOPRIGHT', -16, 0)
        elseif abajo then p:SetPoint('TOPLEFT', abajo[1], 'TOPRIGHT', 12, 0)
        else p:SetPoint('TOPLEFT', marco, 'BOTTOMLEFT', 11, 2) end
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

local function PintarAbajo()
    if not (abajo and Guia.PintarPestana) then return end
    Guia.PintarPestana(abajo[1], not dentro)
    Guia.PintarPestana(abajo[2], dentro)
    -- Dentro de la guía solo quedan Mapa, Mazmorras y Bandas, sin los botones del costado
    if dentro then abajo[2]:Hide() else abajo[2]:Show() end
    local costado = Mapa.pestanas
    if costado then
        if dentro then costado:Hide() elseif Mapa.panel and Mapa.panel:IsShown() then costado:Show() end
    end
end

local function RefrescarBarra()
    if Mapa.ruta and Mapa.ruta:IsShown() then Mapa.ruta:Refrescar() end
end

-- Vuelve a la vista del mapa
function Vista.VerMapa()
    if not dentro then return end
    dentro = false
    Devolver(Guia.Ventana())
    if Guia.Acomodar then Guia.Acomodar() end
    tapa:Hide()
    PintarAbajo()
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
    if not WorldMapFrame:IsShown() then ShowUIPanel(WorldMapFrame) end
    if not WorldMapFrame:IsShown() then return false end
    dentro = true
    tapa:Show()
    Escalar()
    Meter(f)
    Guia.Elegir()
    PintarAbajo()
    RefrescarBarra()
    return true
end
Vista.VerGuia = VerGuia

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

    -- Pestañas «Mapa» y «Guía» colgando de la ventana, siempre a la vista
    abajo = {}
    for i, texto in ipairs({ 'Mapa', 'Guía' }) do
        local p = CreateFrame('Button', 'RetailUIMapaAbajo' .. i, v)
        p:SetFrameLevel(v:GetFrameLevel() + 12)
        p:SetWidth(90)
        p.texto = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
        p.texto:SetText(texto)
        p.i = p:CreateTexture(nil, 'BACKGROUND'); p.i:SetPoint('BOTTOMLEFT'); p.i:SetWidth(35)
        p.d = p:CreateTexture(nil, 'BACKGROUND'); p.d:SetPoint('BOTTOMRIGHT'); p.d:SetWidth(37)
        p.c = p:CreateTexture(nil, 'BACKGROUND')
        p.c:SetPoint('BOTTOMLEFT', p.i, 'BOTTOMRIGHT'); p.c:SetPoint('BOTTOMRIGHT', p.d, 'BOTTOMLEFT')
        if i == 1 then p:SetPoint('TOPLEFT', v, 'BOTTOMLEFT', 19, 2)
        else p:SetPoint('TOPLEFT', abajo[1], 'TOPRIGHT', -16, 0) end
        abajo[i] = p
    end
    abajo[1]:SetScript('OnClick', function() Sonido(); Vista.VerMapa() end)
    abajo[2]:SetScript('OnClick', function()
        if dentro then return end
        Sonido()
        if MapaGrande() then VerGuia() else sueltaAlternar() end
    end)
    PintarAbajo()

    if Mapa.pestanas then
        Mapa.pestanas:HookScript('OnShow', function(self) if dentro then self:Hide() end end)
    end

    -- El botón « de la barra vuelve a las tarjetas
    local subir = Mapa.ruta and Mapa.ruta.subir
    if subir then
        local original = subir:GetScript('OnClick')
        subir:SetScript('OnClick', function(...)
            if dentro then Guia.Inicio(); RefrescarBarra() else original(...) end
        end)
    end
    -- Las pestañas del mapa y cerrar el mapa devuelven la vista normal
    if Mapa.CambiarModo then hooksecurefunc(Mapa, 'CambiarModo', Vista.VerMapa) end
    WorldMapFrame:HookScript('OnHide', Vista.VerMapa)
end
Vista.Crear = Crear

-- El mapa se arma al entrar al mundo; las piezas se agregan la primera vez que hacen falta
local alternar = Guia.Alternar
function Guia.Alternar() Crear(); return alternar() end
RetailUIGuia = Guia.Alternar
WorldMapFrame:HookScript('OnShow', Crear)
