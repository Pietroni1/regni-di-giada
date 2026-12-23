# Attrezzi comuni del banco di prova (si include con `source`): dove sta Godot, dove finiscono le uscite, quanti Godot
# insieme regge la macchina.
#   GODOT   eseguibile di Godot 4.4.1 (se manca: `godot` nel PATH, poi ~/.cache/regni/godot; lo mette prepara.sh)
#   BANCO   cartella delle uscite (foto, registri, copie del database); predefinita /tmp/regni-banco
RADICE="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
BANCO="${BANCO:-/tmp/regni-banco}"
GODOT="${GODOT:-$(command -v godot || echo "$HOME/.cache/regni/godot")}"
[ -n "$CASA" ] && export XDG_DATA_HOME="$CASA"          # impostazioni salvate a parte (user://): CASA=cartella
mkdir -p "$BANCO/foto" "$BANCO/registri"
if [ ! -x "$GODOT" ]; then echo "Godot non trovato ($GODOT): vedi tools/banco/prepara.sh" >&2; exit 1; fi

# Prende un posto fra N e lo tiene finché lo script vive: chi arriva dopo aspetta il suo turno. Vale per tutta la macchina,
# anche fra agenti diversi: un client intero occupa ~4,5 GB (due posti), una scena di prova ~0,8 GB (tre posti).
posto() {
  local nome=$1 quanti=$2 dove="/tmp/regni-posti" i
  mkdir -p "$dove"
  while :; do
    for i in $(seq "$quanti"); do
      exec 9>"$dove/$nome.$i"
      flock -n 9 && return 0
    done
    sleep 0.5
  done
}

# Importare mentre un altro Godot legge il progetto dà foto rotte: chi legge prende il blocco in comune, chi importa lo vuole
# tutto per sé (importa.sh).
progetto() {
  mkdir -p /tmp/regni-posti
  exec 7>/tmp/regni-posti/tornello; flock 7          # tornello: mentre chi importa aspetta, i nuovi arrivati stanno dietro di lui
  exec 8>/tmp/regni-posti/progetto; flock "$1" 8
  exec 7>&-
}

# Godot con la scheda video simulata (Vulkan software) in uno schermo finto: 9>&- lascia libero il posto se resta qualcosa.
godot_foto() {
  local limite=$1 misura=$2; shift 2
  progetto -s
  timeout "$limite" xvfb-run -a -s "-screen 0 ${misura}x24" "$GODOT" --rendering-driver vulkan --path "$RADICE/godot" --resolution "$misura" "$@" 9>&- 8>&-
}

errori() { grep "SCRIPT ERROR\|SHADER ERROR\|Parse Error" -A 4 "$1" | head -"${2:-12}"; }
