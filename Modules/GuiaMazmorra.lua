-- Página de una mazmorra o banda en la Guía de aventuras, como la de Retail: el libro abierto con
-- los jefes a la izquierda y la ilustración, su descripción y «Mostrar mapa» a la derecha; arriba,
-- la barra «Principal > mazmorra». Se engancha a Guia.lua con Guia.RegistrarPaginas.
-- Se puede quitar este archivo: la guía se queda en la cuadrícula.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Guia = DF.Guia
if not Guia then return end

local Pagina = {}
DF.GuiaMazmorra = Pagina

local RUTA = 'Interface\\AddOns\\RetailUI\\Textures\\Guia\\'
local HOJA = RUTA .. 'Diario'
-- Piezas de la hoja del diario
local JEFE = {
    normal = { 0.00195313, 0.63671875, 0.21386719, 0.26757813 },
    pulsado = { 0.00195313, 0.63671875, 0.10253906, 0.15625000 },
    luz = { 0.00195313, 0.63671875, 0.15820313, 0.21191406 },
}
local PLACA = { 0.34570313, 0.84570313, 0.42871094, 0.49121094 }      -- tras el nombre de la mazmorra
-- El dibujo del botón es el del mapa de misiones del juego
local PLANO = 'Interface\\QuestFrame\\UI-QuestMap_Button'
local PLACA_MAPA = { 0.00195313, 0.33593750, 0.85253906, 0.90136719 }
local ALTO_JEFE, SEPARAR = 55, 2

local v                                -- la ventana de la guía

local function Sonido() if PlaySound then PlaySound('igMainMenuOptionCheckBoxOn') end end

local function Textura(padre, capa, archivo, coords, ancho, alto)
    local t = padre:CreateTexture(nil, capa)
    t:SetTexture(archivo)
    if coords then t:SetTexCoord(unpack(coords)) end
    if ancho then t:SetWidth(ancho); t:SetHeight(alto) end
    return t
end

local function Desplazable(padre, nombre, ancho, alto)
    local s = CreateFrame('ScrollFrame', nombre, padre, 'UIPanelScrollFrameTemplate')
    s:SetWidth(ancho); s:SetHeight(alto)
    local h = CreateFrame('Frame', nil, s)
    h:SetWidth(ancho); h:SetHeight(1)
    s:SetScrollChild(h)
    return s, h
end

local function AlInicio(s)
    if s.SetVerticalScroll then s:SetVerticalScroll(0) end
    if s.UpdateScrollChildRect then s:UpdateScrollChildRect() end
end

-----------------------------------
-- Jefes

-- Personajes de eventos que Atlas cuenta como jefes
local DE_EVENTO = { 'Cromi', 'Festival lunar', 'Amor en el aire', 'El Portal Oscuro' }

local function DeEvento(e)
    for _, texto in ipairs(DE_EVENTO) do
        if e.nombre:find(texto, 1, true) then return true end
    end
end

-- Objetos, lugares y personajes (Datos\Senales.lua)
local function Senal(mapa, e)
    local m = DF.Senales and DF.Senales[mapa]
    return m and m[e.n]
end

-- Los jefes de verdad: los que están en el mapa o tienen retrato, botín o habilidades
function Pagina.Jefes(mapa)
    local datos = DF.Jefes and DF.Jefes[mapa]
    local lista = {}
    if not datos then return lista end
    local M, H = DF.Mapa, DF.HabilidadesJefes
    for _, e in ipairs(datos[3]) do
        local x
        if M and M.PosicionJefe then x = M.PosicionJefe(mapa, e) else x = e.x end
        local sabido = (DF.RetratosJefes and DF.RetratosJefes[mapa] and DF.RetratosJefes[mapa][e.n])
            or (DF.BotinJefes and DF.BotinJefes[mapa] and DF.BotinJefes[mapa][e.n])
            or (H and H.por and e.npc and H.por[e.npc])
        if (x or sabido) and not DeEvento(e) and not Senal(mapa, e) then lista[#lista + 1] = e end
    end
    -- Sin datos de ninguno: las criaturas de la lista
    if #lista == 0 then
        for _, e in ipairs(datos[3]) do
            if (e.npc or e.miembros) and not DeEvento(e) and not Senal(mapa, e) then lista[#lista + 1] = e end
        end
    end
    return lista
end

local function Busto(mapa, e)
    local M = DF.Mapa
    return M and M.BustoJefe and M.BustoJefe(mapa, e) or (RUTA .. 'Jefe')
end

local function BotonJefe(i)
    local b = v.libro.jefes[i]
    if b then return b end
    b = CreateFrame('Button', nil, v.libro.listaHijo)
    b:SetWidth(325); b:SetHeight(ALTO_JEFE)
    local function Fondo(capa, coords)
        local t = Textura(b, capa, HOJA, coords)
        t:SetAllPoints()
        return t
    end
    b:SetNormalTexture(Fondo('BACKGROUND', JEFE.normal))
    b:SetPushedTexture(Fondo('BACKGROUND', JEFE.pulsado))
    local luz = Fondo('HIGHLIGHT', JEFE.luz)
    luz:SetBlendMode('ADD')
    b:SetHighlightTexture(luz)
    b.retrato = Textura(b, 'OVERLAY', nil, nil, 128, 64)
    b.retrato:SetPoint('TOPLEFT', -4, 10)
    b.nombre = b:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    b.nombre:SetPoint('LEFT', 105, -3)
    b.nombre:SetWidth(205)
    b.nombre:SetJustifyH('LEFT')
    v.libro.jefes[i] = b
    return b
end

-----------------------------------
-- La barra de arriba

local function BotonBarra(padre, nombre, ancho)
    local b = CreateFrame('Button', nombre, padre, 'UIPanelButtonTemplate')
    b:SetWidth(ancho); b:SetHeight(22)
    if DF.Buscador and DF.Buscador.VestirRojo then DF.Buscador.VestirRojo(b) end
    return b
end

-- Las demás de la misma pestaña y expansión
local function MenuHermanas()
    local _, tipo, exp = Guia.DondeEsta(v.libro.mapa)
    local e = exp and DF.DatosGuia[exp]
    for _, d in ipairs(e and e[tipo] or {}) do
        local info = UIDropDownMenu_CreateInfo()
        local mapa = d[1]
        info.text = d[2]
        info.checked = (mapa == v.libro.mapa)
        info.func = function() Guia.Abrir(mapa) end
        UIDropDownMenu_AddButton(info)
    end
end

local function CrearBarra()
    v.barra = CreateFrame('Frame', nil, v)
    v.barra:SetPoint('TOPLEFT', 66, -31)
    v.barra:SetWidth(520); v.barra:SetHeight(24)
    v.barra:SetFrameLevel(v:GetFrameLevel() + 10)
    v.principal = BotonBarra(v.barra, 'DFGuiaPrincipal', 90)
    v.principal:SetPoint('LEFT')
    v.principal:SetText('Principal')
    v.principal:SetScript('OnClick', function() Sonido(); Guia.Inicio() end)
    v.miga = BotonBarra(v.barra, 'DFGuiaMiga', 220)
    v.miga:SetPoint('LEFT', v.principal, 'RIGHT', 4, 0)
    v.miga.menu = CreateFrame('Frame', 'DFGuiaHermanas', v.miga, 'UIDropDownMenuTemplate')
    v.miga:SetScript('OnClick', function(self)
        Sonido()
        UIDropDownMenu_Initialize(self.menu, MenuHermanas, 'MENU')
        ToggleDropDownMenu(1, nil, self.menu, self, 0, 0)
    end)
    v.miga:Hide()
end

-----------------------------------
-- El mapa

local function MostrarMapa()
    local M = DF.Mapa
    if not (M and M.IrAMapa and WorldMapFrame) then return end
    if not WorldMapFrame:IsShown() then
        if InCombatLockdown and InCombatLockdown() then
            if DF.Herramientas.Aviso then DF.Herramientas.Aviso('En combate abre el mapa con su tecla.') end
            return
        end
        ShowUIPanel(WorldMapFrame)
    end
    -- Si la guía está dentro del mapa, se cambia de vista
    if DF.MapaGuia then DF.MapaGuia.VerMapa() end
    -- Después de abrirlo: al abrirse el juego pone tu zona
    M.IrAMapa(v.libro.mapa)
end

-----------------------------------
-- El libro

local function CrearLibro()
    local l = CreateFrame('Frame', nil, v)
    v.libro = l
    l:SetPoint('TOPLEFT', 8, -62)
    l:SetPoint('BOTTOMRIGHT', -8, 6)
    l:SetFrameLevel(v:GetFrameLevel() + 2)
    local fondo = Textura(l, 'BACKGROUND', RUTA .. 'Libro', { 0, 0.766601562, 0, 0.830078125 })
    fondo:SetAllPoints()

    -- Página izquierda: nombre y jefes
    l.titulo = l:CreateFontString(nil, 'ARTWORK', 'GameFontNormalLarge')
    l.titulo:SetPoint('TOPLEFT', 30, -16)
    l.titulo:SetWidth(340)
    l.titulo:SetJustifyH('LEFT')
    l.lista, l.listaHijo = Desplazable(l, 'DFGuiaJefes', 330, 372)
    l.lista:SetPoint('BOTTOMLEFT', 25, 4)
    l.jefes = {}

    -- Página derecha: ilustración con el nombre, «Mostrar mapa» y la descripción
    local d = CreateFrame('Frame', nil, l)
    d:SetWidth(390); d:SetHeight(425)
    d:SetPoint('BOTTOMRIGHT', -1, 2)
    l.derecha = d
    l.ilustracion = Textura(d, 'BACKGROUND', nil, nil, 390, 330)
    l.ilustracion:SetPoint('TOP', 3, -9)
    local placa = Textura(d, 'BORDER', HOJA, PLACA, 256, 64)
    placa:SetPoint('TOP', l.ilustracion, 'TOP', 0, -38)
    l.nombre = d:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    l.nombre:SetPoint('CENTER', placa, 'CENTER', 0, 1)
    l.nombre:SetWidth(320)
    if l.nombre.SetFont then l.nombre:SetFont('Fonts\\MORPHEUS.ttf', 22) end

    local m = CreateFrame('Button', 'DFGuiaMostrarMapa', d)
    l.mapaBoton = m
    m:SetWidth(48); m:SetHeight(32)
    m:SetPoint('BOTTOMLEFT', 33, 126)
    local base = Textura(m, 'BACKGROUND', HOJA, PLACA_MAPA, 171, 50)
    base:SetPoint('LEFT', -3, 5)
    local function Plano(capa, arriba, abajo)
        local t = Textura(m, capa, PLANO, { 0.125, 0.875, arriba, abajo })
        t:SetAllPoints()
        return t
    end
    m:SetNormalTexture(Plano('ARTWORK', 0, 0.5))
    m:SetPushedTexture(Plano('ARTWORK', 0.5, 1))
    local luz = Plano('HIGHLIGHT', 0, 0.5)
    luz:SetBlendMode('ADD')
    m:SetHighlightTexture(luz)
    local texto = m:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    texto:SetPoint('LEFT', m, 'RIGHT', 4, 0)
    texto:SetText('Mostrar mapa')
    m:SetScript('OnClick', function() Sonido(); MostrarMapa() end)

    l.historia, l.historiaHijo = Desplazable(d, 'DFGuiaHistoria', 315, 95)
    l.historia:SetPoint('BOTTOMLEFT', 35, 8)
    l.texto = l.historiaHijo:CreateFontString(nil, 'ARTWORK', 'GameFontBlack')
    l.texto:SetPoint('TOPLEFT')
    l.texto:SetWidth(315)
    l.texto:SetJustifyH('LEFT')
    l.texto:SetJustifyV('TOP')
    l:Hide()
end

-----------------------------------

-- En una página más ancha, cada lado se centra en su hoja
function Pagina.Acomodar(ancho)
    local l = v and v.libro
    if not l then return end
    local margen = math.floor((ancho - 784) / 4)
    l.titulo:ClearAllPoints(); l.titulo:SetPoint('TOPLEFT', 30 + margen, -16)
    l.lista:ClearAllPoints(); l.lista:SetPoint('BOTTOMLEFT', 25 + margen, 4)
    l.derecha:ClearAllPoints(); l.derecha:SetPoint('BOTTOMRIGHT', -1 - margen, 2)
end

function Pagina.Crear(ventana)
    v = ventana
    CrearBarra()
    CrearLibro()
end

function Pagina.Abrir(_, mapa)
    local d = Guia.DondeEsta(mapa)
    if not d then return end
    local l = v.libro
    l.mapa = mapa
    l.titulo:SetText(d[2])
    l.nombre:SetText(d[2])
    v.miga:SetText(d[2])
    v.miga:Show()

    local p = DF.GuiaPaginas and DF.GuiaPaginas[mapa]
    if p then
        l.ilustracion:SetTexture(RUTA .. 'Historia\\' .. p[1])
        l.ilustracion:SetTexCoord(0, 0.7617187, 0, 0.65625)
    end
    l.texto:SetText(p and p[2] or '')
    l.historiaHijo:SetHeight(math.max(1, (l.texto:GetStringHeight() or 0) + 4))

    local jefes = Pagina.Jefes(mapa)
    for i, e in ipairs(jefes) do
        local b = BotonJefe(i)
        b:ClearAllPoints()
        b:SetPoint('TOPLEFT', 0, -12 - (i - 1) * (ALTO_JEFE + SEPARAR))
        b.entrada = e
        b.retrato:SetTexture(Busto(mapa, e))
        b.nombre:SetText(e.nombre)
        b:Show()
    end
    for i = #jefes + 1, #l.jefes do l.jefes[i]:Hide() end
    l.listaHijo:SetHeight(math.max(1, 12 + #jefes * (ALTO_JEFE + SEPARAR)))
    l:Show()
    AlInicio(l.lista)
    AlInicio(l.historia)
end

function Pagina.Cerrar()
    if not v then return end
    v.libro:Hide()
    v.miga:Hide()
    if CloseDropDownMenus then CloseDropDownMenus() end
end

Guia.RegistrarPaginas(Pagina)
