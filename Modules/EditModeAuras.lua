-- Modo edición de RetailUI: beneficios y perjuicios (sus contenedores y cómo se ordenan los iconos).
-- Es parte de EditMode.lua (que se partió en varios archivos): lo que se comparte entre
-- archivos está en Editor.S (estado que cambia) y Editor.I (funciones y tablas).
local addon = select(2, ...)
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Editor = DF.EditMode
local S, I = Editor.S, Editor.I
local ELEMENTOS, PorClave, AURAS_PRED, Redondear, Marco, RectRegion = I.ELEMENTOS, I.PorClave, I.AURAS_PRED, I.Redondear, I.Marco, I.RectRegion
local Colocar, AplicarEstado, Aplicar, Guardar = I.Colocar, I.AplicarEstado, I.Aplicar, I.Guardar

-- Beneficios y perjuicios
-- Cada grupo tiene un contenedor que se mueve en el modo edición; los iconos
-- se ordenan dentro según los ajustes (iconos por fila, filas, tamaño...).

local TAM_BASE = 30   -- tamaño original de los iconos del juego
local TEXTO_TIEMPO = 14 -- espacio para el tiempo que se ve debajo de cada icono

local contenedores = {
    buffs = CreateFrame('Frame', 'DFBeneficios', UIParent),
    debuffs = CreateFrame('Frame', 'DFPerjuicios', UIParent),
}
DFBeneficios:SetPoint('TOPRIGHT', Minimap, 'TOPLEFT', -60, 24)
DFPerjuicios:SetPoint('TOPRIGHT', DFBeneficios, 'BOTTOMRIGHT', 0, -6)

local function AjustesAuras(tipo)
    return S.db and S.db.auras[tipo] or AURAS_PRED[tipo]
end

local function AjustarContenedor(tipo)
    local a, f = AjustesAuras(tipo), contenedores[tipo]
    f:SetWidth(a.porFila * a.tamano + (a.porFila - 1) * a.espacio)
    f:SetHeight(a.filas * a.tamano + (a.filas - 1) * (a.espacio + TEXTO_TIEMPO) + TEXTO_TIEMPO)
end

-- Pone el icono número i (desde 0) en su casilla del contenedor
-- Con el fondo de la barra del juego oculto: la experiencia y la reputación toman el
-- ancho de los botones de la barra principal y se apilan justo encima (después se
-- pueden mover y cambiar como siempre)
function Editor.EstadoSobreBarra()
    local barra = PorClave.mainbar
    if not S.db or not barra or not Marco(barra) then return end
    local l, b, w, h = RectRegion(barra)
    if not l then return end
    local y = b + h + 3
    for _, clave in ipairs({ 'xp', 'rep' }) do
        local e = PorClave[clave]
        if e and Marco(e) then
            S.db.estado[clave] = S.db.estado[clave] or {}
            S.db.estado[clave].ancho = Redondear(w)
            AplicarEstado(e)
            Colocar(e, l, y)
            Guardar(e)
            local _, _, _, alto = RectRegion(e)
            -- En el nivel máximo la experiencia se oculta para siempre: la reputación
            -- ocupa su mismo lugar, justo encima de los botones
            local maximo = (UnitLevel and UnitLevel('player') or 0) >= (MAX_PLAYER_LEVEL or 80)
            if clave == 'xp' and Marco(e):IsShown() and not maximo then y = y + (alto or 0) + 3 end
        end
    end
end

local function ColocarAura(boton, tipo, i)
    local a, f = AjustesAuras(tipo), contenedores[tipo]
    local escala = a.tamano / TAM_BASE
    boton:SetScale(escala * f:GetEffectiveScale() / boton:GetParent():GetEffectiveScale())
    local x = (i % a.porFila) * (a.tamano + a.espacio) / escala
    local y = math.floor(i / a.porFila) * (a.tamano + a.espacio + TEXTO_TIEMPO) / escala
    local vertical = a.arriba and 'BOTTOM' or 'TOP'
    local horizontal = a.derecha and 'LEFT' or 'RIGHT'
    boton:ClearAllPoints()
    boton:SetPoint(vertical .. horizontal, f, vertical .. horizontal,
        a.derecha and x or -x, a.arriba and (y + TEXTO_TIEMPO / escala) or -y)
end

-- Con la flecha plegada quedan solo los beneficios cortos (como en Retail):
-- se ocultan los permanentes y los de más de un minuto
local CORTO = 60
local function Largo(b)
    if not UnitBuff then return false end
    local _, _, _, _, _, duracion, fin = UnitBuff('player', b:GetID())
    return not duracion or duracion == 0 or not fin or (fin - GetTime()) > CORTO
end

local function Plegado()
    return CollapseAndExpandButton and CollapseAndExpandButton.collapse
end

local function OrdenarBeneficios()
    local a = AjustesAuras('buffs')
    local plegado = Plegado()
    local maximo, i = a.porFila * a.filas, 0
    -- Primero el icono de los consolidados, luego los encantamientos de arma y luego el resto
    if ConsolidatedBuffs and ConsolidatedBuffs:IsShown() then
        ColocarAura(ConsolidatedBuffs, 'buffs', i)
        i = i + 1
    end
    if TemporaryEnchantFrame and TemporaryEnchantFrame:IsShown() then
        for n = 1, 3 do
            local b = _G['TempEnchant' .. n]
            if b and b:IsShown() then
                ColocarAura(b, 'buffs', i)
                i = i + 1
            end
        end
    end
    for n = 1, BUFF_ACTUAL_DISPLAY or 0 do
        local b = _G['BuffButton' .. n]
        -- Los consolidados van dentro de su propio recuadro: el juego los coloca
        if b and not b.consolidated and b:GetParent() ~= ConsolidatedBuffsContainer then
            if plegado and Largo(b) then
                -- No ocupa casilla: así los cortos quedan juntos, sin huecos
                b:Hide()
            else
                if i < maximo then
                    if plegado then b:Show() end
                    ColocarAura(b, 'buffs', i)
                else
                    b:Hide()
                end
                i = i + 1
            end
        end
    end
    -- La flecha para ocultar los beneficios va al costado del primer icono
    local flecha = CollapseAndExpandButton
    if flecha then
        local f = contenedores.buffs
        local k = f:GetEffectiveScale() / flecha:GetEffectiveScale()
        local alto = (a.arriba and -(f:GetHeight() - a.tamano / 2) or -(a.tamano / 2)) * k
        flecha:ClearAllPoints()
        if a.derecha then
            flecha:SetPoint('RIGHT', f, 'TOPLEFT', -3 * k, alto)
        else
            flecha:SetPoint('LEFT', f, 'TOPRIGHT', 3 * k, alto)
        end
    end
end

local function OrdenarPerjuicio(nombre, indice)
    if nombre ~= 'DebuffButton' then return end
    local b = _G[nombre .. indice]
    if not b then return end
    -- Van en su propio contenedor: así la flecha que oculta los beneficios ya no los oculta
    if b:GetParent() ~= contenedores.debuffs then b:SetParent(contenedores.debuffs) end
    local a = AjustesAuras('debuffs')
    if indice > a.porFila * a.filas then
        b:Hide()
    else
        ColocarAura(b, 'debuffs', indice - 1)
    end
end

function Editor.OrdenarAuras()
    AjustarContenedor('buffs')
    AjustarContenedor('debuffs')
    OrdenarBeneficios()
    for n = 1, DEBUFF_MAX_DISPLAY or 16 do
        if _G['DebuffButton' .. n] then OrdenarPerjuicio('DebuffButton', n) end
    end
end

-- Al cambiar un ajuste se vuelven a mostrar los iconos que quedaron fuera
local function ActualizarAuras()
    Editor.OrdenarAuras()
    for _, e in ipairs(ELEMENTOS) do
        if e.auras then Aplicar(e) end
    end
    if BuffFrame_Update then BuffFrame_Update() end
end

hooksecurefunc('BuffFrame_UpdateAllBuffAnchors', OrdenarBeneficios)
hooksecurefunc('DebuffButton_UpdateAnchors', OrdenarPerjuicio)
if ConsolidatedBuffs then
    ConsolidatedBuffs:HookScript('OnShow', OrdenarBeneficios)
    ConsolidatedBuffs:HookScript('OnHide', OrdenarBeneficios)
end
AjustarContenedor('buffs')
AjustarContenedor('debuffs')

-- La flecha recuerda si dejaste los beneficios ocultos
local flechaLista = false
local function PrepararFlecha()
    local flecha = CollapseAndExpandButton
    if not flecha or flechaLista or not S.db then return end
    flechaLista = true
    -- Por encima de todo, para que el clic llegue siempre a la flecha
    flecha:SetFrameStrata('HIGH')
    flecha:SetFrameLevel(50)
    flecha:SetHitRectInsets(-4, -4, -4, -4)
    flecha:Enable()

    -- La flecha original ocultaba todo el marco de beneficios. Ahora el plegado
    -- es solo nuestro: el marco nunca se oculta, y plegada deja solo los cortos.
    -- Para el dibujo se invierte la flecha (izquierda / derecha)
    local texturas = { flecha:GetNormalTexture(), flecha:GetPushedTexture(), flecha:GetHighlightTexture() }
    local coords = {}
    for i, t in ipairs(texturas) do coords[i] = t and { t:GetTexCoord() } end
    local function Dibujar()
        for i, t in ipairs(texturas) do
            local c = coords[i]
            if t and c and #c == 8 then
                if flecha.collapse then
                    t:SetTexCoord(c[5], c[6], c[7], c[8], c[1], c[2], c[3], c[4])
                else
                    t:SetTexCoord(unpack(c))
                end
            end
        end
    end

    local function Aplicar()
        local plegado = flecha.collapse
        BuffFrame:Show()
        for _, f in ipairs({ TemporaryEnchantFrame, ConsolidatedBuffs }) do
            if f then
                -- Al desplegar, cada uno vuelve como estaba (los consolidados solo si había)
                if plegado then
                    if f:IsShown() then f.dfVisible = true; f:Hide() end
                elseif f.dfVisible then
                    f.dfVisible = nil
                    f:Show()
                end
            end
        end
        Dibujar()
        -- El juego vuelve a mostrar todos los iconos y después se ordenan
        if BuffFrame_Update then BuffFrame_Update() end
        OrdenarBeneficios()
    end
    Editor.AplicarFlecha = Aplicar

    for _, f in ipairs({ TemporaryEnchantFrame, ConsolidatedBuffs }) do
        if f then f:HookScript('OnShow', function(self) if flecha.collapse then self.dfVisible = true; self:Hide() end end) end
    end
    -- Nada puede dejar oculto el marco de beneficios ni la flecha
    BuffFrame:HookScript('OnHide', function(self) self:Show() end)
    hooksecurefunc(flecha, 'Hide', function(self)
        if (BUFF_ACTUAL_DISPLAY or 0) > 0 or (BuffFrame.numEnchants or 0) > 0 then self:Show() end
    end)
    flecha:SetScript('OnClick', function(self)
        self.collapse = not self.collapse
        S.db.auras.colapsado = self.collapse and true or false
        Aplicar()
    end)
    -- Cada segundo, por si un beneficio largo bajó del minuto
    local reloj, espera = CreateFrame('Frame', 'DFRelojBeneficios'), 0
    reloj:SetScript('OnUpdate', function(_, dt)
        espera = espera + dt
        if espera < 1 then return end
        espera = 0
        if flecha.collapse then OrdenarBeneficios() end
    end)
    flecha.collapse = S.db.auras.colapsado and true or false
    Aplicar()
end

-- Para los otros archivos del modo edición
I.AjustesAuras = AjustesAuras
I.ActualizarAuras = ActualizarAuras
I.PrepararFlecha = PrepararFlecha
