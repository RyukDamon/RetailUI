-- Flecha estimada en los mapas propios (MapaPropio.lua). En las mazmorras antiguas el juego no
-- da la posición del jugador, así que se calcula el recorrido: velocidad (GetUnitSpeed), hacia
-- dónde miras (GetPlayerFacing) y las teclas de movimiento. Se corrige sola al entrar (la
-- entrada de la mazmorra), al pelear con un jefe o matarlo, al estar cerca de un jefe que tienes
-- seleccionado y al cambiar de subzona (lo aprende). También se puede arrastrar a mano.
-- Es una ayuda aproximada: chocar con paredes, caídas o saltos la descolocan (salvo si se
-- sigue un ping del minimapa: MapaPropioMinimapa.lua).
-- Se puede quitar: sin este archivo, los mapas propios se ven sin flecha.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Mapa = DF.Mapa
local Propio = Mapa and Mapa.Propio
if not Propio then return end

local Flecha = {}
Mapa.FlechaPropia = Flecha

-- est = { id, piso, wx, wy, seguro }: mapa, piso y posición en metros del mundo
local est

-----------------------------------
-- Cuentas: mapa (0 a 1) <-> mundo, con los límites del piso { yMin, yMax, xMin, xMax }

local function Limites(id, piso)
    local m = DF.MapasPropios[id]
    return m and (m[5][piso] or m[5][Propio.Pisos(id)[1]])
end

function Flecha.AMundo(id, piso, x, y)
    local b = Limites(id, piso)
    if not b then return end
    return b[4] - y * (b[4] - b[3]), b[2] - x * (b[2] - b[1])
end

function Flecha.AMapa(id, piso, wx, wy)
    local b = Limites(id, piso)
    if not b then return end
    return (b[2] - wy) / (b[2] - b[1]), (b[4] - wx) / (b[4] - b[3])
end

-- Pone la estimación en un punto del mapa (x, y de 0 a 1)
function Flecha.Poner(id, piso, x, y, seguro)
    local wx, wy = Flecha.AMundo(id, piso, x, y)
    if not wx then return end
    est = { id = id, piso = piso, wx = wx, wy = wy, seguro = seguro }
    Flecha.Aprender()
end

function Flecha.Estado() return est end
function Flecha.Olvidar() est = nil end

-- Piso en el que debería abrirse el mapa (lo usa MapaPropio.lua)
function Mapa.PisoEstimado(id)
    -- Si aún no se empezó (se abrió el mapa antes del aviso de entrada), se empieza ahora
    if (not est or est.id ~= id) and Propio.DelJugador() == id then Flecha.Entrar(id) end
    return est and est.id == id and est.piso or nil
end

-- Posición estimada en el mapa: id, piso, x, y
function Mapa.PosicionEstimada()
    if not est then return end
    local x, y = Flecha.AMapa(est.id, est.piso, est.wx, est.wy)
    return est.id, est.piso, x, y
end

-----------------------------------
-- Movimiento: teclas que se están usando

local teclas = { adelante = 0, atras = 0, izquierda = 0, derecha = 0, auto = false }
local function Tecla(campo, valor) return function() teclas[campo] = valor end end
local GANCHOS = {
    MoveForwardStart = Tecla('adelante', 1), MoveForwardStop = Tecla('adelante', 0),
    MoveBackwardStart = Tecla('atras', 1), MoveBackwardStop = Tecla('atras', 0),
    StrafeLeftStart = Tecla('izquierda', 1), StrafeLeftStop = Tecla('izquierda', 0),
    StrafeRightStart = Tecla('derecha', 1), StrafeRightStop = Tecla('derecha', 0),
    ToggleAutoRun = function() teclas.auto = not teclas.auto end,
}
for nombre, fn in pairs(GANCHOS) do
    if _G[nombre] then hooksecurefunc(nombre, fn) end
end

-- Dirección del movimiento respecto a donde miras (radianes; a la izquierda es positivo)
-- El juego mueve al personaje con las teclas sin pasar por esas funciones (solo las usan
-- macros y otros addons), y no hay forma de leer el teclado. Pero al retroceder se va a una
-- velocidad fija más lenta: 4,5 contra 7 corriendo (2,5 contra 4,72 nadando), y se mantiene
-- la proporción con montura o aumentos de velocidad. De lado se va a la misma velocidad que
-- hacia delante: eso no se puede saber y lo corrigen los jefes, las subzonas o arrastrar.
local referencia, nadando -- última velocidad hacia delante
local function HaciaAtras(v)
    local agua = IsSwimming and IsSwimming() and true or false
    if agua ~= nadando then nadando, referencia = agua, nil end
    local proporcion = agua and 2.5 / 4.722 or 4.5 / 7
    if referencia and math.abs(v / referencia - proporcion) < 0.04 then return true end
    referencia = v
    return false
end
Flecha.HaciaAtras = HaciaAtras
function Flecha.Referencia(v) referencia, nadando = v, false end

local function Rumbo(v)
    local adelante = teclas.adelante - teclas.atras
    if adelante == 0 and v and HaciaAtras(v) then adelante = -1 end
    if teclas.auto then adelante = math.max(adelante, 1) end
    -- Los dos botones del ratón también hacen avanzar
    if IsMouseButtonDown and IsMouseButtonDown('LeftButton') and IsMouseButtonDown('RightButton') then adelante = 1 end
    local lado = teclas.izquierda - teclas.derecha
    if adelante == 0 and lado == 0 then return 0 end -- empujones, caídas: se supone hacia delante
    return math.atan2(lado, adelante)
end
Flecha.Rumbo = Rumbo
Flecha.teclas = teclas

-- Avanza la estimación dt segundos
function Flecha.Avanzar(dt)
    if not est or not GetUnitSpeed or not GetPlayerFacing then return end
    local v = GetUnitSpeed('player') or 0
    -- Con un ping en el minimapa se sabe lo que te moviste de verdad (MapaPropioMinimapa.lua)
    local norte, oeste
    if Flecha.Ping then norte, oeste = Flecha.Ping.Medir(dt, v) end
    if norte then
        est.wx, est.wy = est.wx + norte, est.wy + oeste
        Flecha.frenada = 0
        return
    end
    if v <= 0 then return end
    local angulo = (GetPlayerFacing() or 0) + Rumbo(v)
    -- Mirando al norte (0) se avanza hacia +X del mundo; girando a la izquierda, hacia +Y (oeste)
    local dx, dy = math.cos(angulo) * v * dt, math.sin(angulo) * v * dt
    if not Flecha.Libre(est.wx, est.wy) or Flecha.Libre(est.wx + dx, est.wy + dy) then
        est.wx, est.wy = est.wx + dx, est.wy + dy; Flecha.frenada = 0
    else
        -- Contra el borde de la mazmorra: se desliza por él; si lleva rato frenada, la silueta
        -- debe de estar mal en ese sitio y se la deja pasar
        Flecha.frenada = (Flecha.frenada or 0) + dt
        if Flecha.frenada > 4 then est.wx, est.wy = est.wx + dx, est.wy + dy
        elseif Flecha.Libre(est.wx + dx, est.wy) then est.wx = est.wx + dx
        elseif Flecha.Libre(est.wx, est.wy + dy) then est.wy = est.wy + dy end
    end
end

-- Silueta caminable del piso (Datos/SiluetasPropias.lua): 67 filas de 100 columnas con tramos "a-b"
local siluetas = {}
local function Silueta(id, piso)
    local clave = id .. ':' .. piso
    if siluetas[clave] == nil and DF.SiluetasPropias then
        local filas = DF.SiluetasPropias and DF.SiluetasPropias[clave]
        local s = false
        if filas then
            s = {}
            for f, texto in ipairs(filas) do
                local tramos = {}
                for a, b in texto:gmatch('(%d+)-(%d+)') do tramos[#tramos + 1] = { tonumber(a), tonumber(b) } end
                s[f] = tramos
            end
        end
        siluetas[clave] = s
    end
    return siluetas[clave]
end

-- ¿Ese punto del mundo está dentro de la mazmorra? (sin silueta, siempre sí)
function Flecha.Libre(wx, wy)
    local s = est and Silueta(est.id, est.piso)
    if not s then return true end
    local x, y = Flecha.AMapa(est.id, est.piso, wx, wy)
    if not x then return true end
    local tramos = s[math.floor(y * #s) + 1]
    if not tramos then return false end
    local c = math.floor(x * 100)
    for _, t in ipairs(tramos) do
        if c >= t[1] and c <= t[2] then return true end
    end
    return false
end

-----------------------------------
-- Correcciones

-- Un jefe de la lista con este NPC (o un miembro de su grupo), con posición en el mapa
local function JefeConNPC(id, npc)
    local datos = Mapa.JefesDe(id)
    if not (datos and npc) then return end
    for _, e in ipairs(datos[3]) do
        local es = e.npc == npc
        for _, m in ipairs(e.miembros or {}) do es = es or m[2] == npc end
        if es then
            local x, y, piso = Mapa.PosicionJefe(id, e)
            if x then return x, y, piso end
        end
    end
end

local function NPCDe(guid)
    if not guid or guid:sub(5, 5) ~= '3' then return end
    return tonumber(guid:sub(7, 12), 16)
end

-- El jugador está junto a ese jefe: la flecha va a su posición
function Flecha.JuntoA(npc)
    if not est then return false end
    local x, y, piso = JefeConNPC(est.id, npc)
    if not x then return false end
    Flecha.Poner(est.id, piso and piso > 0 and piso or est.piso, x, y, true)
    return true
end

-- Subzonas aprendidas: [mapa][texto] = { piso, x, y }
local function Subzonas(id)
    local g = Mapa.global
    if not g then return end
    g.subzonas = g.subzonas or {}
    g.subzonas[id] = g.subzonas[id] or {}
    return g.subzonas[id]
end

-- Con una posición segura (jefe, arrastrada), se recuerda la subzona donde está
function Flecha.Aprender()
    if not (est and est.seguro and GetSubZoneText) then return end
    local sub = GetSubZoneText()
    if not sub or sub == '' then return end
    local l = Subzonas(est.id)
    local x, y = Flecha.AMapa(est.id, est.piso, est.wx, est.wy)
    if l and x then l[sub] = { est.piso, x, y } end
end

-- Cambió la subzona: si se conoce, la flecha va allí (y se sabe el piso)
function Flecha.CambioSubzona()
    if not est or not GetSubZoneText then return end
    local l = Subzonas(est.id)
    local p = l and l[GetSubZoneText() or '']
    if p then
        local wx, wy = Flecha.AMundo(est.id, p[1], p[2], p[3])
        est.piso, est.wx, est.wy = p[1], wx, wy
    end
end

-- Al entrar: en la entrada de la mazmorra (o en el medio si no se marcó)
function Flecha.Entrar(id)
    local pisos = Propio.Pisos(id)
    local piso = pisos[1] or 0
    for _, en in ipairs(Mapa.EntradasDe(id) or {}) do
        if en[4] == nil or en[4] == 'entrada' then
            Flecha.Poner(id, en[3] or piso, en[1], en[2], true)
            return
        end
    end
    Flecha.Poner(id, piso, 0.5, 0.5, false)
end

-----------------------------------
-- Eventos

-- ¿El juego ya da la posición aquí (con patch-D)? Entonces no hace falta estimar
local function JuegoDaPosicion()
    if not (SetMapToCurrentZone and GetPlayerMapPosition) then return false end
    if WorldMapFrame and WorldMapFrame:IsShown() then return false end
    SetMapToCurrentZone()
    local x, y = GetPlayerMapPosition('player')
    return x and (x ~= 0 or y ~= 0)
end

local motor = CreateFrame('Frame')
motor:RegisterEvent('PLAYER_ENTERING_WORLD')
motor:RegisterEvent('ZONE_CHANGED_NEW_AREA')
motor:RegisterEvent('ZONE_CHANGED')
motor:RegisterEvent('ZONE_CHANGED_INDOORS')
motor:RegisterEvent('COMBAT_LOG_EVENT_UNFILTERED')
motor:RegisterEvent('PLAYER_TARGET_CHANGED')
motor:SetScript('OnEvent', function(_, evento, _, tipo, origen, _, _, destino)
    if evento == 'PLAYER_ENTERING_WORLD' or evento == 'ZONE_CHANGED_NEW_AREA' then
        local id = Propio.DelJugador()
        if not id or JuegoDaPosicion() then est = nil; return end
        if not est or est.id ~= id then Flecha.Entrar(id) end
        return
    end
    if not est then return end
    if evento == 'ZONE_CHANGED' or evento == 'ZONE_CHANGED_INDOORS' then
        Flecha.CambioSubzona()
    elseif evento == 'COMBAT_LOG_EVENT_UNFILTERED' then
        -- Pelea entre tú y un jefe (o su muerte cerca de ti)
        local yo = UnitGUID and UnitGUID('player')
        if tipo == 'UNIT_DIED' then
            Flecha.JuntoA(NPCDe(destino))
        elseif origen == yo then
            Flecha.JuntoA(NPCDe(destino))
        elseif destino == yo then
            Flecha.JuntoA(NPCDe(origen))
        end
    elseif evento == 'PLAYER_TARGET_CHANGED' then
        motor.mirar = 0
    end
end)

-- Cada cuadro: avanza; cada medio segundo mira si el jefe seleccionado está cerca
local espera = 0
motor:SetScript('OnUpdate', function(self, dt)
    if not est then return end
    Flecha.Avanzar(dt)
    espera = espera + dt
    if espera < 0.5 then return end
    espera = 0
    if UnitExists and UnitExists('target') and CheckInteractDistance and CheckInteractDistance('target', 4) then
        Flecha.JuntoA(NPCDe(UnitGUID('target')))
    end
    if Flecha.Dibujar then Flecha.Dibujar() end
end)

-----------------------------------
-- Dibujo en el mapa

local boton
local function Girar(t, angulo)
    -- Gira la textura con SetTexCoord (sirve en todos los clientes)
    local c, s = math.cos(angulo), math.sin(angulo)
    local function P(x, y) return 0.5 + (x - 0.5) * c - (y - 0.5) * s, 0.5 + (x - 0.5) * s + (y - 0.5) * c end
    local ulx, uly = P(0, 0); local llx, lly = P(0, 1); local urx, ury = P(1, 0); local lrx, lry = P(1, 1)
    t:SetTexCoord(ulx, uly, llx, lly, urx, ury, lrx, lry)
end

local function Crear()
    if boton or not (WorldMapButton and WorldMapDetailFrame) then return boton end
    boton = CreateFrame('Button', 'RetailUIMapaFlechaEstimada', WorldMapButton)
    boton:SetWidth(32); boton:SetHeight(32)
    boton:SetFrameLevel((WORLDMAP_POI_FRAMELEVEL or 100) + 20)
    boton.t = boton:CreateTexture(nil, 'OVERLAY')
    boton.t:SetAllPoints()
    boton.t:SetTexture('Interface\\Minimap\\MinimapArrow')
    boton:RegisterForDrag('LeftButton')
    boton:SetMovable(true)
    boton:SetScript('OnDragStart', function(self) self.arrastrando = true end)
    boton:SetScript('OnDragStop', function(self)
        self.arrastrando = nil
        local p = Mapa.propio
        if not p or not Mapa.Marco then return end
        local cx, cy = GetCursorPosition()
        local e = WorldMapDetailFrame:GetEffectiveScale()
        local x = (cx / e - WorldMapDetailFrame:GetLeft()) / WorldMapDetailFrame:GetWidth()
        local y = (WorldMapDetailFrame:GetTop() - cy / e) / WorldMapDetailFrame:GetHeight()
        if x >= 0 and x <= 1 and y >= 0 and y <= 1 then Flecha.Poner(p.id, p.piso, x, y, true) end
        Flecha.Dibujar()
    end)
    boton:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText('Tu posición (estimada)', 1, 0.82, 0)
        GameTooltip:AddLine('El juego no da la posición en esta mazmorra: se calcula con tu recorrido y se corrige al pelear con los jefes.', 1, 1, 1, true)
        if Flecha.Ping and Flecha.Ping.Activo() then
            GameTooltip:AddLine('Siguiendo el ping del minimapa: tu movimiento es el real.', 0.4, 0.8, 1, true)
        elseif Flecha.Ping then
            GameTooltip:AddLine('Sin ping en el minimapa: haz clic en él para que siga tu movimiento real.', 0.6, 0.6, 0.6, true)
        end
        GameTooltip:AddLine('Arrástrala si no está donde estás.', 0, 1, 0)
        GameTooltip:Show()
    end)
    boton:SetScript('OnLeave', function() GameTooltip:Hide() end)
    return boton
end

function Flecha.Dibujar()
    local p = Mapa.propio
    if not (p and est and est.id == p.id and est.piso == p.piso) then
        if boton then boton:Hide() end
        return
    end
    if not Crear() or boton.arrastrando then return end
    local x, y = Flecha.AMapa(est.id, est.piso, est.wx, est.wy)
    if not x or x < 0 or x > 1 or y < 0 or y > 1 then boton:Hide(); return end
    boton:ClearAllPoints()
    boton:SetPoint('CENTER', WorldMapDetailFrame, 'TOPLEFT', x * WorldMapDetailFrame:GetWidth(), -y * WorldMapDetailFrame:GetHeight())
    Girar(boton.t, GetPlayerFacing and GetPlayerFacing() or 0)
    boton:SetAlpha(est.seguro and 1 or 0.6)
    boton:Show()
end

if Mapa.AlCambiarMapa then Mapa.AlCambiarMapa(function() Flecha.Dibujar() end) end
if WorldMapFrame then
    WorldMapFrame:HookScript('OnUpdate', function() if Mapa.propio then Flecha.Dibujar() end end)
end
