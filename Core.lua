local DF = LibStub('AceAddon-3.0'):NewAddon('RetailUI', 'AceConsole-3.0')
local db

DF.InterfaceVersion = select(4, GetBuildInfo())
DF.Wrath = DF.InterfaceVersion >= 30400
DF.Era = DF.InterfaceVersion <= 20000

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

function DF:OnInitialize()
    -- Called when the addon is loaded
    self.db = LibStub('AceDB-3.0'):New('RetailUIDB', defaults, true)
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
