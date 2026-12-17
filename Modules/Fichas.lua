-- Fichas de objetos por modelos, al estilo de clases: cada modelo hereda de otro y solo dice
-- en qué se diferencia. Las usan la ventana de Personaje y la de inspección.
--
-- Usar una ficha en otra ventana:
--   local f = DF.Fichas.Crear(padre, 'nivelAbajo', 'Head', { icono = true })
--   f:Medidas(300, 77)                        -- ancho y alto: dentro se acomoda todo solo
--   f:Poner({ enlace = enlace, textura = t }) -- la pieza; sin enlace, «Vacío»
--   f:UsarModelo('detallada')                 -- cambiar de aspecto sin volver a crearla
--
-- Modelos: lista, detallada, nivelAbajo, media, sencilla e icono (más abajo). Para uno nuevo:
--   DF.Fichas.Modelo('mia', 'detallada', { lado = 40 })
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas

local Fichas = {}
DF.Fichas = Fichas

local LADO_CUADRO = 18 -- cuadritos de gemas y encantamiento (modelo «lista»)
-- Lo que falta (encantamiento, gema) va en gris: ausencia, sin chocar con las gemas rojas
local GRIS, VERDE = '|cff9d9d9d', '|cff40ff40'
local SIN_MEJORAS = { Shirt = true, Tabard = true, Ammo = true }
local FONDO = {
    bgFile = 'Interface\\Tooltips\\UI-Tooltip-Background',
    edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
    tile = true, tileSize = 16, edgeSize = 12,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
}
Fichas.FONDO = FONDO

-----------------------------------
-- Modelos

local MODELOS = {}
local Base = {}
Base.__index = Base

-- Crea un modelo que hereda del padre lo que no diga en sus campos
function Fichas.Modelo(nombre, padre, campos)
    local m = campos or {}
    m.clave = nombre
    m.__index = m
    MODELOS[nombre] = setmetatable(m, padre and MODELOS[padre] or Base)
    return m
end
function Fichas.De(nombre) return MODELOS[nombre] end

-- Cambia el tamaño de la letra de un texto sin tocar su fuente
local function TamLetra(t, tam)
    local fuente, _, borde = t:GetFont()
    if fuente then t:SetFont(fuente, tam, borde) end
end

-- Lo que mide un texto en una sola línea, con la fuente de otro
local medidor
local function Medir(t, texto)
    medidor = medidor or UIParent:CreateFontString(nil, 'ARTWORK', 'GameFontHighlight')
    medidor:Hide()
    local fuente, tam, borde = t:GetFont()
    if fuente then medidor:SetFont(fuente, tam, borde) end
    medidor:SetText(texto or '')
    return tonumber((medidor:GetStringWidth())) or 0
end

-- Lo común a todos los modelos detallados
Base.lado = 52            -- icono
Base.margen = 12          -- del icono al texto
Base.letraNombre = 12
Base.renglon = 13         -- alto de cada línea del nombre
Base.pasoMax = 14         -- separación máxima entre encantamiento y gemas
Base.reservaNivel = 40    -- lo que ocupa el nivel a la derecha del nombre
Base.detalles = true      -- encantamiento y gemas
Base.letraNivel = 'GameFontHighlight'

-- Dónde va el icono: lado, punto y posición dentro de la ficha
function Base:Icono() return self.lado, 'LEFT', 6, 0 end

-- El marquito del nivel de objeto
function Base:Nivel(f)
    f.marco:SetWidth(36); f.marco:SetHeight(15)
    f.marco:SetPoint('TOPRIGHT', f, 'TOPRIGHT', -4, -4)
end

-- Letra de las líneas según el sitio que tengan
function Base:Letra(paso) return paso >= 13 and 12 or paso >= 11 and 11 or 10 end

-- Textos de encantamiento y gemas, cada uno con su color
function Base:Textos(f)
    local textos = {}
    local d, enc = f.detalle, nil
    for _, m in ipairs(f.mejoras) do
        if m.tipo == 'encantamiento' then enc = m[2] end
    end
    if d and d.encantamiento then
        textos[1] = VERDE .. d.encantamiento .. '|r'
    elseif enc ~= nil then
        textos[1] = enc and VERDE .. 'Encantado|r' or GRIS .. 'Sin encantamiento|r'
    end
    if d then
        for _, g in ipairs(d.gemas) do
            textos[#textos + 1] = '|cff' .. (g[3] and '9d9d9d' or g[4] or 'ffffff') .. g[2] .. '|r'
        end
    else
        for _, m in ipairs(f.mejoras) do
            if m.tipo == 'gema' then textos[#textos + 1] = m[2] and '|cff' .. (m.color or 'ffffff') .. 'Gema|r' or (GRIS .. 'Ranura vacía|r') end
        end
    end
    return textos
end

-- Coloca todo dentro de la ficha según su medida. El nombre baja a una segunda línea si es
-- largo y hay sitio, y la letra crece con el espacio
function Base:Acomodar(f)
    local alto, ancho = f.altoFicha, f.anchoFicha
    local lado = self:Icono(f)
    local x = lado + self.margen
    local libre = ancho - x - 6
    f.hueco:Hide(); f.objeto:Show()
    self:Nivel(f)
    local textos = self.detalles and f.datos.enlace and self:Textos(f) or {}
    f.usadas = math.min(#f.lineas, #textos)
    local n = math.max(1, f.usadas)
    TamLetra(f.objeto, self.letraNombre)
    local anchoNombre = libre - self.reservaNivel
    local dos = Medir(f.objeto, f.nombre) > anchoNombre and alto - 9 - 2 * self.renglon >= f.usadas * 10
    local altoNombre = dos and 2 * self.renglon or self.renglon
    f.objeto:SetJustifyV('TOP')
    f.objeto:SetPoint('TOPLEFT', f, 'TOPLEFT', x, -5)
    f.objeto:SetWidth(anchoNombre)
    f.objeto:SetHeight(altoNombre)
    -- Si no caben todas, las últimas van juntas en la última línea
    for k = #f.lineas + 1, #textos do textos[#f.lineas] = textos[#f.lineas] .. '  ' .. textos[k] end
    local paso = math.min(self.pasoMax, (alto - 9 - altoNombre) / n)
    for k, l in ipairs(f.lineas) do
        l:ClearAllPoints()
        l:SetPoint('TOPLEFT', f, 'TOPLEFT', x, -6 - altoNombre - (k - 1) * paso)
        l:SetWidth(libre)
        l:SetHeight(paso)
        TamLetra(l, self:Letra(paso))
        local texto = textos[k] or ''
        l:SetText(DF.Gemas and DF.Gemas.Pintar(texto) or texto) -- las meta, con brillo
        if k <= f.usadas then l:Show() else l:Hide() end
    end
end

-- «lista»: fila de una lista. Nombre arriba, hueco abajo, cuadritos con los iconos de las
-- gemas y el encantamiento, y el nivel en grande a la derecha
local Lista = Fichas.Modelo('lista', nil, { lado = 34, letraNivel = 'GameFontHighlightLarge' })
function Lista:Icono() return self.lado, 'LEFT', 4, 0 end
function Lista:Nivel(f)
    f.marco:SetWidth(44); f.marco:SetHeight(28)
    f.marco:SetPoint('RIGHT', -4, 0)
end
function Lista:Acomodar(f)
    self:Nivel(f)
    f.usadas = 0
    for _, l in ipairs(f.lineas) do l:SetText(''); l:Hide() end
    f.objeto:SetFontObject(GameFontHighlight)
    f.objeto:SetWidth(0); f.objeto:SetHeight(0)
    f.objeto:SetPoint('TOPLEFT', self.lado + 10, -6)
    f.objeto:SetPoint('RIGHT', f.marco, 'LEFT', -6, 0)
    f.objeto:Show()
    f.hueco:ClearAllPoints()
    f.hueco:SetPoint('BOTTOMLEFT', self.lado + 10, 6)
    f.hueco:SetPoint('RIGHT', Fichas.Cuadros(f, f.mejoras) or f.marco, 'LEFT', -6, 0)
    f.hueco:Show()
end

-- «detallada»: icono grande, nombre, nivel arriba a la derecha, y encantamiento y gemas
-- escritos debajo. Si la ficha es estrecha se comporta como «media»
Fichas.Modelo('detallada', nil, { minimo = 180, estrecha = 'media' })

-- «nivelAbajo»: como la detallada, con el nivel debajo del icono
local NivelAbajo = Fichas.Modelo('nivelAbajo', 'detallada', { lado = 50, reservaNivel = 0 })
function NivelAbajo:Icono(f)
    return math.min(self.lado, (f.altoFicha or 77) - 27), 'TOPLEFT', 5, -6
end
function NivelAbajo:Nivel(f)
    local lado, _, x, y = self:Icono(f)
    f.marco:SetWidth(36); f.marco:SetHeight(15)
    f.marco:SetPoint('TOPLEFT', f, 'TOPLEFT', x + (lado - 36) / 2, y - lado - 3)
end

-- «media»: para sitios estrechos, como dos anillos en el espacio de una pieza. Icono y letra
-- pequeños, y cada dato en su línea («+12 hechizo y +10 espíritu» son dos)
local Media = Fichas.Modelo('media', 'nivelAbajo', { lado = 34, margen = 10, letraNombre = 10,
    renglon = 11, pasoMax = 11, minimo = 0 })
function Media:Letra() return 10 end
function Media:Textos(f)
    local sueltas = {}
    for _, texto in ipairs(Base.Textos(self, f)) do
        local color = texto:match('^|c%x%x%x%x%x%x%x%x') or ''
        local liso = texto:gsub('^|c%x%x%x%x%x%x%x%x', ''):gsub('|r$', ''):gsub(' y %+', '\n+')
        for parte in liso:gmatch('[^\n]+') do
            sueltas[#sueltas + 1] = color .. parte .. (color ~= '' and '|r' or '')
        end
    end
    return sueltas
end

-- «sencilla»: icono, nombre y cantidad, sin mejoras (camisa, tabardo, munición)
Fichas.Modelo('sencilla', 'detallada', { lado = 46, detalles = false, minimo = 0 })

-- «icono»: solo el icono con su borde; lo demás, al pasar el ratón
local Icono = Fichas.Modelo('icono', nil, { detalles = false })
function Icono:Icono(f) return (f.altoFicha or 40) - 8, 'CENTER', 0, 0 end
function Icono:Acomodar(f)
    f.usadas = 0
    f.hueco:Hide(); f.objeto:Hide(); f.marco:Hide()
    for _, l in ipairs(f.lineas) do l:Hide() end
end

-----------------------------------
-- Cuadritos con el icono de cada gema y del encantamiento (modelo «lista»)

-- Un cuadrito con contorno plateado; el del encantamiento, dorado si está puesto
local function CrearCuadro(f)
    local q = CreateFrame('Frame', nil, f)
    q:SetWidth(LADO_CUADRO); q:SetHeight(LADO_CUADRO)
    q:SetBackdrop({ bgFile = FONDO.bgFile, edgeFile = FONDO.edgeFile,
        tile = true, tileSize = 8, edgeSize = 8, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    q:SetBackdropColor(0, 0, 0, 0.9)
    q.tex = q:CreateTexture(nil, 'ARTWORK')
    q.tex:SetPoint('TOPLEFT', 3, -3); q.tex:SetPoint('BOTTOMRIGHT', -3, 3)
    return q
end

-- Dibuja los de la lista y esconde los que sobran; devuelve el de más a la izquierda
function Fichas.Cuadros(f, lista)
    local anterior
    for k = 1, math.max(#lista, #f.cuadros) do
        local d = lista[k]
        local q = f.cuadros[k]
        if d then
            if not q then q = CrearCuadro(f); f.cuadros[k] = q end
            q:ClearAllPoints()
            -- Abajo, de derecha a izquierda desde el marco del nivel
            if anterior then q:SetPoint('RIGHT', anterior, 'LEFT', -3, 0) else q:SetPoint('BOTTOMRIGHT', f, 'BOTTOMRIGHT', -54, 4) end
            anterior = q
            q.tex:SetTexture(d[1])
            if d[1]:find('EmptySocket') then q.tex:SetTexCoord(0, 1, 0, 1) else q.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
            local falta = d.tipo == 'encantamiento' and not d[2]
            q.tex:SetDesaturated(falta); q.tex:SetAlpha(falta and 0.35 or 1)
            if falta then
                q:SetBackdropBorderColor(0.4, 0.4, 0.45, 1)
            elseif d.tipo == 'encantamiento' then
                q:SetBackdropBorderColor(1, 0.82, 0.2, 1)
            else
                q:SetBackdropBorderColor(0.8, 0.82, 0.88, 1)
            end
            q:Show()
        elseif q then
            q:Hide()
        end
    end
    return anterior
end

-----------------------------------
-- La ficha: estos métodos los lleva cada una

local Metodos = {}

-- Vuelve a colocar lo de dentro con el modelo que toque (el estrecho, si no cabe el suyo)
function Metodos:Acomodar()
    local m = MODELOS[self.pedido]
    if m.estrecha and self.anchoFicha < m.minimo then m = MODELOS[m.estrecha] end
    local antes, ladoAntes = self.modelo, self.ladoIcono
    self.modelo = m
    self.objeto:ClearAllPoints(); self.marco:ClearAllPoints()
    if m.clave ~= 'lista' then Fichas.Cuadros(self, {}) end
    self.nivel:SetFontObject(_G[m.letraNivel])
    self.nivel:SetTextColor(0.85, 0.87, 0.92) -- al cambiar la letra se pierde el plateado
    if self.nivelTexto ~= '' then self.marco:Show() else self.marco:Hide() end
    m:Acomodar(self)
    local c = self.color
    self.objeto:SetTextColor(c[1], c[2], c[3])
    local lado, punto, x, y = m:Icono(self)
    self.ladoIcono = lado
    if self.conIcono then
        self.icono:ClearAllPoints()
        self.icono:SetWidth(lado); self.icono:SetHeight(lado)
        self.icono:SetPoint(punto, self, punto, x, y)
    end
    -- Quien pone el icono por su cuenta (el hueco del juego) lo recoloca aquí
    if (antes ~= m or ladoAntes ~= lado) and self.alCambiar then self.alCambiar(self) end
end

function Metodos:UsarModelo(nombre)
    if self.pedido == nombre then return end
    self.pedido = nombre
    self:Acomodar()
end

function Metodos:Medidas(ancho, alto)
    self:SetWidth(ancho); self:SetHeight(alto)
    self.anchoFicha, self.altoFicha = ancho, alto
    self:Acomodar()
end

-- datos: enlace, textura, cantidad (munición), cargando. Devuelve true si el juego aún no
-- tiene la descripción de la pieza y conviene volver a ponerla dentro de un rato
function Metodos:Poner(datos)
    self.datos = datos
    local enlace, falta = datos.enlace, nil
    self.detalle, self.mejoras = false, {}
    if self.conIcono then
        self.icono:SetTexture(datos.textura or 'Interface\\PaperDoll\\UI-PaperDoll-Slot-' .. self.slot)
    end
    if enlace then
        local nombre, _, calidad, nivel = GetItemInfo(enlace)
        self.nombre = nombre or enlace:match('%[(.-)%]') or ''
        local c = H.ColorCalidad and H.ColorCalidad(calidad) or (ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[calidad or 1])
        self.color = c and { c.r, c.g, c.b } or { 1, 1, 1 }
        if self.slot == 'Ammo' then
            local n = datos.cantidad
            self.nivelTexto = n and n > 0 and n or ''
        else
            self.nivelTexto = nivel and nivel > 1 and not SIN_MEJORAS[self.slot] and nivel or ''
        end
        if not SIN_MEJORAS[self.slot] then
            self.mejoras = DF.Personaje and DF.Personaje.Mejoras and DF.Personaje.Mejoras(self.slot, enlace) or {}
            local D = DF.PersonajeDetalles
            self.detalle = D and D.De(self.slot, enlace) or false
            falta = D and (not self.detalle or self.detalle.incompleto) or nil
        end
    else
        self.nombre, self.color, self.nivelTexto = datos.cargando and 'Cargando...' or 'Vacío', { 0.5, 0.5, 0.5 }, ''
    end
    self.objeto:SetText(self.nombre)
    self.nivel:SetText(self.nivelTexto)
    self:Acomodar()
    return falta
end

-- Crea una ficha. opciones.icono: dibuja ella el icono (si no, lo pone quien la usa);
-- opciones.alCambiar: función que se llama cuando pasa a otro modelo
function Fichas.Crear(padre, modelo, hueco, opciones)
    local f = CreateFrame('Button', nil, padre)
    f:SetHeight(42)
    f:SetFrameLevel(padre:GetFrameLevel() + 1)
    f:RegisterForClicks('LeftButtonUp')
    f:SetBackdrop(FONDO)
    f:SetBackdropColor(0.06, 0.06, 0.07, 0.9)
    f:SetBackdropBorderColor(0.35, 0.35, 0.4, 0.9)
    f.brillo = f:CreateTexture(nil, 'HIGHLIGHT')
    f.brillo:SetPoint('TOPLEFT', 3, -3); f.brillo:SetPoint('BOTTOMRIGHT', -3, 3)
    f.brillo:SetTexture(1, 0.82, 0, 0.08)
    f.slot = hueco
    f.conIcono = opciones and opciones.icono or false
    f.alCambiar = opciones and opciones.alCambiar or false
    if f.conIcono then
        f.icono = f:CreateTexture(nil, 'ARTWORK')
        f.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    end
    -- Nivel de objeto en plateado, en un marco dorado
    f.marco = CreateFrame('Frame', nil, f)
    f.marco:SetBackdrop(FONDO)
    f.marco:SetBackdropColor(0, 0, 0, 0.8)
    f.marco:SetBackdropBorderColor(0.85, 0.68, 0.2, 1)
    f.nivel = f.marco:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightLarge')
    f.nivel:SetPoint('CENTER', 0, 0)
    f.hueco = f:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
    f.hueco:SetJustifyH('LEFT')
    f.objeto = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    f.objeto:SetJustifyH('LEFT')
    f.cuadros, f.lineas = {}, {}
    for k = 1, 4 do
        local l = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
        l:SetJustifyH('LEFT')
        l:Hide()
        f.lineas[k] = l
    end
    for nombre, metodo in pairs(Metodos) do f[nombre] = metodo end
    f.pedido, f.modelo = modelo, MODELOS[modelo]
    f.anchoFicha, f.altoFicha, f.ladoIcono = 260, 42, 0
    f.datos, f.mejoras, f.detalle, f.usadas = {}, {}, false, 0
    f.nombre, f.nivelTexto, f.color = '', '', { 1, 1, 1 }
    return f
end

-----------------------------------
-- Disposición «como el juego»: dos columnas a los lados y las armas abajo. Los anillos
-- comparten el sitio de una pieza, y los abalorios también

local DOBLES = { Anillos = { 'Finger0', 'Finger1' }, Abalorios = { 'Trinket0', 'Trinket1' } }
local IZQUIERDA = { 'Head', 'Neck', 'Shoulder', 'Back', 'Chest', 'Wrist' }
local DERECHA = { 'Hands', 'Waist', 'Legs', 'Feet', 'Anillos', 'Abalorios' }
local ABAJO = { 'MainHand', 'SecondaryHand', 'Ranged' }
local ARRIBA = 16 -- el retrato de la ventana asoma en esa esquina

-- Pone una ficha (o las dos de 'Anillos' y 'Abalorios') en su sitio. fichas: por hueco
function Fichas.Colocar(padre, fichas, clave, x, y, ancho, alto)
    local function Una(hueco, px, an)
        local f = fichas[hueco]
        f:ClearAllPoints()
        f:SetPoint('TOPLEFT', padre, 'TOPLEFT', px, y)
        f:Medidas(an, alto)
        f:Show()
    end
    local doble = DOBLES[clave]
    if not doble then return Una(clave, x, ancho) end
    local mitad = math.floor((ancho - 2) / 2)
    Una(doble[1], x, mitad)
    Una(doble[2], x + mitad + 2, ancho - mitad - 2)
end

-- Alto de cada fila para que entre todas llenen la columna
local function Paso(alto) return math.floor((alto - ARRIBA - 6) / (#IZQUIERDA + 1)) end

-- Lo que queda debajo del modelo para la fila de las armas
function Fichas.AltoArmas(alto) return alto - ARRIBA - #IZQUIERDA * Paso(alto) + 3 end

-- ¿Sobra la mano secundaria? Con un arma de dos manos y nada en la otra no puede llevar
-- nada ahí. puedeDos: sabe llevar un arma de dos manos en cada mano (Empuñadura de titán)
function Fichas.SobraSecundaria(fichas, puedeDos)
    local otra, arma = fichas.SecondaryHand.datos, fichas.MainHand.datos.enlace
    if puedeDos or otra.enlace or otra.textura or not arma then return false end
    return select(9, GetItemInfo(arma)) == 'INVTYPE_2HWEAPON'
end

-- sinSecundaria: se esconde y las otras armas se reparten su sitio
function Fichas.ComoElJuego(padre, fichas, ancho, alto, anchoFicha, sinSecundaria)
    local paso = Paso(alto)
    for k, s in ipairs(IZQUIERDA) do Fichas.Colocar(padre, fichas, s, 6, -ARRIBA - (k - 1) * paso, anchoFicha, paso - 3) end
    for k, s in ipairs(DERECHA) do Fichas.Colocar(padre, fichas, s, ancho - 6 - anchoFicha, -ARRIBA - (k - 1) * paso, anchoFicha, paso - 3) end
    local y = -ARRIBA - #IZQUIERDA * paso
    if sinSecundaria then
        fichas.SecondaryHand:Hide()
        local mitad = math.floor((ancho - 12 - 10) / 2)
        Fichas.Colocar(padre, fichas, 'MainHand', 6, y, mitad, paso - 3)
        Fichas.Colocar(padre, fichas, 'Ranged', ancho - 6 - mitad, y, mitad, paso - 3)
        return
    end
    local entre = (ancho - 12 - #ABAJO * anchoFicha) / (#ABAJO - 1)
    for k, s in ipairs(ABAJO) do
        Fichas.Colocar(padre, fichas, s, 6 + (k - 1) * (anchoFicha + entre), y, anchoFicha, paso - 3)
    end
end
