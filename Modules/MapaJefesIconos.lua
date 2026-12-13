-- Editor del mapa: ventana para elegir el icono de un jefe que no tiene retrato
-- (clic derecho en el jefe, modo Colocar > «Elegir icono...»).
-- Iconos: los retratos que trae el addon y los iconos del juego de jefes, personajes y
-- criaturas (la lista de iconos de macros del juego, filtrada por nombre), con buscador.
-- Se guarda en Mapa.global.iconos y «Unir jefes.bat» lo pasa a Datos\Jefes.lua (icono = ...).
-- Herramienta de edición: si se quita este archivo, el mapa sigue mostrando los iconos elegidos.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Mapa = DF.Mapa
if not (Mapa and Mapa.RetratoJefe) then return end

local COLUMNAS, FILAS, LADO = 8, 6, 40

-- Retratos de la Guía de aventura que trae el addon (Textures\Mapa\Jefes)
local RETRATOS = {
    607534, 607540, 607542, 607547, 607559, 607567, 607573, 607585, 607589, 607590, 607591, 607592, 607593,
    607597, 607601, 607603, 607605, 607611, 607620, 607622, 607623, 607633, 607639, 607654, 607659, 607663,
    607667, 607671, 607672, 607674, 607678, 607679, 607685, 607687, 607688, 607690, 607702, 607706, 607708,
    607710, 607716, 607717, 607727, 607735, 607743, 607744, 607772, 607773, 607774, 607776, 607778, 607787,
    607790, 607797, 607798, 607802, 607809, 607821, 1378964, 1378967, 1378970, 1378972, 1378977, 1378979,
    1378980, 1378981, 1378984, 1378988, 1378989, 1378990, 1378991, 1378992, 1378994, 1379004, 1379005,
    1379007, 1379009, 1379010, 1379014, 1379019, 1379023, 1385713, 1385715, 1385717, 1385721, 1385727,
    1385731, 1385732, 1385733, 1385735, 1385736, 1385737, 1385738, 1385740, 1385742, 1385747, 1385748,
    1385752, 1385753, 1385754, 1385763, 1385765, 1385767, 1385770, 1385773, 1385774, 1390439, 1390440,
    1390442, 1390443, 7524258, 7526001,
}

-- Categorías: { nombre, partes del nombre del icono del juego } (retratos: los del addon)
local CATEGORIAS = {
    { 'Retratos' },
    { 'Jefes', { 'achievement_boss', 'achievement_dungeon', 'head_dragon', 'achievement_leader' } },
    { 'Personajes', { 'achievement_character', 'inv_misc_head_', 'achievement_leader' } },
    { 'Criaturas', { 'ability_hunter_pet', 'ability_creature', 'inv_misc_monster', 'ability_mount',
        'inv_pet_', 'spell_shadow_raisedead', 'spell_shadow_summon', 'ability_racial_bearform' } },
    { 'Todos', {} },
}

local Iconos = {}
Mapa.IconosJefe = Iconos

-----------------------------------
-- Guardar

local function Guardados()
    local g = Mapa.global
    if g then g.iconos = g.iconos or {} end
    return g and g.iconos
end

local function Refrescar()
    if Mapa.panel and Mapa.modo == 'jefes' then Mapa.panel:Refrescar() end
    if Mapa.RefrescarPuntos then Mapa.RefrescarPuntos() end
end

function Mapa.PonerIconoJefe(id, e, icono)
    local g = Guardados()
    if not g then return end
    g[Mapa.ClaveJefe(id, e)] = icono and { mapa = id, icono = icono } or nil
    Refrescar()
end

-----------------------------------
-- Lista de iconos

local juego -- iconos del juego (rutas), leídos una vez
local function IconosJuego()
    if juego then return juego end
    juego = {}
    local n = GetNumMacroIcons and GetNumMacroIcons() or 0
    for i = 1, n do
        local t = GetMacroIconInfo(i)
        if t then
            if not t:find('\\') then t = 'Interface\\Icons\\' .. t end
            juego[#juego + 1] = t
        end
    end
    return juego
end

-- Lista de la categoría k filtrada por el texto buscado
function Iconos.Lista(k, buscar)
    local cat = CATEGORIAS[k]
    buscar = buscar and buscar ~= '' and buscar:lower() or nil
    local r = {}
    if not cat[2] then
        for _, n in ipairs(RETRATOS) do r[#r + 1] = Mapa.RUTA_RETRATOS .. n .. '.blp' end
        return r
    end
    for _, t in ipairs(IconosJuego()) do
        local nombre = t:lower()
        local entra = #cat[2] == 0
        for _, parte in ipairs(cat[2]) do
            if nombre:find(parte, 1, true) then entra = true break end
        end
        if entra and (not buscar or nombre:find(buscar, 1, true)) then r[#r + 1] = t end
    end
    return r
end

-----------------------------------
-- Ventana

local ventana

local function NombreCorto(ruta)
    return (ruta:match('([^\\]+)$') or ruta):gsub('%.blp$', '')
end

local function Dibujar()
    local v = ventana
    v.lista = Iconos.Lista(v.categoria, v.buscar:GetText())
    local porPagina = COLUMNAS * FILAS
    local paginas = math.max(1, math.ceil(#v.lista / porPagina))
    v.pagina = math.max(1, math.min(v.pagina, paginas))
    for i, b in ipairs(v.botones) do
        local ruta = v.lista[(v.pagina - 1) * porPagina + i]
        b.ruta = ruta
        if ruta then
            Mapa.PonerRetratoEn(b.tex, ruta, ruta:find('^Interface\\Icons\\') ~= nil)
            b:Show()
        else
            b:Hide()
        end
    end
    v.paginas:SetText(v.pagina .. ' / ' .. paginas .. '   (' .. #v.lista .. ')')
    for k, c in ipairs(v.cats) do
        if k == v.categoria then c:LockHighlight() else c:UnlockHighlight() end
    end
    local actual, cuadrado = Mapa.RetratoJefe(v.mapa, v.e)
    if actual then Mapa.PonerRetratoEn(v.actual, actual, cuadrado)
    else
        local textura, recorte = Mapa.IconoTipo('jefe')
        v.actual:SetTexture(textura); v.actual:SetTexCoord(unpack(recorte))
    end
end
Iconos.Dibujar = Dibujar

local function Crear()
    local v = CreateFrame('Frame', 'RetailUIIconosJefe', UIParent)
    ventana = v
    v:SetWidth(COLUMNAS * (LADO + 4) + 36); v:SetHeight(FILAS * (LADO + 4) + 176)
    v:SetPoint('CENTER')
    v:SetFrameStrata('DIALOG')
    v:SetToplevel(true)
    v:EnableMouse(true); v:SetMovable(true); v:RegisterForDrag('LeftButton')
    v:SetScript('OnDragStart', v.StartMoving); v:SetScript('OnDragStop', v.StopMovingOrSizing)
    v:SetBackdrop({ bgFile = 'Interface\\DialogFrame\\UI-DialogBox-Background-Dark',
        edgeFile = 'Interface\\DialogFrame\\UI-DialogBox-Border', tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 } })
    tinsert(UISpecialFrames, 'RetailUIIconosJefe')
    local cerrar = CreateFrame('Button', nil, v, 'UIPanelCloseButton')
    cerrar:SetPoint('TOPRIGHT', -4, -4)
    -- Icono que tiene ahora y nombre del jefe
    v.actual = v:CreateTexture(nil, 'ARTWORK')
    v.actual:SetWidth(44); v.actual:SetHeight(44)
    v.actual:SetPoint('TOPLEFT', 20, -18)
    v.titulo = v:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    v.titulo:SetPoint('TOPLEFT', v.actual, 'TOPRIGHT', 10, -4)
    v.titulo:SetPoint('RIGHT', -34, 0)
    v.titulo:SetJustifyH('LEFT')
    v.sub = v:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    v.sub:SetPoint('TOPLEFT', v.titulo, 'BOTTOMLEFT', 0, -4)
    v.sub:SetText('Elige un icono parecido al jefe')
    -- Categorías
    v.cats = {}
    local anterior
    for k, cat in ipairs(CATEGORIAS) do
        local b = CreateFrame('Button', 'RetailUIIconosJefeCat' .. k, v, 'UIPanelButtonTemplate')
        b:SetHeight(20)
        b:SetText(cat[1])
        b:SetWidth(math.max(56, (b:GetFontString() and b:GetFontString():GetStringWidth() or 50) + 18))
        if anterior then b:SetPoint('LEFT', anterior, 'RIGHT', 2, 0) else b:SetPoint('TOPLEFT', 18, -72) end
        b:SetScript('OnClick', function() v.categoria, v.pagina = k, 1; Dibujar() end)
        v.cats[k] = b
        anterior = b
    end
    -- Buscador (en los iconos del juego)
    v.buscar = CreateFrame('EditBox', 'RetailUIIconosJefeBuscar', v, 'InputBoxTemplate')
    v.buscar:SetWidth(180); v.buscar:SetHeight(20)
    v.buscar:SetPoint('TOPLEFT', 26, -98)
    v.buscar:SetAutoFocus(false)
    v.buscar:SetScript('OnTextChanged', function() v.pagina = 1; Dibujar() end)
    v.buscar:SetScript('OnEscapePressed', function(self) self:ClearFocus() end)
    local lupa = v:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
    lupa:SetPoint('LEFT', v.buscar, 'RIGHT', 8, 0)
    lupa:SetText('Buscar (en inglés: dragon, orc...)')
    -- Cuadrícula
    v.botones = {}
    for i = 1, COLUMNAS * FILAS do
        local b = CreateFrame('Button', nil, v)
        b:SetWidth(LADO); b:SetHeight(LADO)
        local c, f = (i - 1) % COLUMNAS, math.floor((i - 1) / COLUMNAS)
        b:SetPoint('TOPLEFT', 18 + c * (LADO + 4), -126 - f * (LADO + 4))
        b.tex = b:CreateTexture(nil, 'ARTWORK')
        b.tex:SetAllPoints()
        b:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')
        b:SetScript('OnClick', function(self)
            if not self.ruta then return end
            Mapa.PonerIconoJefe(v.mapa, v.e, self.ruta)
            Dibujar()
        end)
        b:SetScript('OnEnter', function(self)
            if not self.ruta then return end
            GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
            GameTooltip:SetText(NombreCorto(self.ruta), 1, 1, 1)
            GameTooltip:AddLine('Clic: usarlo para este jefe', 0, 1, 0)
            GameTooltip:Show()
        end)
        b:SetScript('OnLeave', function() GameTooltip:Hide() end)
        v.botones[i] = b
    end
    -- Páginas (también con la rueda)
    local abajo = -126 - FILAS * (LADO + 4) - 6
    v.anterior = CreateFrame('Button', 'RetailUIIconosJefeAnterior', v, 'UIPanelButtonTemplate')
    v.anterior:SetWidth(30); v.anterior:SetHeight(20); v.anterior:SetText('‹')
    v.anterior:SetPoint('TOPLEFT', 18, abajo)
    v.anterior:SetScript('OnClick', function() v.pagina = v.pagina - 1; Dibujar() end)
    v.siguiente = CreateFrame('Button', 'RetailUIIconosJefeSiguiente', v, 'UIPanelButtonTemplate')
    v.siguiente:SetWidth(30); v.siguiente:SetHeight(20); v.siguiente:SetText('›')
    v.siguiente:SetPoint('LEFT', v.anterior, 'RIGHT', 4, 0)
    v.siguiente:SetScript('OnClick', function() v.pagina = v.pagina + 1; Dibujar() end)
    v.paginas = v:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    v.paginas:SetPoint('LEFT', v.siguiente, 'RIGHT', 8, 0)
    v:EnableMouseWheel(true)
    v:SetScript('OnMouseWheel', function(_, d) v.pagina = v.pagina - d; Dibujar() end)
    -- Volver al icono de los datos (o a la calavera)
    v.quitar = CreateFrame('Button', 'RetailUIIconosJefeQuitar', v, 'UIPanelButtonTemplate')
    v.quitar:SetWidth(110); v.quitar:SetHeight(20); v.quitar:SetText('Quitar icono')
    v.quitar:SetPoint('TOPRIGHT', -18, abajo)
    v.quitar:SetScript('OnClick', function()
        Mapa.PonerIconoJefe(v.mapa, v.e, nil)
        Dibujar()
    end)
    v.categoria, v.pagina = 1, 1
    v:Hide()
end

-- Abre la ventana para el jefe e del mapa id
function Mapa.ElegirIconoJefe(id, e)
    if not ventana then Crear() end
    ventana.mapa, ventana.e = id, e
    ventana.titulo:SetText(e.nombre)
    ventana:Show()
    Dibujar()
end
function Iconos.Ventana() return ventana end
