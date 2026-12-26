-- Casa de subastas: la sesión con el subastador, las consultas al servidor y la compra segura.
-- No dibuja nada: la ventana está en SubastasVentana.lua, la confirmación en SubastasDialogo.lua y cada
-- pestaña en su archivo (SubastasComprar, SubastasVender y SubastasMias).
-- Las comodidades (leer todas las páginas, precio por unidad) siguen ideas de Auctionator; código propio.
--  * El juego limita el ritmo de las consultas (CanSendAuctionQuery) y las da de 50 en 50.
--  * Comprar, pujar, publicar y cancelar: siempre un clic por operación. Al comprar, pujar o
--    cancelar, justo antes se comprueba que en la lista del juego sigue estando el mismo objeto, con
--    la misma cantidad y el mismo precio.
-- Se puede quitar (con sus otros archivos Subastas*.lua): vuelve la ventana clásica del juego.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local S = {}
DF.Subastas = S

local POR_PAGINA = 50
local ESPERA_DATOS = 3      -- segundos que se da a los objetos que llegan sin nombre
local ESPERA_DUENO = 1      -- y a los nombres de los vendedores
local ESPERA_REPETIDA = 2   -- si llega otra vez la página anterior, se espera a la buena
local SIN_RESPUESTA = 10
local INTENTOS = 3
local REPASO = 0.2
S.POR_PAGINA = POR_PAGINA

local db
local reloj = CreateFrame('Frame')
S.Reloj = reloj

-----------------------------------
-- Ajustes

local function Iniciar()
    if db or not DF.db then return db end
    db = DF.db:RegisterNamespace('Subastas', { profile = { activado = true, escala = 1, duracion = 2, precios = {} } }).profile
    return db
end

function S.Ajustes() return Iniciar() end
function S.Activo() return Iniciar() and db.activado and S.Mostrar and true or false end

-- El juego abre su ventana cuando UIParent recibe este aviso: con la nuestra, no lo recibe
local function Aplicar()
    if not Iniciar() then return end
    if S.Activo() then
        UIParent:UnregisterEvent('AUCTION_HOUSE_SHOW')
    else
        UIParent:RegisterEvent('AUCTION_HOUSE_SHOW')
    end
end

function S.Cambiar(campo, valor)
    if not Iniciar() then return end
    db[campo] = valor
    local v = S.Ventana and S.Ventana()
    if campo == 'escala' and v then v:SetScale(valor) end
    if campo == 'activado' then
        Aplicar()
        if not valor and v and v:IsShown() then v:Hide() end
    end
end

-----------------------------------
-- Leer la lista del juego

local function Yo() return UnitName('player') end

-- De un enlace: lo que distingue al objeto, y su clave (número y sufijo) para agrupar
function S.Clave(enlace)
    local cadena = enlace:match('item:[%-%d:]+') or enlace
    -- El último número es el nivel de quien mira: no distingue objetos
    local objeto = cadena:match('^(item:%-?%d+:%-?%d+:%-?%d+:%-?%d+:%-?%d+:%-?%d+:%-?%d+:%-?%d+)') or cadena
    local id, sufijo = cadena:match('^item:(%-?%d+):%-?%d+:%-?%d+:%-?%d+:%-?%d+:%-?%d+:(%-?%d+)')
    id = tonumber(id or cadena:match('^item:(%d+)'))
    return (id or objeto) .. ':' .. (sufijo or '0'), objeto, id
end

-- Una subasta de la página que tiene ahora el juego; nil si aún no llegaron sus datos.
-- tipo: 'list' (la búsqueda), 'owner' (las tuyas) o 'bidder' (donde pujaste)
function S.Leer(i, tipo)
    tipo = tipo or 'list'
    local nombre, icono, cantidad, calidad, _, nivel, minima, incremento, compra, puja, mejor, dueno, vendida =
        GetAuctionItemInfo(tipo, i)
    local enlace = GetAuctionItemLink(tipo, i)
    if tipo == 'owner' then cantidad = math.max(1, cantidad or 1) end -- de las vendidas no siempre lo dice
    if not nombre or nombre == '' or not enlace or not cantidad or cantidad < 1 then return end
    local clave, objeto, id = S.Clave(enlace)
    return {
        tipo = tipo, nombre = nombre, icono = icono, cantidad = cantidad, calidad = calidad, nivel = nivel,
        minima = minima or 0, incremento = incremento or 0, compra = compra or 0, puja = puja or 0,
        mejor = mejor and true or false, postor = mejor, dueno = dueno,
        mia = tipo == 'owner' or dueno ~= nil and dueno == Yo(), vendida = vendida == 1,
        tiempo = GetAuctionItemTimeLeft(tipo, i), enlace = enlace, objeto = objeto, id = id, clave = clave,
    }
end

-- Todas las de una de tus listas, cuántas dice el servidor que hay y cuántas tiene el juego (puede
-- faltar el nombre de alguna)
function S.LeerLista(tipo)
    local n, total = GetNumAuctionItems(tipo)
    local t = {}
    for i = 1, n or 0 do t[#t + 1] = S.Leer(i, tipo) end
    return t, total or n or 0, n or 0
end

-- Lo mínimo que se puede pujar (nunca más que el precio de compra)
function S.SiguientePuja(a)
    local n = a.puja > 0 and a.puja + a.incremento or a.minima
    if a.compra > 0 and n > a.compra then n = a.compra end
    return n
end

local function LeerPagina()
    local n, total = GetNumAuctionItems('list')
    n = n or 0
    local lista, faltan, sinDueno, huella = {}, 0, false, {}
    for i = 1, n do
        local a = S.Leer(i)
        if a then
            lista[#lista + 1] = a
            if not a.dueno then sinDueno = true end
            huella[i] = a.objeto .. '|' .. a.cantidad .. '|' .. a.minima .. '|' .. a.compra .. '|' .. a.puja
        else
            faltan = faltan + 1
            huella[i] = '?'
        end
    end
    return lista, n, total or n, faltan, sinDueno, table.concat(huella, '\n')
end

-----------------------------------
-- Consultas, una a la vez

local trabajo      -- la búsqueda en curso
local operacion    -- la compra o puja que espera respuesta
local ultima = {}  -- la última página leída
local fiable = false -- la lista del juego es la que se leyó (tras comprar deja de serlo)

local function Andar() if trabajo or operacion then reloj:Show() else reloj:Hide() end end

local function Terminar(motivo)
    local t = trabajo
    if not t then return end
    trabajo = nil
    Andar()
    if t.alFin then t.alFin(motivo, t.info) end
end

function S.Ocupado() return trabajo ~= nil end
function S.Parar() Terminar('parada') end

-- consulta = { nombre, min, max, inv, clase, sub, usable, calidad }
-- alPagina(lista, info) con cada página; alFin(motivo, info) una vez. Motivos: 'fin', 'limite' (hay más),
-- 'parada' (la paró alguien u otra búsqueda), 'sinrespuesta', 'cerrada'
function S.Pedir(consulta, pagina, maximo, alPagina, alFin)
    Terminar('parada')
    if not S.abierta then
        if alFin then alFin('cerrada') end
        return
    end
    trabajo = { consulta = consulta, pagina = pagina or 0, maximo = maximo, alPagina = alPagina, alFin = alFin,
        leidas = 0, intentos = 0, t = 0 }
    Andar()
end

local function Enviar()
    local t, c = trabajo, trabajo.consulta
    t.pedida, t.t, t.llego, t.repaso = true, 0, nil, 0
    fiable = false
    -- Sin filtro es nil: un 0 en la calidad pediría solo los grises
    QueryAuctionItems(c.nombre or '', c.min, c.max, c.inv, c.clase, c.sub, t.pagina, c.usable and 1 or nil, c.calidad)
end

local function Revisar()
    local t = trabajo
    local lista, n, total, faltan, sinDueno, huella = LeerPagina()
    if faltan > 0 and t.llego < ESPERA_DATOS then return end
    if sinDueno and t.llego < ESPERA_DUENO then return end
    -- ¿Es todavía la página de antes? Pasa si llegan tarde los nombres que le faltaban
    if n > 0 and huella == ultima.huella and (t.leidas > 0 or ultima.incompleta) and t.llego < ESPERA_REPETIDA then return end
    ultima = { huella = huella, incompleta = sinDueno or faltan > 0 }
    fiable = true
    t.pedida, t.intentos, t.leidas = nil, 0, t.leidas + 1
    for _, a in ipairs(lista) do a.consulta, a.pagina = t.consulta, t.pagina end
    t.info = { pagina = t.pagina, paginas = math.ceil(total / POR_PAGINA), total = total, siguiente = t.pagina + 1 }
    if t.alPagina then t.alPagina(lista, t.info) end
    if trabajo ~= t then return end -- quien la recibió ya pidió otra cosa
    if n < POR_PAGINA or (t.pagina + 1) * POR_PAGINA >= total then return Terminar('fin') end
    if t.maximo and t.leidas >= t.maximo then return Terminar('limite') end
    t.pagina, t.t = t.pagina + 1, 0
end

-----------------------------------
-- Comprar y pujar

-- La misma subasta: objeto, cantidad y precio de compra; para pujar, también las pujas
local function EsLaMisma(a, b, modo)
    if a.objeto ~= b.objeto or a.cantidad ~= b.cantidad or a.compra ~= b.compra then return false end
    if modo == 'cancelar' then return b.mia and not b.vendida and a.minima == b.minima and a.puja == b.puja end
    if b.mia then return false end
    if modo == 'puja' then return a.minima == b.minima and a.puja == b.puja and not b.mejor end
    return a.compra > 0
end

local function Localizar(a, modo)
    local tipo = a.tipo or 'list'
    if tipo == 'list' and not fiable then return end
    for i = 1, (GetNumAuctionItems(tipo)) or 0 do
        local b = S.Leer(i, tipo)
        if b and EsLaMisma(a, b, modo) then return i, b end
    end
end

-- Busca la subasta en su página y, si se movió, en las de al lado. alListo(encontrada, motivo)
function S.Preparar(a, modo, alListo)
    if Localizar(a, modo) then return alListo(true) end
    if a.tipo and a.tipo ~= 'list' then return alListo(false, 'noesta') end
    local p = a.pagina or 0
    local paginas = { p }
    if p > 0 then paginas[#paginas + 1] = p - 1 end
    paginas[#paginas + 1] = p + 1
    local function Probar(k)
        if not paginas[k] then return alListo(false, 'noesta') end
        S.Pedir(a.consulta, paginas[k], 1, nil, function(motivo)
            if motivo ~= 'fin' and motivo ~= 'limite' then return alListo(false, motivo) end
            if Localizar(a, modo) then a.pagina = paginas[k] return alListo(true) end
            Probar(k + 1)
        end)
    end
    Probar(1)
end

local ERRORES = {}
for _, n in ipairs({ 'ERR_ITEM_NOT_FOUND', 'ERR_NOT_ENOUGH_MONEY', 'ERR_AUCTION_HIGHER_BID', 'ERR_AUCTION_BID_OWN',
    'ERR_AUCTION_DATABASE_ERROR', 'ERR_AUCTION_MIN_BID', 'ERR_AUCTION_BID_INCREMENT', 'ERR_RESTRICTED_ACCOUNT',
    'ERR_AUCTION_BAG', 'ERR_AUCTION_BOUND_ITEM', 'ERR_AUCTION_CONJURED_ITEM', 'ERR_AUCTION_LIMITED_DURATION_ITEM',
    'ERR_AUCTION_LOOT_ITEM', 'ERR_AUCTION_QUEST_ITEM', 'ERR_AUCTION_REPAIR_ITEM', 'ERR_AUCTION_USED_CHARGES',
    'ERR_AUCTION_WRAPPED_ITEM' }) do
    if _G[n] then ERRORES[_G[n]] = true end
end

local function Resolver(bien, texto)
    local o = operacion
    if not o then return end
    operacion = nil
    fiable = false -- la lista del juego puede seguir enseñando lo que ya se compró
    Andar()
    o.alFin(bien, texto)
end

function S.Operando() return operacion ~= nil end

-- Se llama solo desde el clic de la persona. Devuelve true si se mandó; si no, false y el motivo
function S.Confirmar(a, modo, importe, alFin)
    if operacion then return false, 'ocupado' end
    if not S.abierta then return false, 'cerrada' end
    local i, b = Localizar(a, modo)
    if not i then return false, 'cambio' end
    if modo == 'compra' then
        if importe ~= b.compra then return false, 'cambio' end
    elseif importe < S.SiguientePuja(b) or (b.compra > 0 and importe >= b.compra) then
        return false, 'importe'
    end
    if importe <= 0 or importe > GetMoney() then return false, 'dinero' end
    operacion = { alFin = alFin, t = 0, mensaje = ERR_AUCTION_BID_PLACED }
    Andar()
    PlaceAuctionBid(a.tipo or 'list', i, importe)
    return true
end

-- Cancelar una subasta con pujas cuesta el 5 % de la puja, como en la ventana del juego
function S.CostoCancelar(a) return a.puja > 0 and math.floor(a.puja * 0.05) or 0 end

-- También solo desde un clic
function S.Cancelar(a, alFin)
    if operacion then return false, 'ocupado' end
    if not S.abierta then return false, 'cerrada' end
    local i = Localizar(a, 'cancelar')
    if not i or not CanCancelAuction(i) then return false, i and 'noesta' or 'cambio' end
    if S.CostoCancelar(a) > GetMoney() then return false, 'dinero' end
    operacion = { alFin = alFin, t = 0, mensaje = ERR_AUCTION_REMOVED }
    Andar()
    CancelAuction(i)
    return true
end

-- Pone a la venta lo que hay en la casilla: montones iguales, que el juego publica de una vez.
-- Los precios son de cada montón. También solo desde un clic
function S.Publicar(puja, compra, duracion, tamano, montones, alPaso, alFin)
    if operacion or not S.abierta or not GetAuctionSellItemInfo() then return false end
    operacion = { alFin = alFin, alPaso = alPaso, t = 0, varios = montones > 1,
        mensaje = montones == 1 and ERR_AUCTION_STARTED or nil }
    Andar()
    StartAuction(puja, compra, duracion, tamano, montones)
    return true
end

-----------------------------------
-- Avisos del juego

reloj:Hide()
reloj:SetScript('OnUpdate', function(_, pasado)
    if operacion then
        operacion.t = operacion.t + pasado
        if operacion.t > SIN_RESPUESTA then
            Resolver(false, 'El servidor no respondió. Mira tus subastas, tu correo y tu dinero antes de repetir.')
        end
        return -- las consultas esperan a la respuesta
    end
    local t = trabajo
    if not t then return end
    t.t = t.t + pasado
    if not t.pedida then
        if CanSendAuctionQuery('list') then Enviar() end
        return
    end
    if t.llego then
        t.llego = t.llego + pasado
        t.repaso = t.repaso + pasado
        if t.repaso >= REPASO then t.repaso = 0; Revisar() end
    elseif t.t > SIN_RESPUESTA then
        t.intentos = t.intentos + 1
        t.pedida, t.t = nil, 0
        if t.intentos >= INTENTOS then Terminar('sinrespuesta') end
    end
end)

local eventos = CreateFrame('Frame')
S.Eventos = eventos
for _, e in ipairs({ 'PLAYER_LOGIN', 'AUCTION_HOUSE_SHOW', 'AUCTION_HOUSE_CLOSED', 'AUCTION_ITEM_LIST_UPDATE',
    'AUCTION_OWNED_LIST_UPDATE', 'AUCTION_BIDDER_LIST_UPDATE', 'AUCTION_MULTISELL_UPDATE', 'AUCTION_MULTISELL_FAILURE',
    'NEW_AUCTION_UPDATE', 'CHAT_MSG_SYSTEM', 'UI_ERROR_MESSAGE' }) do
    eventos:RegisterEvent(e)
end
eventos:SetScript('OnEvent', function(_, evento, texto, segundo)
    if evento == 'AUCTION_ITEM_LIST_UPDATE' then
        if trabajo and trabajo.pedida then
            trabajo.llego = trabajo.llego or 0
            Revisar()
        end
    elseif evento == 'CHAT_MSG_SYSTEM' then
        if operacion and texto and texto == operacion.mensaje then Resolver(true) end
        if operacion and operacion.varios and texto == ERR_AUCTION_STARTED then operacion.t = 0 end
    elseif evento == 'UI_ERROR_MESSAGE' then
        if operacion and ERRORES[texto] then Resolver(false, texto) end
    elseif evento == 'AUCTION_MULTISELL_UPDATE' then
        local o = operacion
        if o and o.varios then
            o.t = 0
            if o.alPaso then o.alPaso(texto, segundo) end
            if texto == segundo then Resolver(true) end
        end
    elseif evento == 'AUCTION_MULTISELL_FAILURE' then
        if operacion and operacion.varios then Resolver(false, 'Se interrumpió: puede que solo se publicara una parte. Míralo en Subastas.') end
    elseif evento == 'AUCTION_OWNED_LIST_UPDATE' then
        if S.AlCambiarLista then S.AlCambiarLista('owner') end
    elseif evento == 'AUCTION_BIDDER_LIST_UPDATE' then
        if S.AlCambiarLista then S.AlCambiarLista('bidder') end
    elseif evento == 'NEW_AUCTION_UPDATE' then
        if S.AlCambiarCasilla then S.AlCambiarCasilla() end
    elseif evento == 'PLAYER_LOGIN' then
        Aplicar()
    elseif evento == 'AUCTION_HOUSE_SHOW' then
        S.abierta, S.sesion = true, (S.sesion or 0) + 1
        fiable, ultima = false, {}
        if S.Activo() then S.Mostrar() end
    elseif evento == 'AUCTION_HOUSE_CLOSED' then
        S.abierta = false
        fiable = false
        if operacion then Resolver(false, 'La casa de subastas se cerró antes de la respuesta. Mira tus subastas, tu correo y tu dinero.') end
        Terminar('cerrada')
        if S.Ventana and S.Ventana() then S.Ventana():Hide() end
    end
end)
