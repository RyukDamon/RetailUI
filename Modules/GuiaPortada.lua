-- Portada de una mazmorra o banda, sobre el mapa: en la hoja izquierda la ilustración con su nombre
-- y «Mostrar mapa»; en la derecha la historia y los detalles. La usa MapaGuia.lua.
-- Se puede quitar junto con él.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Guia = DF.Guia
if not Guia then return end

local Portada = {}
DF.GuiaPortada = Portada

local RUTA = 'Interface\\AddOns\\RetailUI\\Textures\\Guia\\'
local PLANO = 'Interface\\QuestFrame\\UI-QuestMap_Button'
local ALTO = 428
-- La ilustración ocupa 390 x 336 de su textura de 512; el marco pintado, unos 30 a cada lado
local ARTE_ANCHO, ARTE_ALTO, ORILLA, LADO = 390, 336, 30, 512

-- Retail no trae descripción de las bandas
local BANDAS = {
    [696] = 'El refugio de Ragnaros, el Señor del Fuego, en lo más hondo de la Montaña Roca Negra. Sus lugartenientes guardan el camino entre ríos de lava.',
    [755] = 'En la cima de la Montaña Roca Negra, Nefarian, hijo de Alamuerte, cría su propio ejército de dragones.',
    [717] = 'Los qiraji acumulan fuerzas entre las ruinas exteriores de Ahn\'Qiraj, al sur de Silithus.',
    [766] = 'El corazón del imperio qiraji. En sus profundidades espera C\'Thun, un dios antiguo.',
    [697] = 'La ciudad sagrada de los trols Gurubashi, donde los sacerdotes intentan traer de vuelta a Hakkar, el Desollador de Almas.',
    [799] = 'La torre abandonada de Medivh, en el Paso de la Muerte, todavía llena de ecos, sirvientes fantasmales y secretos.',
    [776] = 'La guarida de Gruul el Asesino de Dragones, en las Montañas Filospada.',
    [779] = 'Bajo la Ciudadela del Fuego Infernal, el señor del foso Magtheridon sigue encadenado.',
    [780] = 'El dominio de Lady Vashj en la Reserva Colmillo Torcido, desde donde los nagas controlan las aguas de Marisma de Zangar.',
    [782] = 'La nave principal del Castillo de la Tempestad, donde aguarda el príncipe Kael\'thas Caminante del Sol.',
    [775] = 'En las Cavernas del Tiempo se revive la batalla del Monte Hyjal contra la Legión Ardiente.',
    [796] = 'La fortaleza de Illidan Tempestira en el Valle Sombraluna.',
    [789] = 'El Vuelo del Sol Devastado intenta traer a Kil\'jaeden a través de la Fuente del Sol.',
    [781] = 'La ciudad de los Amani, donde Zul\'jin reúne a su tribu y roba el poder de los dioses animales.',
    [532] = 'Bajo el Templo del Reposo del Dragón, Sartharion vigila los huevos del Vuelo Crepuscular junto a tres dracos.',
    [535] = 'La necrópolis de Kel\'Thuzad flota sobre el Cementerio de Dragones con cuatro alas de horrores de la Plaga.',
    [531] = 'La batalla contra Malygos, Aspecto de la magia, en lo alto del Nexo.',
    [527] = 'En la Cámara de Archavon, los titanes guardan un botín para la facción que controle Conquista del Invierno.',
    [529] = 'La ciudad de los titanes donde está preso Yogg-Saron, el dios antiguo de la muerte.',
    [543] = 'El torneo argenta pone a prueba a los campeones antes de asaltar la Ciudadela de la Corona de Hielo.',
    [718] = 'La guarida de Onyxia, en el Marjal Revolcafango.',
    [604] = 'El asalto final contra el Rey Exánime, en lo alto de su trono helado.',
    [609] = 'El Vuelo Crepuscular ataca el santuario rojo bajo el Templo del Reposo del Dragón, y Halion viene detrás.',
}

local c                                -- las piezas

local function Textura(padre, capa, archivo, coords, ancho, alto)
    local t = padre:CreateTexture(nil, capa)
    t:SetTexture(archivo)
    if coords then t:SetTexCoord(unpack(coords)) end
    if ancho then t:SetWidth(ancho); t:SetHeight(alto) end
    return t
end

-- Lo que se cuenta de la mazmorra, para la hoja derecha
function Portada.Datos(mapa)
    local d, tipo, exp = Guia.DondeEsta(mapa)
    if not d then return end
    local p = DF.GuiaPaginas and DF.GuiaPaginas[mapa]
    local historia = p and p[2] ~= '' and p[2] or BANDAS[mapa] or ''
    local datos, detalles = DF.Jefes and DF.Jefes[mapa], {}
    detalles[#detalles + 1] = (tipo == 'bandas' and 'Banda' or 'Mazmorra') .. ' de ' .. DF.DatosGuia[exp].nombre
    if datos then
        detalles[#detalles + 1] = 'Jugadores: ' .. datos[1]
        detalles[#detalles + 1] = 'Nivel: ' .. datos[2]
    end
    local P = DF.GuiaMazmorra
    if P then detalles[#detalles + 1] = 'Jefes: ' .. #P.Jefes(mapa) end
    return d[2], historia, table.concat(detalles, '\n'), p and p[1]
end

function Portada.Crear(marco, alMostrarMapa)
    c = { marco = marco }
    c.hoja = Textura(marco, 'BACKGROUND', RUTA .. 'Libro', { 0, 0.766601562, 0, 0.830078125 })
    c.hoja:SetAllPoints()
    c.dentro = CreateFrame('Frame', nil, marco)
    c.dentro:SetPoint('TOPLEFT')
    c.dentro:SetHeight(ALTO)

    -- La ilustración en tres tiras: los dos bordes enteros y el centro recortado, sin deformar
    c.arte = {}
    for i = 1, 3 do c.arte[i] = c.dentro:CreateTexture(nil, 'ARTWORK') end
    local placa = Textura(c.dentro, 'OVERLAY', RUTA .. 'Diario', { 0.34570313, 0.84570313, 0.42871094, 0.49121094 }, 256, 64)
    c.placa = placa
    c.nombre = c.dentro:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    if c.nombre.SetFont then c.nombre:SetFont('Fonts\\MORPHEUS.ttf', 20) end
    c.nombre:SetPoint('CENTER', placa, 'CENTER', 0, 1)

    local m = CreateFrame('Button', 'RetailUIPortadaMapa', c.dentro)
    c.boton = m
    m:SetWidth(48); m:SetHeight(32)
    local function Plano(capa, arriba, abajo)
        local t = Textura(m, capa, PLANO, { 0.125, 0.875, arriba, abajo })
        t:SetAllPoints()
        return t
    end
    m:SetNormalTexture(Plano('ARTWORK', 0, 0.5))
    m:SetPushedTexture(Plano('ARTWORK', 0.5, 1))
    local luz = Plano('HIGHLIGHT', 0, 0.5)
    luz:SetBlendMode('ADD')
    m:SetHighlightTexture(luz)
    local texto = m:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    texto:SetPoint('LEFT', m, 'RIGHT', 4, 0)
    texto:SetText('Mostrar mapa')
    m:SetScript('OnClick', alMostrarMapa)

    c.lista = CreateFrame('ScrollFrame', 'RetailUIPortadaTexto', c.dentro, 'UIPanelScrollFrameTemplate')
    c.hijo = CreateFrame('Frame', nil, c.lista)
    c.lista:SetScrollChild(c.hijo)
    local function Linea(fuente)
        local t = c.hijo:CreateFontString(nil, 'ARTWORK', fuente)
        t:SetJustifyH('LEFT'); t:SetJustifyV('TOP')
        return t
    end
    c.titulo = Linea('GameFontNormalLarge')
    c.titulo:SetPoint('TOPLEFT')
    c.rotuloHistoria = Linea('GameFontNormal')
    c.rotuloHistoria:SetPoint('TOPLEFT', c.titulo, 'BOTTOMLEFT', 0, -16)
    c.rotuloHistoria:SetText('Historia')
    c.historia = Linea('GameFontBlack')
    c.historia:SetPoint('TOPLEFT', c.rotuloHistoria, 'BOTTOMLEFT', 0, -6)
    c.rotuloDetalles = Linea('GameFontNormal')
    c.rotuloDetalles:SetPoint('TOPLEFT', c.historia, 'BOTTOMLEFT', 0, -16)
    c.rotuloDetalles:SetText('Detalles')
    c.detalles = Linea('GameFontBlack')
    c.detalles:SetPoint('TOPLEFT', c.rotuloDetalles, 'BOTTOMLEFT', 0, -6)
end

-- Reparte las dos hojas en el ancho que haya (en unidades de una página de 428 de alto)
local function Colocar(ancho)
    c.dentro:SetWidth(ancho)
    local hoja = math.floor(ancho / 2)
    local w, h = hoja - 22, ALTO - 24
    local escala = h / ARTE_ALTO
    local orilla = ORILLA * escala
    local centro = math.max(1, w - 2 * orilla)
    local fuente = math.min(ARTE_ANCHO - 2 * ORILLA, centro / escala)   -- lo que se ve del centro
    local medio = ARTE_ANCHO / 2
    local tiras = {
        { 0, ORILLA, orilla },
        { medio - fuente / 2, medio + fuente / 2, centro },
        { ARTE_ANCHO - ORILLA, ARTE_ANCHO, orilla },
    }
    local x = 12
    for i, t in ipairs(tiras) do
        local a = c.arte[i]
        a:SetTexCoord(t[1] / LADO, t[2] / LADO, 0, ARTE_ALTO / LADO)
        a:ClearAllPoints()
        a:SetPoint('TOPLEFT', c.dentro, 'TOPLEFT', x, -12)
        a:SetWidth(t[3]); a:SetHeight(h)
        x = x + t[3]
    end
    c.placa:ClearAllPoints()
    c.placa:SetPoint('TOP', c.dentro, 'TOPLEFT', 12 + w / 2, -48)
    c.placa:SetWidth(math.min(256, w - 30))
    c.nombre:SetWidth(w - 40)
    c.boton:ClearAllPoints()
    c.boton:SetPoint('BOTTOMLEFT', c.dentro, 'BOTTOMLEFT', 44, 50)

    local texto = ancho - hoja - 70
    c.lista:ClearAllPoints()
    c.lista:SetPoint('TOPLEFT', c.dentro, 'TOPLEFT', hoja + 26, -24)
    c.lista:SetWidth(texto); c.lista:SetHeight(ALTO - 48)
    c.hijo:SetWidth(texto)
    for _, t in ipairs({ c.titulo, c.historia, c.detalles }) do t:SetWidth(texto) end
end

function Portada.Mostrar(mapa)
    if not c then return end
    local nombre, historia, detalles, arte = Portada.Datos(mapa)
    if not nombre then return end
    local m = c.marco
    local arriba, abajo, izq, der = m:GetTop(), m:GetBottom(), m:GetLeft(), m:GetRight()
    local escala, ancho = 1, 640
    if arriba and abajo and izq and der then
        escala = math.max(0.5, (arriba - abajo) / ALTO)
        ancho = math.max(560, (der - izq) / escala)
    end
    c.dentro:SetScale(escala)
    for _, a in ipairs(c.arte) do
        if arte then a:SetTexture(RUTA .. 'Historia\\' .. arte); a:Show() else a:Hide() end
    end
    c.nombre:SetText(nombre)
    c.titulo:SetText(nombre)
    c.historia:SetText(historia)
    c.detalles:SetText(detalles)
    Colocar(ancho)
    c.hijo:SetHeight(math.max(1, (c.titulo:GetStringHeight() or 0) + (c.historia:GetStringHeight() or 0)
        + (c.detalles:GetStringHeight() or 0) + 90))
    if c.lista.SetVerticalScroll then c.lista:SetVerticalScroll(0) end
    if c.lista.UpdateScrollChildRect then c.lista:UpdateScrollChildRect() end
end
