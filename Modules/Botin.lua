-- Historial de botín, como el /loot de Retail: por cada objeto que sale, quién
-- eligió necesidad, codicia, desencantar o pasó, con qué número y quién lo ganó.
-- También registra las tiradas de dados (/roll) cuando el líder enlaza un objeto
-- en banda, como RaidRoll. Todo queda guardado por jefe.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Botin = {}
DF.Botin = Botin

local PREDETERMINADO = {
    -- abrirAlTirar: la ventana se abre sola cuando cae algo; alfa: cuánto se ve
    -- sin el ratón encima; cierre: segundos sin usarla hasta que se oculta (0 = nunca)
    profile = { activado = true, maximo = 300, abrirAlTirar = true, alfa = 35, cierre = 30, ancho = 300, alto = 510 },
    global = { historial = {} },
}
local espacio, db, historial
local jefeActual
local dados -- objeto que se está tirando con /roll

local ICONOS = {
    necesidad = '|TInterface\\Buttons\\UI-GroupLoot-Dice-Up:16|t',
    codicia = '|TInterface\\Buttons\\UI-GroupLoot-Coin-Up:16|t',
    desencantar = '|TInterface\\Buttons\\UI-GroupLoot-DE-Up:16|t',
    paso = '|TInterface\\Buttons\\UI-GroupLoot-Pass-Up:16|t',
    dados = '|TInterface\\Buttons\\UI-GroupLoot-Dice-Up:16|t',
}
local NOMBRE_ELECCION = { necesidad = 'Necesidad', codicia = 'Codicia', desencantar = 'Desencantar', paso = 'Pasó', dados = 'Dados' }
local PRIORIDAD = { necesidad = 1, codicia = 2, desencantar = 3, dados = 4, paso = 5 }

-----------------------------------
-- Mensajes del juego (en el idioma del cliente) convertidos en patrones

-- Convierte un texto con %s / %d (o %1$s) en un patrón y el orden de sus datos
local function Patron(formato)
    if type(formato) ~= 'string' then return end
    local orden, n = {}, 0
    local p = formato:gsub('([%(%)%.%[%]%*%+%-%?%^%$])', '%%%1')
    p = p:gsub('%%(%d)%%%$([sd])', function(i, t)
        n = n + 1
        orden[n] = tonumber(i)
        return t == 'd' and '(%d+)' or '(.-)'
    end)
    p = p:gsub('%%([sd])', function(t)
        n = n + 1
        orden[n] = n
        return t == 'd' and '(%d+)' or '(.-)'
    end)
    return '^' .. p .. '$', orden
end

-- campos: qué es cada dato, en el orden del texto original del juego
local MENSAJES = {
    { 'LOOT_ROLL_ROLLED_NEED', 'tiro', 'necesidad', { 'valor', 'objeto', 'jugador' } },
    { 'LOOT_ROLL_ROLLED_GREED', 'tiro', 'codicia', { 'valor', 'objeto', 'jugador' } },
    { 'LOOT_ROLL_ROLLED_DE', 'tiro', 'desencantar', { 'valor', 'objeto', 'jugador' } },
    { 'LOOT_ROLL_NEED_SELF', 'eligio', 'necesidad', { 'objeto' } },
    { 'LOOT_ROLL_GREED_SELF', 'eligio', 'codicia', { 'objeto' } },
    { 'LOOT_ROLL_DISENCHANT_SELF', 'eligio', 'desencantar', { 'objeto' } },
    { 'LOOT_ROLL_PASSED_SELF', 'eligio', 'paso', { 'objeto' } },
    { 'LOOT_ROLL_PASSED_SELF_AUTO', 'eligio', 'paso', { 'objeto' } },
    { 'LOOT_ROLL_NEED', 'eligio', 'necesidad', { 'jugador', 'objeto' } },
    { 'LOOT_ROLL_GREED', 'eligio', 'codicia', { 'jugador', 'objeto' } },
    { 'LOOT_ROLL_DISENCHANT', 'eligio', 'desencantar', { 'jugador', 'objeto' } },
    { 'LOOT_ROLL_PASSED', 'eligio', 'paso', { 'jugador', 'objeto' } },
    { 'LOOT_ROLL_PASSED_AUTO', 'eligio', 'paso', { 'jugador', 'objeto' } },
    { 'LOOT_ROLL_PASSED_AUTO_FEMALE', 'eligio', 'paso', { 'jugador', 'objeto' } },
    { 'LOOT_ROLL_YOU_WON', 'gano', nil, { 'objeto' } },
    { 'LOOT_ROLL_WON', 'gano', nil, { 'jugador', 'objeto' } },
    { 'LOOT_ROLL_ALL_PASSED', 'todosPasaron', nil, { 'objeto' } },
    { 'LOOT_ITEM_SELF_MULTIPLE', 'recibio', nil, { 'objeto', 'cantidad' } },
    { 'LOOT_ITEM_SELF', 'recibio', nil, { 'objeto' } },
    { 'LOOT_ITEM_MULTIPLE', 'recibio', nil, { 'jugador', 'objeto', 'cantidad' } },
    { 'LOOT_ITEM', 'recibio', nil, { 'jugador', 'objeto' } },
}
local patrones

local function PrepararPatrones()
    patrones = {}
    for _, m in ipairs(MENSAJES) do
        local p, orden = Patron(_G[m[1]])
        if p then patrones[#patrones + 1] = { patron = p, orden = orden, accion = m[2], eleccion = m[3], campos = m[4] } end
    end
end

-- Devuelve qué pasó y sus datos (jugador, objeto, valor...)
function Botin.Leer(texto)
    if not patrones then PrepararPatrones() end
    for _, p in ipairs(patrones) do
        local c = { texto:match(p.patron) }
        if #c > 0 then
            local datos = {}
            for k, v in ipairs(c) do
                local campo = p.campos[p.orden[k]]
                if campo then datos[campo] = v end
            end
            if not datos.jugador then datos.jugador = UnitName('player') end
            if datos.valor then datos.valor = tonumber(datos.valor) end
            if datos.objeto and datos.objeto:find('|Hitem:') then return p.accion, p.eleccion, datos end
        end
    end
end

-----------------------------------
-- Registro

local function IdObjeto(enlace)
    return enlace and enlace:match('|Hitem:(%d+)')
end

local function ClaseDe(nombre)
    if nombre == UnitName('player') then return select(2, UnitClass('player')) end
    local n = GetNumRaidMembers() > 0 and GetNumRaidMembers() or GetNumPartyMembers()
    local prefijo = GetNumRaidMembers() > 0 and 'raid' or 'party'
    for i = 1, n do
        local u = prefijo .. i
        if UnitName(u) == nombre then return select(2, UnitClass(u)) end
    end
end

-- El último "Has derrotado a ..." o jefe muerto vale durante 10 minutos
local jefeHora = 0
local function JefeReciente()
    return jefeActual and GetTime() - jefeHora < 600 and jefeActual or nil
end

-- Nombres que la base o el servidor dan en inglés o escritos de dos maneras. Se
-- aplica al anotar y al mostrar, así también se corrige lo que ya estaba guardado
local ALIAS = {
    ['Rotface'] = 'Carapútrea', ['Festergut'] = 'Panzachancro', ['Razorscale'] = 'Tajoescama',
    ['Patchwerk'] = 'Remendejo', ['Meathook'] = 'Gancho', ['Grand Champions'] = 'Grandes Campeones',
    ['Chrono-Lord Epoch'] = 'Cronolord Época', ['Ingvar the Plunderer'] = 'Ingvar el Desvalijador',
    ['Varos Cloudstrider'] = 'Varos Zancanubes', ['Guardian-Ley Eregos'] = 'Guardián-Ley Eregos',
    ['Reina de sangre Lana’thel'] = "Reina de Sangre Lana'thel", ['Devoradora de almas'] = 'Devoraalmas',
}
local function Nombre(n)
    n = n and n:gsub('%s+$', '')
    return n and (ALIAS[n] or n)
end
Botin.Nombre = Nombre

-- ¿Está ese nombre entre los jefes de la base?
local nombres
local function EsNombreDeJefe(nombre)
    local base = DF.BaseBotin
    if not base then return true end
    if not nombres then
        nombres = {}
        for _, n in pairs(base.jefes) do nombres[n] = true; nombres[Nombre(n)] = true end
    end
    return nombres[nombre] == true
end

-- Añadidos de un combate que el juego muestra como jefes (nivel de calavera)
local NO_SON_JEFES = { ['Esfera de hielo'] = true }

local function Derrotado(nombre)
    if not nombre or nombre == '' or NO_SON_JEFES[nombre] then return end
    jefeActual, jefeHora = Nombre(nombre), GetTime()
end
Botin.Derrotado = Derrotado

-- Mensajes de victoria: "Has derrotado a X", "¡Has matado a X!" y los del servidor
local patronesDerrota, patronMatado
function Botin.Victoria(texto)
    if type(texto) ~= 'string' then return end
    if not patronesDerrota then
        patronesDerrota = { '[Hh]as derrotado a (.-)[%.!]*$', '[Hh]an derrotado a (.-)[%.!]*$', '^(.-) ha sido derrotad[oa][%.!]*$' }
        -- "Has matado a X" sale con cualquier enemigo: solo cuenta si es un jefe
        local p = Patron(SELFKILLOTHER)
        if p then patronesDerrota[#patronesDerrota + 1] = p; patronMatado = p end
    end
    for _, p in ipairs(patronesDerrota) do
        local nombre = texto:match(p)
        if nombre then
            nombre = nombre:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', '')
            if p ~= patronMatado or EsNombreDeJefe(nombre) then Derrotado(nombre) end
            return true
        end
    end
end

-- Jefe que suelta ese objeto, según la base de AtlasLoot (si es de un solo jefe)
local function JefeDeObjeto(enlace)
    local base = DF.BaseBotin
    local id = tonumber(IdObjeto(enlace) or '')
    local n = base and id and base.objetos[id]
    -- "Anub'arak H" es el mismo jefe en heroico
    return n and base.jefes[n] and Nombre((base.jefes[n]:gsub(' H$', '')))
end
Botin.JefeDeObjeto = JefeDeObjeto

-- Lo que vale la pena guardar: épicos y legendarios, objetos de misión, lo que
-- sueltan los jefes (según la base) y materiales como la saronita primordial
local ESPECIALES = {
    [49908] = true, -- Saronita primordial
    [50274] = true, -- Fragmento de Escarcha de las Sombras
    [45087] = true, -- Orbe rúnico
    [47556] = true, -- Orbe de los cruzados
    [43102] = true, -- Orbe de escarcha
    [36919] = true, [36931] = true, [36925] = true, [36934] = true, [36928] = true, [36922] = true, -- gemas épicas en bruto
}
-- Lo que no hace falta ver: emblemas y otras monedas que le tocan a todos
local IGNORADOS = {
    [29434] = true, -- Distintivo de justicia
    [40752] = true, -- Emblema de heroísmo
    [40753] = true, -- Emblema de valor
    [45624] = true, -- Emblema de conquista
    [47241] = true, -- Emblema de triunfo
    [49426] = true, -- Emblema de escarcha
    [43228] = true, -- Fragmento de Guardián de Piedra
    [44990] = true, -- Sello de campeón
    [43589] = true, -- Marca de Conquista del Invierno
    -- Propios del servidor: salen como legendarios, pero le llegan directo a cada uno
    [37711] = true, -- Emblema Carmesí
    [37742] = true, -- Distintivo de Dragón
}
function Botin.Ignorado(enlace)
    return IGNORADOS[tonumber(IdObjeto(enlace) or '') or 0] == true
end

function Botin.Importa(enlace)
    local id = tonumber(IdObjeto(enlace) or '')
    if not id or IGNORADOS[id] then return false end
    if ESPECIALES[id] or (DF.BaseBotin and DF.BaseBotin.objetos[id]) then return true end
    local _, _, calidad, _, _, tipo = GetItemInfo(enlace)
    if calidad and calidad >= 4 then return true end
    return tipo == 'Misión' or tipo == 'Quest'
end

-- Objetos de jefe que faltan en las dos listas
local FUERA_DE_LISTAS = { 45087, 47556, 47557, 47558, 47559 } -- orbes rúnico y de los cruzados, trofeos
-- ¿Lo suelta algún jefe? La base solo trae los de un único jefe; las listas del mapa
-- (Datos\BotinJefes) traen además los compartidos: marcas, saronita primordial...
local deJefes
local function DeJefe(id)
    if not deJefes then
        deJefes = {}
        for _, x in ipairs(FUERA_DE_LISTAS) do deJefes[x] = true end
        for _, mapa in pairs(DF.BotinJefes or {}) do
            for _, jefe in pairs(mapa) do
                for _, d in ipairs(jefe) do
                    for i = 2, #d do
                        for _, x in ipairs(d[i]) do deJefes[x] = true end
                    end
                end
            end
        end
    end
    return deJefes[id] or (DF.BaseBotin and DF.BaseBotin.objetos[id] and true) or false
end

-- Bajo qué encabezado va un objeto. Lo que no suelta ningún jefe es limpieza. Lo de
-- jefe va con el que acabas de matar (así todo el combate queda junto), salvo que la
-- base diga que es de otro; si no se detectó ninguno, el de la base o la zona
local function JefePara(enlace)
    local zona = (GetRealZoneText and GetRealZoneText()) or ''
    if not DeJefe(tonumber(IdObjeto(enlace) or '')) then
        return zona == '' and 'Limpieza' or 'Limpieza: ' .. zona
    end
    local suyo, muerto = JefeDeObjeto(enlace), JefeReciente()
    -- Un nombre que la base no conoce (otro idioma) no sirve para contradecirla
    if muerto and not (suyo and suyo ~= muerto and EsNombreDeJefe(muerto)) then return muerto end
    return suyo or zona
end

-- Con maestro despojador el objeto se reparte a mano: eso sí se anota aunque no haya
-- tirada. Con botín de grupo, lo que llega sin necesidad / codicia / pasar (como los
-- distintivos que el servidor entrega a cada jugador) no va al historial.
local function Maestro()
    return GetLootMethod and GetLootMethod() == 'master'
end
Botin.Maestro = Maestro

-- Entradas que se ven en la ventana: las de tirada, dados o maestro despojador
local function Visible(e)
    return (e.modo ~= 'botin' or e.maestro) and true or false
end
Botin.Visible = Visible

-- Tamaño y dificultad de la estancia: "10", "25 H", "5 H"; nil fuera de una
local function Banda()
    if not GetInstanceInfo then return end
    local _, tipo, dificultad, _, jugadores, dinamica, esDinamica = GetInstanceInfo()
    if tipo ~= 'raid' and tipo ~= 'party' then return end
    local heroico
    if tipo == 'party' then
        heroico = dificultad == 2
    elseif esDinamica then
        heroico = dinamica == 1 -- Corona de Hielo y Sagrario Rubí
    else
        heroico = (dificultad or 0) >= 3
    end
    return tostring(jugadores) .. (heroico and ' H' or '')
end

local NOCHE = 8 * 3600

local function Nueva(enlace, modo, callada)
    local e = {
        hora = time(), zona = GetRealZoneText and GetRealZoneText() or '', jefe = JefePara(enlace),
        enlace = enlace, modo = modo, tiradas = {}, banda = Banda(), pj = UnitName('player'),
    }
    -- La limpieza no se parte al cambiar entre normal y heroico entre jefes
    if e.banda and e.jefe:find('^Limpieza') then e.banda = e.banda:gsub(' H$', '') end
    table.insert(historial, 1, e)
    while #historial > (db.maximo or 300) do table.remove(historial) end
    -- Cayó algo nuevo: la ventana aparece sola
    if not callada and db.abrirAlTirar and Botin.Abrir then Botin.Abrir(true, true) end
    return e
end

-- La entrada abierta más reciente de ese objeto (o una nueva)
local function Buscar(enlace, modo, crear)
    local id = IdObjeto(enlace)
    for i, e in ipairs(historial) do
        if i > 60 then break end
        if not e.cerrado and IdObjeto(e.enlace) == id and (not modo or e.modo == modo) then return e end
    end
    -- Si no hay tirada, lo visto en el cadáver pasa a serlo (en vez de repetirlo)
    if modo == 'tirada' then
        for i, e in ipairs(historial) do
            if i > 60 then break end
            if not e.cerrado and IdObjeto(e.enlace) == id and e.modo == 'botin' then
                e.modo = 'tirada'
                return e
            end
        end
    end
    if crear then return Nueva(enlace, modo or 'tirada') end
end

local function Anotar(e, jugador, eleccion, valor)
    local t = e.tiradas[jugador] or { c = ClaseDe(jugador) }
    e.tiradas[jugador] = t
    if eleccion then t.e = eleccion end
    if valor then t.v = valor end
end

local function Refrescar()
    if Botin.ventana and Botin.ventana:IsShown() then Botin.ventana:Refrescar() end
    if DF.BotinDados then DF.BotinDados.Refrescar() end
end

-- El servidor avisa "Fulano ha recibido el item: [enlace] con referencia: 123". La
-- referencia distingue esa copia: se guarda en su entrada y, si la misma vuelve a
-- salir a nombre de otro, es que se le entregó
local esperando = {} -- referencias que llegaron antes que su entrada

local function PonerReferencia(jugador, id, ref)
    local yo, ahora = UnitName('player'), time()
    local suya, libre
    for _, e in ipairs(historial) do
        if IdObjeto(e.enlace) == id and ahora - (e.hora or 0) < NOCHE and (not e.pj or e.pj == yo) then
            if e.ref == ref then
                if jugador ~= (e.recibio or e.ganador) then e.entregado = jugador else e.entregado = nil end
                return true
            elseif not e.ref then
                -- La del que la recibe (la más reciente); si no, la copia más vieja sin referencia
                if e.ganador == jugador then suya = suya or e else libre = e end
            end
        end
    end
    local e = suya or libre
    if not e then return false end
    e.ref, e.recibio = ref, jugador
    return true
end

function Botin.Referencia(texto)
    if type(texto) ~= 'string' then return end
    local jugador, enlace, ref = texto:match('^(.-) ha recibido el [ií]tem:%s*(.-)%s*con referencia:%s*(%d+)')
    local id = jugador and IdObjeto(enlace)
    if not id or Botin.Ignorado(enlace) then return jugador ~= nil end
    jugador = jugador:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', ''):gsub('|Hplayer:.-|h', ''):gsub('|h', ''):gsub('[%[%]]', '')
    if not PonerReferencia(jugador, id, ref) then
        esperando[#esperando + 1] = { jugador = jugador, id = id, ref = ref, hora = GetTime() }
    end
    return true
end

local function ReferenciasPendientes()
    for i = #esperando, 1, -1 do
        local x = esperando[i]
        if GetTime() - x.hora > 60 or PonerReferencia(x.jugador, x.id, x.ref) then table.remove(esperando, i) end
    end
end

function Botin.Mensaje(texto)
    local accion, eleccion, d = Botin.Leer(texto)
    if not accion then return end
    if accion == 'eligio' then
        Anotar(Buscar(d.objeto, 'tirada', true), d.jugador, eleccion)
    elseif accion == 'tiro' then
        Anotar(Buscar(d.objeto, 'tirada', true), d.jugador, eleccion, d.valor)
    elseif accion == 'gano' then
        local e = Buscar(d.objeto, 'tirada', true)
        e.ganador = d.jugador
        e.cerrado = true
        if not e.tiradas[d.jugador] then Anotar(e, d.jugador) end
    elseif accion == 'todosPasaron' then
        local e = Buscar(d.objeto, 'tirada', true)
        e.todosPasaron = true
        e.cerrado = true
    elseif accion == 'recibio' then
        -- Botín directo o del maestro despojador: solo se anota si es de calidad de grupo
        local e = Buscar(d.objeto, nil, false)
        -- El ganador de una tirada recibe el objeto justo después: ya está anotado
        local id = IdObjeto(d.objeto)
        for i, x in ipairs(historial) do
            if i > 40 then break end
            if x.cerrado and x.ganador == d.jugador and IdObjeto(x.enlace) == id and time() - x.hora < 600 then return Refrescar() end
        end
        if e then
            if not e.ganador or not next(e.tiradas) then e.ganador = d.jugador end
            if e.modo ~= 'dados' then e.cerrado = true end
        else
            if (GetNumRaidMembers() > 0 or GetNumPartyMembers() > 0) and Maestro() and Botin.Importa(d.objeto) then
                e = Nueva(d.objeto, 'botin')
                e.maestro = true
                e.ganador = d.jugador
                e.cerrado = true
            end
        end
        ReferenciasPendientes()
    end
    Refrescar()
end

-- Entradas sin cerrar de ese objeto de los últimos 10 minutos
local function Abiertas(id)
    local n = 0
    for i, e in ipairs(historial) do
        if i > 60 then break end
        if not e.cerrado and IdObjeto(e.enlace) == id and time() - (e.hora or 0) < 600 then n = n + 1 end
    end
    return n
end

-- Al despojar a un jefe se anota lo que tiene. Si ya está anotado (porque ya
-- empezó su tirada o porque abriste el cadáver antes) no se repite: solo se
-- agregan las copias que falten (dos objetos iguales sí son dos entradas)
local vistos = {}
function Botin.Cadaver()
    -- Sin maestro despojador lo que importa sale en su tirada; lo demás llega solo
    if not Maestro() then return end
    local cadaver = UnitGUID and UnitGUID('target') or 'sin objetivo'
    local cuantos, enlaces = {}, {}
    for i = 1, GetNumLootItems() do
        local enlace = GetLootSlotLink(i)
        if enlace and Botin.Importa(enlace) then
            local id = IdObjeto(enlace)
            cuantos[id] = (cuantos[id] or 0) + 1
            enlaces[id] = enlace
        end
    end
    for id, n in pairs(cuantos) do
        local clave = cadaver .. ':' .. id
        local ya = math.max(vistos[clave] or 0, Abiertas(id))
        for _ = ya + 1, n do Nueva(enlaces[id], 'botin').maestro = true end
        vistos[clave] = math.max(vistos[clave] or 0, n)
    end
    ReferenciasPendientes()
    Refrescar()
end

-- Con maestro despojador lo recogido queda anotado y se reparte más tarde: la tirada
-- va en esa misma entrada, no en una nueva. Primero las copias sin repartir (la más
-- vieja); si ya no quedan, la última repartida (se vuelve a tirar)
local function Recogido(id)
    local libre, repartido
    local yo, ahora = UnitName('player'), time()
    for _, e in ipairs(historial) do
        if IdObjeto(e.enlace) == id and ahora - (e.hora or 0) < NOCHE and (not e.pj or e.pj == yo) then
            if e.maestro and e.modo == 'botin' then
                libre = e
            elseif not repartido and e.modo == 'dados' then
                repartido = e
            end
        end
    end
    return libre or repartido
end

-- Lo ya guardado: las tiradas de dados que quedaron aparte se unen a la entrada que
-- dejó el maestro despojador al recoger el objeto
function Botin.UnirRepartos()
    for i = #historial, 1, -1 do
        local d = historial[i]
        if d.modo == 'dados' and not d.maestro and d.enlace then
            local id, libre, repartido = IdObjeto(d.enlace), nil, nil
            for j = i + 1, #historial do
                local e = historial[j]
                if e.maestro and IdObjeto(e.enlace) == id and (d.hora or 0) - (e.hora or 0) < NOCHE
                    and (not e.pj or not d.pj or e.pj == d.pj) then
                    if e.modo == 'botin' then
                        libre = e
                    elseif not repartido and e.modo == 'dados' then
                        repartido = e
                    end
                end
            end
            local e = libre or repartido
            if e then
                if next(d.tiradas) then
                    e.modo, e.tiradas, e.ganador, e.anunciadoPor = 'dados', d.tiradas, d.ganador, d.anunciadoPor
                end
                table.remove(historial, i)
            end
        end
    end
end

-- Tiradas de dados: el líder (o un ayudante) enlaza un objeto y la gente tira /roll
-- Lo que pide el aviso, fuera del enlace: tipo de tirada y si es una ronda de dados
local function LeerAviso(texto, canal)
    local resto = texto:gsub('|c%x+|Hitem:.-|h%[.-%]|h|r', ' '):gsub('%s+', ' '):gsub('^ ', ''):gsub(' $', '')
    local palabras = ' ' .. resto:lower():gsub('%p', ' ') .. ' '
    local function Dice(p) return palabras:find(' ' .. p .. ' ', 1, true) ~= nil end
    local tipo = (Dice('codicia') or Dice('greed')) and 'Codicia' or Dice('dual') and 'Dual' or Dice('main') and 'Main' or nil
    local ronda = canal == 'CHAT_MSG_RAID_WARNING' or tipo ~= nil or Dice('dados') or Dice('roll') or Dice('tiren')
    return resto, tipo, ronda
end

function Botin.Anuncio(texto, autor, canal)
    local enlace = texto:match('|c%x+|Hitem:.-|h%[.-%]|h|r')
    if not enlace or Botin.Ignorado(enlace) then return end
    if GetNumRaidMembers() > 0 then
        local permitido = false
        for i = 1, GetNumRaidMembers() do
            local nombre, rango, _, _, _, _, _, _, _, _, maestro = GetRaidRosterInfo(i)
            if nombre == autor and ((rango and rango > 0) or maestro) then permitido = true end
        end
        if not permitido then return end
    end
    local id = IdObjeto(enlace)
    local anterior = dados and dados.entrada
    -- El mismo enlace repetido antes de que nadie tire no es otra ronda
    local aviso, tipo, ronda = LeerAviso(texto, canal)
    -- La fila cuyo botón Main / Dual / Codicia se acaba de pulsar
    local pulsada = Botin.elegida
    pulsada = pulsada and GetTime() - pulsada.hora < 10 and IdObjeto(pulsada.entrada.enlace) == id and pulsada.entrada
    if anterior and IdObjeto(anterior.enlace) == id and GetTime() - dados.desde < 60 and anterior.tipo == tipo
        and (not pulsada or pulsada == anterior) and (anterior.nuevaRonda or not next(anterior.tiradas)) then return end
    Botin.elegida = nil
    if anterior then anterior.cerrado = true end
    local ventanaDados = ronda and DF.BotinDados
    local e = pulsada or Recogido(id)
    if e then
        -- Lo que ya se ve no cambia hasta que alguien tire
        e.modo, e.cerrado, e.nuevaRonda = 'dados', false, true
    else
        e = Nueva(enlace, 'dados', ventanaDados)
    end
    dados = { entrada = e, desde = GetTime() }
    e.anunciadoPor, e.tipo = autor, tipo
    if ventanaDados then
        ventanaDados.Mostrar(e, aviso)
        Botin.Ver(e)
    elseif db.abrirAlTirar then
        Botin.Abrir(true, true)
        Botin.Ver(e)
    end
    Refrescar()
end

local patronDados
function Botin.Sistema(texto)
    if not dados or GetTime() - dados.desde > 120 then return end
    patronDados = patronDados or { Patron(RANDOM_ROLL_RESULT) }
    if not patronDados[1] then return end
    local c = { texto:match(patronDados[1]) }
    if #c < 4 then return end
    local campos = { 'jugador', 'valor', 'minimo', 'maximo' }
    local d = {}
    for k, v in ipairs(c) do d[campos[patronDados[2][k]]] = v end
    -- Solo cuentan las tiradas normales (1-100) y la primera de cada uno
    if tonumber(d.minimo) ~= 1 or tonumber(d.maximo) ~= 100 then return end
    local e = dados.entrada
    if e.nuevaRonda then e.tiradas, e.ganador, e.nuevaRonda = {}, nil, nil end
    if e.tiradas[d.jugador] then return end
    Anotar(e, d.jugador, 'dados', tonumber(d.valor))
    local mejor, valor = nil, -1
    for nombre, t in pairs(e.tiradas) do
        if (t.v or -1) > valor then mejor, valor = nombre, t.v end
    end
    e.ganador = mejor
    Refrescar()
end

-- Empieza una tirada de necesidad / codicia
function Botin.Tirada(id)
    local enlace = GetLootRollItemLink and GetLootRollItemLink(id)
    if not enlace or Botin.Ignorado(enlace) then return end
    -- Cada tirada tiene su número: si el juego avisa dos veces, es la misma entrada
    local itemId = IdObjeto(enlace)
    local e
    for i, x in ipairs(historial) do
        if i > 60 then break end
        if x.rollID == id and IdObjeto(x.enlace) == itemId and time() - (x.hora or 0) < 600 then e = x break end
    end
    -- Si no, la entrada de ese objeto que todavía no tiene tirada (la del cadáver)
    if not e then
        for i = #historial > 60 and 60 or #historial, 1, -1 do
            local x = historial[i]
            if not x.cerrado and not x.rollID and IdObjeto(x.enlace) == itemId and x.modo ~= 'dados'
                and time() - (x.hora or 0) < 600 then e = x break end
        end
    end
    if e then e.modo = 'tirada' else e = Nueva(enlace, 'tirada') end
    e.rollID = id
    e.jefe = e.jefe or JefePara(enlace)
    if db.abrirAlTirar then Botin.Abrir(true, true) end
    Refrescar()
end

-- Jefe: el que acabas de despojar, o el último jefe que murió en la banda
local function EsJefe(u)
    return UnitExists(u) and (UnitLevel(u) == -1 or UnitClassification(u) == 'worldboss')
end

function Botin.Murio(guid, nombre)
    -- Con la base de jefes alcanza el id de la criatura (3.3.5: caracteres 9 a 12 del GUID)
    local base = DF.BaseBotin
    local npc = base and type(guid) == 'string' and tonumber(guid:sub(9, 12), 16)
    if npc and base.npc[npc] then Derrotado(base.jefes[base.npc[npc]]) return end
    if EsJefe('target') and UnitGUID('target') == guid then Derrotado(nombre) return end
    if EsJefe('focus') and UnitGUID('focus') == guid then Derrotado(nombre) return end
    for i = 1, GetNumRaidMembers() do
        local u = 'raid' .. i .. 'target'
        if UnitGUID(u) == guid and EsJefe(u) then Derrotado(nombre) return end
    end
end

-----------------------------------
-- Ventana "Lanzamiento de dados", como en Retail: arriba se elige el jefe, debajo
-- van sus objetos (los que todos pasaron, aparte) y al hacer clic en uno se abre
-- al costado la lista de la banda con lo que eligió cada uno y su número

local ALTO, VISIBLES = 46, 9
local encuentro -- encuentro elegido; nil = el más reciente

local FONDO = {
    bgFile = 'Interface\\Tooltips\\UI-Tooltip-Background', edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
    tile = true, tileSize = 16, edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

local function Color(nombre, clase)
    local c = clase and RAID_CLASS_COLORS and RAID_CLASS_COLORS[clase]
    if c then return string.format('|cff%02x%02x%02x%s|r', c.r * 255, c.g * 255, c.b * 255, nombre) end
    return nombre
end

-- Un encuentro: el mismo jefe el mismo día, en el mismo tamaño y dificultad y con
-- el mismo personaje (así la 10 y la 25 no se juntan)
local function Clave(e)
    return (Nombre(e.jefe) or '?') .. date(' %d/%m ', e.hora) .. (e.banda or '') .. ' ' .. (e.pj or '')
end

-- Muestra el encuentro de una entrada (la que se está tirando)
function Botin.Ver(e)
    if Botin.ventana and Botin.ventana.automatica then encuentro = Clave(e) end
end

local function Titulo(x)
    return (Nombre(x.jefe) or '?') .. (x.banda and (' (' .. x.banda .. ')') or '')
end

local function Encuentros()
    local lista, vistos = {}, {}
    for _, e in ipairs(historial) do
        local k = Clave(e)
        if Visible(e) then
            local x = vistos[k]
            if not x then
                x = { clave = k, jefe = e.jefe or '?', hora = e.hora, primera = e.hora, banda = e.banda, zona = e.zona, pj = e.pj }
                vistos[k] = x
                lista[#lista + 1] = x
            end
            if e.hora < x.primera then x.primera = e.hora end
        end
    end
    return lista
end

-- La lista de arriba va ordenada por noche: un grupo por estancia, tamaño, día y
-- personaje, con sus jefes dentro y la limpieza al final
local function Grupos()
    local grupos, por = {}, {}
    for _, x in ipairs(Encuentros()) do
        local zona = x.zona
        if not zona or zona == '' then zona = 'Sin zona' end
        local tam = x.banda and x.banda:gsub(' H$', '')
        local k = zona .. date(' %d/%m ', x.hora) .. (tam or '') .. ' ' .. (x.pj or '')
        local g = por[k]
        if not g then
            local titulo = zona .. (tam and (' (' .. tam .. ')') or '') .. ' - ' .. date('%d/%m', x.hora)
            if x.pj and x.pj ~= UnitName('player') then titulo = titulo .. ' - ' .. x.pj end
            g = { clave = k, titulo = titulo, encuentros = {}, limpieza = {} }
            por[k] = g
            grupos[#grupos + 1] = g
        end
        local nombre = Nombre(x.jefe)
        local limpieza = nombre:find('^Limpieza') ~= nil
        if limpieza then nombre = 'Limpieza' elseif nombre == x.zona then nombre = 'Sin jefe identificado' end
        local texto = nombre .. ((x.banda and x.banda:find(' H$')) and ' |cffff6060H|r' or '')
            .. '  |cff999999' .. date('%H:%M', x.primera) .. '|r'
        local lista = limpieza and g.limpieza or g.encuentros
        lista[#lista + 1] = { clave = x.clave, texto = texto, primera = x.primera }
    end
    local function Reciente(a, b) return a.primera > b.primera end
    for _, g in ipairs(grupos) do
        table.sort(g.encuentros, Reciente)
        table.sort(g.limpieza, Reciente)
        for _, x in ipairs(g.limpieza) do g.encuentros[#g.encuentros + 1] = x end
        g.limpieza = nil
    end
    return grupos
end
Botin.Grupos = Grupos

local function Resultado(e)
    if e.todosPasaron then return '|cff999999Todos pasaron|r' end
    if e.ganador then
        local t = e.tiradas[e.ganador]
        local texto = Color(e.ganador, t and t.c or ClaseDe(e.ganador))
        if t and t.v then texto = texto .. ' |cffffffff(' .. t.v .. ')|r' end
        return texto
    end
    if e.modo == 'dados' then return '|cffffd100Tirando dados...|r' end
    if e.modo == 'botin' then return '|cff999999Sin repartir|r' end
    return '|cffffd100Tirando...|r'
end

-- Resultado sin colores, para el chat
local function ResultadoPlano(e)
    if e.todosPasaron then return 'todos pasaron' end
    if e.ganador then
        -- «ganó Pepe con 100 (Codicia)»; sin tirada (maestro despojador), «para Pepe»
        local t = e.tiradas[e.ganador]
        local eleccion = t and t.e and NOMBRE_ELECCION[t.e]
        if not (t and (t.v or eleccion)) then return 'para ' .. e.ganador end
        return 'ganó ' .. e.ganador .. (t.v and (' con ' .. t.v) or '') .. (eleccion and (' (' .. eleccion .. ')') or '')
    end
    if e.modo == 'dados' then return 'tirando dados' end
    if e.modo == 'botin' then return 'sin repartir' end
    return 'tirando'
end

local function Filas()
    local lista = Encuentros()
    local clave = encuentro or (lista[1] and lista[1].clave)
    local normales, pasados = {}, {}
    for _, e in ipairs(historial) do
        if Visible(e) and Clave(e) == clave then
            if e.todosPasaron then pasados[#pasados + 1] = { entrada = e } else normales[#normales + 1] = { entrada = e } end
        end
    end
    if #pasados > 0 then
        normales[#normales + 1] = { seccion = 'Todos pasaron' }
        for _, f in ipairs(pasados) do normales[#normales + 1] = f end
    end
    return normales, clave, lista
end

-- Jugadores de una tirada, ordenados como en Retail: necesidad, codicia, desencantar, pasó
local function Jugadores(e)
    local lista = {}
    for nombre, t in pairs(e.tiradas) do lista[#lista + 1] = { nombre = nombre, t = t } end
    table.sort(lista, function(a, b)
        local pa, pb = PRIORIDAD[a.t.e or 'paso'] or 6, PRIORIDAD[b.t.e or 'paso'] or 6
        if pa ~= pb then return pa < pb end
        if (a.t.v or -1) ~= (b.t.v or -1) then return (a.t.v or -1) > (b.t.v or -1) end
        return a.nombre < b.nombre
    end)
    return lista
end

local function Marco(nombre, padre, ancho, alto)
    local v = CreateFrame('Frame', nombre, padre)
    v:SetWidth(ancho)
    v:SetHeight(alto)
    DF.Herramientas.Material(v)
    v:EnableMouse(true)
    -- Barra del título
    v.barra = v:CreateTexture(nil, 'BACKGROUND', nil, 1) -- con el borde de metal queda detrás de su franja
    v.barra:SetTexture(0.22, 0.22, 0.24, 1)
    v.barra:SetPoint('TOPLEFT', 6, -4)
    v.barra:SetPoint('TOPRIGHT', -4, -4)
    v.barra:SetHeight(22)
    v.titulo = v:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    v.titulo:SetPoint('TOP', 0, -9)
    v.cerrar = CreateFrame('Button', nil, v, 'UIPanelCloseButton')
    v.cerrar:SetWidth(26)
    v.cerrar:SetHeight(26)
    v.cerrar:SetPoint('TOPRIGHT', 0, 0)
    return v
end

local function CrearDetalle(v)
    local FILA_J, VIS_J = 20, 40
    local d = Marco('DFBotinDetalle', v, 250, 200)
    -- Siempre del mismo alto que la ventana principal (también al cambiarle el tamaño)
    d:SetPoint('TOPLEFT', v, 'TOPRIGHT', 2, 0)
    d:SetPoint('BOTTOMLEFT', v, 'BOTTOMRIGHT', 2, 0)
    d:EnableMouseWheel(true)
    d:SetScript('OnMouseWheel', function(_, delta)
        local barra = _G['DFBotinDetalleDesplazarScrollBar']
        if barra then barra:SetValue(barra:GetValue() - delta * FILA_J) end
    end)
    d.titulo:SetText('Tiradas')
    d.icono = d:CreateTexture(nil, 'ARTWORK')
    d.icono:SetWidth(32)
    d.icono:SetHeight(32)
    d.icono:SetPoint('TOPLEFT', 10, -32)
    d.objeto = d:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    d.objeto:SetPoint('TOPLEFT', d.icono, 'TOPRIGHT', 6, 0)
    d.objeto:SetPoint('RIGHT', -10, 0)
    d.objeto:SetJustifyH('LEFT')
    d.objeto:SetHeight(32)
    d.desplazar = CreateFrame('ScrollFrame', 'DFBotinDetalleDesplazar', d, 'FauxScrollFrameTemplate')
    d.desplazar:SetPoint('TOPLEFT', 8, -72)
    d.desplazar:SetPoint('BOTTOMRIGHT', -30, 10)
    DF.Herramientas.FondoBarra(d.desplazar)
    d.desplazar:SetScript('OnVerticalScroll', function(self, x)
        FauxScrollFrame_OnVerticalScroll(self, x, FILA_J, function() d:Refrescar() end)
    end)
    d.vacio = d:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    d.vacio:SetTextColor(0.8, 0.8, 0.8)
    d.vacio:SetPoint('TOP', 0, -90)
    d.filas = {}
    for i = 1, VIS_J do
        local f = CreateFrame('Frame', nil, d)
        f:SetHeight(FILA_J)
        f:SetPoint('TOPLEFT', 10, -72 - (i - 1) * FILA_J)
        f:SetPoint('RIGHT', d, 'RIGHT', -30, 0)
        f.eleccion = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
        f.eleccion:SetPoint('LEFT', 0, 0)
        f.eleccion:SetWidth(20)
        f.nombre = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
        f.nombre:SetPoint('LEFT', 24, 0)
        f.nombre:SetJustifyH('LEFT')
        f.numero = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
        f.numero:SetPoint('RIGHT', -2, 0)
        d.filas[i] = f
    end
    function d:Refrescar()
        local e = self.entrada
        if not e then return self:Hide() end
        self.icono:SetTexture(GetItemIcon and GetItemIcon(e.enlace) or select(10, GetItemInfo(e.enlace)))
        local extra = e.ref and ('|cff999999Ref. ' .. e.ref .. '|r') or ''
        if e.entregado then extra = extra .. '  |cff999999Lo tiene ' .. e.entregado .. '|r' end
        self.objeto:SetText(e.enlace .. (extra ~= '' and ('\n' .. extra) or ''))
        local lista = Jugadores(e)
        -- Los que caben en el alto de la ventana; el resto con la barra
        local alto = v:GetHeight()
        if type(alto) ~= 'number' then alto = db.alto or 510 end
        local visibles = math.max(1, math.min(VIS_J, math.floor((alto - 82) / FILA_J)))
        FauxScrollFrame_Update(self.desplazar, #lista, visibles, FILA_J)
        local desde = FauxScrollFrame_GetOffset(self.desplazar)
        for i, f in ipairs(self.filas) do
            local x = i <= visibles and lista[desde + i]
            if x then
                f.eleccion:SetText(ICONOS[x.t.e] or '')
                local texto = Color(x.nombre, x.t.c)
                if x.nombre == e.ganador then texto = texto .. ' |cff20ff20(ganó)|r' end
                f.nombre:SetText(texto)
                f.numero:SetText(x.t.v and tostring(x.t.v) or ('|cff999999' .. (NOMBRE_ELECCION[x.t.e] or '') .. '|r'))
                f:Show()
            else
                f:Hide()
            end
        end
        self.vacio:SetText(#lista == 0 and 'Nadie tiró todavía' or '')
    end
    d.cerrar:SetScript('OnClick', function() d.entrada = nil; d:Hide(); v:Refrescar() end)
    d:Hide()
    return d
end

local function CrearVentana()
    local v = Marco('DFBotin', UIParent, db.ancho or 300, db.alto or (VISIBLES * ALTO + 96))
    v:SetPoint('CENTER', -250, 60)
    v:SetFrameStrata('HIGH')
    v:EnableMouseWheel(true)
    v:SetMovable(true)
    v:SetClampedToScreen(true)
    v:RegisterForDrag('LeftButton')
    v:SetScript('OnDragStart', v.StartMoving)
    v:SetScript('OnDragStop', v.StopMovingOrSizing)
    tinsert(UISpecialFrames, 'DFBotin')
    v.titulo:SetText('Lanzamiento de dados')

    -- Jefe
    v.menu = CreateFrame('Frame', 'DFBotinFiltro', v, 'UIDropDownMenuTemplate')
    v.menu:SetPoint('TOPLEFT', -8, -30)
    UIDropDownMenu_SetWidth(v.menu, 250)
    -- La última noche, a la vista; las anteriores, cada una en su submenú
    UIDropDownMenu_Initialize(v.menu, function(_, nivel)
        nivel = nivel or 1
        local _, actual = Filas()
        local grupos = Grupos()
        local function Titular(texto)
            local info = UIDropDownMenu_CreateInfo()
            info.text, info.isTitle, info.notCheckable = texto, true, true
            UIDropDownMenu_AddButton(info, nivel)
        end
        local function Jefes(g)
            for i, x in ipairs(g.encuentros) do
                if i > 30 then break end
                local info = UIDropDownMenu_CreateInfo()
                local clave = x.clave
                info.text = x.texto
                info.checked = clave == actual
                info.func = function()
                    encuentro = clave; v.detalle.entrada = nil; v.detalle:Hide(); v:Refrescar()
                    if CloseDropDownMenus then CloseDropDownMenus() end
                end
                UIDropDownMenu_AddButton(info, nivel)
            end
        end
        if nivel > 1 then
            for _, g in ipairs(grupos) do
                if g.clave == UIDROPDOWNMENU_MENU_VALUE then Jefes(g) end
            end
            return
        end
        if not grupos[1] then return end
        Titular(grupos[1].titulo)
        Jefes(grupos[1])
        if grupos[2] then Titular('Anteriores') end
        for i = 2, math.min(#grupos, 15) do
            local g = grupos[i]
            local info = UIDropDownMenu_CreateInfo()
            info.text, info.value, info.hasArrow = g.titulo, g.clave, true
            for _, x in ipairs(g.encuentros) do
                if x.clave == actual then info.checked = true end
            end
            UIDropDownMenu_AddButton(info, nivel)
        end
    end)

    -- Debajo de la lista desplegable (antes quedaba tapado por ella) y más claro, para leerse
    v.vacio = v:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    v.vacio:SetPoint('TOP', 0, -110)
    v.vacio:SetWidth(220)
    v.vacio:SetTextColor(0.8, 0.8, 0.8)
    v.vacio:SetText('Aquí se muestran las tiradas de botín de mazmorras y bandas')

    v.desplazar = CreateFrame('ScrollFrame', 'DFBotinDesplazar', v, 'FauxScrollFrameTemplate')
    v.desplazar:SetPoint('TOPLEFT', 8, -66)
    v.desplazar:SetPoint('BOTTOMRIGHT', -30, 30)
    DF.Herramientas.FondoBarra(v.desplazar)
    v.desplazar:SetScript('OnVerticalScroll', function(self, x)
        FauxScrollFrame_OnVerticalScroll(self, x, ALTO, function() v:Refrescar() end)
    end)
    v:SetScript('OnMouseWheel', function(_, delta)
        local barra = _G['DFBotinDesplazarScrollBar']
        if barra then barra:SetValue(barra:GetValue() - delta * ALTO) end
    end)

    v.filas = {}
    for i = 1, 20 do
        local f = CreateFrame('Button', nil, v)
        f:SetHeight(ALTO - 4)
        f:SetPoint('TOPLEFT', 8, -66 - (i - 1) * ALTO)
        f:SetPoint('RIGHT', v, 'RIGHT', -30, 0)
        f.fondo = f:CreateTexture(nil, 'BACKGROUND')
        f.fondo:SetAllPoints()
        f.fondo:SetTexture(1, 1, 1, 0.05)
        f.elegida = f:CreateTexture(nil, 'BORDER')
        f.elegida:SetAllPoints()
        f.elegida:SetTexture(1, 0.82, 0, 0.18)
        f:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
        f.icono = f:CreateTexture(nil, 'ARTWORK')
        f.icono:SetWidth(ALTO - 8)
        f.icono:SetHeight(ALTO - 8)
        f.icono:SetPoint('LEFT', 2, 0)
        f.nombre = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
        f.nombre:SetPoint('TOPLEFT', f.icono, 'TOPRIGHT', 6, -2)
        f.nombre:SetPoint('RIGHT', -4, 0)
        f.nombre:SetJustifyH('LEFT')
        f.ganador = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
        f.ganador:SetPoint('BOTTOMLEFT', f.icono, 'BOTTOMRIGHT', 6, 2)
        f.ganador:SetJustifyH('LEFT')
        f.seccion = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
        f.seccion:SetPoint('BOTTOMLEFT', 2, 4)
        f:RegisterForClicks('LeftButtonUp')
        f:SetScript('OnClick', function(self)
            local e = self.fila and self.fila.entrada
            if not e then return end
            if IsModifiedClick('CHATLINK') and ChatEdit_InsertLink then ChatEdit_InsertLink(e.enlace) return end
            if v.detalle.entrada == e then
                v.detalle.entrada = nil
                v.detalle:Hide()
            else
                v.detalle.entrada = e
                v.detalle:Show()
            end
            v:Refrescar()
        end)
        f:SetScript('OnEnter', function(self)
            local e = self.fila and self.fila.entrada
            if not e then return end
            GameTooltip:SetOwner(self, 'ANCHOR_LEFT')
            GameTooltip:SetHyperlink(e.enlace:match('|H(item:[^|]+)|h') or e.enlace)
            if e.ref then GameTooltip:AddLine('Referencia: ' .. e.ref, 0.6, 0.6, 0.6) end
            if e.entregado then GameTooltip:AddLine('Se le entregó a ' .. e.entregado, 0.6, 0.6, 0.6) end
            GameTooltip:Show()
        end)
        f:SetScript('OnLeave', function() GameTooltip:Hide() end)
        v.filas[i] = f
    end

    local borrar = CreateFrame('Button', nil, v, 'UIPanelButtonTemplate')
    borrar:SetWidth(70)
    borrar:SetHeight(18)
    borrar:SetPoint('BOTTOMRIGHT', -8, 8)
    borrar:SetText('Borrar')
    borrar:SetScript('OnClick', function() StaticPopup_Show('DF_BORRAR_BOTIN') end)
    -- Compartir el botín del encuentro elegido en banda, grupo, decir o hermandad
    local compartir = CreateFrame('Button', nil, v, 'UIPanelButtonTemplate')
    compartir:SetWidth(90)
    compartir:SetHeight(18)
    compartir:SetPoint('BOTTOMLEFT', 8, 8)
    compartir:SetText('Compartir')
    compartir:SetScript('OnClick', function(self) DF.Herramientas.MenuCompartir(self, Botin.Lineas) end)
    v.compartir = compartir
    -- Cambiar el tamaño desde la esquina (se guarda)
    DF.Herramientas.Agarre(v, 260, 250, function(self) if self.Refrescar then self:Refrescar() end end, function(self)
        db.ancho, db.alto = math.floor(self:GetWidth() + 0.5), math.floor(self:GetHeight() + 0.5)
    end)
    borrar:ClearAllPoints()
    borrar:SetPoint('BOTTOMRIGHT', -22, 8)

    v.detalle = CrearDetalle(v)

    function v:Refrescar()
        local filas, actual = Filas()
        local primero
        for _, x in ipairs(Encuentros()) do if x.clave == actual then primero = x end end
        UIDropDownMenu_SetText(self.menu, primero and (Titulo(primero) .. '  |cff999999' .. date('%H:%M', primero.primera) .. '|r') or 'Sin jefes todavía')
        self.vacio:SetText(#filas == 0 and 'Aquí se muestran las tiradas de botín de mazmorras y bandas' or '')
        -- El desplegable sigue el ancho de la ventana
        local ancho = self:GetWidth()
        if type(ancho) == 'number' then UIDropDownMenu_SetWidth(self.menu, math.max(150, ancho - 50)) end
        -- Las filas que caben según el alto de la ventana
        local alto = self:GetHeight()
        if type(alto) ~= 'number' then alto = db.alto or 510 end
        local visibles = math.max(1, math.min(#self.filas, math.floor((alto - 96) / ALTO)))
        FauxScrollFrame_Update(self.desplazar, #filas, visibles, ALTO)
        local desde = FauxScrollFrame_GetOffset(self.desplazar)
        for i, f in ipairs(self.filas) do
            local r = i <= visibles and filas[desde + i]
            f.fila = r
            if not r then
                f:Hide()
            elseif r.seccion then
                f.icono:Hide(); f.fondo:Hide(); f.elegida:Hide()
                f.nombre:SetText(''); f.ganador:SetText('')
                if DF.BotinDados then DF.BotinDados.Fila(f) end
                f.seccion:SetText(r.seccion)
                f:Show()
            else
                local e = r.entrada
                f.seccion:SetText('')
                f.icono:SetTexture(GetItemIcon and GetItemIcon(e.enlace) or select(10, GetItemInfo(e.enlace)))
                f.icono:Show(); f.fondo:Show()
                if e.todosPasaron then f.icono:SetVertexColor(0.6, 0.6, 0.6) else f.icono:SetVertexColor(1, 1, 1) end
                f.nombre:SetText((e.enlace:gsub('[%[%]]', '')))
                f.ganador:SetText(Resultado(e))
                if DF.BotinDados then DF.BotinDados.Fila(f, e) end
                if self.detalle.entrada == e then f.elegida:Show() else f.elegida:Hide() end
                f:Show()
            end
        end
        if self.detalle:IsShown() then self.detalle:Refrescar() end
    end
    v:SetScript('OnShow', function(self)
        self.quieta = 0
        self:SetAlpha(1)
        self:Refrescar()
    end)
    -- Sin el ratón encima se vuelve casi transparente; si se abrió sola y no se
    -- usa, se oculta al rato. Al pasar el ratón vuelve a verse entera
    v.quieta = 0
    v:SetScript('OnUpdate', function(self, dt)
        local encima = MouseIsOver(self) or (self.detalle:IsShown() and MouseIsOver(self.detalle))
            or (DropDownList1 and DropDownList1:IsShown())
        if encima then
            self.quieta = 0
            self.automatica = false
            if self:GetAlpha() < 1 then self:SetAlpha(1) end
            return
        end
        self.quieta = self.quieta + dt
        local alfa = (db.alfa or 35) / 100
        if self.quieta > 3 and self:GetAlpha() > alfa then self:SetAlpha(math.max(alfa, self:GetAlpha() - dt * 2)) end
        if self.automatica and (db.cierre or 0) > 0 and self.quieta > db.cierre then self:Hide() end
    end)
    v:Hide()
    return v
end

StaticPopupDialogs['DF_BORRAR_BOTIN'] = {
    text = '¿Borrar todo el historial de botín?',
    button1 = 'Borrar', button2 = 'Cancelar',
    OnAccept = function()
        for i = #historial, 1, -1 do historial[i] = nil end
        encuentro = nil
        if Botin.ventana then Botin.ventana.detalle.entrada = nil; Botin.ventana.detalle:Hide() end
        Refrescar()
    end,
    timeout = 0, whileDead = 1, hideOnEscape = 1,
}

-- Lo que se comparte: el botín del encuentro que se está viendo
-- Para la ventana de dados (BotinDados)
Botin.Marco, Botin.Jugadores, Botin.Color = Marco, Jugadores, Color

function Botin.Lineas()
    local filas, clave = Filas()
    local lineas, cabecera = {}, nil
    for _, x in ipairs(Encuentros()) do if x.clave == clave then cabecera = x end end
    for _, r in ipairs(filas) do
        if r.entrada then lineas[#lineas + 1] = r.entrada.enlace .. ': ' .. ResultadoPlano(r.entrada)
            .. (r.entrada.ref and (' [ref. ' .. r.entrada.ref .. ']') or '') end
    end
    if #lineas == 0 then return {} end
    table.insert(lineas, 1, 'Retail UI - Botín de ' .. (cabecera and Titulo(cabecera) or '?')
        .. (cabecera and (' (' .. date('%H:%M', cabecera.primera) .. ')') or '') .. ':')
    return lineas
end

-- automatica: se abrió sola porque cayó algo (entonces se oculta sola si no se usa)
function Botin.Abrir(mostrar, automatica)
    if not db then return end
    Botin.ventana = Botin.ventana or CrearVentana()
    local v = Botin.ventana
    if mostrar or not v:IsShown() then
        if automatica then
            -- Muestra el encuentro nuevo, salvo que la estés mirando
            if not v:IsShown() then encuentro = nil end
            if not v:IsShown() then v.automatica = true end
        else
            v.automatica = false
        end
        v.quieta = 0
        v:Show()
        v:SetAlpha(1)
        v:Refrescar()
    else
        v:Hide()
    end
end

-----------------------------------
-- Arranque

local function Iniciar()
    if db or not DF.db then return db end
    espacio = DF.db:RegisterNamespace('Botin', PREDETERMINADO)
    db = espacio.profile
    historial = espacio.global.historial
    -- Quita los emblemas que se guardaron antes de ignorarlos
    for i = #historial, 1, -1 do
        if historial[i].enlace and Botin.Ignorado(historial[i].enlace) then table.remove(historial, i) end
    end
    Botin.UnirRepartos()
    return db
end

function Botin.Ajustes() return Iniciar() end

function Botin.Cambiar(campo, valor)
    if not Iniciar() then return end
    db[campo] = valor
end

local eventos = CreateFrame('Frame')
for _, e in ipairs({ 'PLAYER_LOGIN', 'START_LOOT_ROLL', 'CHAT_MSG_LOOT', 'CHAT_MSG_SYSTEM', 'CHAT_MSG_RAID', 'CHAT_MSG_RAID_LEADER',
    'CHAT_MSG_RAID_WARNING', 'CHAT_MSG_PARTY', 'CHAT_MSG_PARTY_LEADER', 'LOOT_OPENED', 'COMBAT_LOG_EVENT_UNFILTERED' }) do
    eventos:RegisterEvent(e)
end
for _, e in ipairs({ 'CHAT_MSG_COMBAT_HOSTILE_DEATH', 'CHAT_MSG_RAID_BOSS_EMOTE', 'CHAT_MSG_BG_SYSTEM_NEUTRAL' }) do eventos:RegisterEvent(e) end
eventos:SetScript('OnEvent', function(_, evento, a1, a2, a3, a4, a5, a6, a7, a8)
    if not Iniciar() or not db.activado then return end
    if evento == 'START_LOOT_ROLL' then
        Botin.Tirada(a1)
    elseif evento == 'CHAT_MSG_LOOT' then
        Botin.Mensaje(a1)
    elseif evento == 'CHAT_MSG_SYSTEM' then
        if Botin.Referencia(a1) then
            Refrescar()
        elseif not Botin.Victoria(a1) then
            Botin.Sistema(a1)
        end
    elseif evento == 'CHAT_MSG_COMBAT_HOSTILE_DEATH' or evento == 'CHAT_MSG_RAID_BOSS_EMOTE' or evento == 'CHAT_MSG_BG_SYSTEM_NEUTRAL' then
        Botin.Victoria(a1)
    elseif evento == 'LOOT_OPENED' then
        if EsJefe('target') and UnitIsDead('target') then Derrotado(UnitName('target')) end
        Botin.Cadaver()
    elseif evento == 'COMBAT_LOG_EVENT_UNFILTERED' then
        -- 3.3.5: hora, suceso, origen (guid, nombre, banderas), destino (guid, nombre, banderas)
        if a2 == 'UNIT_DIED' then
            Botin.Murio(a6, a7)
        end
    elseif evento ~= 'PLAYER_LOGIN' then
        Botin.Anuncio(a1, a2, evento)
    end
end)

SLASH_DFBOTIN1 = '/botin'
SLASH_DFBOTIN2 = '/loot'
SlashCmdList['DFBOTIN'] = function() Botin.Abrir() end
