-- Herramienta de pruebas de los modelos de mascotas; se puede quitar sin romper nada.
-- /pruebamascota [criatura]: la misma criatura (por defecto un gnomo del Padre Invierno, 15698) en
-- seis recuadros cargados de formas distintas, para ver en el juego cuál la dibuja bien.
-- /pruebamascota camara: el sapo y el muñeco de nieve con distintas posiciones, puestas ya cargados y
-- sin girar, para medir la cámara que usa el juego con los modelos que no traen una.
-- /pruebamascota todas: lámina con todas las mascotas que conoce el cliente, encuadradas como en la
-- ventana; primero las que llevan escala propia.
-- /pruebaaspecto: del jugador inspeccionado, el número de cada pieza según el enlace y según
-- GetInventoryItemID, y sus iconos, para saber si se puede ver la apariencia.
-- /encuadre: escribe en el chat la criatura de la ventana abierta y cómo está encuadrada, para
-- afinar Datos\ColeccionesEncuadre.lua con la rueda y el botón derecho.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas

local Prueba = {}
DF.ColeccionesPrueba = Prueba

local ANCHO_CAJA, ALTO_CAJA = 200, 230
local CRIATURA = 15698
local REPETIR = 0.5
-- Cada forma de cargarlo: tipo de marco, si se limpia antes, si se repite y si se coloca
local FORMAS = {
    { 'A) PlayerModel con ClearModel', 'PlayerModel', limpiar = true },
    { 'B) PlayerModel sin limpiar', 'PlayerModel' },
    { 'C) DressUpModel sin limpiar', 'DressUpModel' },
    { 'D) DressUpModel con ClearModel', 'DressUpModel', limpiar = true },
    { 'E) Como C, repitiendo a 0,5 s', 'DressUpModel', repetir = true },
    { 'F) Como C, sin colocar', 'DressUpModel', suelto = true },
}

-- Para medir la cámara: criatura, nombre, acercar y alto
local CAMARA = {
    { 12419, 'Sapo', 0, 0 }, { 12419, 'Sapo', 1, 0 }, { 12419, 'Sapo', 0, 1 },
    { 15710, 'Muñeco', 0, 0 }, { 15710, 'Muñeco', 1, 0 }, { 15710, 'Muñeco', 0, 1 },
}
local LADO = ANCHO_CAJA - 12 -- recuadro cuadrado, casi como el de la ventana

local f

local function Cargar(m, forma, criatura)
    if forma.limpiar and m.ClearModel then m:ClearModel() end
    m:SetCreature(criatura)
    if not forma.suelto then
        m:SetPosition(0, 0, 0)
        m:SetFacing(0.4)
    end
end

local function Crear()
    if f then return f end
    f = CreateFrame('Frame', 'DFPruebaMascota', UIParent)
    f:SetWidth(3 * ANCHO_CAJA + 40); f:SetHeight(2 * ALTO_CAJA + 80)
    f:SetFrameStrata('FULLSCREEN_DIALOG')
    f:SetPoint('CENTER')
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag('LeftButton')
    f:SetScript('OnDragStart', function(self) self:StartMoving() end)
    f:SetScript('OnDragStop', function(self) self:StopMovingOrSizing() end)
    H.Material(f)
    tinsert(UISpecialFrames, 'DFPruebaMascota')
    f.titulo = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    f.titulo:SetPoint('TOP', 0, -6)
    f.cerrar = CreateFrame('Button', nil, f, 'UIPanelCloseButton')
    f.cerrar:SetPoint('TOPRIGHT', 4, 4)
    f.cerrar:SetFrameLevel(f:GetFrameLevel() + 12)
    f.cajas = {}
    for i, forma in ipairs(FORMAS) do
        local c = CreateFrame('Frame', nil, f)
        c:SetWidth(ANCHO_CAJA); c:SetHeight(ALTO_CAJA)
        c:SetPoint('TOPLEFT', 12 + ((i - 1) % 3) * (ANCHO_CAJA + 8), -32 - math.floor((i - 1) / 3) * (ALTO_CAJA + 8))
        H.Interior(c, true)
        c.rotulo = c:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
        c.rotulo:SetPoint('TOP', 0, -8)
        c.rotulo:SetText(forma[1])
        f.cajas[i] = c
    end
    f:Hide()
    return f
end

Prueba.Ventana = function() return f end

-- Los marcos se crean de nuevo en cada prueba, para que ninguno traiga algo de la anterior
local function Nuevo(c, tipoMarco)
    if c.modelo then c.modelo:Hide() end
    local m = CreateFrame(tipoMarco, nil, c)
    c.modelo = m
    return m
end

function Prueba.Abrir(criatura)
    Crear()
    criatura = tonumber(criatura) or CRIATURA
    f.titulo:SetText('Prueba de modelo: criatura ' .. criatura)
    f:Show()
    for i, forma in ipairs(FORMAS) do
        local c = f.cajas[i]
        c.rotulo:SetText(forma[1])
        if c.borde then c.borde:Hide() end
        local m = Nuevo(c, forma[2])
        m:SetPoint('TOPLEFT', 6, -26)
        m:SetPoint('BOTTOMRIGHT', -6, 6)
        Cargar(m, forma, criatura)
    end
    local pasado = 0
    f:SetScript('OnUpdate', function(self, t)
        pasado = pasado + (t or 0)
        if pasado < REPETIR then return end
        for i, forma in ipairs(FORMAS) do
            if forma.repetir then Cargar(self.cajas[i].modelo, forma, criatura) end
        end
        self:SetScript('OnUpdate', nil)
    end)
end

-- El borde marca justo dónde acaba el modelo
local function Borde(c, m)
    if not c.borde then
        c.borde = CreateFrame('Frame', nil, c)
        c.borde:SetBackdrop({ edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border', edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    end
    c.borde:ClearAllPoints()
    c.borde:SetPoint('TOPLEFT', m, 'TOPLEFT', -3, 3)
    c.borde:SetPoint('BOTTOMRIGHT', m, 'BOTTOMRIGHT', 3, -3)
    c.borde:Show()
end

function Prueba.Camara()
    Crear()
    f.titulo:SetText('Prueba de cámara (acercar / alto)')
    f:Show()
    local espera = {}
    for i, caso in ipairs(CAMARA) do
        local c = f.cajas[i]
        c.rotulo:SetText(string.format('%d %s: %d / %d', caso[1], caso[2], caso[3], caso[4]))
        local m = Nuevo(c, 'DressUpModel')
        m:SetPoint('TOP', 0, -28)
        m:SetWidth(LADO); m:SetHeight(LADO)
        Borde(c, m)
        m:SetPosition(0, 0, 0)
        m:SetCreature(caso[1])
        espera[i] = { m = m, caso = caso }
    end
    -- La posición, un fotograma después de que cada uno tenga su archivo
    local pasado = 0
    f:SetScript('OnUpdate', function(self, t)
        pasado = pasado + (t or 0)
        for i, e in pairs(espera) do
            if e.cargado then
                e.m:SetPosition(e.caso[3], 0, e.caso[4])
                e.m:SetFacing(0)
                espera[i] = nil
            else
                local ruta = e.m:GetModel()
                e.cargado = (ruta and ruta ~= '') or pasado >= 2
            end
        end
        if not next(espera) then self:SetScript('OnUpdate', nil) end
    end)
end

-----------------------------------
-- La lámina

local COLUMNAS, FILAS, CAJA = 6, 4, 130
local POR_PAGINA = COLUMNAS * FILAS
local CARGAS, SONDEOS = 2, 10 -- por fotograma, para no dar tirones
local lamina

local function Candidatas()
    local primeras, resto, vistas = {}, {}, {}
    for c in pairs(DF.ColeccionesEncuadre or {}) do primeras[#primeras + 1] = c; vistas[c] = true end
    for _, c in pairs(DF.ColeccionesObjetos and DF.ColeccionesObjetos.CRITTER or {}) do
        if not vistas[c] then resto[#resto + 1] = c; vistas[c] = true end
    end
    table.sort(primeras); table.sort(resto)
    for _, c in ipairs(resto) do primeras[#primeras + 1] = c end
    return primeras
end

local function Paginas() return math.max(1, math.ceil(#lamina.lista / POR_PAGINA)) end

local function Pagina(n)
    lamina.pagina = math.max(1, math.min(Paginas(), n))
    lamina.titulo:SetText(string.format('Mascotas: %d — página %d de %d', #lamina.lista, lamina.pagina, Paginas()))
    local cola = {}
    for i, c in ipairs(lamina.celdas) do
        local caso = lamina.lista[(lamina.pagina - 1) * POR_PAGINA + i]
        c.visor:Ocultar()
        if caso then
            c.rotulo:SetText(caso.criatura .. '\n' .. caso.nombre)
            c:Show()
            cola[#cola + 1] = { c = c, criatura = caso.criatura }
        else
            c:Hide()
        end
    end
    lamina:SetScript('OnUpdate', function(self)
        for _ = 1, CARGAS do
            local e = table.remove(cola, 1)
            if not e then self:SetScript('OnUpdate', nil) return end
            e.c.visor:Mostrar(e.criatura, 'CRITTER')
        end
    end)
end

local function CrearLamina()
    if lamina then return lamina end
    local l = CreateFrame('Frame', 'DFPruebaLamina', UIParent)
    l:SetWidth(COLUMNAS * (CAJA + 8) + 24); l:SetHeight(FILAS * (CAJA + 32) + 76)
    l:SetFrameStrata('FULLSCREEN_DIALOG')
    l:SetPoint('CENTER')
    l:EnableMouse(true)
    l:SetMovable(true)
    l:RegisterForDrag('LeftButton')
    l:SetScript('OnDragStart', function(self) self:StartMoving() end)
    l:SetScript('OnDragStop', function(self) self:StopMovingOrSizing() end)
    H.Material(l)
    tinsert(UISpecialFrames, 'DFPruebaLamina')
    l.titulo = l:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    l.titulo:SetPoint('TOP', 0, -6)
    l.cerrar = CreateFrame('Button', nil, l, 'UIPanelCloseButton')
    l.cerrar:SetPoint('TOPRIGHT', 4, 4)
    l.cerrar:SetFrameLevel(l:GetFrameLevel() + 12)
    local function Boton(texto, punto, x, paso)
        local b = CreateFrame('Button', nil, l, 'UIPanelButtonTemplate')
        b:SetWidth(100); b:SetHeight(22)
        b:SetPoint(punto, x, 10)
        b:SetText(texto)
        b:SetScript('OnClick', function() if l.lista then Pagina(l.pagina + paso) end end)
        return b
    end
    l.anterior = Boton('Anterior', 'BOTTOMLEFT', 14, -1)
    l.siguiente = Boton('Siguiente', 'BOTTOMRIGHT', -14, 1)
    l.celdas = {}
    for i = 1, POR_PAGINA do
        local c = CreateFrame('Frame', nil, l)
        c:SetWidth(CAJA); c:SetHeight(CAJA)
        c:SetPoint('TOPLEFT', 16 + ((i - 1) % COLUMNAS) * (CAJA + 8), -54 - math.floor((i - 1) / COLUMNAS) * (CAJA + 32))
        H.Interior(c, true)
        Borde(c, c)
        c.rotulo = c:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
        c.rotulo:SetPoint('BOTTOM', c, 'TOP', 0, 4)
        c.rotulo:SetWidth(CAJA); c.rotulo:SetHeight(24)
        c.visor = DF.Colecciones.Visor(c, function(m) m:SetAllPoints(c) end)
        c.visor.sinModelo.icono:SetWidth(40); c.visor.sinModelo.icono:SetHeight(40)
        c.visor.sinModelo.aviso:SetWidth(CAJA - 10)
        l.celdas[i] = c
    end
    l:Hide()
    lamina = l
    return l
end

Prueba.VentanaLamina = function() return lamina end

function Prueba.Todas()
    if not (DF.Colecciones and DF.Colecciones.Visor) then return end
    CrearLamina()
    lamina:Show()
    lamina.lista = nil
    for _, c in ipairs(lamina.celdas) do c.visor:Ocultar(); c:Hide() end
    local pendientes, lista, i = Candidatas(), {}, 0
    -- Primero se pregunta cuáles conoce el cliente (las demás puede que las pida al servidor)
    lamina:SetScript('OnUpdate', function(self)
        for _ = 1, SONDEOS do
            i = i + 1
            local criatura = pendientes[i]
            if not criatura then
                self.lista = lista
                Pagina(1)
                return
            end
            local si, nombre = DF.Colecciones.Conoce(criatura)
            if si then lista[#lista + 1] = { criatura = criatura, nombre = nombre or '' } end
        end
        self.titulo:SetText(string.format('Preguntando al juego: %d de %d', i, #pendientes))
    end)
end

SLASH_DFPRUEBAMASCOTA1 = '/pruebamascota'
SlashCmdList['DFPRUEBAMASCOTA'] = function(texto)
    texto = (texto or ''):lower()
    if texto:find('^%s*to') then
        Prueba.Todas()
    elseif texto:find('^%s*c[aá]') then
        Prueba.Camara()
    else
        Prueba.Abrir(texto)
    end
end

-----------------------------------
-- /pruebaaspecto

local RANURAS = { { 'Head', 'Cabeza' }, { 'Shoulder', 'Hombros' }, { 'Back', 'Espalda' }, { 'Chest', 'Pecho' },
    { 'Shirt', 'Camisa' }, { 'Tabard', 'Tabardo' }, { 'Wrist', 'Muñecas' }, { 'Hands', 'Manos' },
    { 'Waist', 'Cintura' }, { 'Legs', 'Piernas' }, { 'Feet', 'Pies' }, { 'MainHand', 'Mano derecha' },
    { 'SecondaryHand', 'Mano izquierda' }, { 'Ranged', 'A distancia' } }

local function Icono(ruta) return ruta and (tostring(ruta):match('([^\\]+)$') or ruta) or '-' end

function Prueba.Aspecto()
    local I = DF.Inspeccion
    local v = I and I.Ventana()
    local unidad = v and v:IsShown() and I.Unidad() or 'target'
    if not UnitExists(unidad) then
        H.Aviso('Inspecciona a alguien y vuelve a escribir /pruebaaspecto.')
        return
    end
    -- El número que traía antes de contestar el servidor (lo apunta Inspeccion.lua)
    local piezas = I and I.Piezas and I.Piezas() or {}
    local hubo = false
    for _, r in ipairs(RANURAS) do
        local i = GetInventorySlotInfo(r[1] .. 'Slot')
        local enlace = GetInventoryItemLink(unidad, i)
        if enlace then
            local delEnlace = tonumber(enlace:match('item:(%d+)'))
            local numero = GetInventoryItemID and GetInventoryItemID(unidad, i)
            local visto = Icono(GetInventoryItemTexture(unidad, i))
            local real = Icono(select(10, GetItemInfo(enlace)))
            local previo = piezas[r[1]] and piezas[r[1]].previo
            hubo = hubo or previo ~= nil
            local difiere = (numero and numero ~= delEnlace) or (previo and previo ~= delEnlace)
                or (real ~= '-' and visto:lower() ~= real:lower())
            H.Aviso(string.format('%s: enlace %s, número %s, previo %s, icono %s, real %s%s', r[2], tostring(delEnlace),
                tostring(numero), previo and tostring(previo) or 'ninguno', visto, real,
                difiere and ' |cffff8000<< DIFIERE|r' or ''))
        end
    end
    if not hubo then H.Aviso('Sin lectura previa: el juego ya tenía los datos de este jugador (prueba con uno sin inspeccionar).') end
end

SLASH_DFPRUEBAASPECTO1 = '/pruebaaspecto'
SlashCmdList['DFPRUEBAASPECTO'] = function() Prueba.Aspecto() end

-----------------------------------
-- /encuadre

local function Abierto(modulo)
    local v = modulo and modulo.Ventana()
    if v and v:IsShown() and v.modelo and v.modelo.criatura then return v.modelo end
end

function Prueba.Encuadre()
    -- La vista previa va por encima de la ventana: primero ella
    local m = Abierto(DF.ColeccionesPrevia) or Abierto(DF.Colecciones)
    if not (m and DF.PersonajeModelo and DF.PersonajeModelo.Estado) then
        H.Aviso('Abre una mascota en la ventana de monturas y mascotas y vuelve a escribir /encuadre.')
        return
    end
    -- La escala es la de la tabla (no se cambia con el ratón); la altura, la que se ve ahora
    local acercar, _, alto = DF.PersonajeModelo.Estado(m)
    local escala = DF.Colecciones.Encuadre(m.criatura, 'CRITTER')
    H.Aviso(string.format('[%d] = { %.2f, %.2f }, -- acercar %.2f', m.criatura, escala, alto, acercar))
end

SLASH_DFENCUADRE1 = '/encuadre'
SlashCmdList['DFENCUADRE'] = function() Prueba.Encuadre() end
