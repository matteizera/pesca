# Architecture

Última revisão: 2026-11-26

## Layout do repositório
- `AGENTS.md` — regras do projeto (raiz do repo).
- `pesca-e-compania/` — projeto Godot (`project.godot`, `res://`).
  - `src/game/main.tscn` — cena principal.
  - `src/game/day_cycle.gd` (`class_name DayCycle`, Node) — relógio (`time_of_day` de 6 a 26), luz/névoa por `daylight_at()`, cama (`bed.interacted`), sono (`sleep()`: `put_away` da vara, escurece, troca o dia, teleporta para `wake_point`), desmaio e objetivo (conta `rod.fish_caught`). Sinais `message`, `sleep_started`, `day_started`. Avisa a noite a quem está no grupo `night_listeners` (`set_night_amount(0..1)`).
  - `src/game/day_objective.gd` (`class_name DayObjective`, Resource) + `src/game/days/day_N.tres` — objetivos dos dias, na lista `objectives` do `DayCycle`.
  - `src/player/player.tscn` + `player.gd` (`class_name Player`) — controlador FPS + raio de interação (`Head/Camera3D/InteractRay`) + vara (`Head/Camera3D/FishingRod`, exposta como `player.rod`).
  - `src/fishing/fishing_rod.tscn` + `fishing_rod.gd` (`class_name FishingRod`) — máquina de estados da pesca (`HIDDEN, IDLE, CHARGING, CASTING, WAITING, BITE, REELING`), modelo da vara, boia e linha (ambas `top_level`). `hand` (`enum Hand { RIGHT, LEFT }`) espelha em X a pose de repouso da cena (`_apply_hand`). Sinais `message` e `fish_caught`. A haste (`Model/Pole`) é um `DeformableMeshInstance3D` do plugin DeformableMesh, curvada pelo `Model/Bend` (`StandardDeformer`, Bend, eixo Y, secundário Z, na base da vara); `_update_bend` ajusta `bending_angle`, gira a haste em Y (`bend_heading_towards`) para o -Z dela, que é para onde o Bend curva, apontar para a boia, e reposiciona `Model/Tip` com `bent_tip_offset` girado pelo mesmo ângulo. `_update_model_pose` aponta o `Model` para `minigame.target` na briga (pose base suavizada em `_pose_pitch`) e soma por cima o tranco (`yank_amount()`, disparado por `start_yank()` quando `minigame.pull()` devolve true; o lado `_yank_side` (±1) é decidido no início por `yank_side_for(boia, zona morta, hand_side())`: oposto ao da boia no espaço local da vara, que é o da câmera, ou o lado da mão se a boia está na frente), que também soma curva em `_update_bend`; `_update_bobber` desliza a boia até o jogador seguindo `minigame.progress` (suavizado em `_bobber_pull`).
  - `src/fishing/reel_minigame.gd` (`class_name ReelMinigame`, RefCounted) — regra da briga, sem nós, em coordenadas de "arena" (±0,8, y para baixo): `ReelMinigame.new(species, weight_kg, rng, difficulty)` (`enum Difficulty { NORMAL, HARD }`; no HARD o raio atual `target_radius` encolhe a partir de `base_target_radius` por `stage_time` e o anel drena 2× fora); `move_reticle(offset)`, `pull()` (clique), `step(delta)` devolve o resultado; `hold_time`/`hold_required`/`is_ready` controlam o tempo de permanência no círculo. O peso é sorteado pela vara na mordida (`_bite`). A vara repassa o mouse (`screen_relative * reticle_sensitivity`) e o clique (ação `cast`) no seu `_unhandled_input` e marca o evento como tratado; o `Player` também ignora o mouse durante `REELING`.
  - `src/fishing/fish_species.gd` (`class_name FishSpecies`, Resource) + `src/fishing/species/*.tres` — dados das espécies; a lista fica em `species_pool` da vara.
  - `src/world/island.tscn` — o nível: terreno, pedras, árvores, píer (com `FishingSpot`), água, `SpawnPoint`, `WaterZone`; instancia cabana e farol.
  - `src/world/cabin.tscn` — cabana (paredes CSG, porta `door.gd`, cama, mesa com diário, `WakePoint` onde o jogador acorda).
  - `src/world/lighthouse.tscn` — farol (CSG, porta trancada, `Lamp` com `lighthouse_lamp.gd`: SpotLight + facho; está em `night_listeners` e fica mais forte à noite).
  - `src/world/interactable.gd` (`class_name Interactable`, Area3D) — base de tudo que se usa com E.
  - `src/world/door.gd`, `lighthouse_lamp.gd`, `respawn_zone.gd` — comportamentos simples do mundo.
  - `src/world/psx/` — shaders `psx_lit` (malhas), `psx_water` (água), `psx_post` (pós-processo) e `materials/*.tres` (cores do greybox, todas com `psx_lit`).
  - `src/ui/hud.tscn` + `hud.gd` — mira, prompt "[E] …", mensagens (do jogador, da vara e do `DayCycle`; as que chegam em até 0,2 s se juntam), relógio/objetivo (`Clock`, `Objective`) e `Fade` (tela preta ao dormir, abaixo dos textos); `fishing_meter.gd` (tela cheia) desenha a barra de força e, na briga, círculo com anel de tempo, "CLIQUE" quando liberado, mira, tensão e puxões, lendo o estado da vara. O HUD esconde o ponto central durante a briga.
  - `src/ui/pause_menu.tscn` + `pause_menu.gd` — menu de pausa (CanvasLayer 3, `process_mode` Always): Esc abre/fecha, pausa a árvore e controla o mouse (captura ao fechar); botões Padrão/Difícil e Destro/Canhoto (ButtonGroups) gravam em `player.rod.difficulty` e `player.rod.hand`. O `Player` não trata mais Esc nem recaptura o mouse.
  - `src/enemies/`, `src/combat/` — vazios.
  - `tests/test_m0.gd`, `test_m1.gd`, `test_m2.gd`, `test_m3.gd`, `test_pause.gd` — validadores headless.
  - `addons/deformablemesh/` — plugin DeformableMesh v0.40 (cloudofoz), habilitado no `project.godot`. **Tem correção local** em `dm_deformable_mesh.gd` (`dm_free_surfaces`) — reaplicar se o plugin for atualizado.
  - `PSX Mega Pack/` — pacote de modelos PSX (GLB) e texturas adicionado pelo usuário; um lampião dele já está em `island.tscn`. Não tem vara nem peixes.
- `production/` — memory bank e estado de sessão.
- `.agents/skills/` — skills de agente; `.claude/skills/` são symlinks para elas.

## Árvore do `main.tscn`
```
Main (Node3D)
├─ WorldEnvironment   névoa exponencial, fundo cinza-azulado
├─ Sun (DirectionalLight3D)
├─ Island             instância de island.tscn
├─ Player             instância de player.tscn, posicionado no SpawnPoint
├─ DayCycle           exports → WorldEnvironment, Sun, Player, Island/Cabin/Bed/Interactable, Island/Cabin/WakePoint
├─ PostProcess (CanvasLayer 1) / PSXFilter (ColorRect + psx_post)
├─ HUD (CanvasLayer 2), export `player` → ../Player
└─ PauseMenu (CanvasLayer 3), export `player` → ../Player
(`HUD` também tem export `day_cycle` → ../DayCycle. O `DayCycle` vem depois do `Player` porque conecta em `player.rod` no `_ready`.)
```
O HUD fica acima do pós-processo, então não recebe dither.

## Padrões
- GDScript com tipagem estática sempre que possível.
- Ordem no `main.tscn` importa: o HUD conecta aos sinais do `Player` no `_ready`, então o Player vem antes.
- Resolução baixa vem do projeto (viewport 320×240), não de SubViewport; a UI também é desenhada nessa resolução.
- **Interação:** filho `Interactable` (Area3D) com `prompt` e `message`; quem reage escuta o sinal `interacted`. O jogador foca o `Interactable` atingido pelo raio **ou** o filho chamado `Interactable` do corpo atingido (o raio às vezes bate no corpo antes da área). O jogador emite `focus_changed` / `message_shown`, e o HUD escuta.
- **Greybox em CSG** com `use_collision`; materiais compartilhados de `src/world/psx/materials/`.
- Escala: chão da ilha em y=1, água em y=0, ilha com raio de ~20 m, píer ao sul (+Z).
