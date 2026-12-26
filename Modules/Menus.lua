-- Lista desplegable común de todo el addon: la de los conjuntos de equipo, pegada debajo de su botón
-- (o encima, si abajo no cabe). Se cierra al instante al hacer clic fuera, con Esc y al esconderse la
-- ventana. No pone ninguna capa que se coma clics: mira los botones del ratón mientras hay una
-- lista abierta, así que el clic llega igual a donde va. No toca los menús del juego.
--
--   H.AbrirMenu(ancla, items, op)   la lista que comparten todas las ventanas; pulsar otra vez el mismo
--                                   botón la cierra. Sin ancla sale junto al ratón (op.duena: marco con el que se cierra).
--                                   op.x, op.y: margen vacío del ancla, a los lados y abajo
--                                   op.alSalir(): se cerró sin elegir nada, o el ratón está en algo sin «vista»
--   H.MenuAbierto(ancla), H.CerrarMenu()
--   H.MenuCasilla(dd, Items)       la abre una casilla con la plantilla de desplegable del juego (UIDropDownMenuTemplate)
--   H.CrearMenu(padre, ancho, filas)   una lista propia de una ventana: m:Alternar(ancla, items)
--
-- items = { {
--   texto, icono, derecha,          lo que se ve
--   alClic(),                       al elegirlo (la lista se cierra antes)
--   marcado,                        en dorado; valor o función
--   opcion = true,                  una entre varias: con su redondel
--   casilla = true,                 se marca y se desmarca sin cerrar la lista
--   titulo = true, apagado = true,  no se pueden pulsar
--   menu = items o función,         submenú, que se abre al pasar el ratón
--   ayuda(fila), vista(),           al pasar el ratón: descripción y vista previa
-- } }
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas

local ALTO_FILA, MARGEN = 22, 6
local FILAS, ANCHO_MIN, ANCHO_MAX = 16, 120, 420
local BOTONES = { 'LeftButton', 'RightButton', 'MiddleButton' }
local FONDO_MENU = {
    bgFile = 'Interface\\Tooltips\\UI-Tooltip-Background',
    edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
    tile = true, tileSize = 16, edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
}

-----------------------------------
-- Cerrar al hacer clic fuera

local abierto                          -- la lista abierta (como mucho una, con sus submenús)
local pulsados = {}
local vigia = CreateFrame('Frame')
H.VigiaMenus = vigia
vigia:Hide()

-- Anota los botones pulsados y dice si alguno es nuevo
local function Mirar()
    local nuevo = false
    for _, b in ipairs(BOTONES) do
        local si = IsMouseButtonDown(b) and true or false
        nuevo = nuevo or (si and not pulsados[b])
        pulsados[b] = si
    end
    return nuevo
end

local function Encima(m)
    return m:IsShown() and (m:IsMouseOver() or m.hijo and Encima(m.hijo)) and true or false
end

vigia:SetScript('OnUpdate', function(self)
    local m = abierto
    if not (m and m:IsShown()) then
        abierto = nil
        self:Hide()
        return
    end
    local nuevo = Mirar()
    if m.duena and not m.duena:IsVisible() then
        m:Hide()
    -- El clic en su propio botón lo atiende el botón, que la cierra
    elseif nuevo and not Encima(m) then
        if m.ancla and m.ancla:IsMouseOver() then m.enBoton = 2 else m:Hide() end
    elseif m.enBoton and not (pulsados.LeftButton or pulsados.RightButton or pulsados.MiddleButton) then
        -- Si ese clic no era para cerrarla (izquierdo donde se abre con el derecho), se cierra igual
        m.enBoton = m.enBoton > 0 and m.enBoton - 1
        if not m.enBoton then m:Hide() end
    end
end)

-----------------------------------
-- La lista

local function Valor(v) if type(v) == 'function' then return v() end return v end

local medidor
local function Ancho(texto)
    medidor = medidor or vigia:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    medidor:SetText(texto or '')
    return tonumber((medidor:GetStringWidth())) or 0
end

local function Pulsar(b)
    local m, it = b.menu, b.item
    if not it or it.titulo or it.apagado or it.menu then return end
    if it.casilla then
        -- Con marcado fijo se le da la vuelta aquí; con función, lo dice ella
        if type(it.marcado) ~= 'function' then it.marcado = not it.marcado end
        if it.alClic then it.alClic() end
        if m:IsShown() then m:Dibujar() end
        return
    end
    m.raiz.elegido = true
    m.raiz:Hide()
    if it.alClic then it.alClic() end
end

local function Entrar(b)
    local m, it = b.menu, b.item
    if not it then return end
    if it.menu then m:AbrirHijo(b) elseif m.hijo then m.hijo:Hide() end
    if it.vista then it.vista() elseif m.raiz.alSalir then m.raiz.alSalir() end
    if it.ayuda then
        GameTooltip:SetOwner(b, 'ANCHOR_RIGHT')
        it.ayuda(b)
        GameTooltip:Show()
    end
end

local function Fila(m, k)
    local b = CreateFrame('Button', nil, m)
    b.menu = m
    b:SetHeight(ALTO_FILA)
    b:SetPoint('TOPLEFT', MARGEN, -MARGEN - (k - 1) * ALTO_FILA)
    b:SetPoint('RIGHT', m, 'RIGHT', -MARGEN, 0)
    b:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
    b.icono = b:CreateTexture(nil, 'ARTWORK')
    b.icono:SetWidth(18); b.icono:SetHeight(18)
    b.icono:SetPoint('LEFT', 2, 0)
    b.marca = b:CreateTexture(nil, 'ARTWORK')
    b.marca:SetPoint('CENTER', b, 'LEFT', 11, 0)
    b.visto = b:CreateTexture(nil, 'OVERLAY')
    b.visto:SetTexture('Interface\\Buttons\\UI-CheckBox-Check')
    b.visto:SetWidth(20); b.visto:SetHeight(20)
    b.visto:SetPoint('CENTER', b, 'LEFT', 11, 0)
    b.flecha = b:CreateTexture(nil, 'ARTWORK')
    b.flecha:SetTexture('Interface\\ChatFrame\\ChatFrameExpandArrow')
    b.flecha:SetWidth(14); b.flecha:SetHeight(14)
    b.flecha:SetPoint('RIGHT', -2, 0)
    b.texto = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    b.texto:SetJustifyH('LEFT')
    b.texto:SetHeight(14) -- una sola línea: lo que no cabe se corta
    b.derecha = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    b:SetScript('OnClick', Pulsar)
    b:SetScript('OnEnter', Entrar)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    m.filas[k] = b
    return b
end

local function Ver(t, si) if si then t:Show() else t:Hide() end end

local function PintarFila(b, it)
    local marcado = Valor(it.marcado)
    local x = 4
    Ver(b.icono, it.icono)
    if it.icono then b.icono:SetTexture(it.icono); x = 26 end
    -- Redondel o casilla, en el sitio del icono
    local conMarca = it.opcion or it.casilla
    Ver(b.marca, conMarca)
    Ver(b.visto, it.casilla and marcado)
    if it.casilla then
        b.marca:SetTexture('Interface\\Buttons\\UI-CheckBox-Up')
        b.marca:SetTexCoord(0, 1, 0, 1)
        b.marca:SetWidth(20); b.marca:SetHeight(20)
    elseif it.opcion then
        b.marca:SetTexture('Interface\\Buttons\\UI-RadioButton')
        b.marca:SetTexCoord(marcado and 0.25 or 0, marcado and 0.5 or 0.25, 0, 1)
        b.marca:SetWidth(16); b.marca:SetHeight(16)
    end
    if conMarca then x = 26 end
    Ver(b.flecha, it.menu)
    b.derecha:ClearAllPoints()
    b.derecha:SetPoint('RIGHT', it.menu and -18 or -4, 0)
    b.derecha:SetText(it.derecha or '')
    b.texto:ClearAllPoints()
    b.texto:SetPoint('LEFT', x, 0)
    b.texto:SetPoint('RIGHT', b.derecha, 'LEFT', -6, 0)
    b.texto:SetText(it.texto or '')
    if it.apagado then
        b.texto:SetTextColor(0.5, 0.5, 0.5)
    elseif it.titulo or marcado and not conMarca then
        b.texto:SetTextColor(1, 0.82, 0)
    else
        b.texto:SetTextColor(1, 1, 1)
    end
    if it.titulo or it.apagado then b:Disable() else b:Enable() end
end

-- padre: marco del que cuelga. ancho: sin él, el de lo que lleva dentro
function H.CrearMenu(padre, ancho, maxFilas)
    H.numeroMenus = (H.numeroMenus or 0) + 1
    local nombre = 'DFMenu' .. H.numeroMenus
    local m = CreateFrame('Frame', nombre, padre)
    -- Esc cierra primero las listas abiertas y luego las ventanas
    if UIMenus then tinsert(UIMenus, nombre) end
    if ancho then m:SetWidth(ancho) end
    m:SetFrameStrata('DIALOG')
    m:SetClampedToScreen(true)
    m:EnableMouse(true)
    m:EnableMouseWheel(true)
    m:SetBackdrop(FONDO_MENU)
    m:SetBackdropColor(0.04, 0.04, 0.05, 0.97)
    m:SetBackdropBorderColor(0.8, 0.65, 0.2, 1)
    -- Tapa del todo lo que queda detrás
    local tapa = m:CreateTexture(nil, 'BACKGROUND')
    tapa:SetTexture(0.04, 0.04, 0.05, 1)
    tapa:SetPoint('TOPLEFT', 4, -4); tapa:SetPoint('BOTTOMRIGHT', -4, 4)
    m.filas, m.items, m.desde, m.maxFilas, m.raiz = {}, {}, 0, maxFilas or FILAS, m
    m.x, m.y = 0, 0
    m.hijo, m.ancla, m.duena, m.alSalir, m.elegido, m.cerrando = false, false, false, false, false, false
    m.mas = m:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
    m.mas:SetPoint('BOTTOM', 0, 6)
    m.mas:SetText('Rueda del ratón: ver más')

    function m:Dibujar()
        local n = math.min(#self.items, self.maxFilas)
        local sobra = #self.items > self.maxFilas
        self.alto = n * ALTO_FILA + 2 * MARGEN + (sobra and 14 or 0)
        self:SetHeight(self.alto)
        Ver(self.mas, sobra)
        for k = 1, math.max(n, #self.filas) do
            local b = self.filas[k] or Fila(self, k)
            local it = self.items[self.desde + k]
            b.item = k <= n and it or nil
            if b.item then PintarFila(b, it) end
            Ver(b, b.item)
        end
    end

    -- Del ancho de lo que lleva, y al menos el de su botón
    function m:Medir(ancla)
        if ancho then return end
        local w = ANCHO_MIN
        for _, it in ipairs(self.items) do
            local derecha = it.derecha and Ancho(it.derecha) + 8 or 0
            w = math.max(w, Ancho(it.texto) + derecha + ((it.icono or it.opcion or it.casilla) and 26 or 4) + (it.menu and 18 or 0) + 2 * MARGEN + 10)
        end
        local boton = ancla and tonumber((ancla:GetWidth())) or 0
        self:SetWidth(math.min(ANCHO_MAX, math.max(w, math.min(boton - 2 * self.x, 320))))
    end

    -- Cambia lo que lleva sin moverla de sitio
    function m:Cambiar(items)
        self.items, self.desde = items or {}, 0
        self:Medir(self.ancla)
        self:Dibujar()
    end

    function m:Colocar(ancla)
        self:ClearAllPoints()
        if not ancla then
            local x, y = GetCursorPosition()
            local s = tonumber((UIParent:GetEffectiveScale())) or 1
            x, y = x / s, y / s
            self:SetPoint(y > self.alto and 'TOPLEFT' or 'BOTTOMLEFT', UIParent, 'BOTTOMLEFT', x, y)
            return
        end
        -- Debajo del botón; encima si abajo no cabe y arriba sí
        local lado = ancho and '' or 'LEFT'
        local abajo, arriba = tonumber((ancla:GetBottom())), tonumber((ancla:GetTop()))
        local encima
        if abajo and arriba then
            local s = (tonumber((ancla:GetEffectiveScale())) or 1) / (tonumber((self:GetEffectiveScale())) or 1)
            local tope = (tonumber((UIParent:GetHeight())) or 768) * (tonumber((UIParent:GetEffectiveScale())) or 1) / (tonumber((self:GetEffectiveScale())) or 1)
            encima = abajo * s < self.alto + 2 and tope - arriba * s > self.alto + 2
        end
        if encima then
            self:SetPoint('BOTTOM' .. lado, ancla, 'TOP' .. lado, self.x, 2 - self.y)
        else
            self:SetPoint('TOP' .. lado, ancla, 'BOTTOM' .. lado, self.x, self.y - 2)
        end
    end

    function m:Abrir(ancla, items)
        if abierto and abierto ~= self then abierto:Hide() end
        if self.hijo then self.hijo:Hide() end
        self.ancla, self.elegido, self.enBoton = ancla or false, false, false
        self:Cambiar(items)
        self:Colocar(ancla)
        self:Show()
        abierto = self
        Mirar()
        vigia:Show()
    end
    function m:Alternar(ancla, items)
        if self:IsShown() then self:Hide() else self:Abrir(ancla, items) end
    end

    -- Submenú, al lado de su fila
    function m:AbrirHijo(b)
        local h = self.hijo
        if not h then
            h = H.CrearMenu(self)
            h:SetFrameStrata(self:GetFrameStrata() or 'DIALOG')
            h:SetFrameLevel((tonumber((self:GetFrameLevel())) or 1) + 10)
            h.raiz = self.raiz
            self.hijo = h
        end
        if h:IsShown() and h.fila == b.item then return end
        if h.hijo then h.hijo:Hide() end
        h.fila = b.item
        h:Cambiar(Valor(b.item.menu))
        h:ClearAllPoints()
        local derecha = tonumber((self:GetRight()))
        local s = (tonumber((self:GetEffectiveScale())) or 1) / (tonumber((UIParent:GetEffectiveScale())) or 1)
        if derecha and (derecha + (tonumber((h:GetWidth())) or 0)) * s > (tonumber((UIParent:GetWidth())) or 1024) then
            h:SetPoint('TOPRIGHT', b, 'TOPLEFT', -4, MARGEN)
        else
            h:SetPoint('TOPLEFT', b, 'TOPRIGHT', 4, MARGEN)
        end
        h:Show()
    end

    m:SetScript('OnMouseWheel', function(self, d)
        local tope = math.max(0, #self.items - self.maxFilas)
        self.desde = math.max(0, math.min(tope, self.desde - d))
        if self.hijo then self.hijo:Hide() end
        self:Dibujar()
    end)
    m:SetScript('OnHide', function(self)
        if self.cerrando then return end
        self.cerrando = true
        self:Hide() -- si se escondió su ventana, que no vuelva con ella
        if self.hijo then self.hijo:Hide() end
        if abierto == self then abierto = nil end
        local alSalir = self.alSalir
        self.alSalir, self.cerrando = false, false
        if alSalir and not self.elegido then alSalir() end
    end)
    m:Hide()
    return m
end

-----------------------------------
-- La que comparten todas las ventanas

local comun

function H.MenuAbierto(ancla)
    return comun ~= nil and comun:IsShown() and (not ancla or comun.ancla == ancla) and true or false
end

function H.CerrarMenu() if comun then comun:Hide() end end

function H.AbrirMenu(ancla, items, op)
    if ancla and H.MenuAbierto(ancla) then
        comun:Hide()
        return
    end
    if not comun then
        comun = H.CrearMenu(UIParent)
        comun:SetFrameStrata('FULLSCREEN_DIALOG') -- por encima también del mapa
    end
    comun:Hide()
    comun.duena = op and op.duena or ancla or false
    comun.maxFilas = op and op.filas or FILAS
    comun.x, comun.y = op and op.x or 0, op and op.y or 0
    comun:Abrir(ancla, items)
    comun.alSalir = op and op.alSalir or false
    return comun
end

-- La casilla del juego solo pone el dibujo y el texto (UIDropDownMenu_SetWidth y SetText)
function H.MenuCasilla(dd, Items)
    local b = _G[(dd:GetName() or '') .. 'Button']
    if not b then return end
    b:SetScript('OnClick', function()
        PlaySound('igMainMenuOptionCheckBoxOn')
        H.AbrirMenu(dd, Items(), { x = 16, y = 6 })
    end)
end
