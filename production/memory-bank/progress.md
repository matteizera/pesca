# Progress

Última revisão: 2026-11-26

## Funciona
- Projeto Godot vazio criado (`pesca-e-compania/project.godot`).
- Estrutura de pastas `src/` e `tests/` e memory bank criados.
- **M0 concluído (2026-11-26):** `main.tscn` como cena principal, controlador FPS, Input Map completo, pipeline PSX (320×240, shader de vértice/afim, dither). `tests/test_m0.gd` passa; render real conferido por screenshot.

- **M1 concluído (2026-11-26):** ilha greybox (cabana, farol com facho, píer, água com ondas, pedras e árvores), interação com E + HUD, respawn da água. `tests/test_m1.gd` passa; render conferido por screenshots.

- **M2 concluído (2026-11-26):** pesca completa (equipar, lançar com força, espera, mordida, minigame de tensão, captura) com 4 espécies. `tests/test_m2.gd` passa; render conferido por screenshots.

- **Vara curva na briga (2026-11-26):** plugin DeformableMesh (Bend) seguindo a tensão; testes passam sem vazamento ao sair; render conferido.

- **Vara segue a briga (2026-11-26):** curva para a boia, aponta para o círculo de cada etapa e a boia se aproxima a cada puxão. Testes passam; render conferido.
- **Tranco a cada etapa (2026-11-26):** vara puxa para trás e curva muito a cada puxão certo. Testes passam; render conferido.
- Ao pegar o peixe a briga termina no último clique: a boia não chega a ~90% (some antes de terminar de deslizar).

- **Menu de pausa + dificuldade (2026-11-26):** Esc abre o menu (pausa o jogo, solta o mouse) com Padrão/Difícil e Continuar. Resolveu a dívida do clique que recapturava o mouse e começava um lançamento. `tests/test_pause.gd` passa; render conferido.
- **Destro/canhoto (2026-11-26):** opção no menu de pausa; vara espelhada. Testes passam; render conferido.
- **Tranco gira 45° (2026-11-26):** para o lado oposto ao da boia; com ela na frente, para o lado da mão (substituiu o puxão de 180°). Testes passam; render conferido.
- Com 45° a vara sai bastante da tela no tranco (principalmente com a boia na frente): avaliar jogando (`yank_side_degrees`).
- Dificuldade e mão não são salvas entre sessões (voltam para Padrão/Destro ao abrir o jogo).
- O `rng` da vara é usado tanto nas regras quanto na animação da boia: com a mesma semente, os resultados variam com a taxa de quadros.

- **M3 concluído (2026-11-26):** relógio, luz/névoa dia-noite com crepúsculo, farol mais forte à noite, dormir na cama (a partir das 18:00), desmaio às 02:00, objetivos de dia provisórios, relógio/objetivo no HUD. `tests/test_m3.gd` passa; render conferido em 07:00, 12:00, 19:00 e 23:00.

## Pendente
- Próximo: **M4 — horror e história** (diário, eventos no farol, áudio, objetivos de verdade). Precisa do enredo do slice.
- Tuning do M3 jogando: manhã e meio-dia ficam quase iguais por causa da névoa; a noite é bem escura (pode ser demais para andar); duração do dia (30 s por hora).
- **Briga refeita (2026-11-26):** mira + círculo + letra aleatória, a pedido do usuário. Testes passam; render conferido.
- **Tempo no círculo (2026-11-26):** 3 s + 0,3 s/kg antes de a letra valer, com anel de progresso. Testes passam; render conferido.
- Tuning da briga jogando de verdade: com o tempo no círculo, um jogador simulado sem erros leva ~13 s (Tainha 1,5 kg) a ~41 s (Garoupa 9 kg, 6 puxões) — provavelmente longo demais; reduzir puxões (`BASE_HITS`) é a alavanca mais simples. força do peixe, tamanho do círculo, `reticle_sensitivity` e subida da tensão ainda não foram sentidos por uma pessoa. Janela de mordida (0,9 s) e espera (3–9 s) também.
- A mensagem "Segure a mira no círculo e clique!" pode cobrir o círculo nos primeiros 2,5 s.
- **Briga com clique (2026-11-26):** letra trocada por clique; anel esvazia fora do círculo em vez de zerar. Testes passam; render conferido.
- Capturas ainda não são guardadas (vão para o diário no M4).
- Testar a sensação de controle no editor (velocidades, sensibilidade, intensidade do tremor e da névoa).
- Enredo do slice ainda não definido.

## Dívidas / observações
- `Island/Pier/FishingSpot` não é usado: dá para pescar de qualquer lugar de onde a boia caia na água. Decidir no M4 se a pesca deve se limitar ao píer.
- `git status` mostra `.claude/skills/*` como deletados: são symlinks rastreados que o Git no Windows não vê como iguais. Não mexido.
