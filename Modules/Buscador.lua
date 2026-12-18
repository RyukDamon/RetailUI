-- Buscador de grupo como en Retail: una sola ventana con pestañas abajo («Mazmorras y bandas»
-- y «Jugador contra jugador»), columna azul con botones grandes a la izquierda y el contenido a
-- la derecha. Medidas, colores y arte tomados de la interfaz de Retail (PVEFrame, Blizzard_PVPUI).
-- Solo cambia el aspecto: lo que se manda y la información siguen viniendo del juego, con las
-- piezas de las ventanas de 3.3.5 (BuscadorMazmorras.lua, BuscadorJcJ.lua).
-- Se puede quitar este archivo (y los Buscador*.lua): vuelven las ventanas del juego.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas

local B = {}
DF.Buscador = B

local RUTA = 'Interface\\AddOns\\RetailUI\\Textures\\Buscador\\'
B.RUTA = RUTA
local ANCHO, ALTO = 563, 428            -- PVE_FRAME_BASE_WIDTH y alto de PVEFrame
B.ANCHO, B.ALTO = ANCHO, ALTO
local PESTANAS = { 'Mazmorras y bandas', 'Jugador contra jugador' }

-----------------------------------
-- Piezas de arte

-- Pone en la textura t la pieza «nombre» de la hoja (Modules\BuscadorArte.lua)
function B.Poner(t, nombre)
    local a = DF.BuscadorArte and DF.BuscadorArte[nombre]
    if not (t and a) then return end
    t:SetTexture(RUTA .. 'Piezas')
    t:SetTexCoord(a[1], a[2], a[3], a[4])
end

function B.Pieza(padre, capa, nombre, ancho, alto)
    local t = padre:CreateTexture(nil, capa or 'ARTWORK')
    B.Poner(t, nombre)
    local a = DF.BuscadorArte and DF.BuscadorArte[nombre]
    if ancho or a then t:SetWidth(ancho or a[5]) end
    if alto or a then t:SetHeight(alto or a[6]) end
    return t
end

-- Textura de un archivo suelto con coordenadas (las de la interfaz de Retail)
local function Suelta(padre, capa, archivo, l, r, t, b)
    local x = padre:CreateTexture(nil, capa or 'ARTWORK')
    x:SetTexture(RUTA .. archivo)
    x:SetTexCoord(l or 0, r or 1, t or 0, b or 1)
    return x
end
B.Suelta = Suelta

local function Sitio(t, ancla, padre, x, y, ancho, alto)
    t:SetPoint(ancla, padre, ancla, x, y)
    if ancho then t:SetWidth(ancho) end
    if alto then t:SetHeight(alto) end
    return t
end

-- Botón rojo de Retail (128-redbutton): izquierda, centro y derecha; pulsado y apagado
local ROJO = { normal = { 'rojoI', 'rojoC', 'rojoD' }, pulsado = { 'rojoIPulsado', 'rojoCPulsado', 'rojoDPulsado' },
    apagado = { 'rojoIApagado', 'rojoCApagado', 'rojoDApagado' } }

local function Encendido(b)
    local e = b.IsEnabled and b:IsEnabled()
    return e == 1 or e == true
end
B.Encendido = Encendido

local function PintarRojo(b, estado)
    local p = ROJO[estado] or ROJO.normal
    B.Poner(b.rojo[1], p[1]); B.Poner(b.rojo[2], p[2]); B.Poner(b.rojo[3], p[3])
end

-- Viste de rojo un botón (propio o del juego): esconde su dibujo y pone el de Retail
function B.VestirRojo(b)
    if b.rojo then return b end
    -- Lo que dibuja el botón del juego, antes de agregar lo nuestro
    for _, r in ipairs({ b:GetRegions() }) do
        if r.GetObjectType and r:GetObjectType() == 'Texture' then r:SetAlpha(0) end
    end
    for _, k in ipairs({ 'GetNormalTexture', 'GetPushedTexture', 'GetDisabledTexture', 'GetHighlightTexture' }) do
        local t = b[k] and b[k](b)
        if t then t:SetAlpha(0) end
    end
    local alto = 22
    local i = b:CreateTexture(nil, 'BACKGROUND')
    i:SetPoint('TOPLEFT'); i:SetPoint('BOTTOMLEFT'); i:SetWidth(57 * alto / 64)
    local d = b:CreateTexture(nil, 'BACKGROUND')
    d:SetPoint('TOPRIGHT'); d:SetPoint('BOTTOMRIGHT'); d:SetWidth(math.min(146 * alto / 64, (b:GetWidth() or 120) / 2))
    local c = b:CreateTexture(nil, 'BACKGROUND')
    c:SetPoint('TOPLEFT', i, 'TOPRIGHT'); c:SetPoint('BOTTOMRIGHT', d, 'BOTTOMLEFT')
    b.rojo = { i, c, d }
    local luz = b:CreateTexture(nil, 'HIGHLIGHT')
    B.Poner(luz, 'rojoLuz')
    luz:SetBlendMode('ADD')
    luz:SetAllPoints()
    b.rojoLuz = luz
    PintarRojo(b, (b.IsEnabled and not Encendido(b)) and 'apagado' or 'normal')
    b:HookScript('OnMouseDown', function(self) if Encendido(self) then PintarRojo(self, 'pulsado') end end)
    b:HookScript('OnMouseUp', function(self) if Encendido(self) then PintarRojo(self, 'normal') end end)
    b:HookScript('OnDisable', function(self) PintarRojo(self, 'apagado') end)
    b:HookScript('OnEnable', function(self) PintarRojo(self, 'normal') end)
    if b.SetNormalFontObject then
        b:SetNormalFontObject(GameFontNormal)
        b:SetHighlightFontObject(GameFontHighlight)
        b:SetDisabledFontObject(GameFontDisable)
    end
    return b
end

function B.BotonRojo(padre, texto, ancho, alClic)
    local b = CreateFrame('Button', nil, padre)
    b:SetWidth(ancho or 135)
    b:SetHeight(22)
    b:SetText(texto or '')
    B.VestirRojo(b)
    if alClic then b:SetScript('OnClick', alClic) end
    return b
end

-- Desplegable del juego (UIDropDownMenuTemplate) con el soporte y la flecha de Retail
-- (common-dropdown-textholder y common-dropdown-a-button, de 2x: se dibujan a la mitad)
local SOPORTE_ALTO, SOPORTE_BORDE = 41, 16 -- 82 y 32 píxeles del arte, a la mitad
function B.VestirDesplegable(dd)
    local n = dd:GetName()
    if not n or dd.retail then return end
    for _, s in ipairs({ 'Left', 'Middle', 'Right' }) do
        local t = _G[n .. s]
        if t then t:SetAlpha(0) end
    end
    local a = DF.BuscadorArte and DF.BuscadorArte.soporte
    local i = B.Pieza(dd, 'BACKGROUND', 'soporte', SOPORTE_BORDE, SOPORTE_ALTO)
    local d = B.Pieza(dd, 'BACKGROUND', 'soporte', SOPORTE_BORDE, SOPORTE_ALTO)
    local c = B.Pieza(dd, 'BACKGROUND', 'soporte', 10, SOPORTE_ALTO)
    if a then
        -- Tres partes: los bordes tal cual y el centro estirado
        local corte = (a[2] - a[1]) * (SOPORTE_BORDE * 2 / a[5])
        i:SetTexCoord(a[1], a[1] + corte, a[3], a[4])
        d:SetTexCoord(a[2] - corte, a[2], a[3], a[4])
        c:SetTexCoord(a[1] + corte, a[2] - corte, a[3], a[4])
    end
    i:SetPoint('LEFT', dd, 'LEFT', 12, 2)
    d:SetPoint('RIGHT', dd, 'RIGHT', -12, 2)
    c:SetPoint('TOPLEFT', i, 'TOPRIGHT'); c:SetPoint('BOTTOMRIGHT', d, 'BOTTOMLEFT')
    local boton = _G[n .. 'Button']
    if boton then
        -- La flecha va dentro del recuadro, a la derecha (54 del arte, a la mitad)
        boton:SetWidth(27); boton:SetHeight(27)
        boton:ClearAllPoints()
        -- El dibujo de la flecha está 3 píxeles por encima del centro de su cuadro y el del
        -- soporte, 1 por encima del suyo: bajándola 2,5 quedan los dos centrados
        boton:SetPoint('RIGHT', d, 'RIGHT', -4, -2.5)
        for estado, pieza in pairs({ Normal = 'flecha', Pushed = 'flechaPulsada', Disabled = 'flechaApagada', Highlight = 'flechaLuz' }) do
            local t = boton['Get' .. estado .. 'Texture'] and boton['Get' .. estado .. 'Texture'](boton)
            if t then
                B.Poner(t, pieza); t:ClearAllPoints(); t:SetAllPoints()
                -- La de encima del ratón es la flecha entera iluminada: la reemplaza, no se suma
                if estado == 'Highlight' then t:SetBlendMode('BLEND') end
            end
        end
        -- Como en Retail, toda la casilla abre la lista
        local ancho = (dd:GetWidth() or 0) - 24 - 27
        if ancho > 0 and boton.SetHitRectInsets then boton:SetHitRectInsets(-ancho, 0, 0, 0) end
    end
    local texto = _G[n .. 'Text']
    if texto then
        texto:ClearAllPoints()
        texto:SetPoint('LEFT', i, 'LEFT', 14, 0)
        if boton then texto:SetPoint('RIGHT', boton, 'LEFT', 0, -3) else texto:SetPoint('RIGHT', d, 'RIGHT', -10, 0) end
        texto:SetJustifyH('LEFT')
        if texto.SetTextColor then texto:SetTextColor(1, 1, 1) end
    end
    dd.retail = true
end

-- Botón de cerrar rojo de Retail
local function BotonCerrar(padre, alClic)
    local b = CreateFrame('Button', nil, padre)
    b:SetWidth(24); b:SetHeight(25)
    local function T(pieza, capa)
        local x = b:CreateTexture(nil, capa or 'ARTWORK')
        B.Poner(x, pieza)
        x:SetAllPoints()
        return x
    end
    b:SetNormalTexture(T('cerrar'))
    b:SetPushedTexture(T('cerrarPulsado'))
    b:SetDisabledTexture(T('cerrarApagado'))
    local luz = T('cerrar', 'HIGHLIGHT')
    luz:SetBlendMode('ADD')
    luz:SetAlpha(0.35)
    b:SetHighlightTexture(luz)
    b:SetScript('OnClick', alClic)
    return b
end

-----------------------------------
-- Secciones: cada módulo registra la suya
-- { clave, pestana, orden, nombre, icono, izquierda, derecha, Crear(panel), AlMostrar(panel),
--   AlOcultar(panel), Disponible() -> si, motivo }
local secciones, porClave = {}, {}
local extras = {}     -- [pestaña] = { Crear(ventana), marco }
local anchos = {}     -- [pestaña] = ancho de la ventana
local retratos = {}   -- [pestaña] = función(textura)
local ultima = {}     -- [pestaña] = última sección elegida
local f, actual

function B.Registrar(s)
    if porClave[s.clave] then return end
    secciones[#secciones + 1] = s
    porClave[s.clave] = s
    table.sort(secciones, function(a, b)
        if a.pestana ~= b.pestana then return a.pestana < b.pestana end
        return (a.orden or 0) < (b.orden or 0)
    end)
end

-- Parte fija de una pestaña (la columna de honor de JcJ) y su ancho
function B.Extra(pestana, ancho, Crear, Retrato)
    anchos[pestana] = ancho
    extras[pestana] = { Crear = Crear }
    retratos[pestana] = Retrato
end

local function Disponible(s)
    if not s.Disponible then return true end
    local ok, si, motivo = pcall(s.Disponible)
    if not ok then return false end
    return si, motivo
end

-----------------------------------
-- La ventana

local function Columna(v)
    local c = CreateFrame('Frame', nil, v)
    c:SetPoint('TOPLEFT')
    c:SetWidth(224); c:SetHeight(ALTO)
    c:SetFrameLevel(v:GetFrameLevel() + 1)
    -- Fondo azul, esquinas, líneas y filigranas (PVEFrame.xml)
    Sitio(Suelta(c, 'BACKGROUND', 'Columna', 0.00390625, 0.82421875, 0.18554688, 0.58984375), 'TOPLEFT', c, 7, -23, 209, 399)
    Sitio(Suelta(c, 'BORDER', 'Columna', 0.00390625, 0.72656250, 0.12988281, 0.18359375), 'TOPLEFT', c, 19, -29, 185, 55)
    Sitio(Suelta(c, 'BORDER', 'Columna', 0.26171875, 0.98437500, 0.06542969, 0.11914063), 'BOTTOMLEFT', c, 19, 10, 185, 55)
    Sitio(Suelta(c, 'ARTWORK', 'Columna', 0.00390625, 0.25390625, 0.00097656, 0.06347656), 'TOPLEFT', c, 7, -23, 64, 64)
    Sitio(Suelta(c, 'ARTWORK', 'Columna', 0.51953125, 0.76953125, 0.00097656, 0.06347656), 'TOPLEFT', c, 151, -23, 64, 64)
    Sitio(Suelta(c, 'ARTWORK', 'Columna', 0.00390625, 0.25390625, 0.06542969, 0.12792969), 'BOTTOMLEFT', c, 151, 7, 64, 64)
    Sitio(Suelta(c, 'ARTWORK', 'Columna', 0.26171875, 0.51171875, 0.00097656, 0.06347656), 'BOTTOMLEFT', c, 7, 7, 64, 64)
    -- Líneas: se repiten (archivo de 128 de alto y 64 de ancho)
    Sitio(Suelta(c, 'ARTWORK', 'ColumnaV', 0.06250000, 0.39843750, 0, 270 / 128), 'TOPLEFT', c, 7, -87, 43, 270)
    Sitio(Suelta(c, 'ARTWORK', 'ColumnaV', 0.41406250, 0.75000000, 0, 270 / 128), 'TOPLEFT', c, 172, -87, 43, 270)
    Sitio(Suelta(c, 'ARTWORK', 'ColumnaH', 0, 80 / 64, 0.35937500, 0.69531250), 'BOTTOMLEFT', c, 71, 7, 80, 43)
    Sitio(Suelta(c, 'ARTWORK', 'ColumnaH', 0, 80 / 64, 0.00781250, 0.34375000), 'TOPLEFT', c, 71, -23, 80, 43)
    -- Sombras y la línea del borde derecho, por encima de los botones
    local s = CreateFrame('Frame', nil, c)
    s:SetAllPoints()
    s:SetFrameLevel(c:GetFrameLevel() + 4)
    Sitio(Suelta(s, 'OVERLAY', 'Sombras', 0.00781250, 0.66406250, 0.00097656, 0.34960938), 'TOPLEFT', c, 8, -61, 84, 324)
    Sitio(Suelta(s, 'OVERLAY', 'Sombras', 0.00781250, 0.66406250, 0.35156250, 0.70019531), 'TOPLEFT', c, 131, -61, 84, 324)
    Sitio(Suelta(s, 'OVERLAY', 'ColumnaV', 0.00781250, 0.04687500, 0, 403 / 128), 'TOPLEFT', c, 215, -22, 5, 403)
    return c
end

-- Fondo del botón de la columna: normal, elegido o apagado
local FONDO_BOTON = {
    normal = { 0.00390625, 0.87890625, 0.75195313, 0.83007813 },
    elegido = { 0.00390625, 0.87890625, 0.59179688, 0.66992188 },
    apagado = { 0.00390625, 0.87890625, 0.67187500, 0.75000000 },
}

local function BotonGrupo(v, s)
    local b = CreateFrame('Button', nil, v.columna)
    b:SetWidth(203); b:SetHeight(60)
    b:SetFrameLevel(v.columna:GetFrameLevel() + 2)
    b.fondo = Sitio(Suelta(b, 'BACKGROUND', 'Columna', unpack(FONDO_BOTON.normal)), 'CENTER', b, 0, 0, 224, 80)
    b.aro = Sitio(Suelta(b, 'ARTWORK', 'Aro', 0.007812, 0.804688, 0.007812, 0.812500), 'LEFT', b, -12, -1, 95, 96)
    b.icono = b:CreateTexture(nil, 'BORDER')
    b.icono:SetWidth(62); b.icono:SetHeight(62)
    b.icono:SetPoint('CENTER', b.aro, 'CENTER', 0, 0)
    if SetPortraitToTexture then SetPortraitToTexture(b.icono, s.icono) else b.icono:SetTexture(s.icono) end
    b.nombre = b:CreateFontString(nil, 'ARTWORK', 'GameFontNormalLarge')
    b.nombre:SetWidth(106)
    b.nombre:SetJustifyH('LEFT')
    b.nombre:SetPoint('LEFT', b.aro, 'RIGHT', 0, 0)
    b.nombre:SetText(s.nombre)
    local luz = Suelta(b, 'HIGHLIGHT', 'Columna', unpack(FONDO_BOTON.normal))
    luz:SetBlendMode('ADD'); luz:SetAlpha(0.8)
    Sitio(luz, 'CENTER', b, 0, 0, 224, 80)
    b:SetScript('OnClick', function() if PlaySound then PlaySound('igCharacterInfoTab') end; B.Mostrar(s.clave) end)
    b:SetScript('OnEnter', function(self)
        local si, motivo = Disponible(s)
        if si or not motivo then return end
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText(s.nombre, 1, 1, 1)
        GameTooltip:AddLine(motivo, 1, 0.1, 0.1, true)
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    s.boton = b
    return b
end

local function PintarBoton(s)
    local b = s.boton
    if not b then return end
    local si = Disponible(s)
    local estado = (s == actual) and 'elegido' or (si and 'normal' or 'apagado')
    b.fondo:SetTexCoord(unpack(FONDO_BOTON[estado]))
    if b.icono.SetDesaturated then b.icono:SetDesaturated(not si) end
    if si then b.nombre:SetTextColor(1, 0.82, 0) else b.nombre:SetTextColor(0.5, 0.5, 0.5) end
end

-- Pestañas de abajo (uiframe-tab de Retail)
local function PintarPestana(p, activa)
    local alto = activa and 42 or 36
    local pre = activa and 'activa' or 'pestana'
    B.Poner(p.i, pre .. 'I'); B.Poner(p.c, pre .. 'C'); B.Poner(p.d, pre .. 'D')
    p.i:SetHeight(alto); p.c:SetHeight(alto); p.d:SetHeight(alto)
    p:SetHeight(alto)
    p.texto:SetPoint('CENTER', p, 'CENTER', 0, activa and 2 or 1)
    if activa then p.texto:SetTextColor(1, 1, 1) elseif p.apagada then p.texto:SetTextColor(0.5, 0.5, 0.5) else p.texto:SetTextColor(1, 0.82, 0) end
end

local function Pestana(v, i)
    local p = CreateFrame('Button', 'DFBuscadorPestana' .. i, v)
    p:SetFrameLevel(math.max(1, v:GetFrameLevel() - 1))
    p.texto = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    p.texto:SetText(PESTANAS[i])
    local ancho = math.max(90, math.floor((p.texto:GetStringWidth() or 100) + 40))
    p:SetWidth(ancho)
    p.i = p:CreateTexture(nil, 'BACKGROUND'); p.i:SetPoint('BOTTOMLEFT'); p.i:SetWidth(35)
    p.d = p:CreateTexture(nil, 'BACKGROUND'); p.d:SetPoint('BOTTOMRIGHT'); p.d:SetWidth(37)
    p.c = p:CreateTexture(nil, 'BACKGROUND'); p.c:SetPoint('BOTTOMLEFT', p.i, 'BOTTOMRIGHT'); p.c:SetPoint('BOTTOMRIGHT', p.d, 'BOTTOMLEFT')
    if i == 1 then
        p:SetPoint('BOTTOMLEFT', v, 'BOTTOMLEFT', 19, -30)
    else
        p:SetPoint('BOTTOMLEFT', v.pestanas[i - 1], 'BOTTOMRIGHT', -16, 0)
    end
    p:SetScript('OnClick', function(self)
        if self.apagada then return end
        if PlaySound then PlaySound('igCharacterInfoTab') end
        B.Mostrar(ultima[i] or B.Primera(i))
    end)
    p:SetScript('OnEnter', function(self)
        if not self.apagada or not self.motivo then return end
        GameTooltip:SetOwner(self, 'ANCHOR_TOP')
        GameTooltip:SetText(self.motivo, 1, 0.1, 0.1, 1, true)
        GameTooltip:Show()
    end)
    p:SetScript('OnLeave', function() GameTooltip:Hide() end)
    PintarPestana(p, false)
    return p
end

local function Rayas(v, ancho)
    v.rayas:SetTexCoord(0, (ancho - 8) / 256, 0, 43 / 64)
end

local function CrearVentana()
    if f then return f end
    f = CreateFrame('Frame', 'DFBuscador', UIParent)
    f:SetWidth(ANCHO); f:SetHeight(ALTO)
    f:SetFrameStrata('HIGH')
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag('LeftButton')
    f:SetScript('OnDragStart', function(self) self:StartMoving() end)
    f:SetScript('OnDragStop', function(self) self:StopMovingOrSizing() end)
    f:SetPoint('TOPLEFT', UIParent, 'TOPLEFT', 100, -84)
    f.retrato = H.Material(f, true) or f:CreateTexture(nil, 'ARTWORK')
    tinsert(UISpecialFrames, 'DFBuscador')
    -- Vetas bajo el título (_UI-Frame-TopTileStreaks), a lo ancho
    f.rayas = f:CreateTexture(nil, 'BORDER')
    f.rayas:SetTexture(RUTA .. 'Rayas')
    f.rayas:SetPoint('TOPLEFT', 6, -21)
    f.rayas:SetPoint('TOPRIGHT', -2, -21)
    f.rayas:SetHeight(43)
    Rayas(f, ANCHO)
    f.columna = Columna(f)
    -- Título y X por encima del borde de metal
    f.arriba = CreateFrame('Frame', nil, f)
    f.arriba:SetAllPoints()
    f.arriba:SetFrameLevel(f:GetFrameLevel() + 12)
    f.titulo = f.arriba:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    f.titulo:SetPoint('TOPLEFT', 58, -6)
    f.titulo:SetPoint('TOPRIGHT', -24, -6)
    f.cerrar = BotonCerrar(f.arriba, function() f:Hide() end)
    f.cerrar:SetPoint('TOPRIGHT', 1, 0)
    f.pestanas = {}
    for i = 1, #PESTANAS do f.pestanas[i] = Pestana(f, i) end
    f.paneles = {}
    f:SetScript('OnShow', function()
        if PlaySound then PlaySound('igCharacterInfoOpen') end
        if UpdateMicroButtons then UpdateMicroButtons() end
    end)
    f:SetScript('OnHide', function(self)
        if PlaySound then PlaySound('igCharacterInfoClose') end
        if actual and actual.AlOcultar then pcall(actual.AlOcultar, actual.panel) end
        -- Abierta desde un NPC (LFG_OPEN_FROM_GOSSIP): al cerrar se cierra la charla, como el original
        if self.desdeCharla then
            self.desdeCharla = nil
            if CloseGossip then CloseGossip() end
        end
        if UpdateMicroButtons then UpdateMicroButtons() end
    end)
    f:Hide()
    return f
end
B.Ventana = function() return f end

local function Panel(s)
    if s.panel then return s.panel end
    local p = CreateFrame('Frame', nil, f)
    p:SetPoint('TOPLEFT', f, 'TOPLEFT', s.izquierda or 224, 0)
    p:SetPoint('BOTTOMRIGHT', f, 'BOTTOMLEFT', s.derecha or ANCHO, 0)
    p:SetFrameLevel(f:GetFrameLevel() + 2)
    p:Hide()
    s.panel = p
    local ok, err = pcall(s.Crear, p)
    if not ok and H.Aviso then H.Aviso('Buscador: no se pudo crear «' .. s.nombre .. '» (' .. tostring(err) .. ')') end
    return p
end

function B.Primera(pestana)
    local primera
    for _, s in ipairs(secciones) do
        if s.pestana == pestana then
            if Disponible(s) then return s.clave end
            primera = primera or s.clave
        end
    end
    return primera
end

local function PestanaDisponible(i)
    local motivo
    for _, s in ipairs(secciones) do
        if s.pestana == i then
            local si, m = Disponible(s)
            if si then return true end
            motivo = motivo or m
        end
    end
    return false, motivo
end

-- Muestra la ventana en la sección pedida (clave) o en la última vista
function B.Mostrar(clave)
    CrearVentana()
    local s = porClave[clave or ''] or actual or porClave[B.Primera(1) or ''] or secciones[1]
    if not s then return end
    if not Disponible(s) then
        local otra = B.Primera(s.pestana)
        if otra and Disponible(porClave[otra]) then s = porClave[otra] end
    end
    local antes = actual
    if antes and antes ~= s and antes.panel then
        antes.panel:Hide()
        if antes.AlOcultar then pcall(antes.AlOcultar, antes.panel) end
    end
    actual = s
    ultima[s.pestana] = s.clave
    -- Ancho y parte fija de la pestaña
    local ancho = anchos[s.pestana] or ANCHO
    f:SetWidth(ancho)
    Rayas(f, ancho)
    for p, e in pairs(extras) do
        if p == s.pestana and not e.marco then
            local ok, m = pcall(e.Crear, f)
            e.marco = ok and m or false
        end
        if e.marco then if p == s.pestana then e.marco:Show() else e.marco:Hide() end end
    end
    -- Botones de la columna de esta pestaña
    local y = -70
    for _, o in ipairs(secciones) do
        if not o.boton then BotonGrupo(f, o) end
        if o.pestana == s.pestana then
            o.boton:ClearAllPoints()
            o.boton:SetPoint('TOPLEFT', f, 'TOPLEFT', 10, y)
            o.boton:Show()
            y = y - 60 - 23
        else
            o.boton:Hide()
        end
    end
    for _, o in ipairs(secciones) do PintarBoton(o) end
    for i, p in ipairs(f.pestanas) do
        local si, motivo = PestanaDisponible(i)
        p.apagada, p.motivo = not si, motivo
        PintarPestana(p, i == s.pestana)
    end
    f.titulo:SetText(PESTANAS[s.pestana] or '')
    if retratos[s.pestana] then
        pcall(retratos[s.pestana], f.retrato)
    else
        B.Poner(f.retrato, 'ojo')
    end
    local p = Panel(s)
    if Disponible(s) then
        p:Show()
        if s.AlMostrar then pcall(s.AlMostrar, p) end
    else
        p:Hide()
    end
    if not f:IsShown() then f:Show() end
    if UpdateMicroButtons then UpdateMicroButtons() end
end

function B.Actual() return actual and actual.clave end

-- Abre o cierra: si ya está abierta en esa pestaña, se cierra
function B.Alternar(clave)
    local s = porClave[clave or '']
    if f and f:IsShown() and actual and s and actual.pestana == s.pestana then
        f:Hide()
    else
        B.Mostrar(s and (ultima[s.pestana] or s.clave) or clave)
    end
end

-----------------------------------
-- Las teclas, el micromenú y los NPC abren nuestra ventana en vez de las del juego

-- Una ventana del juego que se intentó abrir: se cierra en el siguiente cuadro y se abre la nuestra
local desviar = CreateFrame('Frame')
desviar:Hide()
local pendientes = {}
desviar:SetScript('OnUpdate', function(self)
    self:Hide()
    for marco, clave in pairs(pendientes) do
        pendientes[marco] = nil
        if marco:IsShown() then
            local desdeCharla = marco.fromGossip
            marco.fromGossip = nil -- que al cerrarla no se cierre la charla con el NPC
            HideUIPanel(marco)
            B.Mostrar(clave)
            if desdeCharla and f then f.desdeCharla = true end
            if marco.dfAlDesviar then pcall(marco.dfAlDesviar) end
        end
    end
end)
local function Desviar(marco, clave)
    if not marco or marco.dfDesviado then return end
    marco.dfDesviado = true
    marco:HookScript('OnShow', function(self)
        pendientes[self] = clave
        desviar:Show()
    end)
end
B.Desviar = Desviar

local originales = {}
function B.Iniciar()
    if originales.lfd ~= nil then return end
    originales.lfd = ToggleLFDParentFrame or false
    originales.pvp = TogglePVPFrame or false
    -- Teclas y botones del micromenú
    ToggleLFDParentFrame = function()
        if UnitLevel('player') < (SHOW_LFD_LEVEL or 15) then return end
        B.Alternar('mazmorras')
    end
    TogglePVPFrame = function()
        if UnitLevel('player') < (SHOW_PVP_LEVEL or 10) then return end
        if PVPParentFrame and PVPParentFrame.justBG and PVPFrame_SetJustBG then PVPFrame_SetJustBG(false) end
        B.Alternar('rapida')
    end
    -- Lo que abre las ventanas directamente (NPC, eventos). Además quedan invisibles y sin
    -- ratón: si algo las abre, no se ven ni el instante que tardan en pasar a la nuestra
    for _, par in ipairs({ { LFDParentFrame, 'mazmorras' }, { PVPParentFrame, 'rapida' } }) do
        local marco = par[1]
        if marco then
            Desviar(marco, par[2])
            marco:SetAlpha(0)
            marco:EnableMouse(false)
        end
    end
    -- Botón pulsado del micromenú
    if hooksecurefunc and UpdateMicroButtons then
        hooksecurefunc('UpdateMicroButtons', function()
            local abierta = f and f:IsShown() and actual
            if LFDMicroButton and abierta and actual.pestana == 1 then LFDMicroButton:SetButtonState('PUSHED', 1) end
            if PVPMicroButton and abierta and actual.pestana == 2 then
                PVPMicroButton:SetButtonState('PUSHED', 1)
                if PVPMicroButton_SetPushed then pcall(PVPMicroButton_SetPushed) end
            elseif PVPMicroButton and PVPMicroButton_SetNormal and not (PVPParentFrame and PVPParentFrame:IsShown()) then
                pcall(PVPMicroButton_SetNormal)
            end
        end)
    end
end

-- Todo construido (y las piezas del juego ya en su sitio) al entrar al juego, escondido:
-- la primera vez que se abre solo se muestra, sin armar nada en ese momento
function B.Preparar()
    CrearVentana()
    for _, s in ipairs(secciones) do Panel(s) end
    for _, e in pairs(extras) do
        if e.marco == nil then
            local ok, m = pcall(e.Crear, f)
            e.marco = ok and m or false
            if e.marco then e.marco:Hide() end
        end
    end
end

B.Iniciar()
local preparar = CreateFrame('Frame')
preparar:RegisterEvent('PLAYER_LOGIN')
preparar:SetScript('OnEvent', function(self)
    self:UnregisterAllEvents()
    local ok, err = pcall(B.Preparar)
    if not ok and H.Aviso then H.Aviso('Buscador: ' .. tostring(err)) end
end)
