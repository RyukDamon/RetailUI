-- Iconos en el texto de los mensajes: [H] y [A] como los logos de Horda y Alianza, y
-- las caritas escritas (:) xD :|) como emojis. Solo se cambia lo que dice el mensaje:
-- nunca el nombre del personaje ni el del canal.
-- Se puede quitar este archivo sin que falle nada del resto del chat
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Iconos = {}
DF.ChatIconos = Iconos

local RUTA = '|TInterface\\AddOns\\RetailUI\\Textures\\Chat\\Emoji\\'
local function Emoji(nombre) return RUTA .. nombre .. ':0|t' end

-- El logo ocupa solo la esquina de la textura: se recorta como hace el juego con el honor
local FACCIONES = {
    ['%[H%]'] = '|TInterface\\PVPFrame\\PVP-Currency-Horde:16:16:0:0:64:64:2:38:2:38|t',
    ['%[A%]'] = '|TInterface\\PVPFrame\\PVP-Currency-Alliance:16:16:0:0:64:64:2:38:2:38|t',
}

local CARITAS = {
    [':)'] = '1f642', [':-)'] = '1f642', ['(:'] = '1f642',
    [':D'] = '1f604', [':-D'] = '1f604',
    [':P'] = '1f61b', [':-P'] = '1f61b', [':p'] = '1f61b',
    [';)'] = '1f609', [';-)'] = '1f609',
    [':('] = '1f641', [':-('] = '1f641',
    [":'("] = '1f622', [':o'] = '1f62e', [':O'] = '1f62e',
    [':|'] = '1f610', [':-|'] = '1f610',
    ['<3'] = '2764', ['</3'] = '1f494',
}

-- Emojis de verdad (pegados de fuera): el juego no los dibuja. Nombre = número en Unicode
local UNICODE = [[1f37a 1f37b 1f389 1f440 1f44b 1f44c 1f44d 1f44e 1f44f 1f480 1f494 1f4a9 1f4aa 1f4af 1f525
    1f600 1f601 1f602 1f603 1f604 1f605 1f606 1f609 1f60a 1f60d 1f60e 1f60f 1f610 1f618 1f61b 1f61c 1f620 1f621
    1f622 1f62c 1f62d 1f62e 1f631 1f633 1f634 1f641 1f642 1f643 1f644 1f64f 1f914 1f923 1f926 1f92a 1f92b 1f937
    2705 274c 2764]]

local function Utf8(n)
    local c = string.char
    if n < 0x10000 then
        return c(224 + math.floor(n / 4096), 128 + math.floor(n / 64) % 64, 128 + n % 64)
    end
    return c(240 + math.floor(n / 262144), 128 + math.floor(n / 4096) % 64, 128 + math.floor(n / 64) % 64, 128 + n % 64)
end

local unicode = {}
for nombre in UNICODE:gmatch('%x+') do unicode[Utf8(tonumber(nombre, 16))] = nombre end

local function Palabra(palabra)
    local nombre = CARITAS[palabra]
    -- xD, XD, xd, XDDD... pero no "Xd", que así escrito es un nombre de personaje
    if not nombre and (palabra:match('^[xX]D+$') or palabra:match('^xd+$')) then nombre = '1f606' end
    if nombre then return Emoji(nombre) end
end

function Iconos.Poner(texto, facciones, emojis)
    if type(texto) ~= 'string' then return texto end
    if facciones then
        for patron, icono in pairs(FACCIONES) do texto = texto:gsub(patron, icono) end
    end
    if emojis then
        -- Solo palabras sueltas: "DPS:D" o un nombre como "Pepexd" se quedan igual
        texto = texto:gsub('%S+', Palabra)
        texto = texto:gsub('\239\184\143', '')
        for bytes, nombre in pairs(unicode) do
            if texto:find(bytes, 1, true) then texto = texto:gsub(bytes, Emoji(nombre)) end
        end
    end
    return texto
end

-- El filtro recibe solo lo que dice el mensaje; el nombre y el canal van aparte
local function Filtro(_, _, texto, ...)
    local ajustes = DF.ChatCorto and DF.ChatCorto.Ajustes()
    if not ajustes then return false end
    local nuevo = Iconos.Poner(texto, ajustes.iconos, ajustes.emojis)
    if nuevo ~= texto then return false, nuevo, ... end
    return false
end

if ChatFrame_AddMessageEventFilter then
    for _, evento in ipairs({ 'CHANNEL', 'SAY', 'YELL', 'EMOTE', 'PARTY', 'PARTY_LEADER', 'RAID', 'RAID_LEADER',
        'RAID_WARNING', 'GUILD', 'OFFICER', 'BATTLEGROUND', 'BATTLEGROUND_LEADER', 'WHISPER', 'WHISPER_INFORM' }) do
        ChatFrame_AddMessageEventFilter('CHAT_MSG_' .. evento, Filtro)
    end
end
