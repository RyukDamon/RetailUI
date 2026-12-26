-- Ventana de la casa de subastas como la de Retail: retrato del subastador, dinero abajo y las
-- pestañas Comprar, Vender y Subastas, que solo cambian lo de dentro. Aquí están el marco y la lista
-- con columnas; cada pestaña se apunta con S.Seccion desde su archivo y, sin él, no sale.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas
local S = DF.Subastas
if not S then return end

local ANCHO, ALTO = 800, 538
local FILA_ALTO = 20
local ARTE = 'Interface\\AddOns\\RetailUI\\Textures\\Subastas\\'
S.FILA_ALTO = FILA_ALTO
S.TIEMPOS = { '< 30 min', '< 2 h', '< 12 h', '< 48 h' }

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
-- Las pestañas, en su orden. seccion = { titulo, ventana, Crear(marco), AlMostrar, AlOcultar, Botones }
local ORDEN = { 'comprar', 'vender', 'subastas' }
local secciones, puestas, actual = {}, {}, nil

function S.Seccion(clave, seccion) secciones[clave] = seccion end

function S.Dinero(n) return GetCoinTextureString(math.floor((n or 0) + 0.5)) end

function S.Color(calidad)
    local c = H.ColorCalidad and H.ColorCalidad(calidad) or ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[calidad]
    if not c then return '|cffffffff' end
    return ('|cff%02x%02x%02x'):format(c.r * 255 + 0.5, c.g * 255 + 0.5, c.b * 255 + 0.5)
end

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
-- Filas de subastas

-- Las subastas idénticas van en una sola fila: «3 × 20»
function S.Agrupar(subastas)
    local filas, por = {}, {}
    for _, a in ipairs(subastas) do
        local k = table.concat({ a.objeto, a.cantidad, a.minima, a.incremento, a.compra, a.puja, a.tiempo or 0,
            a.dueno or '?', a.mejor and 1 or 0 }, '|')
        local r = por[k]
        if not r then
            r = { firma = k, iguales = {}, icono = a.icono, enlace = a.enlace, a = a }
            por[k] = r
            filas[#filas + 1] = r
        end
        r.iguales[#r.iguales + 1] = a
    end
    return filas
end

-- Por precio por unidad si no se pide otra cosa; las de solo puja, al final
local MUCHO = math.huge
function S.CompararFilas(p, q, orden)
    local a, b = p.a, q.a
    local x, y
    if orden == 'puja' then x, y = S.SiguientePuja(a), S.SiguientePuja(b)
    elseif orden == 'compra' then x, y = a.compra > 0 and a.compra or MUCHO, b.compra > 0 and b.compra or MUCHO
    elseif orden == 'cantidad' then x, y = a.cantidad, b.cantidad
    elseif orden == 'tiempo' then x, y = a.tiempo or 0, b.tiempo or 0
    elseif orden == 'dueno' then x, y = a.dueno or '', b.dueno or '' end
    if x and x ~= y then return x < y end
    x = a.compra > 0 and a.compra / a.cantidad or MUCHO
    y = b.compra > 0 and b.compra / b.cantidad or MUCHO
    if x ~= y then return x < y end
    return p.firma < q.firma
end

-----------------------------------
-- El marco

-- Marca la que se ve. Las de arriba usan el mismo dibujo, dado la vuelta
function S.PintarPestana(p, activa, arriba)
    local pintar = DF.Guia and DF.Guia.PintarPestana
    if pintar and p.texto then
        pintar(p, activa)
        if not arriba then return end
        for _, t in ipairs({ p.i, p.c, p.d }) do
            local izquierda, alto, _, bajo, derecha = t:GetTexCoord()
            if derecha then t:SetTexCoord(izquierda, derecha, bajo, alto) end
        end
        p.texto:SetPoint('CENTER', p, 'CENTER', 0, activa and -2 or -1)
    elseif activa then
        p:LockHighlight()
    else
        p:UnlockHighlight()
    end
end

local function PintarPestanas()
    for _, p in ipairs(f.pestanas) do S.PintarPestana(p, p.clave == actual) end
end

-- Botón con el dibujo de las pestañas de abajo (el de la guía de aventuras); sin ella, uno normal
function S.CrearPestana(padre, texto, ancho)
    if not (DF.Guia and DF.Guia.PintarPestana) then return H.BotonTexto(padre, texto, ancho) end
    local p = CreateFrame('Button', nil, padre)
    p.texto = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    p.texto:SetText(texto)
    p:SetWidth(ancho)
    p.i = p:CreateTexture(nil, 'BACKGROUND'); p.i:SetPoint('BOTTOMLEFT'); p.i:SetWidth(35)
    p.d = p:CreateTexture(nil, 'BACKGROUND'); p.d:SetPoint('BOTTOMRIGHT'); p.d:SetWidth(37)
    p.c = p:CreateTexture(nil, 'BACKGROUND')
    p.c:SetPoint('BOTTOMLEFT', p.i, 'BOTTOMRIGHT'); p.c:SetPoint('BOTTOMRIGHT', p.d, 'BOTTOMLEFT')
    return p
end

local function CrearPestanas()
    f.pestanas = {}
    for _, clave in ipairs(ORDEN) do
        if secciones[clave] then
            local p = S.CrearPestana(f, secciones[clave].titulo, 100)
            local previa = f.pestanas[#f.pestanas]
            p.clave = clave
            p:SetFrameLevel(math.max(1, f:GetFrameLevel() - 1))
            if previa then
                p:SetPoint('TOPLEFT', previa, 'TOPRIGHT', p.texto and -16 or 2, 0)
            else
                p:SetPoint('TOPLEFT', f, 'BOTTOMLEFT', 19, 2)
            end
            p:SetScript('OnClick', function()
                if PlaySound then PlaySound('igCharacterInfoTab') end
                S.Elegir(clave)
            end)
            f.pestanas[#f.pestanas + 1] = p
        end
    end
end

-- Cambia de pestaña: el marco no se mueve. Con una compra en el aire, se espera a que termine
function S.Elegir(clave)
    local s = secciones[clave]
    if not (f and s) or S.Operando() or clave == actual then return end
    local antes = secciones[actual]
    if antes then
        S.CerrarDialogo()
        S.Parar()
        actual = nil
        puestas[antes]:Hide()
        if antes.AlOcultar then antes.AlOcultar() end
    end
    if not puestas[s] then
        local m = CreateFrame('Frame', nil, f)
        m:SetAllPoints()
        puestas[s] = m
        s.Crear(m)
    end
    actual = clave
    f.titulo:SetText(s.ventana)
    PintarPestanas()
    puestas[s]:Show()
    if s.AlMostrar then s.AlMostrar() end
end

function S.Actual() return actual end

-- Repasa los botones de la pestaña que se ve (algo empezó o terminó)
function S.Botones()
    local s = secciones[actual]
    if s and s.Botones then s.Botones() end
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
    f.cerrar = CreateFrame('Button', nil, f.arriba, 'UIPanelCloseButton')
    f.cerrar:SetPoint('TOPRIGHT', 4, 4)
    f.cerrar:SetScript('OnClick', function() f:Hide() end)

    f.bolsa = CreateFrame('Frame', nil, f)
    f.bolsa:SetWidth(166); f.bolsa:SetHeight(21)
    f.bolsa:SetPoint('BOTTOMLEFT', 6, 6)
    H.Interior(f.bolsa, true)
    f.dinero = f.bolsa:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    f.dinero:SetPoint('RIGHT', -8, 0)

    CrearPestanas()

    f:SetScript('OnShow', function()
        if PlaySound then PlaySound('AuctionWindowOpen') end
        if f.retrato and SetPortraitTexture then SetPortraitTexture(f.retrato, 'npc') end
        PintarDinero()
        -- Con esto, el clic derecho en la bolsa pone el objeto a la venta en vez de usarlo
        if SetAuctionsTabShowing and secciones.vender then SetAuctionsTabShowing(true) end
        actual = nil
        for _, m in pairs(puestas) do m:Hide() end
        for _, clave in ipairs(ORDEN) do
            if secciones[clave] then S.Elegir(clave) break end
        end
    end)
    f:SetScript('OnHide', function()
        if PlaySound then PlaySound('AuctionWindowClose') end
        S.CerrarDialogo()
        S.Parar()
        local s = secciones[actual]
        if s and s.AlOcultar then s.AlOcultar() end
        if SetAuctionsTabShowing then SetAuctionsTabShowing(false) end
        -- Cerrarla es despedirse del subastador
        if S.abierta then CloseAuctionHouse() end
    end)
    f:RegisterEvent('PLAYER_MONEY')
    f:SetScript('OnEvent', function()
        PintarDinero()
        S.Botones()
        S.RepasarDialogo()
    end)
    return f
end

function S.Ventana() return f end

function S.Mostrar()
    if not f then Crear() end
    f:Show()
end
