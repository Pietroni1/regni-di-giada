# Creature: modelli di terzi (pubblico dominio)

Per i mostri si parte, dove conviene, da modelli già fatti e liberi, da adattare poi alla grafica del gioco.
I primi quattro vengono da **Grab3D** (grab3d.com), pubblicati con licenza **CC0 1.0** (pubblico dominio: si possono usare,
modificare e distribuire senza vincoli; testo in `LICENZA_grab3d.txt`):

| nel gioco | sorgente | triangoli (sorgente → gioco) |
|---|---|---|
| `creatura_golem.glb` | `stone-golem` | 300 mila → 16 mila |
| `creatura_mannaro.glb` | `werewolf` | 298 mila → 15 mila |
| `creatura_yeti.glb` | `yeti` | 300 mila → 14 mila |
| `creatura_servo.glb` | `stylized-zombie` | 267 mila → 6,5 mila (va in branchi, texture a 512 px) |

**Da sapere**: l'autore dei modelli dichiara che sono «AI-assisted» (forma e texture generate con uno strumento da
immagine a 3D, poi ripulite a mano in Blender). Se un negozio chiede di dichiarare i contenuti generati con l'IA
(Steam, per esempio), questi modelli vanno dichiarati. Non sono presi da altri giochi.

I file sorgente (14 MB l'uno) non stanno nel progetto. Si riprendono dal catalogo `oosawak/cc0-monsters` su GitHub
(provato con il commit `2e7d717`), che raccoglie modelli CC0 di più autori:
```
git clone --filter=blob:none --sparse https://github.com/oosawak/cc0-monsters
cd cc0-monsters && git sparse-checkout set files/grab3d/stone-golem files/grab3d/werewolf files/grab3d/yeti files/grab3d/stylized-zombie
```

## Portarli nel gioco
```
python3 tools/blender/importa_creature.py -- /percorso/cc0-monsters client/assets/modelli [--solo golem,mannaro]
npm run godot:dati
godot --headless --path godot --import
```
(`pip install bpy`, oppure `blender -b --factory-startup --python tools/blender/importa_creature.py -- …`).
Lo strumento (tabella `CREATURE` nel file) riduce i triangoli, porta le texture a 1024 px, tiene `passo` e `corsa`
del modello e costruisce da codice `fermo`, `attacco`, `lancio` (un ruggito), `colpito` e `morte` sulle sue 24 ossa.

Nel client: `Personaggio.creatura(file, altezza, aspetto)` carica il modello con le sue animazioni; la tabella
`Mostri.CREATURE` (`godot/script/mostri.gd`) dice quale mostro lo usa, a che altezza e con che `aspetto`: i parametri
di `godot/shader/creatura.gdshader`, il materiale del gioco messo sopra le texture del modello (tinta, parti della
texture che fanno luce di notte, incavi che ardono). Oggi: Lupo Anziano (lupo mannaro), Guardiano di Muschio e
Colosso Ardente e Guardiano delle Porte (golem, in tre vesti), Vegliardo delle Nevi (yeti), Servo Senza Nome
(lo zombie, ingrigito: i vestiti moderni del modello spariscono nella cenere).
Prova senza server: `godot --path godot res://scene/bestiario.tscn --fixed-fps 30 -- --lista=lupo_anziano,@creatura_yeti
--posa=attacco --dopo=0.6 --foto=x.png` (`@creatura_<nome>` mostra il modello così com'è).

## Aggiungerne uno
1. Scaricare il modello in una cartella a parte e controllare licenza e scheletro (servono ossa da umanoide con i nomi
   `Hips`, `Spine`, `LeftArm`… per le animazioni costruite da codice; un quadrupede o un modello senza scheletro
   chiedono un lavoro a parte).
2. Aggiungere una voce a `CREATURE` in `tools/blender/importa_creature.py` e rilanciare lo strumento.
3. Aggiungere il mostro a `Mostri.CREATURE`.
