-- Textos de vida y poder de los marcos de unidad (por Ryuk)
-- Hace lo mismo que el addon AbbreviatedStatus, pero dentro de DragonflightUI:
-- en cada marco (jugador, objetivo, foco, mascota, grupo) se elige qué mostrar
-- en la barra de vida y en la de poder (maná, energía, ira o poder rúnico):
-- el valor, el valor y el máximo, el porcentaje o el valor y el porcentaje,
-- con los números abreviados (24,5 K en vez de 24512).
-- Se elige desde el modo edición, al seleccionar el marco.

local DF = LibStub('AceAddon-3.0'):GetAddon('DragonflightUI')

local Textos = {}
DF.Textos = Textos

Textos.MODOS = {
    { valor = 'juego', nombre = 'Como el juego' },
    { valor = 'valor', nombre = 'Valor' },
    { valor = 'maximo', nombre = 'Valor / máximo' },
    { valor = 'porcentaje', nombre = 'Porcentaje' },
    { valor = 'ambos', nombre = 'Valor y porcentaje' },
    { valor = 'nada', nombre = 'Ocultar' },
}

-- Marcos a los que se les puede elegir el texto (para «Copiar a los demás»)
Textos.UNIDADES = { 'player', 'target', 'focus', 'tot', 'tof', 'pet', 'party' }

-- Barras de cada marco: el nombre de la barra empieza con el del marco
-- (los más largos primero: TargetFrameToT también empieza con TargetFrame)
local MARCOS = {
    { prefijo = 'TargetFrameToT', clave = 'tot' },
    { prefijo = 'FocusFrameToT', clave = 'tof' },
    { prefijo = 'PlayerFrame', clave = 'player' },
    { prefijo = 'TargetFrame', clave = 'target' },
    { prefijo = 'FocusFrame', clave = 'focus' },
    { prefijo = 'PetFrame', clave = 'pet' },
    { prefijo = 'PartyMemberFrame', clave = 'party' },
}

local db

local function Iniciar()
    if db then return true end
    if not DF.db then return false end
    db = DF.db:RegisterNamespace('Textos', { profile = { abreviar = true, unidades = {} } }).profile
    return true
end

function Textos.Ajustes()
    Iniciar()
    return db
end

-- Lo que muestra un marco que nadie tocó: valor y porcentaje
Textos.DEFECTO = 'ambos'

function Textos.Modo(clave, tipo)
    if not Iniciar() then return Textos.DEFECTO end
    local u = db.unidades[clave]
    return u and u[tipo] or Textos.DEFECTO
end

-- Números cortos: 950, 24,5 K, 1,2 M
local function Numero(n)
    if not db.abreviar then return tostring(n) end
    local s
    if n >= 1e9 then
        s = string.format('%.1f B', n / 1e9)
    elseif n >= 1e6 then
        s = string.format('%.1f M', n / 1e6)
    elseif n >= 1e4 then
        s = string.format('%.1f K', n / 1e3)
    else
        return tostring(n)
    end
    return (s:gsub('%.0 ', ' '):gsub('%.', ','))
end
Textos.Numero = function(n)
    Iniciar()
    return Numero(n)
end

local function Identificar(barra)
    local nombre = barra.GetName and barra:GetName()
    if not nombre then return end
    local tipo = nombre:find('HealthBar') and 'vida' or (nombre:find('ManaBar') and 'poder')
    if not tipo then return end
    for _, m in ipairs(MARCOS) do
        if nombre:sub(1, #m.prefijo) == m.prefijo then return m.clave, tipo end
    end
end

-- Guarda dónde estaba el texto para devolverlo al elegir «Como el juego»
local function Original(texto)
    if not texto.dfPuntos then
        texto.dfPuntos = {}
        for i = 1, texto:GetNumPoints() do texto.dfPuntos[i] = { texto:GetPoint(i) } end
    end
end

local function Volver(texto)
    if texto.dfPuntos and texto.dfMovido then
        texto:ClearAllPoints()
        for _, p in ipairs(texto.dfPuntos) do texto:SetPoint(unpack(p)) end
        texto.dfMovido = nil
    end
end

local function Ubicar(texto, punto, barra, x)
    texto:ClearAllPoints()
    texto:SetPoint(punto, barra, punto, x, 0)
    texto.dfMovido = true
end

local function Actualizar(barra)
    if not db then return end
    local clave, tipo = Identificar(barra)
    if not clave then return end
    local texto = barra.TextString
    if not texto then return end
    local modo = Textos.Modo(clave, tipo)
    local extra = barra.dfPorcentaje
    Original(texto)
    if modo == 'juego' then
        if extra then extra:Hide() end
        Volver(texto)
        -- Estas barras no tienen texto en el juego: «Como el juego» es sin texto
        if barra.dfPropio then texto:Hide() end
        return
    end
    if not extra then
        extra = texto:GetParent():CreateFontString(nil, 'OVERLAY', 'TextStatusBarText')
        barra.dfPorcentaje = extra
    end
    local fuente, tam, banderas = texto:GetFont()
    if fuente then extra:SetFont(fuente, tam, banderas) end

    local valor = barra:GetValue() or 0
    local _, maximo = barra:GetMinMaxValues()
    local unidad = barra.unit
    local oculto = modo == 'nada' or not maximo or maximo <= 0
        or (unidad and (not UnitIsConnected(unidad) or UnitIsDeadOrGhost(unidad)))
        or (tipo == 'poder' and valor == 0)
    if oculto then
        texto:Hide()
        extra:Hide()
        return
    end
    local porcentaje = string.format('%d%%', math.floor(valor / maximo * 100 + 0.5))
    extra:Hide()
    if modo == 'valor' then
        texto:SetText(Numero(valor))
        Ubicar(texto, 'CENTER', barra, 0)
    elseif modo == 'maximo' then
        texto:SetText(Numero(valor) .. ' / ' .. Numero(maximo))
        Ubicar(texto, 'CENTER', barra, 0)
    elseif modo == 'porcentaje' then
        texto:SetText(porcentaje)
        Ubicar(texto, 'CENTER', barra, 0)
    elseif modo == 'ambos' then
        -- Como AbbreviatedStatus: el porcentaje a la izquierda y el valor a la derecha
        texto:SetText(Numero(valor))
        Ubicar(texto, 'RIGHT', barra, -4)
        extra:SetText(porcentaje)
        extra:ClearAllPoints()
        extra:SetPoint('LEFT', barra, 'LEFT', 4, 0)
        extra:Show()
    end
    texto:Show()
end

-- El objetivo del objetivo y el del foco no traen texto: se les crea uno
local PEQUENAS = { 'TargetFrameToTHealthBar', 'TargetFrameToTManaBar', 'FocusFrameToTHealthBar', 'FocusFrameToTManaBar' }
local function PrepararPequenas()
    for _, n in ipairs(PEQUENAS) do
        local b = _G[n]
        if b and not b.TextString then
            local t = b:CreateFontString(nil, 'OVERLAY', 'TextStatusBarText')
            local fuente, _, banderas = t:GetFont()
            t:SetFont(fuente or STANDARD_TEXT_FONT, 8, banderas or 'OUTLINE')
            t:SetPoint('CENTER', b, 'CENTER', 0, 0)
            t:Hide()
            b.TextString = t
            b.dfPropio = true
            b:HookScript('OnValueChanged', Actualizar)
            if b:HasScript('OnMinMaxChanged') then b:HookScript('OnMinMaxChanged', Actualizar) end
        end
    end
end

function Textos.ActualizarTodo()
    if not Iniciar() then return end
    PrepararPequenas()
    local nombres = { 'PlayerFrameHealthBar', 'PlayerFrameManaBar', 'TargetFrameHealthBar', 'TargetFrameManaBar',
        'FocusFrameHealthBar', 'FocusFrameManaBar', 'PetFrameHealthBar', 'PetFrameManaBar' }
    for _, n in ipairs(PEQUENAS) do nombres[#nombres + 1] = n end
    for i = 1, 4 do
        nombres[#nombres + 1] = 'PartyMemberFrame' .. i .. 'HealthBar'
        nombres[#nombres + 1] = 'PartyMemberFrame' .. i .. 'ManaBar'
    end
    for _, n in ipairs(nombres) do
        local b = _G[n]
        if b and b.TextString then
            if TextStatusBar_UpdateTextString and not b.dfPropio then TextStatusBar_UpdateTextString(b) else Actualizar(b) end
        end
    end
end

function Textos.Poner(clave, tipo, modo)
    if not Iniciar() then return end
    db.unidades[clave] = db.unidades[clave] or {}
    db.unidades[clave][tipo] = modo ~= Textos.DEFECTO and modo or nil
    if not next(db.unidades[clave]) then db.unidades[clave] = nil end
    Textos.ActualizarTodo()
end

-- Copia la elección de un marco a todos los demás, una sola vez:
-- después cada marco se puede volver a cambiar por separado
function Textos.CopiarATodos(clave)
    if not Iniciar() then return end
    local vida, poder = Textos.Modo(clave, 'vida'), Textos.Modo(clave, 'poder')
    for _, otra in ipairs(Textos.UNIDADES) do
        if otra ~= clave then
            db.unidades[otra] = nil
            local d = Textos.DEFECTO
            if vida ~= d or poder ~= d then
                db.unidades[otra] = { vida = vida ~= d and vida or nil, poder = poder ~= d and poder or nil }
            end
        end
    end
    Textos.ActualizarTodo()
end

-- Copia y vuelta atrás, para el botón Cancelar del modo edición
function Textos.Copiar()
    if not Iniciar() then return end
    local c = { abreviar = db.abreviar, unidades = {} }
    for k, v in pairs(db.unidades) do c.unidades[k] = { vida = v.vida, poder = v.poder } end
    return c
end

function Textos.Restaurar(c)
    if not c or not Iniciar() then return end
    db.abreviar = c.abreviar
    for k in pairs(db.unidades) do db.unidades[k] = nil end
    for k, v in pairs(c.unidades) do db.unidades[k] = v end
    Textos.ActualizarTodo()
end

if TextStatusBar_UpdateTextString then
    hooksecurefunc('TextStatusBar_UpdateTextString', Actualizar)
end

local eventos = CreateFrame('Frame')
eventos:RegisterEvent('PLAYER_LOGIN')
eventos:RegisterEvent('PLAYER_ENTERING_WORLD')
eventos:SetScript('OnEvent', function()
    if Iniciar() then Textos.ActualizarTodo() end
end)
