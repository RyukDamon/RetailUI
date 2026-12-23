-- Editor de los jefes del mapa (herramienta para quien arma los datos).
-- Se engancha a MapaJefes.lua con Mapa.RegistrarEditorJefes; si se borra este
-- archivo (y su línea del .toc), el mapa sigue mostrando todo y solo deja de
-- poder editarse. Lo que se edita queda en la partida guardada de la cuenta
-- (Mapa.global.jefes y Mapa.global.entradas) y «Unir jefes.bat» lo pasa a
-- Datos\Jefes.lua para todos.
--  * Modo «Colocar»: se elige un jefe de la lista y se pulsa en el mapa donde
--    está; se arrastran los iconos; clic derecho: más opciones.
--  * «+ Entrada»: entradas, salidas y pasos a otro piso, con su icono.
--  * Al matar a un jefe se guarda dónde estaba (no pisa lo colocado a mano).
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Mapa = DF.Mapa
local C = Mapa.JefesComun
if not (C and Mapa.RegistrarEditorJefes) then return end

local FILA = 290
local colocando, aColocar -- modo Colocar activo y lo que se pone con el próximo clic

local function Redondear(v) return math.floor(v * 1000 + 0.5) / 1000 end

local function Refrescar()
    if Mapa.panel and Mapa.modo == 'jefes' then Mapa.panel:Refrescar() end
    if Mapa.RefrescarPuntos then Mapa.RefrescarPuntos() end
end

-- Copia propia de las entradas de un mapa para editarla (la primera vez, desde los datos)
local function EntradasEditables(id)
    local g = Mapa.global
    if not g then return {} end
    g.entradas = g.entradas or {}
    -- Cuándo se editó (para descartarla después de pasarla al addon con «Unir jefes.bat»)
    g.entradasCuando = g.entradasCuando or {}
    g.entradasCuando[id] = time()
    if not g.entradas[id] then
        -- Se lee la lista de los datos ANTES de crear la copia (si no, se leería la copia vacía)
        local origen, copia = C.Entradas(id), {}
        for _, en in ipairs(origen) do
            copia[#copia + 1] = { en[1], en[2], en[3], en[4], en[5], en[6], en[7] }
        end
        g.entradas[id] = copia
    end
    return g.entradas[id]
end

-----------------------------------
-- Acciones (también las usan las pruebas)

function Mapa.ColocarJefe(id, e, x, y, piso)
    local g = C.Aprendidos()
    if not g then return end
    g[C.Clave(id, e)] = { mapa = id, piso = piso or 0, manual = true, x = Redondear(x), y = Redondear(y), cuando = time() }
    Refrescar()
end

-- Volver a la posición de los datos (borra lo colocado, lo oculto y lo aprendido)
function Mapa.QuitarJefe(id, e)
    local g = C.Aprendidos()
    if g then g[C.Clave(id, e)] = nil end
    Refrescar()
end

-- Sacar del mapa un jefe mal puesto (sigue en la lista)
function Mapa.OcultarJefe(id, e)
    local g = C.Aprendidos()
    if g then g[C.Clave(id, e)] = { mapa = id, oculto = true, cuando = time() } end
    Refrescar()
end

-- clase: nil (entrada y salida), 'entrada', 'salida' o 'paso' (con destino: piso al que lleva)
function Mapa.AgregarEntrada(id, x, y, piso, clase, destino, icono)
    local lista = EntradasEditables(id)
    lista[#lista + 1] = { Redondear(x), Redondear(y), piso or 0, clase or nil, destino, icono }
    Refrescar()
end

function Mapa.QuitarEntrada(id, indice)
    table.remove(EntradasEditables(id), indice)
    Refrescar()
end

-----------------------------------
-- Menús

-- Pisos del mapa que se ve. Las mazmorras antiguas (MapaPropio.lua) los dicen ellas: para esas el
-- juego no sabe ninguno
local function Pisos()
    if Mapa.propio and Mapa.Propio then return Mapa.Propio.Pisos(Mapa.propio.id) end
    local l = {}
    for i = 1, GetNumDungeonMapLevels and GetNumDungeonMapLevels() or 0 do l[i] = i end
    return l
end

-- Portal, portón, flecha o escalera, que puede ser paso de piso: con qué icono se ve entonces
local ICONO_DE_PASO = { portalCiudad = 'portalAzul', portalCiudadRojo = 'portalRojo' }
local function IconoDePaso(clave)
    local grupo = C.SUELTOS[clave].grupo
    if grupo == 'portal' or grupo == 'porton' or grupo == 'flecha' then return ICONO_DE_PASO[clave] or clave end
end

-- Elegir el piso al que lleva un paso (menos el que se está viendo). Con sinPiso, se puede dejar
-- sin llevar a ninguno
local function MenuPisos(ancla, alElegirPiso, sinPiso)
    local _, actual = Mapa.MapaActual()
    local opciones = { { texto = '¿A qué piso lleva?', titulo = true } }
    local pisos = Pisos()
    if #pisos < 2 then opciones[1].texto = 'Este mapa tiene un solo piso' end
    for _, i in ipairs(pisos) do
        if i ~= actual then
            opciones[#opciones + 1] = { texto = i .. ') ' .. C.NombrePiso(i), ir = function() alElegirPiso(i) end }
        end
    end
    if sinPiso then
        opciones[#opciones + 1] = { texto = 'A ninguno (solo señal)', ir = function() alElegirPiso(nil) end }
    end
    Mapa.AbrirMenu(ancla, opciones)
end

local function MenuJefe(ancla, id, e)
    local g = C.Aprendidos()
    local guardado = g and g[C.Clave(id, e)]
    local x = C.Posicion(id, e)
    local opciones = {
        { texto = e.nombre, titulo = true },
        { texto = x and 'Ponerlo en otro lugar' or 'Ponerlo en el mapa', ir = function()
            aColocar = { mapa = id, e = e }
            Refrescar()
        end },
    }
    -- Ventana para elegir su icono (MapaJefesIconos.lua), si está
    if Mapa.ElegirIconoJefe then
        opciones[#opciones + 1] = { texto = 'Elegir icono...', ir = function() Mapa.ElegirIconoJefe(id, e) end }
    end
    if x then
        opciones[#opciones + 1] = { texto = 'Quitarlo del mapa', ir = function() Mapa.OcultarJefe(id, e) end }
    end
    if guardado and guardado.mapa == id then
        opciones[#opciones + 1] = { texto = e.x and 'Volver a su lugar original' or 'Borrar lo que puse',
            ir = function() Mapa.QuitarJefe(id, e) end }
    end
    Mapa.AbrirMenu(ancla, opciones)
end

-- Muestra en el punto cómo quedaría con otro icono, sin guardar nada
local function VistaIcono(pin, p, ic)
    if not (pin and pin.icono and Mapa.IconoTipo) then return end
    local textura, recorte = Mapa.IconoTipo(ic[3] or p.tipo)
    if not textura then return end
    pin.icono:SetTexture(textura); pin.icono:SetTexCoord(unpack(recorte))
    if pin.brillo then pin.brillo:SetTexture(textura); pin.brillo:SetTexCoord(unpack(recorte)) end
    local color = not ic[3] and C.Clase(p.clase)[3] or nil
    pin.icono:SetVertexColor(unpack(color or { 1, 1, 1 }))
end

-- Tamaño de un punto respecto a los jefes (séptimo campo de la entrada; nil = normal)
local TAMANOS = { { 0.6, 'Muy pequeño' }, { 0.8, 'Pequeño' }, { 1, 'Normal' }, { 1.3, 'Grande' }, { 1.6, 'Muy grande' } }
local function OpcionTamano(pin, p)
    return { texto = 'Tamaño...', ir = function()
        local lista = { { texto = 'Tamaño del icono', titulo = true } }
        for _, t in ipairs(TAMANOS) do
            lista[#lista + 1] = { texto = t[2], marcado = t[1] == p.tamano, ir = function()
                EntradasEditables(p.mapa)[p.indice][7] = t[1] ~= 1 and t[1] or nil
                Mapa.RefrescarPuntos()
            end }
        end
        Mapa.AbrirMenu(pin, lista)
    end }
end

local function MenuEntrada(pin, p)
    local function Cambiar(clase, destino)
        local en = EntradasEditables(p.mapa)[p.indice]
        en[4], en[5] = clase, destino
        Mapa.RefrescarPuntos()
    end
    local opciones = { { texto = p.nombre, titulo = true } }
    -- Cofres y portales: se mueven, se quitan o se cambian por otro de los suyos
    if p.suelto then
        opciones[#opciones + 1] = { texto = 'Cambiar icono...', ir = function()
            local iconos = { { texto = 'Icono', titulo = true } }
            iconos.alSalir = function() Mapa.RefrescarPuntos() end
            for _, clave in ipairs(C.ORDEN_SUELTOS) do
                local s = C.SUELTOS[clave]
                if s.grupo == C.SUELTOS[p.suelto].grupo then
                    iconos[#iconos + 1] = { texto = s[4] or s[1], marcado = clave == p.suelto, ir = function()
                        EntradasEditables(p.mapa)[p.indice][4] = clave
                        Mapa.RefrescarPuntos()
                    end, vista = function() VistaIcono(pin, p, { clave, s[1], s[2] }) end }
                end
            end
            Mapa.AbrirMenu(pin, iconos)
        end }
        local icono = IconoDePaso(p.suelto)
        if icono and #Pisos() > 1 then
            opciones[#opciones + 1] = { texto = 'Que lleve a otro piso...', ir = function()
                MenuPisos(pin, function(d)
                    local en = EntradasEditables(p.mapa)[p.indice]
                    en[4], en[5], en[6] = 'paso', d, icono
                    Mapa.RefrescarPuntos()
                end)
            end }
        end
        opciones[#opciones + 1] = OpcionTamano(pin, p)
        opciones[#opciones + 1] = { texto = 'Quitarlo', ir = function() Mapa.QuitarEntrada(p.mapa, p.indice) end }
        Mapa.AbrirMenu(pin, opciones)
        return
    end
    -- Icono: cambia cómo se ve sin crear otro punto (segundo menú)
    opciones[#opciones + 1] = { texto = 'Cambiar icono...', ir = function()
        local iconos = { { texto = 'Icono', titulo = true } }
        -- Al pasar el ratón por un icono, el punto lo muestra; si no se elige, vuelve
        iconos.alSalir = function() Mapa.RefrescarPuntos() end
        local function Opcion(lista, ic)
            lista[#lista + 1] = { texto = ic[2], marcado = ic[1] == p.iconoElegido, ir = function()
                EntradasEditables(p.mapa)[p.indice][6] = ic[1]
                Mapa.RefrescarPuntos()
            end, vista = function() VistaIcono(pin, p, ic) end }
        end
        for _, ic in ipairs(C.ICONOS) do
            if not ic[4] then Opcion(iconos, ic) end
        end
        -- Los portales, orbes y ascensores, en su submenú
        for _, g in ipairs(C.GRUPOS) do
            local suyos = {}
            for _, ic in ipairs(C.ICONOS) do if ic[4] == g[1] then suyos[#suyos + 1] = ic end end
            if #suyos > 0 then
                iconos[#iconos + 1] = { texto = g[2] .. '...', ir = function()
                    local sub = { { texto = g[2], titulo = true } }
                    sub.alSalir = function() Mapa.RefrescarPuntos() end
                    for _, ic in ipairs(suyos) do Opcion(sub, ic) end
                    Mapa.AbrirMenu(pin, sub)
                end }
            end
        end
        Mapa.AbrirMenu(pin, iconos)
    end }
    if p.destino then
        opciones[#opciones + 1] = { texto = 'Cambiar el piso al que lleva', ir = function()
            MenuPisos(pin, function(d) Cambiar('paso', d) end)
        end }
    end
    for _, c in ipairs(C.CLASES) do
        if c[1] ~= p.clase and c[1] ~= 'paso' then
            opciones[#opciones + 1] = { texto = 'Cambiar a: ' .. c[2], ir = function() Cambiar(c[1]) end }
        end
    end
    if not p.destino then
        opciones[#opciones + 1] = { texto = 'Cambiar a: paso a otro piso...', ir = function()
            MenuPisos(pin, function(d) Cambiar('paso', d) end)
        end }
    end
    opciones[#opciones + 1] = OpcionTamano(pin, p)
    opciones[#opciones + 1] = { texto = 'Quitarlo', ir = function() Mapa.QuitarEntrada(p.mapa, p.indice) end }
    Mapa.AbrirMenu(pin, opciones)
end

-----------------------------------
-- Clic en el mapa: pone lo elegido

Mapa.AlClicMapa(function(x, y)
    if not (colocando and aColocar) then return end
    local id, piso = Mapa.MapaActual()
    if id ~= aColocar.mapa then return end
    if aColocar.nuevaEntrada then
        local clase, destino, icono = aColocar.clase, aColocar.destino, aColocar.icono
        aColocar = nil
        Mapa.AgregarEntrada(id, x, y, piso, clase, destino, icono)
        return true
    end
    Mapa.ColocarJefe(id, aColocar.e, x, y, piso)
    -- Sigue con el siguiente de la lista, para colocarlos uno tras otro
    local lista = Mapa.JefesDe(id)[3]
    for i, e in ipairs(lista) do
        if e == aColocar.e then
            aColocar = lista[i + 1] and { mapa = id, e = lista[i + 1] } or nil
            break
        end
    end
    Refrescar()
    return true
end)

-----------------------------------
-- Controles en la lista de jefes

local function Crear(f, hijo)
    local boton = CreateFrame('Button', 'RetailUIMapaColocar', hijo, 'UIPanelButtonTemplate')
    boton:SetWidth(90); boton:SetHeight(20)
    boton:SetPoint('TOPRIGHT', -6, -3)
    boton:SetScript('OnClick', function()
        colocando = not colocando
        aColocar = nil
        Refrescar()
    end)
    boton:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText('Colocar jefes', 1, 1, 1)
        GameTooltip:AddLine('Elige un jefe de la lista y pulsa en el mapa donde está. Se pasa solo al siguiente.', nil, nil, nil, true)
        GameTooltip:AddLine('Arrastra los iconos para moverlos. Clic derecho en un jefe: quitarlo del mapa o volver a su lugar original.', nil, nil, nil, true)
        GameTooltip:Show()
    end)
    boton:SetScript('OnLeave', function() GameTooltip:Hide() end)
    f.colocar = boton

    local entrada = CreateFrame('Button', 'RetailUIMapaEntrada', hijo, 'UIPanelButtonTemplate')
    entrada:SetWidth(90); entrada:SetHeight(20)
    entrada:SetPoint('RIGHT', boton, 'LEFT', -4, 0)
    entrada:SetText('+ Punto')
    entrada:SetScript('OnClick', function(self)
        local id = Mapa.MapaActual()
        local function Poner(clase, destino, icono)
            aColocar = { mapa = id, nuevaEntrada = true, clase = clase, destino = destino, icono = icono }
            Refrescar()
        end
        local opciones = {}
        for _, c in ipairs(C.CLASES) do
            if c[1] == 'paso' then
                opciones[#opciones + 1] = { texto = 'Poner: paso a otro piso...', ir = function()
                    MenuPisos(self, function(d) Poner('paso', d) end)
                end }
            else
                opciones[#opciones + 1] = { texto = 'Poner: ' .. c[2], ir = function() Poner(c[1]) end }
            end
        end
        -- Puntos sueltos: el cofre que deja un jefe y el portal de mago a una ciudad
        for _, g in ipairs(C.GRUPOS) do
            opciones[#opciones + 1] = { texto = 'Poner: ' .. g[2] .. '...', ir = function()
                local sub = { { texto = g[2], titulo = true } }
                for _, clave in ipairs(C.ORDEN_SUELTOS) do
                    local s = C.SUELTOS[clave]
                    if s.grupo == g[1] then
                        sub[#sub + 1] = { texto = s[4] or s[1], ir = function()
                            -- Portales, orbes y ascensores: en mapas con pisos pueden llevar a otro
                            local icono = IconoDePaso(clave)
                            if not (icono and #Pisos() > 1) then return Poner(clave) end
                            MenuPisos(self, function(d)
                                if d then Poner('paso', d, icono) else Poner(clave) end
                            end, true)
                        end }
                    end
                end
                Mapa.AbrirMenu(self, sub)
            end }
        end
        Mapa.AbrirMenu(self, opciones)
    end)
    entrada:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText('Entradas, cofres y portales', 1, 1, 1)
        GameTooltip:AddLine('Elige entrada, salida, paso a otro piso, cofre (el que deja un jefe al morir) o portal a una ciudad, y pulsa en el mapa donde está. Se pueden arrastrar después; clic derecho para cambiarlo o quitarlo.', nil, nil, nil, true)
        GameTooltip:Show()
    end)
    entrada:SetScript('OnLeave', function() GameTooltip:Hide() end)
    f.entrada = entrada

    f.ayuda = Mapa.Texto(hijo, 'GameFontGreenSmall', 11)
    f.ayuda:SetWidth(FILA - 16)

    -- Difuminar portales, portones, cofres y demás puntos (no toca a los jefes)
    local barra = CreateFrame('Slider', 'RetailUIMapaOpacidad', hijo, 'OptionsSliderTemplate')
    barra:SetWidth(FILA - 40); barra:SetHeight(16)
    barra:SetMinMaxValues(0.3, 1)
    barra:SetValueStep(0.05)
    for _, parte in ipairs({ 'Low', 'High' }) do
        local t = _G['RetailUIMapaOpacidad' .. parte]
        if t then t:SetText('') end
    end
    local titulo = _G['RetailUIMapaOpacidadText']
    if titulo and titulo.SetTextColor then
        titulo:SetTextColor(0.23, 0.14, 0.03)
        if titulo.SetShadowColor then titulo:SetShadowColor(0, 0, 0, 0) end
    end
    barra:SetScript('OnValueChanged', function(self, v)
        v = math.floor(v * 20 + 0.5) / 20
        if titulo then titulo:SetText(string.format('Color de portales y cofres: %d%%', v * 100 + 0.5)) end
        -- Solo se guarda si se cambia (si no, sigue el del addon)
        if math.abs(Mapa.OpacidadPuntos() - v) > 0.001 then
            Mapa.Cambiar('opacidadPuntos', v)
            if Mapa.RefrescarPuntos then Mapa.RefrescarPuntos() end
        end
    end)
    f.opacidad = barra
end

local function Ocultar(f)
    f.colocar:Hide(); f.entrada:Hide(); f.ayuda:Hide(); f.opacidad:Hide()
end

-- Pone los botones y la ayuda arriba de la lista; devuelve dónde empieza la lista
local function RefrescarLista(f, datos, y)
    f.colocar:SetText(colocando and 'Listo' or 'Colocar')
    f.colocar:Show()
    if not colocando then
        f.entrada:Hide(); f.ayuda:Hide(); f.opacidad:Hide()
        return y
    end
    -- En modo Colocar no cabe la línea de jugadores junto a los dos botones
    f.entrada:Show(); f.info:Hide()
    f.ayuda:ClearAllPoints()
    f.ayuda:SetPoint('TOPLEFT', 8, y)
    local texto = 'Elige un jefe de la lista o arrastra los iconos del mapa.'
    if aColocar and aColocar.nuevaEntrada then
        texto = aColocar.destino and ('Pulsa en el mapa donde está el paso a ' .. C.NombrePiso(aColocar.destino) .. '.')
            or ('Pulsa en el mapa dónde va: ' .. (C.SUELTOS[aColocar.clase or ''] and C.SUELTOS[aColocar.clase][1] or C.Clase(aColocar.clase)[2]) .. '.')
    elseif aColocar then
        texto = 'Pulsa en el mapa donde está: ' .. aColocar.e.nombre
    end
    f.ayuda:SetText(texto)
    f.ayuda:Show()
    local alto = f.ayuda:GetStringHeight()
    y = y - math.max(type(alto) == 'number' and alto or 0, 28)
    Mapa.Ajustes()
    f.opacidad:ClearAllPoints(); f.opacidad:SetPoint('TOPLEFT', 20, y - 18)
    f.opacidad:SetValue(Mapa.OpacidadPuntos())
    f.opacidad:Show()
    return y - 46
end

-----------------------------------
-- Registro en MapaJefes.lua

Mapa.RegistrarEditorJefes({
    Activo = function() return colocando end,
    Crear = Crear,
    Ocultar = Ocultar,
    Refrescar = RefrescarLista,
    MenuJefe = MenuJefe,
    MenuEntrada = MenuEntrada,
    MoverJefe = function(p, x, y)
        local _, piso = Mapa.MapaActual()
        Mapa.ColocarJefe(p.mapa, p.entrada, x, y, piso)
    end,
    MoverEntrada = function(p, x, y)
        local _, piso = Mapa.MapaActual()
        local lista = EntradasEditables(p.mapa)
        local viejo = lista[p.indice] or {}
        lista[p.indice] = { Redondear(x), Redondear(y), piso or 0, viejo[4], viejo[5], viejo[6], viejo[7] }
        Mapa.RefrescarPuntos()
    end,
    TooltipJefe = function()
        GameTooltip:AddLine('Arrastrar: moverlo', 0, 1, 0)
        GameTooltip:AddLine('Clic derecho: más opciones', 0, 1, 0)
    end,
    TooltipEntrada = function()
        GameTooltip:AddLine('Arrastrar: moverla', 0, 1, 0)
        GameTooltip:AddLine('Clic derecho: más opciones', 0, 1, 0)
    end,
    TooltipFila = function()
        GameTooltip:AddLine('Clic: elegirlo y luego pulsar en el mapa donde está', 0, 1, 0)
        GameTooltip:AddLine('Clic derecho: quitarlo del mapa o volver a su lugar', 0, 1, 0)
    end,
    ClicFila = function(fila, boton)
        if boton == 'RightButton' then
            MenuJefe(fila, fila.mapa, fila.entrada)
        else
            aColocar = { mapa = fila.mapa, e = fila.entrada }
            Refrescar()
        end
        return true
    end,
    ColorFila = function(e)
        if aColocar and aColocar.e == e then return 0, 1, 0 end
    end,
})

-----------------------------------
-- Aprender dónde está cada jefe al matarlo

local porNPC
local function Indexar()
    porNPC = {}
    for id, datos in pairs(DF.Jefes or {}) do
        for _, e in ipairs(datos[3]) do
            if e.npc then porNPC[e.npc] = id end
            for _, m in ipairs(e.miembros or {}) do porNPC[m[2]] = id end
        end
    end
end

-- Dónde está un jefe que acaba de morir: el jugador está cerca
function Mapa.AprenderJefe(npc)
    if not porNPC then Indexar() end
    local mapa = porNPC[npc]
    local g = C.Aprendidos()
    if not (mapa and g) then return end
    local id, piso, x, y = Mapa.PosicionJugador()
    if id ~= mapa then return end
    -- Los miembros de un grupo se guardan con el número del grupo
    for _, e in ipairs(DF.Jefes[mapa][3]) do
        local es = e.npc == npc
        for _, m in ipairs(e.miembros or {}) do es = es or m[2] == npc end
        local clave = C.Clave(mapa, e)
        -- Solo los que el addon todavía no tiene colocados: lo puesto a mano no se mueve
        if es and not e.x and not (g[clave] and g[clave].manual) then
            g[clave] = { mapa = id, piso = piso or 0, x = Redondear(x), y = Redondear(y), cuando = time() }
        end
    end
    if Mapa.RefrescarPuntos then Mapa.RefrescarPuntos() end
end

local muertes = CreateFrame('Frame')
muertes:RegisterEvent('COMBAT_LOG_EVENT_UNFILTERED')
muertes:SetScript('OnEvent', function(_, _, _, evento, _, _, _, destino)
    if evento ~= 'UNIT_DIED' or not destino then return end
    if not (IsInInstance and select(2, IsInInstance()) ~= 'none') then return end
    -- GUID de 3.3.5: 0xF13 (NPC) o 0xF15 (vehículo), y el número del NPC en 7-12
    local tipo = destino:sub(5, 5)
    if tipo ~= '3' and tipo ~= '5' then return end
    local npc = tonumber(destino:sub(7, 12), 16)
    if npc then Mapa.AprenderJefe(npc) end
end)
