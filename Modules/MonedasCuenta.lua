-- Monedas y oro de todos tus personajes (idea de RyukMonedas, de Ryuk, basado en
-- FrostWatch, TriumphWatch y ShardWatch, de Auz). Aquí solo están los datos; se ven en la
-- pestaña Monedas (Monedas.lua).
--  * Cada personaje se apunta al entrar con él. Los personajes se guardan por reino: los
--    emblemas no pasan de un reino a otro. El juego separa los datos de cada cuenta.
--  * Una moneda se reconoce por el número de su objeto; las que no son objetos tienen las
--    claves 'honor', 'arena' y 'oro'.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Cuenta = {}
DF.MonedasCuenta = Cuenta

local ESPERA = 0.5 -- segundos que se juntan los avisos del juego antes de guardar

-- personajes[reino][nombre] = { clase, dinero, monedas = { [clave] = cantidad } }
-- monedas[clave] = { nombre, icono, categoria }; orden = claves según van apareciendo
-- quitados[reino][nombre] = true: los que borraste a mano
local PREDETERMINADO = { global = { personajes = {}, monedas = {}, orden = {}, quitados = {} } }
local db, reino, jugador

local function Clave(especial, id)
    if especial == 1 then return 'arena' end
    if especial == 2 then return 'honor' end
    if id and id > 0 then return id end
end
Cuenta.Clave = Clave

local function Icono(clave, icono)
    if clave == 'arena' then return 'Interface\\PVPFrame\\PVP-ArenaPoints-Icon' end
    if clave == 'honor' then return 'Interface\\PVPFrame\\PVP-Currency-' .. (UnitFactionGroup('player') or 'Alliance') end
    return icono or (type(clave) == 'number' and GetItemIcon and GetItemIcon(clave)) or 'Interface\\Icons\\INV_Misc_QuestionMark'
end
Cuenta.Icono = Icono

local function Apuntar(clave, nombre, icono, categoria)
    local m = db.monedas[clave]
    if not m then
        m = {}
        db.monedas[clave] = m
        db.orden[#db.orden + 1] = clave
    end
    m.nombre, m.icono, m.categoria = nombre, icono, categoria
end

-- Lo que ya tenía guardado RyukMonedas, si está activado: solo los personajes que faltan
local function Traer()
    local r = _G['RyukMonedasDB']
    if type(r) ~= 'table' or type(r.personajes) ~= 'table' then return end
    for _, clave in ipairs(r.orden or {}) do
        local m = r.monedas and r.monedas[clave]
        if m and not db.monedas[clave] then Apuntar(clave, m.nombre, m.icono, m.categoria) end
    end
    for otroReino, lista in pairs(r.personajes) do
        db.personajes[otroReino] = db.personajes[otroReino] or {}
        local quitados = db.quitados[otroReino] or {}
        for nombre, p in pairs(lista) do
            if not db.personajes[otroReino][nombre] and not quitados[nombre] then
                local copia = { clase = p.clase, dinero = p.dinero or 0, monedas = {} }
                for clave, n in pairs(p.monedas or {}) do copia.monedas[clave] = n end
                db.personajes[otroReino][nombre] = copia
            end
        end
    end
end

local function Iniciar()
    if db or not DF.db then return db end
    db = DF.db:RegisterNamespace('Monedas', PREDETERMINADO).global
    reino, jugador = GetRealmName(), UnitName('player')
    db.personajes[reino] = db.personajes[reino] or {}
    if db.quitados[reino] then db.quitados[reino][jugador] = nil end
    Traer()
    return db
end

-- Una moneda que no está en la lista del juego: su categoría está plegada, o no tiene
local function FueraDeLista(clave, antes)
    if clave == 'honor' then return GetHonorCurrency and GetHonorCurrency() or antes end
    if clave == 'arena' then return GetArenaCurrency and GetArenaCurrency() or antes end
    return GetItemCount and GetItemCount(clave) or antes
end

-- Guarda lo que tiene ahora el personaje con el que juegas
function Cuenta.Guardar()
    if not Iniciar() or not GetCurrencyListSize then return end
    local enLista, categoria = {}, nil
    for i = 1, GetCurrencyListSize() do
        local nombre, cabecera, _, _, _, cantidad, especial, icono, id = GetCurrencyListInfo(i)
        if cabecera then
            categoria = nombre
        else
            local clave = Clave(especial, id)
            if clave then
                Apuntar(clave, nombre, Icono(clave, icono), categoria)
                enLista[clave] = cantidad or 0
            end
        end
    end
    local antes = db.personajes[reino][jugador]
    local _, clase = UnitClass('player')
    local p = { clase = clase, dinero = GetMoney(), monedas = {} }
    for _, clave in ipairs(db.orden) do
        p.monedas[clave] = enLista[clave] or FueraDeLista(clave, antes and antes.monedas[clave] or 0) or 0
    end
    db.personajes[reino][jugador] = p
end

local function Cantidad(p, clave)
    if clave == 'oro' then return p.dinero or 0 end
    return p.monedas[clave] or 0
end

-- Quién tiene una moneda, de más a menos: { { nombre, clase, cantidad, yo } }, total, cuántos la tienen
function Cuenta.Reparto(clave)
    local l, total, con = {}, 0, 0
    if not Iniciar() then return l, total, con end
    for nombre, p in pairs(db.personajes[reino]) do
        local n = Cantidad(p, clave)
        l[#l + 1] = { nombre = nombre, clase = p.clase, cantidad = n, yo = nombre == jugador }
        total = total + n
        if n > 0 then con = con + 1 end
    end
    table.sort(l, function(a, b)
        if a.cantidad ~= b.cantidad then return a.cantidad > b.cantidad end
        return a.nombre < b.nombre
    end)
    return l, total, con
end

function Cuenta.Total(clave)
    local _, total = Cuenta.Reparto(clave)
    return total
end

-- Oro de los personajes de los otros reinos de la cuenta
function Cuenta.OroFuera()
    local total = 0
    if not Iniciar() then return total end
    for otro, lista in pairs(db.personajes) do
        if otro ~= reino then
            for _, p in pairs(lista) do total = total + (p.dinero or 0) end
        end
    end
    return total
end

-- Todas las monedas vistas en la cuenta: { { clave, nombre, icono, categoria } }
function Cuenta.Conocidas()
    local l = {}
    if not Iniciar() then return l end
    for _, clave in ipairs(db.orden) do
        local m = db.monedas[clave]
        l[#l + 1] = { clave = clave, nombre = m.nombre, icono = Icono(clave, m.icono), categoria = m.categoria }
    end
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

-----------------------------------
-- El juego avisa muchas veces seguidas: se guarda una sola vez al rato

local eventos = CreateFrame('Frame')
local espera = false
for _, e in ipairs({ 'PLAYER_ENTERING_WORLD', 'PLAYER_MONEY', 'BAG_UPDATE', 'CURRENCY_DISPLAY_UPDATE', 'HONOR_CURRENCY_UPDATE' }) do
    eventos:RegisterEvent(e)
end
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
