# -*- coding: utf-8 -*-
# Une en Datos\Jefes.lua lo que se colocó jugando en todas las cuentas:
# jefes colocados, movidos o quitados del mapa, su icono elegido, y entradas, salidas,
# pasos de piso, cofres y portales.
#
# WoW guarda los datos de los addons por cuenta (WTF\Account\CUENTA\SavedVariables)
# y un addon no puede leer los de otra cuenta. Este script los junta fuera del juego
# y los escribe en el propio addon, que sí lo ven todas las cuentas.
#
# Uso: doble clic en «Unir jefes.bat» (carpeta del addon), con el juego cerrado o
# después de /reload. Luego, en el juego, /reload.
#
# Otras instalaciones del juego que también se unen: una ruta por línea en
# Herramientas\otras_carpetas.txt (la carpeta del juego, la que tiene WTF e Interface).
import os, re, sys, glob

ADDON = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


# -----------------------------------------------------------------
# Lector de SavedVariables (tablas de Lua como las escribe el juego)

class Lector:
    def __init__(self, t, i):
        self.t, self.i = t, i

    def espacio(self):
        t = self.t
        while self.i < len(t):
            c = t[self.i]
            if c in ' \t\r\n,;':
                self.i += 1
            elif t.startswith('--', self.i):
                fin = t.find('\n', self.i)
                self.i = len(t) if fin < 0 else fin + 1
            else:
                break

    def valor(self):
        self.espacio()
        t, c = self.t, self.t[self.i]
        if c == '{':
            return self.tabla()
        if c == '"':
            return self.texto()
        m = re.compile(r'-?(?:\d+\.?\d*(?:[eE][-+]?\d+)?|0x[0-9a-fA-F]+|inf|nan)').match(t, self.i)
        if m:
            self.i = m.end()
            s = m.group(0)
            if s.startswith('0x') or s.startswith('-0x'):
                return int(s, 16)
            try:
                return int(s)
            except ValueError:
                return float(s)
        for palabra, v in (('true', True), ('false', False), ('nil', None)):
            if t.startswith(palabra, self.i):
                self.i += len(palabra)
                return v
        raise ValueError('no entiendo el archivo cerca de: ' + t[self.i:self.i + 40])

    def texto(self):
        t = self.t
        self.i += 1
        partes = []
        while t[self.i] != '"':
            c = t[self.i]
            if c == '\\':
                self.i += 1
                c = t[self.i]
                if c == 'n': partes.append('\n')
                elif c == 't': partes.append('\t')
                elif c.isdigit():
                    m = re.compile(r'\d{1,3}').match(t, self.i)
                    partes.append(chr(int(m.group(0))))
                    self.i = m.end() - 1
                else: partes.append(c)
            else:
                partes.append(c)
            self.i += 1
        self.i += 1
        return ''.join(partes)

    def tabla(self):
        self.i += 1
        r, n = {}, 1
        while True:
            self.espacio()
            if self.t[self.i] == '}':
                self.i += 1
                return r
            if self.t[self.i] == '[':
                self.i += 1
                k = self.valor()
                self.espacio()
                self.i += 1  # ]
                self.espacio()
                self.i += 1  # =
                r[k] = self.valor()
            else:
                m = re.compile(r'([A-Za-z_]\w*)\s*=').match(self.t, self.i)
                if m:
                    self.i = m.end()
                    r[m.group(1)] = self.valor()
                else:
                    r[n] = self.valor()
                    n += 1


def leer_variable(ruta, nombre):
    with open(ruta, encoding='utf-8', errors='replace') as f:
        t = f.read()
    m = re.search(r'^' + nombre + r'\s*=\s*', t, re.M)
    if not m:
        return None
    return Lector(t, m.end()).valor()


def lista(t):
    # Tabla de Lua con índices 1..n -> lista de Python
    if not isinstance(t, dict):
        return []
    # Respeta los huecos ({ x, y, piso, nil, nil, "puerta" } se guarda con [6] = ...)
    claves = [k for k in t if isinstance(k, int) and k >= 1]
    return [t.get(i) for i in range(1, max(claves) + 1)] if claves else []


# -----------------------------------------------------------------
# Datos\Jefes.lua

CABECERA = re.compile(r'^    \[(\d+)\] = \{ ')
ENTRADA = re.compile(r'^(        \{ n = (\d+), nombre = "((?:[^"\\]|\\.)*)")(.*?)( \},)$')


def leer_jefes(lineas):
    # { mapa: { 'entradas': [(n, npc, índice de línea)], 'cierre': índice de línea } }
    mapas, actual = {}, None
    for k, l in enumerate(lineas):
        m = CABECERA.match(l)
        if m:
            actual = int(m.group(1))
            mapas[actual] = {'entradas': [], 'cierre': None}
            continue
        if actual is None:
            continue
        m = ENTRADA.match(l)
        if m:
            npc = re.search(r'npc = (\d+)', m.group(4))
            mapas[actual]['entradas'].append((int(m.group(2)), npc and int(npc.group(1)), k))
        elif l.startswith('    }') and mapas[actual]['cierre'] is None:
            mapas[actual]['cierre'] = k
            actual = None
    return mapas


def numero(v):
    return ('%.3f' % float(v))


def main():
    carpetas = [os.path.dirname(os.path.dirname(os.path.dirname(ADDON)))]
    otras = os.path.join(ADDON, 'Herramientas', 'otras_carpetas.txt')
    if os.path.exists(otras):
        for l in open(otras, encoding='utf-8'):
            l = l.strip()
            if l and not l.startswith('#') and os.path.isdir(l):
                carpetas.append(l)
    vistas, unicas = set(), []
    for c in carpetas:
        k = os.path.normcase(os.path.realpath(c))
        if k not in vistas:
            vistas.add(k)
            unicas.append(c)
    carpetas = unicas

    # Hora de la última unión (DF.JefesUnidos en Datos\Jefes.lua): lo editado antes ya está en
    # el addon y no se vuelve a tomar; así una copia vieja de otra cuenta no pisa lo bueno
    unidos = 0
    for c in carpetas:
        d = os.path.join(c, 'Interface', 'AddOns', 'RetailUI', 'Datos', 'Jefes.lua')
        if os.path.exists(d):
            m = re.search(r'^DF\.JefesUnidos = (\d+)', open(d, encoding='utf-8').read(), re.M)
            if m:
                unidos = max(unidos, int(m.group(1)))

    def nuevo(cuando):
        return isinstance(cuando, (int, float)) and cuando > unidos

    # Partidas guardadas de todas las cuentas; gana lo editado más tarde (campo cuando)
    archivos = []
    for c in carpetas:
        archivos += glob.glob(os.path.join(c, 'WTF', 'Account', '*', 'SavedVariables', 'RetailUI.lua'))
    archivos.sort(key=os.path.getmtime)
    jefes, entradas, cuentas = {}, {}, set()
    iconos = {}  # icono elegido para un jefe: { clave: { mapa, icono } }
    tamanos = {}  # tamaño de los iconos: el de la partida más nueva que lo cambió
    for ruta in archivos:
        try:
            db = leer_variable(ruta, 'RetailUIDB')
        except Exception as e:
            print('No pude leer', ruta, '-', e)
            continue
        g = (((db or {}).get('namespaces') or {}).get('Mapa') or {}).get('global') or {}
        cuenta = os.path.basename(os.path.dirname(os.path.dirname(ruta)))
        for clave, p in (g.get('jefes') or {}).items():
            if isinstance(p, dict) and p.get('mapa') and nuevo(p.get('cuando')):
                # Lo puesto a mano gana a lo visto al matarlo; entre iguales, lo más reciente
                if clave in jefes:
                    a = jefes[clave]
                    if a.get('manual') and not (p.get('manual') or p.get('oculto')):
                        continue
                    if (a.get('manual') or a.get('oculto')) == (p.get('manual') or p.get('oculto')) and a['cuando'] > p['cuando']:
                        continue
                jefes[clave] = p
                cuentas.add(cuenta)
        for clave, p in (g.get('iconos') or {}).items():
            if isinstance(p, dict) and p.get('mapa') and p.get('icono') and nuevo(p.get('cuando')):
                if clave not in iconos or iconos[clave]['cuando'] < p['cuando']:
                    iconos[clave] = p
                    cuentas.add(cuenta)
        cuandos = g.get('entradasCuando') or {}
        for mapa, l in (g.get('entradas') or {}).items():
            cuando = cuandos.get(mapa)
            if nuevo(cuando) and (mapa not in entradas or entradas[mapa][0] < cuando):
                entradas[mapa] = (cuando, lista(l))
                cuentas.add(cuenta)
        perfiles = (((db or {}).get('namespaces') or {}).get('Mapa') or {}).get('profiles') or {}
        orden = sorted(perfiles, key=lambda k: k != 'Default')
        for campo, clave in (('tamanoPuntos', 'puntos'), ('opacidadPuntos', 'opacidad')):
            for nombre in orden:
                v = (perfiles[nombre] or {}).get(campo) if isinstance(perfiles[nombre], dict) else None
                if isinstance(v, (int, float)):
                    tamanos[clave] = v
                    break

    entradas = {m: v[1] for m, v in entradas.items()}

    if not jefes and not entradas and not tamanos and not iconos:
        print('No hay nada colocado en ninguna cuenta (revisadas %d).' % len(archivos))
        print('Recuerda: el juego guarda al salir del personaje o con /reload.')
        return 0

    # Escribir en el Datos\Jefes.lua de cada instalación
    destinos = []
    for c in carpetas:
        d = os.path.join(c, 'Interface', 'AddOns', 'RetailUI', 'Datos', 'Jefes.lua')
        if os.path.exists(d):
            destinos.append(d)
    for destino in destinos:
        with open(destino, encoding='utf-8', newline='') as f:
            texto = f.read()
        fin = '\r\n' if '\r\n' in texto else '\n'
        lineas = texto.split(fin)
        mapas = leer_jefes(lineas)
        cambios = 0
        for k, l in enumerate(lineas):
            m = re.match(r'DF\.TamanosMapa = \{ jefes = ([\d.]+), puntos = ([\d.]+)(?:, opacidad = ([\d.]+))? \}$', l)
            if m:
                p = tamanos.get('puntos', float(m.group(2)))
                o = tamanos.get('opacidad', float(m.group(3) or 1))
                nueva = 'DF.TamanosMapa = { jefes = %s, puntos = %g, opacidad = %g }' % (m.group(1), round(p, 2), round(o, 2))
                if nueva != l:
                    lineas[k] = nueva
                    cambios += 1
        for mapa, datos in mapas.items():
            for n, npc, k in datos['entradas']:
                p = jefes.get(npc) if npc else None
                if p is None:
                    p = jefes.get('%d:%d' % (mapa, n))
                if not p or p.get('mapa') != mapa:
                    continue
                m = ENTRADA.match(lineas[k])
                resto = re.sub(r', x = [-\d.]+, y = [-\d.]+, piso = \d+', '', m.group(4))
                pos = '' if p.get('oculto') else ', x = %s, y = %s, piso = %d' % (numero(p['x']), numero(p['y']), int(p.get('piso') or 0))
                if re.search(r'npc = \d+', resto):
                    resto = re.sub(r'(npc = \d+)', lambda a: a.group(1) + pos, resto, count=1)
                else:
                    resto = pos + resto
                nueva = m.group(1) + resto + m.group(5)
                if nueva != lineas[k]:
                    lineas[k] = nueva
                    cambios += 1
            # Icono elegido en el editor: campo icono = "..." al final de la línea del jefe
            for n, npc, k in datos['entradas']:
                p = (iconos.get(npc) if npc else None) or iconos.get('%d:%d' % (mapa, n))
                if not p or p.get('mapa') != mapa:
                    continue
                m = ENTRADA.match(lineas[k])
                resto = re.sub(r', icono = "(?:[^"\\]|\\.)*"', '', m.group(4))
                ruta = str(p['icono']).replace('\\', '\\\\').replace('"', '')
                nueva = m.group(1) + resto + ', icono = "%s"' % ruta + m.group(5)
                if nueva != lineas[k]:
                    lineas[k] = nueva
                    cambios += 1
            if mapa in entradas and datos['cierre'] is not None:
                l = []
                for en in entradas[mapa]:
                    en = lista(en) if isinstance(en, dict) else en
                    if len(en) < 2:
                        continue
                    piso = int(en[2]) if len(en) > 2 and en[2] is not None else 0
                    clase = en[3] if len(en) > 3 else None
                    extra = ''
                    if clase == 'paso':
                        extra = ', "paso", %d' % int(en[4] if len(en) > 4 and en[4] else 1)
                    elif clase:
                        extra = ', "%s"' % clase
                    icono = en[5] if len(en) > 5 else None
                    if icono:
                        # Icono elegido (puerta, portal, tele): sexto campo; los huecos van como nil
                        partes = extra.split(', ')[1:] if extra else []
                        while len(partes) < 2:
                            partes.append('nil')
                        extra = ', ' + ', '.join(partes) + ', "%s"' % icono
                    tam = en[6] if len(en) > 6 else None
                    if tam:
                        # Tamaño del icono: séptimo campo
                        partes = extra.split(', ')[1:] if extra else []
                        while len(partes) < 3:
                            partes.append('nil')
                        extra = ', ' + ', '.join(partes) + ', %s' % numero(tam)
                    l.append('{ %s, %s, %d%s }' % (numero(en[0]), numero(en[1]), piso, extra))
                nueva = ('    }, { ' + ', '.join(l) + ' } },') if l else '    } },'
                if lineas[datos['cierre']] != nueva:
                    lineas[datos['cierre']] = nueva
                    cambios += 1
        # Marca de la unión: cada cuenta descarta en el juego lo editado antes de esta hora
        # (ya está en el addon). Solo cambia si se unió algo nuevo o si todavía no hay marca.
        import time
        marca = 'DF.JefesUnidos = %d' % int(time.time())
        hay = [k for k, l in enumerate(lineas) if l.startswith('DF.JefesUnidos = ')]
        if hay:
            if cambios:
                lineas[hay[0]] = marca
        else:
            k = next(i for i, l in enumerate(lineas) if l.startswith('DF.Jefes = {'))
            lineas[k:k] = ['-- Hora de la última unión de lo editado en el juego (lo escribe «Unir jefes.bat»)', marca]
            cambios += 1
        with open(destino, 'w', encoding='utf-8', newline='') as f:
            f.write(fin.join(lineas))
        print('%s: %d cambios' % (destino, cambios))

    print()
    print('Listo. Unidas %d cuentas: %s' % (len(cuentas), ', '.join(sorted(cuentas))))
    print('En el juego, haz /reload para verlo con cualquier cuenta.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
