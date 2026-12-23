-- Jefes dentro de mazmorras y bandas, como en el mapa de Retail y en Atlas:
--  * Iconos numerados en el mapa del juego, en su piso (Datos\Jefes.lua).
--  * Entradas, salidas y pasos de piso (clic en un paso: muestra ese piso).
--  * Pestaña «Jefes» en el panel de la derecha: la lista numerada con el estilo de la Guía
--    de aventura de Retail (barra con el busto de cada jefe). Un clic abre su página: modelo,
--    habilidades (de DBM, Datos\HabilidadesJefes.lua) y botín por dificultad, filtrado por
--    clase y rol si está BotinFiltro.lua.
-- Este archivo solo MUESTRA. Todo lo que edita (colocar, mover, quitar, aprender
-- al matar) está en MapaJefesEditar.lua, que se engancha con Mapa.RegistrarEditorJefes.
-- Sin ese archivo el mapa funciona igual, solo que no se puede editar.
-- Pensado para crecer: la Guía de aventura usará Mapa.JefesDe y Mapa.AlElegirJefe.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Mapa = DF.Mapa

local FILA = 290

-----------------------------------
-- Datos

-- Lista de un mapa: { jugadores, niveles, { entradas } } o nada
function Mapa.JefesDe(id) return DF.Jefes and DF.Jefes[id] end

-- Retrato redondo de un jefe, o nada si no tiene. Orden: el icono elegido a mano en el
-- editor (Mapa.global.iconos), el de los datos (campo icono de Datos\Jefes.lua) y el
-- retrato de la Guía de aventura (Datos\RetratosJefes.lua). Segundo valor: true si es un
-- icono cuadrado del juego (se dibuja redondo con SetPortraitToTexture).
local RETRATOS = 'Interface\\AddOns\\RetailUI\\Textures\\Mapa\\Jefes\\'
Mapa.RUTA_RETRATOS = RETRATOS
local function Cuadrado(ruta) return ruta:find('^Interface\\Icons\\') ~= nil end
function Mapa.RetratoJefe(id, e)
    if not e then return nil end
    local g = Mapa.global and Mapa.global.iconos
    local elegido = g and g[e.npc or (id .. ':' .. e.n)]
    local ruta = (elegido and elegido.mapa == id and elegido.icono) or e.icono
    local m = DF.RetratosJefes and DF.RetratosJefes[id]
    local n = m and m[e.n]
    -- El retrato de la Guía gana a un icono del juego elegido a mano (se elegían cuando el jefe
    -- aún no tenía retrato); otro retrato de la Guía elegido a mano sí manda
    if ruta and not (n and Cuadrado(ruta)) then return ruta, Cuadrado(ruta) end
    return n and (RETRATOS .. n .. '.blp') or nil
end

-- Lo que está en la lista pero no es un jefe (Datos\Senales.lua): { icono, nota }, o nada
function Mapa.Senal(id, e)
    local m = e and DF.Senales and DF.Senales[id]
    return m and m[e.n]
end

-- Número con el que se ve un jefe: las señales no cuentan
function Mapa.NumeroJefe(id, e)
    if Mapa.Senal(id, e) then return nil end
    local n, datos = 0, Mapa.JefesDe(id)
    for _, otro in ipairs(datos and datos[3] or {}) do
        if not Mapa.Senal(id, otro) then n = n + 1 end
        if otro == e then return n end
    end
    return e.n
end

-- Icono de una señal: textura, recorte y si es cuadrado (se dibuja redondo). El elegido a
-- mano en el editor, o puesto en los datos, manda
function Mapa.IconoSenal(id, e)
    local g = Mapa.global and Mapa.global.iconos
    local elegido = g and g[e.npc or (id .. ':' .. e.n)]
    if (elegido and elegido.mapa == id) or e.icono then
        local ruta, cuadrado = Mapa.RetratoJefe(id, e)
        return ruta, { 0, 1, 0, 1 }, cuadrado
    end
    local icono = Mapa.Senal(id, e)[1]
    if icono:find('\\') then return icono, { 0, 1, 0, 1 }, false end
    if Mapa.TIPOS_PUNTO and Mapa.TIPOS_PUNTO[icono] then
        local textura, recorte = Mapa.IconoTipo(icono)
        return textura, recorte, false
    end
    return 'Interface\\Icons\\' .. icono, { 0, 1, 0, 1 }, true
end

-- ¿Hay algo que enseñar en su página? Los jefes siempre; una señal, si tiene botín o habilidades
local function TienePagina(id, e)
    if not Mapa.Senal(id, e) then return true end
    local b = DF.BotinJefes and DF.BotinJefes[id]
    local H = DF.HabilidadesJefes
    return (b and b[e.n] or H and H.por and e.npc and H.por[e.npc]) and true or false
end

-- Busto grande de la Guía de aventura (pestaña Modelo de la página del jefe)
local GRANDES = 'Interface\\AddOns\\RetailUI\\Textures\\Mapa\\JefesGrandes\\'
function Mapa.BustoJefe(id, e)
    local m = e and DF.RetratosJefes and DF.RetratosJefes[id]
    local n = m and m[e.n]
    return n and (GRANDES .. n .. '.blp') or nil
end

-- Imagen de cuerpo entero (Datos\JefesImagenes.lua), o nada
function Mapa.ImagenJefe(id, e)
    local m = e and DF.ImagenesJefes and DF.ImagenesJefes[id]
    local n = m and m[e.n]
    return n and ('Interface\\AddOns\\RetailUI\\Textures\\Jefes3D\\' .. n .. '.blp') or nil
end

-- ¿El juego tiene la criatura en su caché? Un enlace «unit:» solo se muestra si la conoce
-- (no le pregunta al servidor), como hace _NPCScan. Sin ella no se puede dibujar su modelo
local lectorCache
function Mapa.CriaturaEnCache(npc)
    if not npc then return false end
    if not lectorCache then
        lectorCache = CreateFrame('GameTooltip', 'RetailUIJefesCache', nil, 'GameTooltipTemplate')
    end
    lectorCache:SetOwner(WorldFrame, 'ANCHOR_NONE')
    lectorCache:SetHyperlink(('unit:0xF5300%05X000000'):format(npc))
    local hay = lectorCache:IsShown() and true or false
    lectorCache:Hide()
    return hay
end

-- El mismo jefe en otra parte lleva otro número de criatura (el Rey Exánime del Trono y el de las
-- Cámaras): si el juego conoce a ese «gemelo», sirve su modelo. Se reconocen por el nombre, sin lo
-- que va entre paréntesis
function Mapa.GemelosJefe(e)
    local lista, vistos = {}, {}
    local function Base(nombre) return (nombre or ''):gsub('%s*%(.-%)$', '') end
    local mio = Base(e.nombre)
    if e.npc then vistos[e.npc] = true end
    for _, mazmorra in pairs(DF.Jefes or {}) do
        for _, otro in ipairs(mazmorra[3] or {}) do
            if otro.npc and not vistos[otro.npc] and Base(otro.nombre) == mio then
                vistos[otro.npc] = true
                lista[#lista + 1] = otro.npc
            end
        end
    end
    table.sort(lista)
    return lista
end

-- Pone un retrato en una textura (redondo si es un icono cuadrado del juego)
function Mapa.PonerRetratoEn(t, ruta, cuadrado)
    t:SetTexCoord(0, 1, 0, 1)
    if cuadrado and SetPortraitToTexture then SetPortraitToTexture(t, ruta) else t:SetTexture(ruta) end
end
local ENTERO = { 0, 1, 0, 1 }
-- Dragón dorado alrededor del retrato (el del objetivo jefe de Retail); 2,08 veces el retrato
Mapa.MARCO_JEFE = { 'Interface\\AddOns\\RetailUI\\Textures\\Mapa\\MarcoJefe', 2.08 }
-- El dragón se puede quitar (casilla debajo del tamaño, o /df > Mapa del mundo)
function Mapa.MarcoJefe()
    local db = Mapa.Ajustes and Mapa.Ajustes()
    if not (db and db.marcoJefes) then return nil end
    return Mapa.MARCO_JEFE
end

local function Aprendidos()
    local g = Mapa.global
    if g then g.jefes = g.jefes or {} end
    return g and g.jefes
end

-- Clave de una entrada en lo guardado: su NPC, o «mapa:número» si no tiene
local function Clave(id, e) return e.npc or (id .. ':' .. e.n) end
Mapa.ClaveJefe = Clave

-- Posición de una entrada: la colocada o aprendida gana a la de los datos.
-- Si se ocultó a mano, no tiene posición (cuarto valor: 'oculto').
local function Posicion(id, e)
    local g = Aprendidos()
    local a = g and g[Clave(id, e)]
    if a and a.mapa == id then
        if a.oculto then return nil, nil, nil, 'oculto' end
        return a.x, a.y, a.piso, a.manual and 'manual' or 'muerte'
    end
    if e.x then return e.x, e.y, e.piso or 0 end
end
Mapa.PosicionJefe = Posicion

-- Entradas y salidas de un mapa: { { x, y, piso }, ... }. Las editadas a mano
-- (Mapa.global.entradas) reemplazan a las de los datos (cuarto campo de la lista).
local function Entradas(id)
    local g = Mapa.global and Mapa.global.entradas
    if g and g[id] then return g[id] end
    local datos = Mapa.JefesDe(id)
    return datos and datos[4] or {}
end
Mapa.EntradasDe = Entradas

-- Lo guardado en la cuenta que ya está en el addon (Datos\Jefes.lua, «Unir jefes.bat») se
-- descarta, así todas las cuentas ven lo mismo: lo igual a los datos y lo editado antes de la
-- última unión (campo cuando; sin él es de antes de que existiera y ya se unió). Lo editado
-- después se queda hasta la próxima unión.
local function Igual(a, b) return a and b and math.abs(a - b) < 0.0015 end
local function MismasEntradas(a, b)
    if #a ~= #b then return false end
    for i = 1, #a do
        for k = 1, 6 do
            local x, y = a[i][k], b[i][k]
            if type(x) == 'number' and type(y) == 'number' then
                if not Igual(x, y) then return false end
            elseif x ~= y and not (k == 3 and (x or 0) == (y or 0)) then
                return false
            end
        end
    end
    return true
end
function Mapa.PodarJefes()
    local g = Mapa.global
    if not (g and DF.Jefes) then return 0 end
    local unidos = DF.JefesUnidos or 0
    local function Viejo(p) return unidos > 0 and (not p.cuando or p.cuando <= unidos) end
    local quitados = 0
    for id, datos in pairs(DF.Jefes) do
        for _, e in ipairs(datos[3] or {}) do
            local clave = Clave(id, e)
            local p = g.jefes and g.jefes[clave]
            if type(p) == 'table' and p.mapa == id then
                local igual = (p.oculto and not e.x)
                    or (not p.oculto and Igual(p.x, e.x) and Igual(p.y, e.y) and (p.piso or 0) == (e.piso or 0))
                if igual or Viejo(p) then g.jefes[clave] = nil; quitados = quitados + 1 end
            end
            local ic = g.iconos and g.iconos[clave]
            if type(ic) == 'table' and ic.mapa == id and (ic.icono == e.icono or Viejo(ic)) then
                g.iconos[clave] = nil; quitados = quitados + 1
            end
        end
        local en = g.entradas and g.entradas[id]
        if en then
            local cuando = g.entradasCuando and g.entradasCuando[id]
            if MismasEntradas(en, datos[4] or {}) or (unidos > 0 and (not cuando or cuando <= unidos)) then
                g.entradas[id] = nil
                if g.entradasCuando then g.entradasCuando[id] = nil end
                quitados = quitados + 1
            end
        end
    end
    return quitados
end
local function NombrePiso(i) return Mapa.NombrePiso and Mapa.NombrePiso(i) or ('Piso ' .. i) end

-- Tamaño de jefes, entradas y pasos (Mapa.lua: el del jugador o el que trae el addon)
local function TamanoJefes()
    if Mapa.Ajustes then Mapa.Ajustes() end
    return Mapa.TamanoJefes and Mapa.TamanoJefes() or 1.4
end

-----------------------------------
-- Ganchos para el editor (MapaJefesEditar.lua). Si no está cargado, nada de esto se usa.
-- El editor es una tabla con: Activo(), Crear(lista, hijo), Ocultar(lista),
-- Refrescar(lista, datos, y) -> y, TooltipJefe(p), TooltipEntrada(p), MenuJefe(ancla, id, e),
-- MenuEntrada(pin, p), MoverJefe(p, x, y), MoverEntrada(p, x, y), TooltipFila(fila),
-- ClicFila(fila, boton) -> true si lo usó, ColorFila(e) -> r, g, b.
local editor
function Mapa.RegistrarEditorJefes(e) editor = e end
local function Editando() return editor ~= nil and editor.Activo() end

-- ¿La entrada está en el piso que se ve? (piso 0 = mapa sin pisos)
local function EnPiso(pisoJefe, piso)
    piso = piso or 0
    if pisoJefe == 0 then return piso <= 1 end
    return pisoJefe == piso
end

-- Elegir un jefe (desde el mapa o la lista). Otros módulos se enganchan aquí.
local alElegir = {}
function Mapa.AlElegirJefe(fn) alElegir[#alElegir + 1] = fn end
local elegido, detalle, pestanaPedida
-- pestana: la de la página del jefe que se abre (el clic en el mapa abre el botín)
function Mapa.ElegirJefe(id, e, pestana)
    elegido, detalle, pestanaPedida = e, true, pestana
    for _, fn in ipairs(alElegir) do fn(id, e) end
    if Mapa.modo ~= 'jefes' then Mapa.CambiarModo('jefes')
    elseif Mapa.panel then Mapa.panel:Refrescar() end
end

-----------------------------------
-- Iconos en el mapa

local function Tooltip(pin, p)
    local e = p.entrada
    GameTooltip:SetOwner(pin, 'ANCHOR_RIGHT')
    GameTooltip:SetText(e.nombre, 1, 0.82, 0)
    for _, m in ipairs(e.miembros or {}) do GameTooltip:AddLine(m[1], 1, 1, 1) end
    local senal = Mapa.Senal(p.mapa, e)
    if senal then GameTooltip:AddLine(senal[2], 1, 0.82, 0.4, true)
    else GameTooltip:AddLine('Jefe ' .. Mapa.NumeroJefe(p.mapa, e), 0.7, 0.7, 0.7) end
    if p.aprendido == 'manual' then GameTooltip:AddLine('Colocado a mano', 0.5, 0.5, 0.5)
    elseif p.aprendido then GameTooltip:AddLine('Posición vista al matarlo', 0.5, 0.5, 0.5) end
    if Editando() then editor.TooltipJefe(p)
    elseif TienePagina(p.mapa, e) then GameTooltip:AddLine('Clic: ver su ficha y su botín', 0, 1, 0) end
    GameTooltip:Show()
end

local function Clic(pin, p, boton)
    if boton == 'RightButton' then
        if Editando() then editor.MenuJefe(pin, p.mapa, p.entrada) end
        return
    end
    if TienePagina(p.mapa, p.entrada) then Mapa.ElegirJefe(p.mapa, p.entrada, 'botin') end
end

-- Puntos sueltos (cofre, portales): se definen más abajo
local SUELTOS

-- Entradas, salidas y pasos de piso
local function TooltipEntrada(pin, p)
    GameTooltip:SetOwner(pin, 'ANCHOR_RIGHT')
    GameTooltip:SetText(p.nombre, 1, 0.82, 0)
    if p.suelto then GameTooltip:AddLine(SUELTOS[p.suelto][3], 1, 1, 1, true)
    elseif p.clase == nil and not p.destino then GameTooltip:AddLine('Por aquí se entra y se sale', 1, 1, 1) end
    if p.destino then
        local hay = false
        for _, e in ipairs(Mapa.JefesDe(p.mapa)[3]) do
            local x, _, pisoJefe = Posicion(p.mapa, e)
            if x and EnPiso(pisoJefe, p.destino) and not Mapa.Senal(p.mapa, e) then
                if not hay then GameTooltip:AddLine('Jefes de ese piso:', 1, 1, 1); hay = true end
                GameTooltip:AddLine('  ' .. Mapa.NumeroJefe(p.mapa, e) .. ') ' .. e.nombre, 0.8, 0.8, 0.8)
            end
        end
        if not Editando() then GameTooltip:AddLine('Clic: ver ese piso', 0, 1, 0) end
    end
    if Editando() then editor.TooltipEntrada(p) end
    GameTooltip:Show()
end
-- Clases de entrada: { clave guardada, nombre, color }. nil = entrada y salida (un solo lugar)
local CLASES = {
    { nil, 'Entrada y salida' },
    { 'entrada', 'Solo entrada', { 0.5, 1, 0.5 } },
    { 'salida', 'Solo salida', { 1, 0.45, 0.4 } },
    { 'paso', 'Paso a otro piso', { 0.45, 0.8, 1 } },
}
-- Iconos de una entrada: { clave guardada, nombre, tipo de punto }. nil = entrada de mazmorra.
-- Es el mismo punto: solo cambia cómo se ve (una puerta, un portal, el teletransportador de ICC...).
-- El cuarto campo agrupa en un submenú (GRUPOS) los que se parecen.
local ICONOS = {
    { nil, 'Entrada', nil },
    { 'puerta', 'Puerta', 'puerta' },
    { 'puertaArr', 'Puerta (subir)', 'puertaArr' },
    { 'puertaAba', 'Puerta (bajar)', 'puertaAba' },
    { 'puertaIzq', 'Puerta (izquierda)', 'puertaIzq' },
    { 'puertaDer', 'Puerta (derecha)', 'puertaDer' },
    { 'cuevaArr', 'Cueva (subir)', 'cuevaArr' },
    { 'cuevaAba', 'Cueva (bajar)', 'cuevaAba' },
    { 'portal', 'Portal', 'portalInst', 'portal' },
    { 'portalAzul', 'Portal azul', 'portalAzul', 'portal' },
    { 'portalRojo', 'Portal rojo', 'portalRojo', 'portal' },
    { 'tele', 'Teletransportador', 'tele', 'portal' },
    { 'orbe', 'Orbe de teletransporte', 'orbe', 'portal' },
    { 'teleRunico', 'Teletransportador rúnico', 'teleRunico', 'portal' },
    { 'ascensor', 'Ascensor de la Ciudadela', 'ascensor', 'portal' },
    { 'portalArcano', 'Portal arcano', 'portalArcano', 'portal' },
    { 'portalLK', 'Portal del Rey Exánime', 'portalLK', 'portal' },
    { 'porton', 'Portón', 'porton', 'porton' },
    { 'portonArr', 'Portón (subir)', 'portonArr', 'porton' },
    { 'portonAba', 'Portón (bajar)', 'portonAba', 'porton' },
    { 'portonIzq', 'Portón (izquierda)', 'portonIzq', 'porton' },
    { 'portonDer', 'Portón (derecha)', 'portonDer', 'porton' },
    { 'flechaN', 'Flecha arriba', 'flechaN', 'flecha' },
    { 'flechaS', 'Flecha abajo', 'flechaS', 'flecha' },
    { 'flechaO', 'Flecha izquierda', 'flechaO', 'flecha' },
    { 'flechaE', 'Flecha derecha', 'flechaE', 'flecha' },
    { 'flechaNO', 'Flecha arriba izquierda', 'flechaNO', 'flecha' },
    { 'flechaNE', 'Flecha arriba derecha', 'flechaNE', 'flecha' },
    { 'flechaSO', 'Flecha abajo izquierda', 'flechaSO', 'flecha' },
    { 'flechaSE', 'Flecha abajo derecha', 'flechaSE', 'flecha' },
    { 'escaleraSube', 'Escalera (subir, derecha)', 'escaleraSube', 'flecha' },
    { 'escaleraSubeIzq', 'Escalera (subir, izquierda)', 'escaleraSubeIzq', 'flecha' },
    { 'escaleraBaja', 'Escalera (bajar, derecha)', 'escaleraBaja', 'flecha' },
    { 'escaleraBajaIzq', 'Escalera (bajar, izquierda)', 'escaleraBajaIzq', 'flecha' },
    { 'salto', 'Salto o caída (derecha)', 'salto', 'flecha' },
    { 'saltoIzq', 'Salto o caída (izquierda)', 'saltoIzq', 'flecha' },
}
-- Submenús del editor, para iconos y puntos: { grupo, nombre }
local GRUPOS = { { 'portal', 'Portal / Orbe' }, { 'porton', 'Portón' }, { 'flecha', 'Flechas y escaleras' },
    { 'cofre', 'Cofres' }, { 'otros', 'Otros' } }
-- Puntos sueltos que se ponen como una entrada (cuarto campo = su clave): { nombre, tipo de punto,
-- ayuda, nombre en los menús }. Los del mismo grupo se pueden cambiar entre sí
SUELTOS = {
    cofre = { 'Cofre', 'cofre', 'Aparece aquí al vencer al jefe: ¡no olvides abrirlo!', grupo = 'cofre' },
    portalCiudad = { 'Portal', 'portalCiudad', 'Un portal de mago: úsalo para ir a la ciudad.', 'Portal a una ciudad (azul)', grupo = 'portal' },
    portalCiudadRojo = { 'Portal', 'portalCiudadRojo', 'Un portal de mago: úsalo para ir a la ciudad.', 'Portal a una ciudad (rojo)', grupo = 'portal' },
    orbe = { 'Orbe de teletransporte', 'orbe', 'Úsalo para ir a otra zona.', grupo = 'portal' },
    teleRunico = { 'Teletransportador', 'teleRunico', 'Úsalo para ir a otra zona.', 'Teletransportador rúnico', grupo = 'portal' },
    ascensor = { 'Ascensor', 'ascensor', 'Sube y baja entre los niveles.', 'Ascensor de la Ciudadela', grupo = 'portal' },
    portalArcano = { 'Portal', 'portalArcano', 'Úsalo para ir a otra zona.', 'Portal arcano', grupo = 'portal' },
    portalLK = { 'Portal', 'portalLK', 'Úsalo para ir a otra zona.', 'Portal del Rey Exánime', grupo = 'portal' },
    porton = { 'Portón', 'porton', 'Por aquí se pasa.', 'Portón', grupo = 'porton' },
    portonArr = { 'Portón', 'portonArr', 'Por aquí se pasa.', 'Portón (subir)', grupo = 'porton' },
    portonAba = { 'Portón', 'portonAba', 'Por aquí se pasa.', 'Portón (bajar)', grupo = 'porton' },
    portonIzq = { 'Portón', 'portonIzq', 'Por aquí se pasa.', 'Portón (izquierda)', grupo = 'porton' },
    portonDer = { 'Portón', 'portonDer', 'Por aquí se pasa.', 'Portón (derecha)', grupo = 'porton' },
    flechaN = { 'Avanza', 'flechaN', 'Sigue avanzando por aquí.', 'Flecha arriba', grupo = 'flecha' },
    flechaS = { 'Avanza', 'flechaS', 'Sigue avanzando por aquí.', 'Flecha abajo', grupo = 'flecha' },
    flechaO = { 'Avanza', 'flechaO', 'Sigue avanzando por aquí.', 'Flecha izquierda', grupo = 'flecha' },
    flechaE = { 'Avanza', 'flechaE', 'Sigue avanzando por aquí.', 'Flecha derecha', grupo = 'flecha' },
    flechaNO = { 'Avanza', 'flechaNO', 'Sigue avanzando por aquí.', 'Flecha arriba izquierda', grupo = 'flecha' },
    flechaNE = { 'Avanza', 'flechaNE', 'Sigue avanzando por aquí.', 'Flecha arriba derecha', grupo = 'flecha' },
    flechaSO = { 'Avanza', 'flechaSO', 'Sigue avanzando por aquí.', 'Flecha abajo izquierda', grupo = 'flecha' },
    flechaSE = { 'Avanza', 'flechaSE', 'Sigue avanzando por aquí.', 'Flecha abajo derecha', grupo = 'flecha' },
    escaleraSube = { 'Escaleras para subir', 'escaleraSube', 'Sube por las escaleras.', 'Escalera (subir, derecha)', grupo = 'flecha' },
    escaleraSubeIzq = { 'Escaleras para subir', 'escaleraSubeIzq', 'Sube por las escaleras.', 'Escalera (subir, izquierda)', grupo = 'flecha' },
    escaleraBaja = { 'Escaleras para bajar', 'escaleraBaja', 'Baja por las escaleras.', 'Escalera (bajar, derecha)', grupo = 'flecha' },
    escaleraBajaIzq = { 'Escaleras para bajar', 'escaleraBajaIzq', 'Baja por las escaleras.', 'Escalera (bajar, izquierda)', grupo = 'flecha' },
    salto = { 'Salto', 'salto', 'Déjate caer o salta por aquí.', 'Salto o caída (derecha)', grupo = 'flecha' },
    saltoIzq = { 'Salto', 'saltoIzq', 'Déjate caer o salta por aquí.', 'Salto o caída (izquierda)', grupo = 'flecha' },
    cofreAzul = { 'Cofre', 'cofreAzul', 'Aparece aquí al vencer al jefe: ¡no olvides abrirlo!', 'Cofre azul', grupo = 'cofre' },
    barril = { 'Barril', 'barril', 'Un barril.', grupo = 'otros' },
    monedas = { 'Monedas', 'monedas', 'Aquí hay monedas.', grupo = 'otros' },
    mision = { 'Misión', 'mision', 'Aquí se recoge una misión.', grupo = 'otros' },
    entregar = { 'Entregar misión', 'entregar', 'Aquí se entrega una misión.', grupo = 'otros' },
    hablar = { 'Hablar', 'hablar', 'Habla aquí con el personaje.', grupo = 'otros' },
    palanca = { 'Palanca', 'palanca', 'Una palanca que hay que accionar.', grupo = 'otros' },
    boton = { 'Botón', 'boton', 'Un botón que hay que pulsar.', grupo = 'otros' },
    mecanismo = { 'Mecanismo', 'mecanismo', 'Un mecanismo que hay que usar.', grupo = 'otros' },
    cofreICC = { 'Cofre', 'cofreICC', 'Aparece aquí al vencer al jefe: ¡no olvides abrirlo!', 'Cofre de la Ciudadela', grupo = 'cofre' },
    cofreMetal = { 'Cofre', 'cofreMetal', 'Aparece aquí al vencer al jefe: ¡no olvides abrirlo!', 'Cofre reforzado', grupo = 'cofre' },
}
local ORDEN_SUELTOS = { 'cofre', 'cofreICC', 'cofreMetal', 'portalCiudad', 'portalCiudadRojo', 'orbe', 'teleRunico', 'ascensor', 'portalArcano', 'portalLK',
    'porton', 'portonArr', 'portonAba', 'portonIzq', 'portonDer',
    'flechaN', 'flechaS', 'flechaO', 'flechaE', 'flechaNO', 'flechaNE', 'flechaSO', 'flechaSE', 'escaleraSube', 'escaleraSubeIzq', 'escaleraBaja', 'escaleraBajaIzq', 'salto', 'saltoIzq',
    'cofreAzul', 'barril', 'monedas', 'mision', 'entregar', 'hablar', 'palanca', 'boton', 'mecanismo' }
local function IconoDe(clave)
    for _, i in ipairs(ICONOS) do if i[1] == clave then return i end end
    return ICONOS[1]
end
local function Clase(clave)
    for _, c in ipairs(CLASES) do if c[1] == clave then return c end end
    return CLASES[1]
end
local function ClicEntrada(pin, p, boton)
    if boton == 'RightButton' then
        if Editando() then editor.MenuEntrada(pin, p) end
        return
    end
    if p.destino and not Editando() then Mapa.CambiarPiso(p.destino) end
end

-- Lo que el editor necesita de aquí (sin copiar código)
Mapa.JefesComun = {
    Aprendidos = Aprendidos, Clave = Clave, Posicion = Posicion, Entradas = Entradas, EnPiso = EnPiso,
    CLASES = CLASES, ICONOS = ICONOS, Clase = Clase, NombrePiso = NombrePiso,
    SUELTOS = SUELTOS, ORDEN_SUELTOS = ORDEN_SUELTOS, GRUPOS = GRUPOS,
    Elegido = function() return elegido end,
}

-- Las señales no tapan a nadie: si caen encima de un jefe, una entrada u otra señal, se
-- dibujan al lado (la posición guardada no cambia; en el editor se ven donde están)
local ANGULOS = { 0, 180, 90, 270, 45, 135, 225, 315 }
local function Apartar(lista)
    local k = TamanoJefes() / 2.8
    local rx, ry = 0.062 * k, 0.093 * k
    local puestas = {}
    local function Libre(p, x, y)
        if x < 0.03 or x > 0.97 or y < 0.04 or y > 0.96 then return false end
        for _, o in ipairs(lista) do
            if o ~= p and (o.tipo ~= 'senal' or puestas[o]) then
                local dx, dy = (x - o.x) / rx, (y - o.y) / ry
                if dx * dx + dy * dy < 1 then return false end
            end
        end
        return true
    end
    local function Hueco(p)
        if Libre(p, p.x, p.y) then return p.x, p.y end
        for _, r in ipairs({ 1.05, 1.6, 2.2 }) do
            for _, a in ipairs(ANGULOS) do
                local x = p.x + math.cos(math.rad(a)) * rx * r
                local y = p.y + math.sin(math.rad(a)) * ry * r
                if Libre(p, x, y) then return x, y end
            end
        end
        return p.x, p.y
    end
    for _, p in ipairs(lista) do
        if p.tipo == 'senal' then
            p.x, p.y = Hueco(p)
            puestas[p] = true
        end
    end
end

Mapa.RegistrarFuente('jefes', {
    Obtener = function(id, piso)
        local datos = Mapa.JefesDe(id)
        if not datos then return end
        local lista = {}
        for _, e in ipairs(datos[3]) do
            local x, y, pisoJefe, aprendido = Posicion(id, e)
            if x and EnPiso(pisoJefe, piso) and Mapa.Senal(id, e) then
                local textura, recorte, cuadrado = Mapa.IconoSenal(id, e)
                lista[#lista + 1] = { x = x, y = y, tipo = 'senal', nombre = e.nombre, icono = textura,
                    recorte = recorte, redondo = cuadrado, entrada = e, mapa = id, aprendido = aprendido,
                    Tooltip = Tooltip, Clic = Clic, escala = TamanoJefes() * 0.8,
                    Mover = Editando() and editor.MoverJefe or nil }
            elseif x and EnPiso(pisoJefe, piso) then
                -- Con retrato, el jefe se ve con su cara; sin él, la calavera de siempre
                local retrato, cuadrado = Mapa.RetratoJefe(id, e)
                lista[#lista + 1] = { x = x, y = y, tipo = 'jefe', numero = Mapa.NumeroJefe(id, e), nombre = e.nombre,
                    icono = retrato, recorte = retrato and ENTERO or nil, marco = retrato and Mapa.MarcoJefe() or nil,
                    redondo = cuadrado,
                    entrada = e, mapa = id, aprendido = aprendido, Tooltip = Tooltip, Clic = Clic, escala = TamanoJefes(),
                    Mover = Editando() and editor.MoverJefe or nil }
            end
        end
        for k, en in ipairs(Entradas(id)) do
            local s = SUELTOS[en[4] or '']
            if s and EnPiso(en[3] or 0, piso) then
                local textura, recorte = Mapa.IconoTipo(s[2])
                lista[#lista + 1] = { x = en[1], y = en[2], tipo = 'entrada', clase = en[4], suelto = en[4],
                    nombre = s[1], mapa = id, indice = k, escala = TamanoJefes() * (en[7] or 1), tamano = en[7] or 1, icono = textura, recorte = recorte,
                    Tooltip = TooltipEntrada, Clic = ClicEntrada, Mover = Editando() and editor.MoverEntrada or nil }
            elseif EnPiso(en[3] or 0, piso) then
                local c, ic = Clase(en[4]), IconoDe(en[6])
                local destino = c[1] == 'paso' and en[5]
                local nombre = destino and ('Paso a ' .. NombrePiso(destino)) or c[2]
                if ic[1] then nombre = ic[2] .. ': ' .. nombre end
                lista[#lista + 1] = { x = en[1], y = en[2],
                    tipo = destino and 'paso' or c[1] == 'salida' and 'salida' or 'entrada', clase = c[1], iconoElegido = ic[1],
                    nombre = nombre, mapa = id, indice = k, destino = destino, numero = destino and ('→' .. destino) or nil,
                    -- El color solo tiñe el icono de entrada; los demás iconos se ven tal cual
                    color = not ic[1] and c[3] or nil, escala = TamanoJefes() * (en[7] or 1), tamano = en[7] or 1,
                    icono = ic[3] and (Mapa.IconoTipo(ic[3])) or nil, recorte = ic[3] and select(2, Mapa.IconoTipo(ic[3])) or nil,
                    Tooltip = TooltipEntrada, Clic = ClicEntrada, Mover = Editando() and editor.MoverEntrada or nil }
            end
        end
        if not Editando() then Apartar(lista) end
        return lista
    end,
})

-- Resaltar el icono de un jefe (al pasar por su fila)
local function Resaltar(e, encender)
    for _, pin in ipairs(Mapa.Pines and Mapa.Pines() or {}) do
        if pin:IsShown() and pin.punto and pin.punto.entrada == e then
            if encender then pin:LockHighlight() else pin:UnlockHighlight() end
        end
    end
end

-----------------------------------
-- Pestaña «Jefes»

-- Arte de la Guía de aventura de Retail (Diario de encuentros, vía NewEra): la barra
-- marrón del jefe con el hueco del busto, y la fila de un objeto con el marco del icono
local GUIA = 'Interface\\AddOns\\RetailUI\\Textures\\Mapa\\Guia'
local ALTO_JEFE, ALTO_OBJETO = 49, 38

-- El botón de jefe de la Guía de aventuras (hoja Textures\Guia\Diario), a la medida del panel
local DIARIO = 'Interface\\AddOns\\RetailUI\\Textures\\Guia\\Diario'
local BOTON = {
    normal = { 0.00195313, 0.63671875, 0.21386719, 0.26757813 },
    pulsado = { 0.00195313, 0.63671875, 0.10253906, 0.15625000 },
    luz = { 0.00195313, 0.63671875, 0.15820313, 0.21191406 },
}

-- Retrato del jefe: el busto grande de la Guía asoma por encima del botón, como en su página;
-- un icono redondo o la calavera del mapa, más pequeños en el hueco
local function PonerRetrato(t, id, e)
    if Mapa.Senal(id, e) then
        local textura, recorte, cuadrado = Mapa.IconoSenal(id, e)
        t:ClearAllPoints()
        t:SetWidth(30); t:SetHeight(30)
        t:SetPoint('LEFT', 31, 0)
        t:SetTexCoord(unpack(recorte))
        if cuadrado and SetPortraitToTexture then SetPortraitToTexture(t, textura) else t:SetTexture(textura) end
        return
    end
    local retrato, cuadrado = Mapa.RetratoJefe(id, e)
    t:ClearAllPoints()
    if retrato and not cuadrado and retrato:find(RETRATOS, 1, true) then
        t:SetWidth(110); t:SetHeight(55)
        t:SetPoint('TOPLEFT', -3, 8)
        t:SetTexture((retrato:gsub('\\Jefes\\', '\\JefesGrandes\\')))
        t:SetTexCoord(0, 1, 0, 1)
        return
    end
    t:SetWidth(32); t:SetHeight(32)
    t:SetPoint('LEFT', 30, 1)
    if retrato then Mapa.PonerRetratoEn(t, retrato, cuadrado)
    else
        local textura, recorte = Mapa.IconoTipo('jefe')
        t:SetTexture(textura); t:SetTexCoord(unpack(recorte))
    end
end

local function NuevaFila(hijo)
    local b = CreateFrame('Button', nil, hijo)
    b:SetWidth(FILA - 10); b:SetHeight(ALTO_JEFE - 2)
    local function Fondo(capa, coords)
        local t = b:CreateTexture(nil, capa)
        t:SetTexture(DIARIO)
        t:SetTexCoord(unpack(coords))
        t:SetAllPoints()
        return t
    end
    b.fondo = Fondo('BACKGROUND', BOTON.normal)
    b:SetNormalTexture(b.fondo)
    b:SetPushedTexture(Fondo('BACKGROUND', BOTON.pulsado))
    -- El elegido: un brillo dorado encima de la barra
    b.luz = b:CreateTexture(nil, 'BORDER')
    b.luz:SetPoint('TOPLEFT', 3, -3); b.luz:SetPoint('BOTTOMRIGHT', -3, 3)
    b.luz:SetTexture(1, 0.75, 0.2, 0.22)
    b.luz:Hide()
    local brillo = Fondo('HIGHLIGHT', BOTON.luz)
    brillo:SetBlendMode('ADD')
    b:SetHighlightTexture(brillo)
    b.retrato = b:CreateTexture(nil, 'OVERLAY')
    -- Número del jefe, abajo a la izquierda del busto
    b.numero = Mapa.Texto(b, 'GameFontNormal', 12)
    b.numero:SetPoint('BOTTOMLEFT', 4, 3)
    b.numero:SetTextColor(1, 0.82, 0)
    b.texto = Mapa.Texto(b, 'GameFontHighlight', 12)
    b.texto:SetPoint('LEFT', 94, 1)
    b.texto:SetWidth(FILA - 10 - 94 - 36)
    b.piso = Mapa.Texto(b, 'GameFontDisableSmall', 10)
    b.piso:SetPoint('BOTTOMRIGHT', -10, 5)
    b.piso:SetTextColor(0.8, 0.72, 0.56)
    b:SetScript('OnEnter', function(self)
        Resaltar(self.entrada, true)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText(self.entrada.nombre, 1, 0.82, 0)
        for _, m in ipairs(self.entrada.miembros or {}) do GameTooltip:AddLine(m[1], 1, 1, 1) end
        local senal = Mapa.Senal(self.mapa, self.entrada)
        if senal then GameTooltip:AddLine(senal[2], 1, 0.82, 0.4, true) end
        if Editando() then editor.TooltipFila(self)
        else
            if TienePagina(self.mapa, self.entrada) then
                GameTooltip:AddLine('Clic: ver su página (habilidades y botín)', 0, 1, 0)
            end
            if self.otroPiso then GameTooltip:AddLine('Está en otro piso del mapa: se muestra ese piso', 0.7, 0.7, 0.7, true) end
        end
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function(self) Resaltar(self.entrada, false); GameTooltip:Hide() end)
    b:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    b:SetScript('OnClick', function(self, boton)
        if Editando() and editor.ClicFila(self, boton) then return end
        if boton == 'RightButton' then return end
        if PlaySound then PlaySound('igMainMenuOptionCheckBoxOn') end
        if self.otroPiso then Mapa.CambiarPiso(self.otroPiso) end
        if TienePagina(self.mapa, self.entrada) then Mapa.ElegirJefe(self.mapa, self.entrada) end
    end)
    return b
end

-----------------------------------
-- Botín de un jefe por dificultad (Datos\BotinJefes.lua), debajo de su fila

-- Botín de una entrada: { { dificultad, objetos de Alianza, objetos de Horda } }
function Mapa.BotinDe(id, e)
    local m = DF.BotinJefes and DF.BotinJefes[id]
    return m and m[e.n]
end

local function Objetos(dif)
    if dif[3] and UnitFactionGroup and UnitFactionGroup('player') == 'Horde' then return dif[3] end
    return dif[2]
end

-- Dificultad elegida: la última que se usó, si este jefe la tiene
local function Dificultad(botin)
    local db = Mapa.Ajustes and Mapa.Ajustes()
    local guardada = db and db.dificultadBotin
    for _, d in ipairs(botin) do
        if d[1] == guardada then return d end
    end
    return botin[1]
end

-- El servidor manda los datos de un objeto la primera vez que se pide:
-- se piden de a uno, despacio, solo los que se están viendo
local lector
local function Pedir(objeto)
    if not lector then
        lector = CreateFrame('GameTooltip', 'RetailUIBotinLector', nil, 'GameTooltipTemplate')
        lector:SetOwner(WorldFrame, 'ANCHOR_NONE')
    end
    lector:SetHyperlink('item:' .. objeto)
end

-- Ficha del objeto, siempre por encima del mapa
local function FichaObjeto(b)
    GameTooltip:SetOwner(b, 'ANCHOR_RIGHT')
    if GameTooltip.SetFrameStrata then GameTooltip:SetFrameStrata('TOOLTIP') end
    local _, enlace = GetItemInfo(b.objeto)
    if enlace then
        GameTooltip:SetHyperlink(enlace)
    else
        -- El juego todavía no lo tiene: se pide ya y la descripción se pone sola al llegar
        GameTooltip:SetText('Cargando...', 0.6, 0.6, 0.6)
        GameTooltip:AddLine('Pidiendo los datos del objeto al servidor.', 1, 1, 1, true)
        Pedir(b.objeto)
        b.pedido = GetTime and GetTime() or 0
    end
    GameTooltip:Show()
end

local function NuevoObjeto(hijo)
    local b = CreateFrame('Button', nil, hijo)
    b:SetWidth(FILA - 14); b:SetHeight(ALTO_OBJETO - 2)
    b.fondo = b:CreateTexture(nil, 'BACKGROUND')
    b.fondo:SetAllPoints()
    b.fondo:SetTexture(GUIA)
    b.fondo:SetTexCoord(0, 320 / 512, 64 / 128, 110 / 128)
    b:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
    b.icono = b:CreateTexture(nil, 'ARTWORK')
    b.icono:SetWidth(28); b.icono:SetHeight(28)
    b.icono:SetPoint('LEFT', 5, 0)
    -- Una sola línea: los nombres largos se cortan con «...» para no pisar la ranura
    b.texto = Mapa.Texto(b, 'GameFontHighlight', 12)
    b.texto:SetPoint('TOPLEFT', 42, -3)
    b.texto:SetWidth(FILA - 14 - 48)
    b.texto:SetHeight(15)
    b.ranura = Mapa.Texto(b, 'GameFontHighlightSmall', 10)
    b.ranura:SetPoint('BOTTOMLEFT', 42, 4)
    b.ranura:SetTextColor(0.92, 0.88, 0.78)
    -- Marca «BiS» arriba a la derecha (lo mejor para tu rama según WoWSims)
    b.bis = Mapa.Texto(b, 'GameFontNormalSmall', 10)
    b.bis:SetPoint('TOPRIGHT', -8, -4)
    b.bis:SetText('BiS')
    b.bis:SetTextColor(1, 0.5, 0)
    b.bis:Hide()
    function b:MarcarBis(si)
        if si then self.bis:Show() else self.bis:Hide() end
        self.texto:SetWidth(FILA - 14 - 48 - (si and 26 or 0))
    end
    b.tipo = Mapa.Texto(b, 'GameFontHighlightSmall', 10)
    b.tipo:SetPoint('BOTTOMRIGHT', -8, 4)
    b.tipo:SetJustifyH('RIGHT')
    b.tipo:SetTextColor(0.92, 0.88, 0.78)
    b:SetScript('OnEnter', FichaObjeto)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    b:SetScript('OnClick', function(self)
        local _, enlace = GetItemInfo(self.objeto)
        if not enlace then return end
        if IsModifiedClick('CHATLINK') and ChatEdit_InsertLink then ChatEdit_InsertLink(enlace)
        elseif IsModifiedClick('DRESSUP') and DressUpItemLink then DressUpItemLink(enlace) end
    end)
    function b:Poner(objeto)
        self.objeto = objeto
        local nombre, _, calidad, _, _, _, subtipo, _, ranura, icono = GetItemInfo(objeto)
        self.icono:SetTexture(icono or (GetItemIcon and GetItemIcon(objeto)) or 'Interface\\Icons\\INV_Misc_QuestionMark')
        self.texto:SetText(nombre or 'Cargando...')
        local c = calidad and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[calidad]
        if c then self.texto:SetTextColor(c.r, c.g, c.b) else self.texto:SetTextColor(0.6, 0.6, 0.6) end
        -- Debajo: dónde se pone (Pecho, Una mano) y de qué es (Placas, Espada)
        local donde = type(ranura) == 'string' and ranura ~= '' and _G[ranura] or ''
        self.ranura:SetText(type(donde) == 'string' and donde or '')
        self.tipo:SetText(donde ~= '' and type(subtipo) == 'string' and subtipo or '')
        return nombre ~= nil
    end
    return b
end

-----------------------------------
-- Habilidades del jefe (Datos\HabilidadesJefes.lua, sacadas de DBM)

-- Qué hacer según el tipo de aviso de DBM: rol y consejo
local CONSEJOS = {
    provocar = { 'tanque', 'Cambiad de tanque cuando la lance.' },
    defensivo = { 'tanque', 'Usa un defensivo cuando la lance.' },
    acumulaciones = { 'tanque', 'Cuidado con sus acumulaciones: cambiad de tanque.' },
    disipar = { 'sanador', 'Disípala de tus compañeros.' },
    interrumpir = { 'dps', 'Interrúmpela.' },
    cambiar = { 'dps', 'Cambia de objetivo cuando salga.' },
    esbirros = { 'dps', 'Mata a los esbirros que trae.' },
    reflejo = { 'dps', 'Deja de atacar mientras la tenga.' },
    suelo = { 'todos', 'Sal de ella: hace daño en el suelo.' },
    correr = { 'todos', 'Aléjate corriendo cuando la lance.' },
    esquivar = { 'todos', 'Esquívala.' },
    absorber = { 'todos', 'Poneos juntos para repartir el daño.' },
    apartarse = { 'todos', 'Apártate de los demás si te toca.' },
    quieto = { 'todos', 'Deja de moverte mientras dure.' },
    mirar = { 'todos', 'Mira hacia otro lado.' },
    aviso = { 'todos', 'DBM avisa de ella: atento.' },
    habilidad = { 'todos', 'Pasa el ratón para ver qué hace.' },
}
local ROL_TEXTO = { tanque = 'Tanque', sanador = 'Sanador', dps = 'DPS', todos = 'Todos' }
local ROL_COLOR = { tanque = { 0.2, 0.4, 0.85 }, sanador = { 0.15, 0.6, 0.25 }, dps = { 0.75, 0.2, 0.15 }, todos = { 0.3, 0.3, 0.3 } }

-- Datos de DBM del jefe (o de un miembro del grupo): fases y { hechizo, tipo }
local function DatosDBM(e)
    local H = DF.HabilidadesJefes
    if not H then return end
    local i = e.npc and H.por[e.npc]
    for _, m in ipairs(e.miembros or {}) do i = i or (m[2] and H.por[m[2]]) end
    return i and H.lista[i]
end
Mapa.HabilidadesDe = DatosDBM

-- Lista para mostrar: sin repetidos (el mismo hechizo en 10 y 25) y lo de tu rol primero
local function Habilidades(e, rol)
    local datos = DatosDBM(e)
    if not datos then return nil, 0 end
    local vistas, propias, comunes = {}, {}, {}
    for k = 2, #datos do
        local id, tipo = datos[k][1], datos[k][2]
        local nombre, _, icono = GetSpellInfo(id)
        if nombre and not vistas[nombre] then
            vistas[nombre] = true
            local c = CONSEJOS[tipo] or CONSEJOS.habilidad
            local h = { id = id, nombre = nombre, icono = icono, rol = c[1], consejo = c[2] }
            if h.rol == 'todos' then comunes[#comunes + 1] = h
            elseif not rol or rol == 'todos' or h.rol == rol then propias[#propias + 1] = h end
        end
    end
    for _, h in ipairs(comunes) do propias[#propias + 1] = h end
    return propias, datos[1]
end
Mapa.HabilidadesJefe = Habilidades

local function NuevaHabilidad(hijo)
    local b = CreateFrame('Button', nil, hijo)
    b:SetWidth(FILA - 14); b:SetHeight(ALTO_OBJETO - 2)
    b.fondo = b:CreateTexture(nil, 'BACKGROUND')
    b.fondo:SetAllPoints()
    b.fondo:SetTexture(GUIA)
    b.fondo:SetTexCoord(0, 320 / 512, 64 / 128, 110 / 128)
    b:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
    b.icono = b:CreateTexture(nil, 'ARTWORK')
    b.icono:SetWidth(28); b.icono:SetHeight(28)
    b.icono:SetPoint('LEFT', 5, 0)
    b.rolFondo = b:CreateTexture(nil, 'ARTWORK')
    b.rolFondo:SetHeight(14)
    b.rolFondo:SetPoint('TOPRIGHT', -6, -4)
    b.rol = Mapa.Texto(b, 'GameFontHighlightSmall', 10)
    b.rol:SetPoint('CENTER', b.rolFondo, 'CENTER', 0, 0)
    b.texto = Mapa.Texto(b, 'GameFontNormal', 12)
    b.texto:SetPoint('TOPLEFT', 42, -3)
    b.texto:SetPoint('RIGHT', b.rolFondo, 'LEFT', -4, 0)
    b.texto:SetHeight(15)
    b.consejo = Mapa.Texto(b, 'GameFontHighlightSmall', 10)
    b.consejo:SetPoint('BOTTOMLEFT', 42, 4)
    b.consejo:SetWidth(FILA - 14 - 50)
    b.consejo:SetHeight(13)
    b.consejo:SetTextColor(0.92, 0.88, 0.78)
    b:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        if GameTooltip.SetFrameStrata then GameTooltip:SetFrameStrata('TOOLTIP') end
        GameTooltip:SetHyperlink('spell:' .. self.h.id)
        GameTooltip:AddLine(' ')
        GameTooltip:AddLine(ROL_TEXTO[self.h.rol] .. ': ' .. self.h.consejo, 0.4, 0.8, 1, true)
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    b:SetScript('OnClick', function(self)
        if IsModifiedClick('CHATLINK') and ChatEdit_InsertLink and GetSpellLink then
            local enlace = GetSpellLink(self.h.id)
            if enlace then ChatEdit_InsertLink(enlace) end
        end
    end)
    function b:Poner(h)
        self.h = h
        self.icono:SetTexture(h.icono)
        self.texto:SetText(h.nombre)
        self.consejo:SetText(h.consejo)
        self.rol:SetText(ROL_TEXTO[h.rol])
        local c = ROL_COLOR[h.rol]
        self.rolFondo:SetTexture(c[1], c[2], c[3], 0.9)
        self.rolFondo:SetWidth((self.rol:GetStringWidth() or 30) + 10)
    end
    return b
end

-----------------------------------
-- Página de un jefe: volver, ver en el mapa, modelo y pestañas Habilidades y Botín

local function Boton(padre, nombre, texto, ancho)
    local b = CreateFrame('Button', nombre, padre, 'UIPanelButtonTemplate')
    b:SetWidth(ancho); b:SetHeight(22)
    b:SetText(texto)
    return b
end

-- Mapas cuyos jefes sueltan objetos de todas las clases: ahí el filtro deja elegir otra clase
-- (Cámara de Archavon). En los demás, solo tu clase o todos los objetos
local OTRAS_CLASES = { [532] = true }

-- Filtro del botín elegido: tu clase (con tu rol o el elegido), todos ('todos') u otra clase
-- (solo donde OTRAS_CLASES)
local function FiltroBotin(id)
    local F = DF.BotinFiltro
    if not F then return end
    local db = Mapa.Ajustes and Mapa.Ajustes() or {}
    local tuClase, tuRol = F.Tuyo()
    if db.filtroClase == 'todos' then return nil end
    if OTRAS_CLASES[id] and db.filtroOtraClase and db.filtroOtraClase ~= tuClase then
        return db.filtroOtraClase, nil
    end
    local rol = db.filtroRol
    if rol == nil then rol = tuRol end
    if rol == 'todos' then rol = nil end
    return tuClase, rol
end

local function TextoFiltro(id)
    local F = DF.BotinFiltro
    local clase, rol = FiltroBotin(id)
    if not clase then return 'Todos los objetos' end
    -- El rol primero: si el nombre de la clase no cabe, se corta la clase y no el rol
    return (rol and (ROL_TEXTO[rol] .. ' · ') or '') .. F.NombreClase(clase)
end

-- Pestañas de la página del jefe, en orden
local PESTANAS_JEFE_ORDEN = { 'botin', 'habilidades', 'modelo' }
local PESTANAS_JEFE = { botin = 'Botín', habilidades = 'Habilidades', modelo = 'Modelo' }
local ALTO_MODELO = 260

local function CrearFicha(f, hijo)
    local d = CreateFrame('Frame', nil, hijo)
    d:SetPoint('TOPLEFT'); d:SetWidth(FILA); d:SetHeight(10)
    -- La cabecera (volver, nombre, pestañas, dificultad y filtro) no se desplaza: va fuera de la
    -- zona con desplazamiento, que empieza debajo de ella
    local cab = CreateFrame('Frame', nil, f)
    cab:SetPoint('TOPLEFT', 4, -4); cab:SetWidth(FILA); cab:SetHeight(10)
    cab:Hide()
    d.cab = cab
    function d:Cabecera(alto)
        if alto then cab:SetHeight(alto); cab:Show() else cab:Hide() end
        if f.desplazar then f.desplazar:SetPoint('TOPLEFT', 4, -4 - (alto or 0)) end
    end
    d.volver = Boton(cab, 'RetailUIJefeVolver', '« Jefes', 80)
    d.volver:SetPoint('TOPLEFT', 6, -4)
    d.volver:SetScript('OnClick', function()
        detalle = nil
        f:Refrescar()
    end)
    d.verMapa = Boton(cab, 'RetailUIJefeVerMapa', 'Ver en el mapa', 110)
    d.verMapa:SetPoint('TOPRIGHT', -8, -4)
    d.verMapa:SetScript('OnClick', function()
        local _, _, piso = Posicion(d.id, d.e)
        local _, pisoVisto = Mapa.MapaActual()
        if piso and piso > 0 and not EnPiso(piso, pisoVisto) then Mapa.CambiarPiso(piso) end
        -- Su icono se ilumina un momento
        Resaltar(d.e, true)
        d.brillo = 2
    end)
    d.nombre = Mapa.Texto(cab, 'GameFontNormalLarge', 15)
    d.nombre:SetPoint('TOPLEFT', 8, -32)
    d.nombre:SetWidth(FILA - 16)
    d.datos = Mapa.Texto(cab, 'GameFontHighlightSmall', 11)
    d.datos:SetPoint('TOPLEFT', d.nombre, 'BOTTOMLEFT', 0, -3)
    d.datos:SetWidth(FILA - 16)
    d.datos:SetTextColor(0.8, 0.8, 0.8)

    -- Modelo 3D: arrastrar para girar, botón derecho para moverlo y rueda para acercar (lo
    -- movido y acercado se recuerda por jefe; clic central lo quita). Si el juego no conoce a la
    -- criatura (nunca la viste), se ve su busto
    d.caja = CreateFrame('Frame', nil, d)
    d.caja:SetWidth(FILA - 16); d.caja:SetHeight(ALTO_MODELO)
    d.caja:Hide()
    d.caja:SetBackdrop({ bgFile = 'Interface\\Tooltips\\UI-Tooltip-Background', edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
        tile = true, tileSize = 16, edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    d.caja:SetBackdropColor(0.08, 0.07, 0.09, 1)
    d.caja:SetBackdropBorderColor(0.6, 0.48, 0.25, 1)
    -- Como en la Guía de Retail: pergamino, la banda desteñida encima y el nombre abajo
    local GUIA = 'Interface\\AddOns\\RetailUI\\Textures\\Guia\\'
    d.pergamino = d.caja:CreateTexture(nil, 'BACKGROUND')
    d.pergamino:SetPoint('TOPLEFT', 3, -3); d.pergamino:SetPoint('BOTTOMRIGHT', -3, 3)
    d.pergamino:SetTexture(GUIA .. 'Libro'); d.pergamino:SetTexCoord(0.42, 0.73, 0.06, 0.77)
    d.fondo = d.caja:CreateTexture(nil, 'BORDER')
    d.fondo:SetPoint('TOPLEFT', 3, -3); d.fondo:SetPoint('BOTTOMRIGHT', -3, 3)
    d.placa = d.caja:CreateTexture(nil, 'OVERLAY')
    d.placa:SetPoint('BOTTOM', 0, 4); d.placa:SetWidth(FILA - 24); d.placa:SetHeight(28)
    d.placa:SetTexture(GUIA .. 'Diario'); d.placa:SetTexCoord(0.34570313, 0.84570313, 0.42871094, 0.49121094)
    d.rotulo = Mapa.Texto(d.caja, 'GameFontNormalLarge', 15)
    d.rotulo:SetPoint('CENTER', d.placa, 'CENTER', 0, 0); d.rotulo:SetWidth(FILA - 40); d.rotulo:SetHeight(18)
    d.rotulo:SetJustifyH('CENTER')
    if d.rotulo.SetFont then d.rotulo:SetFont('Fonts\\MORPHEUS.ttf', 17) end
    d.retrato = d.caja:CreateTexture(nil, 'ARTWORK')
    d.retrato:SetWidth(200); d.retrato:SetHeight(100)
    d.retrato:SetPoint('CENTER')
    -- El modelo va fuera de la zona con desplazamiento (dentro de un ScrollFrame el juego lo
    -- dibuja más abajo y sin recortar) y se ancla encima de su recuadro
    d.modelo = CreateFrame('PlayerModel', 'RetailUIJefeModelo', f)
    d.modelo:SetPoint('TOPLEFT', d.caja, 'TOPLEFT', 4, -4); d.modelo:SetPoint('BOTTOMRIGHT', d.caja, 'BOTTOMRIGHT', -4, 32)
    d.modelo:SetFrameLevel((f:GetFrameLevel() or 0) + 20)
    d.modelo:Hide()
    d.modelo:EnableMouse(true)
    d.modelo:EnableMouseWheel(true)
    function d.modelo:Colocar()
        self:SetPosition(self.zoom or 0, self.lado or 0, self.alto or 0)
    end
    -- Ajuste de este jefe: { acercar, lado, alto }, o nil si se quedó como lo encuadra el juego
    function d.modelo:Recordar()
        local db = Mapa.Ajustes and Mapa.Ajustes()
        if not (db and self.npc) then return end
        db.modeloJefes = db.modeloJefes or {}
        local x, y, z = self.zoom or 0, self.lado or 0, self.alto or 0
        db.modeloJefes[self.npc] = (x ~= 0 or y ~= 0 or z ~= 0) and { x, y, z } or nil
    end
    d.modelo:SetScript('OnMouseDown', function(self, boton)
        if boton == 'MiddleButton' then
            self.zoom, self.lado, self.alto = 0, 0, 0
            self:Colocar(); self:Recordar()
        elseif boton == 'RightButton' then
            self.moviendo = { GetCursorPosition() }
        else
            self.girando = GetCursorPosition()
        end
    end)
    d.modelo:SetScript('OnMouseUp', function(self)
        if self.moviendo then self:Recordar() end
        self.girando, self.moviendo = nil, nil
    end)
    d.modelo:SetScript('OnMouseWheel', function(self, delta)
        -- Los dragones necesitan alejarse mucho
        self.zoom = math.max(-15, math.min(4, (self.zoom or 0) + delta * 0.5))
        self:Colocar(); self:Recordar()
    end)
    d.modelo:SetScript('OnUpdate', function(self, dt)
        if self.girando then
            local x = GetCursorPosition()
            self.facing = (self.facing or 0) + (x - self.girando) * 0.02
            self.girando = x
            self:SetFacing(self.facing)
        end
        if self.moviendo then
            local x, y = GetCursorPosition()
            self.lado = (self.lado or 0) + (x - self.moviendo[1]) * 0.01
            self.alto = (self.alto or 0) + (y - self.moviendo[2]) * 0.01
            self.moviendo[1], self.moviendo[2] = x, y
            self:Colocar()
        end
        -- Un momento después de pedirlo se sabe si el juego tenía el modelo; si no, el siguiente
        -- intento (la primera vez el juego aún puede estar preguntándole al servidor)
        if self.esperar then
            self.esperar = self.esperar - dt
            if self.esperar <= 0 then
                self.esperar = nil
                local m = self:GetModel()
                if type(m) == 'string' and m ~= '' then
                    self:Colocar()
                    self:SetAlpha(1); d.retrato:Hide(); self.cargado = true
                else
                    self:Cargar(self.intento + 1)
                end
            end
        end
    end)
    -- Intentos para el modelo: la criatura (dos veces, con un segundo entre medias) y el
    -- archivo de modelo de DBM si lo trae. Si ninguno funciona, se queda el busto
    function d.modelo:Cargar(k)
        self.intento = k
        local i = self.intentos[k]
        self.cargado = false
        if not i then
            self:Hide(); d.retrato:Show()
            return
        end
        -- Mientras carga no se ve (el busto queda detrás)
        self:Show(); self:SetAlpha(0)
        if self.ClearModel then self:ClearModel() end
        -- El juego encuadra el modelo contando la posición que tenga: a cero antes de pedirlo,
        -- o heredaría la del jefe anterior
        self:SetPosition(0, 0, 0)
        if i[1] == 'criatura' then self:SetCreature(i[2]) else self:SetModel(i[2]) end
        self:Colocar()
        self:SetFacing(self.facing or 0)
        self.esperar = i[3]
    end
    d.ayudaModelo = Mapa.Texto(d.caja, 'GameFontDisableSmall', 9)
    d.ayudaModelo:SetPoint('TOP', 0, -7)

    -- Pestañas
    d.pestanas = {}
    for k, nombre in ipairs(PESTANAS_JEFE_ORDEN) do
        local p = Boton(cab, 'RetailUIJefePestana' .. k, PESTANAS_JEFE[nombre], nombre == 'habilidades' and 100 or 70)
        p:SetScript('OnClick', function()
            local db = Mapa.Ajustes and Mapa.Ajustes()
            if db then db.pestanaJefe = nombre end
            d.pestana = nombre
            f:Refrescar()
        end)
        if k > 1 then p:SetPoint('LEFT', d.pestanas[k - 1], 'RIGHT', 4, 0) end
        d.pestanas[k] = p
    end

    -- Botín: dificultad y filtro
    d.dificultad = Boton(cab, 'RetailUIJefeDificultad', '', 112)
    local flecha = d.dificultad:CreateTexture(nil, 'OVERLAY')
    flecha:SetWidth(16); flecha:SetHeight(16)
    flecha:SetPoint('RIGHT', -4, 0)
    flecha:SetTexture('Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up')
    d.dificultad:SetScript('OnClick', function(self)
        local opciones = {}
        for _, dif in ipairs(d.botin or {}) do
            opciones[#opciones + 1] = { texto = dif[1], marcado = dif == d.elegida, ir = function()
                local db = Mapa.Ajustes and Mapa.Ajustes()
                if db then db.dificultadBotin = dif[1] end
                f:Refrescar()
            end }
        end
        Mapa.AbrirMenu(self, opciones)
    end)
    d.filtro = Boton(cab, 'RetailUIJefeFiltro', '', FILA - 16 - 112 - 4)
    d.filtro:SetPoint('LEFT', d.dificultad, 'RIGHT', 4, 0)
    -- El texto no sale del botón (deja sitio a la flecha); si no cabe, termina en «...»
    local textoFiltro = d.filtro:GetFontString()
    if textoFiltro then
        textoFiltro:ClearAllPoints()
        textoFiltro:SetPoint('LEFT', 8, 0); textoFiltro:SetPoint('RIGHT', -20, 0)
        textoFiltro:SetHeight(14)
    end
    local flecha2 = d.filtro:CreateTexture(nil, 'OVERLAY')
    flecha2:SetWidth(16); flecha2:SetHeight(16)
    flecha2:SetPoint('RIGHT', -4, 0)
    flecha2:SetTexture('Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up')
    d.filtro:SetScript('OnClick', function(self)
        local F = DF.BotinFiltro
        local db = Mapa.Ajustes and Mapa.Ajustes() or {}
        local function Poner(clase, rol)
            return function() db.filtroClase, db.filtroRol = clase, rol; f:Refrescar() end
        end
        local clase, rol = FiltroBotin(d.id)
        local tuClase = F.Tuyo()
        local function Poner(todos, otra, r)
            return function()
                db.filtroClase, db.filtroOtraClase = todos and 'todos' or nil, otra
                if r then db.filtroRol = r end
                f:Refrescar()
            end
        end
        local o = { { texto = 'Todos los objetos', marcado = clase == nil, ir = Poner(true) },
            { texto = 'Tu clase', titulo = true },
            { texto = F.NombreClase(tuClase) .. ' (todos tus roles)', marcado = clase == tuClase and rol == nil, ir = Poner(false, nil, 'todos') } }
        for _, r in ipairs({ 'tanque', 'dps', 'sanador' }) do
            if F.ROLES[tuClase] and F.ROLES[tuClase][r] then
                o[#o + 1] = { texto = F.NombreClase(tuClase) .. ' · ' .. ROL_TEXTO[r], marcado = clase == tuClase and rol == r, ir = Poner(false, nil, r) }
            end
        end
        -- Otras clases, solo donde sus jefes sueltan objetos para todas
        if OTRAS_CLASES[d.id] then
            o[#o + 1] = { texto = 'Otras clases', titulo = true }
            for _, c in ipairs(F.CLASES) do
                if c ~= tuClase then
                    o[#o + 1] = { texto = F.NombreClase(c), marcado = clase == c, ir = Poner(false, c) }
                end
            end
        end
        Mapa.AbrirMenu(self, o)
    end)
    d.ayuda = Mapa.Texto(d, 'GameFontDisableSmall', 10)
    d.vacio = Mapa.Texto(d, 'GameFontDisable', 12)
    d.vacio:SetWidth(FILA - 30)
    d.filas, d.habs = {}, {}

    -- Nombres que todavía no llegaron: se piden de a uno y se vuelven a poner
    local espera, faltan = 0, {}
    d:SetScript('OnUpdate', function(_, dt)
        -- El modelo no se recorta con el desplazamiento: se esconde si su recuadro no se ve entero
        if d.modelo.cargado and f.desplazar and d.caja:GetTop() then
            local arriba, abajo = f.desplazar:GetTop(), f.desplazar:GetBottom()
            local dentro = not (arriba and abajo) or (d.caja:GetTop() <= arriba + 1 and d.caja:GetBottom() >= abajo - 1)
            if dentro ~= (d.modelo:IsShown() and true or false) then
                if dentro then d.modelo:Show() else d.modelo:Hide() end
            end
        end
        if d.brillo then
            d.brillo = d.brillo - dt
            if d.brillo <= 0 then d.brillo = nil; Resaltar(d.e, false) end
        end
        espera = espera + dt
        if espera < 0.25 then return end
        espera = 0
        local pedido, filtrar = false, false
        local ahora = GetTime and GetTime() or 0
        for i = #faltan, 1, -1 do
            local b = faltan[i]
            if b:IsShown() and b:Poner(b.objeto) then
                table.remove(faltan, i)
                filtrar = filtrar or d.filtrando
                -- Si el ratón está encima, la descripción pasa de «Cargando...» al objeto
                if GameTooltip:IsOwned(b) then b:GetScript('OnEnter')(b) end
            -- Se piden de a uno; si el servidor no contestó en 3 segundos, se vuelve a pedir
            elseif not pedido and (not b.pedido or ahora - b.pedido > 3) then
                Pedir(b.objeto); b.pedido = ahora; pedido = true
            end
        end
        -- Llegó un objeto con el filtro puesto: se vuelve a filtrar
        if filtrar then f:Refrescar() end
    end)

    function d:Mostrar(id, e)
        local cambio = self.e ~= e
        self.id, self.e = id, e
        self.nombre:SetText(e.nombre)
        local datos = DatosDBM(e)
        local _, _, piso = Posicion(id, e)
        local senal = Mapa.Senal(id, e)
        local partes = { senal and senal[2] or ('Jefe ' .. Mapa.NumeroJefe(id, e)) }
        if piso and piso > 0 then partes[#partes + 1] = NombrePiso(piso) end
        if datos and datos[1] > 1 then partes[#partes + 1] = datos[1] .. ' fases' end
        local nombres = {}
        for _, m in ipairs(e.miembros or {}) do nombres[#nombres + 1] = m[1] end
        self.datos:SetText(table.concat(partes, '  ·  ') .. (#nombres > 0 and ('\n' .. table.concat(nombres, ', ')) or ''))
        if Posicion(id, e) then self.verMapa:Show() else self.verMapa:Hide() end
        -- Las pestañas van debajo del texto, ocupe las líneas que ocupe (unas 40 letras por línea)
        local lineas = 1
        if #nombres > 0 then lineas = lineas + math.ceil(#table.concat(nombres, ', ') / 40) end
        local alto = math.max(self.datos:GetHeight() or 0, lineas * 12)
        local y = -(32 + math.max(self.nombre:GetHeight() or 0, 15) + 3 + alto + 8)
        -- Modelo si el juego conoce la criatura (o DBM trae su archivo); si no, el busto de la
        -- Guía; sin ninguno de los dos, la pestaña Modelo no sale
        local npc = e.npc or (e.miembros and e.miembros[1] and e.miembros[1][2])
        local archivo = datos and datos.modelo
        local enCache = Mapa.CriaturaEnCache(npc)
        local criatura = enCache and npc or nil
        if not criatura then
            for _, otro in ipairs(Mapa.GemelosJefe(e)) do
                if Mapa.CriaturaEnCache(otro) then criatura = otro; break end
            end
        end
        -- La imagen de cuerpo entero, si la hay, reemplaza al busto pequeño
        local entera = Mapa.ImagenJefe(id, e)
        local busto = entera or Mapa.BustoJefe(id, e)
        local hayModelo = criatura ~= nil or archivo ~= nil
        if hayModelo or busto then self.pestanas[3]:Show() else self.pestanas[3]:Hide() end
        -- Pestañas (la última que se usó)
        local db = Mapa.Ajustes and Mapa.Ajustes()
        local guardada = db and db.pestanaJefe
        if not PESTANAS_JEFE[guardada] then guardada = nil end
        self.pestana = self.pestana or guardada or 'botin'
        if self.pestana == 'modelo' and not (hayModelo or busto) then self.pestana = 'botin' end
        self.pestanas[1]:ClearAllPoints(); self.pestanas[1]:SetPoint('TOPLEFT', 8, y)
        for k, p in ipairs(self.pestanas) do
            if PESTANAS_JEFE_ORDEN[k] == self.pestana then p:LockHighlight() else p:UnlockHighlight() end
        end
        y = y - 28
        -- Hasta aquí la cabecera fija; lo demás se desplaza
        local altoCab = -y
        y = -4
        if cambio and f.desplazar and f.desplazar.SetVerticalScroll then f.desplazar:SetVerticalScroll(0) end
        -- Modelo: solo en su pestaña; se pide cada vez que se abre. Detrás, el busto
        if self.pestana == 'modelo' then
            self.caja:ClearAllPoints(); self.caja:SetPoint('TOPLEFT', 8, y); self.caja:Show()
            local fondo = DF.FondosJefes and DF.FondosJefes[id]
            if fondo then
                self.fondo:SetTexture('Interface\\AddOns\\RetailUI\\Textures\\Guia\\Fondos\\' .. fondo); self.fondo:Show()
                self.pergamino:Show()
            else
                self.fondo:Hide(); self.pergamino:Hide()
            end
            -- Los nombres largos van con letra más chica para que entren en la placa
            if self.rotulo.SetFont then
                self.rotulo:SetFont('Fonts\\MORPHEUS.ttf', #e.nombre > 40 and 11 or #e.nombre > 26 and 13 or 17)
            end
            self.rotulo:SetText(e.nombre)
            self.retrato:ClearAllPoints()
            if entera then
                -- De pie sobre la placa del nombre
                self.retrato:SetPoint('BOTTOM', 0, 22)
                self.retrato:SetWidth(ALTO_MODELO - 28); self.retrato:SetHeight(ALTO_MODELO - 28)
            else
                self.retrato:SetPoint('CENTER')
                self.retrato:SetWidth(FILA - 40); self.retrato:SetHeight((FILA - 40) / 2)
            end
            self.retrato:SetTexCoord(0, 1, 0, 1)
            self.retrato:SetTexture(busto)
            if self.modeloDe ~= e then
                self.modeloDe = e
                local ajuste = db and db.modeloJefes and db.modeloJefes[npc]
                self.modelo.npc, self.modelo.facing = npc, 0
                self.modelo.zoom, self.modelo.lado, self.modelo.alto =
                    ajuste and ajuste[1] or 0, ajuste and ajuste[2] or 0, ajuste and ajuste[3] or 0
                self.modelo.girando, self.modelo.moviendo = nil, nil
                local intentos = {}
                if criatura then
                    intentos[1] = { 'criatura', criatura, 0.4 }
                    intentos[2] = { 'criatura', criatura, 1 }
                end
                if archivo then intentos[#intentos + 1] = { 'archivo', archivo, 0.6 } end
                self.modelo.intentos = intentos
                self.retrato:Show()
                self.modelo:Cargar(1)
            end
            self.ayudaModelo:SetText(hayModelo and 'Girar: arrastrar · mover: botón derecho · acercar: rueda' or '')
            y = y - ALTO_MODELO - 8
        else
            self.caja:Hide()
            self.modelo:Hide(); self.modelo.esperar = nil; self.modelo.cargado = false
            self.modeloDe = nil
        end
        for _, b in ipairs(self.filas) do b:Hide() end
        for _, b in ipairs(self.habs) do b:Hide() end
        faltan = {}
        self.vacio:Hide(); self.ayuda:Hide(); self.dificultad:Hide(); self.filtro:Hide()
        self.filtrando = false
        if self.pestana == 'habilidades' then
            local tuRol
            if DF.BotinFiltro then tuRol = select(2, DF.BotinFiltro.Tuyo()) end
            local lista = Habilidades(e, tuRol)
            if not lista or #lista == 0 then
                self.vacio:SetText(lista and 'No hay habilidades de este jefe en este cliente.' or 'DBM no tiene datos de este jefe.')
                self.vacio:ClearAllPoints(); self.vacio:SetPoint('TOPLEFT', 10, y - 2); self.vacio:Show()
                y = y - 24
            else
                for i, h in ipairs(lista) do
                    local b = self.habs[i] or NuevaHabilidad(self)
                    self.habs[i] = b
                    b:ClearAllPoints(); b:SetPoint('TOPLEFT', 8, y)
                    b:Poner(h); b:Show()
                    y = y - ALTO_OBJETO
                end
            end
            self.ayuda:SetText('Lo de tu rol va primero · habilidades de DBM y AzerothCore')
        elseif self.pestana == 'botin' then
            self.botin = Mapa.BotinDe(id, e)
            if not self.botin then
                self.vacio:SetText('No hay botín conocido para este jefe.')
                self.vacio:ClearAllPoints(); self.vacio:SetPoint('TOPLEFT', 10, y - 2); self.vacio:Show()
                y = y - 24
            else
                self.elegida = Dificultad(self.botin)
                self.dificultad:SetText(self.elegida[1])
                self.dificultad:ClearAllPoints(); self.dificultad:SetPoint('TOPLEFT', 8, -altoCab)
                self.dificultad:Show()
                if DF.BotinFiltro then self.filtro:SetText(TextoFiltro(id)); self.filtro:Show() end
                altoCab = altoCab + 26
                local clase, rol = FiltroBotin(id)
                -- La marca BiS es para la clase del filtro o, con «Todos», para la tuya y tu rol
                local claseBis, rolBis = clase, rol
                if not claseBis and DF.BotinFiltro then claseBis, rolBis = DF.BotinFiltro.Tuyo() end
                local n = 0
                for _, objeto in ipairs(Objetos(self.elegida)) do
                    local sirve = not clase or DF.BotinFiltro.Sirve(objeto, clase, rol)
                    if sirve ~= false then
                        n = n + 1
                        local b = self.filas[n] or NuevoObjeto(self)
                        self.filas[n] = b
                        b:ClearAllPoints(); b:SetPoint('TOPLEFT', 8, y)
                        b.pedido = nil
                        if not b:Poner(objeto) then faltan[#faltan + 1] = b; self.filtrando = clase ~= nil end
                        b:MarcarBis(claseBis and DF.BotinFiltro.EsBis and DF.BotinFiltro.EsBis(objeto, claseBis, rolBis))
                        b:Show()
                        y = y - ALTO_OBJETO
                    end
                end
                if n == 0 then
                    self.vacio:SetText('Nada de este jefe sirve con este filtro.')
                    self.vacio:ClearAllPoints(); self.vacio:SetPoint('TOPLEFT', 10, y - 2); self.vacio:Show()
                    y = y - 24
                end
                self.ayuda:SetText('Mayús + clic: enlazar  ·  Ctrl + clic: probador')
            end
        end
        if self.pestana ~= 'modelo' then
            self.ayuda:ClearAllPoints(); self.ayuda:SetPoint('TOPLEFT', 10, y - 2); self.ayuda:Show()
            y = y - 20
        end
        self:Cabecera(altoCab)
        self:SetHeight(-y)
        return -y
    end
    -- Al volver a la lista se quita el modelo (no es hijo de la página); al abrir otra vez la
    -- página se vuelve a pedir
    d:SetScript('OnHide', function()
        d.modelo:Hide(); d.modelo.esperar = nil; d.modelo.cargado = false
        d.e, d.modeloDe = nil, nil
    end)
    d:Hide()
    return d
end

local function CrearLista(p)
    local f = Mapa.CrearDesplazable(p.area, 'RetailUIMapaJefes')
    local hijo = f.hijo
    f.filas, f.miembros = {}, {}
    f.info = Mapa.Texto(hijo, 'GameFontNormalSmall', 11)
    f.info:SetPoint('TOPLEFT', 8, -6)
    f.info:SetWidth(FILA - 16)
    f.vacio = Mapa.Texto(hijo, 'GameFontDisable', 12)
    f.vacio:SetPoint('TOPLEFT', 8, -10)
    f.vacio:SetWidth(FILA - 16)
    f.vacio:SetText('Abre el mapa de una mazmorra o banda de Rasganorte para ver sus jefes.')

    f.ficha = CrearFicha(f, hijo)
    -- Controles del editor (botones Colocar, + Entrada y ayuda), si está cargado
    if editor then editor.Crear(f, hijo) end

    -- Tamaño de los iconos de jefe, al final de la lista
    local barra = CreateFrame('Slider', 'RetailUIMapaTamanoJefes', hijo, 'OptionsSliderTemplate')
    barra:SetWidth(FILA - 40); barra:SetHeight(16)
    barra:SetMinMaxValues(0.8, 3)
    barra:SetValueStep(0.1)
    for _, parte in ipairs({ 'Low', 'High' }) do
        local t = _G['RetailUIMapaTamanoJefes' .. parte]
        if t then t:SetText('') end
    end
    barra:SetScript('OnValueChanged', function(self, v)
        v = math.floor(v * 10 + 0.5) / 10
        local texto = _G['RetailUIMapaTamanoJefesText']
        if texto then texto:SetText(string.format('Tamaño de jefes y entradas: %d%%', v / 1.4 * 100 + 0.5)) end
        -- Solo se guarda si el jugador lo cambia (si no, sigue el del addon)
        local db = Mapa.Ajustes and Mapa.Ajustes()
        if db and math.abs(TamanoJefes() - v) > 0.001 then
            db.tamanoJefes = v
            if Mapa.RefrescarPuntos then Mapa.RefrescarPuntos() end
        end
    end)
    barra:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText('Tamaño de los iconos', 1, 1, 1)
        GameTooltip:AddLine('Jefes, entradas, salidas, puertas, portales, teletransportadores y pasos de piso. Vale para todas las mazmorras y bandas.', nil, nil, nil, true)
        GameTooltip:AddLine('Los iconos del mapa del mundo se cambian en /df > Mapa del mundo.', 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    barra:SetScript('OnLeave', function() GameTooltip:Hide() end)
    f.tamano = barra
    -- Marco de dragón alrededor de los retratos de jefe: se puede quitar
    local dragon = CreateFrame('CheckButton', 'RetailUIMapaMarcoJefes', hijo, 'UICheckButtonTemplate')
    dragon:SetWidth(24); dragon:SetHeight(24)
    local textoDragon = _G['RetailUIMapaMarcoJefesText']
    if textoDragon then textoDragon:SetText('Marco de dragón en los jefes') end
    dragon:SetScript('OnClick', function(self)
        if Mapa.Cambiar then Mapa.Cambiar('marcoJefes', self:GetChecked() and true or false) end
        if Mapa.RefrescarPuntos then Mapa.RefrescarPuntos() end
    end)
    f.dragon = dragon

    function f:Titulo()
        local id = Mapa.MapaActual()
        local inst = DF.DatosMapas and DF.DatosMapas.instancias and DF.DatosMapas.instancias[id]
        return inst and inst[1] or 'Jefes'
    end

    function f:Refrescar()
        local id, piso = Mapa.MapaActual()
        local datos = Mapa.JefesDe(id)
        for _, b in ipairs(self.filas) do b:Hide() end
        if self.rotuloSenales then self.rotuloSenales:Hide() end
        if not datos then
            self.ficha:Cabecera(nil)
            detalle = nil
            if editor then editor.Ocultar(self) end
            self.vacio:SetText('Abre el mapa de una mazmorra o banda de Rasganorte para ver sus jefes.')
            self.vacio:ClearAllPoints(); self.vacio:SetPoint('TOPLEFT', 8, -10)
            self.info:Hide(); self.ficha:Hide(); self.tamano:Hide(); self.dragon:Hide(); self.vacio:Show(); self:Alto(40)
            return
        end
        -- Fuera del editor solo existe lo que está puesto en el mapa (con su botín)
        local function Visible(e) return Editando() or Posicion(id, e) ~= nil end
        -- Página del jefe elegido (si está en este mapa)
        local enMapa = false
        for _, e in ipairs(datos[3]) do enMapa = enMapa or (e == elegido and Visible(e)) end
        if detalle and enMapa and not Editando() then
            if editor then editor.Ocultar(self) end
            self.vacio:Hide(); self.info:Hide(); self.tamano:Hide(); self.dragon:Hide()
            self.ficha:Show()
            if pestanaPedida then self.ficha.pestana = pestanaPedida; pestanaPedida = nil end
            self:Alto(self.ficha:Mostrar(id, elegido))
            return
        end
        detalle = nil
        self.ficha:Cabecera(nil)
        self.ficha:Hide()
        self.vacio:Hide()
        self.info:SetText(string.format('%s jugadores  ·  nivel %s', datos[1], datos[2]))
        self.info:Show()
        local y = -32
        if editor then y = editor.Refrescar(self, datos, y) end
        local hay = false
        local orden, senales = {}, {}
        for i, e in ipairs(datos[3]) do
            local t = Mapa.Senal(id, e) and senales or orden
            t[#t + 1] = i
        end
        local jefes = #orden
        for _, i in ipairs(senales) do orden[#orden + 1] = i end
        if self.rotuloSenales then self.rotuloSenales:Hide() end
        local conRotulo
        for k, i in ipairs(orden) do
            local e = datos[3][i]
            local b = self.filas[i] or NuevaFila(hijo)
            self.filas[i] = b
            if not Visible(e) then b:Hide() else
            hay = true
            local senal = k > jefes and Mapa.Senal(id, e)
            if senal and not conRotulo then
                conRotulo = true
                if not self.rotuloSenales then
                    self.rotuloSenales = Mapa.Texto(hijo, 'GameFontNormal', 12)
                end
                self.rotuloSenales:ClearAllPoints()
                self.rotuloSenales:SetPoint('TOPLEFT', 10, y - 6)
                self.rotuloSenales:SetText('Señales')
                self.rotuloSenales:Show()
                y = y - 24
            end
            b.entrada, b.mapa = e, id
            b:ClearAllPoints()
            b:SetPoint('TOPLEFT', 4, y)
            b:SetHeight(senal and 40 or ALTO_JEFE - 2)
            b.numero:SetText(Mapa.NumeroJefe(id, e) or '')
            b.texto:SetText(senal and (e.nombre .. '\n|cffc8b48c' .. senal[2] .. '|r') or e.nombre)
            PonerRetrato(b.retrato, id, e)
            local _, _, pisoJefe = Posicion(id, e)
            b.otroPiso = pisoJefe and pisoJefe > 0 and not EnPiso(pisoJefe, piso) and pisoJefe or nil
            local _, _, _, como = Posicion(id, e)
            b.piso:SetText(como == 'oculto' and 'oculto' or b.otroPiso and ('piso ' .. pisoJefe) or '')
            b.luz:Hide()
            -- El elegido, en dorado; los demás en blanco (en el editor, sus colores)
            local r, g, bl
            if Editando() then r, g, bl = editor.ColorFila(e) end
            if r then b.texto:SetTextColor(r, g, bl)
            elseif e == elegido then b.texto:SetTextColor(1, 0.82, 0)
            else b.texto:SetTextColor(1, 0.94, 0.82) end
            b:Show()
            y = y - (senal and 42 or ALTO_JEFE)
            end
        end
        if not hay then
            self.vacio:SetText('Todavía no hay jefes marcados en este mapa.')
            self.vacio:ClearAllPoints(); self.vacio:SetPoint('TOPLEFT', 8, y - 4)
            self.vacio:Show()
            y = y - 30
        end
        -- Al final: tamaño de los iconos y el marco de dragón
        self.tamano:ClearAllPoints()
        self.tamano:SetPoint('TOPLEFT', 20, y - 22)
        self.tamano:SetValue(TamanoJefes())
        self.tamano:Show()
        y = y - 52
        self.dragon:ClearAllPoints()
        self.dragon:SetPoint('TOPLEFT', 14, y)
        self.dragon:SetChecked(Mapa.MarcoJefe() ~= nil)
        self.dragon:Show()
        y = y - 26
        self:Alto(-y + 8)
    end
    return f
end

Mapa.RegistrarPestana({ 'jefes', 'Jefes', 'Interface\\Icons\\Achievement_Boss_LichKing', Crear = CrearLista })

-- Al mirar una mazmorra con jefes se abre su lista; al salir, vuelve a misiones
local automatico
local ultimo
local avisos = CreateFrame('Frame')
avisos:RegisterEvent('WORLD_MAP_UPDATE')
local function AlCambiar()
    if not (Mapa.panel and WorldMapFrame:IsShown()) then return end
    local id, piso = Mapa.MapaActual()
    local clave = id .. ':' .. (piso or 0)
    if clave == ultimo then return end
    local otroMapa = not ultimo or ultimo:match('^(%d+)') ~= tostring(id)
    ultimo = clave
    if Mapa.JefesDe(id) then
        -- Con una misión abierta se queda en la misión (se llegó al mapa desde ella)
        if otroMapa and Mapa.modo == 'misiones' and not (Mapa.detalleId or Mapa.abriendoMision) then automatico = true; Mapa.CambiarModo('jefes')
        elseif Mapa.modo == 'jefes' then Mapa.panel:Refrescar() end
    elseif automatico and Mapa.modo == 'jefes' then
        automatico = nil
        Mapa.CambiarModo('misiones')
    end
end
avisos:SetScript('OnEvent', AlCambiar)
Mapa.AlCambiarMapa(AlCambiar)
