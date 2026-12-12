# Genera las bases de datos de Retail UI a partir de los DBC del cliente (3.3.5, esES)
#  * Datos/Objetos.lua: clase, subclase y ranura de cada objeto (Item.dbc)
#  * Datos/Oficios.lua: por profesión, lo que fabrican sus recetas y lo que piden
#    (SkillLineAbility.dbc + Spell.dbc)
import struct, sys, os, collections
dbcdir, salida = sys.argv[1], sys.argv[2]
def leer(nombre):
    d = open(os.path.join(dbcdir, nombre), 'rb').read()
    mg, n, f, rs, ss = struct.unpack_from('<4sIIII', d, 0)
    assert mg == b'WDBC'
    return [struct.unpack_from('<' + 'i' * f, d, 20 + i * rs) for i in range(n)]

B36 = '0123456789abcdefghijklmnopqrstuvwxyz'
def b36(n):
    s = ''
    while True:
        s = B36[n % 36] + s; n //= 36
        if n == 0: return s

# --- Objetos: "<delta><clase><subclase><ranura>," con los tres últimos de un carácter
items = sorted((r[0], r[1], r[2], r[6]) for r in leer('Item.dbc'))
partes, ant = [], 0
for i, c, s, inv in items:
    assert 0 <= c < 36 and 0 <= s < 36 and 0 <= inv < 36, (i, c, s, inv)
    partes.append(b36(i - ant) + B36[c] + B36[s] + B36[inv]); ant = i
cuerpo = ','.join(partes)
trozos = [cuerpo[k:k + 4000] for k in range(0, len(cuerpo), 4000)]
with open(os.path.join(salida, 'Objetos.lua'), 'w', encoding='utf-8', newline='\n') as o:
    o.write('-- Base de objetos de Retail UI, generada de Item.dbc del cliente (no editar a mano).\n')
    o.write('-- %d objetos: clase, subclase y ranura de equipo de cada uno, aunque el juego\n' % len(items))
    o.write('-- todavía no los tenga en su caché. Se lee con DF.Datos.Objeto(id).\n')
    o.write("local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')\n")
    o.write('DF.Datos = DF.Datos or {}\n')
    o.write('DF.Datos.OBJETOS = table.concat({\n')
    for t in trozos: o.write('%r,\n' % t)
    o.write('})\n')

# --- Oficios
HABILIDAD = {197: 'sastreria', 165: 'peleteria', 164: 'herreria', 202: 'ingenieria', 755: 'joyeria',
             171: 'alquimia', 773: 'inscripcion', 333: 'encantamiento', 186: 'mineria', 185: 'cocina',
             129: 'primeros auxilios', 356: 'pesca'}
hechizos = {r[0]: r for r in leer('Spell.dbc')}
fab, mat = collections.defaultdict(set), collections.defaultdict(set)
for r in leer('SkillLineAbility.dbc'):
    prof = HABILIDAD.get(r[1])
    sp = hechizos.get(r[2])
    if not prof or not sp: continue
    for k in range(3):
        if sp[71 + k] in (24, 157) and sp[107 + k] > 0: fab[prof].add(sp[107 + k])
    for k in range(8):
        if sp[52 + k] > 0: mat[prof].add(sp[52 + k])
def lista(s): return ','.join(b36(x) for x in sorted(s))
with open(os.path.join(salida, 'Oficios.lua'), 'w', encoding='utf-8', newline='\n') as o:
    o.write('-- Recetas de cada profesión, generadas de Spell.dbc y SkillLineAbility.dbc del cliente\n')
    o.write('-- (no editar a mano): qué objetos fabrican y qué materiales piden. Números en base 36.\n')
    o.write("local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')\n")
    o.write('DF.Datos = DF.Datos or {}\n')
    o.write('DF.Datos.OFICIOS = {\n')
    for prof in sorted(set(fab) | set(mat)):
        o.write('    [%r] = { fabrica = %r,\n        usa = %r },\n' % (prof, lista(fab[prof]), lista(mat[prof])))
    o.write('}\n')
for prof in sorted(set(fab) | set(mat)): print(prof, len(fab[prof]), len(mat[prof]))
print('objetos', len(items), 'bytes', len(cuerpo))
