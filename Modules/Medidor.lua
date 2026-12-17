-- Medidor de combate (como Recount): daño hecho, sanación realizada,
-- interrupciones y disipaciones de cada miembro del grupo o banda.
--  * Guarda cada combate (o solo los de jefes) y un total de toda la sesión.
--  * Clic en un jugador: qué hechizos le dieron esos números.
--  * Se puede compartir en banda, grupo, decir o hermandad, y cambiar de tamaño.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Medidor = {}
DF.Medidor = Medidor

local PREDETERMINADO = { profile = {
    activado = true, visible = true, modo = 1, tramo = 'actual', soloJefes = false,
    ancho = 230, alto = 190, posicion = nil,
}, char = { combates = {} } }
local db

local MODOS = {
    { clave = 'dano', nombre = 'Daño hecho' },
    { clave = 'sana', nombre = 'Sanación' },
    { clave = 'inte', nombre = 'Interrupciones' },
    { clave = 'disi', nombre = 'Disipaciones' },
    { clave = 'reci', nombre = 'Daño recibido' },
    { clave = 'muer', nombre = 'Muertes' },
}
Medidor.MODOS = MODOS
local MAX_COMBATES = 30

-----------------------------------
-- Datos

-- Un tramo: un combate o el total. modo -> jugador -> { total, hechizos = { nombre = valor } }
local function Tramo(nombre)
    return { nombre = nombre, hora = time(), inicio = GetTime(), dano = {}, sana = {}, inte = {}, disi = {},
        reci = {}, muer = {}, enemigos = {}, caidos = {} }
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
    tramo[modo] = tramo[modo] or {}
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
        for nombre, j in pairs(tramo[m.clave] or {}) do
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

local CUERPO = 'Cuerpo a cuerpo'

-- Iconos de hechizos: nombre (con el de la mascota delante si lo tiene) -> id del hechizo
local ids = {}
Medidor.ids = ids
local function Icono(hechizo)
    if hechizo == CUERPO or (hechizo and hechizo:find(': ' .. CUERPO, 1, true)) then
        return 'Interface\\Icons\\INV_Sword_04'
    end
    if not GetSpellInfo or not hechizo then return end
    local solo = hechizo:gsub('^.-: ', '')
    local id = ids[hechizo] or ids[solo]
    local icono = id and select(3, GetSpellInfo(id))
    -- Sin id guardado: por el nombre (solo sirve con hechizos de tu libro)
    icono = icono or select(3, GetSpellInfo(solo))
    -- Si tampoco, se busca entre todos los hechizos del juego poco a poco
    if not icono and Medidor.BuscarIcono then Medidor.BuscarIcono(solo) end
    return icono
end
Medidor.Icono = Icono
local function TextoIcono(icono)
    return icono and ('|T' .. icono .. ':14:14:0:0:64:64:5:59:5:59|t ') or ''
end


-- Especialización por talentos: nombre -> { arbol, icono, nombre, clase }
-- La tuya se lee directo; la de los demás se pide con NotifyInspect fuera de combate,
-- de a uno, solo si están cerca y sin tocar tu ventana de inspección.
local especs = {}
Medidor.especs = especs
-- Rol de cada árbol (1, 2, 3); nil: depende (druida feral, caballero de la muerte)
local ROL_ARBOL = {
    WARRIOR = { 'DAMAGER', 'DAMAGER', 'TANK' }, PALADIN = { 'HEALER', 'TANK', 'DAMAGER' },
    PRIEST = { 'HEALER', 'HEALER', 'DAMAGER' }, SHAMAN = { 'DAMAGER', 'DAMAGER', 'HEALER' },
    DRUID = { 'DAMAGER', nil, 'HEALER' }, DEATHKNIGHT = {},
    MAGE = { 'DAMAGER', 'DAMAGER', 'DAMAGER' }, WARLOCK = { 'DAMAGER', 'DAMAGER', 'DAMAGER' },
    HUNTER = { 'DAMAGER', 'DAMAGER', 'DAMAGER' }, ROGUE = { 'DAMAGER', 'DAMAGER', 'DAMAGER' },
}
local function LeerTalentos(inspeccion)
    if not GetTalentTabInfo then return end
    local mejor, puntosMejor, icono, nombre = nil, 0, nil, nil
    for i = 1, (GetNumTalentTabs and GetNumTalentTabs(inspeccion) or 3) do
        local n, ic, puntos = GetTalentTabInfo(i, inspeccion)
        if (puntos or 0) > puntosMejor then mejor, puntosMejor, icono, nombre = i, puntos, ic, n end
    end
    if mejor then return { arbol = mejor, icono = icono, nombre = nombre } end
end
local function Guardar(nombre, unidad, e)
    if not nombre or not e then return end
    local _, clase = UnitClass(unidad)
    e.clase = clase
    especs[nombre] = e
    clases[nombre] = clases[nombre] or clase
    Medidor.sucio = true
end
function Medidor.Propia()
    if not UnitName then return end
    Guardar(UnitName('player'), 'player', LeerTalentos(false))
end
local function RolDeEspec(e)
    local t = e and ROL_ARBOL[e.clase or '']
    return t and t[e.arbol]
end
Medidor.RolDeEspec = RolDeEspec

local pedidoEspec        -- { nombre, unidad, momento }
local revisados = {}     -- nombre -> momento de la última inspección
local function Unidades()
    local lista = {}
    local n = GetNumRaidMembers()
    if n > 0 then
        for i = 1, n do lista[#lista + 1] = 'raid' .. i end
    else
        for i = 1, GetNumPartyMembers() do lista[#lista + 1] = 'party' .. i end
    end
    return lista
end
-- Pide el siguiente que falte (llamado cada pocos segundos)
function Medidor.PedirEspec()
    if pedidoEspec and GetTime() - pedidoEspec.momento < 4 then return end
    pedidoEspec = nil
    if UnitAffectingCombat('player') or not NotifyInspect then return end
    if InspectFrame and InspectFrame:IsShown() then return end
    if DF.Inspeccion and DF.Inspeccion.Ocupada() then return end
    for _, u in ipairs(Unidades()) do
        local nombre = UnitName(u)
        if nombre and not UnitIsUnit(u, 'player') and UnitIsConnected(u) and not especs[nombre]
            and GetTime() - (revisados[nombre] or -999) > 60 and CanInspect(u) and CheckInteractDistance(u, 1) then
            revisados[nombre] = GetTime()
            pedidoEspec = { nombre = nombre, unidad = u, momento = GetTime() }
            NotifyInspect(u)
            return
        end
    end
end
function Medidor.LlegoEspec()
    local p = pedidoEspec
    if not p then return end
    pedidoEspec = nil
    -- Con la inspección abierta, lo que llega es del inspeccionado: se pedirá de nuevo
    if DF.Inspeccion and DF.Inspeccion.Ocupada() then revisados[p.nombre] = nil return end
    if UnitName(p.unidad) ~= p.nombre then return end
    Guardar(p.nombre, p.unidad, LeerTalentos(true))
    if Medidor.RefrescarHistorial then Medidor.RefrescarHistorial() end
end
local function EspecDe(t, nombre)
    return (t and t.especs and t.especs[nombre]) or especs[nombre]
end
Medidor.EspecDe = EspecDe

-- Roles: el que eligió en el buscador de grupos; si no, se deduce del combate
-- (más sanación que daño: sanador; la clase que puede tanquear y recibió más daño: tanque)
local ROL_TEXTO = {
    TANK = '|TInterface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES:14:14:0:0:64:64:0:19:22:41|t ',
    HEALER = '|TInterface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES:14:14:0:0:64:64:20:39:1:20|t ',
    DAMAGER = '|TInterface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES:14:14:0:0:64:64:20:39:22:41|t ',
}
Medidor.ROL_TEXTO = ROL_TEXTO
local PUEDE_TANQUEAR = { WARRIOR = true, PALADIN = true, DEATHKNIGHT = true, DRUID = true }
local function Asignado(nombre)
    if not UnitGroupRolesAssigned then return end
    local ok, tanque, sanador, dano = pcall(UnitGroupRolesAssigned, nombre)
    if not ok then return end
    -- Algunos servidores lo devuelven como texto ('TANK', 'HEALER', 'DAMAGER', 'NONE')
    if type(tanque) == 'string' then return (tanque == 'TANK' or tanque == 'HEALER' or tanque == 'DAMAGER') and tanque or nil end
    if tanque == true then return 'TANK' elseif sanador == true then return 'HEALER' elseif dano == true then return 'DAMAGER' end
end
local function Roles(t)
    if t.roles then return t.roles end
    local roles, todos = {}, {}
    for _, clave in ipairs({ 'dano', 'sana', 'reci' }) do
        for nombre in pairs(t[clave] or {}) do todos[nombre] = true end
    end
    local function Valor(clave, nombre) local j = (t[clave] or {})[nombre]; return j and j.total or 0 end
    local tanque, maximo = nil, 0
    for nombre in pairs(todos) do
        local r = Valor('reci', nombre)
        local fijo = RolDeEspec(EspecDe(t, nombre))
        if PUEDE_TANQUEAR[clases[nombre] or ''] and (fijo == nil or fijo == 'TANK') and r > maximo and Valor('sana', nombre) <= Valor('dano', nombre) then
            tanque, maximo = nombre, r
        end
    end
    for nombre in pairs(todos) do
        roles[nombre] = RolDeEspec(EspecDe(t, nombre)) or Asignado(nombre)
            or (Valor('sana', nombre) > Valor('dano', nombre) and 'HEALER')
            or (nombre == tanque and 'TANK') or 'DAMAGER'
    end
    return roles
end
Medidor.Roles = Roles

-- Marca de un jugador: icono de su especialización (o, si no se sabe, el de su rol)
local function MarcaJugador(t, nombre, roles)
    local e = EspecDe(t, nombre)
    if e and e.icono then return TextoIcono(e.icono) end
    return ROL_TEXTO[roles[nombre]] or ''
end

-- Suma un trozo de combate a otro (por ejemplo, el final de un jefe que se cortó en dos)
local UNIR_SEGUNDOS = 15
local function Unir(a, b)
    for _, m in ipairs(MODOS) do
        for nombre, j in pairs(b[m.clave] or {}) do
            a[m.clave] = a[m.clave] or {}
            local t = a[m.clave][nombre]
            if not t then
                t = { total = 0, hechizos = {} }
                a[m.clave][nombre] = t
            end
            t.total = t.total + j.total
            for h, v in pairs(j.hechizos) do t.hechizos[h] = (t.hechizos[h] or 0) + v end
        end
    end
    for _, clave in ipairs({ 'enemigos', 'caidos' }) do
        a[clave] = a[clave] or {}
        for nombre, v in pairs(b[clave] or {}) do a[clave][nombre] = (a[clave][nombre] or 0) + v end
    end
    a.duracion = (a.duracion or 0) + (b.duracion or 0)
    a.fin = b.fin
    a.jefe = a.jefe or b.jefe
    a.jefeMuerto = a.jefeMuerto or b.jefeMuerto
    a.victoria = a.victoria or b.victoria
    a.especs = a.especs or {}
    for nombre, e in pairs(b.especs or {}) do a.especs[nombre] = a.especs[nombre] or e end
    a.roles = nil
    a.roles = Roles(a)
end

-- ¿Es la continuación del combate anterior? Empezó pocos segundos después,
-- contra el mismo jefe o enemigo, y el anterior no había terminado con victoria
-- (o es la cola del mismo jefe: golpes al cadáver, efectos periódicos)
local function Continuacion(anterior, c)
    if not anterior or not anterior.fin or (c.hora - anterior.fin) > UNIR_SEGUNDOS then return false end
    local mismo = (c.jefe and c.jefe == anterior.jefe) or c.nombre == anterior.nombre
    if not mismo then return false end
    return not anterior.victoria or (c.jefe ~= nil and (c.duracion or 0) < 10)
end

local function Terminar()
    if not actual then return end
    local c = actual
    actual = nil
    c.duracion = GetTime() - c.inicio
    local hay = next(c.dano) or next(c.sana) or next(c.inte) or next(c.disi) or next(c.reci) or next(c.muer)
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
    c.zona = GetRealZoneText and GetRealZoneText() or nil
    c.fin = time()
    c.especs = {}
    for _, clave in ipairs({ 'dano', 'sana', 'reci' }) do
        for nombre in pairs(c[clave] or {}) do c.especs[nombre] = c.especs[nombre] or especs[nombre] end
    end
    c.roles = Roles(c)
    -- Victoria: el jefe murió (se reconoce por su GUID), o cayó el enemigo principal
    c.victoria = c.jefeMuerto or (c.caidos[c.nombre] or 0) > 0
    if Continuacion(combates[1], c) then
        Unir(combates[1], c)
        Medidor.sucio = true
        if Medidor.RefrescarHistorial then Medidor.RefrescarHistorial() end
        return
    end
    table.insert(combates, 1, c)
    while #combates > MAX_COMBATES do table.remove(combates) end
    Medidor.sucio = true
    if Medidor.RefrescarHistorial then Medidor.RefrescarHistorial() end
end
Medidor.Terminar = Terminar

local DANO = { SPELL_DAMAGE = true, SPELL_PERIODIC_DAMAGE = true, RANGE_DAMAGE = true, DAMAGE_SHIELD = true, DAMAGE_SPLIT = true }
local SANA = { SPELL_HEAL = true, SPELL_PERIODIC_HEAL = true }

-- 3.3.5: hora, suceso, origen (guid, nombre, banderas), destino (guid, nombre, banderas), resto
local ultimoGolpe = {} -- jugador -> lo último que le pegó (para saber de qué murió)

function Medidor.Registro(_, suceso, origen, nombre, banderas, destino, nombreDestino, banderasDestino, a9, a10, a11, a12, a13)
    -- Un jefe pelea con el grupo: el combate lleva su nombre
    if actual and not actual.jefe then actual.jefe = JefeDe(destino) or JefeDe(origen) end
    -- Lo que recibe el grupo (sin mascotas) y sus muertes
    if banderasDestino and nombreDestino and bit.band(banderasDestino, GRUPO) ~= 0 and bit.band(banderasDestino, MASCOTA) == 0 then
        local cantidad, golpe
        if suceso == 'SWING_DAMAGE' then
            cantidad, golpe = a9, CUERPO
        elseif DANO[suceso] then
            cantidad, golpe = a12, a10
        elseif suceso == 'ENVIRONMENTAL_DAMAGE' then
            cantidad, golpe = a10, 'Entorno'
        end
        local amigo = banderas and bit.band(banderas, AMISTOSO) ~= 0
        if cantidad and cantidad > 0 and not amigo then
            -- Una caída o el entorno no empiezan un combate por sí solos
            if nombre then Empezar() end
            local de = nombre or 'Entorno'
            ultimoGolpe[nombreDestino] = (golpe or '?') .. ' (' .. de .. ')'
            Clase(nombreDestino, destino)
            if actual then Anotar(actual, 'reci', nombreDestino, de, cantidad) end
            Anotar(total, 'reci', nombreDestino, de, cantidad)
            Medidor.sucio = true
        elseif suceso == 'UNIT_DIED' then
            local causa = ultimoGolpe[nombreDestino] or 'Desconocido'
            ultimoGolpe[nombreDestino] = nil
            Clase(nombreDestino, destino)
            if actual then Anotar(actual, 'muer', nombreDestino, causa, 1) end
            Anotar(total, 'muer', nombreDestino, causa, 1)
            Medidor.sucio = true
        end
    end
    -- Enemigos que cayeron en este combate
    if suceso == 'UNIT_DIED' and actual and nombreDestino and banderasDestino and bit.band(banderasDestino, AMISTOSO) == 0
        and bit.band(banderasDestino, GRUPO) == 0 then
        actual.caidos = actual.caidos or {}
        actual.caidos[nombreDestino] = (actual.caidos[nombreDestino] or 0) + 1
        if JefeDe(destino) then actual.jefeMuerto = true end
    end
    -- El jefe murió justo después de darse por terminado el combate
    if suceso == 'UNIT_DIED' and not actual and combates[1] and JefeDe(destino)
        and JefeDe(destino) == combates[1].jefe and combates[1].fin and time() - combates[1].fin <= UNIR_SEGUNDOS then
        combates[1].victoria, combates[1].jefeMuerto = true, true
        Medidor.sucio = true
    end
    if not banderas then return end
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
    if suceso ~= 'SWING_DAMAGE' and type(a9) == 'number' and not ids[hechizo] then ids[hechizo] = a9 end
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
local Iniciar -- se define en el arranque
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
    local datos = Visto()[modo.clave] or {}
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
    if ventana.libro then if detalle then ventana.libro:Hide() else ventana.libro:Show() end end
    local lista, suma = Lista()
    local maximo = lista[1] and lista[1][2] or 1
    local visibles = Visibles()
    local desde = math.max(0, math.min(ventana.desde or 0, #lista - visibles))
    ventana.desde = desde
    local claseDetalle = detalle and clases[detalle]
    local modo = MODOS[db.modo] or MODOS[1]
    local roles = Roles(Visto())
    for i, f in ipairs(ventana.filas) do
        local e = i <= visibles and lista[desde + i]
        if e then
            local c = RAID_CLASS_COLORS[claseDetalle or clases[e[1]] or ''] or { r = 0.5, g = 0.5, b = 0.55 }
            f.clave = e[1]
            f:SetStatusBarColor(c.r, c.g, c.b, 0.85)
            f:SetMinMaxValues(0, maximo)
            f:SetValue(e[2])
            local marca
            if detalle then
                marca = (modo.clave ~= 'reci' and modo.clave ~= 'muer') and TextoIcono(Icono(e[1])) or ''
            else
                marca = MarcaJugador(Visto(), e[1], roles)
            end
            f.nombre:SetText((desde + i) .. '. ' .. marca .. e[1])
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
    opciones[#opciones + 1] = { text = 'Historial de batallas...', notCheckable = true, func = function() Medidor.Historial(true) end }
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
    cabeza:SetPoint('TOPRIGHT', -104, -6)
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
    local libro = H.Boton(ventana, 'Interface\\Buttons\\UI-GuildButton-PublicNote-Up', 'Historial de batallas', function()
        Medidor.Historial()
    end)
    libro:SetPoint('RIGHT', compartir, 'LEFT', -2, 0)
    ventana.libro = libro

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
-- Historial de batallas: la lista de combates guardados (contra quién, dónde,
-- cuánto duró y los totales) y, al elegir uno, el detalle de cada medida.

local historial
local ALTO_BATALLA = 34
local PESTANAS = {
    { clave = 'dano', nombre = 'Daño', porSegundo = true },
    { clave = 'sana', nombre = 'Sanación', porSegundo = true },
    { clave = 'reci', nombre = 'Recibido', porSegundo = true },
    { clave = 'inte', nombre = 'Interrupciones' },
    { clave = 'disi', nombre = 'Disipaciones' },
    { clave = 'muer', nombre = 'Muertes' },
    { clave = 'enemigos', nombre = 'Enemigos' },
}
Medidor.PESTANAS = PESTANAS

local function Suma(c, clave)
    local n = 0
    for _, j in pairs(c[clave] or {}) do n = n + (type(j) == 'table' and j.total or j) end
    return n
end
Medidor.Suma = Suma

-- Combates que se muestran (todos, o solo los de jefes)
local function Batallas()
    local lista = {}
    for _, c in ipairs(combates) do
        if not historial.soloJefes or c.jefe then lista[#lista + 1] = c end
    end
    return lista
end

-- Filas del detalle: jugadores, hechizos de un jugador, o enemigos
local function ListaDetalle(c, clave, jugador)
    local lista, suma = {}, 0
    if clave == 'enemigos' then
        for nombre, v in pairs(c.enemigos or {}) do
            local caidos = c.caidos and c.caidos[nombre]
            lista[#lista + 1] = { nombre, v, caidos and caidos > 1 and (nombre .. ' x' .. caidos) or nombre }
            suma = suma + v
        end
    elseif jugador then
        local j = (c[clave] or {})[jugador]
        for h, v in pairs(j and j.hechizos or {}) do
            lista[#lista + 1] = { h, v }
            suma = suma + v
        end
    else
        for nombre, j in pairs(c[clave] or {}) do
            lista[#lista + 1] = { nombre, j.total }
            suma = suma + j.total
        end
    end
    table.sort(lista, function(a, b) return a[2] > b[2] end)
    return lista, suma
end
Medidor.ListaDetalle = ListaDetalle

local function Resumen(c)
    local d = math.max(1, c.duracion or 1)
    return string.format('Daño: |cffffffff%s|r (%s/s)   Sanación: |cffffffff%s|r (%s/s)   Recibido: |cffffffff%s|r\nInterrupciones: |cffffffff%d|r   Disipaciones: |cffffffff%d|r   Muertes: |cffffffff%d|r',
        Numero(Suma(c, 'dano')), Numero(Suma(c, 'dano') / d), Numero(Suma(c, 'sana')), Numero(Suma(c, 'sana') / d),
        Numero(Suma(c, 'reci')), Suma(c, 'inte'), Suma(c, 'disi'), Suma(c, 'muer'))
end
Medidor.Resumen = Resumen

-- Texto para compartir la batalla elegida en el chat
local function LineasBatalla()
    local h = historial
    local c = h and h.elegida
    if not c then return {} end
    local p = PESTANAS[h.pestana]
    local lista = ListaDetalle(c, p.clave, h.jugador)
    local lineas = { string.format('Retail UI - %s (%s, %s) - %s%s:', c.nombre, date('%d/%m %H:%M', c.hora), Duracion(c.duracion),
        h.jugador and (h.jugador .. ': ') or '', p.nombre) }
    for i, e in ipairs(lista) do
        if i > 10 then break end
        lineas[#lineas + 1] = string.format('%d. %s  %s', i, e[3] or e[1], Numero(e[2]))
    end
    return lineas
end
Medidor.LineasBatalla = LineasBatalla

local RefrescarHistorial

local function RefrescarDetalle()
    local h = historial
    local c = h.elegida
    if not c then
        h.cabeza:SetText('Elige una batalla de la lista')
        h.resumen:SetText('')
        for _, f in ipairs(h.barras) do f:Hide() end
        h.atras:Hide()
        return
    end
    h.cabeza:SetText((c.victoria and '|TInterface\\RaidFrame\\ReadyCheck-Ready:14|t ' or '') .. c.nombre .. (c.jefe and '  |cffffd100(jefe)|r' or ''))
    h.resumen:SetText(Resumen(c))
    local p = PESTANAS[h.pestana]
    if h.jugador then h.atras:Show() else h.atras:Hide() end
    local lista, suma = ListaDetalle(c, p.clave, h.jugador)
    local maximo = lista[1] and lista[1][2] or 1
    local d = math.max(1, c.duracion or 1)
    local alto = h.detalle:GetHeight()
    if type(alto) ~= 'number' then alto = 300 end
    local visibles = math.max(1, math.min(#h.barras, math.floor((alto - 8) / (ALTO_FILA + 1))))
    local desde = math.max(0, math.min(h.desdeDetalle or 0, #lista - visibles))
    h.desdeDetalle = desde
    local claseJugador = h.jugador and clases[h.jugador]
    local roles = Roles(c)
    for i, f in ipairs(h.barras) do
        local e = i <= visibles and lista[desde + i]
        if e then
            local color = RAID_CLASS_COLORS[claseJugador or (p.clave ~= 'enemigos' and clases[e[1]]) or ''] or { r = 0.6, g = 0.25, b = 0.2 }
            f.clave = (p.clave ~= 'enemigos' and not h.jugador) and e[1] or nil
            f:SetStatusBarColor(color.r, color.g, color.b, 0.85)
            f:SetMinMaxValues(0, maximo)
            f:SetValue(e[2])
            local marca = ''
            if p.clave == 'enemigos' then
                marca = ''
            elseif h.jugador then
                if p.clave ~= 'reci' and p.clave ~= 'muer' then marca = TextoIcono(Icono(e[1])) end
            else
                marca = MarcaJugador(c, e[1], roles)
            end
            f.nombre:SetText((desde + i) .. '. ' .. marca .. (e[3] or e[1]))
            local pct = suma > 0 and e[2] * 100 / suma or 0
            local extra = p.porSegundo and ('  ' .. Numero(e[2] / d) .. '/s') or ''
            f.valor:SetText(Numero(e[2]) .. extra .. ' |cffbbbbbb(' .. string.format('%.0f', pct) .. '%)|r')
            f:Show()
        else
            f.clave = nil
            f:Hide()
        end
    end
    if lista[1] then h.vacio:Hide() else h.vacio:Show() end
end

function RefrescarHistorial()
    local h = historial
    if not h or not h:IsShown() then return end
    local lista = Batallas()
    local alto = h.lista:GetHeight()
    if type(alto) ~= 'number' then alto = 330 end
    local visibles = math.max(1, math.min(#h.filas, math.floor(alto / ALTO_BATALLA)))
    FauxScrollFrame_Update(h.desplazar, #lista, visibles, ALTO_BATALLA)
    local desde = FauxScrollFrame_GetOffset(h.desplazar)
    for i, f in ipairs(h.filas) do
        local c = i <= visibles and lista[desde + i]
        if c then
            f.batalla = c
            local color = c.jefe and '|cffffd100' or '|cffffffff'
            f.arriba:SetText((c.victoria and '|TInterface\\RaidFrame\\ReadyCheck-Ready:14|t ' or '|TInterface\\RaidFrame\\ReadyCheck-NotReady:14|t ') .. color .. c.nombre .. '|r')
            f.abajo:SetText(string.format('%s · %s · %s · %s de daño', c.zona or '?', date('%d/%m %H:%M', c.hora),
                Duracion(c.duracion), Numero(Suma(c, 'dano'))))
            if c == h.elegida then f.marca:Show() else f.marca:Hide() end
            f:Show()
        else
            f.batalla = nil
            f:Hide()
        end
    end
    h.total:SetText(#lista .. (#lista == 1 and ' batalla' or ' batallas'))
    if lista[1] then h.sinBatallas:Hide() else h.sinBatallas:Show() end
    RefrescarDetalle()
end
Medidor.RefrescarHistorial = function() if RefrescarHistorial then RefrescarHistorial() end end

StaticPopupDialogs['DF_BORRAR_BATALLA'] = {
    text = '¿Borrar esta batalla del historial?',
    button1 = 'Borrar', button2 = 'Cancelar',
    OnAccept = function()
        local h = historial
        for i, c in ipairs(combates) do
            if c == h.elegida then table.remove(combates, i) break end
        end
        if elegido == h.elegida then elegido = nil end
        h.elegida, h.jugador = combates[1] or false, false
        RefrescarHistorial()
        Refrescar()
    end,
    timeout = 0, whileDead = 1, hideOnEscape = 1,
}

local function CrearHistorial()
    local H = DF.Herramientas
    local h = CreateFrame('Frame', 'DFMedidorHistorial', UIParent)
    historial = h
    h.pestana, h.desdeDetalle = 1, 0
    h.elegida, h.jugador, h.soloJefes = false, false, false
    h:SetWidth(780)
    h:SetHeight(470)
    h:SetPoint('CENTER')
    h:SetFrameStrata('HIGH')
    h:SetToplevel(true)
    h:SetClampedToScreen(true)
    h:EnableMouse(true)
    h:SetMovable(true)
    h:RegisterForDrag('LeftButton')
    h:SetScript('OnDragStart', h.StartMoving)
    h:SetScript('OnDragStop', h.StopMovingOrSizing)
    H.Material(h)
    tinsert(UISpecialFrames, 'DFMedidorHistorial')

    local titulo = h:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    titulo:SetPoint('TOP', 0, -8)
    titulo:SetText('Historial de batallas')
    local cerrar = CreateFrame('Button', nil, h, 'UIPanelCloseButton')
    cerrar:SetPoint('TOPRIGHT', 0, 0)

    -- Izquierda: la lista de batallas
    h.lista = CreateFrame('Frame', nil, h)
    h.lista:SetPoint('TOPLEFT', 12, -56)
    h.lista:SetPoint('BOTTOMLEFT', 12, 40)
    h.lista:SetWidth(290)
    H.Interior(h.lista)
    h.solo = CreateFrame('CheckButton', 'DFMedidorHistorialJefes', h, 'UICheckButtonTemplate')
    h.solo:SetWidth(24)
    h.solo:SetHeight(24)
    h.solo:SetPoint('TOPLEFT', 10, -28)
    _G['DFMedidorHistorialJefesText']:SetText('Solo jefes')
    h.solo:SetScript('OnClick', function(self)
        h.soloJefes = self:GetChecked() and true or false
        RefrescarHistorial()
    end)
    h.total = h:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
    h.total:SetPoint('TOPRIGHT', h.lista, 'TOPRIGHT', -4, 18)
    h.desplazar = CreateFrame('ScrollFrame', 'DFMedidorHistorialDesplazar', h.lista, 'FauxScrollFrameTemplate')
    h.desplazar:SetPoint('TOPLEFT', 0, -4)
    h.desplazar:SetPoint('BOTTOMRIGHT', -24, 4)
    H.FondoBarra(h.desplazar)
    h.desplazar:SetScript('OnVerticalScroll', function(self, x)
        FauxScrollFrame_OnVerticalScroll(self, x, ALTO_BATALLA, RefrescarHistorial)
    end)
    h.filas = {}
    for i = 1, 16 do
        local f = CreateFrame('Button', nil, h.lista)
        f:SetHeight(ALTO_BATALLA - 2)
        f:SetPoint('TOPLEFT', 4, -4 - (i - 1) * ALTO_BATALLA)
        f:SetPoint('RIGHT', h.lista, 'RIGHT', -26, 0)
        f:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
        f.marca = f:CreateTexture(nil, 'BACKGROUND')
        f.marca:SetAllPoints()
        f.marca:SetTexture(1, 0.82, 0, 0.15)
        f.arriba = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
        f.arriba:SetPoint('TOPLEFT', 4, -3)
        f.arriba:SetPoint('RIGHT', -4, 0)
        f.arriba:SetJustifyH('LEFT')
        f.abajo = f:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
        f.abajo:SetPoint('BOTTOMLEFT', 4, 3)
        f.abajo:SetPoint('RIGHT', -4, 0)
        f.abajo:SetJustifyH('LEFT')
        f:SetScript('OnClick', function(self)
            if not self.batalla then return end
            h.elegida, h.jugador, h.desdeDetalle = self.batalla, false, 0
            RefrescarHistorial()
        end)
        f:Hide()
        h.filas[i] = f
    end
    h.sinBatallas = h.lista:CreateFontString(nil, 'OVERLAY', 'GameFontDisable')
    h.sinBatallas:SetPoint('CENTER')
    h.sinBatallas:SetText('Todavía no hay batallas guardadas')

    -- Derecha: el detalle de la batalla elegida
    h.cabeza = h:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    h.cabeza:SetPoint('TOPLEFT', h.lista, 'TOPRIGHT', 14, 22)
    h.cabeza:SetPoint('RIGHT', -40, 0)
    h.cabeza:SetJustifyH('LEFT')
    h.resumen = h:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    h.resumen:SetPoint('TOPLEFT', h.cabeza, 'BOTTOMLEFT', 0, -6)
    h.resumen:SetPoint('RIGHT', -16, 0)
    h.resumen:SetJustifyH('LEFT')
    -- Qué se mira de la batalla: un desplegable en vez de una fila de botones
    local function ElegirPestana(i)
        h.pestana, h.jugador, h.desdeDetalle = i, false, 0
        UIDropDownMenu_SetText(h.vista, PESTANAS[i].nombre)
        RefrescarDetalle()
    end
    h.ElegirPestana = ElegirPestana
    h.vista = CreateFrame('Frame', 'DFMedidorHistorialVista', h, 'UIDropDownMenuTemplate')
    h.vista:SetPoint('TOPLEFT', h.lista, 'TOPRIGHT', -4, -34)
    UIDropDownMenu_SetWidth(h.vista, 150)
    UIDropDownMenu_Initialize(h.vista, function()
        for i, p in ipairs(PESTANAS) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = p.nombre
            info.checked = h.pestana == i
            info.func = function() ElegirPestana(i) end
            UIDropDownMenu_AddButton(info)
        end
    end)
    UIDropDownMenu_SetText(h.vista, PESTANAS[1].nombre)
    h.detalle = CreateFrame('Frame', nil, h)
    h.detalle:SetPoint('TOPLEFT', h.lista, 'TOPRIGHT', 12, -64)
    h.detalle:SetPoint('BOTTOMRIGHT', -12, 40)
    H.Interior(h.detalle)
    h.detalle:EnableMouseWheel(true)
    h.detalle:SetScript('OnMouseWheel', function(_, d)
        h.desdeDetalle = math.max(0, (h.desdeDetalle or 0) - d)
        RefrescarDetalle()
    end)
    h.barras = {}
    for i = 1, 20 do
        local f = CreateFrame('StatusBar', nil, h.detalle)
        f:SetHeight(ALTO_FILA)
        f:SetPoint('TOPLEFT', 4, -4 - (i - 1) * (ALTO_FILA + 1))
        f:SetPoint('RIGHT', h.detalle, 'RIGHT', -4, 0)
        f:SetStatusBarTexture('Interface\\TargetingFrame\\UI-StatusBar')
        f:EnableMouse(true)
        f.fondo = f:CreateTexture(nil, 'BACKGROUND')
        f.fondo:SetAllPoints()
        f.fondo:SetTexture(0, 0, 0, 0.4)
        f.nombre = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
        f.nombre:SetPoint('LEFT', 4, 0)
        f.nombre:SetPoint('RIGHT', -150, 0)
        f.nombre:SetJustifyH('LEFT')
        f.valor = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
        f.valor:SetPoint('RIGHT', -4, 0)
        -- Clic en un jugador: de dónde salieron sus números; clic derecho: volver
        f:SetScript('OnMouseUp', function(self, boton)
            if boton == 'RightButton' then
                h.jugador = false
            elseif self.clave then
                h.jugador, h.desdeDetalle = self.clave, 0
            end
            RefrescarDetalle()
        end)
        f:Hide()
        h.barras[i] = f
    end
    h.vacio = h.detalle:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
    h.vacio:SetPoint('CENTER')
    h.vacio:SetText('Nada que mostrar en esta batalla')

    -- Botones de abajo
    h.atras = CreateFrame('Button', nil, h, 'UIPanelButtonTemplate')
    h.atras:SetWidth(90)
    h.atras:SetHeight(22)
    h.atras:SetText('< Volver')
    h.atras:SetPoint('BOTTOMRIGHT', h.detalle, 'TOPRIGHT', 0, 4)
    h.atras:SetScript('OnClick', function() h.jugador = false; RefrescarDetalle() end)
    local function BotonAbajo(texto, ancho, alClic)
        return DF.Herramientas.BotonTexto(h, texto, ancho, alClic)
    end
    h.ver = BotonAbajo('Ver en el medidor', 140, function()
        if not h.elegida then return end
        Medidor.Mostrar(true)
        elegido, detalle = h.elegida, nil
        local p = PESTANAS[h.pestana]
        for i, m in ipairs(MODOS) do if m.clave == p.clave then db.modo = i end end
        Refrescar()
    end)
    h.ver:SetPoint('BOTTOMRIGHT', -12, 12)
    h.compartir = BotonAbajo('Compartir', 100, function(self)
        if h.elegida then H.MenuCompartir(self, LineasBatalla) end
    end)
    h.compartir:SetPoint('RIGHT', h.ver, 'LEFT', -4, 0)
    h.borrar = BotonAbajo('Borrar batalla', 120, function()
        if h.elegida then StaticPopup_Show('DF_BORRAR_BATALLA') end
    end)
    h.borrar:SetPoint('RIGHT', h.compartir, 'LEFT', -4, 0)
    local ayuda = h:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
    ayuda:SetPoint('BOTTOMLEFT', 14, 18)
    ayuda:SetText('|TInterface\\RaidFrame\\ReadyCheck-Ready:14|t ganada   |TInterface\\RaidFrame\\ReadyCheck-NotReady:14|t sin terminar   |cffffd100dorado|r: jefe   ·   Clic en un jugador: sus hechizos')

    h:SetScript('OnShow', RefrescarHistorial)
    h:Hide()
end

function Medidor.Historial(mostrar)
    if not Iniciar() then return end
    if not historial then CrearHistorial() end
    if mostrar == nil then mostrar = not historial:IsShown() end
    if mostrar then
        if not historial.elegida then historial.elegida = combates[1] or false end
        historial:Show()
        RefrescarHistorial()
    else
        historial:Hide()
    end
end

-----------------------------------
-- Búsqueda de iconos que faltan: recorre los id de hechizo del juego por tandas
-- (sin trabar el juego) hasta encontrar los nombres que no tienen icono.

local buscados, buscando = {}, nil  -- nombre -> true (pendiente) o false (no existe)
local ULTIMO_ID, TANDA = 80000, 2000
local buscador = CreateFrame('Frame')
buscador:Hide()
function Medidor.BuscarIcono(nombre)
    if buscados[nombre] ~= nil then return end
    buscados[nombre] = true
    buscando = buscando or 1
    buscador:Show()
end
function Medidor.PasoBusqueda()
    if not buscando then buscador:Hide() return end
    local hasta = math.min(ULTIMO_ID, buscando + TANDA - 1)
    local hallado = false
    for id = buscando, hasta do
        local n = GetSpellInfo(id)
        if n and buscados[n] then
            buscados[n] = nil
            ids[n] = id
            hallado = true
        end
    end
    buscando = hasta + 1
    if not next(buscados) or buscando > ULTIMO_ID then
        -- Lo que no apareció no se vuelve a buscar
        for n, pendiente in pairs(buscados) do if pendiente then buscados[n] = false end end
        buscando = nil
        buscador:Hide()
    end
    if hallado then
        Medidor.sucio = true
        if Medidor.RefrescarHistorial then Medidor.RefrescarHistorial() end
    end
end
buscador:SetScript('OnUpdate', function() Medidor.PasoBusqueda() end)

-- Especializaciones: la tuya al entrar y al cambiar talentos; la del grupo, cada 3 s fuera de combate
local talentos = CreateFrame('Frame')
local esperaTalentos = 0
talentos:RegisterEvent('PLAYER_LOGIN')
talentos:RegisterEvent('PLAYER_TALENT_UPDATE')
talentos:RegisterEvent('ACTIVE_TALENT_GROUP_CHANGED')
talentos:RegisterEvent('CHARACTER_POINTS_CHANGED')
talentos:RegisterEvent('INSPECT_TALENT_READY')
talentos:RegisterEvent('PARTY_MEMBERS_CHANGED')
talentos:RegisterEvent('RAID_ROSTER_UPDATE')
talentos:SetScript('OnEvent', function(_, evento)
    if evento == 'INSPECT_TALENT_READY' then
        Medidor.LlegoEspec()
    elseif evento == 'PARTY_MEMBERS_CHANGED' or evento == 'RAID_ROSTER_UPDATE' then
        esperaTalentos = 2 -- alguien nuevo: se mira enseguida
    else
        Medidor.Propia()
    end
end)
talentos:SetScript('OnUpdate', function(_, dt)
    esperaTalentos = esperaTalentos + dt
    if esperaTalentos < 3 then return end
    esperaTalentos = 0
    if db and db.activado then Medidor.PedirEspec() end
end)

-----------------------------------
-- Arranque

function Iniciar()
    if db or not DF.db then return db end
    local espacio = DF.db:RegisterNamespace('Medidor', PREDETERMINADO)
    db = espacio.profile
    -- El historial de batallas se guarda por personaje entre sesiones
    if type(espacio.char) == 'table' then
        local guardados = espacio.char.combates
        if type(guardados) == 'table' and guardados ~= combates then
            for i, c in ipairs(guardados) do
                if i > MAX_COMBATES then break end
                combates[#combates + 1] = c
            end
        end
        espacio.char.combates = combates
        if type(espacio.char.ids) == 'table' and espacio.char.ids ~= ids then
            for k, v in pairs(espacio.char.ids) do if not ids[k] then ids[k] = v end end
        end
        espacio.char.ids = ids
    end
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
    if texto == 'historial' then
        Medidor.Historial()
        return
    end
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
        -- Con Recount integrado, la ventana pequeña no se abre sola (sigue midiendo para el historial)
        if db.activado and db.visible and not DF.RecountPiel then Medidor.Mostrar(true) end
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
