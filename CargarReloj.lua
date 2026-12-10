-- (Ryuk) Se carga el reloj de Blizzard antes que nada. Si se cargaba a mitad de
-- RetailUI, el addon arrancaba antes de leer sus ajustes guardados y nunca
-- guardaba nada (ni las opciones ni el modo edicion).
if not IsAddOnLoaded('Blizzard_TimeManager') then LoadAddOn('Blizzard_TimeManager') end

-- Partes de Retail UI que se pueden apagar desde el menú (minimapa y barras de acción).
-- Sus archivos corren antes de que el juego lea los ajustes guardados, así que su
-- código se guarda aquí y se ejecuta al leer los ajustes, solo si la parte está activada.
local cola = {}
local apagadas = {}

function RetailUI_Diferir(parte, fn, ...)
    cola[#cola + 1] = { parte = parte, fn = fn, n = select('#', ...), ... }
end

-- true si la parte quedó apagada en el perfil de este personaje
function RetailUI_Apagada(parte)
    return apagadas[parte] == true
end

local function Leer()
    local sv = _G.RetailUIDB
    if type(sv) ~= 'table' then return end
    local clave = (UnitName('player') or '') .. ' - ' .. (GetRealmName() or '')
    local perfil = (type(sv.profileKeys) == 'table' and sv.profileKeys[clave]) or 'Default'
    local p = type(sv.profiles) == 'table' and sv.profiles[perfil]
    local m = type(p) == 'table' and p.modules
    if type(m) ~= 'table' then return end
    for _, parte in ipairs({ 'Minimapa', 'Barras' }) do
        if m[parte] == false then apagadas[parte] = true end
    end
end

local f = CreateFrame('Frame')
f:RegisterEvent('ADDON_LOADED')
f:SetScript('OnEvent', function(self, _, nombre)
    if nombre ~= 'RetailUI' then return end
    self:UnregisterEvent('ADDON_LOADED')
    pcall(Leer)
    local espacios = {}
    for _, c in ipairs(cola) do
        if not apagadas[c.parte] then
            local ok, err = pcall(c.fn, unpack(c, 1, c.n))
            if not ok then geterrorhandler()(err) end
            if type(c[2]) == 'table' then espacios[c[2]] = true end
        end
    end
    cola = nil
    -- Lo que esas partes esperaban de este mismo aviso de carga se les da ahora
    for ns in pairs(espacios) do
        local paquete = ns.package
        if paquete and paquete.events and paquete.fire_event then
            local ok, err = pcall(paquete.fire_event, paquete.events, 'ADDON_LOADED', 'RetailUI')
            if not ok then geterrorhandler()(err) end
        end
    end
end)
