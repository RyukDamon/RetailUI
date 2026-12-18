-- Pestaña Reputación como la de Retail, sobre piedra:
--  * Secciones por expansión (las del juego), grupos con su botón rojo y una barra de color
--    por facción con el nivel escrito dentro (al pasar el ratón, los puntos).
--  * Arriba, un filtro: todas, solo las que suben (sin Exaltado ni inactivas) o solo WotLK.
--  * Clic en una facción: su descripción, lo que falta para el siguiente nivel, sus opciones
--    (barra de experiencia, inactiva, en guerra) y cómo van tus otros personajes. Con las
--    ventanas contraídas se despliega debajo; expandidas, se ve en la página de la derecha,
--    con la escalera de los 8 niveles.
-- Los datos de los personajes son de ReputacionCuenta.lua y las piezas de Paginas.lua.
-- Necesita PersonajeListas.lua; si se quita, vuelve la lista sencilla de reputación.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Personaje, Listas, Cuenta, P = DF.Personaje, DF.PersonajeListas, DF.ReputacionCuenta, DF.Paginas
if not (Personaje and Listas and Cuenta and P) then return end

local Reputacion = {}
DF.Reputacion = Reputacion

local ANCHO, MARGEN = P.ANCHO, P.MARGEN
local ALTO_SECCION, ALTO_FILA, ALTO_PJ = 26, 30, 36
local ANCHO_BARRA = 150
local TINTA, SUAVE, ORO, BLANCO = P.TINTA, P.SUAVE, P.ORO, P.BLANCO
local ROJO = { 1, 0.35, 0.3 }
local Tinta, Texto, Caja, Corta = P.Tinta, P.Texto, P.Caja, P.Corta

local elegida = false  -- nombre de la facción abierta (los números cambian al plegar)
local filtro = 'todas' -- 'todas', 'suben' o 'wotlk'
local FILTROS = {
    { 'todas', 'Todas' },
    { 'suben', 'Solo las que suben', 'Sin las que están en Exaltado ni las inactivas.' },
    { 'wotlk', 'Solo Wrath of the Lich King' },
}

-----------------------------------
-- Datos

local function NombreNivel(n)
    local sexo = UnitSex and UnitSex('player') or 2
    return (GetText and GetText('FACTION_STANDING_LABEL' .. n, sexo)) or _G['FACTION_STANDING_LABEL' .. n] or ''
end
Reputacion.NombreNivel = NombreNivel

local function ColorNivel(n)
    local c = FACTION_BAR_COLORS and FACTION_BAR_COLORS[n]
    if c then return c.r, c.g, c.b end
    return 0.6, 0.6, 0.6
end

-- Filas: { tipo = 'seccion' | 'grupo' | 'faccion', indice, nombre, descripcion, nivel, valor, max,
--          guerra, puedeGuerra, plegada, tieneRep, seguida, hijo, inactiva, seccionDe }
local function Leer()
    local filas, seccion = {}, nil
    for i = 1, GetNumFactions and GetNumFactions() or 0 do
        local nombre, descripcion, nivel, minimo, maximo, valor, guerra, puedeGuerra, cabecera, plegada, tieneRep, seguida, hijo = GetFactionInfo(i)
        if nombre then
            local f = { indice = i, nombre = nombre, descripcion = descripcion, nivel = nivel or 4,
                valor = (valor or 0) - (minimo or 0), max = math.max(1, (maximo or 1) - (minimo or 0)),
                guerra = guerra, puedeGuerra = puedeGuerra, plegada = plegada, tieneRep = tieneRep or not cabecera,
                seguida = seguida, hijo = hijo, inactiva = IsFactionInactive and IsFactionInactive(i) }
            if cabecera and not hijo then
                f.tipo = 'seccion'
                seccion = nombre
            else
                f.tipo = cabecera and 'grupo' or 'faccion'
            end
            f.seccionDe = seccion
            filas[#filas + 1] = f
        end
    end
    return filas
end
Reputacion.Leer = Leer

local function Pasa(f)
    if filtro == 'wotlk' then
        return (f.seccionDe or ''):lower():find('lich', 1, true) ~= nil
    elseif filtro == 'suben' then
        if f.tipo == 'seccion' then return f.nombre ~= FACTION_INACTIVE end
        if f.inactiva then return false end
        return not (f.tipo == 'faccion' and f.nivel >= 8)
    end
    return true
end

-- Lo que se ve con el filtro; las secciones abiertas que quedan vacías no se muestran
local function Filtrar(filas)
    local r, k = {}, 1
    for _, f in ipairs(filas) do if Pasa(f) then r[#r + 1] = f end end
    while k <= #r do
        local f, siguiente = r[k], r[k + 1]
        if f.tipo == 'seccion' and not f.plegada and (not siguiente or siguiente.tipo == 'seccion') then
            table.remove(r, k)
        else
            k = k + 1
        end
    end
    return r
end

local function Puntos(f) return P.Miles(f.valor) .. ' / ' .. P.Miles(f.max) end
local function Falta(f)
    if f.nivel >= 8 then return 'Nivel máximo' end
    return 'Faltan ' .. P.Miles(f.max - f.valor) .. ' para ' .. NombreNivel(f.nivel + 1)
end

-----------------------------------
-- Acciones (las de la ventana del juego)

local Redibujar

local function Seguir(f)
    if SetWatchedFactionIndex then SetWatchedFactionIndex(f.seguida and 0 or f.indice) end
    Redibujar()
end
local function Inactiva(f)
    if f.inactiva then
        if SetFactionActive then SetFactionActive(f.indice) end
    elseif SetFactionInactive then
        SetFactionInactive(f.indice)
    end
    Redibujar()
end
local function Guerra(f)
    if f.puedeGuerra and FactionToggleAtWar then FactionToggleAtWar(f.indice) end
    Redibujar()
end

StaticPopupDialogs['DF_QUITAR_PERSONAJE_REPUTACION'] = {
    text = '¿Quitar a %s de la reputación de tus personajes?\n\nSi entras otra vez con ese personaje, vuelve a aparecer.',
    button1 = 'Quitar',
    button2 = 'Cancelar',
    OnAccept = function(self)
        Cuenta.Quitar(self.data)
        Redibujar()
    end,
    timeout = 0, whileDead = 1, hideOnEscape = 1,
}

-----------------------------------
-- Piezas

-- Barra con borde y el nivel escrito dentro
local function Barra(padre, ancho, alto)
    local marco = CreateFrame('Frame', nil, padre)
    marco:SetWidth(ancho + 6); marco:SetHeight(alto + 6)
    Caja(marco, 0.03, 0.03, 0.03, 1, { 0.45, 0.41, 0.32 })
    local b = CreateFrame('StatusBar', nil, marco)
    b:SetPoint('TOPLEFT', 3, -3)
    b:SetPoint('BOTTOMRIGHT', -3, 3)
    b:SetStatusBarTexture('Interface\\TargetingFrame\\UI-StatusBar')
    b.texto = Texto(b, 'GameFontHighlightSmall', 11, BLANCO, 'CENTER')
    b.texto:SetPoint('CENTER', 0, 0)
    marco.barra = b
    return marco
end

local function PonerBarra(m, nivel, valor, max, texto)
    local b = m.barra
    b:SetMinMaxValues(0, math.max(1, max))
    b:SetValue(math.min(valor, max))
    b:SetStatusBarColor(ColorNivel(nivel))
    b.texto:SetText(texto or NombreNivel(nivel))
end

local function CrearSeccion(padre)
    local b = P.CrearSeccion(padre, ALTO_SECCION)
    b:SetScript('OnClick', function(self)
        local f = self.f
        if f.plegada then ExpandFactionHeader(f.indice) else CollapseFactionHeader(f.indice) end
        Redibujar()
    end)
    return b
end

local function Elegir(f)
    if elegida == f.nombre and Corta() then elegida = false else elegida = f.nombre end
    if PlaySound then PlaySound('igMainMenuOptionCheckBoxOn') end
    Redibujar()
end

local function CrearFila(padre)
    local b = CreateFrame('Button', nil, padre)
    b:SetWidth(ANCHO); b:SetHeight(ALTO_FILA)
    b:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
    b.luz = b:CreateTexture(nil, 'BACKGROUND')
    b.luz:SetAllPoints()
    b.luz:SetTexture(0.55, 0.4, 0.1, 0.4)
    -- Plegar un grupo (el botón rojo de la ventana del juego)
    b.signo = CreateFrame('Button', nil, b)
    b.signo:SetWidth(16); b.signo:SetHeight(16)
    b.signo:SetPoint('LEFT', 12, 0)
    b.signo:SetScript('OnClick', function()
        local f = b.f
        if f.plegada then ExpandFactionHeader(f.indice) else CollapseFactionHeader(f.indice) end
        Redibujar()
    end)
    b.nombre = Texto(b, 'GameFontHighlight', 13, BLANCO)
    b.barra = Barra(b, ANCHO_BARRA, 14)
    b.barra:SetPoint('RIGHT', -10, 0)
    b.nombre:SetPoint('RIGHT', b.barra, 'LEFT', -8, 0)
    b:SetScript('OnClick', function(self)
        local f = self.f
        if not f.tieneRep then -- grupo sin reputación propia: solo se pliega
            if f.plegada then ExpandFactionHeader(f.indice) else CollapseFactionHeader(f.indice) end
            Redibujar()
            return
        end
        Elegir(f)
    end)
    -- Al pasar el ratón, la barra dice los puntos (como en el juego)
    b:SetScript('OnEnter', function(self)
        local f = self.f
        if not f.tieneRep then return end
        self.barra.barra.texto:SetText(Puntos(f))
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText(f.nombre, 1, 1, 1)
        GameTooltip:AddLine(NombreNivel(f.nivel) .. ': ' .. Puntos(f), 1, 0.82, 0)
        GameTooltip:AddLine('Clic: ver las opciones', 0.25, 1, 0.25)
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function(self)
        if self.f.tieneRep then self.barra.barra.texto:SetText(NombreNivel(self.f.nivel)) end
        GameTooltip:Hide()
    end)
    return b
end

local function PonerFila(b, f, abierta)
    b.f = f
    local x = f.tipo == 'grupo' and 36 or (f.hijo and 44 or 16)
    if f.tipo == 'grupo' then
        local t = f.plegada and 'Interface\\Buttons\\UI-PlusButton-Up' or 'Interface\\Buttons\\UI-MinusButton-Up'
        b.signo:SetNormalTexture(t)
        b.signo:Show()
    else
        b.signo:Hide()
    end
    b.nombre:ClearAllPoints()
    b.nombre:SetPoint('LEFT', x, 0)
    b.nombre:SetPoint('RIGHT', b.barra, 'LEFT', -8, 0)
    b.nombre:SetText(f.nombre)
    Tinta(b.nombre, f.guerra and ROJO or (f.seguida and ORO) or (f.inactiva and SUAVE) or BLANCO)
    if f.tieneRep then
        PonerBarra(b.barra, f.nivel, f.valor, f.max)
        b.barra:Show()
    else
        b.barra:Hide()
    end
    if abierta then b.luz:Show() else b.luz:Hide() end
end

-- Las tres opciones: casillas en un marco (la caja de debajo o la página de la derecha)
local function Casillas(padre, nombre, dos)
    local c = {}
    c.seguir = P.Casilla(padre, nombre .. '1', 'Mostrar como barra de experiencia', function() Seguir(padre.f) end)
    c.inactiva = P.Casilla(padre, nombre .. '2', dos and 'Inactiva' or 'Mover a Inactivas', function() Inactiva(padre.f) end)
    c.guerra = P.Casilla(padre, nombre .. '3', 'En guerra', function() Guerra(padre.f) end)
    return c
end

local function PonerCasillas(c, f)
    c.seguir:SetChecked(f.seguida and 1 or nil)
    c.inactiva:SetChecked(f.inactiva and 1 or nil)
    c.guerra:SetChecked(f.guerra and 1 or nil)
    c.guerra:Activa(f.puedeGuerra and f.tipo == 'faccion')
    if c.guerra.texto then
        c.guerra.texto:SetText(f.puedeGuerra and 'En guerra' or 'En guerra (esta facción no lo permite)')
        if f.puedeGuerra then Tinta(c.guerra.texto, ROJO) end
    end
    c.inactiva:Activa(f.tipo == 'faccion')
end

-- «Tharok Venerado · Lumina Honorable»: los otros personajes, en una línea
local function OtrosEnTexto(nombre)
    local partes = {}
    for _, pj in ipairs(Cuenta.Reparto(nombre)) do
        if not pj.yo then
            local c = P.ColorClase(pj.clase)
            partes[#partes + 1] = string.format('|cff%02x%02x%02x%s|r %s', c[1] * 255, c[2] * 255, c[3] * 255, pj.nombre, NombreNivel(pj.nivel))
        end
    end
    if #partes == 0 then return 'Tus otros personajes aparecen aquí cuando entras con ellos.' end
    return 'Tus personajes: ' .. table.concat(partes, '  ·  ')
end

-----------------------------------
-- Contraída: la caja debajo de la facción

local function CrearCaja(padre)
    local c = CreateFrame('Frame', nil, padre)
    c:SetWidth(ANCHO - 24)
    Caja(c, 0, 0, 0, 0.75, P.BORDE)
    c.descripcion = Texto(c, 'GameFontHighlightSmall', 11)
    c.descripcion:SetPoint('TOPLEFT', 12, -10)
    c.descripcion:SetWidth(ANCHO - 48)
    c.puntos = Texto(c, 'GameFontHighlight', 12, BLANCO)
    c.falta = Texto(c, 'GameFontHighlightSmall', 11, SUAVE, 'RIGHT')
    c.falta:SetPoint('RIGHT', c, 'TOPRIGHT', -14, 0)
    c.casillas = Casillas(c, 'DFReputacionCaja', true)
    c.otros = Texto(c, 'GameFontHighlightSmall', 11, SUAVE)
    c.otros:SetWidth(ANCHO - 48)
    return c
end

local function PonerCaja(c, f, y)
    c.f = f
    c.descripcion:SetText(f.descripcion or '')
    local alto = (f.descripcion and f.descripcion ~= '') and (tonumber((c.descripcion:GetStringHeight())) or 14) + 8 or 0
    local fila = 10 + alto
    c.puntos:ClearAllPoints()
    c.puntos:SetPoint('TOPLEFT', 12, -fila)
    c.puntos:SetText(NombreNivel(f.nivel) .. '  ' .. Puntos(f))
    c.falta:ClearAllPoints()
    c.falta:SetPoint('TOPRIGHT', -14, -fila - 1)
    c.falta:SetText(Falta(f))
    fila = fila + 22
    local k = c.casillas
    k.seguir:ClearAllPoints(); k.seguir:SetPoint('TOPLEFT', 8, -fila)
    k.inactiva:ClearAllPoints(); k.inactiva:SetPoint('TOPLEFT', 250, -fila)
    k.guerra:ClearAllPoints(); k.guerra:SetPoint('TOPLEFT', 250, -fila - 22)
    PonerCasillas(k, f)
    if f.tipo == 'faccion' and f.puedeGuerra then k.guerra:Show() else k.guerra:Hide() end
    fila = fila + ((f.tipo == 'faccion' and f.puedeGuerra) and 48 or 28)
    c.otros:ClearAllPoints()
    c.otros:SetPoint('TOPLEFT', 12, -fila)
    c.otros:SetText(OtrosEnTexto(f.nombre))
    fila = fila + (tonumber((c.otros:GetStringHeight())) or 14) + 10
    c:SetHeight(fila)
    c:ClearAllPoints()
    c:SetPoint('TOPLEFT', 12, -y)
    c:Show()
    return fila + 6
end

-----------------------------------
-- Expandida: la página de la derecha

local function ClicPersonaje(self, boton)
    if boton ~= 'RightButton' or not self.pj or self.pj.yo then return end
    local d = StaticPopup_Show('DF_QUITAR_PERSONAJE_REPUTACION', self.pj.nombre)
    if d then d.data = self.pj.nombre end
end

local function CrearPersonaje(padre)
    local b = CreateFrame('Button', nil, padre)
    b:RegisterForClicks('RightButtonUp')
    b:SetWidth(ANCHO); b:SetHeight(ALTO_PJ - 4)
    Caja(b, 0, 0, 0, 0.45, P.BORDE)
    b.nombre = Texto(b, 'GameFontHighlight', 13, BLANCO)
    b.nombre:SetPoint('LEFT', 12, 0)
    b.barra = Barra(b, 160, 13)
    b.barra:SetPoint('RIGHT', -10, 0)
    b:SetScript('OnClick', ClicPersonaje)
    b:SetScript('OnEnter', function(self)
        local pj = self.pj
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText(pj.nombre, 1, 1, 1)
        GameTooltip:AddLine(NombreNivel(pj.nivel) .. ': ' .. P.Miles(pj.valor) .. ' / ' .. P.Miles(pj.max), 1, 0.82, 0)
        if not pj.yo then
            GameTooltip:AddLine('Lo que tenía la última vez que entraste.', nil, nil, nil, true)
            GameTooltip:AddLine('Clic derecho: quitarlo de la lista', 0.6, 0.6, 0.6)
        end
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    return b
end

local function DibujarDetalle(v, f)
    local h = v.detalle
    h.f = f
    if not f then h.contenido:Hide() return end
    h.contenido:Show()
    h.nombre:SetText(f.nombre)
    h.seccion:SetText(f.seccionDe or '')
    h.descripcion:SetText(f.descripcion or '')
    for n, s in ipairs(h.escalera) do
        local valor = n < f.nivel and 1 or (n == f.nivel and f.valor / f.max or 0)
        s.barra:SetMinMaxValues(0, 1)
        s.barra:SetValue(valor)
        s.barra:SetStatusBarColor(ColorNivel(n))
        s.texto:SetText(NombreNivel(n))
        Tinta(s.texto, n == f.nivel and BLANCO or SUAVE)
    end
    local actual = h.escalera[f.nivel]
    h.marca:ClearAllPoints()
    if actual then
        h.marca:SetPoint('BOTTOM', actual, 'TOP', 0, -2)
        h.marca:Show()
    else
        h.marca:Hide()
    end
    h.puntos:SetText(NombreNivel(f.nivel) .. ': ' .. Puntos(f))
    h.falta:SetText(Falta(f))
    PonerCasillas(h.casillas, f)
    local z, y = h.zona, 0
    local d = z.deposito
    d:Empezar()
    local l = Cuenta.Reparto(f.nombre)
    for _, pj in ipairs(l) do
        local b = d:Tomar('personaje', CrearPersonaje)
        b.pj = pj
        b.nombre:SetText(pj.nombre .. (pj.yo and ' |cffa0a0a0(tú)|r' or ''))
        Tinta(b.nombre, P.ColorClase(pj.clase))
        PonerBarra(b.barra, pj.nivel, pj.valor, pj.max)
        b:ClearAllPoints()
        b:SetPoint('TOPLEFT', 0, -y)
        y = y + ALTO_PJ
    end
    d:Terminar()
    z:Alto(y)
    if #l <= 1 then h.vacio:Show() else h.vacio:Hide() end
end

local function CrearDetalle(v)
    local o = P.Hoja(v)
    v.detalle = o
    o:SetPoint('TOPLEFT', P.LADO + P.PAG + P.LOMO, -P.ARRIBA)
    local c = CreateFrame('Frame', nil, o)
    c:SetAllPoints()
    o.contenido = c
    o.nombre = Texto(c, 'QuestTitleFont', 19, ORO)
    o.nombre:SetPoint('TOPLEFT', MARGEN, -34)
    o.nombre:SetWidth(ANCHO)
    o.seccion = Texto(c, 'GameFontHighlightSmall', 11, SUAVE)
    o.seccion:SetPoint('TOPLEFT', o.nombre, 'BOTTOMLEFT', 0, -4)
    o.descripcion = Texto(c, 'GameFontHighlight', 12)
    o.descripcion:SetPoint('TOPLEFT', MARGEN, -80)
    o.descripcion:SetWidth(ANCHO)
    o.descripcion:SetHeight(48)
    o.descripcion:SetJustifyV('TOP')
    P.Linea(c, MARGEN - 4, 134, ANCHO + 18)
    -- La escalera de los 8 niveles, de Odiado a Exaltado
    o.escalera = {}
    local ancho = math.floor(ANCHO / 8)
    for n = 1, 8 do
        local s = Barra(c, ancho - 10, 12)
        s:SetPoint('TOPLEFT', MARGEN + (n - 1) * ancho, -160)
        s.texto = Texto(c, 'GameFontHighlightSmall', 10, SUAVE, 'CENTER')
        s.texto:SetPoint('TOP', s, 'BOTTOM', 0, -3)
        o.escalera[n] = s
    end
    o.marca = c:CreateTexture(nil, 'OVERLAY')
    o.marca:SetTexture('Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up')
    o.marca:SetWidth(20); o.marca:SetHeight(20)
    o.puntos = Texto(c, 'GameFontHighlight', 14, BLANCO)
    o.puntos:SetPoint('TOPLEFT', MARGEN, -206)
    o.falta = Texto(c, 'GameFontHighlight', 12, TINTA, 'RIGHT')
    o.falta:SetPoint('TOPRIGHT', o, 'TOPLEFT', MARGEN + ANCHO, -208)
    o.casillas = Casillas(o, 'DFReputacionDetalle')
    for k, cual in ipairs({ 'seguir', 'inactiva', 'guerra' }) do
        local b = o.casillas[cual]
        b:SetParent(c)
        b:SetPoint('TOPLEFT', MARGEN - 2, -232 - (k - 1) * 26)
    end
    P.Linea(c, MARGEN - 4, 318, ANCHO + 18)
    o.otros = Texto(c, 'QuestTitleFont', 15)
    o.otros:SetPoint('TOPLEFT', MARGEN, -336)
    o.otros:SetText('Tus personajes')
    o.zona = P.Zona(c, 'DFReputacionPersonajes', 360, 522)
    o.vacio = Texto(c, 'GameFontHighlightSmall', 11, SUAVE)
    o.vacio:SetPoint('TOPLEFT', MARGEN, -400)
    o.vacio:SetWidth(ANCHO)
    o.vacio:SetText('Tus otros personajes aparecen aquí cuando entras con ellos.')
end

-----------------------------------
-- La ventana

local function DibujarLista(v, filas, abierta)
    local z = v.lista.zona
    local d, y = z.deposito, 0
    d:Empezar()
    v.caja:Hide()
    for _, f in ipairs(filas) do
        if f.tipo == 'seccion' then
            local b = d:Tomar('seccion', CrearSeccion)
            b.f = f
            b.texto:SetText(f.nombre)
            b:Plegada(f.plegada)
            b:ClearAllPoints()
            b:SetPoint('TOPLEFT', 0, -y)
            y = y + ALTO_SECCION + 4
        else
            local b = d:Tomar('fila', CrearFila)
            local esta = abierta and f == abierta
            PonerFila(b, f, esta)
            b:ClearAllPoints()
            b:SetPoint('TOPLEFT', 0, -y)
            y = y + ALTO_FILA
            if esta and Corta() then y = y + PonerCaja(v.caja, f, y) end
        end
    end
    d:Terminar()
    z:Alto(y)
end

local function Medir(v)
    if Corta() then v.detalle:Hide() else v.detalle:Show() end
end

local function Dibujar(v)
    if not v or not v:IsShown() then return end
    Cuenta.Guardar()
    for _, o in ipairs(FILTROS) do if o[1] == filtro then v.filtro.texto:SetText(o[2]) end end
    local filas = Filtrar(Leer())
    -- Expandida siempre hay una a la derecha: la elegida, la que sigues o la primera
    local abierta, seguida, primera
    for _, f in ipairs(filas) do
        if f.tieneRep and f.tipo ~= 'seccion' then
            if f.nombre == elegida then abierta = f end
            if f.seguida then seguida = f end
            primera = primera or f
        end
    end
    if not abierta and not Corta() then abierta = seguida or primera end
    DibujarLista(v, filas, abierta)
    if not Corta() then DibujarDetalle(v, abierta) end
end

function Redibujar() Dibujar(_G['DFPersonajereputacion']) end

local function Crear(v)
    local h = P.Hoja(v, true)
    v.lista = h
    h:SetPoint('TOPLEFT', P.LADO, -P.ARRIBA)
    h.titulo = Texto(h, 'QuestTitleFont', 18)
    h.titulo:SetPoint('TOPLEFT', MARGEN, -32)
    h.titulo:SetText('Reputación')
    v.filtro = P.Desplegable(h, 220)
    v.menu = Personaje.CrearMenu(h, 240, 4)
    v.filtro:SetScript('OnClick', function(self)
        local items = {}
        for _, o in ipairs(FILTROS) do
            items[#items + 1] = { texto = o[2], marcado = filtro == o[1], alClic = function()
                filtro = o[1]
                Redibujar()
            end, ayuda = o[3] and function()
                GameTooltip:SetText(o[2], 1, 1, 1)
                GameTooltip:AddLine(o[3], nil, nil, nil, true)
            end }
        end
        v.menu:Alternar(self, items)
    end)
    h.zona = P.Zona(h, 'DFReputacionLista', 60, 522)
    v.caja = CrearCaja(h.zona.dentro)
    v.caja:Hide()
    CrearDetalle(v)
end

-- PersonajeListas la usa en lugar de su lista
Listas.LISTAS.reputacion.propia = {
    Crear = Crear,
    Medir = Medir,
    Dibujar = Dibujar,
    AlMostrar = function(v)
        if Corta() then elegida = false end
        v.menu:Hide()
        Medir(v)
    end,
}
-- Cuando el juego cambia la reputación (o la mueve a Inactivas), se vuelve a dibujar
Cuenta.AlGuardar = Redibujar
