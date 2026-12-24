# Attrezzi comuni del banco di prova (si include con `source`): dove sta Godot, dove finiscono le uscite, quanti Godot
# insieme regge la macchina.
#   GODOT   eseguibile di Godot 4.4.1 (se manca: `godot` nel PATH, poi ~/.cache/regni/godot; lo mette prepara.sh)
#   BANCO   cartella delle uscite (foto, registri, copie del database); predefinita /tmp/regni-banco
RADICE="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
PROGETTO="$(realpath "$RADICE/godot")"
BANCO="${BANCO:-/tmp/regni-banco}"
GODOT="${GODOT:-$(command -v godot || echo "$HOME/.cache/regni/godot")}"
[ -n "$CASA" ] && export XDG_DATA_HOME="$CASA"          # impostazioni salvate a parte (user://): CASA=cartella
mkdir -p "$BANCO/foto" "$BANCO/registri"
if [ ! -x "$GODOT" ]; then echo "Godot non trovato ($GODOT): vedi tools/banco/prepara.sh" >&2; exit 1; fi

# La fila, uguale per tutta la macchina e per tutti gli agenti: ognuno prende tanti gettoni quanti GB di memoria gli servono e
# li tiene finché il suo script vive; chi arriva dopo aspetta. Prima c'erano due file separate (client e scene) e insieme
# arrivavano a finire la memoria: il sistema chiudeva una prova a caso.
GETTONI=11                                                                 # la sessione nel cloud può usare 13,3 GB in tutto
peso_scena() { case $1 in soglia) echo 3 ;; *) echo 2 ;; esac; }          # GB misurati: la soglia ~3, le altre scene ~2
PESO_CLIENT=6                                                              # GB: un client intero 5,4-5,8 (24 dicembre, con le rocce e le statue scolpite)
posto() {
  local quanti=$1 dove="/tmp/regni-posti" i f
  case $quanti in client) quanti=$PESO_CLIENT ;; *[!0-9]*) quanti=3 ;; esac      # la forma vecchia: posto client 2, posto scena 3
  [ "$quanti" -gt "$GETTONI" ] && quanti=$GETTONI
  mkdir -p "$dove"
  exec 6>"$dove/sportello"; flock 6                  # si serve uno alla volta: chi chiede molto non resta scavalcato
  while :; do
    for i in $(seq "$GETTONI"); do
      [ "${#presi[@]}" -ge "$quanti" ] && break 2
      [[ " ${numeri[*]} " == *" $i "* ]] && continue
      exec {f}>"$dove/gettone.$i"
      if flock -n "$f"; then presi+=("$f"); numeri+=("$i"); else exec {f}>&-; fi
    done
    [ "${#presi[@]}" -ge "$quanti" ] && break
    sleep 0.5
  done
  exec 6>&-
}
presi=(); numeri=()

# Importare mentre un altro Godot legge il progetto dà foto rotte: chi legge prende il blocco in comune, chi importa lo vuole
# tutto per sé (importa.sh).
progetto() {
  local suo="/tmp/regni-posti/$(echo "$PROGETTO" | md5sum | cut -c1-8)"        # ogni albero di lavoro (albero.sh) ha il suo blocco
  mkdir -p /tmp/regni-posti
  exec 7>"$suo.tornello"; flock 7          # tornello: mentre chi importa aspetta, i nuovi arrivati stanno dietro di lui
  exec 8>"$suo.progetto"; flock "$1" 8
  exec 7>&-
}

# Godot con la scheda video simulata (Vulkan software) in uno schermo finto. Non eredita gettoni né blocchi: se resta
# qualcosa di vivo dopo lo script, il posto è libero lo stesso.
godot_foto() {
  local limite=$1 misura=$2; shift 2
  [ "$(realpath "$RADICE/godot")" = "$PROGETTO" ] && progetto -s      # chi gira da una copia (RADICE cambiato dopo) non ferma le importazioni
  (
    for f in "${presi[@]}"; do exec {f}>&-; done
    exec 8>&-
    exec timeout "$limite" xvfb-run -a -s "-screen 0 ${misura}x24" "$GODOT" --rendering-driver vulkan --path "$RADICE/godot" --resolution "$misura" "$@"
  )
}

errori() { grep "SCRIPT ERROR\|SHADER ERROR\|Parse Error" -A 4 "$1" | head -"${2:-12}"; }
