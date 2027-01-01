#!/usr/bin/env python3
"""Cerca negli shader un errore che Godot non dice: una funzione (di solito in un .gdshaderinc) che ha un parametro o una variabile con lo stesso nome di una uniform
dichiarata DOPO. Lo shader si compila, ma dentro la funzione Godot legge la uniform al posto del parametro: una fiamma risulta già spenta, un rilievo prende la forza della luce.
Se la uniform sta prima, è Godot stesso a fermarsi («Redefinition of …»). Uso: python3 tools/prove/nomi_shader.py [cartella degli shader]   (esce con 1 se ne trova)"""
import glob, os, re, sys

QUI = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), '..', '..', 'godot', 'shader')
TIPI = r'(?:lowp\s+|mediump\s+|highp\s+)?(?:float|int|uint|bool|[iub]?vec[234]|mat[234])'


def senza_note(t):
    return re.sub(r'(?<!:)//[^\n]*', '', re.sub(r'/\*.*?\*/', '', t, flags=re.S))


def steso(percorso, visti):
    """Lo shader con gli include al loro posto; di ogni riga si ricorda il file."""
    righe = []
    for r in senza_note(open(percorso, encoding='utf-8').read()).split('\n'):
        m = re.match(r'\s*#include\s+"res://shader/([^"]+)"', r)
        if not m:
            righe.append((os.path.basename(percorso), r))
        elif m.group(1) not in visti:          # i nostri include hanno tutti la guardia, o si includono una volta sola
            visti.add(m.group(1))
            righe += steso(os.path.join(QUI, m.group(1)), visti)
    return righe


def nomi_dichiarati(corpo):
    """I nomi delle variabili dichiarate in un corpo: `float a = f(x, y), b;` dà a e b, non x e y."""
    for m in re.finditer(r'(?<![\w.])(?:const\s+)?' + TIPI + r'\s+(?=\w)', corpo):
        i, piani, pezzo, fine = m.end(), 0, '', False
        while i < len(corpo) and not fine:
            c = corpo[i]
            piani += c in '([{'
            piani -= c in ')]}'
            fine = c == ';' or piani < 0
            if fine or (c == ',' and piani == 0):
                n = re.match(r'\s*(\w+)', pezzo)
                if n:
                    yield n.group(1)
                pezzo = ''
            else:
                pezzo += c
            i += 1


trovati = 0
for f in sorted(glob.glob(os.path.join(QUI, '*.gdshader'))):
    righe = steso(f, set())
    testo, di_chi, pos = '', [], 0
    for chi, r in righe:
        di_chi.append((pos, chi))
        testo += r + '\n'
        pos += len(r) + 1
    uniform = {m.group(1): m.start() for m in re.finditer(r'\buniform\s+(?:lowp\s+|mediump\s+|highp\s+)?\w+\s+(\w+)', testo)}
    for m in re.finditer(r'(?m)^\s*(?:void|' + TIPI + r')\s+(\w+)\s*\(([^)]*)\)\s*\{', testo):
        i, piani = m.end(), 1
        while piani and i < len(testo):
            piani += testo[i] == '{'
            piani -= testo[i] == '}'
            i += 1
        nomi = {p.split()[-1] for p in m.group(2).split(',') if p.strip()} | set(nomi_dichiarati(testo[m.end():i]))
        if not re.search(r'\b' + m.group(1) + r'\s*\(', testo[i:]):
            continue          # non la chiama nessuno: non fa danno
        for n in sorted(nomi):
            if uniform.get(n, -1) > m.start():
                chi = [c for p, c in di_chi if p <= m.start()][-1]
                print('%s: `%s` di %s() (in %s) è coperto dalla uniform con lo stesso nome' % (os.path.basename(f), n, m.group(1), chi))
                trovati += 1
print('%d shader guardati, %d nomi coperti' % (len(glob.glob(os.path.join(QUI, '*.gdshader'))), trovati))
sys.exit(1 if trovati else 0)
