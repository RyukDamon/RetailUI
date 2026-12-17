-- Personaje contraído: la misma ventana con el ancho del libro de una página. Las fichas van
-- como en la vista 2 pero más angostas (los anillos y los abalorios, uno encima de otro), y en
-- el centro se elige qué ver: el modelo en 3D o los conjuntos con las estadísticas.
-- Lo usa Personaje.lua (AplicarVista) con el botón de Contraida.lua.
-- Se puede quitar: la ventana queda siempre en grande.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Personaje, Fichas = DF.Personaje, DF.Fichas
if not (Personaje and Fichas) then return end

local Corta = {}
DF.PersonajeContraida = Corta

local ANCHO_FICHA = 181
local LADO = ANCHO_FICHA + 12 -- dónde empieza el centro
Corta.ANCHO_FICHA, Corta.LADO = ANCHO_FICHA, LADO
local ALTO_MODOS = 24         -- botones «Personaje» y «Atributos»
Corta.ALTO_LINEA, Corta.ALTO_SECCION, Corta.LETRA = 17, 20, 11

-- Nombres que caben en el centro; con el ratón encima sale el completo
local CORTO = {
    ['Poder de ataque'] = 'Ataque', ['Poder con hechizos'] = 'Hechizo', ['Golpe crítico'] = 'Crítico',
    ['Índice de golpe'] = 'Golpe', ['Penetración de armadura'] = 'Arpen', ['Maná cada 5 s'] = 'MP5',
    ['Durabilidad del equipo'] = 'Durabilidad',
}
function Corta.Corto(texto) return CORTO[texto] or texto:match('^(.-) /') or texto end

local function Ancho() return (DF.Contraida.Medida()) - 24 end

-- Botones de arriba del centro
local function CrearModos(v)
    local m = { }
    local function Boton(clave, texto, ayuda)
        local b = DF.Herramientas.BotonTexto(v.equipo, texto, 60, function()
            Personaje.Cambiar('centro', clave)
        end, ayuda)
        b:SetFrameLevel(v.equipo:GetFrameLevel() + 8)
        m[clave] = b
        return b
    end
    local medio = math.floor((Ancho() - 2 * LADO) / 2)
    local a = Boton('modelo', 'Personaje', 'Ver tu personaje en 3D')
    a:SetPoint('TOPLEFT', v.equipo, 'TOPLEFT', LADO, -6)
    a:SetWidth(medio)
    local b = Boton('atributos', 'Atributos', 'Ver los conjuntos de equipo y las estadísticas')
    b:SetPoint('LEFT', a, 'RIGHT', 0, 0)
    b:SetWidth(medio)
    return m
end

-- Letras y alto de lo del centro (también el del inspeccionado), según esté contraída o no
function Corta.Letras(c, si)
    c.nombre:SetFontObject(si and GameFontNormal or GameFontNormalLarge)
    c.nivel.etiqueta:SetText(si and 'Nivel' or 'Nivel de objeto')
    for _, r in ipairs({ c.gs, c.nivel }) do
        r.valor:SetFontObject(si and GameFontNormalLarge or GameFontNormalHuge)
        r:SetHeight(si and 42 or 52)
    end
    -- Al cambiar la letra se pierde su color
    c.gs.valor:SetTextColor(1, 0.82, 0); c.nivel.valor:SetTextColor(0.64, 0.21, 0.93)
end

-- GearScore y nivel, uno al lado del otro en lo estrecho del centro
function Corta.Recuadros(c)
    for k, r in ipairs({ c.gs, c.nivel }) do
        r:ClearAllPoints()
        r:SetWidth(76)
        r:SetPoint('BOTTOM', k == 1 and -39 or 39, 8)
    end
end

-- Muestra u oculta lo propio de la contraída y cambia las letras del centro
function Corta.Preparar(v, si)
    local modos = rawget(v, 'modos')
    if si and not modos then modos = CrearModos(v); v.modos = modos end
    local atributos = si and Personaje.Ajustes().centro == 'atributos'
    if modos then
        for clave, b in pairs(modos) do
            if si then b:Show() else b:Hide() end
            -- El elegido queda apagado, como una pestaña
            if (clave == 'atributos') == (atributos and true or false) then b:Disable() else b:Enable() end
        end
    end
    local c, st = v.centro, v.estad
    if atributos then c:Hide() else c:Show() end
    if si and not atributos then st:Hide() else st:Show() end
    if v.botonVista then if si then v.botonVista:Hide() else v.botonVista:Show() end end
    Corta.Letras(c, si)
    if not si then
        c.nombre:SetWidth(0); c.clase:SetWidth(0)
        c.boton:SetHeight(24); c.cabeza:SetHeight(48)
    end
    if si then st.titulo:Hide(); st.titulo.raya:Hide() else st.titulo:Show(); st.titulo.raya:Show() end
end

-- El centro (modelo o estadísticas) entre las dos columnas de fichas
function Corta.Columnas(v, _, altoColumna)
    local e, c, st = v.equipo, v.centro, v.estad
    e:SetWidth(Ancho())
    e.titulo:Hide()
    for _, f in ipairs({ c, st }) do
        f:ClearAllPoints()
        f:SetPoint('TOPLEFT', e, 'TOPLEFT', LADO, -6 - ALTO_MODOS)
        f:SetPoint('BOTTOMRIGHT', e, 'BOTTOMRIGHT', -LADO, Fichas.AltoArmas(altoColumna))
        f:SetFrameLevel(e:GetFrameLevel() + 1)
    end
    Corta.Recuadros(c)
end

function Corta.Ordenar(v, sinSecundaria, Desplegables)
    local _, alto = DF.Contraida.Medida()
    local largo = alto - 36 - 12
    Fichas.ComoElJuego(v.equipo, v.porHueco, Ancho(), largo, ANCHO_FICHA, sinSecundaria)
    Desplegables(ANCHO_FICHA, 60)
end

-- El nombre y la clase, en las líneas que hagan falta
function Corta.Cabeza(c)
    local ancho = Ancho() - 2 * LADO - 12
    c.cabeza:SetWidth(ancho)
    c.nombre:SetWidth(ancho - 12); c.clase:SetWidth(ancho - 12)
    local hermandad, h = rawget(c, 'hermandad'), 0 -- solo en la inspección
    if hermandad then
        hermandad:SetWidth(ancho - 12)
        h = (tonumber((hermandad:GetStringHeight())) or 0) + 3
    end
    local a = math.max(14, tonumber((c.nombre:GetStringHeight())) or 0)
    local b = math.max(10, tonumber((c.clase:GetStringHeight())) or 0)
    if rawget(c, 'boton') then c.boton:SetHeight(a + 2) end
    c.cabeza:SetHeight(a + b + h + 18)
end

if DF.Contraida then DF.Contraida.Enganchar(Personaje.AplicarVista) end

-- Dónde empiezan las estadísticas y hasta dónde llegan
function Corta.Estadisticas(_, conConjuntos, altoColumna)
    return conConjuntos and -66 or -6, altoColumna - 6 - ALTO_MODOS - Fichas.AltoArmas(altoColumna)
end
