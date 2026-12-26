-- Ventana de la casa de subastas como la de Retail: retrato del subastador, dinero abajo y las
-- pestañas Comprar, Vender y Subastas. Aquí están el marco y la lista con columnas; lo que va dentro
-- de Comprar, en SubastasComprar.lua. Vender y Subastas abren por ahora la ventana del juego.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas
local S = DF.Subastas
if not S then return end

local ANCHO, ALTO = 800, 538
local FILA_ALTO = 20
local ARTE = 'Interface\\AddOns\\RetailUI\\Textures\\Subastas\\'
S.FILA_ALTO = FILA_ALTO

-- Hoja de Retail (gen/casa_subastas_arte.py): archivo, izquierda, derecha, arriba, abajo
local PIEZAS = {
    fondoLista = { 'Fondos', 0, 0.581055, 0, 0.806641 },
    fondoCategorias = { 'Fondos', 0.584961, 0.719727, 0, 0.845703 },
    cabecera = { 'Piezas', 0.000977, 0.668945, 0.000977, 0.141602 },
    boton1 = { 'Piezas', 0.635742, 0.901367, 0.143555, 0.206055 },
    boton1Luz = { 'Piezas', 0.547852, 0.805664, 0.209961, 0.250977 },
    boton1Elegido = { 'Piezas', 0.286133, 0.543945, 0.274414, 0.315430 },
    boton2 = { 'Piezas', 0.286133, 0.545898, 0.209961, 0.272461 },
    boton2Luz = { 'Piezas', 0.545898, 0.784180, 0.274414, 0.315430 },
    boton2Elegido = { 'Piezas', 0.286133, 0.524414, 0.317383, 0.358398 },
    filaLuz = { 'Piezas', 0.547852, 0.661133, 0.252930, 0.270508 },
    filaElegida = { 'Piezas', 0.807617, 0.920898, 0.209961, 0.227539 },
    orden = { 'Piezas', 0.987305, 0.996094, 0.025391, 0.034180 },
}
function S.Poner(t, nombre)
    local p = PIEZAS[nombre]
    t:SetTexture(ARTE .. p[1])
    t:SetTexCoord(p[2], p[3], p[4], p[5])
    return t
end

local f
local PESTANAS = {
    { 'comprar', 'Comprar', 'Ver subastas' },
    { 'vender', 'Vender', clasica = 3, ayuda = 'Por ahora abre la ventana del juego, en su pestaña de subastas.' },
    { 'subastas', 'Subastas', clasica = 2, ayuda = 'Por ahora abre la ventana del juego, en sus pujas. Lo que tienes a la venta está en su pestaña de subastas.' },
}

function S.Dinero(n) return GetCoinTextureString(math.floor((n or 0) + 0.5)) end

function S.BotonRojo(padre, texto, ancho, alClic)
    local B = DF.Buscador
    if B and B.BotonRojo then return B.BotonRojo(padre, texto, ancho, alClic) end
    return H.BotonTexto(padre, texto, ancho, alClic)
end

-----------------------------------
-- Lista con columnas y barra de desplazamiento

-- La franja de arriba de cada columna, con las piezas del juego
local function Cabecera(lista, c, x)
    local b = CreateFrame('Button', nil, lista)
    b:SetHeight(20); b:SetWidth(c.ancho)
    b:SetPoint('BOTTOMLEFT', lista, 'TOPLEFT', x, 0)
    local function Trozo(i, d)
        local t = b:CreateTexture(nil, 'BACKGROUND')
        t:SetTexture('Interface\\FriendsFrame\\WhoFrame-ColumnTabs')
        t:SetTexCoord(i, d, 0, 0.75)
        t:SetHeight(20)
        return t
    end
    local i, m, d = Trozo(0, 0.078125), Trozo(0.078125, 0.90625), Trozo(0.90625, 0.96875)
    i:SetWidth(5); i:SetPoint('LEFT')
    d:SetWidth(4); d:SetPoint('RIGHT')
    m:SetPoint('LEFT', i, 'RIGHT'); m:SetPoint('RIGHT', d, 'LEFT')
    b.texto = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    b.texto:SetPoint('LEFT', 8, 0)
    b.texto:SetText(c.titulo)
    b.flecha = S.Poner(b:CreateTexture(nil, 'OVERLAY'), 'orden')
    b.flecha:SetWidth(9); b.flecha:SetHeight(9)
    b.flecha:SetPoint('LEFT', b.texto, 'RIGHT', 4, 0)
    b.flecha:Hide()
    if c.orden then
        b:SetScript('OnClick', function()
            if PlaySound then PlaySound('igMainMenuOptionCheckBoxOn') end
            if lista.orden == c.orden then lista.alReves = not lista.alReves else lista.orden, lista.alReves = c.orden, false end
            lista:Ordenar()
        end)
    end
    b.orden = c.orden
    return b
end

local function Fila(lista, i)
    local b = CreateFrame('Button', nil, lista)
    b:SetHeight(FILA_ALTO); b:SetWidth(lista.ancho)
    b:SetPoint('TOPLEFT', 0, -(i - 1) * FILA_ALTO)
    b:SetFrameLevel(lista:GetFrameLevel() + 2)
    if i % 2 == 0 then
        local r = b:CreateTexture(nil, 'BACKGROUND')
        r:SetTexture(1, 1, 1, 0.03)
        r:SetAllPoints()
    end
    b.marca = S.Poner(b:CreateTexture(nil, 'BORDER'), 'filaElegida')
    b.marca:SetAllPoints()
    b.marca:Hide()
    local luz = S.Poner(b:CreateTexture(nil, 'HIGHLIGHT'), 'filaLuz')
    luz:SetBlendMode('ADD')
    luz:SetAllPoints()
    b.celdas = {}
    local x = 0
    for k, c in ipairs(lista.columnas) do
        local t = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
        local margen = 8
        if c.icono then
            b.icono = b:CreateTexture(nil, 'ARTWORK')
            b.icono:SetWidth(16); b.icono:SetHeight(16)
            b.icono:SetPoint('LEFT', x + 6, 0)
            b.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
            margen = 27
        end
        t:SetPoint('LEFT', x + margen, 0)
        t:SetWidth(c.ancho - margen - 6); t:SetHeight(FILA_ALTO)
        t:SetJustifyH(c.derecha and 'RIGHT' or 'LEFT')
        b.celdas[k] = t
        x = x + c.ancho
    end
    b:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    b:SetScript('OnClick', function(self, boton)
        local d = self.dato
        if not d then return end
        -- Mayús o Ctrl: al chat o al probador, como en el juego
        if d.enlace and HandleModifiedItemClick and IsModifiedClick() then HandleModifiedItemClick(d.enlace) return end
        if lista.alClic then lista.alClic(d, boton) end
    end)
    b:SetScript('OnDoubleClick', function(self) if self.dato and lista.alDoble then lista.alDoble(self.dato) end end)
    b:SetScript('OnEnter', function(self)
        if not (self.dato and self.dato.enlace) then return end
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetHyperlink(self.dato.enlace)
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    return b
end

-- columnas = { { titulo, ancho, texto = función(dato), orden = 'campo', derecha, icono } }
-- La lista guarda datos, elegido, orden y alReves; comparar(a, b, orden) dice cuál va primero
function S.CrearLista(padre, nombre, columnas, filas)
    local l = CreateFrame('Frame', nil, padre)
    l.columnas, l.datos, l.filas, l.cabeceras = columnas, {}, {}, {}
    l.ancho = 0
    for _, c in ipairs(columnas) do l.ancho = l.ancho + c.ancho end
    l:SetWidth(l.ancho); l:SetHeight(filas * FILA_ALTO)
    H.Interior(l)
    l.fondo = S.Poner(l:CreateTexture(nil, 'BORDER'), 'fondoLista')
    l.fondo:SetPoint('TOPLEFT', 2, -2); l.fondo:SetPoint('BOTTOMRIGHT', -2, 2)
    local x = 0
    for k, c in ipairs(columnas) do
        l.cabeceras[k] = Cabecera(l, c, x)
        x = x + c.ancho
    end
    for i = 1, filas do l.filas[i] = Fila(l, i) end
    l.desplazar = CreateFrame('ScrollFrame', nombre .. 'Desplazar', l, 'FauxScrollFrameTemplate')
    l.desplazar:SetPoint('TOPLEFT', 0, 0)
    l.desplazar:SetPoint('BOTTOMRIGHT', -2, 0)
    l.desplazar:SetScript('OnVerticalScroll', function(self, valor)
        FauxScrollFrame_OnVerticalScroll(self, valor, FILA_ALTO, function() l:Pintar() end)
    end)
    H.FondoBarra(l.desplazar)
    l.vacio = l:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    l.vacio:SetPoint('TOP', 0, -50)
    l.vacio:SetWidth(l.ancho - 90)

    function l:Pintar()
        FauxScrollFrame_Update(self.desplazar, #self.datos, filas, FILA_ALTO)
        local desde = FauxScrollFrame_GetOffset(self.desplazar) or 0
        for i, b in ipairs(self.filas) do
            local d = self.datos[desde + i]
            b.dato = d
            if d then
                for k, c in ipairs(columnas) do b.celdas[k]:SetText(c.texto(d)) end
                if b.icono then b.icono:SetTexture(d.icono) end
                if d == self.elegido then b.marca:Show() else b.marca:Hide() end
                b:Show()
            else
                b:Hide()
            end
        end
        for _, c in ipairs(self.cabeceras) do
            if c.orden and c.orden == self.orden then
                c.flecha:Show()
                local p = PIEZAS.orden
                if self.alReves then c.flecha:SetTexCoord(p[2], p[3], p[5], p[4]) else c.flecha:SetTexCoord(p[2], p[3], p[4], p[5]) end
            else
                c.flecha:Hide()
            end
        end
    end
    function l:Ordenar()
        if self.comparar and self.orden then
            local orden, vuelta, comparar = self.orden, self.alReves, self.comparar
            table.sort(self.datos, function(a, b)
                if vuelta then a, b = b, a end
                return comparar(a, b, orden)
            end)
        end
        self:Pintar()
    end
    function l:Arriba()
        FauxScrollFrame_SetOffset(self.desplazar, 0)
        local barra = _G[nombre .. 'DesplazarScrollBar']
        if barra then barra:SetValue(0) end
    end
    return l
end

-----------------------------------
-- El marco

local function PintarPestanas()
    local pintar = DF.Guia and DF.Guia.PintarPestana
    for i, p in ipairs(f.pestanas) do
        local activa = i == 1
        if pintar and p.texto then
            pintar(p, activa)
        elseif activa then
            p:LockHighlight()
        else
            p:UnlockHighlight()
        end
    end
end

local function Pestana(i)
    local d = PESTANAS[i]
    local p
    if DF.Guia and DF.Guia.PintarPestana then
        p = CreateFrame('Button', 'DFSubastasPestana' .. i, f)
        p:SetFrameLevel(math.max(1, f:GetFrameLevel() - 1))
        p.texto = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
        p.texto:SetText(d[2])
        p:SetWidth(100)
        p.i = p:CreateTexture(nil, 'BACKGROUND'); p.i:SetPoint('BOTTOMLEFT'); p.i:SetWidth(35)
        p.d = p:CreateTexture(nil, 'BACKGROUND'); p.d:SetPoint('BOTTOMRIGHT'); p.d:SetWidth(37)
        p.c = p:CreateTexture(nil, 'BACKGROUND')
        p.c:SetPoint('BOTTOMLEFT', p.i, 'BOTTOMRIGHT'); p.c:SetPoint('BOTTOMRIGHT', p.d, 'BOTTOMLEFT')
    else
        p = H.BotonTexto(f, d[2], 100)
    end
    if i == 1 then
        p:SetPoint('TOPLEFT', f, 'BOTTOMLEFT', 19, 2)
    else
        p:SetPoint('TOPLEFT', f.pestanas[i - 1], 'TOPRIGHT', p.texto and -16 or 2, 0)
    end
    p:SetScript('OnClick', function()
        if PlaySound then PlaySound('igCharacterInfoTab') end
        if d.clasica then S.Clasica(d.clasica) end
    end)
    if d.ayuda then
        p:SetScript('OnEnter', function(self)
            GameTooltip:SetOwner(self, 'ANCHOR_BOTTOM')
            GameTooltip:SetText(d[2], 1, 1, 1)
            GameTooltip:AddLine(d.ayuda, nil, nil, nil, true)
            GameTooltip:Show()
        end)
        p:SetScript('OnLeave', function() GameTooltip:Hide() end)
    end
    return p
end

local function PintarDinero() f.dinero:SetText(S.Dinero(GetMoney())) end

local function Crear()
    f = CreateFrame('Frame', 'DFSubastas', UIParent)
    f:Hide()
    f:SetWidth(ANCHO); f:SetHeight(ALTO)
    f:SetScale((S.Ajustes() or {}).escala or 1)
    f:SetFrameStrata('HIGH')
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag('LeftButton')
    f:SetScript('OnDragStart', function(self) self:StartMoving() end)
    f:SetScript('OnDragStop', function(self) self:StopMovingOrSizing() end)
    f:SetPoint('TOPLEFT', UIParent, 'TOPLEFT', 16, -104)
    f.retrato = H.Material(f, true)
    tinsert(UISpecialFrames, 'DFSubastas')

    -- Título y X por encima del borde de metal
    f.arriba = CreateFrame('Frame', nil, f)
    f.arriba:SetAllPoints()
    f.arriba:SetFrameLevel(f:GetFrameLevel() + 12)
    f.titulo = f.arriba:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    f.titulo:SetPoint('TOPLEFT', 58, -6)
    f.titulo:SetPoint('TOPRIGHT', -24, -6)
    f.titulo:SetText(PESTANAS[1][3])
    f.cerrar = CreateFrame('Button', nil, f.arriba, 'UIPanelCloseButton')
    f.cerrar:SetPoint('TOPRIGHT', 4, 4)
    f.cerrar:SetScript('OnClick', function() f:Hide() end)

    f.bolsa = CreateFrame('Frame', nil, f)
    f.bolsa:SetWidth(166); f.bolsa:SetHeight(21)
    f.bolsa:SetPoint('BOTTOMLEFT', 6, 6)
    H.Interior(f.bolsa, true)
    f.dinero = f.bolsa:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    f.dinero:SetPoint('RIGHT', -8, 0)

    f.pestanas = {}
    for i = 1, #PESTANAS do f.pestanas[i] = Pestana(i) end
    PintarPestanas()
    if S.CrearComprar then S.CrearComprar(f) end

    f:SetScript('OnShow', function()
        if PlaySound then PlaySound('AuctionWindowOpen') end
        if f.retrato and SetPortraitTexture then SetPortraitTexture(f.retrato, 'npc') end
        PintarDinero()
        if S.AlMostrar then S.AlMostrar() end
    end)
    f:SetScript('OnHide', function()
        if PlaySound then PlaySound('AuctionWindowClose') end
        if S.AlOcultar then S.AlOcultar() end
        S.Parar()
        -- Cerrarla es despedirse del subastador, salvo al pasar a la ventana del juego
        if S.abierta and not S.pasando then CloseAuctionHouse() end
    end)
    f:RegisterEvent('PLAYER_MONEY')
    f:SetScript('OnEvent', function()
        PintarDinero()
        if S.AlCambiarDinero then S.AlCambiarDinero() end
    end)
    return f
end

function S.Ventana() return f end

function S.Mostrar()
    if not f then Crear() end
    f:Show()
end
