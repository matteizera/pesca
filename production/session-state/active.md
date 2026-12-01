# Sessão ativa

Atualizado: 2026-12-01

## Estado
- Visão e marcos M0–M5 definidos (`projectbrief.md`).
- **M0 concluído:** cena principal, jogador FPS, Input Map, visual PSX.
- **M1 concluído:** ilha greybox (cabana, farol, píer, água), interação com E, respawn da água.
- **M2 concluído:** pesca completa em `src/fishing/` (vara, boia, linha, 3 espécies; Peixe pálido removido).
- Briga refeita a pedido: mouse arrasta a mira até um círculo contra a força do peixe (`reel_minigame.gd`). Dentro do círculo um anel enche até 3 s fixos (tubarão: 1 etapa só) (fora, esvazia na mesma velocidade e a tensão sobe); cheio, o clique esquerdo conta um puxão.
- A vara curva na briga via plugin DeformableMesh (`addons/deformablemesh`, com correção local de vazamento), sempre para o lado da boia; aponta para o círculo de cada etapa; a cada puxão certo dá um tranco para trás curvando muito, e a boia se aproxima.
- Menu de pausa no Esc (`src/ui/pause_menu.*`): Continuar, Opções de jogo (volume, dificuldade, lado da vara), Debug (dia, itens, concluir objetivo), Salvar (`SaveGame`, carrega ao abrir) e Sair. Dificuldade da pesca: Padrão e Difícil (círculo encolhe por etapa, anel drena 2× fora) e mão da vara: Destro/Canhoto (espelha a vara). No tranco a vara gira 45° para o lado oposto ao da boia (boia na frente → lado da mão) e sobe.
- **M3 concluído:** `src/game/day_cycle.gd` — dia/noite, farol à noite, dormir, relógio e objetivo no HUD.
- **M4 começou:** dias por etapas — 7 dias do roteiro em `src/game/days/day_N.tres` (`StoryDay`), relógio só anda cumprindo etapas, eventos via `DayCycle.complete_event(id)`, F9 (debug) cumpre a etapa.
- Testes `tests/test_m0.gd`, `test_m1.gd`, `test_m2.gd`, `test_m3.gd`, `test_m4.gd`, `test_pause.gd`.
- Ilha jogável refeita a partir de `production/mapa-da-ilha.png`, com trilhas caminháveis, vila, farol, píer e saída marítima no bunker. Casas ampliadas e redistribuídas no largo, ambientadas com o `PSX Mega Pack`. Ver `gameplay.md`.
- Texturas de paredes e assoalhos das casas estabilizadas para a câmera em primeira pessoa. Ver `architecture.md`.
- Enredo do slice (7 dias, dois finais) fechado em `production/historia.md`.
- **Eventos da história feitos:** `src/story/` (`StoryDirector`, `StoryProps`, `Maze`) roda os 7 dias no mundo, com final bom e ruim. `tests/test_m4.gd` passa.
- Tubarão low-poly em `src/story/shark/tubarao.tscn`, com o clipe `mordida` nas aparições dos Dias 2 e 4 e na entrega do peixe. Prévia em `production/tubarao-mordida.gif`.
- Polvo low-poly do desenho em `src/story/octopus/polvo.tscn`, usado nos sustos dos Dias 3 e 5 e no confronto do Dia 6.
- Antigo caseiro PSX do desenho em `src/story/caretaker/antigo_caseiro.tscn`, usado no confronto do Dia 6.
- Espírito maligno em `src/story/caretaker/espirito_maligno.tscn`, variante visual do caseiro pronta para instanciar. Áudios “help me” e “RUNNN” registrados em `progress.md`.
- Nada commitado.

## Próximos passos
- Usuário jogar a nova briga e ajustar a sensação (força do peixe, tamanho do círculo, sensibilidade da mira).
- Usuário jogar a história inteira e ajustar falas, gatilhos e o confronto do Dia 6.
- M4: diário (Tab) e áudio ambiente. M5: substituir os demais modelos e sons provisórios.
- Usuário jogar e ajustar horas das etapas e a velocidade do relógio entre elas.
