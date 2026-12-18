-- Reputación de todos tus personajes: cómo va cada uno con cada facción. Aquí solo están los
-- datos; se ven en la pestaña Reputación (Reputacion.lua).
--  * Cada personaje se apunta al entrar con él, por reino. El juego separa cada cuenta.
--  * Las facciones se reconocen por su nombre (el juego de 3.3.5 no da su número).
--  * Lo que esconde una cabecera plegada no se puede leer: se conserva lo último que se vio.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Cuenta = {}
DF.ReputacionCuenta = Cuenta

local ESPERA = 0.3 -- segundos que se juntan los avisos del juego antes de guardar

-- personajes[reino][nombre] = { clase, facciones = { [faccion] = { nivel, valor, max } } }
-- valor y max: dentro del nivel (como «15.400 / 21.000»)
-- quitados[reino][nombre] = true: los que borraste a mano
local PREDETERMINADO = { global = { personajes = {}, quitados = {} } }
local db, reino, jugador

local function Iniciar()
    if db or not DF.db then return db end
    db = DF.db:RegisterNamespace('Reputacion', PREDETERMINADO).global
    reino, jugador = GetRealmName(), UnitName('player')
    db.personajes[reino] = db.personajes[reino] or {}
    if db.quitados[reino] then db.quitados[reino][jugador] = nil end
    return db
end

-- Guarda lo que se ve ahora de la reputación del personaje con el que juegas
function Cuenta.Guardar()
    if not Iniciar() or not GetNumFactions then return end
    local _, clase = UnitClass('player')
    local p = db.personajes[reino][jugador] or { facciones = {} }
    p.clase = clase
    for i = 1, GetNumFactions() do
        local nombre, _, nivel, minimo, maximo, valor, _, _, cabecera, _, tieneRep = GetFactionInfo(i)
        if nombre and (not cabecera or tieneRep) then
            p.facciones[nombre] = { nivel = nivel, valor = (valor or 0) - (minimo or 0), max = (maximo or 0) - (minimo or 0) }
        end
    end
    db.personajes[reino][jugador] = p
end

-- Cómo va cada personaje con una facción, de mejor a peor: { { nombre, clase, nivel, valor, max, yo } }
function Cuenta.Reparto(faccion)
    local l = {}
    if not Iniciar() then return l end
    for nombre, p in pairs(db.personajes[reino]) do
        local f = p.facciones[faccion]
        if f then
            l[#l + 1] = { nombre = nombre, clase = p.clase, nivel = f.nivel, valor = f.valor, max = f.max, yo = nombre == jugador }
        end
    end
    table.sort(l, function(a, b)
        if a.nivel ~= b.nivel then return a.nivel > b.nivel end
        if a.valor ~= b.valor then return a.valor > b.valor end
        return a.nombre < b.nombre
    end)
    return l
end

-- Deja de contar a un personaje (por si lo borraste). Vuelve si entras otra vez con él
function Cuenta.Quitar(nombre)
    if not Iniciar() or nombre == jugador then return false end
    db.personajes[reino][nombre] = nil
    db.quitados[reino] = db.quitados[reino] or {}
    db.quitados[reino][nombre] = true
    return true
end

-- El juego avisa muchas veces seguidas: se guarda una sola vez al rato
local eventos = CreateFrame('Frame')
local espera = false
eventos:RegisterEvent('PLAYER_ENTERING_WORLD')
eventos:RegisterEvent('UPDATE_FACTION')
local function Contar(self, pasado)
    espera = espera - pasado
    if espera > 0 then return end
    espera = false
    self:SetScript('OnUpdate', nil)
    Cuenta.Guardar()
    if Cuenta.AlGuardar then Cuenta.AlGuardar() end
end
eventos:SetScript('OnEvent', function(self)
    if espera then return end
    espera = ESPERA
    self:SetScript('OnUpdate', Contar)
end)
