-- Chat más corto: "[7. posada] [Stonely]: hola" pasa a ser "[7.] [Stonely]: hola",
-- con el nombre del personaje en el color de su clase.
-- Además oculta los mensajes repetidos y deja recuperar lo escrito con las flechas
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local ChatCorto = {}
DF.ChatCorto = ChatCorto

local PREDETERMINADO = { activado = true, repetidos = true, minutos = 5, historial = true, iconos = true, emojis = true, contorno = true,
    canalesClaros = true, color = { 1, 1, 1 } }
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
    -- Canales numerados: [2. Comercio: Ciudad] -> [2.]   Con nombre: [Hermandad] -> [H.]
    -- Entre el canal y el nombre puede haber una marca (<AUS>, <NM> o el icono de MJ)
    texto = texto:gsub('|Hchannel:([^|]-)|h%[([^%]]-)%]|h( [^%[%]]-|Hplayer)', function(enlace, nombre, resto)
        local corto = nombre:match('^(%d+)%.') or CORTOS[enlace] or nombre:sub(1, 1)
        return '|Hchannel:' .. enlace .. '|h[' .. corto .. '.]|h' .. resto
    end)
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

-- Mensajes repetidos: el mismo texto de la misma persona en el mismo sitio no vuelve
-- a salir hasta que pasen los minutos elegidos. Si cambia algo del texto, sale
local vistos, cuantos = {}, 0

local function Olvidar(ahora, plazo)
    cuantos = 0
    for clave, v in pairs(vistos) do
        if ahora - v.hora >= plazo then vistos[clave] = nil else cuantos = cuantos + 1 end
    end
end

function ChatCorto.EsRepetido(evento, texto, autor, canal, linea)
    if not (db and db.repetidos) or type(texto) ~= 'string' or not autor or autor == '' then return false end
    if autor == UnitName('player') then return false end
    local ahora, plazo = GetTime(), db.minutos * 60
    local clave = evento .. '\1' .. tostring(canal) .. '\1' .. autor .. '\1' .. texto
    local v = vistos[clave]
    if v and ahora - v.hora < plazo then
        -- El juego pregunta una vez por cada ventana: el mismo mensaje sale en todas
        if ahora == v.hora or (linea and linea > 0 and linea == v.linea) then return false end
        return true
    end
    if not v then
        cuantos = cuantos + 1
        if cuantos > 500 then Olvidar(ahora, plazo); cuantos = cuantos + 1 end
    end
    vistos[clave] = { hora = ahora, linea = linea }
    return false
end

local function Filtro(_, evento, texto, autor, _, _, _, _, _, _, canal, _, linea)
    return ChatCorto.EsRepetido(evento, texto, autor, canal, linea)
end
if ChatFrame_AddMessageEventFilter then
    for _, evento in ipairs({ 'CHAT_MSG_CHANNEL', 'CHAT_MSG_SAY', 'CHAT_MSG_YELL', 'CHAT_MSG_EMOTE' }) do
        ChatFrame_AddMessageEventFilter(evento, Filtro)
    end
end

-- Enter y flecha arriba recupera lo enviado (con su destinatario) sin tener que pulsar Alt
local function Flechas()
    for i = 1, NUM_CHAT_WINDOWS or 10 do
        local caja = _G['ChatFrame' .. i .. 'EditBox']
        if caja and caja.SetAltArrowKeyMode then caja:SetAltArrowKeyMode(not db.historial) end
    end
end

-- Sin contorno, el juego dibuja rayas entre las letras en las líneas que llevan iconos
local function Contorno()
    for i = 1, NUM_CHAT_WINDOWS or 10 do
        local marco = _G['ChatFrame' .. i]
        if marco and marco.GetFont then
            local letra, tam, banderas = marco:GetFont()
            local tiene = banderas and banderas:find('OUTLINE')
            if db.contorno and letra and not tiene then
                marco:SetFont(letra, tam, 'OUTLINE')
                marco.dfContorno = true
            elseif not db.contorno and marco.dfContorno then
                marco:SetFont(letra, tam, '')
                marco.dfContorno = nil
            end
        end
    end
end

-- Los canales pueden salir en un color propio (blanco) para que resalten con el contorno.
-- Se pinta solo al mostrar: no se cambian los colores guardados del juego
local function EsDeCanal(texto)
    if type(texto) ~= 'string' then return false end
    local t = texto:lower()
    return t:find('|hchannel:channel:', 1, true) ~= nil and t:find('|hplayer:', 1, true) ~= nil
end

local enganchados = {}
local function Enganchar(marco)
    if not marco or enganchados[marco] then return end
    enganchados[marco] = true
    local original = marco.AddMessage
    marco.AddMessage = function(self, texto, ...)
        local canal = db and db.canalesClaros and EsDeCanal(texto)
        if db and db.activado then texto = ChatCorto.Acortar(texto) end
        if canal then
            local c = db.color
            return original(self, texto, c[1], c[2], c[3], select(4, ...))
        end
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
            Flechas()
            Contorno()
        end)
    end
    Flechas()
    Contorno()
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
    if campo == 'historial' then Flechas() end
    if campo == 'contorno' then Contorno() end
end

local eventos = CreateFrame('Frame')
eventos:RegisterEvent('PLAYER_LOGIN')
-- La configuración del chat llega del servidor después: se vuelve a poner entonces
eventos:RegisterEvent('PLAYER_ENTERING_WORLD')
eventos:RegisterEvent('UPDATE_CHAT_WINDOWS')
eventos:RegisterEvent('CHANNEL_UI_UPDATE')
eventos:SetScript('OnEvent', function(_, evento)
    Iniciar()
    if evento ~= 'PLAYER_LOGIN' and db then
        Flechas()
        Contorno()
        if db.activado then ColoresDeClase() end
    end
end)
