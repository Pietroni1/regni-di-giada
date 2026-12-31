# Le otto materie dell'Approdo delle Nebbie (regno del Drago), nello stile antico: stessi attrezzi e stessa tavolozza di villaggio.py, che le mette nella tavola (riga sette).
#   python3 tools/antico/villaggio.py [copia_grande.png]
import villaggio as V  # noqa: E402
from villaggio import Quadro  # noqa: E402


def fasciame(): return V.vuoto()
def vela(): return V.vuoto()
def rete(): return V.vuoto()
def drago(): return V.vuoto()
def scaglie(): return V.vuoto()
def bandiere(): return V.vuoto()
def pontile(): return V.vuoto()
def onde(): return V.vuoto()


STRATI = [fasciame, vela, rete, drago, scaglie, bandiere, pontile, onde]
