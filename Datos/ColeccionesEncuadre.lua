-- Mascotas de compañía sin cámara propia: [criatura] = { escala, alto } con que se ponen en su
-- recuadro. Las demás quedan como las pone el juego (escala 1, sin mover), que ya las centra.
-- Generado fuera del addon (generadores\colecciones\encuadre.py) ajustando la cámara a una
-- captura del sapo y del muñeco de nieve; en las demás es una estimación (/pruebamascota todas).
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

DF.ColeccionesEncuadre = {
    [2671] = { 3.88, -0.02 }, -- Ardilla mecánica
    [7380] = { 1.76, 0.11 }, -- Siamés
    [7381] = { 1.76, 0.11 }, -- Atigrado plateado
    [7384] = { 1.76, 0.11 }, -- Rex Cornualles
    [7394] = { 3.49, 0.15 }, -- Pollo de Ancona
    [7549] = { 3.37, 0.43 }, -- Rana de árbol
    [12419] = { 3.37, 0.43 }, -- Sapo casi vivo
    [14878] = { 3.37, 0.43 }, -- Jubling
    [15710] = { 1.35, -0.01 }, -- Muñeco de nieve diminuto
    [16549] = { 2.90, 0.29 }, -- Mostachia la Rata
    [24480] = { 3.37, 0.43 }, -- Mojo
    [29089] = { 1.50, -1.29 }, -- Mini Tyrael
    [30379] = { 3.49, 0.15 }, -- Pollo de los Páramos de Poniente
    [31575] = { 2.90, 0.29 }, -- Rata de cloaca gigante
    [33200] = { 1.48, 0.07 }, -- Cordero de Elwynn
    [33238] = { 1.20, -0.00 }, -- Escudero Argenta
    [33239] = { 1.16, -0.02 }, -- Brutito Argenta
    [36511] = { 1.77, 0.12 }, -- Cachorro de tigre espectral
}
