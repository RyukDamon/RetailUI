-- Inspeccionar como en Retail: una ventana con dos pestañas, como la tuya.
--  * «Personaje»: su equipo en fichas (Fichas.lua, la misma que en Personaje) en el orden del juego,
--    a los lados de su modelo (se gira, se mueve y se acerca) y con las armas abajo; encima
--    del modelo, su nombre, hermandad, GearScore, nivel medio, camisa y tabardo.
--  * «Talentos»: una ventana de talentos aparte con los suyos (y su JcJ donde van los glifos).
-- Es independiente: tus ventanas siguen abiertas y esta se pone a su derecha (si no hay sitio, las
-- tuyas se corren a la izquierda mientras tanto). Si la arrastras, se recuerda dónde la dejaste.
-- Mientras está abierta nadie más pide datos (pasar el ratón por otro no la cambia), y si
-- seleccionas a otro jugador pasa a mostrar a ese, en la misma pestaña.
-- Se contrae y se expande por su cuenta, con el botón junto a su X (Contraida.lua).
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

-- A quién se le pidió el equipo la última vez (nuestro o de otro addon). El juego solo guarda los
-- datos de uno: si no es el inspeccionado, lo que conteste no es suyo
local ultimo
if hooksecurefunc and NotifyInspect then
    hooksecurefunc('NotifyInspect', function(u) ultimo = u and UnitGUID(u) or ultimo end)
end
local function Ajeno() return ultimo and memo and ultimo ~= memo.guid end
Inspeccion.Ajeno = Ajeno

-- Carga de los datos: el equipo se ve enseguida, pero los encantamientos y las gemas llegan con
-- la respuesta del servidor, y a veces un poco después del aviso. Se mira cada poco hasta tenerlo
-- todo, y si no contesta se le vuelve a pedir.
local CADA, REPEDIR, PEDIDOS = 0.3, 2, 6
local SEGUIR, TOPE = 1.5, 10 -- segundos mirando después de la respuesta: lo normal y como mucho
local carga -- { pedida, veces, respondida }

local function Cargar() carga = { pedida = GetTime(), veces = 1 } end

local function Pelado()
    local enlaces = {}
    for hueco, p in pairs(memo.piezas) do enlaces[hueco] = p.enlace end
    return Fichas.Pelado(enlaces)
end

local function Pieza(enlace) return enlace and enlace:match('item:(%-?%d+)') end

local function Leer()
    if not Vivo() or Ajeno() then return end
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
        if enlace then
            local misma = Pieza(enlace) == Pieza(p.enlace)
            -- Antes de la respuesta los enlaces llegan sin mejoras, quizá con el número de la
            -- apariencia: se apunta, y que al contestar cambie no es que haya cambiado de pieza
            local sinMejoras = not Fichas.ConMejoras(enlace)
            if not p.previo and sinMejoras and carga and not carga.respondida then p.previo = tonumber(Pieza(enlace)) end
            local eraPrevio = p.previo and p.enlace and tonumber(Pieza(p.enlace)) == p.previo
                and not Fichas.ConMejoras(p.enlace)
            if p.enlace and not misma then
                if not eraPrevio then memo.cambio, p.previo = true, nil end
                p.aspecto = nil
            end
            -- Transfigurado: el número de la apariencia no es el del enlace
            local numero = GetInventoryItemID and GetInventoryItemID(unidad, id)
            if numero and numero > 0 then p.aspecto = numero ~= tonumber(Pieza(enlace)) and numero or nil end
            -- A veces el juego contesta la pieza pelada: no pisa lo que ya se sabía de ella
            if not (misma and Fichas.ConMejoras(p.enlace) and not Fichas.ConMejoras(enlace)) then p.enlace = enlace end
            if p.previo and not p.aspecto and p.previo ~= tonumber(Pieza(p.enlace)) then p.aspecto = p.previo end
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
        local medio, gs, faltan = N.Calcular(unidad)
        if medio and medio > 0 then memo.medio = medio end
        if gs and gs > 0 then memo.gs = gs end
        -- Ya completo: la ficha emergente usa estos mismos números
        if memo.listo and not faltan and N.Guardar and (not carga or carga.respondida and not Pelado()) then
            N.Guardar(memo.guid, gs, medio, true)
        end
    end
end

-- ¿Está contraída? Devuelve el módulo que sabe acomodar el centro estrecho
local function Corta()
    local C = DF.Contraida
    return C and DF.PersonajeContraida and C.Activa('inspeccion') and DF.PersonajeContraida
end
local function Medida()
    local corta = Corta()
    if corta then return (corta.Medida or DF.Contraida.Medida)() end
    return Personaje.Medida()
end

-- Ancho y alto útiles para las fichas, y el ancho de cada una
local function Medidas()
    local ancho, alto = Medida()
    local corta = Corta()
    return ancho - 24, alto - ARRIBA - 12, corta and corta.ANCHO_FICHA or ANCHO_FICHA
end

-----------------------------------
-- Lugar en la pantalla: a la derecha de las tuyas

local db
local function Ajustes()
    if db or not DF.db then return db end
    db = DF.db:RegisterNamespace('Inspeccion', { profile = {} }).profile -- posicion = { x, arriba }
    return db
end

local HUECO = 8 -- separación entre tus ventanas y esta

local function Colocar(v)
    -- Con el orden de ventanas (OrdenVentanas.lua), el lugar lo pone él
    if DF.Orden and DF.Orden.Activo() then DF.Orden.Ordenar() return end
    if not Ajustes() then return end
    local P = DF.Poderes
    local e = v:GetEffectiveScale()
    local x, y
    if db.posicion then
        x, y = db.posicion[1], db.posicion[2]
    else
        local total = UIParent:GetWidth() * UIParent:GetEffectiveScale()
        local ancho = v:GetWidth() * e
        x = total - ancho
        local suX, suY, suE
        if P and P.Sitio then suX, suY, suE = P.Sitio() end
        if suX then
            local C = DF.Contraida
            local PC = DF.PersonajeContraida
            local suAncho = (C and C.Activa() and (PC and PC.Medida or C.Medida)() or Personaje.Medida()) * suE
            y = suY
            if suX + suAncho + HUECO <= x then
                x = suX + suAncho + HUECO
                P.Correr(nil)
            else
                P.Correr(math.max(0, math.min(suX, x - suAncho - HUECO)))
            end
        else
            y = (UIParent:GetHeight() * UIParent:GetEffectiveScale() + v:GetHeight() * e) / 2
        end
    end
    v:ClearAllPoints()
    v:SetPoint('TOPLEFT', UIParent, 'BOTTOMLEFT', x / e, y / e)
end

-- La arrastraste: se queda ahí (y las tuyas, donde estén)
local function Guardar(v)
    if DF.Orden and DF.Orden.Activo() then return end
    local x, y = v:GetLeft(), v:GetTop()
    if not (x and y and Ajustes()) then return end
    local e = v:GetEffectiveScale()
    db.posicion = { x * e, y * e }
    if DF.Poderes and DF.Poderes.FijarLugar then DF.Poderes.FijarLugar() end
end

local function VentanaTalentos()
    local T = DF.Talentos
    return T and T.VentanaInspeccion and T.VentanaInspeccion()
end

-- ¿Se está inspeccionando a alguien? Entonces los demás no deben pedir datos
function Inspeccion.Ocupada()
    local vt = VentanaTalentos()
    return (ventana and ventana:IsShown() or vt and vt:IsShown()) and true or false
end

-- Se cerraron las dos pestañas: las tuyas vuelven a su lugar
local function AlOcultar()
    local vt = VentanaTalentos()
    if (ventana and ventana:IsShown()) or (vt and vt:IsShown()) then return end
    if DF.Poderes and DF.Poderes.Correr then DF.Poderes.Correr(nil) end
end

local function Recolocar()
    for _, v in pairs({ ventana or false, VentanaTalentos() or false }) do
        if v and v:IsShown() then Colocar(v) end
    end
end

-- «Ver en probador»: su equipo, con lo que ya se sabe de él (vale aunque se haya alejado). La de
-- distancia, solo si es cazador
local function Suyas()
    local t = {}
    for hueco, p in pairs(memo and memo.piezas or {}) do
        if p.enlace and (hueco ~= 'Ranged' or memo.archivo == 'HUNTER') then
            t[hueco] = p.aspecto and ('item:' .. p.aspecto) or p.enlace -- lo que se le ve
        end
    end
    return t
end

local NO_SE_VEN = { Neck = true, Finger0 = true, Finger1 = true, Trinket0 = true, Trinket1 = true }

local function PintarProbador(c)
    local P = DF.Probador
    local b = rawget(c, 'probador')
    if not (P and P.Activo()) then
        if b then b:Hide() end
        return
    end
    if not b then
        b = H.BotonTexto(c, 'Ver en probador', 130, function() P.Poner(Suyas()) end)
        b:SetPoint('TOP', c.cabeza, 'BOTTOM', 0, -4)
        b:SetFrameLevel(c:GetFrameLevel() + 7)
        c.probador = b
    end
    b:Show()
    local hay = false
    for hueco in pairs(Suyas()) do
        if not NO_SE_VEN[hueco] then hay = true end
    end
    if hay then b:Enable() else b:Disable() end
end

-- Dibuja su equipo; devuelve true si falta algún enlace (el servidor aún no lo mandó)
function Inspeccion.Dibujar()
    if not (ventana and memo) then return end
    Leer()
    local falta = false
    local pendiente = not memo.listo and ((memo.agotado or not Vivo()) and 'Sin datos' or 'Cargando...') or nil
    for _, s in ipairs(HUECOS) do
        local f, p = ventana.fichas[s], memo.piezas[s] or {}
        f.id, f.enlace = p.id, p.enlace
        local sinTexto = f:Poner({ enlace = p.enlace, textura = p.textura, cargando = p.textura and not p.enlace,
            pendiente = pendiente })
        if sinTexto or (p.textura and not p.enlace) then falta = true end
    end
    -- Con un arma de dos manos y nada en la otra, la secundaria no se muestra
    local ancho, alto, anchoFicha = Medidas()
    local Acomodar = Corta() and Fichas.Contraida or Fichas.ComoElJuego
    Acomodar(ventana.equipo, ventana.fichas, ancho, alto, anchoFicha, Fichas.SobraSecundaria(ventana.fichas))
    -- Centro: nombre, nivel y clase, hermandad, GearScore y nivel medio
    local c = ventana.centro
    c.nombre:SetText(memo.nombre or '')
    c.clase:SetText('Nivel ' .. (memo.nivel or '?') .. ' ' .. (memo.clase or '') .. ' - ' .. (memo.raza or ''))
    local cc = RAID_CLASS_COLORS and RAID_CLASS_COLORS[memo.archivo or '']
    if cc then c.clase:SetTextColor(cc.r, cc.g, cc.b) end
    c.hermandad:SetText(memo.hermandad and ('<' .. memo.hermandad .. '>' .. (memo.rango and ('  ' .. memo.rango) or '')) or '')
    -- La descripción del nombre se ajusta a lo más largo
    local w = 0
    local corta = Corta()
    if corta then corta.Cabeza(c) end
    for _, t in ipairs({ c.nombre, c.clase, c.hermandad }) do w = math.max(w, tonumber((t:GetStringWidth())) or 0) end
    if w > 0 and not corta then c.cabeza:SetWidth(w + 30) end
    c.nivel.valor:SetText(memo.medio and string.format('%.1f', memo.medio) or '-')
    c.gs.valor:SetText(memo.gs or '-')
    if corta then corta.Flotante(c, true) end
    PintarProbador(c)
    ventana.titulo:SetText(memo.corto or '')
    if Vivo() and ventana.retrato and SetPortraitTexture then SetPortraitTexture(ventana.retrato, unidad) end
    -- Lejos: se ve lo guardado y no se insiste
    return falta and Vivo()
end

-- Tamaño y disposición, contraída o no
local function Disponer()
    local v = ventana
    if not v then return end
    local corta = Corta()
    local ancho, alto = Medida()
    if DF.Contraida then DF.Contraida.Medir(v, ancho, alto) end
    local e, c = v.equipo, v.centro
    local lado = corta and corta.LADO or ANCHO_FICHA + 14
    c:ClearAllPoints()
    c:SetPoint('TOPLEFT', e, 'TOPLEFT', lado, -6)
    c:SetPoint('BOTTOMRIGHT', e, 'BOTTOMRIGHT', -lado, Fichas.AltoArmas(alto - ARRIBA - 12))
    if DF.PersonajeContraida then DF.PersonajeContraida.Letras(c, corta and true or false) end
    if DF.PersonajeContraida then DF.PersonajeContraida.Flotante(c, corta and true or false) end
    if not corta then
        for k, r in ipairs({ c.gs, c.nivel }) do
            r:ClearAllPoints()
            r:SetWidth(150)
            r:SetPoint('BOTTOM', k == 1 and -80 or 80, 12)
        end
        c.cabeza:SetHeight(62)
        for _, t in ipairs({ c.nombre, c.clase, c.hermandad }) do t:SetWidth(0) end
    end
    -- Camisa y tabardo: en las esquinas; en lo estrecho, encima del GearScore
    for s, esquina in pairs(SUELTAS) do
        local f = v.fichas[s]
        f:ClearAllPoints()
        f:SetPoint(esquina, esquina == 'BOTTOMLEFT' and (corta and 6 or 10) or (corta and -6 or -10), corta and 26 or 12)
        f:Medidas(corta and 36 or LADO_SUELTA, corta and 36 or LADO_SUELTA)
    end
    Inspeccion.Dibujar()
end

local function Crear()
    local v = Personaje.CrearMarco('DFInspeccion', '')
    ventana = v

    -- Equipo: las fichas alrededor del modelo
    local e = CreateFrame('Frame', nil, v)
    e:SetPoint('TOPLEFT', 12, -ARRIBA)
    e:SetPoint('BOTTOMRIGHT', -12, 12)
    H.Interior(e)
    v.equipo = e

    -- Centro: el modelo, con el nombre, el GearScore y el nivel medio encima
    local c = CreateFrame('Frame', nil, v)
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
    if DF.PersonajeModelo and DF.PersonajeModelo.Anclar then DF.PersonajeModelo.Anclar(c.modelo, c) end
    c.gs = Personaje.Recuadro(c, 'GearScore', -80, 1, 0.82, 0)
    c.nivel = Personaje.Recuadro(c, 'Nivel de objeto', 80, 0.64, 0.21, 0.93)

    v.fichas = {}
    for _, s in ipairs(HUECOS) do
        local esquina = SUELTAS[s]
        local f = CrearFila(esquina and c or e, s)
        v.fichas[s] = f
        if esquina then
            f:SetFrameLevel(c:GetFrameLevel() + 6)
        end
    end
    if DF.Contraida and DF.PersonajeContraida then v.contraer = DF.Contraida.Boton(v.arriba, v.cerrar, 'inspeccion') end
    Disponer()

    v.pestanas = Pestanas(v, 1)
    v:SetScript('OnDragStop', function(self) self:StopMovingOrSizing(); Guardar(self) end)

    v:SetScript('OnShow', function()
        if PlaySound then PlaySound('igCharacterInfoOpen') end
    end)
    v:SetScript('OnHide', function()
        if PlaySound then PlaySound('igCharacterInfoClose') end
        AlOcultar()
    end)
end

-----------------------------------
-- Abrir y cambiar de pestaña

local function Pedir(u)
    if NotifyInspect and CanInspect and CanInspect(u) then NotifyInspect(u) end
end

-- Vuelve a leer y a dibujar; devuelve true si aún falta algo del juego
local function Mirar()
    if ventana and ventana:IsShown() then return Inspeccion.Dibujar() end
    Leer()
end

local function Cargando()
    -- Si se alejó o cambiaste de objetivo, sigue cuando vuelva
    if not (carga and memo and Inspeccion.Ocupada() and Vivo()) then return end
    local ahora = GetTime()
    if not Ajeno() then
        local falta = Mirar()
        if memo.cambio then
            -- Se cambió una pieza: hay que pedir sus gemas
            memo.cambio, memo.listo, memo.agotado = nil, nil, nil
            Cargar(); Pedir(unidad)
            return
        end
        if carga.respondida and not Pelado() then
            if not memo.listo then memo.listo, memo.agotado = true, nil; falta = Mirar() end
            local lleva = ahora - carga.respondida
            if lleva > TOPE or not falta and lleva > SEGUIR then carga = nil end
            return
        end
    end
    if ahora - carga.pedida < REPEDIR then return end
    if carga.veces < PEDIDOS then
        carga.pedida, carga.veces = ahora, carga.veces + 1
        Pedir(unidad)
    else
        -- Contestó y no trae nada: de verdad no lleva. No contestó: se dice
        if carga.respondida then memo.listo = true else memo.agotado = true end
        carga = nil
        Mirar()
    end
end
Inspeccion.Cargando = Cargando

-- Pasa a esa unidad. Otro jugador: se empieza de cero; el mismo: se conserva lo cargado
local function Fijar(u)
    local guid = UnitGUID(u)
    if not memo or memo.guid ~= guid then memo = { guid = guid, piezas = {} } end
    memo.agotado = nil
    unidad = u
    Cargar()
end

-- Abre la pestaña Personaje con lo que lleva la unidad
function Inspeccion.Abrir(u)
    if not (u and UnitExists(u)) then return end
    if not ventana then Crear() end
    Fijar(u)
    Pedir(u)
    local vt = VentanaTalentos()
    if vt and vt:IsShown() then vt:Hide() end
    Colocar(ventana)
    if ventana.centro.modelo.SetUnit then
        ventana.centro.modelo:SetUnit(u)
        local PM = DF.PersonajeModelo
        if PM then PM.Reiniciar(ventana.centro.modelo) end
        if PM and PM.Fondo then PM.Fondo(ventana.centro.modelo, u) end
    end
    ventana:Show()
    Inspeccion.Dibujar()
end

-- Volver a la pestaña Personaje: si ya no está cerca, con lo guardado
function Inspeccion.VerPersonaje()
    if not unidad then return end
    local vt = VentanaTalentos()
    if Vivo() then return Inspeccion.Abrir(unidad) end
    if vt and vt:IsShown() then vt:Hide() end
    if ventana then Colocar(ventana); ventana:Show(); Inspeccion.Dibujar() end
end

-- Pestaña Talentos: la ventana de talentos del inspeccionado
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
function Inspeccion.Piezas() return memo and memo.piezas end
function Inspeccion.Unidad() return unidad end

-----------------------------------
-- En la ventana de talentos del inspeccionado: nuestras dos pestañas, y el mismo lugar

local function TalentosRefrescados(vt)
    local T = DF.Talentos
    if not T.EsInspeccion() then return end
    -- Abierta desde la inspección del juego no hay pestaña Personaje a la que volver
    local suya = unidad and T.UnidadInspeccionada() == unidad
    if suya and not pestanasTalentos then pestanasTalentos = Pestanas(vt, 2) end
    for _, b in ipairs(pestanasTalentos or {}) do
        if suya then b:Show() else b:Hide() end
    end
end

if DF.Talentos and DF.Talentos.Enganchar then
    local T = DF.Talentos
    T.Enganchar({
        AlRefrescar = TalentosRefrescados,
        -- Con su tamaño ya puesto, para saber si cabe
        AlColocar = function(v) if T.EsInspeccion() then if T.Medir then T.Medir(v) end; Colocar(v) end end,
        AlMover = Guardar,
        AlOcultar = function() if T.EsInspeccion() then AlOcultar() end end,
    })
end

-- Al contraer o expandir: la inspección, o las tuyas (cambia el sitio que queda a su derecha)
if DF.Contraida then
    DF.Contraida.Enganchar(function() Disponer(); Recolocar() end, 'inspeccion')
    DF.Contraida.Enganchar(Recolocar)
end
if Personaje.Enganchar then
    Personaje.Enganchar({ AlEscalar = function(valor) if ventana then ventana:SetScale(valor); Recolocar() end end })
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

-- Seleccionaste a otro jugador: la inspección pasa a él, en la pestaña en que estés. Si no se
-- puede inspeccionar (lejos, criatura, tú), se queda con el de antes
function Inspeccion.Seguir()
    if not (Usar() and unidad and memo and Inspeccion.Ocupada()) then return end
    local u = 'target'
    if not UnitExists(u) or not UnitIsPlayer(u) or UnitIsUnit(u, 'player') then return end
    if not (CanInspect and CanInspect(u)) then return end
    if UnitGUID(u) == memo.guid and Vivo() then
        -- El mismo, pero sus datos no llegaron: se intenta otra vez
        if memo.agotado then memo.agotado = nil; Cargar(); Pedir(unidad); Mirar() end
        return
    end
    local vt = VentanaTalentos()
    if vt and vt:IsShown() then
        Fijar(u)
        DF.Talentos.Inspeccionar(u)
        Leer() -- para cuando vuelvas a la pestaña Personaje
    else
        Inspeccion.Abrir(u)
    end
end

-- Otros addons que piden datos por su cuenta: en pausa mientras inspeccionas
local function Pausar(t, metodo)
    local antes = t and t[metodo]
    if type(antes) ~= 'function' then return end
    t[metodo] = function(...)
        if Inspeccion.Ocupada() then return end
        return antes(...)
    end
end
local function PausarAjenos()
    -- La cola de talentos que comparten los marcos de banda y DBM, entre otros
    Pausar(LibStub('LibTalentQuery-1.0', true), 'CheckInspectQueue')
    -- ElvUI: la especialización y el nivel al pasar el ratón con Mayús
    local E = _G.ElvUI and _G.ElvUI[1]
    if E and E.GetModule then Pausar(E:GetModule('Tooltip', true), 'ShowInspectInfo') end
end

local eventos = CreateFrame('Frame')
eventos:RegisterEvent('PLAYER_LOGIN')
eventos:RegisterEvent('PLAYER_TARGET_CHANGED')
eventos:RegisterEvent('INSPECT_TALENT_READY')
eventos:RegisterEvent('UNIT_INVENTORY_CHANGED')
-- Un momento después de seleccionar, por si vas pasando de uno a otro
local espera
local reloj = 0
eventos:SetScript('OnUpdate', function(_, t)
    if carga then
        reloj = reloj + (t or 0)
        if reloj >= CADA then reloj = 0; Cargando() end
    end
    if not espera then return end
    espera = espera - (t or 0)
    if espera <= 0 then espera = nil; Inspeccion.Seguir() end
end)
local repetido = 0
function Inspeccion.Aviso(evento, u)
    if evento == 'PLAYER_LOGIN' then return PausarAjenos() end
    if not (unidad and Inspeccion.Ocupada()) then return end
    if evento == 'PLAYER_TARGET_CHANGED' then espera = 0.3 return end
    if evento == 'UNIT_INVENTORY_CHANGED' and not (u and UnitIsUnit(u, unidad)) then return end
    if not Vivo() then return end
    -- Otro addon pidió los de otro jugador: se vuelven a pedir los de este, sin insistir
    if Ajeno() then
        if GetTime() - repetido > 3 then repetido = GetTime(); Cargar(); Pedir(unidad) end
        return
    end
    if not carga then Cargar(); if memo.listo then carga.respondida = GetTime() end end
    if evento == 'INSPECT_TALENT_READY' then carga.respondida = GetTime() end
    Cargando()
end
eventos:SetScript('OnEvent', function(_, evento, u) Inspeccion.Aviso(evento, u) end)
