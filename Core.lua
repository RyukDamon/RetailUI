local DF = LibStub('AceAddon-3.0'):NewAddon('RetailUI', 'AceConsole-3.0')
local db

DF.InterfaceVersion = select(4, GetBuildInfo())
DF.Wrath = DF.InterfaceVersion >= 30400
DF.Era = DF.InterfaceVersion <= 20000

-- Utilidades que usan varios módulos (Herramientas.lua agrega las de las ventanas)
local H = {}
DF.Herramientas = H

-- Mensaje del addon en el chat
function H.Aviso(texto)
    DEFAULT_CHAT_FRAME:AddMessage('|cff1784d1Retail UI:|r ' .. texto)
end

-- Copia completa de una tabla (con sus tablas de adentro)
function H.Copiar(t)
    local nueva = {}
    for k, v in pairs(t) do nueva[k] = type(v) == 'table' and H.Copiar(v) or v end
    return nueva
end

-- Redondea al entero más cercano (o con esos decimales)
-- Color de una calidad de objeto. Las reliquias (ligadas a la cuenta) en celeste,
-- como lo que se liga a la cuenta en Retail; cuenta = true fuerza ese color.
local CELESTE = { r = 0, g = 0.8, b = 1 }
H.CELESTE = CELESTE
function H.ColorCalidad(calidad, cuenta)
    if cuenta or calidad == 7 then return CELESTE end
    return calidad and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[calidad]
end

function H.Redondear(n, decimales)
    local m = 10 ^ (decimales or 0)
    return math.floor(n * m + 0.5) / m
end

local defaults = {
    profile = {
        modules = {['Unitframe'] = true, ['Castbar'] = true, ['Chat'] = true},
        bestnumber = 42
    }
}

-- (Ryuk) Arreglo del guardado.
-- A veces RetailUI arranca antes de que el juego lea sus ajustes guardados.
-- Cuando el juego los lee, reemplaza la tabla con la que trabaja el addon y, al
-- salir, guarda la vieja sin cambios: nunca se guardaba nada. Al terminar de
-- cargar se juntan las dos: lo guardado entra en la tabla del addon y esa es la
-- que el juego va a guardar.
local function Juntar(destino, origen)
    for k, v in pairs(origen) do
        local actual = rawget(destino, k)
        if type(v) == 'table' and type(actual) == 'table' then
            Juntar(actual, v)
        else
            rawset(destino, k, v)
        end
    end
end

local reparo = CreateFrame('Frame')
reparo:RegisterEvent('ADDON_LOADED')
reparo:SetScript('OnEvent', function(self, _, nombre)
    if nombre ~= 'RetailUI' then return end
    self:UnregisterEvent('ADDON_LOADED')
    local enUso = DF.db and DF.db.sv
    local guardado = _G.RetailUIDB
    if enUso and guardado ~= enUso then
        if type(guardado) == 'table' then Juntar(enUso, guardado) end
        _G.RetailUIDB = enUso
        DF.reparoGuardado = true
    end
end)

-- Perfiles compartidos: la primera vez que entra cada personaje pasa al perfil "Default",
-- que comparten todos los personajes de la cuenta. Si "Default" está vacío, se le copia lo
-- que ese personaje ya tenía configurado. Después cada uno puede elegir otro perfil en
-- Opciones > Retail UI > Perfiles, y esa elección se respeta.
function RetailUI_CompartirPerfil(base)
    if not base or not base.keys or not base.global then return end
    local g = base.global
    g.compartidos = g.compartidos or {}
    local yo = base.keys.char
    if not yo or g.compartidos[yo] then return end
    g.compartidos[yo] = true
    local actual = base:GetCurrentProfile()
    if actual == 'Default' then return end
    local perfiles = base.sv and base.sv.profiles
    local hayDefault = perfiles and type(perfiles.Default) == 'table' and next(perfiles.Default) ~= nil
    local propio = perfiles and type(perfiles[actual]) == 'table' and next(perfiles[actual]) ~= nil
    base:SetProfile('Default')
    if not hayDefault and propio then base:CopyProfile(actual, true) end
end

function DF:OnInitialize()
    -- Called when the addon is loaded
    self.db = LibStub('AceDB-3.0'):New('RetailUIDB', defaults, true)
    RetailUI_CompartirPerfil(self.db)
    db = self.db.profile
    self:SetupOptions()
    self:RegisterSlashCommands()
end

function DF:OnEnable()
    -- Called when the addon is enabled
    --self:Print('RetailUI enabled!')
    self:ShowStartMessage()
end

function DF:OnDisable()
    -- Called when the addon is disabled
end

function DF:GetModuleEnabled(module)
    return db.modules[module]
end

function DF:SetModuleEnabled(module, value)
    local old = db.modules[module]
    db.modules[module] = value
    if old ~= value then
        if value then
            self:EnableModule(module)
        else
            self:DisableModule(module)
        end
        self:Print('/reload')
    end
end

local name, realm = UnitName('player')
local showDebug = name == 'Zimtdev'
function DF:Debug(m, value)
    if showDebug then
        m:Print(value)
    end
end

function DF:ShowStartMessage()
    local version = ''
--[[
        if not GetAddOnMetadata then
        version = C_AddOns.GetAddOnMetadata('RetailUI', 'Version')
    else
        version = GetAddOnMetadata('RetailUI', 'Version')
    end

    self:Print(version .. " loaded! Type '/retailui'or '/df' to open the options menu.")
]]

    print("|cff1784d1Retail UI|r by Ryuk |cffffffffcargado. ¡Bienvenido, " .. UnitName("player") .. "! Opciones: /df|r  |cff999999YouTube: @Dryuk|r")
end

function DF:GetClassColor(class, alpha)
    -- GetClassColor no existe en el cliente 3.3.5: se usa la tabla de colores de clase del juego
    local c = class and ((CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[class]) or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]))
    local r, g, b = 1, 1, 1
    if c then r, g, b = c.r, c.g, c.b end
    if alpha then
        return r, g, b, alpha
    else
        return r, g, b, 1
    end
end
