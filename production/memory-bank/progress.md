# Progress

Última revisão: 2026-12-01

## Funciona
- **Voz de alerta (2026-12-01):** “RUNNN” com N prolongado em `assets/audio/runnn.wav`, sem eco. Carregamento validado no Godot 4.7.2.
- **Sussurro do espírito (2026-12-01):** o áudio de “help me” está em `assets/audio/espirito_help_me.wav`. Carregamento validado no Godot 4.7.2.
- **Neblina e aparições noturnas (2026-11-30):** névoa densa na exploração e olhos de espíritos no campo de visão com reposição individual. Regras em `gameplay.md`.
- Projeto Godot vazio criado (`pesca-e-compania/project.godot`).
- Estrutura de pastas `src/` e `tests/` e memory bank criados.
- **M0 concluído (2026-11-26):** `main.tscn` como cena principal, controlador FPS, Input Map completo, pipeline PSX (320×240, shader de vértice/afim, dither). `tests/test_m0.gd` passa; render real conferido por screenshot.

- **M1 concluído (2026-11-26):** ilha greybox (cabana, farol com facho, píer, água com ondas, pedras e árvores), interação com E + HUD, respawn da água. `tests/test_m1.gd` passa; render conferido por screenshots.

- **Ilha refeita a partir da carta (2026-11-26):** nova costa, relevo, trilhas e construções com modelos do PSX Mega Pack. O percurso marítimo do bunker já é explorável. Porta da cabana abre com a colisão acompanhando a folha. Os eventos de história ainda estão listados no M4.

- **Escala do vilarejo revisada (2026-11-26):** casas maiores, entradas mais largas nas casas acessíveis e mais passagem entre as construções e o poço.
- **Texturas das casas estabilizadas (2026-11-26):** corrigido o deslizamento das texturas de paredes e assoalhos ao andar perto.

- **M2 concluído (2026-11-26):** pesca completa (equipar, lançar com força, espera, mordida, minigame de tensão, captura) com 4 espécies (hoje 3: o Peixe pálido saiu no M4). `tests/test_m2.gd` passa; render conferido por screenshots.

- **Vara curva na briga (2026-11-26):** plugin DeformableMesh (Bend) seguindo a tensão; testes passam sem vazamento ao sair; render conferido.

- **Vara segue a briga (2026-11-26):** curva para a boia, aponta para o círculo de cada etapa e a boia se aproxima a cada puxão. Testes passam; render conferido.
- **Tranco a cada etapa (2026-11-26):** vara puxa para trás e curva muito a cada puxão certo. Testes passam; render conferido.
- Ao pegar o peixe a briga termina no último clique: a boia não chega a ~90% (some antes de terminar de deslizar).

- **Menu de pausa + dificuldade (2026-11-26):** Esc abre o menu (pausa o jogo, solta o mouse) com Padrão/Difícil e Continuar. Resolveu a dívida do clique que recapturava o mouse e começava um lançamento. `tests/test_pause.gd` passa; render conferido.
- **Destro/canhoto (2026-11-26):** opção no menu de pausa; vara espelhada. Testes passam; render conferido.
- **Menu de pausa completo (2026-11-30):** páginas principal/opções/debug, volume geral, troca de dia, itens, concluir objetivo, salvar (carrega ao abrir) e sair. `test_pause`, `test_m3`, `test_m4` passam; render das 3 páginas conferido em 320×240. Falta: jogador conferir no jogo; o carregar volta ao começo da etapa e não restaura eventos no meio dela.
- **Tranco gira 45° (2026-11-26):** para o lado oposto ao da boia; com ela na frente, para o lado da mão (substituiu o puxão de 180°). Testes passam; render conferido.
- Com 45° a vara sai bastante da tela no tranco (principalmente com a boia na frente): avaliar jogando (`yank_side_degrees`).
- Dificuldade e mão não são salvas entre sessões (voltam para Padrão/Destro ao abrir o jogo).
- O `rng` da vara é usado tanto nas regras quanto na animação da boia: com a mesma semente, os resultados variam com a taxa de quadros.

- **M4 — eventos da história (2026-11-30):** os 7 dias jogáveis de ponta a ponta com o `StoryDirector` (vila, tubarão, lanterna, farol apagado e vultos, porta da casa abandonada e arma, bunker e chave, labirinto e tiro, barco), final bom e final ruim. `tests/test_m4.gd` passa; render conferido (tubarão, vultos, arma, caseiro, barco).
- **Arte do tubarão (2026-11-30):** o modelo low-poly do desenho substitui o provisório no píer. Ver [`tubarao-psx-preview.png`](../tubarao-psx-preview.png).
- **Animação do tubarão (2026-11-30):** a mandíbula abre, sustenta a pose e fecha nas aparições no píer e ao receber o peixe. Conferida no píer e em [`tubarao-mordida.gif`](../tubarao-mordida.gif).
- **Arte do polvo (2026-11-30):** o modelo low-poly do desenho substituiu o provisório nos sustos dos Dias 3 e 5 e no caseiro do Dia 6. Aparições conferidas em Forward+ e os dois finais passaram em `tests/test_m4.gd`. Ver `src/story/octopus/polvo.tscn`.
- **Arte do antigo caseiro (2026-11-30):** o modelo PSX do desenho substituiu o provisório no confronto do Dia 6. Render conferido sob a lanterna no labirinto e os dois finais passaram em `tests/test_m4.gd`. Ver a [prévia do antigo caseiro](../antigo-caseiro-psx-preview.png).
- **Arte do espírito maligno (2026-11-30):** a variante preta com olhos vermelhos e pés translúcidos tem uma cena reutilizável em `src/story/caretaker/espirito_maligno.tscn`. Efeito conferido em Forward+. Ver a [prévia do espírito maligno](../espirito-maligno-psx-preview.png).
- **M4 — dias por etapas (2026-11-26):** 7 dias do roteiro em `days/day_N.tres`, relógio guiado pelas etapas, cama só na etapa de dormir, etapas que apagam o jogador, F9 de debug. Peixe pálido removido. `test_m3.gd` reescrito e passa.

- **M3 concluído (2026-11-26):** relógio, luz/névoa dia-noite com crepúsculo, farol mais forte à noite, dormir na cama (a partir das 18:00), desmaio às 02:00, objetivos de dia provisórios, relógio/objetivo no HUD. `tests/test_m3.gd` passa; render conferido em 07:00, 12:00, 19:00 e 23:00.

## Pendente
- Próximo no **M4:** diário (Tab) com cartas e notas; áudio ambiente (mar, vento). Depois, M5: modelos e sons de verdade no lugar dos provisórios.
- Jogar a história inteira e ajustar: duração das falas, distâncias dos gatilhos, velocidade do caseiro, onde ficam a chave e o alçapão.
- Tuning jogando: manhã e meio-dia ficam quase iguais por causa da névoa; a noite é bem escura (pode ser demais para andar); velocidade com que o relógio anda entre etapas (`hours_per_second`) e as horas de cada etapa.
- **Briga refeita (2026-11-26):** mira + círculo + letra aleatória, a pedido do usuário. Testes passam; render conferido.
- **Tempo no círculo (2026-11-26, revisto 2026-11-30):** fixo em 3 s para todos os peixes; tubarão com 1 etapa. `test_m2`, `test_pause`, `test_m4` passam.
- Tuning da briga jogando de verdade: com o tempo no círculo, um jogador simulado sem erros leva ~12 s (Tainha) a ~25 s (Garoupa, 6 puxões) com os 3 s fixos — provavelmente longo demais; reduzir puxões (`BASE_HITS`) é a alavanca mais simples. força do peixe, tamanho do círculo, `reticle_sensitivity` e subida da tensão ainda não foram sentidos por uma pessoa. Janela de mordida (0,9 s) e espera (3–9 s) também.
- A mensagem "Segure a mira no círculo e clique!" pode cobrir o círculo nos primeiros 2,5 s.
- **Briga com clique (2026-11-26):** letra trocada por clique; anel esvazia fora do círculo em vez de zerar. Testes passam; render conferido.
- Capturas ainda não são guardadas (vão para o diário no M4).
- Testar a sensação de controle no editor (velocidades, sensibilidade, intensidade do tremor e da névoa).

## Dívidas / observações
- `Island/Pier/FishingSpot` não é usado: dá para pescar de qualquer lugar de onde a boia caia na água. Decidir no M4 se a pesca deve se limitar ao píer.
- `git status` mostra `.claude/skills/*` como deletados: são symlinks rastreados que o Git no Windows não vê como iguais. Não mexido.
- Os demais modelos da história são provisórios, montados por `StoryProps`. Os sons também são provisórios (`assets/audio/`). O interior do farol não existe (a cena de entrar é tela preta). Após um final, o jogo fica na tela de fim (não volta ao menu: não há menu principal).
- Mensagens comuns ("Fisgue!", objetivo novo) podem trocar uma fala da história no HUD antes do tempo, porque o HUD tem uma linha só de mensagem.
