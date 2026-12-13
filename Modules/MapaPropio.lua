-- Mapas propios: las mazmorras y bandas de Vanilla y BC que el cliente 3.3.5 no trae
-- (Datos\MapasPropios.lua, imágenes en Textures\Mazmorras). Se dibujan encima del mapa del
-- juego y, mientras se ven, son «el mapa actual» para el resto del addon (jefes, ruta, editor).
-- Si el juego ya tiene el mapa (con patch-D.MPQ), se usa el suyo y aquí no se hace nada.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Mapa = DF.Mapa
if not (Mapa and DF.MapasPropios) then return end

local RUTA = 'Interface\\AddOns\\RetailUI\\Textures\\Mazmorras\\'
local Propio = {}
Mapa.Propio = Propio

-- Las tablas de nombres conocen estos mapas (la ruta de arriba y, con el parche, GetMapInfo)
local function Registrar()
    local datos = DF.DatosMapas
    if not datos then return end
    for id, m in pairs(DF.MapasPropios) do
        if not datos.instancias[id] then datos.instancias[id] = { m[3], m[4] } end
        if datos.nombres and not datos.nombres[m[1]] then datos.nombres[m[1]] = id end
    end
end
Registrar()

-- Las entradas del mapa del mundo (Datos\MapaPuntos.lua) llevan a su mapa propio al hacer clic.
-- Casi todas tienen el mismo nombre; estas se llaman distinto en el mapa del mundo.
local OTROS_NOMBRES = {
    ['Minas de la Muerte'] = 756, ['Cumbre de Roca Negra Inferior'] = 721, ['Cumbre de Roca Negra Superior'] = 721,
    ['La Masacre: Este'] = 699, ['La Masacre: Norte'] = 699, ['La Masacre: Oeste'] = 699,
    ['Salas Arrasadas'] = 710, ['El Templo Oscuro'] = 796, ['El Ojo'] = 782, ["Templo de Ahn'Qiraj"] = 766,
    ['La Apertura del Portal Oscuro'] = 733, ['La Fuga de Durnholde'] = 734,
}
local function EnlazarEntradas()
    if not DF.DatosPuntos then return end
    local porNombre = {}
    for id, m in pairs(DF.MapasPropios) do porNombre[m[3]] = id end
    for _, p in ipairs(DF.DatosPuntos) do
        if not p.mapa and (p.tipo == 'dungeon' or p.tipo == 'raid') then
            p.mapa = porNombre[p.nombre] or OTROS_NOMBRES[p.nombre]
        end
    end
end
EnlazarEntradas()

-- Pisos de un mapa propio, en orden (0 si no tiene)
function Propio.Pisos(id)
    local m = DF.MapasPropios[id]
    local l = {}
    if not m then return l end
    for piso in pairs(m[5]) do l[#l + 1] = piso end
    table.sort(l)
    return l
end

-- Medidas de un piso en metros del mundo: ancho (izquierda a derecha) y alto
function Propio.Medidas(id, piso)
    local m = DF.MapasPropios[id]
    local b = m and (m[5][piso] or m[5][Propio.Pisos(id)[1]])
    if not b then return end
    return b[2] - b[1], b[4] - b[3]
end

-----------------------------------
-- Dibujo

local capa
local ESCONDER = { 'WorldMapPlayer', 'WorldMapPOIFrame', 'WorldMapCorpse', 'WorldMapDeathRelease', 'WorldMapBlobFrame', 'WorldMapHighlight' }
for i = 1, 4 do ESCONDER[#ESCONDER + 1] = 'WorldMapParty' .. i end
for i = 1, 40 do ESCONDER[#ESCONDER + 1] = 'WorldMapRaid' .. i end

local function Esconder(alfa)
    for _, n in ipairs(ESCONDER) do
        local f = _G[n]
        if f and f.SetAlpha then f:SetAlpha(alfa) end
    end
end

local function CrearCapa()
    if capa or not WorldMapDetailFrame then return capa end
    capa = CreateFrame('Frame', 'RetailUIMapaPropio', WorldMapDetailFrame)
    capa:EnableMouse(false)
    capa:Hide()
    -- Lo del mapa de debajo (jugador, grupo, misiones) no tiene que ver con esta mazmorra
    capa:SetScript('OnUpdate', function()
        Esconder(0)
        -- Nombre de la zona de debajo al pasar el ratón
        if WorldMapFrameAreaLabel then WorldMapFrameAreaLabel:SetText('') end
        if WorldMapFrameAreaDescription then WorldMapFrameAreaDescription:SetText('') end
        if ShowWorldMapArrowFrame then ShowWorldMapArrowFrame(nil) end
    end)
    capa:SetScript('OnHide', function() Esconder(1) end)
    return capa
end

-- Las 12 piezas (4 x 3 de 256) del piso van en las mismas piezas del mapa del juego
-- (WorldMapDetailTile), así los iconos, la flecha y el zoom quedan encima como siempre
local function Dibujar()
    local p = Mapa.propio
    if not (p and CrearCapa()) then return end
    local m = DF.MapasPropios[p.id]
    local nombre = p.piso > 0 and (m[1] .. p.piso .. '_') or m[1]
    for i = 1, NUM_WORLDMAP_DETAIL_TILES or 12 do
        local t = _G['WorldMapDetailTile' .. i]
        if t then t:SetTexture(RUTA .. m[1] .. '\\' .. nombre .. i) end
    end
    -- Las zonas exploradas y los pueblos y posadas del mapa de debajo no van aquí
    for i = 1, NUM_WORLDMAP_OVERLAYS or 0 do
        local t = _G['WorldMapOverlay' .. i]
        if t then t:Hide() end
    end
    for i = 1, NUM_WORLDMAP_POIS or 0 do
        local f = _G['WorldMapFramePOI' .. i]
        if f then f:Hide() end
    end
    capa:Show()
end
-- El juego vuelve a poner sus piezas en cada actualización: se ponen las nuestras otra vez
if WorldMapFrame_Update then
    hooksecurefunc('WorldMapFrame_Update', function() if Mapa.propio then Dibujar() end end)
end

-----------------------------------
-- Entrar y salir

local function Avisar() Mapa.AvisarCambioMapa() end

local activando = false
function Propio.Activar(id, piso)
    local pisos = Propio.Pisos(id)
    if #pisos == 0 then return end
    local valido = false
    for _, p in ipairs(pisos) do if p == piso then valido = true end end
    if not valido then piso = pisos[1] == 0 and 0 or pisos[1] end
    Mapa.propio = { id = id, piso = piso }
    Dibujar()
    Avisar()
end

function Propio.Salir()
    if not Mapa.propio then return end
    Mapa.propio = nil
    if capa then capa:Hide() end
    -- El juego vuelve a poner las piezas de su mapa
    if WorldMapFrame_Update and WorldMapFrame and WorldMapFrame:IsShown() then
        activando = true
        WorldMapFrame_Update()
        activando = false
    end
    Avisar()
end

-- Cualquier cambio de mapa del juego (subir, ir a otra zona) sale del mapa propio
for _, nombre in ipairs({ 'SetMapZoom', 'SetMapToCurrentZone', 'SetMapByID', 'SetDungeonMapLevel', 'ZoomOut' }) do
    if _G[nombre] then
        hooksecurefunc(nombre, function()
            if not activando and Mapa.propio then Propio.Salir() end
        end)
    end
end

-- ¿El juego ya tiene ese mapa? (con patch-D lo abre por su número)
local function Nativo(id)
    if not SetMapByID then return false end
    activando = true
    local ok = pcall(Mapa.IrAMapaJuego, id)
    activando = false
    return ok and Mapa.MapaActual() == id
end

-- Lo usa Mapa.IrAMapa: true si el mapa es propio y ya se está mostrando
function Mapa.AbrirPropio(id, piso)
    if not DF.MapasPropios[id] then return false end
    if Mapa.propio and Mapa.propio.id == id then
        Propio.Activar(id, piso or Mapa.propio.piso)
        return true
    end
    if Nativo(id) then return false end
    Propio.Activar(id, piso)
    return true
end

-- Mapa propio de la instancia donde está el jugador (por su nombre)
function Propio.DelJugador()
    if not (IsInInstance and IsInInstance()) then return end
    local zona = GetRealZoneText and GetRealZoneText()
    if not zona then return end
    for id, m in pairs(DF.MapasPropios) do
        if m[3] == zona then return id end
    end
end

-- Al abrir el mapa dentro de una mazmorra antigua se pone su mapa (si el juego no lo tiene)
local function AlAbrir()
    local id = Propio.DelJugador()
    if not id then return end
    -- Con el parche, el juego ya se puso en ese mapa al abrirse
    local visto = Mapa.MapaActual()
    if visto == id then return end
    local piso = Mapa.PisoEstimado and Mapa.PisoEstimado(id)
    Propio.Activar(id, piso)
end

-- El clic izquierdo entraría a una zona del mapa de debajo: en un mapa propio no hace nada.
-- Se registra al abrir el mapa por primera vez, detrás de los demás (editor, colocar).
local clicRegistrado
local function RegistrarClic()
    if clicRegistrado or not Mapa.AlClicMapa then return end
    clicRegistrado = true
    Mapa.AlClicMapa(function() return Mapa.propio ~= nil end)
end

if WorldMapFrame then
    WorldMapFrame:HookScript('OnShow', RegistrarClic)
    WorldMapFrame:HookScript('OnShow', AlAbrir)
    WorldMapFrame:HookScript('OnHide', function() Propio.Salir() end)
    if WorldMapDetailFrame then hooksecurefunc(WorldMapDetailFrame, 'SetScale', function() if Mapa.propio then Dibujar() end end) end
end
local cambios = CreateFrame('Frame')
cambios:RegisterEvent('ZONE_CHANGED_NEW_AREA')
cambios:SetScript('OnEvent', function()
    if WorldMapFrame and WorldMapFrame:IsShown() then
        Propio.Salir()
        AlAbrir()
    end
end)

Propio.Dibujar = Dibujar
