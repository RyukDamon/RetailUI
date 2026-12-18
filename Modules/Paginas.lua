-- Piezas comunes de las pestañas en hojas de piedra (Monedas, Reputación): la hoja, textos
-- con sombra, cajas redondeadas, una zona que se desplaza con la rueda y un depósito para
-- reutilizar las filas. Cada pestaña pone su propio contenido.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local P = {}
DF.Paginas = P

P.PIEDRA = 'Interface\\AddOns\\RetailUI\\Textures\\LibroPiedra\\'
-- Medidas (las hojas, como las del libro de hechizos)
P.PAG, P.LADO, P.ARRIBA, P.LOMO, P.MARGEN = 560, 12, 62, 8, 40
P.ANCHO = 466 -- lo que se escribe en la hoja; a su derecha va la barra de desplazar

P.TINTA = { 0.93, 0.87, 0.72 }
P.SUAVE = { 0.6, 0.57, 0.5 }
P.ORO = { 1, 0.82, 0 }
P.BLANCO = { 1, 1, 1 }
P.BORDE, P.BORDE_ORO = { 0.45, 0.4, 0.3 }, { 0.8, 0.65, 0.3 }

function P.Corta() return DF.Contraida and DF.Contraida.Activa() end

-- 1234567 -> «1.234.567»
function P.Miles(n)
    local t = tostring(n):reverse():gsub('(%d%d%d)', '%1.'):reverse()
    return (t:gsub('^%.', ''))
end

function P.Tinta(fs, c) fs:SetTextColor(c[1], c[2], c[3]) end

function P.Texto(padre, fuente, tamano, color, lado)
    local fs = padre:CreateFontString(nil, 'OVERLAY', fuente)
    local letra, _, estilo = fs:GetFont()
    if letra then fs:SetFont(letra, tamano, estilo) end
    fs:SetJustifyH(lado or 'LEFT')
    P.Tinta(fs, color or P.TINTA)
    if fs.SetShadowOffset then fs:SetShadowOffset(1, -1) end
    if fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, 0.9) end
    return fs
end

local FONDO = {
    bgFile = 'Interface\\Tooltips\\UI-Tooltip-Background', edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
    tile = true, tileSize = 16, edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 },
}
function P.Caja(b, r, g, a, alfa, borde)
    b:SetBackdrop(FONDO)
    b:SetBackdropColor(r, g, a, alfa)
    b:SetBackdropBorderColor(borde[1], borde[2], borde[3], 1)
end

function P.Icono(padre, tamano)
    local t = padre:CreateTexture(nil, 'ARTWORK')
    t:SetWidth(tamano); t:SetHeight(tamano)
    t:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    return t
end

function P.ColorClase(clase)
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[clase or '']
    if c then return { c.r, c.g, c.b } end
    return P.BLANCO
end

function P.Hoja(v, espejo)
    local h = CreateFrame('Frame', nil, v)
    h:SetWidth(P.PAG); h:SetHeight(P.PAG)
    local f = h:CreateTexture(nil, 'BACKGROUND')
    f:SetTexture(P.PIEDRA .. 'Hoja')
    if espejo then f:SetTexCoord(1, 0, 0, 1) end
    f:SetAllPoints()
    return h
end

-- Línea de separación de piedra, arriba a la izquierda en (x, y) de la hoja
function P.Linea(h, x, y, ancho)
    local l = h:CreateTexture(nil, 'ARTWORK')
    l:SetTexture(P.PIEDRA .. 'Separador')
    l:SetTexCoord(0.06, 1, 0.4, 0.6)
    l:SetHeight(10); l:SetWidth(ancho)
    l:SetPoint('TOPLEFT', x, -y)
    return l
end

-- Zona que se desplaza con la rueda; la barra solo sale si hace falta
function P.Zona(h, nombre, arriba, abajo)
    local z = CreateFrame('ScrollFrame', nombre, h, 'UIPanelScrollFrameTemplate')
    z.scrollBarHideable = 1
    z:SetPoint('TOPLEFT', P.MARGEN, -arriba)
    z:SetPoint('BOTTOMRIGHT', h, 'TOPLEFT', P.MARGEN + P.ANCHO, -abajo)
    local barra = _G[nombre .. 'ScrollBar']
    if barra then barra:Hide() end
    z.dentro = CreateFrame('Frame', nil, z)
    z.dentro:SetWidth(P.ANCHO); z.dentro:SetHeight(10)
    z:SetScrollChild(z.dentro)
    function z:Alto(n)
        self.dentro:SetHeight(math.max(10, n))
        if self.UpdateScrollChildRect then self:UpdateScrollChildRect() end
    end
    z.deposito = P.Deposito(z.dentro)
    return z
end

-- Las piezas se crean una vez y se reutilizan: Tomar da la siguiente libre de su clase
function P.Deposito(padre)
    local d = { padre = padre, hechas = {}, usadas = {} }
    function d:Empezar() for clase in pairs(self.hechas) do self.usadas[clase] = 0 end end
    function d:Tomar(clase, Crear)
        self.hechas[clase] = self.hechas[clase] or {}
        local n = (self.usadas[clase] or 0) + 1
        self.usadas[clase] = n
        local b = self.hechas[clase][n]
        if not b then
            b = Crear(self.padre)
            self.hechas[clase][n] = b
        end
        b:Show()
        return b
    end
    function d:Terminar()
        for clase, l in pairs(self.hechas) do
            for i = (self.usadas[clase] or 0) + 1, #l do l[i]:Hide() end
        end
    end
    return d
end

-- Barra de sección (dorada, con + o −)
function P.CrearSeccion(padre, alto)
    local b = CreateFrame('Button', nil, padre)
    b:SetWidth(P.ANCHO); b:SetHeight(alto or 26)
    P.Caja(b, 0, 0, 0, 0.6, P.BORDE)
    b.texto = P.Texto(b, 'GameFontNormal', 12, P.ORO)
    b.texto:SetPoint('LEFT', 12, 0)
    b.signo = b:CreateTexture(nil, 'ARTWORK')
    b.signo:SetWidth(14); b.signo:SetHeight(14)
    b.signo:SetPoint('RIGHT', -8, 0)
    b:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
    function b:Plegada(si)
        self.signo:SetTexture(si and 'Interface\\Buttons\\UI-PlusButton-Up' or 'Interface\\Buttons\\UI-MinusButton-Up')
    end
    return b
end

-- Desplegable de arriba a la derecha de la hoja
function P.Desplegable(h, ancho)
    local m = CreateFrame('Button', nil, h)
    m:SetWidth(ancho); m:SetHeight(24)
    m:SetPoint('TOPRIGHT', h, 'TOPLEFT', P.MARGEN + P.ANCHO, -28)
    P.Caja(m, 0.04, 0.04, 0.05, 0.95, P.BORDE_ORO)
    m.texto = P.Texto(m, 'GameFontHighlight', 12, P.BLANCO)
    m.texto:SetPoint('LEFT', 10, 0)
    local flecha = m:CreateTexture(nil, 'ARTWORK')
    flecha:SetTexture('Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up')
    flecha:SetWidth(22); flecha:SetHeight(22)
    flecha:SetPoint('RIGHT', -3, 0)
    return m
end

-- Casilla con su texto (de la plantilla del juego; necesita nombre para el texto)
function P.Casilla(padre, nombre, texto, alClic)
    local c = CreateFrame('CheckButton', nombre, padre, 'UICheckButtonTemplate')
    c:SetWidth(22); c:SetHeight(22)
    c.texto = _G[nombre .. 'Text'] or false
    if c.texto then
        c.texto:SetText(texto)
        local letra, _, estilo = c.texto:GetFont()
        if letra then c.texto:SetFont(letra, 11, estilo) end
    end
    c:SetScript('OnClick', alClic)
    function c:Activa(si)
        if si then self:Enable() else self:Disable() end
        if self.texto then P.Tinta(self.texto, si and P.TINTA or P.SUAVE) end
    end
    return c
end
