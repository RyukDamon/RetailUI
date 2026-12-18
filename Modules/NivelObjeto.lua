-- Nivel de objeto en cada ranura del personaje y de la inspección,
-- con el nivel medio y un GearScore pequeño (fórmula de GearScoreLite)
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Nivel = {}
DF.NivelObjeto = Nivel

-- Ranuras que cuentan (sin camisa ni tabardo)
local RANURAS = {
    { 1, 'Head' }, { 2, 'Neck' }, { 3, 'Shoulder' }, { 15, 'Back' }, { 5, 'Chest' }, { 9, 'Wrist' },
    { 10, 'Hands' }, { 6, 'Waist' }, { 7, 'Legs' }, { 8, 'Feet' }, { 11, 'Finger0' }, { 12, 'Finger1' },
    { 13, 'Trinket0' }, { 14, 'Trinket1' }, { 16, 'MainHand' }, { 17, 'SecondaryHand' }, { 18, 'Ranged' },
}

-- Peso de cada tipo de ranura en el GearScore
local PESO = {
    INVTYPE_RELIC = 0.3164, INVTYPE_TRINKET = 0.5625, INVTYPE_2HWEAPON = 2.0, INVTYPE_WEAPONMAINHAND = 1.0,
    INVTYPE_WEAPONOFFHAND = 1.0, INVTYPE_RANGED = 0.3164, INVTYPE_THROWN = 0.3164, INVTYPE_RANGEDRIGHT = 0.3164,
    INVTYPE_SHIELD = 1.0, INVTYPE_WEAPON = 1.0, INVTYPE_HOLDABLE = 1.0, INVTYPE_HEAD = 1.0, INVTYPE_NECK = 0.5625,
    INVTYPE_SHOULDER = 0.75, INVTYPE_CHEST = 1.0, INVTYPE_ROBE = 1.0, INVTYPE_WAIST = 0.75, INVTYPE_LEGS = 1.0,
    INVTYPE_FEET = 0.75, INVTYPE_WRIST = 0.5625, INVTYPE_HAND = 0.75, INVTYPE_FINGER = 0.5625, INVTYPE_CLOAK = 0.5625,
}

local FORMULA = {
    A = { [4] = { 91.45, 0.65 }, [3] = { 81.375, 0.8125 }, [2] = { 73, 1 } },
    B = { [4] = { 26, 1.2 }, [3] = { 0.75, 1.8 }, [2] = { 8, 2 }, [1] = { 0, 2.25 } },
}

-- Puntos de un objeto
local function Puntos(enlace, esCazador)
    local _, _, calidad, nivel, _, _, _, _, ranura = GetItemInfo(enlace)
    if not nivel or not PESO[ranura] then return 0, ranura end
    local escala = 1
    if calidad == 5 then
        escala, calidad = 1.3, 4
    elseif calidad == 1 or calidad == 0 then
        escala, calidad = 0.005, 2
    elseif calidad == 7 then
        calidad, nivel = 3, 187.05
    end
    local tabla = nivel > 120 and FORMULA.A or FORMULA.B
    local f = tabla[calidad]
    if not f then return 0, ranura end
    local peso = PESO[ranura]
    if esCazador then
        if ranura == 'INVTYPE_RANGED' or ranura == 'INVTYPE_RANGEDRIGHT' or ranura == 'INVTYPE_THROWN' then
            peso = peso * 5.3224
        elseif ranura == 'INVTYPE_2HWEAPON' or ranura == 'INVTYPE_WEAPON' or ranura == 'INVTYPE_WEAPONMAINHAND'
            or ranura == 'INVTYPE_WEAPONOFFHAND' then
            peso = peso * 0.3164
        end
    end
    local puntos = math.floor(((nivel - f[1]) / f[2]) * peso * 1.8618 * escala)
    return math.max(0, puntos), ranura
end

-- Color del GearScore: gris, blanco, verde, azul, morado, naranja
local function ColorPuntos(gs)
    if gs >= 6000 then return 1, 0.5, 0 end
    if gs >= 5000 then return 0.64, 0.21, 0.93 end
    if gs >= 4000 then return 0, 0.44, 0.87 end
    if gs >= 3000 then return 0.12, 1, 0 end
    if gs >= 1500 then return 1, 1, 1 end
    return 0.62, 0.62, 0.62
end
Nivel.ColorPuntos = ColorPuntos

-- Nivel medio y GearScore de una unidad. Devuelve faltan = true si algún objeto
-- aún no está en la caché del juego (hay que volver a intentar en un momento)
function Nivel.Calcular(unidad)
    local esCazador = select(2, UnitClass(unidad)) == 'HUNTER'
    local total, cuenta, gs, faltan = 0, 0, 0, false
    local dosManos, armas2M = false, 0
    for _, r in ipairs(RANURAS) do
        local enlace = GetInventoryItemLink(unidad, r[1])
        if enlace then
            local _, _, _, nivel, _, _, _, _, ranura = GetItemInfo(enlace)
            if nivel then
                total = total + nivel
                cuenta = cuenta + 1
                local p = Puntos(enlace, esCazador)
                gs = gs + p
                if ranura == 'INVTYPE_2HWEAPON' then
                    armas2M = armas2M + 1
                    if r[1] == 16 then dosManos = nivel end
                end
            else
                faltan = true
            end
        elseif GetInventoryItemTexture(unidad, r[1]) then
            faltan = true
        end
    end
    -- Arma a dos manos sin nada en la otra mano: cuenta dos veces para el nivel medio
    if dosManos and not GetInventoryItemLink(unidad, 17) then
        total = total + dosManos
        cuenta = cuenta + 1
    end
    -- Titán (dos armas a dos manos): cada una vale la mitad
    if armas2M == 2 then
        gs = gs - math.floor((Puntos(GetInventoryItemLink(unidad, 16), esCazador) + Puntos(GetInventoryItemLink(unidad, 17), esCazador)) / 2)
    end
    local medio = cuenta > 0 and total / 17 or 0
    return medio, gs, faltan
end

-- Marco de cada ranura del color de la calidad del objeto, algo apagado para que no
-- cargue la vista. Con el parche, el marco blanco de Retail teñido; sin él, el brillo
-- de los botones de acción.
local INTENSIDAD = 0.8
local function BordeRanura(boton)
    if not boton.dfBorde then
        local b = boton:CreateTexture(nil, 'OVERLAY')
        if DF.Herramientas.HayParche and DF.Herramientas.HayParche() then
            b:SetTexture('Interface\\Common\\WhiteIconFrame')
            b:SetAllPoints(boton)
        else
            b:SetTexture('Interface\\Buttons\\UI-ActionButton-Border')
            b:SetBlendMode('ADD')
            -- Pegado al botón (no con medida fija): si el botón cambia de tamaño, el brillo lo sigue
            local w, h = (boton:GetWidth() or 37) * 0.4, (boton:GetHeight() or 37) * 0.4
            b:SetPoint('TOPLEFT', boton, 'TOPLEFT', -w, h)
            b:SetPoint('BOTTOMRIGHT', boton, 'BOTTOMRIGHT', w, -h)
        end
        b:Hide()
        boton.dfBorde = b
    end
    return boton.dfBorde
end

-- En la ventana de Personaje de Retail UI el icono va pegado a los bordes de la ficha y el brillo
-- se saldría de ella: ahí va un marco fino del color de la calidad, justo en el contorno del icono
-- (como el borde de calidad de Retail)
local GROSOR = 1.5
local function MarcoRanura(boton)
    if not boton.dfMarco then
        local m = CreateFrame('Frame', nil, boton)
        m:SetAllPoints(boton)
        m:SetFrameLevel((boton:GetFrameLevel() or 1) + 1)
        m.lados = {}
        for i = 1, 4 do m.lados[i] = m:CreateTexture(nil, 'OVERLAY'); m.lados[i]:SetTexture(1, 1, 1) end
        local a, b, c, d = unpack(m.lados)
        a:SetPoint('TOPLEFT'); a:SetPoint('TOPRIGHT'); a:SetHeight(GROSOR)
        b:SetPoint('BOTTOMLEFT'); b:SetPoint('BOTTOMRIGHT'); b:SetHeight(GROSOR)
        c:SetPoint('TOPLEFT'); c:SetPoint('BOTTOMLEFT'); c:SetWidth(GROSOR)
        d:SetPoint('TOPRIGHT'); d:SetPoint('BOTTOMRIGHT'); d:SetWidth(GROSOR)
        m:Hide()
        boton.dfMarco = m
    end
    return boton.dfMarco
end

-- Texto de nivel en cada ranura: abajo al centro, con contorno para leerse sobre el icono
local function TextoRanura(boton)
    if not boton.dfNivel then
        local capa = CreateFrame('Frame', nil, boton)
        capa:SetAllPoints()
        capa:SetFrameLevel((boton:GetFrameLevel() or 1) + 2)
        boton.dfNivel = capa:CreateFontString(nil, 'OVERLAY', 'NumberFontNormalSmall')
        boton.dfNivel:SetFont(STANDARD_TEXT_FONT, 12, 'OUTLINE')
        boton.dfNivel:SetPoint('BOTTOM', 1, 2)
    end
    return boton.dfNivel
end

local function Pintar(prefijo, unidad, resumen)
    local faltan = false
    for _, r in ipairs(RANURAS) do
        local boton = _G[prefijo .. r[2] .. 'Slot']
        if boton then
            local texto, borde = TextoRanura(boton), BordeRanura(boton)
            local enlace = unidad and GetInventoryItemLink(unidad, r[1])
            local calidad, nivel
            if enlace then _, _, calidad, nivel = GetItemInfo(enlace) end
            local c = DF.Herramientas.ColorCalidad(calidad)
            -- En la ventana de Personaje de Retail UI el nivel va en el marco de la ficha, fuera del icono
            local P = DF.Personaje
            local fuera = prefijo == 'Character' and P and P.NivelFuera and P.NivelFuera()
            local marco = MarcoRanura(boton)
            borde:Hide(); marco:Hide()
            if c and calidad >= 2 then -- grises y blancos sin marco, como en Retail
                if fuera then
                    for _, l in ipairs(marco.lados) do l:SetVertexColor(c.r, c.g, c.b, INTENSIDAD) end
                    marco:Show()
                else
                    borde:SetVertexColor(c.r, c.g, c.b, INTENSIDAD)
                    borde:Show()
                end
            end
            if fuera then
                texto:SetText('')
            elseif nivel and nivel > 1 then
                texto:SetText(nivel)
                if c then texto:SetTextColor(c.r, c.g, c.b) else texto:SetTextColor(1, 1, 1) end
            else
                texto:SetText('')
                if enlace then faltan = true end
            end
        end
    end
    if resumen and unidad then
        local medio, gs, falta = Nivel.Calcular(unidad)
        faltan = faltan or falta
        if medio > 0 then
            resumen.nivel:SetText(string.format('Nivel %.1f', medio))
            resumen.gs:SetText('GearScore ' .. gs)
            resumen.gs:SetTextColor(ColorPuntos(gs))
        else
            resumen.nivel:SetText('')
            resumen.gs:SetText('')
        end
    end
    return faltan
end

-- Cuadro con el nivel medio y el GearScore, sobre el modelo del personaje
local function CrearResumen(padre, ancla)
    local r = CreateFrame('Frame', nil, padre)
    r:SetWidth(120)
    r:SetHeight(30)
    -- Más arriba que el borde de abajo del modelo, para no quedar tapado por los menús de estadísticas
    r:SetPoint('BOTTOMLEFT', ancla, 'BOTTOMLEFT', 4, 36)
    r:SetFrameLevel((ancla:GetFrameLevel() or 1) + 5)
    r.nivel = r:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    r.nivel:SetPoint('BOTTOMLEFT', 0, 14)
    r.gs = r:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    r.gs:SetPoint('BOTTOMLEFT', 0, 0)
    return r
end

-- Reintentos mientras el juego trae los objetos que no conoce
local pendientes = {}
local reloj = CreateFrame('Frame')
reloj:Hide()
reloj:SetScript('OnUpdate', function(self, dt)
    local quedan = false
    for clave, p in pairs(pendientes) do
        p.espera = p.espera - dt
        if p.espera <= 0 then
            p.intentos = p.intentos - 1
            p.espera = 0.5
            if not p.f() or p.intentos <= 0 then pendientes[clave] = nil end
        end
        if pendientes[clave] then quedan = true end
    end
    if not quedan then self:Hide() end
end)
local function Reintentar(clave, f)
    pendientes[clave] = { f = f, espera = 0.5, intentos = 10 }
    reloj:Show()
end

-- Personaje propio
local resumenPropio
function Nivel.ActualizarPropio()
    -- Los huecos pueden estar en la ventana del juego o en la de Personaje (Personaje.lua)
    local enJuego = PaperDollFrame and PaperDollFrame:IsVisible()
    if not enJuego and not (CharacterHeadSlot and CharacterHeadSlot:IsVisible()) then return end
    if enJuego and not resumenPropio and CharacterModelFrame then resumenPropio = CrearResumen(PaperDollFrame, CharacterModelFrame) end
    -- El resumen va sobre el modelo solo en la ventana del juego (en la otra está en las estadísticas)
    local resumen = enJuego and resumenPropio or nil
    if Pintar('Character', 'player', resumen) then Reintentar('propio', function() return Pintar('Character', 'player', resumen) end) end
end

-- Inspección (se carga aparte, con Blizzard_InspectUI)
local resumenInspeccion
function Nivel.ActualizarInspeccion()
    if not InspectFrame or not InspectFrame:IsShown() then return end
    local unidad = InspectFrame.unit
    if not resumenInspeccion and InspectModelFrame then resumenInspeccion = CrearResumen(InspectPaperDollFrame or InspectFrame, InspectModelFrame) end
    if Pintar('Inspect', unidad, resumenInspeccion) then
        Reintentar('inspeccion', function() return InspectFrame:IsShown() and Pintar('Inspect', InspectFrame.unit, resumenInspeccion) end)
    end
end

local enganchadoInspeccion = false
local function EngancharInspeccion()
    if enganchadoInspeccion or not InspectFrame then return end
    enganchadoInspeccion = true
    InspectFrame:HookScript('OnShow', Nivel.ActualizarInspeccion)
    if InspectPaperDollFrame then InspectPaperDollFrame:HookScript('OnShow', Nivel.ActualizarInspeccion) end
    if InspectPaperDollItemSlotButton_Update then hooksecurefunc('InspectPaperDollItemSlotButton_Update', Nivel.ActualizarInspeccion) end
end

-----------------------------------
-- GearScore en la descripción al pasar el ratón por un jugador (como el addon GearScore)
-- Para ver el equipo de otro hay que pedirlo al servidor (NotifyInspect) y esperar
-- a que llegue; el resultado se guarda unos minutos para no volver a pedirlo

local cache = {}          -- [guid] = { gs, medio, momento }
local pedido              -- { guid, unidad, momento }
local ultimoPedido = 0
local VIGENCIA = 300

local function AgregarLinea(tt, gs, medio)
    if tt.dfGS then return end
    tt.dfGS = true
    local r, g, b = ColorPuntos(gs)
    tt:AddDoubleLine('GearScore: ' .. gs, string.format('Nivel: %.1f', medio), r, g, b, 1, 0.82, 0)
    tt:Show()
end

local function UnidadDeDescripcion(tt)
    local _, unidad = tt:GetUnit()
    if not unidad and UnitExists('mouseover') then unidad = 'mouseover' end
    return unidad
end

local function AlMostrarUnidad(tt)
    local unidad = UnidadDeDescripcion(tt)
    if not unidad or not UnitIsPlayer(unidad) then return end
    local guid = UnitGUID(unidad)
    if UnitIsUnit(unidad, 'player') then
        local medio, gs = Nivel.Calcular('player')
        if medio > 0 then AgregarLinea(tt, gs, medio) end
        return
    end
    local c = cache[guid]
    if c and GetTime() - c[3] < VIGENCIA then
        AgregarLinea(tt, c[1], c[2])
        return
    end
    -- No se pide si tienes abierta la ventana de inspección (se mezclarían los datos)
    if InspectFrame and InspectFrame:IsShown() then return end
    if DF.Inspeccion and DF.Inspeccion.Ocupada() then return end
    if not CanInspect(unidad) or GetTime() - ultimoPedido < 1 then return end
    ultimoPedido = GetTime()
    pedido = { guid = guid, unidad = unidad, momento = GetTime() }
    NotifyInspect(unidad)
end

-- Llegó el equipo pedido: se calcula y se agrega a la descripción si sigue abierta
local function LlegoInspeccion()
    -- Con la inspección abierta, lo que llega es del inspeccionado
    if DF.Inspeccion and DF.Inspeccion.Ocupada() then pedido = nil end
    if not pedido or GetTime() - pedido.momento > 5 then return end
    local unidad = pedido.unidad
    if UnitGUID(unidad) ~= pedido.guid then
        unidad = UnitGUID('mouseover') == pedido.guid and 'mouseover' or nil
    end
    if not unidad then return end
    local guid = pedido.guid
    local function Probar()
        if UnitGUID(unidad) ~= guid then return false end
        local medio, gs, faltan = Nivel.Calcular(unidad)
        if medio > 0 then
            cache[guid] = { gs, medio, GetTime() }
            if GameTooltip:IsShown() and UnitGUID(UnidadDeDescripcion(GameTooltip) or '') == guid then
                AgregarLinea(GameTooltip, gs, medio)
            end
        end
        return faltan
    end
    if Probar() then Reintentar('descripcion', Probar) end
end

GameTooltip:HookScript('OnTooltipSetUnit', AlMostrarUnidad)
GameTooltip:HookScript('OnTooltipCleared', function(tt) tt.dfGS = nil end)
GameTooltip:HookScript('OnHide', function(tt) tt.dfGS = nil end)

local eventos = CreateFrame('Frame')
eventos:RegisterEvent('PLAYER_LOGIN')
eventos:RegisterEvent('ADDON_LOADED')
eventos:RegisterEvent('UNIT_INVENTORY_CHANGED')
eventos:RegisterEvent('PLAYER_EQUIPMENT_CHANGED')
eventos:RegisterEvent('INSPECT_TALENT_READY')
eventos:SetScript('OnEvent', function(_, evento, a1)
    if evento == 'PLAYER_LOGIN' then
        if PaperDollFrame then PaperDollFrame:HookScript('OnShow', Nivel.ActualizarPropio) end
        EngancharInspeccion()
    elseif evento == 'ADDON_LOADED' then
        if a1 == 'Blizzard_InspectUI' then EngancharInspeccion() end
    elseif evento == 'INSPECT_TALENT_READY' then
        Nivel.ActualizarInspeccion()
        LlegoInspeccion()
    elseif evento == 'PLAYER_EQUIPMENT_CHANGED' or a1 == 'player' then
        Nivel.ActualizarPropio()
    elseif InspectFrame and InspectFrame:IsShown() and a1 and InspectFrame.unit and UnitIsUnit(a1, InspectFrame.unit) then
        Nivel.ActualizarInspeccion()
    end
end)
