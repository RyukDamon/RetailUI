-- Recorrido real para la flecha estimada (MapaPropioFlecha.lua), leído del minimapa.
-- El juego no da tu posición en las mazmorras antiguas, pero un «ping» del minimapa se queda
-- fijo en el suelo y el juego dice dónde queda respecto a ti (Minimap:GetPingPosition). Así se
-- sabe cuánto te moviste de verdad: si chocas con una pared, el ping no se mueve y la flecha
-- tampoco.
--  * Yendo solo, al entrar se hace un ping en tu sitio, sin sonido ni dibujo.
--  * En grupo no se hace (lo verían los demás), pero se aprovecha cualquier ping del minimapa:
--    basta con un clic tuyo o de otro en el minimapa.
--  * Sin ping, la flecha calcula el recorrido como antes.
-- Se puede quitar: sin este archivo, la flecha solo calcula.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Flecha = DF.Mapa and DF.Mapa.FlechaPropia
if not (Flecha and Minimap and Minimap.GetPingPosition) then return end

local Ping = {}
Flecha.Ping = Ping

-- Lo que mide de lado a lado el minimapa en cada zoom, en metros del mundo (bajo techo y al aire libre)
local DENTRO = { 300, 240, 180, 120, 80, 50 }
local FUERA = { 466 + 2 / 3, 400, 333 + 1 / 3, 266 + 2 / 3, 200, 133 + 1 / 3 }
local SALTO = 30       -- más que esto de un cuadro a otro es un ping nuevo, no un paso
local SIN_MOVER = 6    -- segundos «corriendo» sin que el ping se mueva: se deja de creer en él
local ENTRE_PINGS = 10 -- segundos como mínimo entre dos pings propios

local activo = false   -- hay un ping que seguir
local base, clave      -- última lectura (metros) y el zoom con el que se hizo
local quieto = 0       -- segundos corriendo sin que el ping se mueva
local factor = 1       -- corrección de la escala, aprendida al andar
local silencio = false -- el próximo ping es nuestro: sin sonido ni dibujo
local ultimo = -100    -- cuándo se hizo el último ping propio

local function Ahora() return GetTime and GetTime() or 0 end

-- Dónde queda el ping respecto a ti, en metros: este y norte
local function Lectura()
    local px, py = Minimap:GetPingPosition()
    if not px or not py then return end
    local zoom = (Minimap.GetZoom and Minimap:GetZoom() or 0) + 1
    local techo = not IsIndoors or IsIndoors() and true or false
    local ancho = ((techo and DENTRO or FUERA)[zoom] or DENTRO[1]) * factor
    local e, n = px * ancho, py * ancho
    -- Con el minimapa girando, arriba es hacia donde miras: se vuelve al norte
    if GetCVar and GetCVar('rotateMinimap') == '1' and GetPlayerFacing then
        local f = GetPlayerFacing() or 0
        local c, s = math.cos(f), math.sin(f)
        e, n = e * c - n * s, e * s + n * c
    end
    return e, n, zoom .. (techo and 'd' or 'f')
end

local function Solo()
    return (GetNumPartyMembers and GetNumPartyMembers() or 0) == 0 and (GetNumRaidMembers and GetNumRaidMembers() or 0) == 0
end

-- Hace un ping en tu sitio (solo si vas solo y no se hizo hace poco)
function Ping.Hacer()
    if not Solo() or not Minimap.PingLocation or Ahora() - ultimo < ENTRE_PINGS then return false end
    ultimo = Ahora()
    silencio = true
    Minimap:PingLocation(0, 0) -- se sigue cuando el juego lo confirme (MINIMAP_PING)
    return true
end

-- Hay un ping nuevo: se sigue desde la próxima lectura
function Ping.Empezar()
    activo, base, clave, quieto = true, nil, nil, 0
end

function Ping.Activo() return activo end

-- Cuánto te moviste desde la última vez: metros hacia el norte (+X del mundo) y hacia el
-- oeste (+Y). Nada si no hay ping que seguir (entonces la flecha calcula)
function Ping.Medir(dt, velocidad)
    if silencio and Ahora() - ultimo > 2 then silencio = false end
    if not activo then
        if (velocidad or 0) > 0 then Ping.Hacer() end -- se reintenta (cada ENTRE_PINGS)
        return
    end
    local e, n, c = Lectura()
    if not e then return end
    if not base or c ~= clave then -- primera lectura o cambió el zoom: se empieza de aquí
        base, clave = { e, n }, c
        return 0, 0
    end
    local de, dn = e - base[1], n - base[2]
    base[1], base[2] = e, n
    local d = math.sqrt(de * de + dn * dn)
    if d > SALTO then return 0, 0 end
    if d < 0.001 then
        if (velocidad or 0) > 0 then
            quieto = quieto + dt
            if quieto > SIN_MOVER then -- demasiado rato: puede que el ping ya no esté
                activo = false
                return
            end
        end
        return 0, 0
    end
    quieto = 0
    -- La escala se ajusta poco a poco con la velocidad (por si el lugar no es bajo techo)
    if (velocidad or 0) > 0 and dt > 0 then
        local r = velocidad * dt / d
        if r > 0.6 and r < 1.6 then factor = math.max(0.5, math.min(2, factor * (1 + 0.01 * (r - 1)))) end
    end
    -- El ping se mueve al revés que tú
    return -dn, de
end

-- Nuestro ping no suena ni se dibuja
if MinimapPing and MinimapPing.GetScript then
    local original = MinimapPing:GetScript('OnEvent')
    MinimapPing:SetScript('OnEvent', function(self, evento, unidad, ...)
        if evento == 'MINIMAP_PING' and silencio and unidad and UnitIsUnit and UnitIsUnit(unidad, 'player') then
            silencio = false
            return
        end
        if original then return original(self, evento, unidad, ...) end
    end)
end

local eventos = CreateFrame('Frame')
eventos:RegisterEvent('MINIMAP_PING')
eventos:RegisterEvent('PLAYER_ENTERING_WORLD')
eventos:SetScript('OnEvent', function(_, evento)
    if evento == 'MINIMAP_PING' then
        Ping.Empezar()
    elseif Ahora() - ultimo > 1 then -- otro lugar: el ping de antes no sirve (salvo el recién hecho)
        activo, silencio = false, false
    end
end)

-- Al entrar en una mazmorra antigua, un ping para empezar
hooksecurefunc(Flecha, 'Entrar', function() Ping.Hacer() end)
