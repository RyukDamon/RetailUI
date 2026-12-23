-- Personaje, con el diseño acordado (maquetas del usuario del 12-12):
--  * izquierda: el equipo por categorías plegables, en fichas (el hueco del juego, la
--    pieza, cuadritos con sus gemas y su encantamiento, y su nivel enmarcado); arriba, el conjunto activo en una lista
--    desplegable (PersonajeConjuntos.lua, se puede quitar);
--  * centro: el nombre con el título (clic: elegir título), el modelo, y el GearScore y el
--    nivel de objeto; la camisa, el tabardo y la munición en las esquinas;
--  * derecha: las estadísticas por secciones de color, con icono y explicación al pasar
--    el ratón, y las resistencias con sus iconos.
-- Vista 2 (Opciones o el botón de arriba): fichas detalladas en el orden del juego (dos
-- columnas a los lados del modelo y las armas abajo), y los conjuntos encima de las estadísticas.
-- Contraída (el botón junto a la X): con el ancho del libro de una página, PersonajeContraida.lua.
-- Vista 3: el modelo a la izquierda y las piezas en dos columnas de fichas detalladas (nombre,
-- nivel, heroico, encantamiento y gemas; PersonajeDetalles.lua), con los conjuntos arriba.
-- Monedas, habilidades, reputación y títulos son pestañas aparte (PersonajeListas.lua).
-- Es la primera pestaña de la ventana de poderes (VentanaPoderes.lua); sin ella
-- funciona como ventana sola. La tecla del personaje (C) la abre.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas
local Fichas = DF.Fichas -- los modelos de ficha de cada pieza (Fichas.lua)

local Personaje = {}
DF.Personaje = Personaje

-- plegadas: categorías del equipo y secciones de estadísticas cerradas (Extras, al empezar)
-- fijados: piezas que se muestran debajo de Armadura (Mayús + clic), por ejemplo la munición
local PREDETERMINADO = { profile = { activado = true, escala = 0.9, vista = 1, centro = 'modelo', plegadas = { extras = true }, fijados = {} } }
local db
local ventana

-- Misma medida que el libro abierto (Hechizos.MedidaGrande)
local ANCHO_VENTANA, ALTO_VENTANA = 1152, 634
local ARRIBA = 36                     -- las columnas empiezan justo debajo de la barra del título
local ANCHO_EQUIPO, ANCHO_CENTRO = 400, 400
local ALTO_FILA = 42                 -- fichas de la lista (vista 1)
local ALTO_CATEGORIA = 20             -- «ARMADURA», «ACCESORIOS»...
local ARRIBA_FILAS = 60               -- debajo del título de la columna y del conjunto activo
local ALTO_LINEA = 22                 -- líneas de las estadísticas
local LETRA_ESTAD = 14                -- tamaño de su letra (la normal es 12)
local ALTO_SECCION = 24               -- franja de cada sección de estadísticas
local PASO_RUEDA = 32                 -- lo que baja la rueda del ratón
-- Vista 2: fichas detalladas en el orden del juego, a los lados del modelo
local ANCHO_VISTA2 = 848              -- fichas y modelo; el resto es de las estadísticas
local ANCHO_FICHA2 = 268
-- La camisa y el tabardo se despliegan desde el pecho y la munición desde la pieza a distancia
local DESPLEGABLES = { Chest = { 'Shirt', 'Tabard' }, Ranged = { 'Ammo' } }
local DESPLEGADO = { Shirt = 'Chest', Tabard = 'Chest', Ammo = 'Ranged' }
-- Vista 3: modelo a la izquierda y fichas detalladas en dos columnas
local ANCHO_MODELO3, ANCHO_FICHAS3 = 260, 580
local ARRIBA_FICHAS3 = 6              -- los conjuntos van encima de las estadísticas
local IZQUIERDA3 = { 'Head', 'Neck', 'Shoulder', 'Back', 'Chest', 'Wrist', 'MainHand', 'Ranged' }
local DERECHA3 = { 'Hands', 'Waist', 'Legs', 'Feet', 'Finger0', 'Finger1', 'Abalorios', 'SecondaryHand' }

local function Combate() return InCombatLockdown and InCombatLockdown() end
Personaje.Combate = Combate
local Aviso = H.Aviso
Personaje.Aviso = Aviso

-----------------------------------
-- Enganches para los módulos que se pueden quitar (conjuntos, listas):
-- { AlCrear(v), AlMostrar(v), AlOcultar(v), AlActualizar(v, evento), AlEscalar(e), AlApagar() }
local enganches = {}
function Personaje.Enganchar(m) enganches[#enganches + 1] = m end
local function Avisar(metodo, ...)
    for _, m in ipairs(enganches) do
        if m[metodo] then m[metodo](...) end
    end
end

-- Teclas del juego que abren otra pestaña: Teclas['ReputationFrame'] = función
Personaje.Teclas = {}

function Personaje.Medida()
    if DF.Hechizos and DF.Hechizos.MedidaGrande then return DF.Hechizos.MedidaGrande() end
    return ANCHO_VENTANA, ALTO_VENTANA
end
Personaje.ARRIBA = 56                 -- las listas e inspección llevan el nivel y la clase debajo del título

-- «Nivel 80 Guerrero - No-muerto», con el color de la clase
function Personaje.TextoNivel()
    local clase, archivo = UnitClass('player')
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[archivo or '']
    return 'Nivel ' .. UnitLevel('player') .. ' ' .. (clase or '') .. ' - ' .. (UnitRace('player') or ''), c
end

function Personaje.Encabezado(v)
    if not v then return end
    local texto, c = Personaje.TextoNivel()
    v.subtitulo:SetText(v.sinSubtitulo and '' or texto)
    if c then v.subtitulo:SetTextColor(c.r, c.g, c.b) end
    if v.retrato and SetPortraitTexture then SetPortraitTexture(v.retrato, 'player') end
end

-- Marco grande común a Personaje y a las pestañas de listas
function Personaje.CrearMarco(nombre, titulo)
    local v = CreateFrame('Frame', nombre, UIParent)
    local ancho, alto = Personaje.Medida()
    v:SetWidth(ancho)
    v:SetHeight(alto)
    v:SetScale(db and db.escala or 0.9)
    v:SetFrameStrata('HIGH')
    v:SetToplevel(true)
    v:SetClampedToScreen(true)
    v:EnableMouse(true)
    v:SetMovable(true)
    v:RegisterForDrag('LeftButton')
    v.retrato = H.Material(v, true) or false
    v:SetScript('OnDragStart', function(self) self:StartMoving() end)
    v:SetScript('OnDragStop', function(self) self:StopMovingOrSizing() end)
    tinsert(UISpecialFrames, nombre)
    -- Título y botón de cerrar por encima del borde de metal (que tapa lo de la ventana)
    v.arriba = CreateFrame('Frame', nil, v)
    v.arriba:SetAllPoints()
    v.arriba:SetFrameLevel(v:GetFrameLevel() + 12)
    v.titulo = v.arriba:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    v.titulo:SetPoint('TOP', 0, -6)
    v.titulo:SetText(titulo or '')
    v.subtitulo = v.arriba:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    v.subtitulo:SetPoint('TOP', 0, -32)
    local cerrar = CreateFrame('Button', nil, v.arriba, 'UIPanelCloseButton')
    v.cerrar = cerrar
    cerrar:SetPoint('TOPRIGHT', 2, 2)
    -- La X del juego esconde el marco que la lleva, y aquí es la capa de arriba: se cierra la ventana
    cerrar:SetScript('OnClick', function() v:Hide() end)
    v:SetPoint('CENTER', 0, 20)
    v:Hide()
    return v
end

-----------------------------------
-- Lista desplegable común (títulos, conjuntos): filas con icono, texto y algo a la derecha.
-- items = { { texto, icono, derecha, marcado, alClic(), ayuda(fila) } }

local FONDO_MENU = {
    bgFile = 'Interface\\Tooltips\\UI-Tooltip-Background',
    edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
    tile = true, tileSize = 16, edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
}

function Personaje.CrearMenu(padre, ancho, maxFilas)
    local m = CreateFrame('Frame', nil, padre)
    m:SetWidth(ancho)
    m:SetFrameStrata('DIALOG')
    m:EnableMouse(true)
    m:EnableMouseWheel(true)
    m:SetBackdrop(FONDO_MENU)
    m:SetBackdropColor(0.04, 0.04, 0.05, 0.97)
    m:SetBackdropBorderColor(0.8, 0.65, 0.2, 1)
    -- Tapa del todo lo que queda detrás
    local tapa = m:CreateTexture(nil, 'BACKGROUND')
    tapa:SetTexture(0.04, 0.04, 0.05, 1)
    tapa:SetPoint('TOPLEFT', 4, -4); tapa:SetPoint('BOTTOMRIGHT', -4, 4)
    m.filas, m.items, m.desde, m.maxFilas = {}, {}, 0, maxFilas
    m.mas = m:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
    m.mas:SetPoint('BOTTOM', 0, 6)
    m.mas:SetText('Rueda del ratón: ver más')
    local function Fila(k)
        local b = CreateFrame('Button', nil, m)
        b:SetHeight(22)
        b:SetPoint('TOPLEFT', 6, -6 - (k - 1) * 22)
        b:SetPoint('RIGHT', m, 'RIGHT', -6, 0)
        b:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
        b.icono = b:CreateTexture(nil, 'ARTWORK')
        b.icono:SetWidth(18); b.icono:SetHeight(18)
        b.icono:SetPoint('LEFT', 2, 0)
        b.texto = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
        b.texto:SetJustifyH('LEFT')
        b.texto:SetHeight(14) -- una sola línea: lo que no cabe se corta
        b.derecha = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
        b.derecha:SetPoint('RIGHT', -4, 0)
        b:SetScript('OnClick', function(self)
            local it = self.item
            m:Hide()
            if it and it.alClic then it.alClic() end
        end)
        b:SetScript('OnEnter', function(self)
            if self.item and self.item.ayuda then
                GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
                self.item.ayuda(self)
                GameTooltip:Show()
            end
        end)
        b:SetScript('OnLeave', function() GameTooltip:Hide() end)
        m.filas[k] = b
        return b
    end
    function m:Dibujar()
        local n = math.min(#self.items, self.maxFilas)
        local sobra = #self.items > self.maxFilas
        self:SetHeight(n * 22 + 12 + (sobra and 14 or 0))
        if sobra then self.mas:Show() else self.mas:Hide() end
        for k = 1, math.max(n, #self.filas) do
            local b = self.filas[k] or Fila(k)
            local it = self.items[self.desde + k]
            if k <= n and it then
                b.item = it
                local x = 4
                if it.icono then b.icono:SetTexture(it.icono); b.icono:Show(); x = 26 else b.icono:Hide() end
                b.texto:ClearAllPoints()
                b.texto:SetPoint('LEFT', x, 0)
                b.texto:SetPoint('RIGHT', b.derecha, 'LEFT', -6, 0)
                b.texto:SetText(it.texto or '')
                if it.marcado then b.texto:SetTextColor(1, 0.82, 0) else b.texto:SetTextColor(1, 1, 1) end
                b.derecha:SetText(it.derecha or '')
                b:Show()
            else
                b.item = nil
                b:Hide()
            end
        end
    end
    m:SetScript('OnMouseWheel', function(self, d)
        local tope = math.max(0, #self.items - self.maxFilas)
        self.desde = math.max(0, math.min(tope, self.desde - d))
        self:Dibujar()
    end)
    function m:Abrir(ancla, items)
        self.items = items or {}
        self.desde = 0
        self:ClearAllPoints()
        self:SetPoint('TOP', ancla, 'BOTTOM', 0, -2)
        self:Show()
        self:Dibujar()
    end
    function m:Alternar(ancla, items)
        if self:IsShown() then self:Hide() else self:Abrir(ancla, items) end
    end
    m:Hide()
    return m
end

-----------------------------------
-- Títulos (los usa la lista de arriba del modelo y la pestaña Títulos)

-- Los conocidos, por orden alfabético; el primero es «Sin título»
function Personaje.LeerTitulos()
    local titulos = { { id = -1, nombre = 'Sin título' } }
    local otros = {}
    for i = 1, (GetNumTitles and GetNumTitles() or 0) do
        local sabido = IsTitleKnown and IsTitleKnown(i)
        if sabido == 1 or sabido == true then
            local n = GetTitleName(i)
            if n then
                n = n:gsub('^%s+', ''):gsub('%s+$', '')
                otros[#otros + 1] = { id = i, nombre = n }
            end
        end
    end
    table.sort(otros, function(a, b) return a.nombre < b.nombre end)
    for _, t in ipairs(otros) do titulos[#titulos + 1] = t end
    return titulos
end

function Personaje.TituloActual()
    local actual = GetCurrentTitle and GetCurrentTitle() or -1
    if actual == 0 then actual = -1 end
    return actual
end

local function ItemsTitulos()
    local items = {}
    local actual = Personaje.TituloActual()
    for _, t in ipairs(Personaje.LeerTitulos()) do
        items[#items + 1] = { texto = t.nombre, marcado = t.id == actual,
            alClic = function() if SetCurrentTitle then SetCurrentTitle(t.id) end end }
    end
    return items
end

-----------------------------------
-- Huecos de equipo y modelo del juego, traídos a la ventana

-- Por categorías, como en Retail; Extras (camisa, tabardo, munición) empieza plegada.
-- Con Mayús + clic una pieza se fija debajo de Armadura (la munición del cazador, por
-- ejemplo): depende de lo que elija el jugador, no de la clase.
local CATEGORIAS = {
    { 'armadura', 'Armadura', { 'Head', 'Shoulder', 'Back', 'Chest', 'Wrist', 'Hands', 'Waist', 'Legs', 'Feet' } },
    { 'armas', 'Armas', { 'MainHand', 'SecondaryHand', 'Ranged' } },
    { 'accesorios', 'Accesorios', { 'Neck', 'Finger0', 'Finger1', 'Trinket0', 'Trinket1' } },
    { 'extras', 'Extras', { 'Shirt', 'Tabard', 'Ammo' } },
}
local HUECOS, FILA_DE = {}, {}
for _, cat in ipairs(CATEGORIAS) do
    for _, h in ipairs(cat[3]) do HUECOS[#HUECOS + 1] = h; FILA_DE[h] = #HUECOS end
end
local NOMBRE_HUECO = {
    Head = 'Cabeza', Neck = 'Cuello', Shoulder = 'Hombros', Back = 'Espalda', Chest = 'Pecho',
    Wrist = 'Muñecas', Hands = 'Manos', Waist = 'Cintura', Legs = 'Piernas', Feet = 'Pies',
    Finger0 = 'Anillo 1', Finger1 = 'Anillo 2', Trinket0 = 'Abalorio 1', Trinket1 = 'Abalorio 2',
    MainHand = 'Mano principal', SecondaryHand = 'Mano secundaria', Ranged = 'A distancia',
    Shirt = 'Camisa', Tabard = 'Tabardo', Ammo = 'Munición',
}
-- Medida del hueco del juego (la munición es más chica)
local LADO_JUEGO = { Ammo = 27 }
Personaje.NOMBRE_HUECO = NOMBRE_HUECO
Personaje.CATEGORIAS = CATEGORIAS
Personaje.HUECOS = HUECOS

-- Dónde estaban los marcos del juego, para devolverlos (ventana clásica)
local originales = {}
local tomados = false

local function Guardar(f)
    if not f or originales[f] then return end
    local puntos = {}
    for i = 1, (f.GetNumPoints and f:GetNumPoints() or 0) do puntos[i] = { f:GetPoint(i) } end
    originales[f] = { padre = f:GetParent(), puntos = puntos, nivel = f:GetFrameLevel(),
        escala = f.GetScale and f:GetScale() or 1,
        ancho = f.GetWidth and f:GetWidth(), alto = f.GetHeight and f:GetHeight() }
end
Personaje.GuardarMarco = Guardar

local function Llevar(f, padre, ...)
    if not f then return end
    Guardar(f)
    f:SetParent(padre)
    f:ClearAllPoints()
    f:SetPoint(...)
    f:SetFrameLevel(padre:GetFrameLevel() + 3)
    f:Show()
end

-- Las armas del juego abren su lista (Alt) hacia abajo y en filas; aquí todo está en una
-- columna, así que se abren hacia la derecha como las demás piezas
local verticales = {}
local function Popout(b) return rawget(b, 'popoutButton') or _G[(b:GetName() or '') .. 'PopoutButton'] end
local function Horizontal(b)
    if not rawget(b, 'verticalFlyout') then return end
    local flecha, modelo = Popout(b), _G.CharacterHandsSlotPopoutButton
    verticales[b] = flecha and { flecha:GetWidth(), flecha:GetHeight() } or {}
    b.verticalFlyout = nil
    if flecha and modelo and modelo.GetPoint then
        Guardar(flecha)
        local p, _, rp, x, y = modelo:GetPoint(1)
        if p then flecha:ClearAllPoints(); flecha:SetPoint(p, b, rp, x, y) end
        for _, t in ipairs({ 'SetWidth', 'SetHeight' }) do
            local medida = t == 'SetWidth' and modelo:GetWidth() or modelo:GetHeight()
            if medida and medida > 0 then flecha[t](flecha, medida) end
        end
    end
    if flecha and PaperDollFrameItemPopoutButton_SetReversed then PaperDollFrameItemPopoutButton_SetReversed(flecha, false) end
end
local function Vertical()
    for b, medida in pairs(verticales) do
        b.verticalFlyout = true
        local flecha = Popout(b)
        if flecha and medida[1] and medida[1] > 0 then flecha:SetWidth(medida[1]); flecha:SetHeight(medida[2]) end
        if flecha and PaperDollFrameItemPopoutButton_SetReversed then PaperDollFrameItemPopoutButton_SetReversed(flecha, false) end
    end
    verticales = {}
end

-- El hueco de la munición trae un adorno que sobresale a su izquierda (el enganche con el arma a
-- distancia). En la ficha no va: se hace transparente, y vuelve con la ventana clásica
local adornos = {}
local function QuitarAdorno(b)
    if next(adornos) or not b.GetRegions then return end
    local normal, icono = b.GetNormalTexture and b:GetNormalTexture(), _G[(b:GetName() or '') .. 'IconTexture']
    for _, r in ipairs({ b:GetRegions() }) do
        if r ~= icono and r.GetObjectType and r:GetObjectType() == 'Texture' then
            local ruta = r:GetTexture()
            local suya = type(ruta) == 'string' and ruta:lower():find('ammo', 1, true)
            if suya or (r ~= normal and r:GetDrawLayer() == 'BACKGROUND') then
                adornos[r] = r:GetAlpha() or 1
                r:SetAlpha(0)
            end
        end
    end
end
local function PonerAdorno()
    for r, alfa in pairs(adornos) do r:SetAlpha(alfa) end
    adornos = {}
end

-- El hueco del juego en su ficha, donde y del tamaño que diga el modelo
function Personaje.ColocarHueco(b, fila, s)
    local lado, punto, x, y, alto = fila.modelo:Icono(fila)
    alto = alto or lado
    local base = LADO_JUEGO[s] or 37
    local escala = lado / base
    Llevar(b, fila, punto, fila, punto, x / escala, y / escala)
    b:SetScale(escala)
    -- Icono alto (ficha angosta): el hueco se estira hacia abajo y su dibujo se recorta de los lados
    b:SetWidth(base); b:SetHeight(base * alto / lado)
    local icono = _G[(b:GetName() or '') .. 'IconTexture']
    if icono and icono.SetTexCoord then icono:SetTexCoord(Fichas.Recorte(lado, alto)) end
    -- Su borde (64 x 64 centrado en el original) se estira con él
    local borde = b.GetNormalTexture and b:GetNormalTexture()
    if borde then
        local m = base * 27 / 74
        borde:ClearAllPoints()
        borde:SetPoint('TOPLEFT', b, 'TOPLEFT', -m, m - 1)
        borde:SetPoint('BOTTOMRIGHT', b, 'BOTTOMRIGHT', m, -m - 1)
    end
    if s == 'Ammo' then QuitarAdorno(b) end
end

-- Las flechas de girar del juego: debajo del personaje, encima del GearScore y el nivel; en la
-- contraída, en las esquinas de abajo
function Personaje.ColocarFlechas()
    local modelo = _G.CharacterModelFrame
    local izq, der = _G.CharacterModelFrameRotateLeftButton, _G.CharacterModelFrameRotateRightButton
    if not (tomados and modelo and izq and der) then return end
    Guardar(izq); Guardar(der)
    izq:ClearAllPoints(); der:ClearAllPoints()
    if DF.PersonajeContraida and DF.Contraida and DF.Contraida.Activa() then
        local px = rawget(modelo, 'bajadoPx') or 0 -- el modelo va bajado: las flechas, en la caja
        izq:SetPoint('BOTTOMLEFT', modelo, 'BOTTOMLEFT', 0, 22 + px)
        der:SetPoint('BOTTOMRIGHT', modelo, 'BOTTOMRIGHT', 0, 22 + px)
    else
        izq:SetPoint('BOTTOMRIGHT', modelo, 'BOTTOM', -2, 70 + (rawget(modelo, 'bajadoPx') or 0))
        der:SetPoint('LEFT', izq, 'RIGHT', 4, 0)
    end
    izq:SetFrameLevel(modelo:GetFrameLevel() + 4); der:SetFrameLevel(modelo:GetFrameLevel() + 4)
end

-- La lista para elegir pieza va por delante de toda la ventana: con solo el nivel, el juego la
-- baja al abrirla y los huecos vecinos la tapan (no se podía elegir la última arma)
local estratoLista, listaEnganchada
-- Su brillo es un cuadrado de 50 para un hueco de 37: se ancla a las esquinas del hueco, con el
-- mismo margen en proporción, para que lo rodee entero tenga el tamaño que tenga
local BRILLO = 6.5 / 37
local function BrilloAlHueco(lista, b)
    local brillo = _G.PaperDollFrameItemFlyoutHighlight
    if not (brillo and b and b.GetWidth) then return end
    local r = (b.GetEffectiveScale and b:GetEffectiveScale() or 1) / (lista.GetEffectiveScale and lista:GetEffectiveScale() or 1)
    local x, y = b:GetWidth() * r * BRILLO, b:GetHeight() * r * BRILLO
    brillo:ClearAllPoints()
    brillo:SetPoint('TOPLEFT', b, 'TOPLEFT', -x, y)
    brillo:SetPoint('BOTTOMRIGHT', b, 'BOTTOMRIGHT', x, -y)
end
local function BrilloClasico()
    local lista, brillo = _G.PaperDollFrameItemFlyout, _G.PaperDollFrameItemFlyoutHighlight
    if not (lista and brillo) then return end
    brillo:ClearAllPoints()
    brillo:SetPoint('LEFT', lista, 'LEFT', -4, 0)
    brillo:SetWidth(50); brillo:SetHeight(50)
end
local function ListaDelante(b)
    local lista = _G.PaperDollFrameItemFlyout
    if not (tomados and lista and lista.SetFrameStrata) then return end
    lista:SetFrameStrata('DIALOG')
    BrilloAlHueco(lista, b or rawget(lista, 'button'))
end

local function Tomar()
    if tomados or not ventana then return end
    tomados = true
    for i, s in ipairs(HUECOS) do
        local b = _G['Character' .. s .. 'Slot']
        if b then
            Personaje.ColocarHueco(b, ventana.filas[i], s)
            Horizontal(b)
        end
    end
    local c = ventana.centro
    local modelo = _G.CharacterModelFrame
    if modelo then
        -- Ocupa todo el recuadro: el nombre, el GearScore y el nivel van encima, como descripciones
        Llevar(modelo, c, 'TOPLEFT', c, 'TOPLEFT', 4, -4)
        modelo:SetPoint('BOTTOMRIGHT', c, 'BOTTOMRIGHT', -4, 4)
        -- Un poco más abajo, para que pise el suelo de su fondo (PersonajeModelo.lua)
        if DF.PersonajeModelo and DF.PersonajeModelo.Anclar then DF.PersonajeModelo.Anclar(modelo, c) end
        modelo:SetFrameLevel(c:GetFrameLevel() + 2)
        Personaje.ColocarFlechas()
    end
    -- La lista para elegir pieza (Alt sobre un hueco) va con los huecos
    local lista = _G.PaperDollFrameItemFlyout
    if lista then
        Guardar(lista)
        lista:SetParent(ventana.equipo)
        lista:SetFrameLevel(ventana.equipo:GetFrameLevel() + 30)
        estratoLista = lista.GetFrameStrata and lista:GetFrameStrata()
        ListaDelante()
        if not listaEnganchada and hooksecurefunc and _G.PaperDollFrameItemFlyout_Show then
            listaEnganchada = true
            hooksecurefunc('PaperDollFrameItemFlyout_Show', ListaDelante)
        end
    end
end
Personaje.Tomar = Tomar

local function Devolver()
    if not tomados then return end
    tomados = false
    if DF.NivelObjeto and DF.NivelObjeto.ActualizarPropio then DF.NivelObjeto.ActualizarPropio() end
    for f, o in pairs(originales) do
        f:SetParent(o.padre)
        f:ClearAllPoints()
        for _, p in ipairs(o.puntos) do f:SetPoint(unpack(p)) end
        if o.nivel then f:SetFrameLevel(o.nivel) end
        if o.escala and f.SetScale then f:SetScale(o.escala) end
        if o.ancho and o.alto and f.SetWidth then f:SetWidth(o.ancho); f:SetHeight(o.alto) end
        local icono = f.GetName and f:GetName() and _G[f:GetName() .. 'IconTexture']
        if icono and icono.SetTexCoord then icono:SetTexCoord(0, 1, 0, 1) end
        local borde = icono and f.GetNormalTexture and f:GetNormalTexture()
        if borde then
            borde:ClearAllPoints(); borde:SetWidth(64); borde:SetHeight(64)
            borde:SetPoint('CENTER', f, 'CENTER', 0, -1)
        end
    end
    if estratoLista and _G.PaperDollFrameItemFlyout then _G.PaperDollFrameItemFlyout:SetFrameStrata(estratoLista) end
    BrilloClasico()
    Vertical()
    PonerAdorno()
end
Personaje.Devolver = Devolver

-----------------------------------
-- Lista del equipo

local FICHA = Fichas.FONDO
Personaje.FICHA = FICHA

-- Cabecera de categoría: «▸ EXTRAS (3)»; clic pliega o despliega
local function CrearCategoria(p, cat)
    local b = CreateFrame('Button', nil, p)
    b:SetHeight(ALTO_CATEGORIA)
    b:SetFrameLevel(p:GetFrameLevel() + 1)
    b.clave = cat[1]
    b.flecha = b:CreateTexture(nil, 'ARTWORK')
    b.flecha:SetWidth(14); b.flecha:SetHeight(14)
    b.flecha:SetPoint('LEFT', 2, 0)
    b.texto = b:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    b.texto:SetPoint('LEFT', b.flecha, 'RIGHT', 4, 0)
    b.nombre = string.upper(cat[2])
    b.raya = b:CreateTexture(nil, 'ARTWORK')
    b.raya:SetHeight(1)
    b.raya:SetPoint('LEFT', b.texto, 'RIGHT', 6, 0)
    b.raya:SetPoint('RIGHT', -2, 0)
    b.raya:SetTexture(1, 0.82, 0, 0.25)
    b:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
    b:SetScript('OnClick', function(self)
        db.plegadas[self.clave] = not db.plegadas[self.clave] or nil
        Personaje.OrdenarEquipo()
    end)
    return b
end

-- Ficha de una pieza (el aspecto lo da su modelo); el icono es el hueco del juego
local function CrearFilaEquipo(p, i)
    local f = Fichas.Crear(p, 'ficha', HUECOS[i], { nombreHueco = NOMBRE_HUECO[HUECOS[i]], alCambiar = function(self)
        local b = tomados and _G['Character' .. self.slot .. 'Slot']
        if b then Personaje.ColocarHueco(b, self, self.slot) end
    end })
    -- Estrella de pieza fijada (arriba a la izquierda, sobre el hueco)
    f.alfiler = f:CreateTexture(nil, 'OVERLAY', nil, 2)
    f.alfiler:SetWidth(14); f.alfiler:SetHeight(14)
    f.alfiler:SetPoint('TOPLEFT', -2, 3)
    f.alfiler:SetTexture('Interface\\TargetingFrame\\UI-RaidTargetingIcon_1')
    f.alfiler:Hide()
    f:SetScript('OnEnter', function(self)
        if not self.id then return end
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetInventoryItem('player', self.id)
        GameTooltip:AddLine(db.fijados[self.slot] and 'Mayús + clic: devolverla a su sitio' or 'Mayús + clic: fijarla debajo de Armadura', 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    f:SetScript('OnLeave', function() GameTooltip:Hide() end)
    -- Mayús + clic: con el chat abierto, el enlace de la pieza; si no, fijarla debajo de Armadura
    f:SetScript('OnClick', function(self)
        if not (IsShiftKeyDown and IsShiftKeyDown()) then return end
        local enlace = self.id and GetInventoryItemLink('player', self.id)
        local chat = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
        if enlace and chat and ChatEdit_InsertLink then ChatEdit_InsertLink(enlace) return end
        Personaje.Fijar(self.slot, not db.fijados[self.slot])
    end)
    return f
end

-- Huecos que se suelen encantar en WotLK (anillos y a distancia solo algunas clases: no se avisa)
local ENCANTABLE = { Head = true, Shoulder = true, Back = true, Chest = true, Wrist = true, Hands = true,
    Legs = true, Feet = true, MainHand = true, SecondaryHand = true }
local HUECO_GEMA = {
    EMPTY_SOCKET_RED = 'Red', EMPTY_SOCKET_YELLOW = 'Yellow', EMPTY_SOCKET_BLUE = 'Blue',
    EMPTY_SOCKET_META = 'Meta', EMPTY_SOCKET_PRISMATIC = 'Prismatic',
}

-- Gemas y encantamiento de una pieza, para los cuadritos de su ficha:
-- { { icono, puesto, tipo = 'gema' | 'encantamiento' }, ... }
-- Las gemas puestas llevan su icono; los huecos vacíos, el del color del hueco.
-- El encantamiento: un pergamino encendido si lo tiene, apagado si le falta.
function Personaje.Mejoras(hueco, enlace)
    local r = {}
    if not enlace then return r end
    local campos = { enlace:match('item:(%-?%d+):(%-?%d+):(%-?%d+):(%-?%d+):(%-?%d+):(%-?%d+)') }
    local encantamiento = tonumber(campos[2] or 0) or 0
    -- El pergamino va pegado al nivel: si la pieza suele encantarse o si ya tiene
    -- encantamiento (los encantadores encantan sus anillos, por ejemplo)
    local sitio = select(9, GetItemInfo(enlace))
    if encantamiento > 0 or (ENCANTABLE[hueco] and sitio ~= 'INVTYPE_HOLDABLE') then
        r[#r + 1] = { 'Interface\\Icons\\INV_Scroll_03', encantamiento > 0, tipo = 'encantamiento' }
    end
    -- Gemas puestas
    local puestas = 0
    for k = 1, 4 do
        local gema = tonumber(campos[2 + k] or 0) or 0
        if gema > 0 then
            puestas = puestas + 1
            local enlaceGema
            if GetItemGem then enlaceGema = select(2, GetItemGem(enlace, k)) end
            local icono = (enlaceGema and GetItemIcon and GetItemIcon(enlaceGema)) or (GetItemIcon and GetItemIcon(gema))
            r[#r + 1] = { icono or 'Interface\\Icons\\INV_Misc_Gem_01', true, tipo = 'gema', color = DF.Gemas and DF.Gemas.Color(gema) }
        end
    end
    -- Huecos de gema del objeto que siguen vacíos
    local stats = GetItemStats and GetItemStats(enlace)
    if stats then
        local huecos = {}
        for _, clave in ipairs({ 'EMPTY_SOCKET_META', 'EMPTY_SOCKET_RED', 'EMPTY_SOCKET_YELLOW', 'EMPTY_SOCKET_BLUE', 'EMPTY_SOCKET_PRISMATIC' }) do
            for _ = 1, (stats[clave] or 0) do huecos[#huecos + 1] = HUECO_GEMA[clave] end
        end
        for k = puestas + 1, #huecos do
            r[#r + 1] = { 'Interface\\ItemSocketingFrame\\UI-EmptySocket-' .. huecos[k], false, tipo = 'gema' }
        end
    end
    return r
end

-- Lo bajado con la rueda en el equipo y en las estadísticas, y su máximo
local desplazEquipo, topeEquipo, desplazEstad, topeEstad = 0, 0, 0, 0
-- Vista elegida (1 o 2) y dónde empiezan las estadísticas si los conjuntos van encima
local vistaActual, estadArriba, estadAlto, conjuntosEnEstad

-- Alto útil de una columna (de ARRIBA hasta el borde de abajo)
local function AltoColumna()
    local _, alto = Personaje.Medida()
    return alto - ARRIBA - 12
end

-- Coloca categorías y fichas según lo plegado y la rueda; lo que no cabe se oculta
-- Fija (o suelta) una pieza debajo de Armadura
function Personaje.Fijar(hueco, si)
    if not hueco then return end
    db.fijados[hueco] = si or nil
    Personaje.OrdenarEquipo()
end

-- Huecos de cada categoría según lo fijado: los fijados salen de la suya y van al final de Armadura
local function HuecosDe(cat)
    local lista = {}
    for _, s in ipairs(cat[3]) do
        if not db.fijados[s] then lista[#lista + 1] = s end
    end
    if cat[1] == 'armadura' then
        for _, s in ipairs(HUECOS) do
            if db.fijados[s] then lista[#lista + 1] = s end
        end
    end
    return lista
end

-- Camisa y tabardo (desde el pecho) y munición (desde la pieza a distancia): una flecha en la
-- ficha abre debajo un recuadro con ellas, encima de lo demás, sin mover la lista
local function CrearDesplegable(v, base)
    local d = CreateFrame('Frame', nil, v)
    d:SetFrameLevel(v:GetFrameLevel() + 30)
    d:SetBackdrop(FICHA)
    d:SetBackdropColor(0.04, 0.04, 0.05, 0.97)
    d:SetBackdropBorderColor(0.85, 0.68, 0.2, 1)
    d:EnableMouse(true)
    d:Hide()
    local b = CreateFrame('Button', nil, ventana.filas[FILA_DE[base]])
    b:SetWidth(16); b:SetHeight(16)
    b:SetPoint('BOTTOMRIGHT', -3, 3)
    b:SetFrameLevel(ventana.equipo:GetFrameLevel() + 8)
    b:SetNormalTexture('Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up')
    b:SetPushedTexture('Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Down')
    b:SetHighlightTexture('Interface\\Buttons\\UI-Common-MouseHilight', 'ADD')
    b:SetScript('OnClick', function()
        if d:IsShown() then d:Hide() else
            for _, otro in pairs(v.desplegables) do otro:Hide() end
            d:Show()
        end
    end)
    b:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText(base == 'Chest' and 'Camisa y tabardo' or 'Munición', 1, 1, 1)
        GameTooltip:AddLine('Clic: mostrarlos u ocultarlos.', nil, nil, nil, true)
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    d.flecha = b
    return d
end

-- Mete las fichas desplegables en su recuadro (vistas 2 y 3) o las devuelve a la lista (vista 1)
local function Desplegables(ancho, alto)
    local v = ventana
    if not rawget(v, 'desplegables') then
        v.desplegables = {}
        for base in pairs(DESPLEGABLES) do v.desplegables[base] = CrearDesplegable(v, base) end
    end
    for base, lista in pairs(DESPLEGABLES) do
        local d = v.desplegables[base]
        -- La munición va dentro de la ficha del arma a distancia (Fichas.PonerMunicion), sin lista
        if vistaActual >= 2 and base ~= 'Ranged' then
            d.flecha:Show()
            d:ClearAllPoints()
            -- La pieza a distancia está abajo del todo: se abre hacia arriba
            if base == 'Ranged' then
                d:SetPoint('BOTTOMLEFT', v.filas[FILA_DE[base]], 'TOPLEFT', -4, -2)
            else
                d:SetPoint('TOPLEFT', v.filas[FILA_DE[base]], 'BOTTOMLEFT', -4, 2)
            end
            d:SetWidth(ancho + 8); d:SetHeight(#lista * (alto + 2) + 6)
            for k, s in ipairs(lista) do
                local f = v.filas[FILA_DE[s]]
                f:SetParent(d)
                f:SetFrameLevel(d:GetFrameLevel() + 1)
                f:ClearAllPoints()
                f:SetPoint('TOPLEFT', d, 'TOPLEFT', 4, -4 - (k - 1) * (alto + 2))
                f:Medidas(ancho, alto)
                f:Show()
            end
        else
            d:Hide(); d.flecha:Hide()
            for _, s in ipairs(lista) do
                local f = v.filas[FILA_DE[s]]
                f:SetParent(v.equipo)
                f:SetFrameLevel(v.equipo:GetFrameLevel() + 1)
            end
        end
    end
    -- Los huecos del juego siguen a su ficha (nivel de marco incluido)
    if tomados then
        for s in pairs(DESPLEGADO) do
            local b = _G['Character' .. s .. 'Slot']
            if b then Personaje.ColocarHueco(b, v.filas[FILA_DE[s]], s) end
        end
    end
end

-- Esconde lo de la lista antes de colocar las fichas de las vistas 2 y 3 (sin rueda)
local function Limpiar()
    for _, b in ipairs(ventana.categorias) do b:Hide() end
    for _, f in ipairs(ventana.filas) do f:Hide(); f.alfiler:Hide() end
    topeEquipo, desplazEquipo = 0, 0
end

-- ¿Tiene el guerrero el talento Empuñadura de titán? (un arma de dos manos en cada mano)
local EMPUNADURA_TITAN = 46917
local function PuedeDosGrandes()
    if select(2, UnitClass('player')) ~= 'WARRIOR' or not GetTalentInfo then return false end
    local nombre = GetSpellInfo and GetSpellInfo(EMPUNADURA_TITAN)
    for k = 1, GetNumTalents and GetNumTalents(2) or 0 do
        local n, _, _, _, rango = GetTalentInfo(2, k)
        if n and n == nombre then return (rango or 0) > 0 end
    end
    return false
end
local function SinSecundaria() return Fichas.SobraSecundaria(ventana.porHueco, PuedeDosGrandes()) end

-- La casilla de la munición: el cazador siempre; guerrero y pícaro, si llevan
local function ConMunicion()
    return select(2, UnitClass('player')) == 'HUNTER' or ventana.porHueco.Ammo.datos.enlace ~= nil
end

-- Vista 2: dos columnas a los lados del modelo y las armas abajo
local function OrdenarVista2()
    Limpiar()
    Fichas.ComoElJuego(ventana.equipo, ventana.porHueco, ANCHO_VISTA2, AltoColumna(), ANCHO_FICHA2, SinSecundaria())
    Desplegables(ANCHO_FICHA2, 60)
    Fichas.PonerMunicion(ventana.porHueco, ConMunicion())
end

-- Vista 3: dos columnas de fichas a la derecha del modelo
local function OrdenarVista3()
    Limpiar()
    local paso = math.floor((AltoColumna() - ARRIBA_FICHAS3 - 4) / #IZQUIERDA3)
    local ancho = math.floor((ANCHO_FICHAS3 - 18) / 2)
    local sin = SinSecundaria()
    for col, lista in ipairs({ IZQUIERDA3, DERECHA3 }) do
        for k, s in ipairs(lista) do
            -- Sin mano secundaria, el arma a distancia (a su lado) toma toda la fila
            if s ~= 'SecondaryHand' or not sin then
                local suyo = sin and s == 'Ranged' and ANCHO_FICHAS3 - 12 or ancho
                Fichas.Colocar(ventana.equipo, ventana.porHueco, s, 6 + (col - 1) * (ancho + 6), -ARRIBA_FICHAS3 - (k - 1) * paso, suyo, paso - 3)
            end
        end
    end
    Desplegables(ancho, 60)
    Fichas.PonerMunicion(ventana.porHueco, ConMunicion())
end

function Personaje.OrdenarEquipo()
    if not ventana then return end
    if vistaActual == 4 then
        Limpiar()
        return DF.PersonajeContraida.Ordenar(ventana, SinSecundaria(), Desplegables)
    end
    if vistaActual == 2 then return OrdenarVista2() end
    if vistaActual == 3 then return OrdenarVista3() end
    if rawget(ventana, 'desplegables') then Desplegables(0, 0) end
    local e = ventana.equipo
    local arriba, abajo = -ARRIBA_FILAS, -(AltoColumna() - 6)
    local reliquia = UnitHasRelicSlot and UnitHasRelicSlot('player')
    local function Poner(f, y, alto)
        if y <= arriba + 0.5 and y - alto >= abajo - 0.5 then
            f:ClearAllPoints()
            f:SetPoint('TOPLEFT', e, 'TOPLEFT', 6, y)
            f:SetPoint('RIGHT', e, 'RIGHT', -6, 0)
            if f.Medidas then f:Medidas(ANCHO_EQUIPO - 12, alto) end -- las categorías no son fichas
            f:Show()
        else
            f:Hide()
        end
    end
    local sin = SinSecundaria()
    local y = arriba + desplazEquipo
    for i = 1, #HUECOS do ventana.filas[i]:Hide() end
    for k, cat in ipairs(CATEGORIAS) do
        local b = ventana.categorias[k]
        local plegada = db.plegadas[cat[1]]
        local lista = HuecosDe(cat)
        b.flecha:SetTexture(plegada and 'Interface\\Buttons\\UI-PlusButton-Up' or 'Interface\\Buttons\\UI-MinusButton-Up')
        b.texto:SetText(b.nombre .. (plegada and (' (' .. #lista .. ')') or ''))
        if #lista == 0 then
            b:Hide()
        else
            Poner(b, y, ALTO_CATEGORIA)
            y = y - ALTO_CATEGORIA - 2
        end
        for _, s in ipairs(lista) do
            local f = ventana.filas[FILA_DE[s]]
            if not (plegada or (s == 'Ammo' and reliquia) or (s == 'SecondaryHand' and sin)) then
                Poner(f, y, ALTO_FILA)
                if db.fijados[s] then f.alfiler:Show() else f.alfiler:Hide() end
                y = y - ALTO_FILA - 2
            end
        end
        if #lista > 0 then y = y - 4 end
    end
    -- Hasta dónde se puede bajar con la rueda
    local total = (arriba + desplazEquipo) - y
    topeEquipo = math.max(0, total - (arriba - abajo))
    if desplazEquipo > topeEquipo then
        desplazEquipo = topeEquipo
        return Personaje.OrdenarEquipo()
    end
end

function Personaje.DibujarEquipo()
    if not ventana or not ventana:IsShown() then return end
    local reliquia = UnitHasRelicSlot and UnitHasRelicSlot('player')
    local falta
    for i, s in ipairs(HUECOS) do
        local f = ventana.filas[i]
        local id = GetInventorySlotInfo(s .. 'Slot')
        f.id = id
        local nombreHueco = (s == 'Ranged' and reliquia) and 'Reliquia' or NOMBRE_HUECO[s]
        f.nombreHueco = nombreHueco
        local enlace = id and GetInventoryItemLink('player', id)
        if f:Poner({ enlace = enlace, cantidad = s == 'Ammo' and GetInventoryItemCount and GetInventoryItemCount('player', id) }) then
            falta = true
        end
    end
    -- Si el juego aún no tiene alguna descripción, se vuelve a intentar (unas pocas veces)
    if falta and (rawget(ventana, 'reintentos') or 0) < 10 then
        ventana.reintentos = (rawget(ventana, 'reintentos') or 0) + 1
        ventana.sucio = true
    elseif not falta then
        ventana.reintentos = 0
    end
    Personaje.OrdenarEquipo()
    local c = ventana.centro
    -- Nombre con el título, y nivel, clase y raza
    c.nombre:SetText(UnitPVPName and UnitPVPName('player') or UnitName('player'))
    local texto, color = Personaje.TextoNivel()
    c.clase:SetText(texto)
    if color then c.clase:SetTextColor(color.r, color.g, color.b) end
    if vistaActual == 4 then
        DF.PersonajeContraida.Cabeza(c)
    else
        -- La descripción del nombre se ajusta a lo más largo
        local w = math.max(c.nombre:GetStringWidth() or 0, c.clase:GetStringWidth() or 0)
        if w > 0 then c.cabeza:SetWidth(w + 30) end
    end
    -- GearScore y nivel medio (con el cálculo de NivelObjeto.lua)
    local N = DF.NivelObjeto
    if N and N.Calcular then
        local medio, gs = N.Calcular('player')
        c.nivel.valor:SetText(medio and medio > 0 and string.format('%.1f', medio) or '-')
        c.gs.valor:SetText(gs and gs > 0 and gs or '-')
        if vistaActual == 4 then DF.PersonajeContraida.Flotante(c, true) end
    end
end

-----------------------------------
-- Estadísticas

local CUERPO = { WARRIOR = true, ROGUE = true, DEATHKNIGHT = true }
local DISTANCIA = { HUNTER = true }
local MAGIA = { PRIEST = true, MAGE = true, WARLOCK = true }
-- Híbridos: según la rama con más puntos (las de hechizos de cada clase)
local RAMA_MAGIA = { PALADIN = { [1] = true }, SHAMAN = { [1] = true, [3] = true }, DRUID = { [1] = true, [3] = true } }
local ATRIBUTOS = { 'Fuerza', 'Agilidad', 'Aguante', 'Intelecto', 'Espíritu' }
-- Color de la franja de cada sección
local COLOR = {
    atributos = { 0.62, 0.45, 0.05 }, ofensivo = { 0.62, 0.28, 0.05 }, hechizos = { 0.45, 0.15, 0.6 },
    defensa = { 0.1, 0.32, 0.6 }, utilidad = { 0.35, 0.3, 0.45 },
}
-- Icono de cada estadística: varios nombres por si alguno no está en el cliente
local ICONOS = {
    ['Fuerza'] = { 'Spell_Holy_FistOfJustice', 'Ability_Warrior_StrengthOfArms' },
    ['Agilidad'] = { 'Ability_Rogue_Sprint' },
    ['Aguante'] = { 'Spell_Nature_StoneSkinTotem', 'INV_Stone_10', 'Spell_Holy_PowerWordShield' },
    ['Intelecto'] = { 'INV_Misc_Book_09', 'INV_Misc_Book_06' },
    ['Espíritu'] = { 'Spell_Holy_DivineSpirit', 'Spell_Holy_PrayerOfSpirit' },
    ['Armadura'] = { 'INV_Chest_Plate04', 'Spell_Holy_DevotionAura' },
    ['Poder de ataque'] = { 'Ability_Warrior_BattleShout', 'Ability_MeleeDamage', 'Ability_Warrior_StrengthOfArms' },
    ['Golpe crítico'] = { 'Ability_CriticalStrike' },
    ['Índice de golpe'] = { 'Ability_Marksmanship' },
    ['Celeridad'] = { 'Spell_Nature_Bloodlust' },
    ['Pericia'] = { 'Ability_Warrior_WeaponMastery', 'INV_Sword_04', 'Ability_CriticalStrike' },
    ['Penetración de armadura'] = { 'Ability_Warrior_Sunder', 'Ability_CriticalStrike' },
    ['Poder con hechizos'] = { 'Spell_Fire_FlameBolt', 'Spell_Holy_MagicalSentry' },
    ['Sanación'] = { 'Spell_Holy_FlashHeal' },
    ['Maná cada 5 s'] = { 'Spell_Magic_ManaGain', 'INV_Potion_76', 'Spell_Holy_MagicalSentry' },
    ['Defensa'] = { 'Ability_Defend' },
    ['Esquivar'] = { 'Ability_Rogue_Feint', 'Spell_Nature_Invisibilty', 'Ability_Rogue_Sprint' },
    ['Parar'] = { 'Ability_Parry', 'INV_Sword_04' },
    ['Bloquear'] = { 'INV_Shield_06', 'Ability_Defend' },
    ['Temple'] = { 'INV_Jewelry_TrinketPVP_01' },
    ['Durabilidad del equipo'] = { 'Trade_BlackSmithing' },
}
-- Resistencias con los iconos de la ventana clásica: { escuela, nombre, arriba, abajo }
local RESISTENCIAS = {
    { 2, 'Fuego', 0, 0.11328125 }, { 3, 'Naturaleza', 0.11328125, 0.2265625 },
    { 4, 'Escarcha', 0.33984375, 0.453125 }, { 5, 'Sombras', 0.453125, 0.56640625 },
    { 6, 'Arcano', 0.2265625, 0.33984375 },
}
local elegidos = {} -- el nombre que sí cargó, por estadística

-- Pone el primer icono de la lista que el cliente tenga (SetTexture da nil si no está)
local function PonerIcono(tex, etiqueta)
    if elegidos[etiqueta] then tex:SetTexture(elegidos[etiqueta]) return true end
    for _, n in ipairs(ICONOS[etiqueta] or {}) do
        local ruta = 'Interface\\Icons\\' .. n
        if tex:SetTexture(ruta) then elegidos[etiqueta] = ruta return true end
    end
    -- Si el cliente no dice si cargó (ninguno dio respuesta), se usa el primero
    local lista = ICONOS[etiqueta]
    if lista and lista[1] then tex:SetTexture('Interface\\Icons\\' .. lista[1]) return true end
    tex:SetTexture(nil)
    return false
end
Personaje.PonerIcono = PonerIcono

local function Pct(v) return string.format('%.2f%%', v or 0) end
local function CR(nombre) return _G[nombre] end
local function Bono(cr) return (GetCombatRatingBonus and cr) and GetCombatRatingBonus(cr) or 0 end
local function Indice(cr) return (GetCombatRating and cr) and GetCombatRating(cr) or 0 end
-- «Índice 260: +7,93%»
local function TextoIndice(cr, que)
    return 'Índice ' .. Indice(cr) .. ': +' .. Pct(Bono(cr)) .. ' ' .. que
end

-- Durabilidad más baja del equipo puesto
local function Durabilidad()
    local minimo
    for hueco = 1, 19 do
        local actual, maximo = 0, 0
        if GetInventoryItemDurability then actual, maximo = GetInventoryItemDurability(hueco) end
        if actual and maximo and maximo > 0 then
            local p = actual / maximo * 100
            if not minimo or p < minimo then minimo = p end
        end
    end
    return minimo and string.format('%d%%', minimo) or '-'
end

-- Rama de talentos con más puntos (1, 2 o 3)
local function RamaPrincipal()
    local mejor, puntos = 1, -1
    for i = 1, 3 do
        local p = 0
        if GetTalentTabInfo then
            local _, _, gastados = GetTalentTabInfo(i)
            p = gastados or 0
        end
        if p > puntos then mejor, puntos = i, p end
    end
    return mejor
end

local DESCRIPCION_ATRIBUTO = {
    'Aumenta el poder de ataque cuerpo a cuerpo y el valor de bloqueo con escudo.',
    'Aumenta el poder de ataque a distancia, el golpe crítico, la armadura y la probabilidad de esquivar.',
    'Aumenta la salud: 10 de salud por cada punto.',
    'Aumenta el maná y la probabilidad de golpe crítico con hechizos.',
    'Aumenta la regeneración de salud y de maná.',
}

-- Secciones: { titulo, color, { { etiqueta, valor, ayuda = { líneas } }, ... } }
function Personaje.Estadisticas()
    local _, clase = UnitClass('player')
    local s = {}
    local l = {}
    for i, nombre in ipairs(ATRIBUTOS) do
        local base, efectivo, mas, menos = UnitStat('player', i)
        l[#l + 1] = { nombre, tostring(efectivo or 0), ayuda = {
            'Base ' .. (base or 0) .. ', bonificación ' .. ((mas or 0) + (menos or 0) >= 0 and '+' or '') .. ((mas or 0) + (menos or 0)),
            DESCRIPCION_ATRIBUTO[i] } }
    end
    local _, armadura = UnitArmor('player')
    armadura = armadura or 0
    -- Reducción contra un enemigo de nivel 80 (fórmula de WotLK)
    local reduce = armadura / (armadura + 467.5 * 80 - 22167.5) * 100
    l[#l + 1] = { 'Armadura', tostring(armadura), ayuda = {
        string.format('Reduce el daño físico recibido un %.2f%% (contra nivel 80).', math.min(reduce, 75)) } }
    s[#s + 1] = { 'Atributos', COLOR.atributos, l }

    local magia = MAGIA[clase] or (RAMA_MAGIA[clase] and RAMA_MAGIA[clase][RamaPrincipal()])
    if DISTANCIA[clase] then
        local base, mas, menos = UnitRangedAttackPower('player')
        local pa = (base or 0) + (mas or 0) + (menos or 0)
        s[#s + 1] = { 'A distancia / Ofensivo', COLOR.ofensivo, {
            { 'Poder de ataque', tostring(pa), ayuda = { string.format('Aumenta el daño a distancia en %.1f por segundo.', pa / 14) } },
            { 'Golpe crítico', Pct(GetRangedCritChance and GetRangedCritChance()), ayuda = { TextoIndice(CR('CR_CRIT_RANGED'), 'de golpe crítico') } },
            { 'Índice de golpe', Pct(Bono(CR('CR_HIT_RANGED'))) .. ' (' .. Indice(CR('CR_HIT_RANGED')) .. ')', ayuda = { 'Probabilidad de acertar a distancia. Contra jefes hace falta 8%.' } },
            { 'Celeridad', Pct(Bono(CR('CR_HASTE_RANGED'))), ayuda = { TextoIndice(CR('CR_HASTE_RANGED'), 'de velocidad de ataque') } },
            { 'Penetración de armadura', Pct(GetArmorPenetration and GetArmorPenetration()), ayuda = { TextoIndice(CR('CR_ARMOR_PENETRATION'), 'de armadura del enemigo ignorada') } },
        } }
    elseif magia then
        local poder, critico = 0, 0
        for escuela = 2, 7 do
            poder = math.max(poder, GetSpellBonusDamage and GetSpellBonusDamage(escuela) or 0)
            critico = math.max(critico, GetSpellCritChance and GetSpellCritChance(escuela) or 0)
        end
        local sinLanzar, lanzando = 0, 0
        if GetManaRegen then sinLanzar, lanzando = GetManaRegen() end
        s[#s + 1] = { 'Hechizos / Ofensivo', COLOR.hechizos, {
            { 'Poder con hechizos', tostring(poder), ayuda = { 'Aumenta el daño de tus hechizos.' } },
            { 'Sanación', tostring(GetSpellBonusHealing and GetSpellBonusHealing() or 0), ayuda = { 'Aumenta lo que curan tus hechizos.' } },
            { 'Golpe crítico', Pct(critico), ayuda = { TextoIndice(CR('CR_CRIT_SPELL'), 'de golpe crítico con hechizos') } },
            { 'Índice de golpe', Pct(Bono(CR('CR_HIT_SPELL'))) .. ' (' .. Indice(CR('CR_HIT_SPELL')) .. ')', ayuda = { 'Probabilidad de acertar con hechizos. Contra jefes hace falta 17%.' } },
            { 'Celeridad', Pct(Bono(CR('CR_HASTE_SPELL'))), ayuda = { TextoIndice(CR('CR_HASTE_SPELL'), 'de velocidad de lanzamiento') } },
            { 'Maná cada 5 s', tostring(math.floor((lanzando or 0) * 5 + 0.5)), ayuda = {
                'Mientras lanzas: ' .. math.floor((lanzando or 0) * 5 + 0.5),
                'Sin lanzar: ' .. math.floor((sinLanzar or 0) * 5 + 0.5) } },
        } }
    else
        local base, mas, menos = UnitAttackPower('player')
        local pa = (base or 0) + (mas or 0) + (menos or 0)
        local pericia, pctPericia = 0, 0
        if GetExpertise then pericia = GetExpertise() or 0 end
        if GetExpertisePercent then pctPericia = GetExpertisePercent() or 0 end
        s[#s + 1] = { 'Cuerpo a cuerpo / Ofensivo', COLOR.ofensivo, {
            { 'Poder de ataque', tostring(pa), ayuda = { string.format('Aumenta el daño con armas en %.1f por segundo.', pa / 14) } },
            { 'Golpe crítico', Pct(GetCritChance and GetCritChance()), ayuda = { TextoIndice(CR('CR_CRIT_MELEE'), 'de golpe crítico') } },
            { 'Índice de golpe', Pct(Bono(CR('CR_HIT_MELEE'))) .. ' (' .. Indice(CR('CR_HIT_MELEE')) .. ')', ayuda = { 'Probabilidad de acertar. Contra jefes hace falta 8% (con dos armas, más).' } },
            { 'Celeridad', Pct(Bono(CR('CR_HASTE_MELEE'))), ayuda = { TextoIndice(CR('CR_HASTE_MELEE'), 'de velocidad de ataque') } },
            { 'Pericia', pericia .. ' (' .. Pct(pctPericia) .. ')', ayuda = {
                'Reduce un ' .. Pct(pctPericia) .. ' la probabilidad de que esquiven o paren tus ataques.' } },
            { 'Penetración de armadura', Pct(GetArmorPenetration and GetArmorPenetration()), ayuda = { TextoIndice(CR('CR_ARMOR_PENETRATION'), 'de armadura del enemigo ignorada') } },
        } }
    end
    local base, mod = 0, 0
    if UnitDefense then base, mod = UnitDefense('player') end
    local defensa = (base or 0) + (mod or 0)
    s[#s + 1] = { 'Defensa / Tanque', COLOR.defensa, {
        { 'Defensa', tostring(defensa), ayuda = { 'Reduce la probabilidad de que te golpeen y de recibir críticos.',
            'Con 540 los jefes (nivel 83) ya no te hacen críticos' .. (defensa >= 540 and ': lo tienes.' or ': te faltan ' .. (540 - defensa) .. '.') } },
        { 'Esquivar', Pct(GetDodgeChance and GetDodgeChance()), ayuda = { TextoIndice(CR('CR_DODGE'), 'de esquivar') } },
        { 'Parar', Pct(GetParryChance and GetParryChance()), ayuda = { TextoIndice(CR('CR_PARRY'), 'de parar') } },
        { 'Bloquear', Pct(GetBlockChance and GetBlockChance()), ayuda = { TextoIndice(CR('CR_BLOCK'), 'de bloquear'),
            'Valor de bloqueo: ' .. (GetShieldBlock and GetShieldBlock() or 0) } },
        { 'Temple', tostring(Indice(CR('CR_CRIT_TAKEN_MELEE'))), ayuda = { 'Reduce los críticos y el daño que te hacen otros jugadores.' } },
    } }
    -- Durabilidad y resistencias, cada una en su línea con el icono de la ventana clásica
    local l = { { 'Durabilidad del equipo', Durabilidad(), ayuda = { 'La pieza más gastada de lo que llevas puesto.' } } }
    for _, res in ipairs(RESISTENCIAS) do
        local _, total = 0, 0
        if UnitResistance then _, total = UnitResistance('player', res[1]) end
        l[#l + 1] = { res[2], tostring(total or 0), resistencia = res,
            ayuda = { 'Reduce el daño de ' .. string.lower(res[2]) .. ' que recibes.' } }
    end
    s[#s + 1] = { 'Utilidad / Resistencias', COLOR.utilidad, l }
    return s
end

local cabeceras, lineas = {}, {}

-- Sección: caja con borde, franja de color y flecha para plegarla
local function Cabecera(p, i)
    local c = cabeceras[i]
    if c then return c end
    c = CreateFrame('Button', nil, p)
    c:SetHeight(ALTO_SECCION)
    c:SetFrameLevel(p:GetFrameLevel() + 2)
    c.caja = CreateFrame('Frame', nil, p)
    c.caja:SetFrameLevel(p:GetFrameLevel() + 1)
    c.caja:SetBackdrop(Personaje.FICHA)
    c.caja:SetBackdropColor(0.05, 0.05, 0.06, 0.85)
    c.fondo = c:CreateTexture(nil, 'BACKGROUND')
    c.fondo:SetPoint('TOPLEFT', 3, -3); c.fondo:SetPoint('BOTTOMRIGHT', -3, 1)
    c.fondo:SetTexture(1, 1, 1, 1)
    c.texto = c:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    c.texto:SetPoint('LEFT', 10, -1)
    c.flecha = c:CreateTexture(nil, 'ARTWORK')
    c.flecha:SetWidth(14); c.flecha:SetHeight(14)
    c.flecha:SetPoint('RIGHT', -8, -1)
    c:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
    c:SetScript('OnClick', function(self)
        db.plegadas[self.clave] = not db.plegadas[self.clave] or nil
        Personaje.DibujarEstadisticas()
    end)
    cabeceras[i] = c
    return c
end

-- Cada línea: icono, nombre, nota (tope), valor y una raya debajo; con el ratón, su explicación
local function Linea(p, i)
    local l = lineas[i]
    if l then return l end
    l = {}
    l.zona = CreateFrame('Frame', nil, p)
    l.zona:SetHeight(ALTO_LINEA)
    l.zona:SetFrameLevel(p:GetFrameLevel() + 2)
    l.zona:EnableMouse(true)
    l.zona.brillo = l.zona:CreateTexture(nil, 'BACKGROUND')
    l.zona.brillo:SetAllPoints()
    l.zona.brillo:SetTexture(1, 0.82, 0, 0.1)
    l.zona.brillo:Hide()
    l.zona.raya = l.zona:CreateTexture(nil, 'BORDER')
    l.zona.raya:SetHeight(1)
    l.zona.raya:SetPoint('BOTTOMLEFT', 4, 0); l.zona.raya:SetPoint('BOTTOMRIGHT', -4, 0)
    l.zona.raya:SetTexture(1, 1, 1, 0.16)
    -- Fondo alterno, para que se distinga cada línea
    l.zona.fondo = l.zona:CreateTexture(nil, 'BACKGROUND')
    l.zona.fondo:SetAllPoints()
    l.zona.fondo:SetTexture(1, 1, 1, i % 2 == 0 and 0.05 or 0)
    l.zona:SetScript('OnEnter', function(self)
        self.brillo:Show()
        if not self.fila then return end
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText(self.fila[1] .. (self.fila[2] and (' ' .. self.fila[2]) or ''), 1, 1, 1)
        for _, t in ipairs(self.fila.ayuda or {}) do GameTooltip:AddLine(t, 1, 0.82, 0, true) end
        GameTooltip:Show()
    end)
    l.zona:SetScript('OnLeave', function(self) self.brillo:Hide(); GameTooltip:Hide() end)
    local z = l.zona
    l.icono = z:CreateTexture(nil, 'ARTWORK')
    l.icono:SetWidth(16); l.icono:SetHeight(16)
    l.icono:SetPoint('LEFT', 6, 0)
    l.icono:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    l.etiqueta = z:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    l.etiqueta:SetJustifyH('LEFT')
    l.etiqueta:SetPoint('LEFT', z, 'LEFT', 28, 0)
    l.valor = z:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    l.valor:SetPoint('RIGHT', -8, 0)
    l.valor:SetJustifyH('RIGHT')
    -- Un par de puntos más grande que la letra normal
    for _, t in ipairs({ l.etiqueta, l.valor }) do
        local fuente, _, borde = t:GetFont()
        if fuente then t:SetFont(fuente, LETRA_ESTAD, borde) end
    end
    lineas[i] = l
    return l
end

function Personaje.DibujarEstadisticas()
    if not ventana or not ventana:IsShown() then return end
    local p = ventana.estad
    local arriba, abajo = estadArriba or -32, -((estadAlto or AltoColumna()) - 6)
    -- En la contraída: líneas más bajas, letra más chica y nombres cortos
    local corta = vistaActual == 4 and DF.PersonajeContraida
    local ALTO_LINEA = corta and corta.ALTO_LINEA or ALTO_LINEA
    local ALTO_SECCION = corta and corta.ALTO_SECCION or ALTO_SECCION
    local function Cabe(y, alto) return y <= arriba + 0.5 and y - alto >= abajo - 0.5 end
    local y = arriba + desplazEstad
    local nc, nl = 0, 0
    for _, sec in ipairs(Personaje.Estadisticas()) do
        nc = nc + 1
        local c = Cabecera(p, nc)
        c.clave = 'estad:' .. sec[1]
        local plegada = db.plegadas[c.clave]
        local col = sec[2]
        if c.fondo.SetGradientAlpha then
            c.fondo:SetGradientAlpha('HORIZONTAL', col[1], col[2], col[3], 0.95, col[1], col[2], col[3], 0.2)
        else
            c.fondo:SetVertexColor(col[1], col[2], col[3], 0.8)
        end
        c:SetHeight(ALTO_SECCION)
        c.texto:SetFontObject(corta and GameFontHighlightSmall or GameFontHighlight)
        c.texto:SetText(string.upper(corta and corta.Corto(sec[1]) or sec[1]))
        c.flecha:SetTexture(plegada and 'Interface\\Buttons\\UI-PlusButton-Up' or 'Interface\\Buttons\\UI-MinusButton-Up')
        c.caja:SetBackdropBorderColor(col[1] * 1.4, col[2] * 1.4, col[3] * 1.4, 0.9)
        local inicio = y
        if Cabe(y, ALTO_SECCION) then
            c:ClearAllPoints()
            c:SetPoint('TOPLEFT', p, 'TOPLEFT', 6, y); c:SetPoint('TOPRIGHT', p, 'TOPRIGHT', -6, y)
            c:Show()
        else
            c:Hide()
        end
        y = y - ALTO_SECCION
        if not plegada then
            for _, fila in ipairs(sec[3]) do
                nl = nl + 1
                local l = Linea(p, nl)
                local z = l.zona
                z.fila = fila
                z:SetHeight(ALTO_LINEA)
                for _, t in ipairs({ l.etiqueta, l.valor }) do
                    local fuente, _, borde = t:GetFont()
                    if fuente then t:SetFont(fuente, corta and corta.LETRA or LETRA_ESTAD, borde) end
                end
                l.etiqueta:SetPoint('LEFT', z, 'LEFT', corta and 22 or 28, 0)
                l.icono:SetPoint('LEFT', corta and 2 or 6, 0)
                l.valor:SetPoint('RIGHT', corta and -3 or -8, 0)
                if Cabe(y, ALTO_LINEA) then
                    z:ClearAllPoints()
                    z:SetPoint('TOPLEFT', p, 'TOPLEFT', 9, y); z:SetPoint('TOPRIGHT', p, 'TOPRIGHT', -9, y)
                    z:Show()
                else
                    z:Hide()
                end
                -- El nombre completo se encima con el valor; la ayuda emergente sí lo muestra entero
                local nombre = fila[1] == 'Penetración de armadura' and 'Penetr. de armadura' or fila[1]
                l.etiqueta:SetText((corta and corta.Corto(fila[1]) or nombre) .. ':')
                l.valor:SetText(fila[2])
                if fila.resistencia then
                    l.icono:SetTexture('Interface\\PaperDollInfoFrame\\UI-Character-ResistanceIcons')
                    l.icono:SetTexCoord(0, 1, fila.resistencia[3], fila.resistencia[4])
                    l.icono:Show()
                else
                    l.icono:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                    if PonerIcono(l.icono, fila[1]) then l.icono:Show() else l.icono:Hide() end
                end
                y = y - ALTO_LINEA
            end
            y = y - 4
        end
        -- La caja abarca la franja y sus líneas (solo lo que se ve)
        local alto = math.min(inicio, arriba) - math.max(y, abajo)
        if alto > 6 then
            c.caja:ClearAllPoints()
            c.caja:SetPoint('TOPLEFT', p, 'TOPLEFT', 6, math.min(inicio, arriba))
            c.caja:SetPoint('TOPRIGHT', p, 'TOPRIGHT', -6, math.min(inicio, arriba))
            c.caja:SetHeight(alto)
            c.caja:Show()
        else
            c.caja:Hide()
        end
        y = y - 6
    end
    for i = nc + 1, #cabeceras do cabeceras[i]:Hide(); cabeceras[i].caja:Hide() end
    for i = nl + 1, #lineas do lineas[i].zona:Hide() end
    -- Hasta dónde se puede bajar con la rueda
    local total = (arriba + desplazEstad) - y
    topeEstad = math.max(0, total - (arriba - abajo))
    if desplazEstad > topeEstad then
        desplazEstad = topeEstad
        return Personaje.DibujarEstadisticas()
    end
end

-----------------------------------
-- Ventana

local function Titulo(p, texto)
    local t = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    t:SetPoint('TOP', 0, -8)
    t:SetText(texto)
    local raya = p:CreateTexture(nil, 'ARTWORK')
    raya:SetHeight(1)
    raya:SetPoint('TOPLEFT', 8, -24); raya:SetPoint('TOPRIGHT', -8, -24)
    raya:SetTexture(1, 0.82, 0, 0.35)
    t.raya = raya
    return t
end

-- Recuadro de abajo del modelo: «GearScore» y el número grande
-- Fondo de descripción (tooltip) semitransparente, para lo que va encima del modelo
local BURBUJA = {
    bgFile = 'Interface\\Tooltips\\UI-Tooltip-Background',
    edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
    tile = true, tileSize = 16, edgeSize = 14,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
}
local function Burbuja(f)
    f:SetBackdrop(BURBUJA)
    f:SetBackdropColor(0.05, 0.05, 0.1, 0.75)
    f:SetBackdropBorderColor(0.7, 0.7, 0.75, 0.9)
end

local function Recuadro(c, etiqueta, x, r, g, b)
    local f = CreateFrame('Frame', nil, c)
    f:SetWidth(150); f:SetHeight(52)
    f:SetPoint('BOTTOM', x, 12)
    f:SetFrameLevel(c:GetFrameLevel() + 6)
    Burbuja(f)
    f.etiqueta = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    f.etiqueta:SetPoint('TOP', 0, -6)
    f.etiqueta:SetText(etiqueta)
    f.valor = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormalHuge')
    f.valor:SetPoint('BOTTOM', 0, 6)
    f.valor:SetTextColor(r, g, b)
    return f
end
Personaje.Burbuja, Personaje.Recuadro = Burbuja, Recuadro -- también los usa Inspeccion.lua

local function CrearVentana()
    local v = Personaje.CrearMarco('DFPersonaje', '')
    ventana = v
    v.sinSubtitulo = true -- el nivel y la clase van debajo del nombre, en el centro

    -- Izquierda: equipo (y conjuntos, si está su módulo)
    local e = CreateFrame('Frame', nil, v)
    e:SetPoint('TOPLEFT', 12, -ARRIBA)
    e:SetPoint('BOTTOMLEFT', 12, 12)
    e:SetWidth(ANCHO_EQUIPO)
    H.Interior(e)
    v.equipo = e
    e.titulo = Titulo(e, 'EQUIPO')
    v.filas, v.categorias = {}, {}
    for k, cat in ipairs(CATEGORIAS) do v.categorias[k] = CrearCategoria(e, cat) end
    v.porHueco = {}
    for i, s in ipairs(HUECOS) do v.filas[i] = CrearFilaEquipo(e, i); v.porHueco[s] = v.filas[i] end
    -- La rueda del ratón baja la lista si no cabe
    e:EnableMouseWheel(true)
    e:SetScript('OnMouseWheel', function(self, d)
        desplazEquipo = math.max(0, math.min(topeEquipo, desplazEquipo - d * PASO_RUEDA))
        Personaje.OrdenarEquipo()
    end)

    -- Centro: nombre con título, modelo, GearScore y nivel de objeto
    local c = CreateFrame('Frame', nil, v)
    c:SetPoint('TOPLEFT', e, 'TOPRIGHT', 8, 0)
    c:SetPoint('BOTTOMLEFT', e, 'BOTTOMRIGHT', 8, 0)
    c:SetWidth(ANCHO_CENTRO)
    H.Interior(c, true)
    v.centro = c
    -- El nombre con el título, en amarillo y sin fondo: clic para elegir título
    -- Nombre y clase en una descripción encima del modelo
    c.cabeza = CreateFrame('Frame', nil, c)
    c.cabeza:SetHeight(48); c.cabeza:SetWidth(240)
    c.cabeza:SetPoint('TOP', 0, -8)
    c.cabeza:SetFrameLevel(c:GetFrameLevel() + 6)
    Burbuja(c.cabeza)
    c.boton = CreateFrame('Button', nil, c.cabeza)
    c.boton:SetHeight(24)
    c.boton:SetPoint('TOP', 0, -5)
    c.boton:SetPoint('LEFT', 6, 0); c.boton:SetPoint('RIGHT', -6, 0)
    c.boton:SetFrameLevel(c:GetFrameLevel() + 7)
    c.nombre = c.boton:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    c.nombre:SetPoint('CENTER')
    c.boton.brillo = c.boton:CreateTexture(nil, 'HIGHLIGHT')
    c.boton.brillo:SetAllPoints()
    c.boton.brillo:SetTexture(1, 0.82, 0, 0.1)
    c.menu = Personaje.CrearMenu(c, 280, 16)
    c.boton:SetScript('OnClick', function(self) c.menu:Alternar(self, ItemsTitulos()) end)
    c.boton:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_TOP')
        GameTooltip:SetText('Título', 1, 1, 1)
        GameTooltip:AddLine('Clic: elegir qué título se ve junto a tu nombre.', nil, nil, nil, true)
        GameTooltip:Show()
    end)
    c.boton:SetScript('OnLeave', function() GameTooltip:Hide() end)
    c.clase = c.cabeza:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    c.clase:SetPoint('TOP', c.boton, 'BOTTOM', 0, -2)
    c.gs = Recuadro(c, 'GearScore', -80, 1, 0.82, 0)
    c.nivel = Recuadro(c, 'Nivel de objeto', 80, 0.64, 0.21, 0.93)

    -- Derecha: estadísticas
    local st = CreateFrame('Frame', nil, v)
    st:SetPoint('TOPLEFT', c, 'TOPRIGHT', 8, 0)
    st:SetPoint('BOTTOMRIGHT', -12, 12)
    H.Interior(st)
    v.estad = st
    st.titulo = Titulo(st, 'ESTADÍSTICAS')
    -- Vista 2 con conjuntos: «ESTADÍSTICAS» baja debajo de ellos
    st.titulo2 = st:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    st.titulo2:SetPoint('TOP', 0, -66)
    st.titulo2:SetText('ESTADÍSTICAS')
    st.raya2 = st:CreateTexture(nil, 'ARTWORK')
    st.raya2:SetHeight(1)
    st.raya2:SetPoint('TOPLEFT', 8, -82); st.raya2:SetPoint('TOPRIGHT', -8, -82)
    st.raya2:SetTexture(1, 0.82, 0, 0.35)
    st.titulo2:Hide(); st.raya2:Hide()
    st:EnableMouseWheel(true)
    st:SetScript('OnMouseWheel', function(self, d)
        desplazEstad = math.max(0, math.min(topeEstad, desplazEstad - d * PASO_RUEDA))
        Personaje.DibujarEstadisticas()
    end)

    v:SetScript('OnShow', function(self)
        if PlaySound then PlaySound('igCharacterInfoOpen') end
        -- Si la ventana del juego estaba abierta se cierra antes de llevarse sus huecos
        if CharacterFrame and CharacterFrame:IsShown() and HideUIPanel then HideUIPanel(CharacterFrame) end
        Tomar()
        if CharacterModelFrame and CharacterModelFrame.SetUnit then CharacterModelFrame:SetUnit('player') end
        self.titulo:SetText('Personaje') -- el nombre ya va encima del modelo
        Personaje.Encabezado(self)
        Personaje.DibujarEquipo()
        Personaje.DibujarEstadisticas()
        Avisar('AlMostrar', self)
        if DF.NivelObjeto and DF.NivelObjeto.ActualizarPropio then DF.NivelObjeto.ActualizarPropio() end
    end)
    v:SetScript('OnHide', function(self)
        if PlaySound then PlaySound('igCharacterInfoClose') end
        self.centro.menu:Hide()
        for _, d in pairs(rawget(self, 'desplegables') or {}) do d:Hide() end
        Avisar('AlOcultar', self)
    end)
    -- Las estadísticas cambian a menudo: se redibujan como mucho cada 0,2 s
    local espera = 0
    v:SetScript('OnUpdate', function(self, t)
        if not self.sucio then return end
        espera = espera + (t or 0)
        if espera < 0.2 then return end
        espera = 0
        self.sucio = nil
        Personaje.DibujarEquipo()
        Personaje.DibujarEstadisticas()
    end)
    -- Botón para cambiar de vista, junto al de cerrar
    local bv = CreateFrame('Button', nil, v.arriba)
    v.botonVista = bv
    bv:SetWidth(22); bv:SetHeight(22)
    bv:SetPoint('TOPRIGHT', (DF.Contraida and -54 or -30) - (DF.Orden and 24 or 0), -4)
    bv.icono = bv:CreateTexture(nil, 'ARTWORK')
    bv.icono:SetAllPoints()
    bv.icono:SetTexture('Interface\\Icons\\INV_Chest_Plate04')
    bv.icono:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    bv:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')
    bv:SetScript('OnClick', function() Personaje.Cambiar('vista', (db.vista or 1) % 3 + 1) end)
    bv:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_BOTTOM')
        GameTooltip:SetText('Vista del equipo', 1, 1, 1)
        local siguiente = {
            'Clic: fichas detalladas en el orden del juego, a los lados del modelo (vista 2).',
            'Clic: fichas detalladas con encantamientos y gemas, junto al modelo (vista 3).',
            'Clic: lista por categorías con el nombre de cada pieza (vista 1).',
        }
        GameTooltip:AddLine(siguiente[db.vista or 1] or siguiente[1], nil, nil, nil, true)
        GameTooltip:Show()
    end)
    bv:SetScript('OnLeave', function() GameTooltip:Hide() end)
    if DF.Contraida and DF.PersonajeContraida then
        v.contraer = DF.Contraida.Boton(v.arriba, v.cerrar)
    end
    Avisar('AlCrear', v)
    Personaje.AplicarVista()
end

-- El nivel de objeto va en el marco de la ficha y no encima del icono (NivelObjeto.lua);
-- en la ventana del juego sí se ve en el icono
function Personaje.NivelFuera() return tomados end

-- Lo pide PersonajeConjuntos cuando sube a la columna de estadísticas
function Personaje.ConjuntosEnEstadisticas(si) conjuntosEnEstad = si end

-- Coloca las columnas y las fichas según la vista elegida (1: lista; 2: como el juego)
function Personaje.AplicarVista()
    local v = ventana
    if not v then return end
    local vista = db and (db.vista == 2 or db.vista == 3) and db.vista or 1
    local Corta = DF.Contraida and DF.PersonajeContraida
    if Corta and DF.Contraida.Activa() then vista = 4 end
    vistaActual = vista
    local e, c, st = v.equipo, v.centro, v.estad
    if Corta then
        local ancho, alto = Personaje.Medida()
        if vista == 4 then ancho, alto = (Corta.Medida or DF.Contraida.Medida)() end
        if rawget(v, 'anchoPuesto') ~= ancho then
            v.anchoPuesto = ancho
            DF.Contraida.Medir(v, ancho, alto)
        end
        Corta.Preparar(v, vista == 4)
    end
    c:ClearAllPoints(); st:ClearAllPoints(); e:ClearAllPoints()
    -- Recuadros del GearScore y el nivel: más estrechos en la columna del modelo de la vista 3
    for k, r in ipairs({ c.gs, c.nivel }) do
        r:ClearAllPoints()
        r:SetWidth(vista >= 2 and 120 or 150)
        r:SetPoint('BOTTOM', (k == 1 and -1 or 1) * (vista >= 2 and 63 or 80), 12)
    end
    if vista == 3 then
        c:SetPoint('TOPLEFT', v, 'TOPLEFT', 12, -ARRIBA)
        c:SetPoint('BOTTOMLEFT', v, 'BOTTOMLEFT', 12, 12)
        c:SetWidth(ANCHO_MODELO3)
        e:SetPoint('TOPLEFT', c, 'TOPRIGHT', 8, 0)
        e:SetPoint('BOTTOMLEFT', c, 'BOTTOMRIGHT', 8, 0)
        e:SetWidth(ANCHO_FICHAS3)
        st:SetPoint('TOPLEFT', e, 'TOPRIGHT', 8, 0)
        e.titulo:Hide()
    else
        e:SetPoint('TOPLEFT', v, 'TOPLEFT', 12, -ARRIBA)
        e:SetPoint('BOTTOMLEFT', v, 'BOTTOMLEFT', 12, 12)
    end
    if vista == 4 then
        Corta.Columnas(v, ARRIBA, AltoColumna())
    elseif vista == 3 then
        -- (ya colocadas arriba)
    elseif vista == 2 then
        e:SetWidth(ANCHO_VISTA2)
        c:SetPoint('TOPLEFT', e, 'TOPLEFT', ANCHO_FICHA2 + 14, -6)
        c:SetPoint('BOTTOMRIGHT', e, 'BOTTOMRIGHT', -(ANCHO_FICHA2 + 14), Fichas.AltoArmas(AltoColumna()))
        c:SetFrameLevel(e:GetFrameLevel() + 1)
        st:SetPoint('TOPLEFT', e, 'TOPRIGHT', 8, 0)
        e.titulo:Hide()
    else
        e:SetWidth(ANCHO_EQUIPO)
        c:SetPoint('TOPLEFT', e, 'TOPRIGHT', 8, 0)
        c:SetPoint('BOTTOMLEFT', e, 'BOTTOMRIGHT', 8, 0)
        c:SetWidth(ANCHO_CENTRO)
        st:SetPoint('TOPLEFT', c, 'TOPRIGHT', 8, 0)
        e.titulo:Show()
    end
    if vista ~= 4 then st:SetPoint('BOTTOMRIGHT', v, 'BOTTOMRIGHT', -12, 12) end
    for _, f in ipairs(v.filas) do
        f:ClearAllPoints()
        f:SetHeight(ALTO_FILA)
        if vista ~= 4 then f:UsarModelo('ficha') end -- la munición, en la contraída, es solo el icono
    end
    -- Los conjuntos (si está su módulo) suben encima de las estadísticas
    Personaje.ColocarFlechas()
    estadArriba, estadAlto, conjuntosEnEstad = nil, nil, nil
    st.titulo:SetText('ESTADÍSTICAS'); st.titulo2:Hide(); st.raya2:Hide()
    Avisar('AlVista', v, vista)
    if vista == 4 then
        estadArriba, estadAlto = Corta.Estadisticas(AltoColumna())
    elseif vista >= 2 and conjuntosEnEstad then
        st.titulo:SetText('CONJUNTOS DE EQUIPO'); st.titulo2:Show(); st.raya2:Show()
        estadArriba = -90
    end
    desplazEquipo, desplazEstad = 0, 0
    if DF.NivelObjeto and DF.NivelObjeto.ActualizarPropio then DF.NivelObjeto.ActualizarPropio() end
    if v:IsShown() then
        Personaje.DibujarEquipo()
        Personaje.DibujarEstadisticas()
    else
        Personaje.OrdenarEquipo()
    end
end

function Personaje.Ventana() return ventana end

-----------------------------------
-- Abrir y cerrar (reemplaza a la ventana del personaje del juego)

local original

function Personaje.Alternar(pestana)
    if not db then return end
    pestana = pestana or 'PaperDollFrame'
    if pestana ~= 'PaperDollFrame' then
        local tecla = Personaje.Teclas[pestana]
        if tecla then return tecla() end
        -- Mascota, JcJ...: la ventana del juego
        return Personaje.Clasica(pestana)
    end
    if not ventana then CrearVentana() end
    if ventana:IsShown() then ventana:Hide() else ventana:Show() end
end

function Personaje.Clasica(pestana)
    if ventana and ventana:IsShown() then ventana:Hide() end
    Devolver()
    if original then original(pestana or 'PaperDollFrame') end
end

local function Reemplazar(si)
    if not original then original = ToggleCharacter end
    if si then
        ToggleCharacter = Personaje.Alternar
    else
        ToggleCharacter = original
        if ventana and ventana:IsShown() then ventana:Hide() end
        Avisar('AlApagar')
        Devolver()
    end
    local boton = CharacterMicroButton
    if boton and boton.SetScript then
        boton:SetScript('OnClick', function() ToggleCharacter('PaperDollFrame') end)
    end
end

-- La ventana del juego, si se abre (ventana clásica), recupera sus huecos
local function EngancharClasica()
    if PaperDollFrame and PaperDollFrame.HookScript then
        PaperDollFrame:HookScript('OnShow', function() Devolver() end)
    end
end

-----------------------------------
-- Arranque

local function Iniciar()
    if db or not DF.db then return db end
    db = DF.db:RegisterNamespace('Personaje', PREDETERMINADO).profile
    return db
end

function Personaje.Ajustes() return Iniciar() end
function Personaje.Activo() return Iniciar() and db.activado end

function Personaje.Cambiar(campo, valor)
    if not Iniciar() then return end
    db[campo] = valor
    if campo == 'activado' then Reemplazar(valor) end
    if campo == 'vista' or campo == 'centro' then Personaje.AplicarVista() end
    if campo == 'escala' then
        if ventana then ventana:SetScale(valor) end
        Avisar('AlEscalar', valor)
    end
end

SLASH_DFPERSONAJE1 = '/personaje'
SlashCmdList['DFPERSONAJE'] = function() if Iniciar() then Personaje.Alternar('PaperDollFrame') end end

local eventos = CreateFrame('Frame')
for _, e in ipairs({ 'PLAYER_LOGIN', 'UNIT_STATS', 'UNIT_RESISTANCES', 'UNIT_ATTACK_POWER', 'UNIT_RANGED_ATTACK_POWER',
    'UNIT_AURA', 'COMBAT_RATING_UPDATE', 'PLAYER_DAMAGE_DONE_MODS', 'PLAYER_EQUIPMENT_CHANGED', 'UNIT_INVENTORY_CHANGED',
    'UPDATE_INVENTORY_DURABILITY', 'EQUIPMENT_SETS_CHANGED', 'PLAYER_LEVEL_UP', 'UNIT_NAME_UPDATE', 'KNOWN_TITLES_UPDATE',
    'PLAYER_TALENT_UPDATE' }) do
    eventos:RegisterEvent(e)
end
eventos:SetScript('OnEvent', function(_, evento, unidad)
    if not Iniciar() then return end
    if evento == 'PLAYER_LOGIN' then
        if db.activado then Reemplazar(true) end
        EngancharClasica()
        return
    end
    if not ventana or not ventana:IsShown() then return end
    if unidad and type(unidad) == 'string' and evento:find('^UNIT_') and unidad ~= 'player' then return end
    if evento == 'PLAYER_LEVEL_UP' or evento == 'UNIT_NAME_UPDATE' or evento == 'KNOWN_TITLES_UPDATE' then
        ventana.titulo:SetText(UnitName('player'))
        Personaje.Encabezado(ventana)
    end
    Avisar('AlActualizar', ventana, evento)
    ventana.sucio = true
end)

-----------------------------------
-- Pestaña en la ventana de poderes (VentanaPoderes.lua), si está cargada

if DF.Poderes then
    DF.Poderes.Registrar({
        clave = 'personaje', texto = 'Personaje', orden = 1,
        Crear = function()
            if not Iniciar() or not db.activado then return end
            if not ventana then CrearVentana() end
            return ventana
        end,
    })
end
