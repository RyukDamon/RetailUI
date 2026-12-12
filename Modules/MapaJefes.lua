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

-- Posición de una entrada: la colocada o aprendida gana a la de los datos
local function Posicion(id, e)
    local g = Aprendidos()
    local a = g and g[Clave(id, e)]
    if a and a.mapa == id then return a.x, a.y, a.piso, a.manual and 'manual' or 'muerte' end
    if e.x then return e.x, e.y, e.piso or 0 end
end
Mapa.PosicionJefe = Posicion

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
    GameTooltip:AddLine('Clic: ver en la lista de jefes', 0, 1, 0)
    GameTooltip:Show()
end

local function Clic(_, p, boton)
    if boton == 'LeftButton' then Mapa.ElegirJefe(p.mapa, p.entrada) end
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
                    entrada = e, mapa = id, aprendido = aprendido, Tooltip = Tooltip, Clic = Clic }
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

local colocando, aColocar -- modo activo y entrada elegida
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

function Mapa.QuitarJefe(id, e)
    local g = Aprendidos()
    if g then g[Clave(id, e)] = nil end
    Refrescar()
end

Mapa.AlClicMapa(function(x, y)
    if not (colocando and aColocar) then return end
    local id, piso = Mapa.MapaActual()
    if id ~= aColocar.mapa then return end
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
            GameTooltip:AddLine('Clic derecho: quitar lo colocado', 0, 1, 0)
        elseif self.otroPiso then GameTooltip:AddLine('Clic: ir a su piso del mapa', 0, 1, 0) end
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function(self) Resaltar(self.entrada, false); GameTooltip:Hide() end)
    b:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    b:SetScript('OnClick', function(self, boton)
        if colocando then
            if boton == 'RightButton' then
                Mapa.QuitarJefe(self.mapa, self.entrada)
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
        GameTooltip:AddLine('Elige un jefe de la lista y pulsa en el mapa donde está. Se pasa solo al siguiente. Clic derecho en un jefe quita lo colocado.', nil, nil, nil, true)
        GameTooltip:Show()
    end)
    boton:SetScript('OnLeave', function() GameTooltip:Hide() end)
    f.colocar = boton
    f.ayuda = Mapa.Texto(hijo, 'GameFontGreenSmall', 11)
    f.ayuda:SetWidth(FILA - 16)
    f.ficha = CrearFicha(f, hijo)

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
            self.info:Hide(); self.colocar:Hide(); self.ayuda:Hide(); self.ficha:Hide(); self.vacio:Show(); self:Alto(40)
            return
        end
        -- Ficha del jefe elegido (si es de este mapa)
        local enMapa = false
        for _, e in ipairs(datos[3]) do enMapa = enMapa or e == elegido end
        if detalle and enMapa and not colocando then
            self.vacio:Hide(); self.info:Hide(); self.colocar:Hide(); self.ayuda:Hide()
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
        local y, nm = -26, 0
        if colocando then
            self.ayuda:ClearAllPoints()
            self.ayuda:SetPoint('TOPLEFT', 8, y)
            self.ayuda:SetText(aColocar and ('Pulsa en el mapa donde está: ' .. aColocar.e.nombre)
                or 'Elige un jefe de la lista.')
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
            b.piso:SetText(b.otroPiso and ('piso ' .. pisoJefe) or '')
            -- El elegido y los de este piso, en dorado; los demás, en gris
            if colocando and aColocar and aColocar.e == e then b.texto:SetTextColor(0, 1, 0)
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
