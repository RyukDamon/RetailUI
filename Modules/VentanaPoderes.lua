-- Ventana de poderes, como en Retail: Personaje, Libro de hechizos y Talentos (y lo que se registre)
-- comparten un mismo lugar en la pantalla y se cambian con las pestañas de abajo.
-- Este archivo solo une: cada módulo (Hechizos.lua, Talentos.lua...) sigue teniendo
-- su propia ventana y se registra aquí con Poderes.Registrar. Si se quita un módulo,
-- desaparece su pestaña; si se quita este archivo, cada ventana sigue andando sola.
--
-- Combate: el libro de hechizos es una ventana protegida (sus botones lanzan hechizos).
--  * Las pestañas que van en una ventana protegida también lo son: cambian de
--    pestaña en combate (esconden la ventana protegida desde código seguro).
--  * Las que van en una ventana normal son botones normales, así esa ventana se
--    sigue abriendo en combate. Desde ellas, en combate, la ventana protegida no
--    se puede abrir: avisa con qué tecla se abre.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Poderes = {}
DF.Poderes = Poderes

local miembros = {}   -- { clave, texto, orden, seguro, Crear, Puede, marco }
local armado = false
local db

local TAB_ACTIVA = 'Interface\\PaperDollInfoFrame\\UI-CHARACTER-ActiveTab'
local TAB_INACTIVA = 'Interface\\PaperDollInfoFrame\\UI-CHARACTER-InActiveTab'

local function Combate() return InCombatLockdown and InCombatLockdown() end

local function Aviso(texto)
    if DF.Herramientas and DF.Herramientas.Aviso then DF.Herramientas.Aviso(texto) end
end

local function Ajustes()
    if db or not DF.db then return db end
    db = DF.db:RegisterNamespace('Poderes', { profile = { posicion = nil } }).profile
    return db
end

-----------------------------------
-- Registro

-- m = { clave = 'libro', texto = 'Libro de hechizos', orden = 3, seguro = true,
--       Crear = function() return marco o nada end,       -- nada: el módulo está apagado
--       Puede = function() return true o false, 'aviso' end, -- opcional: si se puede abrir
--       ConPestanas = function() end,  -- opcional: se pusieron las pestañas (esconder las propias)
--       AlVolver = function() end,     -- opcional: se abre viniendo de otra ventana del grupo
--       Visible = function() end }     -- opcional: si su pestaña se ve ahora (mascota)
function Poderes.Registrar(m)
    for _, otro in ipairs(miembros) do
        if otro.clave == m.clave then return end
    end
    miembros[#miembros + 1] = m
    table.sort(miembros, function(a, b) return (a.orden or 99) < (b.orden or 99) end)
end

local function Miembro(clave)
    for _, m in ipairs(miembros) do
        if m.clave == clave and m.marco then return m end
    end
end
Poderes.Miembro = Miembro

function Poderes.Miembros()
    local l = {}
    for _, m in ipairs(miembros) do if m.marco then l[#l + 1] = m end end
    return l
end

-----------------------------------
-- Lugar común: todas las ventanas se ponen con la esquina de arriba a la izquierda en el
-- mismo punto (como en Retail: el libro contraído conserva el borde izquierdo)

-- corrida: la izquierda provisional, para dejar sitio a la ventana de inspección
local corrida
local function Izquierda() return corrida or db.posicion[1] end

-- Con el orden de ventanas (OrdenVentanas.lua), el lugar lo pone él
local function ConOrden() return DF.Orden and DF.Orden.Activo() end

local function Guardar(marco)
    if ConOrden() then return end
    if not Ajustes() then return end
    local x, arriba = marco:GetLeft(), marco:GetTop()
    if not (x and arriba) then return end
    local e = marco:GetEffectiveScale()
    db.posicion, corrida = { x * e, arriba * e }, nil
end

local function Poner(m)
    if ConOrden() then DF.Orden.Ordenar() return end
    if not (Ajustes() and db.posicion and m.marco) then return end
    if m.seguro and Combate() then return end -- las protegidas se ponen al salir del combate
    local e = m.marco:GetEffectiveScale()
    m.marco:ClearAllPoints()
    m.marco:SetPoint('TOPLEFT', UIParent, 'BOTTOMLEFT', Izquierda() / e, db.posicion[2] / e)
end

local pendiente -- algo protegido quedó sin poner durante el combate
local function PonerTodas()
    for _, m in ipairs(miembros) do
        if m.marco then
            if m.seguro and Combate() then pendiente = true else Poner(m) end
        end
    end
end

-- Para poner otra ventana al lado (la de inspección): izquierda y arriba del lugar común, y la
-- escala de estas ventanas. Nada si todavía no se abrió ninguna
function Poderes.Sitio()
    if not (Ajustes() and db.posicion) then return end
    local l = Poderes.Miembros()
    local m = l[1]
    for _, otro in ipairs(l) do if otro.marco:IsShown() then m = otro end end
    if m then return db.posicion[1], db.posicion[2], m.marco:GetEffectiveScale() end
end
-- Corre estas ventanas hasta esa izquierda mientras la otra esté abierta; sin x, vuelven a su lugar
function Poderes.Correr(x)
    if ConOrden() then x = nil end
    if not (Ajustes() and db.posicion) or corrida == x then return end
    corrida = x
    PonerTodas()
end
-- El lugar provisional se queda como el de siempre
function Poderes.FijarLugar()
    if corrida and Ajustes() and db.posicion then db.posicion[1], corrida = corrida, nil end
end

-----------------------------------
-- Cambiar de pestaña

-- Muestra la ventana de clave; seguroHecho: el código seguro ya mostró o escondió
-- las protegidas (pestañas de una ventana protegida)
function Poderes.Elegir(clave, seguroHecho)
    local m = Miembro(clave)
    if not m then return end
    if m.Puede then
        local si, aviso = m.Puede()
        if not si then
            if aviso then Aviso(aviso) end
            return
        end
    end
    if m.seguro and Combate() and not seguroHecho then
        Aviso('en combate, ' .. (m.tecla and m.tecla() or 'esa ventana se abre con su tecla') .. '.')
        return
    end
    Poner(m)
    if not m.marco:IsShown() and not (m.seguro and Combate()) then m.marco:Show() end
    for _, otro in ipairs(miembros) do
        if otro ~= m and otro.marco and otro.marco:IsShown() then
            if not (otro.seguro and Combate()) then otro.marco:Hide() end
        end
    end
end

-- Al abrirse una ventana (por su tecla, su botón o una pestaña) se cierran las otras
local function AlMostrar(m)
    if not Ajustes() then return end
    -- Se viene de otra ventana del grupo: el módulo puede volver a su forma grande
    local antes = Poderes.ultima
    Poderes.ultima = m.clave
    if antes and antes ~= m.clave and m.AlVolver then pcall(m.AlVolver) end
    if db.posicion then
        Poner(m)
    else
        Guardar(m.marco) -- la primera que se abre marca el lugar
    end
    for _, otro in ipairs(miembros) do
        if otro ~= m and otro.marco and otro.marco:IsShown() and not (otro.seguro and Combate()) then
            otro.marco:Hide()
        end
    end
end

-----------------------------------
-- Pestañas de abajo (las de cada ventana, como las del personaje)

local function Pintar(b, activa)
    local t = activa and TAB_ACTIVA or TAB_INACTIVA
    b.izq:SetTexture(t); b.medio:SetTexture(t); b.der:SetTexture(t)
    if activa then
        b.texto:SetFontObject(GameFontHighlightSmall)
        b:SetHeight(34)
    else
        b.texto:SetFontObject(GameFontNormalSmall)
        b:SetHeight(32)
    end
end

local function NuevaPestana(m, objetivo, indice)
    local nombre = 'RetailUIPoderes' .. m.clave .. 'Pestana' .. indice
    local b
    if m.seguro then
        b = CreateFrame('Button', nombre, m.marco, 'SecureHandlerClickTemplate')
    else
        b = CreateFrame('Button', nombre, m.marco)
    end
    b:SetWidth(110); b:SetHeight(32)
    b.izq = b:CreateTexture(nil, 'BACKGROUND')
    b.izq:SetWidth(20); b.izq:SetPoint('TOPLEFT'); b.izq:SetPoint('BOTTOMLEFT')
    b.izq:SetTexCoord(0, 0.15625, 0, 1)
    b.der = b:CreateTexture(nil, 'BACKGROUND')
    b.der:SetWidth(20); b.der:SetPoint('TOPRIGHT'); b.der:SetPoint('BOTTOMRIGHT')
    b.der:SetTexCoord(0.84375, 1, 0, 1)
    b.medio = b:CreateTexture(nil, 'BACKGROUND')
    b.medio:SetPoint('TOPLEFT', b.izq, 'TOPRIGHT'); b.medio:SetPoint('BOTTOMRIGHT', b.der, 'BOTTOMLEFT')
    b.medio:SetTexCoord(0.15625, 0.84375, 0, 1)
    b:SetHighlightTexture('Interface\\PaperDollInfoFrame\\UI-Character-Tab-Highlight', 'ADD')
    b.texto = b:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    b.texto:SetPoint('CENTER', 0, 2)
    b.texto:SetText(objetivo.texto)
    b:SetWidth(math.max(90, math.ceil(b.texto:GetStringWidth() or 60) + 40))
    b.objetivo = objetivo.clave
    b.visible = objetivo.Visible
    Pintar(b, objetivo == m)
    b:RegisterForClicks('LeftButtonUp')
    if m.seguro then
        -- Código seguro: muestra la protegida elegida y esconde las demás; el resto, en Lua
        b:SetAttribute('objetivo', objetivo.clave)
        local n = 0
        for _, s in ipairs(miembros) do
            if s.seguro and s.marco then
                n = n + 1
                b:SetFrameRef('s' .. n, s.marco)
                b:SetAttribute('clave' .. n, s.clave)
            end
        end
        b:SetAttribute('nseguros', n)
        b:SetAttribute('_onclick', [=[
            local objetivo = self:GetAttribute('objetivo')
            for i = 1, self:GetAttribute('nseguros') or 0 do
                local f = self:GetFrameRef('s' .. i)
                if self:GetAttribute('clave' .. i) == objetivo then f:Show() else f:Hide() end
            end
            -- En 3.3.5 CallMethod es del dueño del código (control), no de self
            control:CallMethod('Elegir')
        ]=])
        b.Elegir = function(self)
            if PlaySound then PlaySound('igCharacterInfoTab') end
            Poderes.Elegir(self.objetivo, true)
        end
    else
        b:SetScript('OnClick', function(self)
            if PlaySound then PlaySound('igCharacterInfoTab') end
            Poderes.Elegir(self.objetivo)
        end)
    end
    b:SetFrameLevel(m.marco:GetFrameLevel() + 2)
    return b
end

-- Con la ventana contraída las pestañas se estrechan para caber en su ancho
function Poderes.AjustarPestanas(marco, ancho)
    for _, m in ipairs(miembros) do
        if m.marco == marco and m.pestanas and not (m.seguro and Combate()) then
            local normal, total, textos = {}, 14, 0
            local n = 0
            for i, b in ipairs(m.pestanas) do
                local w = math.ceil(tonumber((b.texto:GetStringWidth())) or 60)
                normal[i] = { math.max(90, w + 40), w }
                if not b.oculta then
                    total = total + normal[i][1] - 14
                    textos = textos + w
                    n = n + 1
                end
            end
            -- Lo que queda después de los textos se reparte por igual (20 como mínimo)
            local aire = total > ancho and math.max(20, math.floor((ancho - 28 - textos) / n) + 14)
            for i, b in ipairs(m.pestanas) do b:SetWidth(aire and normal[i][2] + aire or normal[i][1]) end
            return
        end
    end
end

-- Las pestañas con Visible() se ven o no, y las demás se corren para no dejar hueco. En una ventana
-- protegida no se puede en combate: queda para la salida
local function Acomodar(m)
    if m.seguro and Combate() then pendiente = true return end
    local anterior
    for _, b in ipairs(m.pestanas) do
        -- La de la propia ventana se queda: es la que está marcada
        b.oculta = b.visible and b.objetivo ~= m.clave and not b.visible() or nil
        if b.oculta then
            b:Hide()
        else
            b:ClearAllPoints()
            if anterior then
                b:SetPoint('LEFT', anterior, 'RIGHT', -14, 0)
            else
                b:SetPoint('TOPLEFT', m.marco, 'BOTTOMLEFT', 14, 4)
            end
            b:Show()
            anterior = b
        end
    end
    Poderes.AjustarPestanas(m.marco, tonumber((m.marco:GetWidth())) or 1152)
end

function Poderes.RefrescarPestanas()
    for _, m in ipairs(miembros) do
        if m.marco and m.pestanas then Acomodar(m) end
    end
end

local function Armar()
    if armado then return end
    if Combate() then pendiente = true return end
    armado = true
    Ajustes()
    -- Las ventanas que existen (un módulo apagado no da ventana)
    for _, m in ipairs(miembros) do
        local ok, marco = pcall(m.Crear)
        m.marco = ok and marco or nil
    end
    local activos = Poderes.Miembros()
    if #activos < 2 then return end -- una sola ventana: no hacen falta pestañas
    for _, m in ipairs(activos) do
        m.pestanas = {}
        local anterior
        for i, objetivo in ipairs(activos) do
            local b = NuevaPestana(m, objetivo, i)
            if anterior then
                b:SetPoint('LEFT', anterior, 'RIGHT', -14, 0)
            else
                b:SetPoint('TOPLEFT', m.marco, 'BOTTOMLEFT', 14, 4)
            end
            m.pestanas[i] = b
            anterior = b
        end
        Poderes.AjustarPestanas(m.marco, tonumber((m.marco:GetWidth())) or 1152)
        Acomodar(m)
        if m.ConPestanas then pcall(m.ConPestanas) end
        m.marco:HookScript('OnShow', function() AlMostrar(m) end)
        m.marco:HookScript('OnDragStop', function(self)
            Guardar(self)
            PonerTodas()
        end)
    end
    PonerTodas()
end
Poderes.Armar = Armar

-----------------------------------
-- Arranque: se arma un momento después de entrar, cuando los módulos ya crearon sus ventanas

local eventos = CreateFrame('Frame')
eventos:RegisterEvent('PLAYER_LOGIN')
eventos:RegisterEvent('PLAYER_REGEN_ENABLED')
eventos:SetScript('OnEvent', function(self, evento)
    if evento == 'PLAYER_LOGIN' then
        self:SetScript('OnUpdate', function(f)
            f:SetScript('OnUpdate', nil)
            Armar()
        end)
    elseif evento == 'PLAYER_REGEN_ENABLED' and pendiente then
        pendiente = nil
        if armado then
            PonerTodas()
            Poderes.RefrescarPestanas()
        else
            Armar()
        end
    end
end)
