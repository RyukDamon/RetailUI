-- Inspeccionar como en Retail: una ventana con dos pestañas, como la tuya.
--  * «Personaje»: su equipo en fichas (Fichas.lua, la misma que en Personaje) en el orden del juego,
--    a los lados de su modelo (se gira, se mueve y se acerca) y con las armas abajo; encima
--    del modelo, su nombre, hermandad, GearScore, nivel medio, camisa y tabardo.
--  * «Talentos»: nuestra ventana de talentos mirando los suyos (y su JcJ donde van los glifos).
-- Reemplaza a la ventana de inspección del juego solo si nuestra ventana de Personaje está
-- activada (se desactiva en el menú del addon). Se puede quitar este archivo sin romper nada.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Personaje = DF.Personaje
if not Personaje then return end
local H = DF.Herramientas
local Fichas = DF.Fichas

local Inspeccion = {}
DF.Inspeccion = Inspeccion

local ARRIBA = 36         -- justo debajo de la barra del título, como en Personaje
local ANCHO_FICHA = 320
local LADO_SUELTA = 44    -- camisa y tabardo: solo el icono, en las esquinas del modelo
local TAB_ACTIVA = 'Interface\\PaperDollInfoFrame\\UI-CHARACTER-ActiveTab'
local TAB_INACTIVA = 'Interface\\PaperDollInfoFrame\\UI-CHARACTER-InActiveTab'

local ventana, unidad
local pestanasTalentos -- las dos pestañas puestas en la ventana de talentos

-- Huecos que se ven del otro (la munición no la manda el servidor)
local HUECOS = {}
for _, cat in ipairs(Personaje.CATEGORIAS) do
    for _, s in ipairs(cat[3]) do
        if s ~= 'Ammo' then HUECOS[#HUECOS + 1] = s end
    end
end
local SUELTAS = { Shirt = 'BOTTOMLEFT', Tabard = 'BOTTOMRIGHT' }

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

local function CrearFila(p, hueco)
    local f = Fichas.Crear(p, SUELTAS[hueco] and 'icono' or 'ficha', hueco,
        { icono = true, nombreHueco = Personaje.NOMBRE_HUECO and Personaje.NOMBRE_HUECO[hueco] })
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

-- Lo ya cargado del inspeccionado, para no perderlo cuando se aleja (el servidor deja de
-- mandar sus datos), cuando cambias de objetivo o cuando otro addon inspecciona a otro.
-- Solo se reemplaza con datos nuevos de ESE mismo jugador (mismo GUID), nunca con vacíos.
local memo

local function Vivo()
    return memo and unidad and UnitExists(unidad) and UnitGUID(unidad) == memo.guid
end

local function Leer()
    if not Vivo() then return end
    for _, s in ipairs(HUECOS) do
        local id = GetInventorySlotInfo(s .. 'Slot')
        local p = memo.piezas[s] or {}
        memo.piezas[s] = p
        p.id = id
        local textura = id and GetInventoryItemTexture(unidad, id)
        local enlace = id and GetInventoryItemLink(unidad, id)
        -- Cambió de arma: lo guardado de la otra mano ya no vale (si sigue ahí, se lee ahora)
        if s == 'MainHand' and enlace and p.enlace and p.enlace ~= enlace then memo.piezas.SecondaryHand = nil end
        if textura then p.textura = textura end
        if enlace then p.enlace = enlace end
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

-- Ancho y alto útiles para las fichas
local function Medidas()
    local ancho, alto = Personaje.Medida()
    return ancho - 24, alto - ARRIBA - 12
end

-- Dibuja su equipo; devuelve true si falta algún enlace (el servidor aún no lo mandó)
function Inspeccion.Dibujar()
    if not (ventana and memo) then return end
    Leer()
    local falta = false
    for _, s in ipairs(HUECOS) do
        local f, p = ventana.fichas[s], memo.piezas[s] or {}
        f.id, f.enlace = p.id, p.enlace
        local sinTexto = f:Poner({ enlace = p.enlace, textura = p.textura, cargando = p.textura and not p.enlace })
        if sinTexto or (p.textura and not p.enlace) then falta = true end
    end
    -- Con un arma de dos manos y nada en la otra, la secundaria no se muestra
    local ancho, alto = Medidas()
    Fichas.ComoElJuego(ventana.equipo, ventana.fichas, ancho, alto, ANCHO_FICHA, Fichas.SobraSecundaria(ventana.fichas))
    -- Centro: nombre, nivel y clase, hermandad, GearScore y nivel medio
    local c = ventana.centro
    c.nombre:SetText(memo.nombre or '')
    c.clase:SetText('Nivel ' .. (memo.nivel or '?') .. ' ' .. (memo.clase or '') .. ' - ' .. (memo.raza or ''))
    local cc = RAID_CLASS_COLORS and RAID_CLASS_COLORS[memo.archivo or '']
    if cc then c.clase:SetTextColor(cc.r, cc.g, cc.b) end
    c.hermandad:SetText(memo.hermandad and ('<' .. memo.hermandad .. '>' .. (memo.rango and ('  ' .. memo.rango) or '')) or '')
    -- La descripción del nombre se ajusta a lo más largo
    local w = 0
    for _, t in ipairs({ c.nombre, c.clase, c.hermandad }) do w = math.max(w, tonumber((t:GetStringWidth())) or 0) end
    if w > 0 then c.cabeza:SetWidth(w + 30) end
    c.nivel.valor:SetText(memo.medio and string.format('%.1f', memo.medio) or '-')
    c.gs.valor:SetText(memo.gs or '-')
    ventana.titulo:SetText(memo.corto or '')
    if Vivo() and ventana.retrato and SetPortraitTexture then SetPortraitTexture(ventana.retrato, unidad) end
    -- Lejos: se ve lo guardado y no se insiste
    return falta and Vivo()
end

local function Crear()
    local v = Personaje.CrearMarco('DFInspeccion', '')
    ventana = v
    local ancho, alto = Medidas()

    -- Equipo: las fichas alrededor del modelo
    local e = CreateFrame('Frame', nil, v)
    e:SetPoint('TOPLEFT', 12, -ARRIBA)
    e:SetPoint('BOTTOMRIGHT', -12, 12)
    H.Interior(e)
    v.equipo = e

    -- Centro: el modelo, con el nombre, el GearScore y el nivel medio encima
    local c = CreateFrame('Frame', nil, v)
    c:SetPoint('TOPLEFT', e, 'TOPLEFT', ANCHO_FICHA + 14, -6)
    c:SetPoint('BOTTOMRIGHT', e, 'BOTTOMRIGHT', -(ANCHO_FICHA + 14), Fichas.AltoArmas(alto))
    c:SetFrameLevel(e:GetFrameLevel() + 1)
    H.Interior(c, true)
    v.centro = c
    c.cabeza = CreateFrame('Frame', nil, c)
    c.cabeza:SetPoint('TOP', 0, -8)
    c.cabeza:SetWidth(240); c.cabeza:SetHeight(62)
    c.cabeza:SetFrameLevel(c:GetFrameLevel() + 6)
    Personaje.Burbuja(c.cabeza)
    c.nombre = c.cabeza:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    c.nombre:SetPoint('TOP', 0, -8)
    c.clase = c.cabeza:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    c.clase:SetPoint('TOP', c.nombre, 'BOTTOM', 0, -3)
    c.hermandad = c.cabeza:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    c.hermandad:SetPoint('TOP', c.clase, 'BOTTOM', 0, -3)
    c.hermandad:SetTextColor(0.25, 1, 0.25)
    c.modelo = CreateFrame('PlayerModel', 'DFInspeccionModelo', c)
    c.modelo:SetPoint('TOPLEFT', 4, -4)
    c.modelo:SetPoint('BOTTOMRIGHT', -4, 4)
    c.modelo:SetFrameLevel(c:GetFrameLevel() + 2)
    if DF.PersonajeModelo then DF.PersonajeModelo.Enganchar(c.modelo) end
    c.gs = Personaje.Recuadro(c, 'GearScore', -80, 1, 0.82, 0)
    c.nivel = Personaje.Recuadro(c, 'Nivel de objeto', 80, 0.64, 0.21, 0.93)

    v.fichas = {}
    for _, s in ipairs(HUECOS) do
        local esquina = SUELTAS[s]
        local f = CrearFila(esquina and c or e, s)
        v.fichas[s] = f
        if esquina then
            f:SetFrameLevel(c:GetFrameLevel() + 6)
            f:SetPoint(esquina, esquina == 'BOTTOMLEFT' and 10 or -10, 12)
            f:Medidas(LADO_SUELTA, LADO_SUELTA)
        end
    end
    Fichas.ComoElJuego(e, v.fichas, ancho, alto, ANCHO_FICHA)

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
