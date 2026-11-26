# Tech

Última revisão: 2026-11-26

## Engine
- Godot 4.7.2, renderer Forward Plus, física 3D Jolt, driver D3D12 no Windows (ver `pesca-e-compania/project.godot`).
- Editor: `C:\Users\Lucas\Desktop\Godot 4.7.2\Godot_v4.7.2-stable_win64.exe`
- Console/headless: `C:\Users\Lucas\Desktop\Godot 4.7.2\Godot_v4.7.2-stable_win64_console.exe`
- Display: viewport 320×240, janela 1280×960, stretch `viewport` + aspect `keep`; filtro de textura 2D padrão `nearest`.

## Comandos (a partir de `pesca-e-compania/`)
- Importar/validar: `"<console.exe>" --headless --path . --import`
- Testes: `"<console.exe>" --headless --path . --script res://tests/<teste>.gd` (código de saída 0 = passou).

## Testes
- `tests/test_m0.gd` — Input Map, cena principal, jogador pousa no chão e anda para frente.
- `tests/test_m1.gd` — nós da ilha, abrir/fechar a porta da cabana pela mira + E, porta do farol trancada, cair na água volta ao spawn. Interação é simulada com `Input.parse_input_event(InputEventAction)`.
- `tests/test_m2.gd` — espécies; minigame isolado (jogador simulado com mouse a 1 unidade/s e 0,4 s de reação pesca cada espécie no peso máximo; tempo no círculo = 3 + 0,3×kg, fora ele desce na mesma velocidade e a tensão sobe; clique antes do tempo ou fora do círculo é erro; parado fora do círculo arrebenta); curvatura (`bent_tip_offset` reto e a 90°, giro da haste leva a curva ao lado pedido, haste usa malha do plugin, vara curva na briga para o lado da boia, aponta para o lado do círculo, ponta da linha acompanha, boia mais perto a cada etapa, tranco depois de cada clique certo curva ≥30° a mais e sobe a vara ≥15°, volta reta depois); ciclo no píer (equipar, boia em terra volta, espera, jogador parado, mordida, fisgar, briga via `InputEventMouseMotion.screen_relative` + `InputEventMouseButton` até pescar, câmera não gira, perder a mordida). Usa `Input.action_press`, `Input.parse_input_event`, `rng.seed` fixo e `Engine.time_scale = 4` durante a briga para o teste não demorar.
- `tests/test_pause.gd` — regras de dificuldade (Padrão não encolhe e drena 1×; Difícil encolhe até 45%, drena 2×, círculo novo volta cheio, todas as espécies pescáveis por um jogador simulado) e o menu (Esc abre/pausa, Difícil marca e muda a vara, Continuar e Esc fecham/despausam; destro à direita, Canhoto espelha a vara; `yank_side_for` (boia à direita → esquerda, à esquerda → direita, na frente → lado da mão); nas duas mãos, o tranco gira ~45° para o lado esperado e sobe). Em `test_m2.gd` o último tranco, que pesca o peixe, só precisa curvar ≥15°, porque a curva base já volta a zero..
- `test_m2.gd` fixa o primeiro círculo da briga em x=0,5: o mesmo `rng` anima a boia a cada quadro, então os círculos seguintes variam com a velocidade da máquina.
- `tests/test_m3.gd` — começa dia 1 06:00, HUD (relógio/objetivo), relógio anda, luz meio-dia × meia-noite (névoa, céu, luar, farol), crepúsculo avermelhado, cama de dia recusa, objetivo conta peixes, dormir à noite (escurece totalmente antes de trocar o dia, acorda dia 2 06:00 na cama, objetivo seguinte), dormir sem cumprir mantém objetivo e progresso, desmaio às 02:00 guarda a vara, objetivo noturno só conta depois das 19:00, sem objetivo depois do último. Acelera/para o relógio mudando `real_seconds_per_game_hour`.
- Em `--headless` os quadros não seguem 60 fps: para esperar tempo real use `create_timer` ou `Time.get_ticks_msec()`, não contagem de quadros.
- **Shaders não compilam em `--headless`** (renderizador dummy). Para validar visual/shaders, rodar sem `--headless` com um script que instancia `main.tscn` e salva `root.get_texture().get_image()` em PNG.

## Plugins
- `addons/deformablemesh` (DeformableMesh v0.40): habilitado em `[editor_plugins]`. Os scripts são `@tool` e funcionam no jogo sem o plugin de editor (a vara faz `preload` direto dos scripts). Tem correção local de vazamento (ver `decisions.md`).

## Build
- Nenhum preset de export configurado.
