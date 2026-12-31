# Le otto materie del Borgo delle Braci (regno della Fenice), nello stile antico: stessi attrezzi e stessa tavolozza di villaggio.py, che le mette nella tavola (riga sei).
#   python3 tools/antico/villaggio.py [copia_grande.png]
import villaggio as V  # noqa: E402
from villaggio import Quadro  # noqa: E402


def rosse(): return V.vuoto()
def piume(): return V.vuoto()
def fenice(): return V.vuoto()
def drappi(): return V.vuoto()
def drappi_arsi(): return V.vuoto()
def cenere(): return V.vuoto()
def fornace(): return V.vuoto()
def lingue(): return V.vuoto()


STRATI = [rosse, piume, fenice, drappi, drappi_arsi, cenere, fornace, lingue]
