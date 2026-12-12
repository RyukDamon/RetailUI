-- Jefes dentro de mazmorras y bandas, como en el mapa de Retail y en Atlas:
--  * Iconos numerados en el mapa del juego, en su piso (Datos\Jefes.lua).
--  * Pestaña «Jefes» en el panel de la derecha con la lista numerada.
--  * Al matar a un jefe se guarda dónde estaba, y eso corrige los datos.
--  * Modo «Colocar»: se elige un jefe de la lista y se pulsa en el mapa donde
--    está. Lo colocado a mano gana a todo (también a lo aprendido al matarlo).
-- Pensado para crecer: la Guía de aventura usará Mapa.JefesDe y Mapa.AlElegirJefe.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Mapa = DF.Mapa

local FILA = 290

-----------------------------------
-- Datos

-- Lista de un mapa: { jugadores, niveles, { entradas } } o nada
function Mapa.JefesDe(id) return DF.Jefes and DF.Jefes[id] end

local function Aprendidos()
    local g = Mapa.global
    if g then g.jefes = g.jefes or {} end
    return g and g.jefes
end

-- Clave de una entrada en lo guardado: su NPC, o «mapa:número» si no tiene
local function Clave(id, e) return e.npc or (id .. ':' .. e.n) end
Mapa.ClaveJefe = Clave

-- Posición de una entrada: la colocada o aprendida gana a la de los datos.
-- Si se ocultó a mano, no tiene posición (cuarto valor: 'oculto').
local function Posicion(id, e)
    local g = Aprendidos()
    local a = g and g[Clave(id, e)]
    if a and a.mapa == id then
        if a.oculto then return nil, nil, nil, 'oculto' end
        return a.x, a.y, a.piso, a.manual and 'manual' or 'muerte'
    end
    if e.x then return e.x, e.y, e.piso or 0 end
end
Mapa.PosicionJefe = Posicion

-- Entradas y salidas de un mapa: { { x, y, piso }, ... }. Las editadas a mano
-- (Mapa.global.entradas) reemplazan a las de los datos (cuarto campo de la lista).
local function Entradas(id)
    local g = Mapa.global and Mapa.global.entradas
    if g and g[id] then return g[id] end
    local datos = Mapa.JefesDe(id)
    return datos and datos[4] or {}
end
Mapa.EntradasDe = Entradas
local function EntradasEditables(id)
    local g = Mapa.global
    if not g then return {} end
    g.entradas = g.entradas or {}
    if not g.entradas[id] then
        g.entradas[id] = {}
        for _, en in ipairs(Entradas(id)) do g.entradas[id][#g.entradas[id] + 1] = { en[1], en[2], en[3], en[4], en[5], en[6] } end
    end
    return g.entradas[id]
end
local function Redondear(v) return math.floor(v * 1000 + 0.5) / 1000 end
local function NombrePiso(i) return Mapa.NombrePiso and Mapa.NombrePiso(i) or ('Piso ' .. i) end

local function TamanoJefes()
    local db = Mapa.Ajustes and Mapa.Ajustes()
    return db and db.tamanoJefes or 1.4
end

local colocando, aColocar -- modo Colocar activo y lo que se va a poner con el próximo clic

-- ¿La entrada está en el piso que se ve? (piso 0 = mapa sin pisos)
local function EnPiso(pisoJefe, piso)
    piso = piso or 0
    if pisoJefe == 0 then return piso <= 1 end
    return pisoJefe == piso
end

-- Elegir un jefe (desde el mapa o la lista). Otros módulos se enganchan aquí.
local alElegir = {}
function Mapa.AlElegirJefe(fn) alElegir[#alElegir + 1] = fn end
local elegido, detalle
function Mapa.ElegirJefe(id, e)
    elegido, detalle = e, true
    for _, fn in ipairs(alElegir) do fn(id, e) end
    if Mapa.modo ~= 'jefes' then Mapa.CambiarModo('jefes')
    elseif Mapa.panel then Mapa.panel:Refrescar() end
end

-----------------------------------
-- Iconos en el mapa

local function Tooltip(pin, p)
    local e = p.entrada
    GameTooltip:SetOwner(pin, 'ANCHOR_RIGHT')
    GameTooltip:SetText(e.nombre, 1, 0.82, 0)
    for _, m in ipairs(e.miembros or {}) do GameTooltip:AddLine(m[1], 1, 1, 1) end
    GameTooltip:AddLine('Jefe ' .. e.n, 0.7, 0.7, 0.7)
    if p.aprendido == 'manual' then GameTooltip:AddLine('Colocado a mano', 0.5, 0.5, 0.5)
    elseif p.aprendido then GameTooltip:AddLine('Posición vista al matarlo', 0.5, 0.5, 0.5) end
    if colocando then
        GameTooltip:AddLine('Arrastrar: moverlo', 0, 1, 0)
        GameTooltip:AddLine('Clic derecho: más opciones', 0, 1, 0)
    else
        GameTooltip:AddLine('Clic: ver su ficha y su botín', 0, 1, 0)
    end
    GameTooltip:Show()
end

local MenuJefe -- se define abajo, con las acciones de Colocar
local function Clic(pin, p, boton)
    if boton == 'RightButton' then
        if colocando then MenuJefe(pin, p.mapa, p.entrada) end
        return
    end
    Mapa.ElegirJefe(p.mapa, p.entrada)
end

local function MoverJefe(p, x, y)
    local _, piso = Mapa.MapaActual()
    Mapa.ColocarJefe(p.mapa, p.entrada, x, y, piso)
end

-- Entradas: icono de mazmorra; en modo Colocar se arrastran y se quitan
local function TooltipEntrada(pin, p)
    GameTooltip:SetOwner(pin, 'ANCHOR_RIGHT')
    GameTooltip:SetText(p.nombre, 1, 0.82, 0)
    if p.clase == nil and not p.destino then GameTooltip:AddLine('Por aquí se entra y se sale', 1, 1, 1) end
    if p.destino then
        local hay = false
        for _, e in ipairs(Mapa.JefesDe(p.mapa)[3]) do
            local x, _, pisoJefe = Posicion(p.mapa, e)
            if x and EnPiso(pisoJefe, p.destino) then
                if not hay then GameTooltip:AddLine('Jefes de ese piso:', 1, 1, 1); hay = true end
                GameTooltip:AddLine('  ' .. e.n .. ') ' .. e.nombre, 0.8, 0.8, 0.8)
            end
        end
        if not colocando then GameTooltip:AddLine('Clic: ver ese piso', 0, 1, 0) end
    end
    if colocando then
        GameTooltip:AddLine('Arrastrar: moverla', 0, 1, 0)
        GameTooltip:AddLine('Clic derecho: más opciones', 0, 1, 0)
    end
    GameTooltip:Show()
end
local MenuPisos -- se define abajo
-- Clases de entrada: { clave guardada, nombre, color }. nil = entrada y salida (un solo lugar)
local CLASES = {
    { nil, 'Entrada y salida' },
    { 'entrada', 'Solo entrada', { 0.5, 1, 0.5 } },
    { 'salida', 'Solo salida', { 1, 0.45, 0.4 } },
    { 'paso', 'Paso a otro piso', { 0.45, 0.8, 1 } },
}
-- Iconos de una entrada: { clave guardada, nombre, tipo de punto }. nil = entrada de mazmorra.
-- Es el mismo punto: solo cambia cómo se ve (una puerta, un portal, el teletransportador de ICC...).
local ICONOS = {
    { nil, 'Entrada', nil },
    { 'puerta', 'Puerta', 'puerta' },
    { 'puertaArr', 'Puerta (subir)', 'puertaArr' },
    { 'puertaAba', 'Puerta (bajar)', 'puertaAba' },
    { 'puertaIzq', 'Puerta (izquierda)', 'puertaIzq' },
    { 'puertaDer', 'Puerta (derecha)', 'puertaDer' },
    { 'cuevaArr', 'Cueva (subir)', 'cuevaArr' },
    { 'cuevaAba', 'Cueva (bajar)', 'cuevaAba' },
    { 'portal', 'Portal', 'portalInst' },
    { 'portalAzul', 'Portal azul', 'portalAzul' },
    { 'portalRojo', 'Portal rojo', 'portalRojo' },
    { 'tele', 'Teletransportador', 'tele' },
}
local function IconoDe(clave)
    for _, i in ipairs(ICONOS) do if i[1] == clave then return i end end
    return ICONOS[1]
end
local function Clase(clave)
    for _, c in ipairs(CLASES) do if c[1] == clave then return c end end
    return CLASES[1]
end
local function ClicEntrada(pin, p, boton)
    if boton == 'LeftButton' and p.destino and not colocando then
        if SetDungeonMapLevel then SetDungeonMapLevel(p.destino) end
        return
    end
    if boton == 'RightButton' and colocando then
        local function Cambiar(clase, destino)
            local en = EntradasEditables(p.mapa)[p.indice]
            en[4], en[5] = clase, destino
            Mapa.RefrescarPuntos()
        end
        local opciones = { { texto = p.nombre, titulo = true } }
        -- Icono: cambia cómo se ve sin crear otro punto (segundo menú)
        opciones[#opciones + 1] = { texto = 'Cambiar icono...', ir = function()
            local iconos = { { texto = 'Icono', titulo = true } }
            for _, ic in ipairs(ICONOS) do
                iconos[#iconos + 1] = { texto = ic[2], marcado = ic[1] == p.iconoElegido, ir = function()
                    EntradasEditables(p.mapa)[p.indice][6] = ic[1]
                    Mapa.RefrescarPuntos()
                end }
            end
            Mapa.AbrirMenu(pin, iconos)
        end }
        if p.destino then
            opciones[#opciones + 1] = { texto = 'Cambiar el piso al que lleva', ir = function()
                MenuPisos(pin, function(d) Cambiar('paso', d) end)
            end }
        end
        for _, c in ipairs(CLASES) do
            if c[1] ~= p.clase and c[1] ~= 'paso' then
                opciones[#opciones + 1] = { texto = 'Cambiar a: ' .. c[2], ir = function() Cambiar(c[1]) end }
            end
        end
        if not p.destino then
            opciones[#opciones + 1] = { texto = 'Cambiar a: paso a otro piso...', ir = function()
                MenuPisos(pin, function(d) Cambiar('paso', d) end)
            end }
        end
        opciones[#opciones + 1] = { texto = 'Quitarlo', ir = function() Mapa.QuitarEntrada(p.mapa, p.indice) end }
        Mapa.AbrirMenu(pin, opciones)
    end
end
local function MoverEntrada(p, x, y)
    local _, piso = Mapa.MapaActual()
    local lista = EntradasEditables(p.mapa)
    local viejo = lista[p.indice] or {}
    lista[p.indice] = { Redondear(x), Redondear(y), piso or 0, viejo[4], viejo[5], viejo[6] }
    Mapa.RefrescarPuntos()
end

Mapa.RegistrarFuente('jefes', {
    Obtener = function(id, piso)
        local datos = Mapa.JefesDe(id)
        if not datos then return end
        local lista = {}
        for _, e in ipairs(datos[3]) do
            local x, y, pisoJefe, aprendido = Posicion(id, e)
            if x and EnPiso(pisoJefe, piso) then
                lista[#lista + 1] = { x = x, y = y, tipo = 'jefe', numero = e.n, nombre = e.nombre,
                    entrada = e, mapa = id, aprendido = aprendido, Tooltip = Tooltip, Clic = Clic, escala = TamanoJefes(),
                    Mover = colocando and MoverJefe or nil }
            end
        end
        for k, en in ipairs(Entradas(id)) do
            if EnPiso(en[3] or 0, piso) then
                local c, ic = Clase(en[4]), IconoDe(en[6])
                local destino = c[1] == 'paso' and en[5]
                local nombre = destino and ('Paso a ' .. NombrePiso(destino)) or c[2]
                if ic[1] then nombre = ic[2] .. ': ' .. nombre end
                lista[#lista + 1] = { x = en[1], y = en[2],
                    tipo = destino and 'paso' or c[1] == 'salida' and 'salida' or 'entrada', clase = c[1], iconoElegido = ic[1],
                    nombre = nombre, mapa = id, indice = k, destino = destino, numero = destino and ('→' .. destino) or nil,
                    -- El color solo tiñe el icono de entrada; los demás iconos se ven tal cual
                    color = not ic[1] and c[3] or nil, escala = TamanoJefes(),
                    icono = ic[3] and (Mapa.IconoTipo(ic[3])) or nil, recorte = ic[3] and select(2, Mapa.IconoTipo(ic[3])) or nil,
                    Tooltip = TooltipEntrada, Clic = ClicEntrada, Mover = colocando and MoverEntrada or nil }
            end
        end
        return lista
    end,
})

-- Resaltar el icono de un jefe (al pasar por su fila)
local function Resaltar(e, encender)
    for _, pin in ipairs(Mapa.Pines and Mapa.Pines() or {}) do
        if pin:IsShown() and pin.punto and pin.punto.entrada == e then
            if encender then pin:LockHighlight() else pin:UnlockHighlight() end
        end
    end
end

-----------------------------------
-- Colocar a mano

local function Refrescar()
    if Mapa.panel and Mapa.modo == 'jefes' then Mapa.panel:Refrescar() end
    if Mapa.RefrescarPuntos then Mapa.RefrescarPuntos() end
end

function Mapa.ColocarJefe(id, e, x, y, piso)
    local g = Aprendidos()
    if not g then return end
    g[Clave(id, e)] = { mapa = id, piso = piso or 0, manual = true,
        x = math.floor(x * 1000 + 0.5) / 1000, y = math.floor(y * 1000 + 0.5) / 1000 }
    Refrescar()
end

-- Volver a la posición de los datos (borra lo colocado, lo oculto y lo aprendido)
function Mapa.QuitarJefe(id, e)
    local g = Aprendidos()
    if g then g[Clave(id, e)] = nil end
    Refrescar()
end

-- Sacar del mapa un jefe mal puesto (sigue en la lista)
function Mapa.OcultarJefe(id, e)
    local g = Aprendidos()
    if g then g[Clave(id, e)] = { mapa = id, oculto = true } end
    Refrescar()
end

-- clase: nil (entrada y salida), 'entrada', 'salida' o 'paso' (con destino: piso al que lleva)
function Mapa.AgregarEntrada(id, x, y, piso, clase, destino)
    local lista = EntradasEditables(id)
    lista[#lista + 1] = { Redondear(x), Redondear(y), piso or 0, clase or nil, destino }
    Refrescar()
end

function Mapa.QuitarEntrada(id, indice)
    table.remove(EntradasEditables(id), indice)
    Refrescar()
end

-- Opciones de un jefe en modo Colocar (clic derecho en su fila o en su icono)
function MenuJefe(ancla, id, e)
    local g = Aprendidos()
    local guardado = g and g[Clave(id, e)]
    local x = Posicion(id, e)
    local opciones = {
        { texto = e.nombre, titulo = true },
        { texto = x and 'Ponerlo en otro lugar' or 'Ponerlo en el mapa', ir = function()
            aColocar = { mapa = id, e = e }
            Refrescar()
        end },
    }
    if x then
        opciones[#opciones + 1] = { texto = 'Quitarlo del mapa', ir = function() Mapa.OcultarJefe(id, e) end }
    end
    if guardado and guardado.mapa == id then
        opciones[#opciones + 1] = { texto = e.x and 'Volver a su lugar original' or 'Borrar lo que puse',
            ir = function() Mapa.QuitarJefe(id, e) end }
    end
    Mapa.AbrirMenu(ancla, opciones)
end

-- Elegir el piso al que lleva un paso (menos el que se está viendo)
function MenuPisos(ancla, alElegirPiso)
    local _, actual = Mapa.MapaActual()
    local opciones = { { texto = '¿A qué piso lleva?', titulo = true } }
    local pisos = GetNumDungeonMapLevels and GetNumDungeonMapLevels() or 0
    if pisos < 2 then opciones[1].texto = 'Este mapa tiene un solo piso' end
    for i = 1, pisos do
        if i ~= actual then
            opciones[#opciones + 1] = { texto = i .. ') ' .. NombrePiso(i), ir = function() alElegirPiso(i) end }
        end
    end
    Mapa.AbrirMenu(ancla, opciones)
end

Mapa.AlClicMapa(function(x, y)
    if not (colocando and aColocar) then return end
    local id, piso = Mapa.MapaActual()
    if id ~= aColocar.mapa then return end
    if aColocar.nuevaEntrada then
        local clase, destino = aColocar.clase, aColocar.destino
        aColocar = nil
        Mapa.AgregarEntrada(id, x, y, piso, clase, destino)
        return true
    end
    Mapa.ColocarJefe(id, aColocar.e, x, y, piso)
    -- Sigue con el siguiente de la lista, para colocarlos uno tras otro
    local lista = Mapa.JefesDe(id)[3]
    for i, e in ipairs(lista) do
        if e == aColocar.e then
            aColocar = lista[i + 1] and { mapa = id, e = lista[i + 1] } or nil
            break
        end
    end
    Refrescar()
    return true
end)

-----------------------------------
-- Pestaña «Jefes»

local function NuevaFila(hijo)
    local b = CreateFrame('Button', nil, hijo)
    b:SetWidth(FILA - 10); b:SetHeight(20)
    b:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
    b.numero = Mapa.Texto(b, 'GameFontNormal', 13)
    b.numero:SetPoint('LEFT', 4, 0)
    b.numero:SetWidth(24)
    b.numero:SetJustifyH('RIGHT')
    b.texto = Mapa.Texto(b, 'GameFontHighlight', 12)
    b.texto:SetPoint('LEFT', b.numero, 'RIGHT', 8, 0)
    b.texto:SetWidth(FILA - 60)
    b.piso = Mapa.Texto(b, 'GameFontDisableSmall', 10)
    b.piso:SetPoint('RIGHT', -4, 0)
    b:SetScript('OnEnter', function(self)
        Resaltar(self.entrada, true)
        if not (self.entrada.npc or colocando) then return end
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText(self.entrada.nombre, 1, 0.82, 0)
        for _, m in ipairs(self.entrada.miembros or {}) do GameTooltip:AddLine(m[1], 1, 1, 1) end
        if colocando then
            GameTooltip:AddLine('Clic: elegirlo y luego pulsar en el mapa donde está', 0, 1, 0)
            GameTooltip:AddLine('Clic derecho: quitarlo del mapa o volver a su lugar', 0, 1, 0)
        elseif self.otroPiso then GameTooltip:AddLine('Clic: ir a su piso del mapa', 0, 1, 0) end
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function(self) Resaltar(self.entrada, false); GameTooltip:Hide() end)
    b:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    b:SetScript('OnClick', function(self, boton)
        if colocando then
            if boton == 'RightButton' then
                MenuJefe(self, self.mapa, self.entrada)
            else
                aColocar = { mapa = self.mapa, e = self.entrada }
                Refrescar()
            end
            return
        end
        if self.otroPiso and SetDungeonMapLevel then SetDungeonMapLevel(self.otroPiso) end
        Mapa.ElegirJefe(self.mapa, self.entrada)
    end)
    return b
end

-----------------------------------
-- Ficha de un jefe: botín por dificultad (Datos\BotinJefes.lua)

-- Botín de una entrada: { { dificultad, objetos de Alianza, objetos de Horda } }
function Mapa.BotinDe(id, e)
    local m = DF.BotinJefes and DF.BotinJefes[id]
    return m and m[e.n]
end

local function Objetos(dif)
    if dif[3] and UnitFactionGroup and UnitFactionGroup('player') == 'Horde' then return dif[3] end
    return dif[2]
end

-- Dificultad elegida: la última que se usó, si este jefe la tiene
local function Dificultad(botin)
    local db = Mapa.Ajustes and Mapa.Ajustes()
    local guardada = db and db.dificultadBotin
    for _, d in ipairs(botin) do
        if d[1] == guardada then return d end
    end
    return botin[1]
end

-- El servidor manda los datos de un objeto la primera vez que se pide:
-- se piden de a uno, despacio, solo los que se están viendo
local lector
local function Pedir(objeto)
    if not lector then
        lector = CreateFrame('GameTooltip', 'RetailUIBotinLector', nil, 'GameTooltipTemplate')
        lector:SetOwner(WorldFrame, 'ANCHOR_NONE')
    end
    lector:SetHyperlink('item:' .. objeto)
end

local function NuevoObjeto(hijo)
    local b = CreateFrame('Button', nil, hijo)
    b:SetWidth(FILA - 14); b:SetHeight(26)
    b:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
    b.icono = b:CreateTexture(nil, 'ARTWORK')
    b.icono:SetWidth(22); b.icono:SetHeight(22)
    b.icono:SetPoint('LEFT', 4, 0)
    b.texto = Mapa.Texto(b, 'GameFontHighlight', 12)
    b.texto:SetPoint('LEFT', b.icono, 'RIGHT', 6, 0)
    b.texto:SetWidth(FILA - 50)
    b:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetHyperlink('item:' .. self.objeto)
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    b:SetScript('OnClick', function(self)
        local _, enlace = GetItemInfo(self.objeto)
        if not enlace then return end
        if IsModifiedClick('CHATLINK') and ChatEdit_InsertLink then ChatEdit_InsertLink(enlace)
        elseif IsModifiedClick('DRESSUP') and DressUpItemLink then DressUpItemLink(enlace) end
    end)
    function b:Poner(objeto)
        self.objeto = objeto
        local nombre, _, calidad, _, _, _, _, _, _, icono = GetItemInfo(objeto)
        self.icono:SetTexture(icono or (GetItemIcon and GetItemIcon(objeto)) or 'Interface\\Icons\\INV_Misc_QuestionMark')
        self.texto:SetText(nombre or 'Cargando...')
        local c = calidad and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[calidad]
        if c then self.texto:SetTextColor(c.r, c.g, c.b) else self.texto:SetTextColor(0.6, 0.6, 0.6) end
        return nombre ~= nil
    end
    return b
end

local function CrearFicha(f, hijo)
    local d = CreateFrame('Frame', nil, hijo)
    d:SetPoint('TOPLEFT'); d:SetWidth(FILA); d:SetHeight(10)
    d.volver = CreateFrame('Button', 'RetailUIJefeVolver', d, 'UIPanelButtonTemplate')
    d.volver:SetWidth(80); d.volver:SetHeight(20)
    d.volver:SetPoint('TOPLEFT', 6, -4)
    d.volver:SetText('‹ Lista')
    d.volver:SetScript('OnClick', function()
        detalle = nil
        f:Refrescar()
    end)
    d.nombre = Mapa.Texto(d, 'GameFontNormalLarge', 15)
    d.nombre:SetPoint('TOPLEFT', 8, -32)
    d.nombre:SetWidth(FILA - 16)
    d.miembros = Mapa.Texto(d, 'GameFontHighlightSmall', 11)
    d.miembros:SetWidth(FILA - 16)
    d.dificultad = CreateFrame('Button', 'RetailUIJefeDificultad', d, 'UIPanelButtonTemplate')
    d.dificultad:SetWidth(130); d.dificultad:SetHeight(22)
    -- Flecha de desplegable a la derecha del botón
    local flecha = d.dificultad:CreateTexture(nil, 'OVERLAY')
    flecha:SetWidth(16); flecha:SetHeight(16)
    flecha:SetPoint('RIGHT', -4, 0)
    flecha:SetTexture('Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up')
    d.dificultad:SetScript('OnClick', function(self)
        local opciones = {}
        for _, dif in ipairs(d.botin or {}) do
            opciones[#opciones + 1] = { texto = dif[1], marcado = dif == d.elegida, ir = function()
                local db = Mapa.Ajustes and Mapa.Ajustes()
                if db then db.dificultadBotin = dif[1] end
                f:Refrescar()
            end }
        end
        Mapa.AbrirMenu(self, opciones)
    end)
    d.vacio = Mapa.Texto(d, 'GameFontDisable', 12)
    d.vacio:SetWidth(FILA - 16)
    d.vacio:SetText('No hay botín conocido para este jefe.')
    d.filas = {}

    -- Nombres que todavía no llegaron: se piden de a uno y se vuelven a poner
    local espera, faltan = 0, {}
    d:SetScript('OnUpdate', function(_, dt)
        espera = espera + dt
        if espera < 0.25 then return end
        espera = 0
        local pedido = false
        for i = #faltan, 1, -1 do
            local b = faltan[i]
            if b:IsShown() and b:Poner(b.objeto) then table.remove(faltan, i)
            elseif not pedido and not b.pedido then Pedir(b.objeto); b.pedido = true; pedido = true end
        end
    end)

    function d:Mostrar(id, e)
        self.nombre:SetText(e.nombre)
        local nombres = {}
        for _, m in ipairs(e.miembros or {}) do nombres[#nombres + 1] = m[1] end
        self.miembros:SetText(table.concat(nombres, ', '))
        self.miembros:ClearAllPoints()
        self.miembros:SetPoint('TOPLEFT', self.nombre, 'BOTTOMLEFT', 0, -4)
        local y = -54 - (#nombres > 0 and (self.miembros:GetHeight() or 12) + 4 or 0)
        for _, b in ipairs(self.filas) do b:Hide() end
        faltan = {}
        self.botin = Mapa.BotinDe(id, e)
        if not self.botin then
            self.dificultad:Hide()
            self.vacio:ClearAllPoints(); self.vacio:SetPoint('TOPLEFT', 8, y); self.vacio:Show()
            return -y + 30
        end
        self.vacio:Hide()
        self.elegida = Dificultad(self.botin)
        self.dificultad:SetText(self.elegida[1])
        self.dificultad:ClearAllPoints(); self.dificultad:SetPoint('TOPLEFT', 6, y)
        self.dificultad:Show()
        y = y - 28
        for i, objeto in ipairs(Objetos(self.elegida)) do
            local b = self.filas[i] or NuevoObjeto(self)
            self.filas[i] = b
            b:ClearAllPoints(); b:SetPoint('TOPLEFT', 4, y)
            b.pedido = nil
            if not b:Poner(objeto) then faltan[#faltan + 1] = b end
            b:Show()
            y = y - 26
        end
        return -y + 8
    end
    d:Hide()
    return d
end

local function CrearLista(p)
    local f = Mapa.CrearDesplazable(p.area, 'RetailUIMapaJefes')
    local hijo = f.hijo
    f.filas, f.miembros = {}, {}
    f.info = Mapa.Texto(hijo, 'GameFontNormalSmall', 11)
    f.info:SetPoint('TOPLEFT', 8, -6)
    f.info:SetWidth(FILA - 16)
    f.vacio = Mapa.Texto(hijo, 'GameFontDisable', 12)
    f.vacio:SetPoint('TOPLEFT', 8, -10)
    f.vacio:SetWidth(FILA - 16)
    f.vacio:SetText('Abre el mapa de una mazmorra o banda de Rasganorte para ver sus jefes.')

    -- Botón para colocar los jefes a mano
    local boton = CreateFrame('Button', 'RetailUIMapaColocar', hijo, 'UIPanelButtonTemplate')
    boton:SetWidth(90); boton:SetHeight(20)
    boton:SetPoint('TOPRIGHT', -6, -3)
    boton:SetScript('OnClick', function()
        colocando = not colocando
        aColocar = nil
        Refrescar()
    end)
    boton:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText('Colocar jefes', 1, 1, 1)
        GameTooltip:AddLine('Elige un jefe de la lista y pulsa en el mapa donde está. Se pasa solo al siguiente.', nil, nil, nil, true)
        GameTooltip:AddLine('Arrastra los iconos para moverlos. Clic derecho en un jefe: quitarlo del mapa o volver a su lugar original.', nil, nil, nil, true)
        GameTooltip:Show()
    end)
    boton:SetScript('OnLeave', function() GameTooltip:Hide() end)
    f.colocar = boton
    -- En modo Colocar: botón para poner una entrada con el próximo clic
    local entrada = CreateFrame('Button', 'RetailUIMapaEntrada', hijo, 'UIPanelButtonTemplate')
    entrada:SetWidth(90); entrada:SetHeight(20)
    entrada:SetPoint('RIGHT', boton, 'LEFT', -4, 0)
    entrada:SetText('+ Entrada')
    entrada:SetScript('OnClick', function(self)
        local id = Mapa.MapaActual()
        local function Poner(clase, destino)
            aColocar = { mapa = id, nuevaEntrada = true, clase = clase, destino = destino }
            Refrescar()
        end
        local opciones = {}
        for _, c in ipairs(CLASES) do
            if c[1] == 'paso' then
                opciones[#opciones + 1] = { texto = 'Poner: paso a otro piso...', ir = function()
                    MenuPisos(self, function(d) Poner('paso', d) end)
                end }
            else
                opciones[#opciones + 1] = { texto = 'Poner: ' .. c[2], ir = function() Poner(c[1]) end }
            end
        end
        Mapa.AbrirMenu(self, opciones)
    end)
    entrada:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText('Entradas y salidas', 1, 1, 1)
        GameTooltip:AddLine('Elige entrada, salida o paso a otro piso y pulsa en el mapa donde está. Se pueden arrastrar después; clic derecho para cambiarla o quitarla.', nil, nil, nil, true)
        GameTooltip:Show()
    end)
    entrada:SetScript('OnLeave', function() GameTooltip:Hide() end)
    f.entrada = entrada
    f.ayuda = Mapa.Texto(hijo, 'GameFontGreenSmall', 11)
    f.ayuda:SetWidth(FILA - 16)
    f.ficha = CrearFicha(f, hijo)

    -- Tamaño de los iconos de jefe, al final de la lista
    local barra = CreateFrame('Slider', 'RetailUIMapaTamanoJefes', hijo, 'OptionsSliderTemplate')
    barra:SetWidth(FILA - 40); barra:SetHeight(16)
    barra:SetMinMaxValues(0.8, 3)
    barra:SetValueStep(0.1)
    for _, parte in ipairs({ 'Low', 'High' }) do
        local t = _G['RetailUIMapaTamanoJefes' .. parte]
        if t then t:SetText('') end
    end
    barra:SetScript('OnValueChanged', function(self, v)
        v = math.floor(v * 10 + 0.5) / 10
        local texto = _G['RetailUIMapaTamanoJefesText']
        if texto then texto:SetText(string.format('Tamaño de los iconos: %d%%', v / 1.4 * 100 + 0.5)) end
        local db = Mapa.Ajustes and Mapa.Ajustes()
        if db and db.tamanoJefes ~= v then
            db.tamanoJefes = v
            if Mapa.RefrescarPuntos then Mapa.RefrescarPuntos() end
        end
    end)
    barra:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText('Tamaño de los iconos', 1, 1, 1)
        GameTooltip:AddLine('Jefes, entradas, salidas y pasos de piso. Vale para todas las mazmorras y bandas.', nil, nil, nil, true)
        GameTooltip:Show()
    end)
    barra:SetScript('OnLeave', function() GameTooltip:Hide() end)
    f.tamano = barra

    function f:Titulo()
        local id = Mapa.MapaActual()
        local inst = DF.DatosMapas and DF.DatosMapas.instancias and DF.DatosMapas.instancias[id]
        return inst and inst[1] or 'Jefes'
    end

    function f:Refrescar()
        local id, piso = Mapa.MapaActual()
        local datos = Mapa.JefesDe(id)
        for _, b in ipairs(self.filas) do b:Hide() end
        for _, t in ipairs(self.miembros) do t:Hide() end
        if not datos then
            detalle = nil
            self.info:Hide(); self.colocar:Hide(); self.entrada:Hide(); self.ayuda:Hide(); self.ficha:Hide(); self.tamano:Hide(); self.vacio:Show(); self:Alto(40)
            return
        end
        -- Ficha del jefe elegido (si es de este mapa)
        local enMapa = false
        for _, e in ipairs(datos[3]) do enMapa = enMapa or e == elegido end
        if detalle and enMapa and not colocando then
            self.vacio:Hide(); self.info:Hide(); self.colocar:Hide(); self.entrada:Hide(); self.ayuda:Hide(); self.tamano:Hide()
            self.ficha:Show()
            self:Alto(self.ficha:Mostrar(id, elegido))
            return
        end
        detalle = nil
        self.ficha:Hide()
        self.vacio:Hide()
        self.info:SetText(string.format('%s jugadores  ·  nivel %s', datos[1], datos[2]))
        self.info:Show()
        self.colocar:SetText(colocando and 'Listo' or 'Colocar')
        self.colocar:Show()
        -- En modo Colocar no cabe la línea de jugadores junto a los dos botones
        if colocando then self.entrada:Show(); self.info:Hide() else self.entrada:Hide() end
        local y, nm = -26, 0
        if colocando then
            self.ayuda:ClearAllPoints()
            self.ayuda:SetPoint('TOPLEFT', 8, y)
            self.ayuda:SetText(aColocar and (aColocar.nuevaEntrada and (aColocar.destino and ('Pulsa en el mapa donde está el paso a ' .. NombrePiso(aColocar.destino) .. '.')
                or ('Pulsa en el mapa dónde va: ' .. Clase(aColocar.clase)[2] .. '.'))
                or ('Pulsa en el mapa donde está: ' .. aColocar.e.nombre))
                or 'Elige un jefe de la lista o arrastra los iconos del mapa.')
            self.ayuda:Show()
            y = y - 30
        else
            self.ayuda:Hide()
        end
        for i, e in ipairs(datos[3]) do
            local b = self.filas[i] or NuevaFila(hijo)
            self.filas[i] = b
            b.entrada, b.mapa = e, id
            b:ClearAllPoints()
            b:SetPoint('TOPLEFT', 4, y)
            b.numero:SetText(e.n .. ')')
            b.texto:SetText(e.nombre)
            local _, _, pisoJefe = Posicion(id, e)
            b.otroPiso = pisoJefe and pisoJefe > 0 and not EnPiso(pisoJefe, piso) and pisoJefe or nil
            local _, _, _, como = Posicion(id, e)
            b.piso:SetText(como == 'oculto' and 'oculto' or b.otroPiso and ('piso ' .. pisoJefe) or '')
            -- El elegido y los de este piso, en dorado; los demás, en gris
            if colocando and aColocar and aColocar.e and aColocar.e == e then b.texto:SetTextColor(0, 1, 0)
            elseif e == elegido then b.texto:SetTextColor(1, 0.82, 0)
            elseif pisoJefe and not b.otroPiso then b.texto:SetTextColor(1, 1, 1)
            else b.texto:SetTextColor(0.6, 0.6, 0.6) end
            b:Show()
            y = y - 20
            for _, m in ipairs(e.miembros or {}) do
                nm = nm + 1
                local t = self.miembros[nm] or Mapa.Texto(hijo, 'GameFontHighlightSmall', 11)
                self.miembros[nm] = t
                t:ClearAllPoints()
                t:SetPoint('TOPLEFT', 44, y - 2)
                t:SetText(m[1])
                t:SetTextColor(0.75, 0.75, 0.75)
                t:Show()
                y = y - 16
            end
        end
        y = y - 22
        self.tamano:ClearAllPoints()
        self.tamano:SetPoint('TOPLEFT', 20, y)
        self.tamano:SetValue(TamanoJefes())
        self.tamano:Show()
        y = y - 24
        self:Alto(-y + 8)
    end
    return f
end

Mapa.RegistrarPestana({ 'jefes', 'Jefes', 'Interface\\Icons\\Achievement_Boss_LichKing', Crear = CrearLista })

-- Al mirar una mazmorra con jefes se abre su lista; al salir, vuelve a misiones
local automatico
local ultimo
local avisos = CreateFrame('Frame')
avisos:RegisterEvent('WORLD_MAP_UPDATE')
avisos:SetScript('OnEvent', function()
    if not (Mapa.panel and WorldMapFrame:IsShown()) then return end
    local id, piso = Mapa.MapaActual()
    local clave = id .. ':' .. (piso or 0)
    if clave == ultimo then return end
    local otroMapa = not ultimo or ultimo:match('^(%d+)') ~= tostring(id)
    ultimo = clave
    if Mapa.JefesDe(id) then
        if otroMapa and Mapa.modo == 'misiones' then automatico = true; Mapa.CambiarModo('jefes')
        elseif Mapa.modo == 'jefes' then Mapa.panel:Refrescar() end
    elseif automatico and Mapa.modo == 'jefes' then
        automatico = nil
        Mapa.CambiarModo('misiones')
    end
end)

-----------------------------------
-- Aprender dónde está cada jefe al matarlo

local porNPC
local function Indexar()
    porNPC = {}
    for id, datos in pairs(DF.Jefes or {}) do
        for _, e in ipairs(datos[3]) do
            if e.npc then porNPC[e.npc] = id end
            for _, m in ipairs(e.miembros or {}) do porNPC[m[2]] = id end
        end
    end
end

-- Dónde está un jefe que acaba de morir: el jugador está cerca
function Mapa.AprenderJefe(npc)
    if not porNPC then Indexar() end
    local mapa = porNPC[npc]
    local g = Aprendidos()
    if not (mapa and g) then return end
    local id, piso, x, y = Mapa.PosicionJugador()
    if id ~= mapa then return end
    -- Los miembros de un grupo se guardan con el número del grupo
    for _, e in ipairs(DF.Jefes[mapa][3]) do
        local es = e.npc == npc
        for _, m in ipairs(e.miembros or {}) do es = es or m[2] == npc end
        local clave = Clave(mapa, e)
        if es and not (g[clave] and g[clave].manual) then
            g[clave] = { mapa = id, piso = piso or 0,
                x = math.floor(x * 1000 + 0.5) / 1000, y = math.floor(y * 1000 + 0.5) / 1000 }
        end
    end
    if Mapa.RefrescarPuntos then Mapa.RefrescarPuntos() end
end

local muertes = CreateFrame('Frame')
muertes:RegisterEvent('COMBAT_LOG_EVENT_UNFILTERED')
muertes:SetScript('OnEvent', function(_, _, _, evento, _, _, _, destino)
    if evento ~= 'UNIT_DIED' or not destino then return end
    if not (IsInInstance and select(2, IsInInstance()) ~= 'none') then return end
    -- GUID de 3.3.5: 0xF13 (NPC) o 0xF15 (vehículo), y el número del NPC en 7-12
    local tipo = destino:sub(5, 5)
    if tipo ~= '3' and tipo ~= '5' then return end
    local npc = tonumber(destino:sub(7, 12), 16)
    if npc then Mapa.AprenderJefe(npc) end
end)
