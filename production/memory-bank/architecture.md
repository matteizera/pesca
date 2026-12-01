# Architecture

Última revisão: 2026-12-01

## Layout do repositório
- `AGENTS.md` — regras do projeto (raiz do repo).
- `pesca-e-compania/` — projeto Godot (`project.godot`, `res://`).
  - `src/game/main.tscn` — cena principal.
  - `src/game/day_cycle.gd` (`class_name DayCycle`, Node) — dias da história por **etapas**: `days[day-1].steps[step_index]`. O relógio (`time_of_day`) não corre sozinho: ao cumprir uma etapa ele anda (`hours_per_second`) até `target_hour`, a `hour` da etapa seguinte. Etapas `FISH` contam `rod.fish_caught`; `EVENT` são cumpridas por `complete_event(event_id)` (quem dispara a história chama isso; `is_event_active(id)` diz se a etapa espera o evento); `SLEEP` libera a cama. `ends_day` na etapa faz o jogador apagar (`sleep()`). Luz/névoa por `daylight_at()`; sono (`sleep()`: `put_away` da vara, escurece, troca o dia, acorda na hora da 1ª etapa no `wake_point`). Sinais `message`, `sleep_started`, `day_started`, `step_completed`, `step_started` (no começo, ao avançar e ao acordar; null depois da última etapa). Avisa a noite a quem está no grupo `night_listeners` (`set_night_amount(0..1)`). F9 cumpre a etapa atual em build de debug (`debug_skip_key`) via `skip_step()`; `go_to(dia, etapa)` pula direto para uma etapa (hora dela, acorda no `wake_point`, emite `day_started`/`step_started`) — usado pelo debug e pelo carregar. `StoryDirector.debug_give(&"lanterna"|&"arma"|&"chave")` liga o item até o próximo `_apply_state`.
  - `src/game/story_day.gd` (`class_name StoryDay`, Resource) + `src/game/days/day_1..7.tres` — um dia do roteiro com suas etapas (`DayObjective` como sub-recursos), na lista `days` do `DayCycle`.
  - `src/game/day_objective.gd` (`class_name DayObjective`, Resource) — uma etapa: `description`, `kind` (`FISH`/`EVENT`/`SLEEP`), `hour`, `fish_required`, `event_id`, `ends_day`.
  - `src/player/player.tscn` + `player.gd` (`class_name Player`) — controlador FPS + raio de interação (`Head/Camera3D/InteractRay`) + vara (`Head/Camera3D/FishingRod`, exposta como `player.rod`).
  - `src/fishing/fishing_rod.tscn` + `fishing_rod.gd` (`class_name FishingRod`) — máquina de estados da pesca (`HIDDEN, IDLE, CHARGING, CASTING, WAITING, BITE, REELING`), modelo da vara, boia e linha (ambas `top_level`). `hand` (`enum Hand { RIGHT, LEFT }`) espelha em X a pose de repouso da cena (`_apply_hand`). Sinais `message` e `fish_caught`. A haste (`Model/Pole`) é um `DeformableMeshInstance3D` do plugin DeformableMesh, curvada pelo `Model/Bend` (`StandardDeformer`, Bend, eixo Y, secundário Z, na base da vara); `_update_bend` ajusta `bending_angle`, gira a haste em Y (`bend_heading_towards`) para o -Z dela, que é para onde o Bend curva, apontar para a boia, e reposiciona `Model/Tip` com `bent_tip_offset` girado pelo mesmo ângulo. `_update_model_pose` aponta o `Model` para `minigame.target` na briga (pose base suavizada em `_pose_pitch`) e soma por cima o tranco (`yank_amount()`, disparado por `start_yank()` quando `minigame.pull()` devolve true; o lado `_yank_side` (±1) é decidido no início por `yank_side_for(boia, zona morta, hand_side())`: oposto ao da boia no espaço local da vara, que é o da câmera, ou o lado da mão se a boia está na frente), que também soma curva em `_update_bend`; `_update_bobber` desliza a boia até o jogador seguindo `minigame.progress` (suavizado em `_bobber_pull`).
  - `src/fishing/reel_minigame.gd` (`class_name ReelMinigame`, RefCounted) — regra da briga, sem nós, em coordenadas de "arena" (±0,8, y para baixo): `ReelMinigame.new(species, weight_kg, rng, difficulty)` (`enum Difficulty { NORMAL, HARD }`; no HARD o raio atual `target_radius` encolhe a partir de `base_target_radius` por `stage_time` e o anel drena 2× fora); `move_reticle(offset)`, `pull()` (clique), `step(delta)` devolve o resultado; `hold_time`/`hold_required` (fixo, `HOLD_SECONDS`)/`is_ready` controlam o tempo de permanência no círculo; `hits_required` vem de `FishSpecies.reel_stages` quando > 0 (tubarão = 1), senão da `stamina`. O peso é sorteado pela vara na mordida (`_bite`). A vara repassa o mouse (`screen_relative * reticle_sensitivity`) e o clique (ação `cast`) no seu `_unhandled_input` e marca o evento como tratado; o `Player` também ignora o mouse durante `REELING`.
  - `src/fishing/fish_species.gd` (`class_name FishSpecies`, Resource) + `src/fishing/species/*.tres` — dados das espécies; a lista fica em `species_pool` da vara.
  - `src/world/island.tscn` — compõe terreno, vila, cabana, farol, píer (`FishingSpot`), bunker, placa, água, `SpawnPoint` e `WaterZone`. `island.gd` aplica filtro nearest às texturas importadas na ilha.
  - `src/world/island_terrain.gd` — gera em editor e em jogo a malha de relevo e colisão estática a partir do contorno, dos patamares e das curvas das trilhas. Árvores e rochas são agrupadas com MultiMesh.
  - `src/world/village.tscn` — casas ao redor do poço, incluindo uma casa abandonada acessível. O patamar do vilarejo é definido em `island_terrain.gd`. A cabana e a casa abandonada usam assoalho elevado e entrada inclinada.
  - `src/world/cabin.tscn` — cabana do jogador com porta `door.gd`, cama, mesa com diário e `WakePoint` onde o jogador acorda. As dimensões da estrutura e as colisões são ajustadas na cena.
  - `src/world/lighthouse.tscn` — farol com porta trancada e `Lamp`, cujo script mantém o facho giratório e responde ao grupo `night_listeners`.
  - `src/world/pier.tscn`, `bunker.tscn`, `trail_sign.tscn` — cais com ponto de pesca, corredor costeiro com saída ao mar e placa da bifurcação.
  - `src/world/interactable.gd` (`class_name Interactable`, Area3D) — base de tudo que se usa com E.
  - `src/world/door.gd`, `lighthouse_lamp.gd`, `respawn_zone.gd` — comportamentos simples do mundo.
  - `src/world/psx/` — shaders `psx_lit` (malhas e cor do terreno), `psx_water` (água), `psx_post` (pós-processo) e materiais reutilizáveis em `materials/*.tres`. As superfícies estruturais das casas configuram `psx_lit` para usar UV em perspectiva, vértices sem snapping e filtro nearest com mipmaps.
  - `src/ui/hud.tscn` + `hud.gd` — mira, prompt "[E] …", mensagens (do jogador, da vara e do `DayCycle`; as que chegam em até 0,2 s se juntam), relógio/objetivo (`Clock`, `Objective`) e `Fade` (tela preta ao dormir, abaixo dos textos); `fishing_meter.gd` (tela cheia) desenha a barra de força e, na briga, círculo com anel de tempo, "CLIQUE" quando liberado, mira, tensão e puxões, lendo o estado da vara. O HUD esconde o ponto central durante a briga.
  - `src/ui/pause_menu.tscn` + `pause_menu.gd` — menu de pausa (CanvasLayer 3, `process_mode` Always), três páginas num `CenterContainer`: `MainPage` (Continuar, Opções de jogo, Debug, Salvar, Sair), `OptionsPage` (slider do volume do bus Master, Padrão/Difícil, Destro/Canhoto) e `DebugPage` (botões de dia criados de `day_cycle.days`, itens, objetivo atual, Concluir objetivo; o botão Debug some fora de build de debug). Esc abre/fecha, numa subpágina volta à principal; pausa a árvore e controla o mouse. Exports `player`, `day_cycle`, `story`, `debug_fish` (tainha). Ao iniciar (fora de headless) chama `SaveGame.load_into`. O `Player` não trata Esc nem recaptura o mouse.
  - `src/game/save_game.gd` (`class_name SaveGame`, estático) — `save`/`load_into` em `user://save.cfg` (dia, etapa, volume, dificuldade, mão); volume geral via `master_volume`/`set_master_volume`.
  - `src/story/story_director.gd` (`class_name StoryDirector`, Node no `main.tscn`) — roda os eventos dos 7 dias no mundo e chama `day_cycle.complete_event(id)`. Ouve `day_cycle.step_started` e `rod.fish_caught`; dispara por proximidade no `_process` (vila, porta da casa abandonada, vultos, píer, caseiro) e por `Interactable` criados por código (tubarão, lanterna, arma, alçapão, chave, lanterna do labirinto, barco) e pela porta do farol. **Estado derivado de (dia, etapa)** em `_apply_state` (itens `has_lantern/has_gun/has_key`, props visíveis/usáveis, porta da vila, farol apagado, vultos), por isso funciona com F9. Falas via `hud.show_message` em sequência (`_say`, escala `line_time_scale`); escurecer via `hud.fade`; susto (`_jumpscare`) põe um polvo na frente da câmera. Lanterna = `SpotLight3D` filho da câmera (ação `lantern`, F). Tiro do Dia 6: `is_aiming`, raio da câmera contra `OctopusBody`; o caseiro anda até o jogador (`keeper_speed`) e encostar = erro. Finais em `_show_ending` (CanvasLayer 4 com texto; `ending` = `bom`/`ruim`). Sons `assets/audio/*.wav`.
  - `src/story/story_props.gd` (`class_name StoryProps`) — instancia o polvo, o antigo caseiro e o espírito maligno (usado como vulto do Dia 3) e monta modelos provisórios com `psx_lit`: lanterna, arma+carta, chave, alçapão e barco. Também cria `interactable(prompt, raio)`.
  - `src/story/shark/tubarao.tscn` — malha GLB com a forma `Abertura` e atlas de pele com `psx_lit`. O `AnimationPlayer` combina a mandíbula e o movimento da cabeça no clipe `mordida`. O `StoryDirector` instancia a cena no mar olhando para o píer e dispara o clipe nas aparições dos Dias 2 e 4 e na entrega do peixe. A interação fica no nó pai da cena animada.
  - `src/story/octopus/polvo.tscn` — malha GLB de frente para +Z, com atlas de pele e `psx_lit`. O `StoryDirector` usa a cena nos sustos e no caseiro, com o movimento e a colisão controlados pelos nós pais. O susto sem lanterna usa luz auxiliar restrita à malha.
  - `src/story/caretaker/antigo_caseiro.tscn` — malha GLB de frente para +Z, pivô no chão, atlas pixelado e material `psx_lit`. `StoryProps.keeper()` a instancia para o Dia 6. O movimento do caseiro e o alvo do polvo são controlados pelo `StoryDirector`.
  - `src/story/caretaker/espirito_maligno.tscn` — cena visual reutilizável que compartilha a malha do caseiro. `espirito_maligno.gdshader` aplica a silhueta preta, os olhos vermelhos e a transparência dos pés em coordenadas locais da malha.
  - `src/story/maze.gd` (`class_name Maze`) — labirinto do Dia 6 a partir de um layout ASCII (`S` início, `L` lanterna, `E` caseiro), com piso, teto e paredes com colisão. Fica 60 m abaixo do bunker (`StoryDirector.MAZE_OFFSET`); o alçapão teleporta para lá.
  - `src/fishing/species/tubarao.tres` — espécie do tubarão (`rarity_weight` 0, só aparece forçada por `rod.forced_species`).
  - `assets/audio/` — sons provisórios gerados por script (passos, grito, rangido, tiro, susto, buzina).
  - `src/world/beach_wind.gd` — vento (`assets/audio/wind.wav`) em loop; o volume cai com a distância à costa (`IslandTerrain.shore_distance`), cheio perto da praia e mudo longe.
  - `src/enemies/fog_spirits.gd` — `FogSpirits` ouve `night_listeners` e sorteia a quantidade da noite. Reutiliza pares de olhos sem colisão, consulta o frustum da câmera e a linha de visão com raycasts e posiciona as aparições acima das ondas. Cada par oculto tem seu próprio prazo de reposição.
  - `tests/test_m0.gd`, `test_m1.gd`, `test_m2.gd`, `test_m3.gd`, `test_pause.gd` — validadores headless.
  - `addons/deformablemesh/` — plugin DeformableMesh v0.40 (cloudofoz), habilitado no `project.godot`. **Tem correção local** em `dm_deformable_mesh.gd` (`dm_free_surfaces`) — reaplicar se o plugin for atualizado.
  - `PSX Mega Pack/` — pacote de modelos PSX (GLB) e texturas utilizado na ambientação da ilha.
- `production/` — memory bank e estado de sessão.
- `.agents/skills/` — skills de agente; `.claude/skills/` são symlinks para elas.

## Árvore do `main.tscn`
```
Main (Node3D)
├─ WorldEnvironment   neblina por distância radial, com cor e início ajustados pelo DayCycle
├─ Sun (DirectionalLight3D)
├─ Island             instância de island.tscn
├─ Player             instância de player.tscn, export spawn_point → ../Island/SpawnPoint
├─ StaticAmbient (e BeachWind) usam o barramento `Ambiente`, criado em runtime por `SaveGame` (`ambient_volume`/`set_ambient_volume`)
├─ StaticAmbient       AudioStreamPlayer com `src/game/ambient_loop.gd` (static.wav em loop, -12 dB)
├─ BunkerAmbience      AudioStreamPlayer (`src/world/bunker_ambience.gd`), exports `player`, `bunker`, `day_cycle`
├─ ForestBirds         AudioStreamPlayer (`src/world/forest_birds.gd`), exports `player`, `terrain`, `day_cycle`
├─ BeachWind           AudioStreamPlayer, exports `player` e `terrain` → Player e Island/Terrain
├─ FogSpirits          grupo night_listeners, exports `player` e `water_surface` → Player e Island/Water
├─ DayCycle           exports → WorldEnvironment, Sun, Player, Island/Cabin/Bed/Interactable, Island/Cabin/WakePoint; `days` = day_1..7.tres
├─ PostProcess (CanvasLayer 1) / PSXFilter (ColorRect + psx_post)
├─ HUD (CanvasLayer 2), export `player` → ../Player
├─ PauseMenu (CanvasLayer 3), export `player` → ../Player
└─ StoryDirector      exports → DayCycle, Player, HUD, Island, `shark_species` (tubarao.tres); cria props, labirinto, lanterna e a tela de final
(`HUD` também tem export `day_cycle` → ../DayCycle. O `DayCycle` vem depois do `Player` porque conecta em `player.rod` no `_ready`.)
```
O HUD fica acima do pós-processo, então não recebe dither.

## Padrões
- GDScript com tipagem estática sempre que possível.
- Ordem no `main.tscn` importa: o HUD conecta aos sinais do `Player` no `_ready`, então o Player vem antes.
- Resolução baixa vem do projeto (viewport 320×240), não de SubViewport; a UI também é desenhada nessa resolução.
- **Interação:** filho `Interactable` (Area3D) com `prompt` e `message`; quem reage escuta o sinal `interacted`. O jogador foca o `Interactable` atingido pelo raio **ou** o filho chamado `Interactable` do corpo atingido (o raio às vezes bate no corpo antes da área). O jogador emite `focus_changed` / `message_shown`, e o HUD escuta.
- Cenário em metros no plano XZ, norte em -Z e água em y=0. O ponto de início do jogador e o respawn usam o mesmo `Island/SpawnPoint`.
- **Ganchos para a história:** `FishingRod.forced_species` (próxima mordida) e `FishingRod.locked` (não deixa equipar); `LighthouseLamp.powered` (farol apagado); `Hud.show_message(texto, segundos)` e `Hud.fade(alpha, segundos)`. `hud.gd` ganhou `class_name Hud` e `lighthouse_lamp.gd` `class_name LighthouseLamp`.
