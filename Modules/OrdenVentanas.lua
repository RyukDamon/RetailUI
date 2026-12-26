-- Orden de las ventanas, como en el juego: se ponen solas una al lado de otra desde la izquierda.
--   0. el banco, que va siempre el primero
--   1. las tuyas (Personaje, Libro, Talentos, Monedas...)   2. la inspección   3. la profesión
--   4. otras del juego (misiones, amigos...)   5. las de un NPC (mercader, instructor, correo...)
--   6. el probador
-- La que falta no deja hueco. Si no caben todas, se enciman un poco, cada una asomando por la
-- izquierda de la siguiente, y la última entera a la derecha.
-- Cada ventana lleva un candado junto a la X: cerrado, sigue el orden; abierto, se arrastra y se
-- queda donde la dejes. Al cerrarlo vuelve a su sitio.
-- Se puede quitar este archivo: cada ventana vuelve a colocarse por su cuenta.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Orden = {}
DF.Orden = Orden

local IZQUIERDA, ARRIBA = 16, 104 -- donde empieza la primera (como las del juego)
local HUECO = 8                   -- separación entre ventanas
local PESTANAS = 30               -- lo que cuelgan las pestañas de abajo de las nuestras
local CADA = 0.2                  -- cada cuánto se revisa (segundos)
local RUTA = 'Interface\\AddOns\\RetailUI\\Textures\\Candado\\LockButton-'

-- Nuestras ventanas: grupo (comparten candado y sitio) y lugar en el orden
local NUESTRAS = {
    DFBanco = { 'banco', 0 }, DFBancoHermandad = { 'bancoHermandad', 0 },
    DFPersonaje = { 'propias', 1 }, DFLibro = { 'propias', 1 }, DFTalentos = { 'propias', 1 },
    DFInspeccion = { 'inspeccion', 2 }, DFTalentosInsp = { 'inspeccion', 2 },
    DFProfesiones = { 'profesion', 3 },
    DFBuscador = { 'buscador', 4 }, DFGuia = { 'guia', 4 }, DFColecciones = { 'colecciones', 4 },
    DFSocial = { 'social', 4 },
    DFDialogo = { 'dialogo', 5 }, DFSubastas = { 'subastas', 5 },
}
-- Para las que otro módulo vuelve nuestras (el probador)
function Orden.Nuestra(nombre, grupo, lugar) NUESTRAS[nombre] = { grupo, lugar } end

-- Las del juego que no son «otras» (4)
local DEL_JUEGO = {
    CharacterFrame = 1, SpellBookFrame = 1, PlayerTalentFrame = 1,
    InspectFrame = 2, TradeSkillFrame = 3, CraftFrame = 3,
    GossipFrame = 5, QuestFrame = 5, MerchantFrame = 5, ClassTrainerFrame = 5, MailFrame = 5, BankFrame = 0,
    GuildBankFrame = 5, AuctionFrame = 5, TaxiFrame = 5, PetStableFrame = 5, TabardFrame = 5,
    PetitionFrame = 5, GuildRegistrarFrame = 5, ArenaRegistrarFrame = 5, BattlefieldFrame = 5,
    MinigameFrame = 5, TradeFrame = 5,
    DressUpFrame = 6,
}
-- El botín sale junto al ratón: no entra en el orden
local FUERA = { LootFrame = true }

local db
local preparadas = {}  -- [marco] = grupo
local candados = {}    -- { boton, grupo }
local moviendo = {}    -- [marco] = true mientras se arrastra
local turno, turnos = {}, 0 -- en qué orden se abrieron
local estrato = {}     -- estrato original de las del juego que se subieron

local function Combate() return InCombatLockdown and InCombatLockdown() end
local function Num(x) return tonumber(x) or 0 end

local function Iniciar()
    if db or not DF.db then return db end
    -- libres[grupo] = { izquierda, arriba } en píxeles de pantalla
    db = DF.db:RegisterNamespace('OrdenVentanas', { profile = { activado = true, libres = {} } }).profile
    return db
end
Orden.Ajustes = Iniciar

function Orden.Activo() return Iniciar() and db.activado and true or false end
function Orden.Libre(grupo) return Iniciar() and db.libres[grupo] and true or false end

-- No se puede tocar ahora: una protegida en combate
local function Intocable(f) return Combate() and f.IsProtected and f:IsProtected() and true or false end

-----------------------------------
-- Candado

local function PintarCandados()
    for _, c in ipairs(candados) do
        local abierto = Orden.Libre(c.grupo)
        c.boton:SetNormalTexture(RUTA .. (abierto and 'Unlocked-Up' or 'Locked-Up'))
        c.boton:SetPushedTexture(RUTA .. 'Unlocked-Down')
        if Orden.Activo() then c.boton:Show() else c.boton:Hide() end
    end
end

local function Sitio(f)
    local x, y = f:GetLeft(), f:GetTop()
    if not (x and y) then return end
    local e = f:GetEffectiveScale()
    return x * e, y * e
end

function Orden.Soltar(grupo, f)
    local x, y = Sitio(f)
    if not (x and Iniciar()) then return end
    db.libres[grupo] = { x, y }
    PintarCandados()
end
function Orden.Sujetar(grupo)
    if not Iniciar() then return end
    if grupo then db.libres[grupo] = nil else for g in pairs(db.libres) do db.libres[g] = nil end end
    PintarCandados()
    Orden.Ordenar()
end

-- El botón de cerrar de una ventana del juego: por su nombre o por su dibujo
local function BotonCerrar(f)
    local b = _G[(f:GetName() or '') .. 'CloseButton']
    if b then return b end
    if not f.GetChildren then return end
    for _, h in ipairs({ f:GetChildren() }) do
        local t = h.GetNormalTexture and h:GetNormalTexture()
        local ruta = t and t.GetTexture and t:GetTexture()
        if type(ruta) == 'string' and ruta:lower():find('ui%-panel%-minimizebutton') then return h end
    end
end

local function CrearCandado(f, grupo, nuestra)
    local cerrar = nuestra and (rawget(f, 'contraer') or rawget(f, 'cerrar')) or not nuestra and BotonCerrar(f)
    local b = CreateFrame('Button', nil, nuestra and rawget(f, 'arriba') or f)
    b:SetWidth(32); b:SetHeight(32)
    if cerrar then
        b:SetPoint('RIGHT', cerrar, 'LEFT', 8, 0)
        b:SetFrameLevel(math.max(Num(cerrar:GetFrameLevel()), Num(f:GetFrameLevel()) + 1))
    else
        b:SetPoint('TOPRIGHT', -56, -8)
        b:SetFrameLevel(Num(f:GetFrameLevel()) + 10)
    end
    b:SetHighlightTexture('Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight', 'ADD')
    b:SetScript('OnClick', function()
        if PlaySound then PlaySound('igMainMenuOptionCheckBoxOn') end
        if Orden.Libre(grupo) then Orden.Sujetar(grupo) else Orden.Soltar(grupo, f) end
    end)
    b:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_BOTTOM')
        if Orden.Libre(grupo) then
            GameTooltip:SetText('Ventana suelta', 1, 1, 1)
            GameTooltip:AddLine('Arrástrala donde quieras. Clic: cerrar el candado y volver a su sitio.', nil, nil, nil, true)
        else
            GameTooltip:SetText('Ventana en su sitio', 1, 1, 1)
            GameTooltip:AddLine('Se coloca sola junto a las demás. Clic: abrir el candado para moverla libremente.', nil, nil, nil, true)
        end
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    candados[#candados + 1] = { boton = b, grupo = grupo }
    return b
end

-- La primera vez que se ve una ventana: su candado, y arrastrarla solo si está suelta
local function Preparar(f, grupo, nuestra)
    if preparadas[f] or Intocable(f) then return end
    preparadas[f] = grupo
    f:SetMovable(true)
    if nuestra then
        local antes = f:GetScript('OnDragStart')
        f:SetScript('OnDragStart', function(self, ...)
            if Orden.Activo() and not Orden.Libre(grupo) then return end
            moviendo[self] = true
            if antes then antes(self, ...) end
        end)
        f:HookScript('OnShow', function(self) Orden.Ordenar() end)
        f:HookScript('OnHide', function(self) moviendo[self] = nil; Orden.Ordenar() end)
    else
        f:RegisterForDrag('LeftButton')
        f:HookScript('OnDragStart', function(self)
            if not Orden.Activo() or not Orden.Libre(grupo) or Intocable(self) then return end
            moviendo[self] = true
            self:StartMoving()
        end)
    end
    f:HookScript('OnDragStop', function(self)
        if not moviendo[self] then return end
        if not nuestra then
            self:StopMovingOrSizing()
            if self.SetUserPlaced then self:SetUserPlaced(false) end -- el sitio lo guardamos nosotros
        end
        moviendo[self] = nil
        if Orden.Activo() and Orden.Libre(grupo) then Orden.Soltar(grupo, self) end
        Orden.Ordenar()
    end)
    CrearCandado(f, grupo, nuestra)
    PintarCandados()
end

-----------------------------------
-- Colocar

-- Borde transparente de las ventanas del juego (lo que no responde al ratón)
local function Bordes(f)
    if not f.GetHitRectInsets then return 0, 0 end
    local i, d = f:GetHitRectInsets()
    return Num(i), Num(d)
end

local function Poner(f, x, y)
    if moviendo[f] or Intocable(f) then return end
    local ax, ay = Sitio(f)
    if ax and math.abs(ax - x) < 1 and math.abs(ay - y) < 1 then return end
    local e = f:GetEffectiveScale()
    f:ClearAllPoints()
    f:SetPoint('TOPLEFT', UIParent, 'BOTTOMLEFT', x / e, y / e)
end

-- Las ventanas que hay: { f, grupo, lugar, nuestra }
local function Ventanas()
    local l, ya = {}, {}
    local function Poner1(f, grupo, lugar, nuestra)
        if not f or ya[f] then return end
        ya[f] = true
        l[#l + 1] = { f = f, grupo = grupo, lugar = lugar, nuestra = nuestra }
    end
    for nombre, d in pairs(NUESTRAS) do Poner1(_G[nombre], d[1], d[2], true) end
    if DF.Poderes and DF.Poderes.Miembros then
        for _, m in ipairs(DF.Poderes.Miembros()) do Poner1(m.marco, 'propias', 1, true) end
    end
    for nombre, d in pairs(UIPanelWindows or {}) do
        local f = _G[nombre]
        if f and not FUERA[nombre] and (d.area == 'left' or d.area == 'doublewide') and f:IsShown() then
            Poner1(f, nombre, DEL_JUEGO[nombre] or 4, false)
        end
    end
    return l
end

-- Encimadas, las del juego tienen que verse por delante de las nuestras
local function Subir(v, si)
    if v.nuestra or Intocable(v.f) then return end
    if si and not estrato[v.f] then
        estrato[v.f] = v.f:GetFrameStrata() or 'MEDIUM'
        v.f:SetFrameStrata('HIGH')
        v.f:Raise()
    elseif not si and estrato[v.f] then
        v.f:SetFrameStrata(estrato[v.f])
        estrato[v.f] = nil
    end
end

local ordenando = false
local function Hacer()
    local e = UIParent:GetEffectiveScale()
    local ancho, alto = UIParent:GetWidth() * e, UIParent:GetHeight() * e
    local inicio, arriba = IZQUIERDA * e, alto - ARRIBA * e
    local fila = {}
    local function Altura(v)
        local h = (Num(v.f:GetHeight()) + (v.nuestra and PESTANAS or 0)) * v.f:GetEffectiveScale()
        return math.min(alto, math.max(arriba, h)) -- las muy altas suben para caber
    end
    for _, v in ipairs(Ventanas()) do
        local f = v.f
        local visible = f:IsShown() and true or false
        if visible or v.nuestra then Preparar(f, v.grupo, v.nuestra) end
        if visible and not turno[f] then turnos = turnos + 1; turno[f] = turnos end
        if not visible then turno[f] = nil end
        local libre = db.libres[v.grupo]
        if libre then
            Poner(f, libre[1], libre[2])
            if visible then Subir(v, true) end
        elseif v.lugar == 1 and v.nuestra then
            -- Las tuyas se ponen aunque estén cerradas: el libro puede abrirse en combate
            Poner(f, inicio, Altura(v))
            if visible then fila[#fila + 1] = v end
        elseif visible then
            fila[#fila + 1] = v
        end
    end
    for f in pairs(turno) do if not f:IsShown() then turno[f] = nil end end
    table.sort(fila, function(a, b)
        if a.lugar ~= b.lugar then return a.lugar < b.lugar end
        return turno[a.f] < turno[b.f]
    end)
    -- Sitio de cada una si cabe todo
    local x = inicio
    for _, v in ipairs(fila) do
        local fe = v.f:GetEffectiveScale()
        local i, d = Bordes(v.f)
        v.i, v.w = i * fe, (Num(v.f:GetWidth()) - i - d) * fe
        v.x = x
        x = x + v.w + HUECO * e
    end
    -- Si no cabe, se juntan por igual hasta que la última acabe en el borde
    local ultima = fila[#fila]
    local junta = 1
    if #fila > 1 and ultima.x + ultima.w > ancho then
        junta = math.max(0, (ancho - ultima.w - inicio) / (ultima.x - inicio))
    end
    for _, v in ipairs(fila) do
        local px = math.max(0, math.min(inicio + (v.x - inicio) * junta, ancho - v.w))
        Poner(v.f, px - v.i, Altura(v))
        Subir(v, junta < 1)
    end
end

function Orden.Ordenar()
    if ordenando or not Orden.Activo() then return end
    ordenando = true
    local ok, error = pcall(Hacer)
    ordenando = false
    if not ok and not Orden.fallo then
        Orden.fallo = error -- una vez, para poder verlo sin llenar el chat
        if geterrorhandler then geterrorhandler()(error) end
    end
end

-- Encender o apagar el orden (menú del addon)
function Orden.Activar(valor)
    if not Iniciar() then return end
    db.activado = valor and true or false
    PintarCandados()
    if valor then Orden.Ordenar() return end
    for f, s in pairs(estrato) do if not Intocable(f) then f:SetFrameStrata(s); estrato[f] = nil end end
    if UpdateUIPanelPositions and not Combate() then UpdateUIPanelPositions() end
end

-----------------------------------
-- Cuándo: al abrir o cerrar, y de vez en cuando por si una cambió de tamaño

if hooksecurefunc then
    for _, n in ipairs({ 'ShowUIPanel', 'HideUIPanel', 'UpdateUIPanelPositions' }) do
        if _G[n] then hooksecurefunc(n, function() Orden.Ordenar() end) end
    end
end

local reloj = CreateFrame('Frame')
local espera = 0
reloj:RegisterEvent('PLAYER_LOGIN')
reloj:SetScript('OnEvent', function()
    reloj:SetScript('OnUpdate', function(_, t)
        espera = espera + (t or 0)
        if espera < CADA then return end
        espera = 0
        Orden.Ordenar()
    end)
    -- La profesión se crea al abrirla: se coloca en el mismo momento
    if hooksecurefunc and DF.Profesiones and DF.Profesiones.Mostrar then
        hooksecurefunc(DF.Profesiones, 'Mostrar', function() Orden.Ordenar() end)
    end
end)
