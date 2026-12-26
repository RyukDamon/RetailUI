-- Ventana social (tecla O) como en Retail: Amigos (con ignorados), Quién, Hermandad, Banda y
-- Canales, con pestañas abajo. Este archivo lleva la ventana, las piezas comunes y el cambio por la del juego;
-- cada pestaña está en su archivo (SocialAmigos, SocialQuien, SocialHermandad, SocialBanda,
-- SocialCanales) y se puede quitar por separado. Sin SocialCanales, su pestaña abre la clásica.
-- Se apaga en /df (vuelve la ventana clásica) o quitando los Social*.lua del .toc.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas

local S = {}
DF.Social = S

local ANCHO, ALTO = 385, 460
S.ANCHO, S.ALTO = ANCHO, ALTO
S.ALTO_RETAIL = 424                    -- el de Contactos y ¿Quién? en Retail
-- Icono de contactos de Retail, el mismo en toda la ventana menos en Hermandad
S.RETRATO = 'Interface\\AddOns\\RetailUI\\Textures\\Social\\Contactos'
local CANALES = 4                      -- pestaña de los canales en la ventana clásica
-- Pestañas de la ventana clásica (FriendsFrame) -> las nuestras
local CLASICAS = { 'amigos', 'quien', 'hermandad', 'canales', 'banda' }

local f, actual, db
local secciones, porClave = {}, {}

local function Combate() return InCombatLockdown and InCombatLockdown() end
local function Sonido(s) if PlaySound then PlaySound(s) end end
S.Combate, S.Sonido = Combate, Sonido

local function Iniciar()
    if db or not DF.db then return db end
    db = DF.db:RegisterNamespace('Social', { profile = { activado = true } }).profile
    return db
end
S.Ajustes = Iniciar
function S.Activo() return Iniciar() and db.activado and true or false end

-----------------------------------
-- Piezas comunes

-- Hoja de arte (Textures\Social\Piezas.tga, 512x128): izquierda, arriba, ancho, alto
local PIEZAS = {
    verde = { 0, 0, 224, 80 },
    estandarte = { 226, 0, 74, 69 },
    estandarteBorde = { 302, 0, 74, 69 },
    chat = { 378, 0, 64, 64 },
    invitar = { 295, 82, 24, 32 },
    invitarPulsado = { 321, 82, 24, 32 },
    invitarApagado = { 347, 82, 24, 32 },
    invitarLuz = { 373, 82, 24, 32 },
    azul = { 446, 0, 64, 28 },
}
function S.Poner(t, nombre)
    local p = PIEZAS[nombre]
    t:SetTexture('Interface\\AddOns\\RetailUI\\Textures\\Social\\Piezas')
    t:SetTexCoord(p[1] / 512, (p[1] + p[3]) / 512, p[2] / 128, (p[2] + p[4]) / 128)
    return t
end

-- Estira una pieza a lo ancho de m sin deformar sus puntas (de «punta» píxeles)
function S.Estirar(m, nombre, punta)
    local p = PIEZAS[nombre]
    local function T(x, ancho)
        local t = S.Poner(m:CreateTexture(nil, 'BACKGROUND'), nombre)
        t:SetTexCoord((p[1] + x) / 512, (p[1] + x + ancho) / 512, p[2] / 128, (p[2] + p[4]) / 128)
        return t
    end
    local i, c, d = T(0, punta), T(punta, p[3] - 2 * punta), T(p[3] - punta, punta)
    i:SetWidth(punta); i:SetPoint('TOPLEFT'); i:SetPoint('BOTTOMLEFT')
    d:SetWidth(punta); d:SetPoint('TOPRIGHT'); d:SetPoint('BOTTOMRIGHT')
    c:SetPoint('TOPLEFT', i, 'TOPRIGHT'); c:SetPoint('BOTTOMRIGHT', d, 'BOTTOMLEFT')
end

-- Casilla de desplegable de Retail (el arte del buscador) en un botón de unos 24 de alto, con su
-- flecha a la derecha. El dibujo lleva 8 de margen a los lados y queda 1 por encima de su centro
function S.Desplegable(m)
    local B, a = DF.Buscador, DF.BuscadorArte and DF.BuscadorArte.soporte
    if not (B and B.Pieza and a) then return end
    local i, d, c = B.Pieza(m, 'BACKGROUND', 'soporte', 16, 41), B.Pieza(m, 'BACKGROUND', 'soporte', 16, 41), B.Pieza(m, 'BACKGROUND', 'soporte', 10, 41)
    local corte = (a[2] - a[1]) * 32 / a[5]
    i:SetTexCoord(a[1], a[1] + corte, a[3], a[4])
    d:SetTexCoord(a[2] - corte, a[2], a[3], a[4])
    c:SetTexCoord(a[1] + corte, a[2] - corte, a[3], a[4])
    i:SetPoint('LEFT', -8, -1); d:SetPoint('RIGHT', 8, -1)
    c:SetPoint('TOPLEFT', i, 'TOPRIGHT'); c:SetPoint('BOTTOMRIGHT', d, 'BOTTOMLEFT')
    local flecha = B.Pieza(m, 'ARTWORK', 'flecha', 27, 27)
    flecha:SetPoint('RIGHT', 2, -3)
    local luz = B.Pieza(m, 'HIGHLIGHT', 'flechaLuz', 27, 27)
    luz:SetPoint('RIGHT', 2, -3)
    return true
end

function S.Texto(padre, fuente, lado)
    local t = padre:CreateFontString(nil, 'OVERLAY', fuente or 'GameFontHighlightSmall')
    t:SetJustifyH(lado or 'LEFT')
    return t
end

function S.Boton(padre, texto, ancho, alClic, ayuda)
    local B = DF.Buscador
    local b
    if B and B.BotonRojo then
        b = B.BotonRojo(padre, texto, ancho, alClic)
    else
        b = H.BotonTexto(padre, texto, ancho, alClic)
    end
    if ayuda then S.Ayuda(b, texto, ayuda) end
    return b
end

function S.Activar(b, si) if si then b:Enable() else b:Disable() end end
function S.Ver(m, si) if si then m:Show() else m:Hide() end end

function S.Ayuda(m, titulo, texto)
    m:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText(titulo, 1, 1, 1)
        if texto then GameTooltip:AddLine(texto, 1, 0.82, 0, true) end
        GameTooltip:Show()
    end)
    m:SetScript('OnLeave', function() GameTooltip:Hide() end)
end

-- Nombre de clase en el idioma del juego -> su clave (WARRIOR...)
local claves
function S.Clase(nombre)
    if not claves then
        claves = {}
        for _, t in ipairs({ LOCALIZED_CLASS_NAMES_MALE or {}, LOCALIZED_CLASS_NAMES_FEMALE or {} }) do
            for clave, n in pairs(t) do claves[n] = clave end
        end
    end
    return claves[nombre or '']
end

function S.Color(clave)
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[clave or '']
    if c then return c.r, c.g, c.b end
    return 1, 0.82, 0
end

function S.Hex(clave)
    local r, g, b = S.Color(clave)
    return ('|cff%02x%02x%02x'):format(r * 255, g * 255, b * 255)
end

function S.IconoClase(t, clave)
    local c = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[clave or '']
    if not c then t:Hide() return end
    t:SetTexture('Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes')
    t:SetTexCoord(c[1] + 0.02, c[2] - 0.02, c[3] + 0.02, c[4] - 0.02)
    t:Show()
end

-- Sin mayúsculas ni tildes, para buscar
local TILDES = { ['á'] = 'a', ['é'] = 'e', ['í'] = 'i', ['ó'] = 'o', ['ú'] = 'u', ['ü'] = 'u', ['ñ'] = 'n',
    ['Á'] = 'a', ['É'] = 'e', ['Í'] = 'i', ['Ó'] = 'o', ['Ú'] = 'u', ['Ü'] = 'u', ['Ñ'] = 'n' }
function S.Llano(t) return (tostring(t or ''):lower():gsub('\195[\128-\191]', TILDES)) end

function S.Hay(texto) return texto ~= nil and texto ~= '' end

-- Susurrar e invitar
function S.Susurrar(nombre) if S.Hay(nombre) then ChatFrame_SendTell(nombre) end end
function S.Invitar(nombre) if S.Hay(nombre) then InviteUnit(nombre) end end

-- Menú con la lista común del addon (Menus.lua): debajo de ancla o, sin ella, junto al ratón. No se
-- usa el del juego (UnitPopup): abierto desde un addon deja bloqueadas sus opciones protegidas.
-- cambiar: rellena el que ya está abierto en vez de abrir otro
local menu, enMenu
function S.Menu(titulo, opciones, ancla, cambiar)
    local l = { { texto = titulo, titulo = true } }
    for i = 1, table.maxn(opciones) do -- las que no tocan llegan como nil o false
        if opciones[i] then l[#l + 1] = opciones[i] end
    end
    if cambiar then menu:Cambiar(l) else menu = H.AbrirMenu(ancla, l, { duena = f }) or menu end
    enMenu = l
end
-- ¿Sigue abierto el último que se pidió?
function S.MenuAbierto() return menu ~= nil and menu:IsShown() and menu.items == enMenu and true or false end

-- Avisos con texto o de confirmación (uno a la vez)
local pedido, confirmado
local function Cuadro(d) return d.wideEditBox end
local function Aceptar(d)
    local p = pedido
    if p then p.Aceptar(Cuadro(d):GetText() or '') end
end
StaticPopupDialogs['DFSOCIAL_TEXTO'] = {
    text = '%s', button1 = ACCEPT or 'Aceptar', button2 = CANCEL or 'Cancelar',
    hasEditBox = 1, hasWideEditBox = 1, maxLetters = 48,
    OnShow = function(self)
        Cuadro(self):SetText(pedido and pedido.valor or '')
        Cuadro(self):SetFocus()
    end,
    OnHide = function(self) Cuadro(self):SetText('') end,
    OnAccept = Aceptar,
    EditBoxOnEnterPressed = function(self)
        local d = self:GetParent()
        Aceptar(d)
        d:Hide()
    end,
    EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
    timeout = 0, exclusive = 1, whileDead = 1, hideOnEscape = 1,
}
StaticPopupDialogs['DFSOCIAL_CONFIRMAR'] = {
    text = '%s', button1 = YES or 'Sí', button2 = NO or 'No',
    OnAccept = function() if confirmado then confirmado() end end,
    timeout = 0, exclusive = 1, whileDead = 1, hideOnEscape = 1,
}

function S.Pedir(titulo, valor, letras, alAceptar)
    StaticPopup_Hide('DFSOCIAL_TEXTO')
    pedido = { valor = valor or '', Aceptar = alAceptar }
    StaticPopupDialogs['DFSOCIAL_TEXTO'].maxLetters = letras
    StaticPopup_Show('DFSOCIAL_TEXTO', titulo)
end

function S.Confirmar(texto, alAceptar)
    StaticPopup_Hide('DFSOCIAL_CONFIRMAR')
    confirmado = alAceptar
    StaticPopup_Show('DFSOCIAL_CONFIRMAR', texto)
end

-- Lista con barra: datos en l.datos. Crear(l, i) hace una fila y Pintar(fila, dato) la rellena
function S.Lista(padre, nombre, filas, alto, Crear, Pintar)
    local l = CreateFrame('Frame', nil, padre)
    H.Interior(l)
    l.datos, l.filas, l.alto = {}, {}, alto
    l.barra = CreateFrame('ScrollFrame', nombre, l, 'FauxScrollFrameTemplate')
    l.barra:SetPoint('TOPLEFT', 4, -4)
    l.barra:SetPoint('BOTTOMRIGHT', -26, 4)
    H.FondoBarra(l.barra)
    function l:Pintar()
        FauxScrollFrame_Update(self.barra, #self.datos, filas, alto)
        local desde = FauxScrollFrame_GetOffset(self.barra) or 0
        for i, b in ipairs(self.filas) do
            local d = self.datos[desde + i]
            b.dato = d
            if d then
                Pintar(b, d)
                b:Show()
            else
                b:Hide()
            end
        end
    end
    function l:Arriba()
        FauxScrollFrame_SetOffset(self.barra, 0)
        local b = _G[nombre .. 'ScrollBar']
        if b then b:SetValue(0) end
    end
    l.barra:SetScript('OnVerticalScroll', function(self, valor)
        FauxScrollFrame_OnVerticalScroll(self, valor, alto, function() l:Pintar() end)
    end)
    for i = 1, filas do
        local b = CreateFrame('Button', nil, l)
        b:SetHeight(alto)
        b:SetPoint('TOPLEFT', 5, -5 - (i - 1) * alto)
        b:SetPoint('RIGHT', l, 'RIGHT', -27, 0)
        b:SetFrameLevel(l:GetFrameLevel() + 3)
        b:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
        b:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
        b.marca = b:CreateTexture(nil, 'BACKGROUND')
        b.marca:SetTexture('Interface\\QuestFrame\\UI-QuestLogTitleHighlight')
        b.marca:SetBlendMode('ADD')
        b.marca:SetVertexColor(0.3, 0.55, 1)
        b.marca:SetAllPoints()
        b.marca:Hide()
        Crear(b, i)
        l.filas[i] = b
    end
    return l
end

-- Cabeceras de columna del juego. columnas = { { clave, título, ancho }, ... }
function S.Columnas(padre, columnas, alPulsar)
    local l, antes = {}, nil
    for i, c in ipairs(columnas) do
        local b = CreateFrame('Button', nil, padre)
        b:SetWidth(c[3]); b:SetHeight(22)
        if antes then b:SetPoint('LEFT', antes, 'RIGHT', -1, 0) end
        local function T(x1, x2)
            local t = b:CreateTexture(nil, 'BACKGROUND')
            t:SetTexture('Interface\\FriendsFrame\\WhoFrame-ColumnTabs')
            t:SetTexCoord(x1, x2, 0, 0.75)
            return t
        end
        local i1, m, d = T(0, 0.078125), T(0.078125, 0.90625), T(0.90625, 0.96875)
        i1:SetWidth(5); i1:SetPoint('TOPLEFT'); i1:SetPoint('BOTTOMLEFT')
        d:SetWidth(4); d:SetPoint('TOPRIGHT'); d:SetPoint('BOTTOMRIGHT')
        m:SetPoint('TOPLEFT', i1, 'TOPRIGHT'); m:SetPoint('BOTTOMRIGHT', d, 'BOTTOMLEFT')
        b.placa = { i1, m, d }
        b.texto = S.Texto(b)
        b.texto:SetPoint('LEFT', 7, 0)
        b.texto:SetPoint('RIGHT', -3, 0)
        b.texto:SetText(c[2])
        b:SetHighlightTexture('Interface\\PaperDollInfoFrame\\UI-Character-Tab-Highlight', 'ADD')
        b:SetScript('OnClick', function() Sonido('igMainMenuOptionCheckBoxOn'); alPulsar(c[1]) end)
        l[i], antes = b, b
    end
    return l
end

-- Cuadro de texto de una línea con su pista en gris. liso: sin el borde del juego
function S.Cuadro(padre, nombre, ancho, pista, liso)
    local e = CreateFrame('EditBox', nombre, padre, not liso and 'InputBoxTemplate' or nil)
    if liso then e:SetFontObject(ChatFontNormal) end
    e:SetAutoFocus(false)
    e:SetWidth(ancho); e:SetHeight(20)
    e.pista = e:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
    e.pista:SetPoint('LEFT', 2, 0)
    e.pista:SetText(pista)
    local function Pista() S.Ver(e.pista, (e:GetText() or '') == '') end
    e:SetScript('OnTextChanged', function(self)
        Pista()
        if self.AlCambiar then self:AlCambiar(self:GetText() or '') end
    end)
    e:SetScript('OnEscapePressed', function(self) self:ClearFocus() end)
    return e
end

-----------------------------------
-- La ventana

-- { clave, orden, nombre, titulo (texto o función), ancho, alto, retrato (textura, o función que la pinta; si no, el de contactos), Crear(p), AlMostrar(p, sub),
--   AlOcultar(p), Disponible() -> si, motivo }
function S.Registrar(s)
    if porClave[s.clave] then return end
    secciones[#secciones + 1] = s
    porClave[s.clave] = s
    table.sort(secciones, function(a, b) return a.orden < b.orden end)
end

local function Disponible(s)
    if not s.Disponible then return true end
    return s.Disponible()
end

local function Pestana(i, texto, alClic)
    local p = CreateFrame('Button', 'DFSocialPestana' .. i, f)
    p.texto = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    p.texto:SetText(texto)
    p:SetFrameLevel(math.max(1, f:GetFrameLevel() - 1))
    p:SetWidth(math.max(70, math.floor((p.texto:GetStringWidth() or 50) + 31)))
    p.i = p:CreateTexture(nil, 'BACKGROUND'); p.i:SetPoint('BOTTOMLEFT'); p.i:SetWidth(35)
    p.d = p:CreateTexture(nil, 'BACKGROUND'); p.d:SetPoint('BOTTOMRIGHT'); p.d:SetWidth(37)
    p.c = p:CreateTexture(nil, 'BACKGROUND')
    p.c:SetPoint('BOTTOMLEFT', p.i, 'BOTTOMRIGHT'); p.c:SetPoint('BOTTOMRIGHT', p.d, 'BOTTOMLEFT')
    if i == 1 then
        p:SetPoint('TOPLEFT', f, 'BOTTOMLEFT', 2, 2)
    else
        p:SetPoint('TOPLEFT', f.pestanas[i - 1], 'TOPRIGHT', -6, 0) -- el arte lleva 3 y 7 de margen: quedan 4 entre una y otra
    end
    p:SetScript('OnClick', alClic)
    p:SetScript('OnEnter', function(self)
        if not self.motivo then return end
        GameTooltip:SetOwner(self, 'ANCHOR_TOP')
        GameTooltip:SetText(self.motivo, 1, 0.82, 0, 1, true)
        GameTooltip:Show()
    end)
    p:SetScript('OnLeave', function() GameTooltip:Hide() end)
    return p
end

-- Las pestañas de Retail las pinta la guía; sin ella, las del juego
local function PintarPestana(p, activa)
    if DF.Guia and DF.Guia.PintarPestana then
        DF.Guia.PintarPestana(p, activa)
    else
        local ruta = 'Interface\\PaperDollInfoFrame\\UI-Character-' .. (activa and 'ActiveTab' or 'InActiveTab')
        p.i:SetTexture(ruta); p.i:SetTexCoord(0, 0.15625, 0, 1)
        p.c:SetTexture(ruta); p.c:SetTexCoord(0.15625, 0.84375, 0, 1)
        p.d:SetTexture(ruta); p.d:SetTexCoord(0.84375, 1, 0, 1)
        for _, t in ipairs({ p.i, p.c, p.d, p }) do t:SetHeight(32) end
        p.texto:SetPoint('CENTER', 0, 2)
    end
end

function S.PintarPestanas()
    if not f then return end
    for i, p in ipairs(f.pestanas) do
        local s = secciones[i]
        PintarPestana(p, s ~= nil and s == actual)
        if s then
            local si, motivo = Disponible(s)
            p.apagada, p.motivo = not si, motivo
            if not si then p.texto:SetTextColor(0.5, 0.5, 0.5) end
        end
    end
end

local function CrearVentana()
    if f then return f end
    f = CreateFrame('Frame', 'DFSocial', UIParent)
    f:SetWidth(ANCHO); f:SetHeight(ALTO)
    f:SetFrameStrata('HIGH')
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag('LeftButton')
    f:SetScript('OnDragStart', function(self) self:StartMoving() end)
    f:SetScript('OnDragStop', function(self) self:StopMovingOrSizing() end)
    f:SetPoint('TOPLEFT', UIParent, 'TOPLEFT', 16, -104)
    f:Hide()
    f.retrato = H.Material(f, true)
    tinsert(UISpecialFrames, 'DFSocial')
    -- Título y X por encima del borde de metal
    f.arriba = CreateFrame('Frame', nil, f)
    f.arriba:SetAllPoints()
    f.arriba:SetFrameLevel(f:GetFrameLevel() + 12)
    f.titulo = f.arriba:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    f.titulo:SetPoint('TOPLEFT', 58, -6)
    f.titulo:SetPoint('TOPRIGHT', -50, -6)
    f.cerrar = CreateFrame('Button', nil, f.arriba, 'UIPanelCloseButton')
    f.cerrar:SetPoint('TOPRIGHT', 4, 4)
    f.cerrar:SetScript('OnClick', function() f:Hide() end)
    f.pestanas = {}
    for i, s in ipairs(secciones) do
        f.pestanas[i] = Pestana(i, s.nombre, function(self)
            if self.apagada or s == actual then return end
            Sonido('igCharacterInfoTab')
            S.Mostrar(s.clave)
        end)
    end
    if FriendsFrame and not porClave.canales then
        local n = #f.pestanas + 1
        f.pestanas[n] = Pestana(n, 'Canales', function() S.Clasica(CANALES) end)
        f.pestanas[n].motivo = 'Abre los canales de chat en la ventana clásica.'
    end
    f:SetScript('OnShow', function()
        Sonido('igCharacterInfoOpen')
        if UpdateMicroButtons then UpdateMicroButtons() end
    end)
    f:SetScript('OnHide', function()
        Sonido('igCharacterInfoClose')
        if actual and actual.AlOcultar and actual.panel then actual.AlOcultar(actual.panel) end
        if UpdateMicroButtons then UpdateMicroButtons() end
    end)
    return f
end
S.Ventana = function() return f end
function S.Actual() return actual and actual.clave end
-- ¿Se está viendo esta pestaña?
function S.Viendo(clave) return f and f:IsShown() and actual and actual.clave == clave and true or false end

function S.Titulo()
    if not (f and actual) then return end
    local t = actual.titulo
    f.titulo:SetText(type(t) == 'function' and t() or t or actual.nombre)
end

local function Panel(s)
    if s.panel then return s.panel end
    local p = CreateFrame('Frame', nil, f)
    p:SetAllPoints()
    p:SetFrameLevel(f:GetFrameLevel() + 1)
    p:Hide()
    s.panel = p
    s.Crear(p)
    return p
end

-- Abre la ventana en una pestaña (sin clave, en la última vista). sub: parte de esa pestaña
function S.Mostrar(clave, sub)
    CrearVentana()
    local s = porClave[clave or ''] or actual or secciones[1]
    if not s then return end
    if not Disponible(s) then
        if clave then return end
        s = secciones[1]
    end
    local antes = actual
    if antes and antes ~= s and antes.panel then
        antes.panel:Hide()
        if f:IsShown() and antes.AlOcultar then antes.AlOcultar(antes.panel) end
    end
    actual = s
    f:SetWidth(s.ancho or ANCHO)
    f:SetHeight(s.alto or ALTO)
    -- Lo que sobresale por la derecha cuenta para el orden de las ventanas
    f:SetHitRectInsets(0, -(s.sobresale or 0), 0, 0)
    local p = Panel(s)
    if f.retrato then
        f.retrato:SetTexCoord(0, 1, 0, 1)
        if type(s.retrato) == 'function' then
            s.retrato(f.retrato)
        elseif s.retrato then
            SetPortraitToTexture(f.retrato, s.retrato)
        else
            f.retrato:SetTexture(S.RETRATO) -- el nuestro ya es redondo
        end
    end
    S.Titulo()
    S.PintarPestanas()
    f:Show()
    p:Show()
    if s.AlMostrar then s.AlMostrar(p, sub) end
    if DF.Orden then DF.Orden.Ordenar() end
end

function S.Cerrar() if f then f:Hide() end end

function S.Alternar(clave, sub)
    if f and f:IsShown() and (not clave or S.Actual() == clave) then S.Cerrar() else S.Mostrar(clave, sub) end
end

-----------------------------------
-- En lugar de la ventana del juego (FriendsFrame)

local originales                       -- funciones del juego que se cambian
local permitida = false                -- la clásica se abrió a propósito (S.Clasica)

local function Intocable(m) return Combate() and m.IsProtected and m:IsProtected() and true or false end

-- La ventana de rangos del juego vuelve a su sitio al usar la clásica
local function RangosEnSuSitio()
    if not (GuildControlPopupFrame and GuildFrame) then return end
    GuildControlPopupFrame:ClearAllPoints()
    GuildControlPopupFrame:SetPoint('TOPLEFT', GuildFrame, 'TOPRIGHT', -37, -6)
    GuildControlPopupFrame:SetFrameStrata('MEDIUM')
end

function S.Clasica(pestana)
    if Intocable(FriendsFrame) then
        H.Aviso('La ventana clásica no se puede abrir en combate.')
        return
    end
    S.Cerrar()
    if FriendsFrame:IsShown() then HideUIPanel(FriendsFrame) end
    permitida = true
    RangosEnSuSitio()
    -- Los resultados de Quién vuelven a ser suyos mientras esté abierta
    FriendsFrame:RegisterEvent('WHO_LIST_UPDATE')
    local abrir = originales and originales.ToggleFriendsFrame or ToggleFriendsFrame
    abrir(pestana)
end

-- Algo abrió la del juego por su cuenta: se cierra en el siguiente cuadro y se abre la nuestra
local desviar = CreateFrame('Frame')
S.Desviar = desviar
desviar:Hide()
desviar:SetScript('OnUpdate', function(self)
    self:Hide()
    if not FriendsFrame:IsShown() or permitida or not S.Activo() then return end
    if Intocable(FriendsFrame) then FriendsFrame:SetAlpha(1) return end
    local n = PanelTemplates_GetSelectedTab(FriendsFrame) or 1
    if not porClave[CLASICAS[n]] then
        permitida = true
        FriendsFrame:SetAlpha(1)
        return
    end
    local sub = n == 1 and FriendsTabHeader and FriendsTabHeader.selectedTab == 2 and 'ignorados' or nil
    HideUIPanel(FriendsFrame)
    S.Mostrar(CLASICAS[n], sub)
end)

local function Enganchar()
    FriendsFrame:HookScript('OnShow', function(self)
        if permitida or not S.Activo() or Intocable(self) then self:SetAlpha(1) return end
        self:SetAlpha(0)
        desviar:Show()
    end)
    FriendsFrame:HookScript('OnHide', function(self)
        self:SetAlpha(1)
        permitida = false
        if S.Activo() then self:UnregisterEvent('WHO_LIST_UPDATE') end
    end)
    if hooksecurefunc and UpdateMicroButtons then
        hooksecurefunc('UpdateMicroButtons', function()
            if f and f:IsShown() and SocialsMicroButton then SocialsMicroButton:SetButtonState('PUSHED', 1) end
        end)
    end
end

local function Alternar(pestana)
    if pestana == CANALES and not porClave.canales then
        if FriendsFrame:IsShown() then
            if not Intocable(FriendsFrame) then HideUIPanel(FriendsFrame) end
        else
            S.Clasica(CANALES)
        end
        return
    end
    if permitida and FriendsFrame:IsShown() and not Intocable(FriendsFrame) then HideUIPanel(FriendsFrame) end
    -- /raidinfo pide además las bandas guardadas
    if pestana == 5 and RaidFrame and RaidFrame.slashCommand then
        RaidFrame.slashCommand = nil
        S.Mostrar('banda', 'guardadas')
        return
    end
    S.Alternar(pestana and CLASICAS[pestana])
end

local function Reemplazar(si)
    if not FriendsFrame then return end
    if si and not originales then
        originales = {
            ToggleFriendsFrame = ToggleFriendsFrame, ToggleFriendsPanel = ToggleFriendsPanel,
            ToggleIgnorePanel = ToggleIgnorePanel, ShowWhoPanel = ShowWhoPanel, GuildStatus_Update = GuildStatus_Update,
        }
        Enganchar()
    end
    if not originales then return end -- apagada desde el principio: no se toca nada del juego
    if si then
        ToggleFriendsFrame = Alternar
        ToggleFriendsPanel = function() S.Alternar('amigos', 'amigos') end
        ToggleIgnorePanel = function() S.Mostrar('amigos', 'ignorados') end
        ShowWhoPanel = function() S.Mostrar('quien') end
        -- La de rangos la llama al guardar, y abriría la ventana del juego
        GuildStatus_Update = function(...)
            if permitida or FriendsFrame:IsShown() then return originales.GuildStatus_Update(...) end
            if S.Hermandad then S.Hermandad.Actualizar() end
        end
        FriendsFrame:UnregisterEvent('WHO_LIST_UPDATE')
        if FriendsFrame:IsShown() and not Intocable(FriendsFrame) then HideUIPanel(FriendsFrame) end
    else
        S.Cerrar()
        for nombre, fn in pairs(originales) do _G[nombre] = fn end
        FriendsFrame:RegisterEvent('WHO_LIST_UPDATE')
        RangosEnSuSitio()
    end
end

function S.Cambiar(valor)
    if not Iniciar() then return end
    db.activado = valor and true or false
    Reemplazar(db.activado)
    if not valor then H.Aviso('Vuelve la ventana social clásica. Escribe /reload para poder abrirla también en combate.') end
end

SLASH_DFSOCIAL1 = '/social'
SlashCmdList['DFSOCIAL'] = function()
    if S.Activo() then S.Alternar() else ToggleFriendsFrame() end
end

local eventos = CreateFrame('Frame')
S.Eventos = eventos
eventos:RegisterEvent('PLAYER_LOGIN')
eventos:SetScript('OnEvent', function(self)
    self:UnregisterAllEvents()
    if S.Activo() then Reemplazar(true) end
end)
