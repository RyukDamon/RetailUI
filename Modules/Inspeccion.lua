-- Inspeccionar como en Retail: una ventana con dos pestañas, como la tuya.
--  * «Personaje»: su equipo en fichas (nombre, nivel de objeto, gemas y encantamiento),
--    su modelo (se gira y se acerca), nombre, hermandad, GearScore y nivel medio.
--  * «Talentos»: nuestra ventana de talentos mirando los suyos (y su JcJ donde van los glifos).
-- Reemplaza a la ventana de inspección del juego solo si nuestra ventana de Personaje está
-- activada (se desactiva en el menú del addon). Se puede quitar este archivo sin romper nada.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Personaje = DF.Personaje
if not Personaje then return end
local H = DF.Herramientas

local Inspeccion = {}
DF.Inspeccion = Inspeccion

local ANCHO_COL = 380   -- izquierda (armadura) y centro (modelo); la derecha toma el resto
local ALTO_FILA, LADO_ICONO = 42, 34
local ALTO_CATEGORIA = 20
local ARRIBA_FILAS = 34
local PASO_RUEDA = 32
local TAB_ACTIVA = 'Interface\\PaperDollInfoFrame\\UI-CHARACTER-ActiveTab'
local TAB_INACTIVA = 'Interface\\PaperDollInfoFrame\\UI-CHARACTER-InActiveTab'

local ventana, unidad
local desplaz, tope = {}, {} -- lo bajado con la rueda en cada columna, y su máximo
local pestanasTalentos -- las dos pestañas puestas en la ventana de talentos

-- Huecos que se ven del otro (la munición no la manda el servidor)
local function Categorias()
    local r = {}
    for _, cat in ipairs(Personaje.CATEGORIAS) do
        local huecos = {}
        for _, s in ipairs(cat[3]) do
            if s ~= 'Ammo' then huecos[#huecos + 1] = s end
        end
        r[#r + 1] = { cat[2], huecos }
    end
    return r
end

-----------------------------------
-- Pestañas de abajo (mismo dibujo que las de Personaje, Libro y Talentos)

local function Pintar(b, activa)
    local t = activa and TAB_ACTIVA or TAB_INACTIVA
    b.izq:SetTexture(t); b.medio:SetTexture(t); b.der:SetTexture(t)
    b.texto:SetFontObject(activa and GameFontHighlightSmall or GameFontNormalSmall)
    b:SetHeight(activa and 34 or 32)
end

local function Pestana(padre, texto, activa, alClic)
    local b = CreateFrame('Button', nil, padre)
    b:SetWidth(100); b:SetHeight(32)
    b.izq = b:CreateTexture(nil, 'BACKGROUND')
    b.izq:SetWidth(20); b.izq:SetPoint('TOPLEFT'); b.izq:SetPoint('BOTTOMLEFT')
    b.izq:SetTexCoord(0, 0.15625, 0, 1)
    b.der = b:CreateTexture(nil, 'BACKGROUND')
    b.der:SetWidth(20); b.der:SetPoint('TOPRIGHT'); b.der:SetPoint('BOTTOMRIGHT')
    b.der:SetTexCoord(0.84375, 1, 0, 1)
    b.medio = b:CreateTexture(nil, 'BACKGROUND')
    b.medio:SetPoint('TOPLEFT', b.izq, 'TOPRIGHT'); b.medio:SetPoint('BOTTOMRIGHT', b.der, 'BOTTOMLEFT')
    b.medio:SetTexCoord(0.15625, 0.84375, 0, 1)
    b:SetHighlightTexture('Interface\\PaperDollInfoFrame\\UI-Character-Tab-Highlight', 'ADD')
    b.texto = b:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    b.texto:SetPoint('CENTER', 0, 2)
    b.texto:SetText(texto)
    Pintar(b, activa)
    b:SetScript('OnClick', function()
        if PlaySound then PlaySound('igCharacterInfoTab') end
        alClic()
    end)
    b:SetFrameLevel(padre:GetFrameLevel() + 2)
    return b
end

-- Dos pestañas: Personaje y Talentos, colgando debajo de la ventana
local function Pestanas(padre, cual)
    local p = Pestana(padre, 'Personaje', cual == 1, function() Inspeccion.VerPersonaje() end)
    p:SetPoint('TOPLEFT', padre, 'BOTTOMLEFT', 14, 4)
    local t = Pestana(padre, 'Talentos', cual == 2, function() Inspeccion.VerTalentos() end)
    t:SetPoint('LEFT', p, 'RIGHT', -14, 0)
    return { p, t }
end

-----------------------------------
-- Fichas del equipo

local function Titulo(p, texto)
    local t = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    t:SetPoint('TOP', 0, -8)
    t:SetText(texto)
    local raya = p:CreateTexture(nil, 'ARTWORK')
    raya:SetHeight(1)
    raya:SetPoint('TOPLEFT', 8, -24); raya:SetPoint('TOPRIGHT', -8, -24)
    raya:SetTexture(1, 0.82, 0, 0.35)
    return t
end

local function CrearCategoria(p, texto)
    local b = CreateFrame('Frame', nil, p)
    b:SetHeight(ALTO_CATEGORIA)
    b.texto = b:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    b.texto:SetPoint('LEFT', 4, 0)
    b.texto:SetText(string.upper(texto))
    b.raya = b:CreateTexture(nil, 'ARTWORK')
    b.raya:SetHeight(1)
    b.raya:SetPoint('LEFT', b.texto, 'RIGHT', 6, 0)
    b.raya:SetPoint('RIGHT', -2, 0)
    b.raya:SetTexture(1, 0.82, 0, 0.25)
    return b
end

local function CrearFila(p, hueco)
    local f = CreateFrame('Button', nil, p)
    f:SetHeight(ALTO_FILA)
    f:SetFrameLevel(p:GetFrameLevel() + 1)
    f:RegisterForClicks('LeftButtonUp')
    f:SetBackdrop(Personaje.FICHA)
    f:SetBackdropColor(0.06, 0.06, 0.07, 0.9)
    f:SetBackdropBorderColor(0.35, 0.35, 0.4, 0.9)
    f.slot = hueco
    f.brillo = f:CreateTexture(nil, 'HIGHLIGHT')
    f.brillo:SetPoint('TOPLEFT', 3, -3); f.brillo:SetPoint('BOTTOMRIGHT', -3, 3)
    f.brillo:SetTexture(1, 0.82, 0, 0.08)
    f.icono = f:CreateTexture(nil, 'ARTWORK')
    f.icono:SetWidth(LADO_ICONO); f.icono:SetHeight(LADO_ICONO)
    f.icono:SetPoint('LEFT', 4, 0)
    f.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    f.marco = CreateFrame('Frame', nil, f)
    f.marco:SetWidth(44); f.marco:SetHeight(28)
    f.marco:SetPoint('RIGHT', -4, 0)
    f.marco:SetBackdrop(Personaje.FICHA)
    f.marco:SetBackdropColor(0, 0, 0, 0.8)
    f.marco:SetBackdropBorderColor(0.85, 0.68, 0.2, 1)
    f.nivel = Personaje.CrearNivel(f.marco)
    f.cuadros = {}
    f.hueco = f:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
    f.hueco:SetPoint('BOTTOMLEFT', LADO_ICONO + 10, 6)
    f.hueco:SetJustifyH('LEFT')
    f.hueco:SetText(string.upper(Personaje.NOMBRE_HUECO[hueco] or hueco))
    f.objeto = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    f.objeto:SetPoint('TOPLEFT', LADO_ICONO + 10, -6)
    f.objeto:SetPoint('RIGHT', f.marco, 'LEFT', -6, 0)
    f.objeto:SetJustifyH('LEFT')
    f:SetScript('OnEnter', function(self)
        if not (unidad and self.id and self.enlace) then return end
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetHyperlink(self.enlace)
        GameTooltip:Show()
    end)
    f:SetScript('OnLeave', function() GameTooltip:Hide() end)
    -- Mayús + clic: enlace al chat; Ctrl + clic: probártelo
    f:SetScript('OnClick', function(self)
        if not self.enlace then return end
        if IsModifiedClick and IsModifiedClick('CHATLINK') and ChatEdit_InsertLink then
            ChatEdit_InsertLink(self.enlace)
        elseif IsModifiedClick and IsModifiedClick('DRESSUP') and DressUpItemLink then
            DressUpItemLink(self.enlace)
        end
    end)
    return f
end

-- Dos columnas de equipo: la izquierda con Armadura y la derecha con Armas, Accesorios y Extras
local function OrdenarColumna(col)
    local e = col.marco
    local alto = e:GetHeight()
    alto = (alto and alto > 0) and alto or 600
    local d = desplaz[col.n] or 0
    local arriba, abajo = -ARRIBA_FILAS, -(alto - 6)
    local function Poner(f, y, h)
        if y <= arriba + 0.5 and y - h >= abajo - 0.5 then
            f:ClearAllPoints()
            f:SetPoint('TOPLEFT', e, 'TOPLEFT', 6, y)
            f:SetPoint('RIGHT', e, 'RIGHT', -6, 0)
            f:Show()
        else
            f:Hide()
        end
    end
    local y = arriba + d
    for _, cat in ipairs(col.categorias) do
        Poner(cat, y, ALTO_CATEGORIA)
        y = y - ALTO_CATEGORIA - 2
        for _, f in ipairs(cat.filas) do
            Poner(f, y, ALTO_FILA)
            y = y - ALTO_FILA - 2
        end
        y = y - 4
    end
    tope[col.n] = math.max(0, ((arriba + d) - y) - (arriba - abajo))
    if d > tope[col.n] then
        desplaz[col.n] = tope[col.n]
        return OrdenarColumna(col)
    end
end

function Inspeccion.Ordenar()
    if not ventana then return end
    for _, col in ipairs(ventana.columnas) do OrdenarColumna(col) end
end

-- Lo ya cargado del inspeccionado, para no perderlo cuando se aleja (el servidor deja de
-- mandar sus datos), cuando cambias de objetivo o cuando otro addon inspecciona a otro.
-- Solo se reemplaza con datos nuevos de ESE mismo jugador (mismo GUID), nunca con vacíos.
local memo

local function Vivo()
    return memo and unidad and UnitExists(unidad) and UnitGUID(unidad) == memo.guid
end

local function Leer()
    if not Vivo() then return end
    for _, cat in ipairs(ventana.categorias) do
        for _, f in ipairs(cat.filas) do
            local id = GetInventorySlotInfo(f.slot .. 'Slot')
            local p = memo.piezas[f.slot] or {}
            memo.piezas[f.slot] = p
            p.id = id
            local textura = id and GetInventoryItemTexture(unidad, id)
            local enlace = id and GetInventoryItemLink(unidad, id)
            if textura then p.textura = textura end
            if enlace then p.enlace = enlace end
        end
    end
    memo.nombre = UnitPVPName and UnitPVPName(unidad) or UnitName(unidad) or memo.nombre
    memo.corto = UnitName(unidad) or memo.corto
    memo.clase, memo.archivo = UnitClass(unidad)
    memo.nivel, memo.raza = UnitLevel(unidad), UnitRace(unidad)
    local hermandad, rango = GetGuildInfo(unidad)
    if hermandad then memo.hermandad, memo.rango = hermandad, rango end
    local N = DF.NivelObjeto
    if N and N.Calcular then
        local medio, gs = N.Calcular(unidad)
        if medio and medio > 0 then memo.medio = medio end
        if gs and gs > 0 then memo.gs = gs end
    end
end

-- Dibuja su equipo; devuelve true si falta algún enlace (el servidor aún no lo mandó)
function Inspeccion.Dibujar()
    if not (ventana and memo) then return end
    Leer()
    local falta = false
    for _, cat in ipairs(ventana.categorias) do
        for _, f in ipairs(cat.filas) do
            local p = memo.piezas[f.slot] or {}
            local textura, enlace = p.textura, p.enlace
            f.id, f.enlace = p.id, enlace
            if textura and not enlace then falta = true end
            f.icono:SetTexture(textura or 'Interface\\PaperDoll\\UI-PaperDoll-Slot-' .. f.slot)
            if enlace then
                local nombre, _, calidad, nivel = GetItemInfo(enlace)
                f.objeto:SetText(nombre or enlace:match('%[(.-)%]') or '')
                local c = H.ColorCalidad and H.ColorCalidad(calidad) or (ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[calidad or 1])
                if c then f.objeto:SetTextColor(c.r, c.g, c.b) else f.objeto:SetTextColor(1, 1, 1) end
                f.nivel:SetText((nivel and nivel > 1 and f.slot ~= 'Shirt' and f.slot ~= 'Tabard') and nivel or '')
                f.marco:Show()
            else
                f.objeto:SetText(textura and 'Cargando...' or 'Vacío')
                f.objeto:SetTextColor(0.5, 0.5, 0.5)
                f.nivel:SetText('')
                f.marco:Hide()
            end
            f.mejoras = (enlace and f.slot ~= 'Shirt' and f.slot ~= 'Tabard') and Personaje.Mejoras(f.slot, enlace) or {}
            Personaje.DibujarCuadros(f, f.mejoras)
        end
    end
    Inspeccion.Ordenar()
    -- Centro: nombre, nivel y clase, hermandad, GearScore y nivel medio
    local c = ventana.centro
    c.nombre:SetText(memo.nombre or '')
    c.clase:SetText('Nivel ' .. (memo.nivel or '?') .. ' ' .. (memo.clase or '') .. ' - ' .. (memo.raza or ''))
    local cc = RAID_CLASS_COLORS and RAID_CLASS_COLORS[memo.archivo or '']
    if cc then c.clase:SetTextColor(cc.r, cc.g, cc.b) end
    c.hermandad:SetText(memo.hermandad and ('<' .. memo.hermandad .. '>' .. (memo.rango and ('  ' .. memo.rango) or '')) or '')
    c.nivel.valor:SetText(memo.medio and string.format('%.1f', memo.medio) or '-')
    c.gs.valor:SetText(memo.gs or '-')
    ventana.titulo:SetText(memo.corto or '')
    if Vivo() and ventana.retrato and SetPortraitTexture then SetPortraitTexture(ventana.retrato, unidad) end
    -- Lejos: se ve lo guardado y no se insiste
    return falta and Vivo()
end

local function Recuadro(c, etiqueta, x, r, g, b)
    local f = CreateFrame('Frame', nil, c)
    f:SetWidth(150); f:SetHeight(52)
    f:SetPoint('BOTTOM', x, 12)
    f:SetFrameLevel(c:GetFrameLevel() + 4)
    H.Interior(f)
    f.etiqueta = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    f.etiqueta:SetPoint('TOP', 0, -6)
    f.etiqueta:SetText(etiqueta)
    f.valor = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormalHuge')
    f.valor:SetPoint('BOTTOM', 0, 6)
    f.valor:SetTextColor(r, g, b)
    return f
end

local function Crear()
    local v = Personaje.CrearMarco('DFInspeccion', '')
    ventana = v
    -- Mismo ancho que tu ventana de Personaje: tres columnas
    local anchoTotal = Personaje.Medida()
    v:SetWidth(anchoTotal)
    local arriba = Personaje.ARRIBA

    -- Columna de equipo con sus categorías (rueda para bajar si no caben)
    v.categorias, v.columnas = {}, {}
    local function Columna(n, marco, desde, hasta)
        H.Interior(marco)
        Titulo(marco, 'EQUIPO')
        local col = { n = n, marco = marco, categorias = {} }
        for k = desde, hasta do
            local cat = Categorias()[k]
            local b = CrearCategoria(marco, cat[1])
            b.filas = {}
            for i, s in ipairs(cat[2]) do b.filas[i] = CrearFila(marco, s) end
            v.categorias[k] = b
            col.categorias[#col.categorias + 1] = b
        end
        marco:EnableMouseWheel(true)
        marco:SetScript('OnMouseWheel', function(_, d)
            desplaz[n] = math.max(0, math.min(tope[n] or 0, (desplaz[n] or 0) - d * PASO_RUEDA))
            OrdenarColumna(col)
        end)
        v.columnas[n] = col
    end

    -- Izquierda: armadura
    local e = CreateFrame('Frame', nil, v)
    e:SetPoint('TOPLEFT', 12, -arriba)
    e:SetPoint('BOTTOMLEFT', 12, 12)
    e:SetWidth(ANCHO_COL)
    v.equipo = e
    Columna(1, e, 1, 1)

    -- Centro: nombre, modelo, GearScore y nivel medio
    local c = CreateFrame('Frame', nil, v)
    c:SetPoint('TOPLEFT', e, 'TOPRIGHT', 8, 0)
    c:SetPoint('BOTTOMLEFT', e, 'BOTTOMRIGHT', 8, 0)
    c:SetWidth(ANCHO_COL)
    H.Interior(c, true)
    v.centro = c
    c.nombre = c:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    c.nombre:SetPoint('TOP', 0, -12)
    c.clase = c:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    c.clase:SetPoint('TOP', c.nombre, 'BOTTOM', 0, -4)
    c.hermandad = c:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    c.hermandad:SetPoint('TOP', c.clase, 'BOTTOM', 0, -3)
    c.hermandad:SetTextColor(0.25, 1, 0.25)
    c.modelo = CreateFrame('PlayerModel', 'DFInspeccionModelo', c)
    c.modelo:SetPoint('TOPLEFT', 4, -62)
    c.modelo:SetPoint('BOTTOMRIGHT', -4, 68)
    c.modelo:SetFrameLevel(c:GetFrameLevel() + 2)
    if DF.PersonajeModelo then DF.PersonajeModelo.Enganchar(c.modelo) end
    c.gs = Recuadro(c, 'GearScore', -80, 1, 0.82, 0)
    c.nivel = Recuadro(c, 'Nivel de objeto', 80, 0.64, 0.21, 0.93)

    -- Derecha: armas, accesorios y extras
    local d = CreateFrame('Frame', nil, v)
    d:SetPoint('TOPLEFT', c, 'TOPRIGHT', 8, 0)
    d:SetPoint('BOTTOMRIGHT', -12, 12)
    v.derecha = d
    Columna(2, d, 2, #Categorias())

    v.pestanas = Pestanas(v, 1)

    -- Mientras falten enlaces (el servidor tarda) se vuelve a mirar unas veces
    local espera, intentos = 0, 0
    v:SetScript('OnUpdate', function(self, t)
        if not self.reintentar then return end
        espera = espera + (t or 0)
        if espera < 0.3 then return end
        espera = 0
        intentos = intentos + 1
        if not Inspeccion.Dibujar() or intentos >= 10 then self.reintentar, intentos = nil, 0 end
    end)
    v:SetScript('OnShow', function()
        if PlaySound then PlaySound('igCharacterInfoOpen') end
    end)
    v:SetScript('OnHide', function()
        if PlaySound then PlaySound('igCharacterInfoClose') end
    end)
end

-----------------------------------
-- Abrir y cambiar de pestaña

local function Pedir(u)
    if NotifyInspect and CanInspect and CanInspect(u) then NotifyInspect(u) end
end

-- Abre la pestaña Personaje con lo que lleva la unidad
function Inspeccion.Abrir(u)
    if not (u and UnitExists(u)) then return end
    if not ventana then Crear() end
    -- Otro jugador: se empieza de cero; el mismo: se conserva lo cargado
    local guid = UnitGUID(u)
    if not memo or memo.guid ~= guid then memo = { guid = guid, piezas = {} } end
    unidad = u
    desplaz = {}
    Pedir(u)
    if DF.Poderes and DF.Poderes.Lugar then DF.Poderes.Lugar(ventana) end
    local T = DF.Talentos
    local vt = T and T.Ventana and T.Ventana()
    if vt and vt:IsShown() then vt:Hide() end
    if ventana.centro.modelo.SetUnit then
        ventana.centro.modelo:SetUnit(u)
        if DF.PersonajeModelo then DF.PersonajeModelo.Reiniciar(ventana.centro.modelo) end
    end
    ventana:Show()
    ventana.reintentar = Inspeccion.Dibujar() or nil
end

-- Volver a la pestaña Personaje: si ya no está cerca, con lo guardado
function Inspeccion.VerPersonaje()
    if not unidad then return end
    local T = DF.Talentos
    local vt = T and T.Ventana and T.Ventana()
    if Vivo() then return Inspeccion.Abrir(unidad) end
    if vt and vt:IsShown() then vt:Hide() end
    if ventana then ventana:Show(); Inspeccion.Dibujar() end
end

-- Pestaña Talentos: nuestra ventana de talentos mirando los suyos
function Inspeccion.VerTalentos()
    local T = DF.Talentos
    if not (unidad and T and T.Inspeccionar) then return end
    -- De lejos, con los talentos guardados la primera vez que se vieron
    if not Vivo() then
        if not (T.TieneFoto and memo and T.TieneFoto(memo.guid)) then
            if H.Aviso then H.Aviso('todavía no se vieron sus talentos: tiene que estar cerca y seleccionado.') end
            return
        end
        if ventana then ventana:Hide() end
        T.Inspeccionar(unidad, { guid = memo.guid, nombre = memo.corto, clase = memo.archivo,
            nombreClase = memo.clase, nivel = memo.nivel })
        return
    end
    local u = unidad
    if ventana then ventana:Hide() end
    T.Inspeccionar(u)
end

function Inspeccion.Ventana() return ventana end
function Inspeccion.Unidad() return unidad end

-----------------------------------
-- En la ventana de talentos, mientras mira al inspeccionado: nuestras dos pestañas en vez
-- de las de Personaje, Libro y Talentos (que son las tuyas)

local function PestanasPropias(mostrar)
    local m = DF.Poderes and DF.Poderes.Miembro and DF.Poderes.Miembro('talentos')
    if not (m and m.pestanas) then return end
    for _, b in ipairs(m.pestanas) do
        if mostrar then b:Show() else b:Hide() end
    end
end

local function TalentosRefrescados(vt)
    local T = DF.Talentos
    vt = vt or (T.Ventana and T.Ventana())
    if not vt then return end
    local mirando = T.Inspeccionando() and unidad and T.UnidadInspeccionada and T.UnidadInspeccionada() == unidad
    if mirando then
        if not pestanasTalentos then
            pestanasTalentos = Pestanas(vt, 2)
            vt:HookScript('OnHide', function()
                for _, b in ipairs(pestanasTalentos) do b:Hide() end
                PestanasPropias(true)
            end)
        end
        for _, b in ipairs(pestanasTalentos) do b:Show() end
        PestanasPropias(false)
    elseif pestanasTalentos then
        for _, b in ipairs(pestanasTalentos) do b:Hide() end
        PestanasPropias(true)
    end
end

if DF.Talentos and DF.Talentos.Enganchar then
    DF.Talentos.Enganchar({ AlRefrescar = TalentosRefrescados })
end

-----------------------------------
-- Reemplazo de la ventana de inspección del juego

local function Usar() return Personaje.Activo and Personaje.Activo() end

local function AlInspeccionar(u)
    if not Usar() or not u then return end
    if InspectFrame and InspectFrame:IsShown() then
        if HideUIPanel then HideUIPanel(InspectFrame) else InspectFrame:Hide() end
    end
    Inspeccion.Abrir(u)
end
Inspeccion.AlInspeccionar = AlInspeccionar

if hooksecurefunc and InspectUnit then hooksecurefunc('InspectUnit', AlInspeccionar) end

local eventos = CreateFrame('Frame')
eventos:RegisterEvent('INSPECT_TALENT_READY')
eventos:RegisterEvent('UNIT_INVENTORY_CHANGED')
eventos:SetScript('OnEvent', function(_, evento, u)
    if not (ventana and ventana:IsShown() and unidad) then return end
    if evento == 'UNIT_INVENTORY_CHANGED' and not (u and UnitIsUnit(u, unidad)) then return end
    if not Vivo() then return end
    ventana.reintentar = Inspeccion.Dibujar() or nil
end)
