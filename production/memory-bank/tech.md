# Tech

Última revisão: 2026-11-30

## Engine
- Godot 4.7.2, renderer Forward Plus, física 3D Jolt, driver D3D12 no Windows (ver `pesca-e-compania/project.godot`).
- Editor: `C:\Users\Lucas\Desktop\Godot 4.7.2\Godot_v4.7.2-stable_win64.exe`
- Console/headless: `C:\Users\Lucas\Desktop\Godot 4.7.2\Godot_v4.7.2-stable_win64_console.exe`
- Display: viewport 320×240, janela 1280×960, stretch `viewport` + aspect `keep`; filtro de textura 2D padrão `nearest`.

## Comandos (a partir de `pesca-e-compania/`)
- Importar/validar: `"<console.exe>" --headless --path . --import`
- Testes: `"<console.exe>" --headless --path . --script res://tests/<teste>.gd` (código de saída 0 = passou).
- Percursos longos do mapa: `"<console.exe>" --headless --path . --fixed-fps 60 --script res://tests/test_m1.gd` acelera a simulação mantendo a frequência da física.

## Testes
- `tests/test_fog_spirits.gd` — limite da neblina, aparições noturnas no campo de visão além dos 15 m e reposição por proximidade ou ao olhar para outro lado.
- `tests/test_m0.gd` — Input Map, cena principal, jogador pousa no chão e anda para frente.
- `tests/test_m1.gd` — nós da ilha, portas pela mira + E, retorno ao spawn ao cair no mar, comprimento das trilhas e percurso com o controlador real até o farol, o píer e a saída marítima do bunker.
- `tests/test_m2.gd` — espécies (3, nenhuma "errada"); minigame isolado (jogador simulado com mouse a 1 unidade/s e 0,4 s de reação pesca cada espécie no peso máximo; tempo no círculo = 3 + 0,3×kg, fora ele desce na mesma velocidade e a tensão sobe; clique antes do tempo ou fora do círculo é erro; parado fora do círculo arrebenta); curvatura (`bent_tip_offset` reto e a 90°, giro da haste leva a curva ao lado pedido, haste usa malha do plugin, vara curva na briga para o lado da boia, aponta para o lado do círculo, ponta da linha acompanha, boia mais perto a cada etapa, tranco depois de cada clique certo curva ≥30° a mais e sobe a vara ≥15°, volta reta depois); ciclo no píer (equipar, boia em terra volta, espera, jogador parado, mordida, fisgar, briga via `InputEventMouseMotion.screen_relative` + `InputEventMouseButton` até pescar, câmera não gira, perder a mordida). Usa `Input.action_press`, `Input.parse_input_event`, `rng.seed` fixo e `Engine.time_scale = 4` durante a briga para o teste não demorar.
- `tests/test_pause.gd` — regras de dificuldade (Padrão não encolhe e drena 1×; Difícil encolhe até 45%, drena 2×, círculo novo volta cheio, todas as espécies pescáveis por um jogador simulado) e o menu (Esc abre/pausa, Difícil marca e muda a vara, Continuar e Esc fecham/despausam; destro à direita, Canhoto espelha a vara; `yank_side_for` (boia à direita → esquerda, à esquerda → direita, na frente → lado da mão); nas duas mãos, o tranco gira ~45° para o lado esperado e sobe); páginas do menu (Opções e volume, Esc volta da subpágina, Debug: botões de dia, Concluir objetivo, itens, Peixe conta na etapa) e salvar/carregar em `user://test_save.cfg`. O save real só é carregado fora de headless, para os testes começarem do zero. Em `test_m2.gd` o último tranco, que pesca o peixe, só precisa curvar ≥15°, porque a curva base já volta a zero..
- `test_m2.gd` fixa o primeiro círculo da briga em x=0,5: o mesmo `rng` anima a boia a cada quadro, então os círculos seguintes variam com a velocidade da máquina.
- `tests/test_m3.gd` — 7 dias com etapas válidas (texto, evento, horas em ordem), começa na hora da 1ª etapa, HUD (relógio/etapa), relógio parado sem cumprir etapas, luz meio-dia × meia-noite (névoa, céu, luar, farol), crepúsculo avermelhado, cama fora da etapa de dormir recusa, etapa de pesca conta e avança, relógio anda até a hora da etapa seguinte, evento errado não conta e o certo cumpre, dormir (escurece antes de trocar o dia, acorda na cama no dia 2 na hora da 1ª etapa), etapa `ends_day` apaga e passa o dia com a vara guardada, "Fim." depois do Dia 7. Usa `hours_per_second = 1000` para o relógio chegar logo.
- `tests/test_m4.gd` — joga os 7 dias pelo `StoryDirector` (pesca emitindo `fish_caught`, teleporte para os gatilhos de proximidade, `interact()` nos props, mira e clique via `InputEventAction` no polvo) até o final bom; depois uma segunda instância começa no Dia 6 e erra o tiro (final ruim). Também verifica o disparo do clipe do tubarão ao aparecer e o reinício na entrega do peixe. Usa `line_time_scale = 0.02` e espera 0,5 s antes de sair para as falas pendentes não vazarem.
- Em `--headless` os quadros não seguem 60 fps: para esperar tempo real use `create_timer` ou `Time.get_ticks_msec()`, não contagem de quadros.
- **Shaders não compilam em `--headless`** (renderizador dummy). Para validar visual/shaders, rodar sem `--headless` com um script que instancia `main.tscn` e salva `root.get_texture().get_image()` em PNG.

## Plugins
- `addons/deformablemesh` (DeformableMesh v0.40): habilitado em `[editor_plugins]`. Os scripts são `@tool` e funcionam no jogo sem o plugin de editor (a vara faz `preload` direto dos scripts). Tem correção local de vazamento (ver `decisions.md`).

## Build
- Nenhum preset de export configurado.
- **Classes novas (`class_name`) só entram no cache depois de `--import`:** rodar o import antes dos testes quando criar scripts com `class_name`, senão dá "Could not find type".
- Sons provisórios em `assets/audio/` foram gerados com Python + numpy (ruído/senoides); trocar por sons de verdade no M5.
