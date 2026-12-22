-- Ventana «Guía de aventuras», como la de Retail: pestañas Mazmorras y Bandas, desplegable de
-- expansión y una cuadrícula de tarjetas. Los datos están en Datos\Guia.lua y el arte (de la
-- Guía de aventura de World of Warcraft) en Textures\Guia. Se abre con /guia o con Mayús+J.
-- Se puede quitar este archivo (con Datos\Guia.lua y Textures\Guia): no lo usa nadie más.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas

local Guia = {}
DF.Guia = Guia

-- Nombres en el menú de teclas del juego (Bindings.xml)
BINDING_HEADER_RETAILUI = 'Retail UI'
BINDING_NAME_RETAILUI_GUIA = 'Guía de aventuras'

local RUTA = 'Interface\\AddOns\\RetailUI\\Textures\\Guia\\'
local ANCHO, ALTO = 800, 496           -- medida de EncounterJournal
local COLUMNAS, TARJETA_ANCHO, TARJETA_ALTO, HUECO_X, HUECO_Y = 4, 174, 96, 9, 8
local PESTANAS = { { 'mazmorras', 'Mazmorras' }, { 'bandas', 'Bandas' } }
-- Marco de la tarjeta, en la hoja del diario (UI-EJ-DungeonButton)
local MARCO = {
    normal = { 0.00195313, 0.34179688, 0.42871094, 0.52246094 },
    pulsado = { 0.00195313, 0.34179688, 0.33300781, 0.42675781 },
    luz = { 0.34570313, 0.68554688, 0.33300781, 0.42675781 },
}

local f
local tipo = 'mazmorras'
local elegida                          -- número de la expansión en DF.DatosGuia
local anchoPagina = ANCHO - 16         -- más ancha dentro de la ventana del mapa

local function Expansiones() return DF.DatosGuia or {} end

-- La de tu nivel, la primera vez
local function DeTuNivel()
    local nivel = UnitLevel and UnitLevel('player') or 80
    local n = nivel >= 68 and 3 or nivel >= 58 and 2 or 1
    return math.min(n, #Expansiones())
end

local function Sonido(s) if PlaySound then PlaySound(s) end end

-----------------------------------
-- Tarjetas

local function Tarjeta(i)
    local b = f.tarjetas[i]
    if b then return b end
    b = CreateFrame('Button', nil, f.hijo)
    b:SetWidth(TARJETA_ANCHO); b:SetHeight(TARJETA_ALTO)
    b.imagen = b:CreateTexture(nil, 'BACKGROUND')
    b.imagen:SetAllPoints()
    local function Marco(capa, coords)
        local t = b:CreateTexture(nil, capa)
        t:SetTexture(RUTA .. 'Diario')
        t:SetTexCoord(unpack(coords))
        t:SetAllPoints()
        return t
    end
    b:SetNormalTexture(Marco('ARTWORK', MARCO.normal))
    b:SetPushedTexture(Marco('ARTWORK', MARCO.pulsado))
    b:SetHighlightTexture(Marco('HIGHLIGHT', MARCO.luz))
    b.nombre = b:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    b.nombre:SetPoint('TOP', b, 'TOP', 0, -9)
    b.nombre:SetWidth(TARJETA_ANCHO - 16)
    b.nombre:SetJustifyH('CENTER')
    if b.nombre.SetFont then b.nombre:SetFont('Fonts\\MORPHEUS.ttf', 15) end
    b.nombre:SetShadowColor(0, 0, 0, 1)
    b.nombre:SetShadowOffset(1, -1)
    b.nombre:SetTextColor(1, 0.82, 0)
    b:SetScript('OnClick', function(self) Guia.Abrir(self.mapa) end)
    f.tarjetas[i] = b
    return b
end

local function Pintar()
    local e = Expansiones()[elegida]
    if not e then return end
    f.fondo:SetTexture(RUTA .. e.fondo)
    f.seccion:SetText(tipo == 'bandas' and 'Bandas' or 'Mazmorras')
    UIDropDownMenu_SetText(f.desplegable, e.nombre)
    local lista = e[tipo] or {}
    -- Las columnas que quepan, centradas
    local libre = anchoPagina - 48 - 8
    local columnas = math.max(COLUMNAS, math.floor((libre + 4) / (TARJETA_ANCHO + 4)))
    local hueco = math.min(HUECO_X, math.floor((libre - columnas * TARJETA_ANCHO) / (columnas - 1)))
    local sobra = libre - columnas * TARJETA_ANCHO - (columnas - 1) * hueco
    local borde = 4 + (sobra > 8 and math.floor(sobra / 2) or 0)
    f.hijo:SetWidth(libre + 8)
    for i, d in ipairs(lista) do
        local b = Tarjeta(i)
        local col, fila = (i - 1) % columnas, math.floor((i - 1) / columnas)
        b:ClearAllPoints()
        b:SetPoint('TOPLEFT', f.hijo, 'TOPLEFT', borde + col * (TARJETA_ANCHO + hueco), -fila * (TARJETA_ALTO + HUECO_Y))
        b.mapa = d[1]
        b.nombre:SetText(d[2])
        if d[3] then
            b.imagen:SetTexture(RUTA .. 'Tarjetas\\' .. d[3])
            b.imagen:SetTexCoord(0, 0.68359375, 0, 0.7421875)
        else
            -- Sin tarjeta: fondo liso y el nombre
            b.imagen:SetTexture(0.08, 0.06, 0.05, 1)
            b.imagen:SetTexCoord(0, 1, 0, 1)
        end
        b:Show()
    end
    for i = #lista + 1, #f.tarjetas do f.tarjetas[i]:Hide() end
    f.hijo:SetHeight(math.max(1, math.ceil(#lista / columnas) * (TARJETA_ALTO + HUECO_Y)))
    if f.desplazar.UpdateScrollChildRect then f.desplazar:UpdateScrollChildRect() end
end

-----------------------------------
-- Página de una mazmorra o banda (GuiaMazmorra.lua se engancha aquí; sin él, solo la cuadrícula)

local paginas
function Guia.RegistrarPaginas(p) paginas = p end

local function Cerrar()
    if paginas then paginas.Cerrar(f) end
    f.pagina:Show()
end

function Guia.Abrir(mapa)
    if not (paginas and mapa) then return end
    Sonido('igMainMenuOptionCheckBoxOn')
    f.pagina:Hide()
    paginas.Abrir(f, mapa)
end

-- Vuelve a la cuadrícula
function Guia.Inicio()
    Cerrar()
end

-- La pestaña y la expansión de una mazmorra
function Guia.DondeEsta(mapa)
    for i, e in ipairs(Expansiones()) do
        for _, p in ipairs(PESTANAS) do
            for _, d in ipairs(e[p[1]] or {}) do
                if d[1] == mapa then return d, p[1], i end
            end
        end
    end
end

-----------------------------------
-- Pestañas de abajo

-- Con el arte de Retail que trae el buscador; sin él, las del juego
local function PintarPestana(p, activa)
    local B = DF.Buscador
    if B and DF.BuscadorArte then
        local alto = activa and 42 or 36
        local pre = activa and 'activa' or 'pestana'
        for _, k in ipairs({ { p.i, 'I' }, { p.c, 'C' }, { p.d, 'D' } }) do
            B.Poner(k[1], pre .. k[2])
            k[1]:SetHeight(alto)
        end
        p:SetHeight(alto)
    else
        local ruta = 'Interface\\PaperDollInfoFrame\\UI-CHARACTER-' .. (activa and 'ActiveTab' or 'InActiveTab')
        p.i:SetTexture(ruta); p.i:SetTexCoord(0, 0.15625, 0, 1)
        p.c:SetTexture(ruta); p.c:SetTexCoord(0.15625, 0.84375, 0, 1)
        p.d:SetTexture(ruta); p.d:SetTexCoord(0.84375, 1, 0, 1)
        p.i:SetHeight(32); p.c:SetHeight(32); p.d:SetHeight(32)
        p:SetHeight(32)
    end
    p.texto:SetPoint('CENTER', p, 'CENTER', 0, activa and 2 or 1)
    if activa then p.texto:SetTextColor(1, 1, 1) else p.texto:SetTextColor(1, 0.82, 0) end
end

Guia.PintarPestana = PintarPestana

local function PintarPestanas()
    for i, p in ipairs(f.pestanas) do PintarPestana(p, PESTANAS[i][1] == tipo) end
end

local function Pestana(i)
    local p = CreateFrame('Button', 'DFGuiaPestana' .. i, f)
    p:SetFrameLevel(math.max(1, f:GetFrameLevel() - 1))
    p.texto = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    p.texto:SetText(PESTANAS[i][2])
    p:SetWidth(math.max(90, math.floor((p.texto:GetStringWidth() or 60) + 40)))
    p.i = p:CreateTexture(nil, 'BACKGROUND'); p.i:SetPoint('BOTTOMLEFT'); p.i:SetWidth(35)
    p.d = p:CreateTexture(nil, 'BACKGROUND'); p.d:SetPoint('BOTTOMRIGHT'); p.d:SetWidth(37)
    p.c = p:CreateTexture(nil, 'BACKGROUND')
    p.c:SetPoint('BOTTOMLEFT', p.i, 'BOTTOMRIGHT'); p.c:SetPoint('BOTTOMRIGHT', p.d, 'BOTTOMLEFT')
    if i == 1 then
        p:SetPoint('BOTTOMLEFT', f, 'BOTTOMLEFT', 19, -30)
    else
        p:SetPoint('BOTTOMLEFT', f.pestanas[i - 1], 'BOTTOMRIGHT', -16, 0)
    end
    p:SetScript('OnClick', function()
        if tipo == PESTANAS[i][1] and f.pagina:IsShown() then return end
        Sonido('igCharacterInfoTab')
        Guia.Elegir(PESTANAS[i][1])
    end)
    return p
end

-----------------------------------
-- La ventana

local function MenuExpansiones()
    for i, e in ipairs(Expansiones()) do
        local info = UIDropDownMenu_CreateInfo()
        info.text = e.nombre
        info.checked = (i == elegida)
        info.func = function() Guia.Elegir(nil, i) end
        UIDropDownMenu_AddButton(info)
    end
end

local function Crear()
    if f then return f end
    elegida = elegida or DeTuNivel()
    f = CreateFrame('Frame', 'DFGuia', UIParent)
    f:SetWidth(ANCHO); f:SetHeight(ALTO)
    f:SetFrameStrata('HIGH')
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag('LeftButton')
    f:SetScript('OnDragStart', function(self) self:StartMoving() end)
    f:SetScript('OnDragStop', function(self) self:StopMovingOrSizing() end)
    f:SetPoint('TOPLEFT', UIParent, 'TOPLEFT', 16, -104)
    local retrato = H.Material and H.Material(f, true)
    if retrato then retrato:SetTexture(RUTA .. 'Retrato') end
    tinsert(UISpecialFrames, 'DFGuia')

    -- Contenido: el fondo de la expansión, con el título y el desplegable
    f.pagina = CreateFrame('Frame', nil, f)
    f.pagina:SetPoint('TOPLEFT', 8, -62)
    f.pagina:SetPoint('BOTTOMRIGHT', -8, 6)
    f.pagina:SetFrameLevel(f:GetFrameLevel() + 2)
    f.fondo = f.pagina:CreateTexture(nil, 'BACKGROUND')
    f.fondo:SetAllPoints()
    f.seccion = f.pagina:CreateFontString(nil, 'ARTWORK', 'GameFontNormalLarge')
    f.seccion:SetPoint('TOPLEFT', 20, -15)

    f.desplegable = CreateFrame('Frame', 'DFGuiaExpansion', f.pagina, 'UIDropDownMenuTemplate')
    f.desplegable:SetPoint('TOPRIGHT', -8, -8)
    UIDropDownMenu_SetWidth(f.desplegable, 160)
    UIDropDownMenu_Initialize(f.desplegable, MenuExpansiones)
    if DF.Buscador and DF.Buscador.VestirDesplegable then DF.Buscador.VestirDesplegable(f.desplegable) end

    f.desplazar = CreateFrame('ScrollFrame', 'DFGuiaDesplazar', f.pagina, 'UIPanelScrollFrameTemplate')
    f.desplazar:SetPoint('TOPLEFT', 14, -50)
    f.desplazar:SetPoint('BOTTOMRIGHT', -34, 8)
    f.hijo = CreateFrame('Frame', nil, f.desplazar)
    f.hijo:SetWidth(COLUMNAS * TARJETA_ANCHO + (COLUMNAS - 1) * HUECO_X + 8)
    f.hijo:SetHeight(1)
    f.desplazar:SetScrollChild(f.hijo)
    f.tarjetas = {}

    -- Título y X por encima del borde de metal
    f.arriba = CreateFrame('Frame', nil, f)
    f.arriba:SetAllPoints()
    f.arriba:SetFrameLevel(f:GetFrameLevel() + 12)
    f.titulo = f.arriba:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    f.titulo:SetPoint('TOPLEFT', 58, -6)
    f.titulo:SetPoint('TOPRIGHT', -24, -6)
    f.titulo:SetText('Guía de aventuras')
    f.cerrar = CreateFrame('Button', nil, f.arriba, 'UIPanelCloseButton')
    f.cerrar:SetPoint('TOPRIGHT', 4, 4)
    f.cerrar:SetScript('OnClick', function() f:Hide() end)

    f.pestanas = {}
    for i = 1, #PESTANAS do f.pestanas[i] = Pestana(i) end
    if paginas then paginas.Crear(f) end
    f.pagina:Show()
    f:SetScript('OnShow', function() Sonido('igCharacterInfoOpen') end)
    f:SetScript('OnHide', function() Sonido('igCharacterInfoClose') end)
    f:Hide()
    return f
end

-- Cambia de pestaña ('mazmorras' o 'bandas') o de expansión
function Guia.Elegir(otroTipo, expansion)
    Crear()
    tipo = otroTipo or tipo
    elegida = expansion or elegida
    -- Cambiar de pestaña o de expansión vuelve a la cuadrícula
    if otroTipo or expansion then Cerrar() end
    if f.desplazar.SetVerticalScroll then f.desplazar:SetVerticalScroll(0) end
    PintarPestanas()
    Pintar()
end

function Guia.Estado() return tipo, elegida end

-- El ancho de las páginas (MapaGuia.lua las ensancha); sin número, el de la ventana suelta
function Guia.Acomodar(ancho)
    anchoPagina = math.max(ANCHO - 16, ancho or 0)
    if not f then return end
    if paginas and paginas.Acomodar then paginas.Acomodar(anchoPagina) end
    if elegida then Pintar() end
end
Guia.Ventana = function() return f end

function Guia.Alternar()
    Crear()
    if f:IsShown() then f:Hide() return end
    Guia.Elegir()
    f:Show()
end

-- La usa la tecla de Bindings.xml
RetailUIGuia = Guia.Alternar

-----------------------------------
-- Tecla: Mayús+J, como en Retail. Se pone una sola vez por personaje, y solo si está libre y la
-- guía no tiene ya otra; después manda lo que elijas en Esc > Teclas.
local TECLA, ACCION = 'SHIFT-J', 'RETAILUI_GUIA'
local ajustes

local function PonerTecla()
    if not (DF.db and SetBinding and GetCurrentBindingSet) then return true end
    if InCombatLockdown and InCombatLockdown() then return false end
    ajustes = ajustes or DF.db:RegisterNamespace('Guia', { char = {} }).char
    if ajustes.tecla then return true end
    local juego = GetCurrentBindingSet()
    if juego ~= 1 and juego ~= 2 then return false end
    if not GetBindingKey(ACCION) then
        local otra = GetBindingAction(TECLA)
        if otra and otra ~= '' then
            if H.Aviso then H.Aviso('Mayús+J ya está en uso. Puedes ponerle otra tecla a la Guía de aventuras en Esc > Teclas > Retail UI, o abrirla con /guia.') end
        elseif SetBinding(TECLA, ACCION) then
            SaveBindings(juego)
        else
            return false
        end
    end
    ajustes.tecla = true
    return true
end

local espera = CreateFrame('Frame')
Guia.Espera = espera
espera:RegisterEvent('PLAYER_ENTERING_WORLD')
espera:RegisterEvent('PLAYER_REGEN_ENABLED')
espera:SetScript('OnEvent', function(self)
    if PonerTecla() then self:UnregisterAllEvents() end
end)

SLASH_DFGUIA1 = '/guia'
SlashCmdList['DFGUIA'] = Guia.Alternar
