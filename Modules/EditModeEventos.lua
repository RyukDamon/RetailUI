-- Modo edición de RetailUI: cambio de medida de los cuadros y eventos del juego.
-- Es parte de EditMode.lua (que se partió en varios archivos): lo que se comparte entre
-- archivos está en Editor.S (estado que cambia) y Editor.I (funciones y tablas).
local addon = select(2, ...)
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Editor = DF.EditMode
local S, I = Editor.S, Editor.I
local ELEMENTOS, PorClave, pendientes, Copiar, PREDETERMINADO, Aviso = I.ELEMENTOS, I.PorClave, I.pendientes, I.Copiar, I.PREDETERMINADO, I.Aviso
local Iniciar, Redondear, Marco, RectRegion, Anclaje, Aplicar = I.Iniciar, I.Redondear, I.Marco, I.RectRegion, I.Anclaje, I.Aplicar
local AplicarTodo, Reaplicar, Enganchar, PrepararFlecha, PonerGargolas = I.AplicarTodo, I.Reaplicar, I.Enganchar, I.PrepararFlecha, I.PonerGargolas

-- Los cuadros pasaron a medir solo lo que se ve. Las posiciones guardadas se pasan a
-- la medida nueva sin que nada se mueva: se coloca todo con la medida vieja y se vuelve a anotar.
-- Versión 1: jugador, objetivo, minimapa y chats (antes, el marco entero).
-- Versión 2: el foco pisaba el nombre del dibujo del objetivo (posición del objetivo perdida).
-- Versión 3: objetivo y foco miden retrato, barras y nombre (antes, el dibujo o el marco entero).
-- Versión 4: con un margen para el aro del retrato; y sus objetivos miden retrato y barras.
local VERSION_REGIONES = 4
local CAMBIAN = { player = true, target = true, focus = true, tot = true, tof = true, minimap = true }
local function CambioRegion(e)
    return e.chat or CAMBIAN[e.clave]
end

-- viejas: elemento -> región con la que se anotó su posición
local function Remedir(viejas)
    local nuevas = {}
    for e, r in pairs(viejas) do
        nuevas[e] = { e.region, e.margen }
        -- r: la región vieja, o { region = ..., margen = ... }
        e.region, e.margen = r.region or r, r.margen
    end
    AplicarTodo()
    for e, r in pairs(nuevas) do e.region, e.margen = r[1], r[2] end
    local medidas = {}
    for _, e in ipairs(ELEMENTOS) do
        local conf = S.db.marcos[e.clave]
        if conf and not conf.pegado and not conf.sobreBarras and Marco(e) then
            local l, b, w, h = RectRegion(e)
            if l then medidas[e] = { l, b, w, h } end
        end
    end
    for e, m in pairs(medidas) do
        local conf = S.db.marcos[e.clave]
        if conf.pegadoA then
            local p = PorClave[conf.pegadoA]
            local pl, pb
            if p and medidas[p] then
                pl, pb = medidas[p][1], medidas[p][2]
            elseif p and Marco(p) then
                pl, pb = RectRegion(p)
            end
            if pl then conf.dx, conf.dy = Redondear(m[1] - pl), Redondear(m[2] - pb) end
        else
            conf.punto, conf.x, conf.y = Anclaje(m[1], m[2], m[3], m[4])
        end
    end
end

function Editor.MigrarRegiones()
    local v = S.db and (S.db.versionRegiones or 0)
    if not S.db or v >= VERSION_REGIONES or InCombatLockdown() then return end
    -- Hace falta que existan las piezas nuevas (se crean al activarse sus módulos)
    if not _G.RetailUIPlayerFrameBackground or not _G.RetailUITargetFrameBackground then return end
    if not (Minimap and (Minimap.Circle or (RetailUI_Apagada and RetailUI_Apagada('Minimapa')))) then return end
    local viejas = {}
    if v == 0 then
        for _, e in ipairs(ELEMENTOS) do
            if CambioRegion(e) then viejas[e] = { e.marco } end
        end
    else
        if v == 1 then
            -- La posición del objetivo se anotó con el dibujo del foco: vuelve a la de fábrica
            local pred = PREDETERMINADO.marcos.target
            S.db.marcos.target = pred and Copiar(pred) or nil
            if pred and PorClave.target then
                viejas[PorClave.target] = { PorClave.target.marco }
            end
        elseif v == 2 then
            viejas[PorClave.target] = { 'RetailUITargetFrameBackground' }
        end
        if v <= 2 then
            viejas[PorClave.focus] = { PorClave.focus.marco }
        else
            -- Versión 3: las mismas piezas, sin margen
            viejas[PorClave.target] = { region = PorClave.target.region }
            viejas[PorClave.focus] = { region = PorClave.focus.region }
        end
        viejas[PorClave.tot] = { PorClave.tot.marco }
        viejas[PorClave.tof] = { PorClave.tof.marco }
    end
    Remedir(viejas)
    S.db.versionRegiones = VERSION_REGIONES
end

-- Un predeterminado (anotado con la medida vieja) pasa a la medida nueva
function Editor.ConvertirUno(e)
    local conf = S.db and S.db.marcos[e.clave]
    if not conf or conf.pegado or conf.sobreBarras or not CambioRegion(e) or InCombatLockdown() then return end
    local nueva, margen = e.region, e.margen
    e.region, e.margen = { e.marco }, nil
    Aplicar(e)
    e.region, e.margen = nueva, margen
    local l, b, w, h = RectRegion(e)
    if not l then return end
    if conf.pegadoA then
        local p = PorClave[conf.pegadoA]
        local pl, pb
        if p and Marco(p) then pl, pb = RectRegion(p) end
        if pl then conf.dx, conf.dy = Redondear(l - pl), Redondear(b - pb) end
    else
        conf.punto, conf.x, conf.y = Anclaje(l, b, w, h)
    end
end

-- Eventos

local eventos = CreateFrame('Frame')
eventos:RegisterEvent('PLAYER_LOGIN')
eventos:RegisterEvent('PLAYER_ENTERING_WORLD')
eventos:RegisterEvent('PLAYER_REGEN_DISABLED')
eventos:RegisterEvent('PLAYER_REGEN_ENABLED')
eventos:RegisterEvent('ADDON_LOADED')
eventos:SetScript('OnEvent', function(_, evento, arg1)
    if evento == 'PLAYER_LOGIN' or evento == 'PLAYER_ENTERING_WORLD' then
        -- Algunos marcos (como la barra de lanzamiento) se crean al activarse su módulo
        if Iniciar() then
            Enganchar()
            Editor.OrdenarAuras()
            Editor.MigrarRegiones()
            AplicarTodo()
            -- Otra vez cuando los demás módulos terminaron de armar sus marcos
            Reaplicar(1)
            if S.db.gargolas then PonerGargolas() end
            PrepararFlecha()
        end
    elseif evento == 'PLAYER_REGEN_DISABLED' then
        -- En combate el juego no deja mover la mayoría de estos marcos
        if S.activo then
            Editor:Cerrar(true)
            Aviso('entraste en combate: se cerró el modo edición y se guardaron los cambios.')
        end
    elseif evento == 'ADDON_LOADED' then
        if arg1 == 'Blizzard_ArenaUI' and Iniciar() then
            Enganchar()
            Aplicar(PorClave.arena)
        end
    elseif evento == 'PLAYER_REGEN_ENABLED' then
        for _, e in ipairs(ELEMENTOS) do
            if pendientes[e.clave] then
                pendientes[e.clave] = nil
                Aplicar(e)
                if e.botones then Editor.OrdenarBotones(e) end
            end
        end
        Editor.SinEncimar()
    end
end)
