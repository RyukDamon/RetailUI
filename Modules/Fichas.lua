-- La ficha de un objeto: UNA sola para todo el addon (Personaje en todas sus vistas y en la
-- ventana contraída, e Inspección). Icono con el nivel de objeto debajo, nombre, y el
-- encantamiento y las gemas con su color. Lo que se cambie aquí cambia en todas partes.
--
--   local f = DF.Fichas.Crear(padre, 'ficha', 'Head', { icono = true })
--   f:Medidas(268, 77)                        -- ancho y alto
--   f:Poner({ enlace = enlace, textura = t }) -- la pieza; sin enlace, «Vacío»
--
-- Según la medida, la ficha elige sola su versión (no hay que decirle cuál):
--   ficha    la normal
--   angosta  la misma, con la letra más chica (ventana contraída)
--   mitad    la misma con menos alto: anillos y abalorios de la contraída
--   baja     para filas bajas: la lista de la vista 1
-- Aparte, «icono» es solo el icono (camisa y tabardo en Inspección). Para una nueva:
--   DF.Fichas.Modelo('mia', 'ficha', { lado = 40 })
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas

local Fichas = {}
DF.Fichas = Fichas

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

-- Recorta un texto letra a letra (sin «...») hasta que mida «sitio» con la fuente de «t»;
-- respeta el color que traiga
local function Recortar(t, texto, sitio)
    local liso, color = texto:match('^|c(%x%x%x%x%x%x%x%x)(.-)|r$')
    if liso then liso, color = color, liso else liso = texto end
    if Medir(t, liso) <= sitio then return texto end
    while #liso > 0 and Medir(t, liso) > sitio do
        liso = liso:gsub('[%z\1-\127\194-\244][\128-\191]*$', '')
    end
    liso = liso:gsub('%s+$', '')
    return color and ('|c' .. color .. liso .. '|r') or liso
end

-- Medidas a partir de las que la ficha cambia de versión
local ALTO_BAJA, ALTO_MITAD, ANCHO_ANGOSTA = 50, 66, 230

-- Lo común a todas las versiones
Base.lado = 80            -- icono (como mucho; si no, todo el alto de la ficha)
Base.margen = 8           -- del borde izquierdo de la ficha al texto, sin contar el icono
Base.borde = 6            -- del texto al borde derecho
Base.tope = 5             -- del borde de arriba al nombre
-- Tamaño de letra único de todas las fichas: nombre, encantamiento y gemas (así todas se ven
-- iguales; lo que no cabe se corta)
local LETRA = 11
Base.letraNombre = 12
Base.renglon = 13         -- alto de cada línea del nombre
Base.pasoMax = 14         -- separación máxima entre encantamiento y gemas
Base.lineas = 4           -- cuántas líneas de encantamiento y gemas como mucho
Base.detalles = true      -- encantamiento y gemas
Base.letraNivel = 'GameFontHighlight'
Base.anchoNivel, Base.altoNivel = 36, 15

-- Qué versión toca con esa medida (las fichas propias, con «fija», no cambian)
function Base:Version(f)
    if self.fija then return self end
    local clave = f.altoFicha < ALTO_BAJA and 'baja' or f.altoFicha < ALTO_MITAD and 'mitad'
        or f.anchoFicha < ANCHO_ANGOSTA and 'angosta'
    return clave and MODELOS[clave] or self
end

-- Dónde va el icono: lado, punto y posición dentro de la ficha. Pegado a los bordes y de todo
-- el alto (idea del usuario)
function Base:Icono(f)
    return math.min(self.lado, (f.altoFicha or 77) - 6), 'TOPLEFT', 3, -3
end

-- El nivel de objeto, en su marquito encima de la parte de abajo del icono
function Base:Nivel(f)
    local lado, _, x, y = self:Icono(f)
    f.marco:SetWidth(self.anchoNivel); f.marco:SetHeight(self.altoNivel)
    f.marco:SetFrameLevel(f:GetFrameLevel() + 6) -- por encima del hueco del juego
    f.marco:SetPoint('TOPLEFT', f, 'TOPLEFT', x + (lado - self.anchoNivel) / 2, y - lado + self.altoNivel + 3)
end

-- El nivel debajo del icono (fichas bajas)
local function NivelDebajo(self, f)
    local lado, _, x, y = self:Icono(f)
    f.marco:SetWidth(self.anchoNivel); f.marco:SetHeight(self.altoNivel)
    f.marco:SetFrameLevel(f:GetFrameLevel() + 6)
    f.marco:SetPoint('TOPLEFT', f, 'TOPLEFT', x + (lado - self.anchoNivel) / 2, y - lado - (self.bajoIcono or 3))
end

-- Letra de las líneas según el sitio que tengan
-- (13 en la ventana a escala 0,9 es lo que mide la letra 12 de la descripción de los objetos)
function Base:Letra(paso) return paso >= 14 and 13 or paso >= 13 and 12 or paso >= 11 and 11 or 10 end

-- ¿El enlace trae encantamiento o alguna gema?
function Fichas.ConMejoras(enlace)
    local datos = enlace and enlace:match('item:%-?%d+:([%-%d:]+)')
    local n = 0
    for v in (datos or ''):gmatch('%-?%d+') do
        n = n + 1
        if n <= 5 and tonumber(v) ~= 0 then return true end
    end
    return false
end

-- ¿Ninguna pieza trae ni un encantamiento ni una gema? Del equipo de otro, casi siempre es que aún
-- no llegaron (lo usan Inspeccion.lua y NivelObjeto.lua)
function Fichas.Pelado(enlaces)
    for _, enlace in pairs(enlaces) do
        if Fichas.ConMejoras(enlace) then return false end
    end
    return true
end

-- Textos de encantamiento y gemas, cada uno con su color
function Base:Textos(f)
    local textos = {}
    local d, enc = f.detalle, nil
    -- Inspeccionando: hasta que el servidor conteste no se sabe si le falta algo
    if f.datos.pendiente and #f.mejoras > 0 and not Fichas.ConMejoras(f.datos.enlace) then
        return { GRIS .. f.datos.pendiente .. '|r' }
    end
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

-- Quita el color de un texto y lo devuelve aparte
local function SinColor(texto)
    return (texto:gsub('^|c%x%x%x%x%x%x%x%x', ''):gsub('|r$', '')), texto:match('^|c%x%x%x%x%x%x%x%x') or ''
end
local function ConColor(liso, color) return color .. liso .. (color ~= '' and '|r' or '') end

-- Las partes de un bono: «+10 fuerza y +10 crítico» -> «+10 fuerza», «+10 crítico»;
-- «+21 agilidad 3% daño crítico» -> «+21 agilidad», «3% daño crítico»
local CORTE = '\001'
function Fichas.Partes(liso)
    local s = liso:gsub(' y ([%+%-]?%d)', CORTE .. '%1'):gsub(' ([%+%-]%d)', CORTE .. '%1'):gsub(' (%d+%%)', CORTE .. '%1')
    local r = {}
    for parte in (s .. CORTE):gmatch('(.-)' .. CORTE) do
        if parte ~= '' then r[#r + 1] = parte end
    end
    return r
end

local SEPARACION = 3 -- entre las dos casillas de una fila: lo más juntas posible

-- Coloca todo dentro de la ficha según su medida. El nombre va siempre en una sola línea (se
-- corta donde quede; entero, con el ratón encima), así queda sitio para encantamientos y gemas.
-- Cada encantamiento o gema es una fila; si su bono tiene dos partes («+10 fuerza +10 crítico»)
-- van en dos casillas, una al lado de la otra. La letra baja hasta que todo cabe.
function Base:Acomodar(f)
    local alto, ancho = f.altoFicha, f.anchoFicha
    local x, tope = self:Icono(f) + self.margen, self.tope
    local libre = ancho - x - self.borde
    f.objeto:Show()
    self:Nivel(f)
    local textos
    if f.datos.enlace then
        textos = self.detalles and self:Textos(f, libre) or {}
    else
        textos = f.nombreHueco and not f.datos.cargando and { GRIS .. f.nombreHueco .. '|r' } or {}
    end
    -- Una sola letra para todo, en todas las fichas (nombre y líneas): LETRA. Caben las filas que
    -- entren de alto con esa letra
    local util = alto - tope - 4
    local altoNombre = LETRA + 1
    local caben = math.max(1, math.floor((util - altoNombre) / LETRA + 0.01))
    local maximo = math.min(self.lineas, #f.lineas, caben)
    -- Si no caben todas, las últimas van juntas en la última fila
    for k = maximo + 1, #textos do textos[maximo] = textos[maximo] .. '  ' .. textos[k] end
    f.usadas = math.min(maximo, #textos)
    local n = math.max(1, f.usadas)
    TamLetra(f.objeto, LETRA)
    f.objeto:SetJustifyV('TOP')
    f.objeto:SetPoint('TOPLEFT', f, 'TOPLEFT', x, -tope)
    f.objeto:SetWidth(libre)
    f.objeto:SetHeight(altoNombre)
    local paso = math.max(LETRA, math.min(self.pasoMax, (util - altoNombre) / n))
    f.bajoPrimera = tope + 1 + altoNombre + paso -- dónde acaba la primera fila (el encantamiento)
    -- Filas en casillas: { { texto1, texto2 o nil }, ... }
    local filas = {}
    for k = 1, f.usadas do
        local liso, color = SinColor(textos[k])
        local partes = Fichas.Partes(liso)
        if #partes >= 2 then
            filas[k] = { ConColor(partes[1], color), ConColor(table.concat(partes, ' ', 2), color) }
        else
            filas[k] = { textos[k] }
        end
    end
    -- Lo más ancho de cada columna con una letra dada
    local l1 = f.lineas[1]
    local function Anchos(letra)
        TamLetra(l1, letra)
        local a, b, sola = 0, 0, 0
        for _, fila in ipairs(filas) do
            if fila[2] then
                a = math.max(a, Medir(l1, SinColor(fila[1])))
                b = math.max(b, Medir(l1, SinColor(fila[2])))
            else
                sola = math.max(sola, Medir(l1, SinColor(fila[1])))
            end
        end
        return a, b, sola
    end
    -- La letra no baja nunca. Cada fila va pegada: la segunda casilla empieza justo después del
    -- texto de la primera. Si no cabe, se recorta letra a letra, sin «...» (con el ratón encima se
    -- lee entera); si las dos son largas, cada una se queda con la mitad
    local letra = LETRA
    TamLetra(l1, letra)
    local media = math.floor((libre - SEPARACION) / 2)
    local function Poner(l, texto, sitio)
        TamLetra(l, letra)
        l:SetWidth(0)
        texto = Recortar(l, texto, sitio)
        l:SetText(DF.Gemas and DF.Gemas.Pintar(texto) or texto) -- las meta, con brillo
        return math.min(Medir(l, SinColor(texto)), sitio)
    end
    for k, l in ipairs(f.lineas) do
        local y = -(tope + 1) - altoNombre - (k - 1) * paso
        local fila = filas[k]
        local d = f.lineas2[k]
        l:ClearAllPoints(); d:ClearAllPoints()
        l:SetPoint('TOPLEFT', f, 'TOPLEFT', x, y)
        l:SetHeight(paso); d:SetHeight(paso)
        if fila then
            local sitio1 = libre
            if fila[2] then
                local w1, w2 = Medir(l1, SinColor(fila[1])), Medir(l1, SinColor(fila[2]))
                if w1 + SEPARACION + w2 > libre then sitio1 = math.max(media, libre - SEPARACION - w2) end
            end
            local usado = Poner(l, fila[1], sitio1)
            l:Show()
            if fila[2] then
                local x2 = math.ceil(usado) + SEPARACION
                d:SetPoint('TOPLEFT', f, 'TOPLEFT', x + x2, y)
                Poner(d, fila[2], libre - x2); d:Show()
            else
                d:SetPoint('TOPLEFT', f, 'TOPLEFT', x, y)
                d:SetText(''); d:Hide()
            end
        else
            d:SetPoint('TOPLEFT', f, 'TOPLEFT', x, y)
            l:SetText(''); d:SetText('')
            l:Hide(); d:Hide()
        end
    end
end

Fichas.Modelo('ficha')

-- «angosta»: la ficha de la ventana contraída. Icono más chico para dejar sitio a las dos
-- casillas de cada fila; lo que falta, en corto si no cabe
local Angosta = Fichas.Modelo('angosta', 'ficha', { lado = 38, margen = 7, borde = 3, letraNombre = 12,
    renglon = 13, pasoMax = 14, lineas = 5, anchoNivel = 36 })
-- Icono pegado arriba a la izquierda y el nivel abajo del todo, pegado al borde. El icono es alto:
-- baja hasta tocar el nivel (quinto valor: su alto), recortado de los lados para no deformarse
function Angosta:Icono(f)
    local alto = (f.altoFicha or 64) - 6 - self.altoNivel
    local lado = math.min(self.lado, alto - 2)
    if f.anchoFicha < 125 then lado = math.min(lado, 32) end
    return lado, 'TOPLEFT', 3, -3, math.max(lado, alto)
end

-- Coordenadas para un icono de ancho x alto sin deformarlo: se recortan los lados. «borde»: lo que
-- se quita de cada orilla del dibujo (0,07 quita el marco de los iconos del juego)
function Fichas.Recorte(ancho, alto, borde)
    borde = borde or 0
    local visible = (1 - 2 * borde) * math.min(1, ancho / alto)
    local l = 0.5 - visible / 2
    return l, 1 - l, borde, 1 - borde
end
function Angosta:Nivel(f)
    local lado, _, x = self:Icono(f)
    f.marco:SetWidth(self.anchoNivel); f.marco:SetHeight(self.altoNivel)
    f.marco:SetFrameLevel(f:GetFrameLevel() + 6)
    f.marco:SetPoint('TOPLEFT', f, 'TOPLEFT', x + (lado - self.anchoNivel) / 2, -((f.altoFicha or 64) - 3 - self.altoNivel))
end
function Angosta:Letra(paso) return paso >= 14 and 13 or paso >= 13 and 12 or paso >= 12 and 11 or paso >= 10 and 10 or 9 end
function Angosta:Textos(f, libre)
    local r = {}
    TamLetra(f.lineas[1], 10)
    for _, texto in ipairs(Base.Textos(self, f)) do
        local liso, color = SinColor(texto)
        if Medir(f.lineas[1], liso) > libre then
            liso = liso:gsub('^Sin encantamiento$', 'Sin encantar'):gsub('^Ranura (%l)', string.upper)
        end
        r[#r + 1] = ConColor(liso, color)
    end
    return r
end

-- «baja»: media ficha de alto. El nombre en una línea y debajo el encantamiento y las gemas
local Baja = Fichas.Modelo('baja', 'angosta', { lado = 26, margen = 13, tope = 3, pasoMax = 11, letraNombre = 10, renglon = 11,
    lineas = 2, anchoNivel = 30, altoNivel = 12, bajoIcono = 0, letraNivel = 'GameFontHighlightSmall' })
function Baja:Icono(f)
    return math.min(self.lado, (f.altoFicha or 37) - self.altoNivel - 4), 'TOPLEFT', 6, -3
end
Baja.Nivel = NivelDebajo

-- «mitad»: entre la angosta y la baja. Mismo orden, con el icono y el nivel algo más chicos
Fichas.Modelo('mitad', 'baja', { lado = 38, lineas = 3 })

-- «icono»: solo el icono con su borde; lo demás, al pasar el ratón
local Icono = Fichas.Modelo('icono', nil, { detalles = false, fija = true })
function Icono:Icono(f) return (f.altoFicha or 40) - 8, 'CENTER', 0, 0 end
function Icono:Acomodar(f)
    f.usadas = 0
    f.objeto:Hide(); f.marco:Hide()
    for _, l in ipairs(f.lineas) do l:Hide() end
    for _, l in ipairs(f.lineas2) do l:Hide() end
end

-- «municion»: la casilla de la munición dentro de la ficha del arma a distancia, en su esquina de
-- abajo a la derecha: el icono arriba y la cantidad debajo
local Municion = Fichas.Modelo('municion', 'icono')
function Municion:Icono(f) return (f.anchoFicha or 30) - 4, 'TOP', 0, -2 end
function Municion:Acomodar(f)
    Icono.Acomodar(self, f)
    f.marco:ClearAllPoints()
    -- Más ancho que el icono (caben hasta 100000) y hacia la izquierda, que es donde hay sitio
    f.marco:SetWidth(math.max(f.anchoFicha, 60)); f.marco:SetHeight(14)
    f.marco:SetPoint('BOTTOMRIGHT', f, 'BOTTOMRIGHT', 0, 1)
    f.marco:SetFrameLevel(f:GetFrameLevel() + 6)
    f.marco:Show()
end

-----------------------------------
-- La ficha: estos métodos los lleva cada una

local Metodos = {}

-- Vuelve a colocar lo de dentro con la versión que toque para su medida
function Metodos:Acomodar()
    local m = MODELOS[self.pedido]
    m = m:Version(self)
    local antes, ladoAntes = self.modelo, self.ladoIcono
    self.modelo = m
    self.objeto:ClearAllPoints(); self.marco:ClearAllPoints()
    self.nivel:SetFontObject(_G[m.letraNivel])
    self.nivel:SetTextColor(0.85, 0.87, 0.92) -- al cambiar la letra se pierde el plateado
    if self.nivelTexto ~= '' then self.marco:Show() else self.marco:Hide() end
    m:Acomodar(self)
    local c = self.color
    self.objeto:SetTextColor(c[1], c[2], c[3])
    local lado, punto, x, y, altoI = m:Icono(self)
    altoI = altoI or lado
    local altoAntes = rawget(self, 'altoIcono')
    self.ladoIcono, self.altoIcono = lado, altoI
    if self.conIcono then
        self.icono:ClearAllPoints()
        self.icono:SetWidth(lado); self.icono:SetHeight(altoI)
        self.icono:SetTexCoord(Fichas.Recorte(lado, altoI, 0.07))
        self.icono:SetPoint(punto, self, punto, x, y)
    end
    -- Quien pone el icono por su cuenta (el hueco del juego) lo recoloca aquí
    if (antes ~= m or ladoAntes ~= lado or altoAntes ~= altoI) and self.alCambiar then self.alCambiar(self) end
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

-- datos: enlace, textura, cantidad (munición), cargando, pendiente (texto mientras no se sabe
-- qué encantamiento y gemas lleva). Devuelve true si el juego aún no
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
    f.nombreHueco = opciones and opciones.nombreHueco or false -- se lee cuando está vacío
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
    f.objeto = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    f.objeto:SetJustifyH('LEFT')
    f.lineas = {}
    f.lineas2 = {} -- la segunda casilla de cada fila
    for k = 1, 5 do
        for _, lista in ipairs({ f.lineas, f.lineas2 }) do
            local l = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
            l:SetJustifyH('LEFT')
            l:Hide()
            lista[k] = l
        end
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

-- Disposición de las ventanas contraídas: fichas angostas y el centro ancho. A la derecha, debajo
-- de los pies, los anillos y los abalorios uno encima de otro hasta abajo del todo; las armas
-- llenan lo que queda a su izquierda, con la munición en una casilla a su derecha
local SUELTOS = { 'Finger0', 'Finger1', 'Trinket0', 'Trinket1' }
local ANCHO_MUNICION = 40 -- la casilla de la munición, dentro de la del arma a distancia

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

-- sinSecundaria: se esconde; conMunicion: se ve su casilla (solo el icono con la cantidad)
function Fichas.Contraida(padre, fichas, ancho, alto, anchoFicha, sinSecundaria, conMunicion)
    local paso = Paso(alto)
    local derecha = ancho - 6 - anchoFicha
    for k, s in ipairs(IZQUIERDA) do Fichas.Colocar(padre, fichas, s, 6, -ARRIBA - (k - 1) * paso, anchoFicha, paso - 3) end
    for k = 1, 4 do Fichas.Colocar(padre, fichas, DERECHA[k], derecha, -ARRIBA - (k - 1) * paso, anchoFicha, paso - 3) end
    local y = -ARRIBA - 4 * paso
    local bajo = math.floor(3 * paso / 4)
    for k, s in ipairs(SUELTOS) do Fichas.Colocar(padre, fichas, s, derecha, y - (k - 1) * bajo, anchoFicha, bajo - 3) end
    y = -ARRIBA - #IZQUIERDA * paso
    local x, hasta = 6, derecha - 3
    local armas = sinSecundaria and { 'MainHand', 'Ranged' } or ABAJO
    if sinSecundaria then fichas.SecondaryHand:Hide() end
    local cada = math.floor((hasta - x - (#armas - 1) * 3) / #armas)
    for k, s in ipairs(armas) do Fichas.Colocar(padre, fichas, s, x + (k - 1) * (cada + 3), y, cada, paso - 3) end
    Fichas.PonerMunicion(fichas, conMunicion)
end

-- La munición, dentro de la ficha del arma a distancia (si es arco, ballesta o arma de fuego), en
-- su esquina de abajo a la derecha. Vale para la contraída y las vistas 2 y 3
function Fichas.PonerMunicion(fichas, conMunicion)
    local m, r = fichas.Ammo, fichas.Ranged
    if not (m and r) then return end -- la del inspeccionado no tiene munición
    if conMunicion and Fichas.UsaMunicion(r.datos and r.datos.enlace) then
        m:UsarModelo('municion')
        m:ClearAllPoints()
        -- Debajo de la primera fila (el encantamiento, que se lea entero) y pegada abajo; si la
        -- ficha es baja, más chica para que quepa
        local libre = (r.altoFicha or 72) - (r.bajoPrimera or 30) - 3
        local ancho = math.max(24, math.min(ANCHO_MUNICION, libre - 15 + 4))
        m:SetPoint('BOTTOMRIGHT', r, 'BOTTOMRIGHT', -3, 3)
        m:Medidas(ancho, ancho - 4 + 15)
        m:SetFrameLevel(r:GetFrameLevel() + 8)
        m:Show()
    else
        m:Hide()
    end
end

-- ¿El arma a distancia gasta munición? Arcos, ballestas y armas de fuego (no varitas ni arrojadizas)
local CON_MUNICION = { 'arco', 'ballesta', 'fuego', 'bow', 'gun' }
function Fichas.UsaMunicion(enlace)
    if not enlace then return false end
    local _, _, _, _, _, _, subtipo, _, lugar = GetItemInfo(enlace)
    if lugar == 'INVTYPE_RANGED' then return true end -- arcos
    subtipo = (subtipo or ''):lower()
    for _, p in ipairs(CON_MUNICION) do if subtipo:find(p, 1, true) then return true end end
    return false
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
