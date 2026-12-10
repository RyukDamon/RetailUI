-- Medidor de combate (como Recount): daño hecho, sanación realizada,
-- interrupciones y disipaciones de cada miembro del grupo o banda.
--  * Guarda cada combate (o solo los de jefes) y un total de toda la sesión.
--  * Clic en un jugador: qué hechizos le dieron esos números.
--  * Se puede compartir en banda, grupo, decir o hermandad, y cambiar de tamaño.
local DF = LibStub('AceAddon-3.0'):GetAddon('DragonflightUI')

local Medidor = {}
DF.Medidor = Medidor

local PREDETERMINADO = { profile = {
    activado = true, visible = true, modo = 1, tramo = 'actual', soloJefes = false,
    ancho = 230, alto = 190, posicion = nil,
} }
local db

local MODOS = {
    { clave = 'dano', nombre = 'Daño hecho' },
    { clave = 'sana', nombre = 'Sanación' },
    { clave = 'inte', nombre = 'Interrupciones' },
    { clave = 'disi', nombre = 'Disipaciones' },
}
local MAX_COMBATES = 30

-----------------------------------
-- Datos

-- Un tramo: un combate o el total. modo -> jugador -> { total, hechizos = { nombre = valor } }
local function Tramo(nombre)
    return { nombre = nombre, hora = time(), inicio = GetTime(), dano = {}, sana = {}, inte = {}, disi = {}, enemigos = {} }
end

local total = Tramo('Total')
local actual          -- el combate en curso (nil si no hay)
local combates = {}   -- los guardados, el más nuevo primero
local clases = {}
Medidor.combates = combates
function Medidor.Total() return total end
function Medidor.Actual() return actual end

local GRUPO = 0x00000007     -- mío, de mi grupo o de mi banda
local AMISTOSO = 0x00000010
local MASCOTA = 0x00003000   -- mascota o guardián

-- Mascotas: GUID -> nombre del dueño
local duenos = {}
local function Mascotas()
    table.wipe(duenos)
    local function Una(mascota, dueno)
        local g = UnitGUID(mascota)
        if g then duenos[g] = UnitName(dueno) end
    end
    Una('pet', 'player')
    for i = 1, GetNumPartyMembers() do Una('partypet' .. i, 'party' .. i) end
    for i = 1, GetNumRaidMembers() do Una('raidpet' .. i, 'raid' .. i) end
end

local function Clase(nombre, guid)
    if clases[nombre] then return end
    if guid and GetPlayerInfoByGUID then
        local ok, _, clase = pcall(GetPlayerInfoByGUID, guid)
        if ok and clase then clases[nombre] = clase return end
    end
    if UnitClass then
        local _, clase = UnitClass(nombre)
        if clase then clases[nombre] = clase end
    end
end

local function Anotar(tramo, modo, nombre, hechizo, valor)
    local j = tramo[modo][nombre]
    if not j then
        j = { total = 0, hechizos = {} }
        tramo[modo][nombre] = j
    end
    j.total = j.total + valor
    j.hechizos[hechizo] = (j.hechizos[hechizo] or 0) + valor
end

-- Resta un combate del total (cuando no se guarda porque no era de jefe)
local function Restar(tramo)
    for _, m in ipairs(MODOS) do
        for nombre, j in pairs(tramo[m.clave]) do
            local t = total[m.clave][nombre]
            if t then
                t.total = t.total - j.total
                for h, v in pairs(j.hechizos) do
                    t.hechizos[h] = (t.hechizos[h] or 0) - v
                    if t.hechizos[h] <= 0 then t.hechizos[h] = nil end
                end
                if t.total <= 0 then total[m.clave][nombre] = nil end
            end
        end
    end
end

local function Empezar()
    if actual then return end
    actual = Tramo('Combate actual')
    Medidor.sucio = true
end

-- Jefe por el id de criatura (3.3.5: caracteres 9 a 12 del GUID)
local function JefeDe(guid)
    local base = DF.BaseBotin
    if not base or type(guid) ~= 'string' or #guid < 12 then return end
    local n = base.npc[tonumber(guid:sub(9, 12), 16) or 0]
    return n and base.jefes[n]
end

local function Terminar()
    if not actual then return end
    local c = actual
    actual = nil
    c.duracion = GetTime() - c.inicio
    local hay = next(c.dano) or next(c.sana) or next(c.inte) or next(c.disi)
    if not hay or (db.soloJefes and not c.jefe) then
        if hay then Restar(c) end
        Medidor.sucio = true
        return
    end
    -- Nombre: el jefe, o el enemigo que más daño recibió
    local nombre, mayor = c.jefe, 0
    if not nombre then
        for e, v in pairs(c.enemigos) do if v > mayor then nombre, mayor = e, v end end
    end
    c.nombre = nombre or 'Combate'
    c.enemigos = nil
    table.insert(combates, 1, c)
    while #combates > MAX_COMBATES do table.remove(combates) end
    Medidor.sucio = true
end
Medidor.Terminar = Terminar

local DANO = { SPELL_DAMAGE = true, SPELL_PERIODIC_DAMAGE = true, RANGE_DAMAGE = true, DAMAGE_SHIELD = true, DAMAGE_SPLIT = true }
local SANA = { SPELL_HEAL = true, SPELL_PERIODIC_HEAL = true }
local CUERPO = 'Cuerpo a cuerpo'

-- 3.3.5: hora, suceso, origen (guid, nombre, banderas), destino (guid, nombre, banderas), resto
function Medidor.Registro(_, suceso, origen, nombre, banderas, destino, nombreDestino, banderasDestino, a9, a10, a11, a12, a13)
    if not banderas then return end
    -- Un jefe pelea con el grupo: el combate lleva su nombre
    if actual and not actual.jefe then actual.jefe = JefeDe(destino) or JefeDe(origen) end
    if bit.band(banderas, GRUPO) == 0 then return end
    -- Lo que hace una mascota cuenta para su dueño (con el nombre de la mascota delante)
    local prefijo = ''
    if bit.band(banderas, MASCOTA) ~= 0 then
        prefijo = (nombre or '?') .. ': '
        nombre = duenos[origen]
        if not nombre then return end
        origen = nil
    end
    local modo, valor, hechizo
    -- Daño: igual que Recount, con el daño de más del golpe final (no se resta).
    -- Sanación: sin la sanación de más, también igual que Recount.
    if suceso == 'SWING_DAMAGE' then
        modo, valor, hechizo = 'dano', a9 or 0, CUERPO
    elseif DANO[suceso] then
        modo, valor, hechizo = 'dano', a12 or 0, a10
    elseif SANA[suceso] then
        modo, valor, hechizo = 'sana', (a12 or 0) - math.max(0, a13 or 0), a10
    elseif suceso == 'SPELL_INTERRUPT' then
        modo, valor, hechizo = 'inte', 1, a10
    elseif suceso == 'SPELL_DISPEL' or suceso == 'SPELL_STOLEN' then
        modo, valor, hechizo = 'disi', 1, a10
    else
        return
    end
    if not valor or valor <= 0 then return end
    if modo == 'dano' then
        -- El daño a aliados (por ejemplo, controlados por la mente) no cuenta
        if banderasDestino and bit.band(banderasDestino, AMISTOSO) ~= 0 then return end
        Empezar()
        if not actual.jefe then actual.jefe = JefeDe(destino) end
        if nombreDestino then actual.enemigos[nombreDestino] = (actual.enemigos[nombreDestino] or 0) + valor end
    end
    if not nombre then return end
    Clase(nombre, origen)
    hechizo = prefijo .. (hechizo or '?')
    if actual then Anotar(actual, modo, nombre, hechizo, valor) end
    Anotar(total, modo, nombre, hechizo, valor)
    Medidor.sucio = true
end

function Medidor.Reiniciar()
    total = Tramo('Total')
    actual = nil
    table.wipe(combates)
    Medidor.sucio = true
end

-- ¿Sigue alguien del grupo en combate?
local function GrupoEnCombate()
    if UnitAffectingCombat('player') then return true end
    for i = 1, GetNumRaidMembers() do if UnitAffectingCombat('raid' .. i) then return true end end
    for i = 1, GetNumPartyMembers() do if UnitAffectingCombat('party' .. i) then return true end end
    return false
end

-----------------------------------
-- Ventana

local ALTO_FILA = 18
local ventana
local elegido       -- combate guardado elegido en el menú (si no, se usa db.tramo)
local detalle       -- jugador cuyo detalle de hechizos se está viendo

local function Numero(n)
    if n >= 1000000 then return string.format('%.2f M', n / 1000000) end
    if n >= 10000 then return string.format('%.1f K', n / 1000) end
    return tostring(math.floor(n + 0.5))
end

local function Duracion(s)
    s = math.floor(s or 0)
    return string.format('%d:%02d', math.floor(s / 60), s % 60)
end

-- El tramo que se está mirando
local function Visto()
    if elegido then return elegido end
    if db.tramo == 'total' then return total end
    return actual or combates[1] or Tramo('Sin combates')
end
Medidor.Visto = Visto

local function NombreTramo(t)
    if t == total then return 'Total' end
    if t == actual then return 'Combate actual' end
    return t.nombre .. ' (' .. date('%H:%M', t.hora) .. ')'
end

-- Lo que se ve: jugadores, o los hechizos del jugador elegido
local function Lista()
    local modo = MODOS[db.modo] or MODOS[1]
    local datos = Visto()[modo.clave]
    local lista, suma = {}, 0
    if detalle then
        local j = datos[detalle]
        for h, v in pairs(j and j.hechizos or {}) do
            lista[#lista + 1] = { h, v }
            suma = suma + v
        end
    else
        for nombre, j in pairs(datos) do
            lista[#lista + 1] = { nombre, j.total }
            suma = suma + j.total
        end
    end
    table.sort(lista, function(a, b) return a[2] > b[2] end)
    return lista, suma
end
Medidor.Lista = Lista

local function Titulo()
    local modo = MODOS[db.modo] or MODOS[1]
    if detalle then return detalle .. ': ' .. modo.nombre end
    return modo.nombre .. ' - ' .. NombreTramo(Visto())
end

-- Lo que se envía al chat
function Medidor.Lineas()
    local lista, suma = Lista()
    if #lista == 0 then return {} end
    local lineas = { 'Retail UI - ' .. Titulo() .. ':' }
    for i, e in ipairs(lista) do
        if i > 10 then break end
        local pct = suma > 0 and e[2] * 100 / suma or 0
        lineas[#lineas + 1] = string.format('%d. %s  %s (%.0f%%)', i, e[1], Numero(e[2]), pct)
    end
    return lineas
end

local function Visibles()
    local alto = ventana:GetHeight()
    if type(alto) ~= 'number' then alto = db.alto or 190 end
    return math.max(1, math.floor((alto - 30) / (ALTO_FILA + 1)))
end

local function Refrescar()
    if not ventana or not ventana:IsShown() then return end
    ventana.titulo:SetText(Titulo())
    if detalle then ventana.atras:Show() else ventana.atras:Hide() end
    local lista, suma = Lista()
    local maximo = lista[1] and lista[1][2] or 1
    local visibles = Visibles()
    local desde = math.max(0, math.min(ventana.desde or 0, #lista - visibles))
    ventana.desde = desde
    local claseDetalle = detalle and clases[detalle]
    for i, f in ipairs(ventana.filas) do
        local e = i <= visibles and lista[desde + i]
        if e then
            local c = RAID_CLASS_COLORS[claseDetalle or clases[e[1]] or ''] or { r = 0.5, g = 0.5, b = 0.55 }
            f.clave = e[1]
            f:SetStatusBarColor(c.r, c.g, c.b, 0.85)
            f:SetMinMaxValues(0, maximo)
            f:SetValue(e[2])
            f.nombre:SetText((desde + i) .. '. ' .. e[1])
            local pct = suma > 0 and e[2] * 100 / suma or 0
            f.valor:SetText(Numero(e[2]) .. ' |cffbbbbbb(' .. string.format('%.0f', pct) .. '%)|r')
            f:Show()
        else
            f.clave = nil
            f:Hide()
        end
    end
    if lista[1] then ventana.vacio:Hide() else ventana.vacio:Show() end
end
Medidor.Refrescar = Refrescar

local function Colocar()
    for i, f in ipairs(ventana.filas) do
        f:ClearAllPoints()
        f:SetPoint('TOPLEFT', 6, -28 - (i - 1) * (ALTO_FILA + 1))
        f:SetPoint('RIGHT', -6, 0)
    end
end

-- Menú del título: qué medir, qué combate y si se guardan solo los jefes
local function Menu(ancla)
    local opciones = { { text = 'Qué medir', isTitle = true, notCheckable = true } }
    for i, m in ipairs(MODOS) do
        opciones[#opciones + 1] = { text = m.nombre, checked = db.modo == i, func = function()
            db.modo = i
            ventana.desde = 0
            Refrescar()
        end }
    end
    opciones[#opciones + 1] = { text = 'Combate', isTitle = true, notCheckable = true }
    opciones[#opciones + 1] = { text = 'Combate actual / último', checked = not elegido and db.tramo == 'actual', func = function()
        elegido, db.tramo, detalle = nil, 'actual', nil
        Refrescar()
    end }
    opciones[#opciones + 1] = { text = 'Total (toda la banda o sesión)', checked = not elegido and db.tramo == 'total', func = function()
        elegido, db.tramo, detalle = nil, 'total', nil
        Refrescar()
    end }
    for i, c in ipairs(combates) do
        if i > 20 then break end
        opciones[#opciones + 1] = {
            text = c.nombre .. '  |cff999999' .. date('%H:%M', c.hora) .. '  ' .. Duracion(c.duracion) .. '|r',
            checked = elegido == c,
            func = function()
                elegido, detalle = c, nil
                Refrescar()
            end,
        }
    end
    opciones[#opciones + 1] = { text = 'Opciones', isTitle = true, notCheckable = true }
    opciones[#opciones + 1] = { text = 'Guardar solo combates de jefes', checked = db.soloJefes, keepShownOnClick = true,
        func = function() db.soloJefes = not db.soloJefes end }
    opciones[#opciones + 1] = { text = 'Cerrar', notCheckable = true, func = function() end }
    ventana.menu = ventana.menu or CreateFrame('Frame', 'DFMedidorMenu', ventana, 'UIDropDownMenuTemplate')
    EasyMenu(opciones, ventana.menu, ancla, 0, 0, 'MENU')
end
Medidor.Menu = Menu

local function CrearVentana()
    local H = DF.Herramientas
    ventana = CreateFrame('Frame', 'DFMedidor', UIParent)
    ventana.desde = 0
    ventana:SetWidth(db.ancho or 230)
    ventana:SetHeight(db.alto or 190)
    -- Capa baja: el mapa y las ventanas del juego siempre quedan encima del medidor
    ventana:SetFrameStrata('LOW')
    ventana:SetClampedToScreen(true)
    ventana:EnableMouse(true)
    ventana:EnableMouseWheel(true)
    ventana:SetMovable(true)
    ventana:RegisterForDrag('LeftButton')
    -- Estilo Blizzard: fondo de diálogo y borde redondeado
    DF.Herramientas.Material(ventana)
    ventana:SetScript('OnDragStart', function(self) self:StartMoving() end)
    ventana:SetScript('OnDragStop', function(self)
        self:StopMovingOrSizing()
        local punto, _, relativo, x, y = self:GetPoint(1)
        db.posicion = { punto, relativo, x, y }
    end)
    ventana:SetScript('OnMouseWheel', function(self, d)
        self.desde = math.max(0, (self.desde or 0) - d)
        Refrescar()
    end)
    -- Clic derecho en la ventana: volver de los hechizos a los jugadores
    ventana:SetScript('OnMouseUp', function(_, boton)
        if boton == 'RightButton' and detalle then detalle = nil; Refrescar() end
    end)

    -- Título: abre el menú
    local cabeza = CreateFrame('Button', nil, ventana)
    cabeza:SetPoint('TOPLEFT', 6, -6)
    cabeza:SetPoint('TOPRIGHT', -84, -6)
    cabeza:SetHeight(18)
    cabeza:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    cabeza:RegisterForDrag('LeftButton')
    cabeza:SetScript('OnDragStart', function() ventana:StartMoving() end)
    cabeza:SetScript('OnDragStop', function() ventana:GetScript('OnDragStop')(ventana) end)
    cabeza:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
    ventana.titulo = cabeza:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    ventana.titulo:SetPoint('LEFT', 18, 0)
    ventana.titulo:SetPoint('RIGHT', 0, 0)
    ventana.titulo:SetJustifyH('LEFT')
    local flecha = cabeza:CreateTexture(nil, 'ARTWORK')
    flecha:SetWidth(16)
    flecha:SetHeight(16)
    flecha:SetPoint('LEFT', 0, 0)
    flecha:SetTexture('Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up')
    ventana.cabeza = cabeza
    cabeza:SetScript('OnClick', function(self) Menu(self) end)
    cabeza:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_TOP')
        GameTooltip:SetText('Medidor', 1, 0.82, 0)
        GameTooltip:AddLine('Clic: elegir qué medir y qué combate ver', 1, 1, 1)
        GameTooltip:AddLine('Clic en un jugador: sus hechizos', 1, 1, 1)
        GameTooltip:AddLine('Clic derecho: volver a los jugadores', 1, 1, 1)
        GameTooltip:Show()
    end)
    cabeza:SetScript('OnLeave', function() GameTooltip:Hide() end)

    local cerrar = CreateFrame('Button', nil, ventana, 'UIPanelCloseButton')
    cerrar:SetWidth(24)
    cerrar:SetHeight(24)
    cerrar:SetPoint('TOPRIGHT', -1, -1)
    cerrar:SetScript('OnClick', function()
        db.visible = false
        ventana:Hide()
    end)
    local borrar = H.Boton(ventana, 'Interface\\Buttons\\UI-GroupLoot-Pass-Up', 'Reiniciar los datos', function()
        StaticPopup_Show('DF_REINICIAR_MEDIDOR')
    end)
    borrar:SetPoint('RIGHT', cerrar, 'LEFT', 0, 0)
    local compartir = H.Boton(ventana, 'Interface\\GossipFrame\\GossipGossipIcon', 'Compartir en el chat', function(self)
        H.MenuCompartir(self, Medidor.Lineas)
    end)
    compartir:SetPoint('RIGHT', borrar, 'LEFT', -2, 0)
    ventana.compartir = compartir
    ventana.atras = H.Boton(ventana, 'Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up', 'Volver a los jugadores', function()
        detalle = nil
        Refrescar()
    end)
    ventana.atras:SetPoint('RIGHT', compartir, 'LEFT', -2, 0)

    ventana.filas = {}
    for i = 1, 45 do
        local f = CreateFrame('StatusBar', nil, ventana)
        f:SetHeight(ALTO_FILA)
        f:SetStatusBarTexture('Interface\\TargetingFrame\\UI-StatusBar')
        f:EnableMouse(true)
        f.fondo = f:CreateTexture(nil, 'BACKGROUND')
        f.fondo:SetAllPoints()
        f.fondo:SetTexture(0, 0, 0, 0.4)
        f.nombre = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
        f.nombre:SetPoint('LEFT', 4, 0)
        f.nombre:SetPoint('RIGHT', -80, 0)
        f.nombre:SetJustifyH('LEFT')
        f.valor = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
        f.valor:SetPoint('RIGHT', -4, 0)
        -- Clic en un jugador: sus hechizos; clic derecho: volver
        f:SetScript('OnMouseUp', function(self, boton)
            if boton == 'RightButton' then
                detalle = nil
            elseif not detalle and self.clave then
                detalle = self.clave
                ventana.desde = 0
            end
            Refrescar()
        end)
        f:Hide()
        ventana.filas[i] = f
    end
    ventana.vacio = ventana:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
    ventana.vacio:SetPoint('CENTER', 0, -8)
    ventana.vacio:SetText('Sin datos todavía')
    Colocar()

    H.Agarre(ventana, 160, 80, function() Refrescar() end, function(self)
        db.ancho, db.alto = math.floor(self:GetWidth() + 0.5), math.floor(self:GetHeight() + 0.5)
        local punto, _, relativo, x, y = self:GetPoint(1)
        db.posicion = { punto, relativo, x, y }
    end)

    ventana:ClearAllPoints()
    local p = db.posicion
    if p then ventana:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else ventana:SetPoint('BOTTOMRIGHT', UIParent, 'BOTTOMRIGHT', -260, 200) end
    ventana:SetScript('OnShow', Refrescar)
    -- Se redibuja como mucho dos veces por segundo
    local espera = 0
    ventana:SetScript('OnUpdate', function(_, dt)
        espera = espera + dt
        if espera < 0.5 then return end
        espera = 0
        if Medidor.sucio then
            Medidor.sucio = false
            Refrescar()
        end
    end)
    ventana:Hide()
end

StaticPopupDialogs['DF_REINICIAR_MEDIDOR'] = {
    text = '¿Borrar todos los datos del medidor?',
    button1 = 'Borrar', button2 = 'Cancelar',
    OnAccept = function()
        Medidor.Reiniciar()
        elegido, detalle = nil, nil
        Refrescar()
    end,
    timeout = 0, whileDead = 1, hideOnEscape = 1,
}

-- Para elegir desde fuera (y en las pruebas)
function Medidor.Ver(jugador) detalle = jugador; Refrescar() end
function Medidor.Elegir(c) elegido = c; Refrescar() end

-----------------------------------
-- Arranque

local function Iniciar()
    if db or not DF.db then return db end
    db = DF.db:RegisterNamespace('Medidor', PREDETERMINADO).profile
    return db
end

function Medidor.Ajustes() return Iniciar() end

function Medidor.Mostrar(si)
    if not Iniciar() or not db.activado then return end
    if not ventana then CrearVentana() end
    db.visible = si
    if si then ventana:Show() else ventana:Hide() end
end

function Medidor.Cambiar(campo, valor)
    if not Iniciar() then return end
    db[campo] = valor
    if campo == 'activado' then
        Medidor.Mostrar(valor and db.visible)
    else
        Refrescar()
    end
end

SLASH_DFMEDIDOR1 = '/medidor'
SlashCmdList['DFMEDIDOR'] = function(texto)
    if not Iniciar() then return end
    if texto == 'reiniciar' then
        Medidor.Reiniciar()
        elegido, detalle = nil, nil
        Refrescar()
        return
    end
    if not db.activado then db.activado = true end
    Medidor.Mostrar(not (ventana and ventana:IsShown()))
end

local eventos = CreateFrame('Frame')
eventos:RegisterEvent('PLAYER_LOGIN')
eventos:RegisterEvent('COMBAT_LOG_EVENT_UNFILTERED')
eventos:RegisterEvent('PLAYER_REGEN_DISABLED')
eventos:RegisterEvent('UNIT_PET')
eventos:RegisterEvent('PARTY_MEMBERS_CHANGED')
eventos:RegisterEvent('RAID_ROSTER_UPDATE')
eventos:SetScript('OnEvent', function(_, evento, ...)
    if evento == 'COMBAT_LOG_EVENT_UNFILTERED' then
        if db and db.activado then Medidor.Registro(...) end
    elseif evento == 'PLAYER_LOGIN' then
        if not Iniciar() then return end
        Mascotas()
        if db.activado and db.visible then Medidor.Mostrar(true) end
    elseif evento == 'PLAYER_REGEN_DISABLED' then
        if db and db.activado then Empezar() end
    else
        Mascotas()
    end
end)

-- El combate termina cuando nadie del grupo sigue peleando (revisa cada segundo)
local espera, quietos = 0, 0
eventos:SetScript('OnUpdate', function(_, dt)
    espera = espera + dt
    if espera < 1 then return end
    espera = 0
    if not actual then return end
    if GrupoEnCombate() then
        quietos = 0
    else
        quietos = quietos + 1
        if quietos >= 2 then
            quietos = 0
            Terminar()
        end
    end
end)
