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
# Mesa tiene da parte gli shader già tradotti in codice macchina: quando il container riparte su un processore diverso, quel codice fa morire Godot con «Illegal instruction» (e le foto escono
# vuote). Perciò una cartella per ogni processore.
export MESA_SHADER_CACHE_DIR="${MESA_SHADER_CACHE_DIR:-$HOME/.cache/regni/mesa-$(grep -m2 -E '^(model name|flags)' /proc/cpuinfo | md5sum | cut -c1-8)}"
mkdir -p "$MESA_SHADER_CACHE_DIR"
if [ ! -x "$GODOT" ]; then echo "Godot non trovato ($GODOT): vedi tools/banco/prepara.sh" >&2; exit 1; fi

# La fila, uguale per tutta la macchina e per tutti gli agenti: ognuno prende tanti gettoni quanti GB di memoria gli servono e
# li tiene finché il suo script vive; chi arriva dopo aspetta. Prima c'erano due file separate (client e scene) e insieme
# arrivavano a finire la memoria: il sistema chiudeva una prova a caso.
GETTONI=11                                                                 # la sessione nel cloud può usare 13,3 GB in tutto
peso_scena() { case $1 in soglia|prova_mappa) echo 3 ;; *) echo 2 ;; esac; }          # GB misurati: soglia e mappe lontane ~3, le altre scene ~2
PESO_CLIENT=7                                                              # GB: un client intero 5,4-6,6 (24 dicembre, con le rocce e le statue scolpite)
# Due sportelli: chi vuole più di tre gettoni (un client che disegna) sta al suo, e per cinque minuti li prende solo tutti insieme, così nel frattempo le
# scene piccole usano quelli che avanzano; poi chiude anche lo sportello dei piccoli e se li tiene man mano che si liberano. Con uno sportello solo bastava
# un client in attesa e cinque GB stavano fermi per un quarto d'ora. Due client insieme non ci stanno: chi gira tiene il suo sportello fino alla fine, così
# il secondo aspetta lì, senza fermare i piccoli per tutto il tempo di un filmato.
posto() {
  local quanti=$1 dove="${POSTI:-/tmp/regni-posti}" da=$SECONDS prima=${#presi[@]}
  case $quanti in client) quanti=$PESO_CLIENT ;; *[!0-9]*) quanti=3 ;; esac      # la forma vecchia: posto client 2, posto scena 3
  [ "$quanti" -gt "$GETTONI" ] && quanti=$GETTONI
  mkdir -p "$dove"
  if [ "$quanti" -gt 3 ]; then
    if [ $((quanti * 2)) -gt "$GETTONI" ]; then exec 5>"$dove/sportello.grossi"; flock 5; fi
    while [ $((SECONDS - da)) -lt "${PAZIENZA:-300}" ]; do
      _gettoni "$quanti" "$dove" && break
      _rendi "$prima"; sleep 1
    done
  fi
  if [ "${#presi[@]}" -lt "$quanti" ]; then
    exec 6>"$dove/sportello"; flock 6                  # si serve uno alla volta: chi chiede molto non resta scavalcato per sempre
    until _gettoni "$quanti" "$dove"; do sleep 0.5; done
    exec 6>&-
  fi
}
# Prende i gettoni liberi fino ad averne $1; vero se bastano.
_gettoni() {
  local i f
  for i in $(seq "$GETTONI"); do
    [ "${#presi[@]}" -ge "$1" ] && return 0
    [[ " ${numeri[*]} " == *" $i "* ]] && continue
    exec {f}>"$2/gettone.$i"
    if flock -n "$f"; then presi+=("$f"); numeri+=("$i"); else exec {f}>&-; fi
  done
  [ "${#presi[@]}" -ge "$1" ]
}
# Rende quelli presi oltre i primi $1.
_rendi() {
  local k f
  for ((k = ${#presi[@]} - 1; k >= $1; k--)); do f=${presi[$k]}; exec {f}>&-; unset "presi[$k]" "numeri[$k]"; done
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
    exec 5>&- 8>&-
    exec timeout "$limite" xvfb-run -a -s "-screen 0 ${misura}x24" "$GODOT" --rendering-driver vulkan --path "$RADICE/godot" --resolution "$misura" "$@"
  )
}

errori() { grep "SCRIPT ERROR\|SHADER ERROR\|Parse Error" -A 4 "$1" | head -"${2:-12}"; }

# Gli shader che sommano la luce (blend_premul_alpha, o blend_add senza scrivere ALPHA) devono avere fog_disabled: se no la nebbia si somma anche dove sono trasparenti, e di giorno attorno
# all'effetto si vede un riquadro grigio (31 dicembre: gli avvisi a terra dei boss e ogni lingua di fuoco). Dice quali mancano; senza nomi li guarda tutti.
nebbia_nella_luce() {
  local f r; [ $# -gt 0 ] || set -- "$RADICE"/godot/shader/*.gdshader
  for f in "$@"; do
    r=$(tr '\n' ' ' < "$f" | grep -o 'render_mode[^;]*;' | head -1)
    [[ $r == *fog_disabled* ]] && continue
    if [[ $r == *blend_premul_alpha* ]] || { [[ $r == *blend_add* ]] && ! grep -qE '\bALPHA\s*[*+-]?=' "$f"; }; then echo "manca fog_disabled: $(basename "$f")"; fi
  done
}
