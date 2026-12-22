-- Modo edición de RetailUI: barras de acción (botones por fila, barras extra, gárgolas) y barras que se ven al pasar el ratón.
-- Es parte de EditMode.lua (que se partió en varios archivos): lo que se comparte entre
-- archivos está en Editor.S (estado que cambia) y Editor.I (funciones y tablas).
local addon = select(2, ...)
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Editor = DF.EditMode
local S, I = Editor.S, Editor.I
local ELEMENTOS, pendientes, Real, Disponible, RectRegion, Bloqueado = I.ELEMENTOS, I.pendientes, I.Real, I.Disponible, I.RectRegion, I.Bloqueado
local MarcosDeChat = I.MarcosDeChat

-- Barras de acción: botones por fila, separación, mostrar al pasar el mouse,
-- activar las barras extra y el estilo de las gárgolas

local botonesOriginales = {}

-- orientacion: 'h' (filas) o 'v' (columnas); lineas: cuántas filas o columnas
local function AjustesBarra(e)
    local b = S.db and S.db.barras[e.clave]
    return {
        orientacion = b and b.orientacion or (e.vertical and 'v' or 'h'),
        lineas = b and b.lineas or 1,
        espacio = b and b.espacio or (e.vertical and 6 or 7),
        raton = b and b.raton or false,
    }, b
end

local function RestaurarBotones(e)
    if Bloqueado(e) then return end
    S.aplicando = true
    for _, nombre in ipairs(e.region) do
        local puntos, b = botonesOriginales[nombre], _G[nombre]
        if puntos and b then
            Real(b, 'ClearAllPoints')
            for _, p in ipairs(puntos) do Real(b, 'SetPoint', unpack(p)) end
            botonesOriginales[nombre] = nil
        end
    end
    S.aplicando = false
end

function Editor.OrdenarBotones(e)
    local a, propio = AjustesBarra(e)
    if not propio or (not propio.orientacion and not propio.lineas and not propio.espacio) then return end
    if Bloqueado(e) then
        pendientes[e.clave] = true
        return
    end
    local primero = _G[e.region[1]]
    if not primero then return end
    local ancho, alto = primero:GetWidth(), primero:GetHeight()
    local total = #e.region
    local lineas = math.max(1, math.min(total, a.lineas))
    local porLinea = math.ceil(total / lineas)
    S.aplicando = true
    for i = 2, total do
        local b = _G[e.region[i]]
        if b then
            if not botonesOriginales[e.region[i]] then
                local puntos = {}
                for n = 1, b:GetNumPoints() do puntos[n] = { b:GetPoint(n) } end
                botonesOriginales[e.region[i]] = puntos
            end
            local pos = i - 1
            Real(b, 'ClearAllPoints')
            if a.orientacion == 'v' then
                -- En columnas: de arriba hacia abajo y las columnas hacia la derecha
                local fila, columna = pos % porLinea, math.floor(pos / porLinea)
                Real(b, 'SetPoint', 'TOPLEFT', primero, 'TOPLEFT',
                    columna * (ancho + a.espacio), -fila * (alto + a.espacio))
            else
                -- En filas: las barras de abajo suman filas hacia arriba; las laterales, hacia abajo
                local columna, fila = pos % porLinea, math.floor(pos / porLinea)
                local lado = e.vertical and 'TOP' or 'BOTTOM'
                local y = fila * (alto + a.espacio)
                Real(b, 'SetPoint', lado .. 'LEFT', primero, lado .. 'LEFT',
                    columna * (ancho + a.espacio), e.vertical and -y or y)
            end
        end
    end
    S.aplicando = false
end

-- Barras extra del juego (las mismas casillas de Interfaz > Barras de acción)
local function BarraActiva(n)
    return _G['SHOW_MULTI_ACTIONBAR_' .. n] and true or false
end

local function ActualizarBarrasBlizzard()
    if InterfaceOptions_UpdateMultiActionBars then
        InterfaceOptions_UpdateMultiActionBars()
    else
        SetActionBarToggles(BarraActiva(1), BarraActiva(2), BarraActiva(3), BarraActiva(4), ALWAYS_SHOW_MULTIBARS and true or false)
        MultiActionBar_Update()
    end
end

local function ActivarBarra(n, activa)
    _G['SHOW_MULTI_ACTIONBAR_' .. n] = activa and '1' or nil
    -- La lateral izquierda solo existe si está la derecha
    if n == 4 and activa then SHOW_MULTI_ACTIONBAR_3 = '1' end
    if n == 3 and not activa then SHOW_MULTI_ACTIONBAR_4 = nil end
    ActualizarBarrasBlizzard()
end

local function EstadoBarrasBlizzard()
    return { BarraActiva(1), BarraActiva(2), BarraActiva(3), BarraActiva(4), ALWAYS_SHOW_MULTIBARS and true or false }
end

local function PonerBarrasBlizzard(estado)
    for n = 1, 4 do _G['SHOW_MULTI_ACTIONBAR_' .. n] = estado[n] and '1' or nil end
    ALWAYS_SHOW_MULTIBARS = estado[5] and '1' or nil
    ActualizarBarrasBlizzard()
end

-- Gárgolas a los lados de la barra principal (igual que el ajuste de RetailUI)
local GARGOLAS = { 'new', 'old', 'flying', 'none' }
local NOMBRE_GARGOLAS = { new = 'Nuevas', old = 'Clásicas', flying = 'Voladoras', none = 'Ocultas' }

local function EstiloGargolas()
    return S.db and S.db.gargolas or (addon and addon.config and addon.config.style.gryphons) or 'new'
end

-- Barra principal del juego (barras de Retail apagadas): 'none' oculta su fondo (piedra
-- y bordes) para poder mover las barras cada una por su lado. Las gárgolas se quedan,
-- pegadas a los lados de los botones de la barra principal.
-- Se usa la transparencia: el juego vuelve a mostrar algunas piezas, pero no les toca el alfa.
function Editor.FondoJuego(oculto)
    local piezas = { 'BonusActionBarTexture0', 'BonusActionBarTexture1' }
    for i = 0, 3 do
        piezas[#piezas + 1] = 'MainMenuBarTexture' .. i
        piezas[#piezas + 1] = 'MainMenuXPBarTexture' .. i
        piezas[#piezas + 1] = 'MainMenuMaxLevelBar' .. i
    end
    for _, nombre in ipairs(piezas) do
        local t = _G[nombre]
        if t and t.SetAlpha then t:SetAlpha(oculto and 0 or 1) end
    end
    local izq, der = MainMenuBarLeftEndCap, MainMenuBarRightEndCap
    local arte, primero, ultimo = MainMenuBarArtFrame, ActionButton1, ActionButton12
    if not (izq and der) then return end
    izq:SetAlpha(1)
    der:SetAlpha(1)
    izq:ClearAllPoints()
    der:ClearAllPoints()
    if oculto and primero and ultimo then
        -- Junto al primer y al último botón (como quedan sobre el fondo del juego)
        izq:SetPoint('BOTTOM', primero, 'BOTTOMLEFT', -40, -4)
        der:SetPoint('BOTTOM', ultimo, 'BOTTOMRIGHT', 40, -4)
    elseif arte then
        -- Su lugar de siempre en la barra del juego
        izq:SetPoint('BOTTOM', arte, 'BOTTOMLEFT', -32, 0)
        der:SetPoint('BOTTOM', arte, 'BOTTOMRIGHT', 32, 0)
    end
end

local function PonerGargolas()
    local izq, der = MainMenuBarLeftEndCap, MainMenuBarRightEndCap
    if RetailUI_Apagada and RetailUI_Apagada('Barras') then Editor.FondoJuego(EstiloGargolas() == 'none') return end
    if not izq or not izq.set_atlas then return end
    local estilo = EstiloGargolas()
    local function Poner(xI, xD, y, atlasI, atlasD)
        izq:ClearAllPoints()
        izq:SetPoint('BOTTOMLEFT', izq:GetParent(), 'BOTTOMLEFT', xI, y)
        der:ClearAllPoints()
        der:SetPoint('BOTTOMRIGHT', der:GetParent(), 'BOTTOMRIGHT', xD, y)
        izq:set_atlas(atlasI, true)
        der:set_atlas(atlasD, true)
        izq:Show()
        der:Show()
    end
    if estilo == 'old' then
        Poner(-85, 84, -22, 'ui-hud-actionbar-gryphon-left', 'ui-hud-actionbar-gryphon-right')
    elseif estilo == 'flying' then
        Poner(-80, 80, -21, 'ui-hud-actionbar-gryphon-flying-left', 'ui-hud-actionbar-gryphon-flying-right')
    elseif estilo == 'none' then
        izq:Hide()
        der:Hide()
    elseif UnitFactionGroup('player') == 'Alliance' then
        Poner(-95, 95, -23, 'ui-hud-actionbar-gryphon-thick-left', 'ui-hud-actionbar-gryphon-thick-right')
    else
        Poner(-95, 95, -23, 'ui-hud-actionbar-wyvern-thick-left', 'ui-hud-actionbar-wyvern-thick-right')
    end
end

-----------------------------------
-- Barras que solo se ven al pasar el mouse

-- Lo que dibuja la barra principal además de sus botones: gárgolas y flechas, borde,
-- fondo y separadores. No se puede apagar pUiMainBar entera porque de ella cuelgan las demás.
local function AlfaAdornos(alfa)
    local partes = { pUiMainBarArt, pUiMainBar and pUiMainBar.BorderArt, pUiMainBar and pUiMainBar.Background }
    for _, parte in pairs(partes) do parte:SetAlpha(alfa) end
    for _, divisor in ipairs(addon and addon.divisoresBarra or {}) do divisor:SetAlpha(alfa) end
end

local desvanecer = CreateFrame('Frame')
local espera = 0

-- Si estás escribiendo en el chat. Se mira el foco del teclado y no si la caja
-- se ve, porque con algunos estilos de chat la caja de texto está siempre visible
local escribiendoChat, abiertoHasta = false, 0
local function CajasDeChat()
    local cajas = { ChatFrameEditBox }
    for i = 1, NUM_CHAT_WINDOWS or 10 do cajas[#cajas + 1] = _G['ChatFrame' .. i .. 'EditBox'] end
    return cajas
end
for _, caja in pairs(CajasDeChat()) do
    if caja and caja.HookScript then
        caja:HookScript('OnEditFocusGained', function() escribiendoChat = true end)
        caja:HookScript('OnEditFocusLost', function() escribiendoChat = false end)
    end
end

-- De las ventanas acopladas solo se ve la pestaña elegida (aunque la hayas
-- cambiado mientras el chat estaba oculto); las sueltas, si estaban a la vista
local function DebeVerse(m)
    if GENERAL_CHAT_DOCK and FCFDock_GetSelectedWindow and (m.isDocked or m == ChatFrame1) then
        local elegida = FCFDock_GetSelectedWindow(GENERAL_CHAT_DOCK)
        if elegida then return elegida == m end
    end
    return m.dfOcultoRaton
end

local function RestaurarOcultos(e)
    for _, m in ipairs(MarcosDeChat(e)) do
        if DebeVerse(m) and not m:IsShown() then m:Show() end
        m.dfOcultoRaton = nil
    end
    e.ocultoRaton = nil
end

-- Vuelve a mostrar de inmediato los chats ocultos (por ejemplo al apretar Intro)
local function MostrarChatsYa()
    for _, e in ipairs(ELEMENTOS) do
        if e.chat and (e.ocultoRaton or e.desvanecida) then
            if e.ocultoRaton then RestaurarOcultos(e) end
            for _, m in ipairs(MarcosDeChat(e)) do
                m:SetAlpha(1)
                local pestana = _G[m:GetName() .. 'Tab']
                if pestana then pestana:SetAlpha(1) end
                if m.buttonFrame then m.buttonFrame:SetAlpha(1) end
            end
            e.ocultoRaton = nil
            e.alfaRaton = 1
        end
    end
end

-- Intro abre el chat con ChatFrame_OpenChat: si estaba oculto, se muestra y se le da el foco a la caja
if ChatFrame_OpenChat then
    hooksecurefunc('ChatFrame_OpenChat', function()
        local oculto = false
        for _, e in ipairs(ELEMENTOS) do
            if e.chat and e.ocultoRaton then oculto = true end
        end
        escribiendoChat = true
        abiertoHasta = GetTime() + 0.6
        if not oculto then return end
        MostrarChatsYa()
        local caja = (ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()) or ChatFrameEditBox
        if caja then
            caja:Show()
            caja:SetFocus()
        end
    end)
end
-- Experiencia y reputación: la barra y las piezas que van aparte de ella
local function AlfaEstado(e, alfa)
    local nombres = e.estado == 'xp' and { 'MainMenuExpBar', 'ExhaustionTick', 'ExhaustionLevelFillBar' }
        or { 'ReputationWatchBar', 'ReputationWatchBarOverlayFrame' }
    for _, nombre in ipairs(nombres) do
        local parte = _G[nombre]
        if parte then parte:SetAlpha(alfa) end
    end
end

local function EsBarra(e) return e.botones or e.soloRaton or e.estado end

-- ¿Se está dibujando? Una barra que no existe (sin mascota, apagada) no debe tener zona
local function EnPantalla(e)
    local nombres = e.estado and { e.marco } or e.region
    for _, nombre in ipairs(nombres) do
        local f = _G[nombre]
        if f then
            if f.IsVisible then
                if f:IsVisible() then return true end
            elseif f:IsShown() then
                return true
            end
        end
    end
    return false
end

-- Con el ratón sobre una cualquiera de las barras ocultas aparecen todas
local function RatonEnBarraOculta(cx, cy)
    for _, e in ipairs(ELEMENTOS) do
        if EsBarra(e) and AjustesBarra(e).raton and EnPantalla(e) then
            local l, b, w, h = RectRegion(e)
            if l and cx >= l - 4 and cx <= l + w + 4 and cy >= b - 4 and cy <= b + h + 4 then return true end
        end
    end
    return false
end

desvanecer:SetScript('OnUpdate', function(_, transcurrido)
    espera = espera + transcurrido
    if espera < 0.1 or not S.db then return end
    espera = 0
    local cx, cy = I.Cursor()
    local mostrarBarras = RatonEnBarraOculta(cx, cy)
    for _, e in ipairs(ELEMENTOS) do
        if EsBarra(e) then
            local alfa = 1
            if AjustesBarra(e).raton and not S.activo and not GetCursorInfo() and not mostrarBarras then
                alfa = 0
            end
            -- Solo toca la transparencia de las barras que usan esta opción (o la usaron)
            if alfa < 1 or e.desvanecida then
                e.desvanecida = alfa < 1
                if e.estado then
                    AlfaEstado(e, alfa)
                else
                    for _, nombre in ipairs(e.region) do
                        local boton = _G[nombre]
                        if boton then boton:SetAlpha(alfa) end
                    end
                end
                if e.clave == 'mainbar' then AlfaAdornos(alfa) end
            end
        elseif e.chat or e.clave == 'quests' then
            local c = e.chat and S.db.chats[e.clave] or (e.clave == 'quests' and S.db.misiones)
            local f = _G[e.marco]
            if f and ((c and c.raton) or e.desvanecida) then
                local alfa = 1
                if c and c.raton and not S.activo and not GetCursorInfo() and (Disponible(e) or e.ocultoRaton) then
                    local l, b, w, h = RectRegion(e)
                    local encima = l and cx >= l - 8 and cx <= l + w + 8 and cy >= b - 8 and cy <= b + h + 30
                    -- El chat se ve mientras escribes
                    local foco = GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()
                    local nombreFoco = foco and foco.GetName and foco:GetName()
                    local enCaja = nombreFoco and nombreFoco:find('^ChatFrame%d*EditBox') and true
                    -- Si el juego dice quién tiene el foco, eso manda (por si se perdió un aviso)
                    if GetCurrentKeyBoardFocus and not enCaja and GetTime() > abiertoHasta then escribiendoChat = false end
                    local escribiendo = e.chat and (escribiendoChat or enCaja or GetTime() <= abiertoHasta)
                    if not encima and not escribiendo then alfa = 0 end
                end
                -- Aparece y desaparece de a poco
                local actual = e.alfaRaton or f:GetAlpha() or 1
                local nuevo = alfa > actual and math.min(alfa, actual + 0.34) or math.max(alfa, actual - 0.2)
                if nuevo ~= actual or nuevo < 1 then
                    local partes = { f }
                    if e.chat then
                        -- Las ventanas acopladas no son hijas de la primera: cada una se apaga aparte
                        partes = {}
                        for _, m in ipairs(MarcosDeChat(e)) do
                            partes[#partes + 1] = m
                            partes[#partes + 1] = _G[m:GetName() .. 'Tab']
                            partes[#partes + 1] = m.buttonFrame or _G[m:GetName() .. 'ButtonFrame']
                        end
                        if e.chat == 1 then
                            partes[#partes + 1] = ChatFrameMenuButton
                            partes[#partes + 1] = FriendsMicroButton
                        end
                    end
                    for _, parte in pairs(partes) do
                        if parte and parte.SetAlpha then parte:SetAlpha(nuevo) end
                    end
                end
                -- Los iconos dentro de los mensajes (calaveras, estrellas…) no se vuelven
                -- transparentes en este cliente: al terminar de apagarse se ocultan las ventanas
                if e.chat then
                    if nuevo == 0 then
                        for _, m in ipairs(MarcosDeChat(e)) do
                            if m:IsShown() then
                                m.dfOcultoRaton = true
                                m:Hide()
                            end
                        end
                        e.ocultoRaton = true
                    elseif nuevo > 0 and e.ocultoRaton then
                        RestaurarOcultos(e)
                    end
                end
                e.alfaRaton = nuevo
                e.desvanecida = nuevo < 1
            end
        end
    end
end)

-- Para los otros archivos del modo edición
I.AjustesBarra = AjustesBarra
I.RestaurarBotones = RestaurarBotones
I.BarraActiva = BarraActiva
I.ActualizarBarrasBlizzard = ActualizarBarrasBlizzard
I.ActivarBarra = ActivarBarra
I.EstadoBarrasBlizzard = EstadoBarrasBlizzard
I.PonerBarrasBlizzard = PonerBarrasBlizzard
I.GARGOLAS = GARGOLAS
I.NOMBRE_GARGOLAS = NOMBRE_GARGOLAS
I.EstiloGargolas = EstiloGargolas
I.PonerGargolas = PonerGargolas
