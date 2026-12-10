-- Chat más corto: "[7. posada] [Stonely]: hola" pasa a ser "7. Stonely: hola",
-- con el nombre del personaje en el color de su clase
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local ChatCorto = {}
DF.ChatCorto = ChatCorto

local PREDETERMINADO = { activado = true }
local db

-- Letra para los canales con nombre (hermandad, grupo, banda...)
local CORTOS = {
    Guild = 'H', Officer = 'O', Party = 'G', Raid = 'B', Battleground = 'CB',
    RAID_WARNING = 'AB', PARTY_LEADER = 'G', RAID_LEADER = 'B', BATTLEGROUND_LEADER = 'CB',
}

function ChatCorto.Acortar(texto)
    if type(texto) ~= 'string' then return texto end
    -- Solo se acorta el canal de un mensaje de alguien (va seguido de su nombre);
    -- los avisos como "Te has unido al canal: 1. General" quedan completos
    -- Canales numerados: [2. Comercio: Ciudad] -> 2.   Con nombre: [Hermandad] -> H.
    texto = texto:gsub('|Hchannel:([^|]-)|h%[([^%]]-)%]|h( |Hplayer)', function(enlace, nombre, resto)
        local corto = nombre:match('^(%d+)%.') or CORTOS[enlace] or nombre:sub(1, 1)
        return '|Hchannel:' .. enlace .. '|h' .. corto .. '.|h' .. resto
    end)
    -- Nombres sin corchetes: [Stonely] -> Stonely
    texto = texto:gsub('|Hplayer:([^|]-)|h%[(.-)%]|h', '|Hplayer:%1|h[%2]|h')
    return texto
end

-- Nombres en el color de su clase en todos los tipos de chat
local TIPOS = { 'SAY', 'YELL', 'EMOTE', 'WHISPER', 'WHISPER_INFORM', 'PARTY', 'PARTY_LEADER', 'RAID', 'RAID_LEADER',
    'RAID_WARNING', 'GUILD', 'OFFICER', 'BATTLEGROUND', 'BATTLEGROUND_LEADER' }

local function ColoresDeClase()
    local tipos = {}
    for _, tipo in ipairs(TIPOS) do tipos[#tipos + 1] = tipo end
    for i = 1, 10 do tipos[#tipos + 1] = 'CHANNEL' .. i end
    for _, tipo in ipairs(tipos) do
        -- Se guarda en la configuración del chat y además se pone ya, porque el juego
        -- carga esa configuración después del inicio y podía pisarla
        if SetChatColorNameByClass then pcall(SetChatColorNameByClass, tipo, true) end
        if ChatTypeInfo and ChatTypeInfo[tipo] then ChatTypeInfo[tipo].colorNameByClass = true end
    end
end
ChatCorto.ColoresDeClase = ColoresDeClase

local enganchados = {}
local function Enganchar(marco)
    if not marco or enganchados[marco] then return end
    enganchados[marco] = true
    local original = marco.AddMessage
    marco.AddMessage = function(self, texto, ...)
        if db and db.activado then texto = ChatCorto.Acortar(texto) end
        return original(self, texto, ...)
    end
end

local function Iniciar()
    if db or not DF.db then return end
    db = DF.db:RegisterNamespace('ChatCorto', { profile = PREDETERMINADO }).profile
    for i = 1, NUM_CHAT_WINDOWS or 10 do Enganchar(_G['ChatFrame' .. i]) end
    -- Ventanas nuevas (por ejemplo, conversaciones abiertas después)
    if FCF_OpenNewWindow then
        hooksecurefunc('FCF_OpenNewWindow', function()
            for i = 1, NUM_CHAT_WINDOWS or 10 do Enganchar(_G['ChatFrame' .. i]) end
        end)
    end
    if db.activado then ColoresDeClase() end
end

function ChatCorto.Ajustes()
    Iniciar()
    return db
end

function ChatCorto.Cambiar(campo, valor)
    Iniciar()
    if not db then return end
    db[campo] = valor
    if campo == 'activado' and valor then ColoresDeClase() end
end

local eventos = CreateFrame('Frame')
eventos:RegisterEvent('PLAYER_LOGIN')
-- La configuración del chat llega del servidor después: se vuelve a poner entonces
eventos:RegisterEvent('PLAYER_ENTERING_WORLD')
eventos:RegisterEvent('UPDATE_CHAT_WINDOWS')
eventos:RegisterEvent('CHANNEL_UI_UPDATE')
eventos:SetScript('OnEvent', function(_, evento)
    Iniciar()
    if evento ~= 'PLAYER_LOGIN' and db and db.activado then ColoresDeClase() end
end)
