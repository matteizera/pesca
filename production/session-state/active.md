# Sessão ativa

Atualizado: 2026-11-26

## Estado
- Visão e marcos M0–M5 definidos (`projectbrief.md`).
- **M0 concluído:** cena principal, jogador FPS, Input Map, visual PSX.
- **M1 concluído:** ilha greybox (cabana, farol, píer, água), interação com E, respawn da água.
- **M2 concluído:** pesca completa em `src/fishing/` (vara, boia, linha, 4 espécies incluindo o "Peixe pálido").
- Briga refeita a pedido: mouse arrasta a mira até um círculo contra a força do peixe (`reel_minigame.gd`). Dentro do círculo um anel enche até 3 s + 0,3 s/kg (fora, esvazia na mesma velocidade e a tensão sobe); cheio, o clique esquerdo conta um puxão.
- A vara curva na briga via plugin DeformableMesh (`addons/deformablemesh`, com correção local de vazamento), sempre para o lado da boia; aponta para o círculo de cada etapa; a cada puxão certo dá um tranco para trás curvando muito, e a boia se aproxima.
- Menu de pausa no Esc com dificuldade da pesca: Padrão e Difícil (círculo encolhe por etapa, anel drena 2× fora) e mão da vara: Destro/Canhoto (espelha a vara). No tranco a vara gira 45° para o lado oposto ao da boia (boia na frente → lado da mão) e sobe.
- **M3 concluído:** `src/game/day_cycle.gd` — relógio, dia/noite, farol à noite, dormir/desmaiar, objetivos provisórios (`src/game/days/`), relógio e objetivo no HUD.
- Testes `tests/test_m0.gd`, `test_m1.gd`, `test_m2.gd`, `test_m3.gd`, `test_pause.gd` passam.
- Usuário adicionou o `PSX Mega Pack` (modelos GLB) e um lampião na ilha.
- Mapa conceitual da ilha ilustrado em `production/mapa-da-ilha.png`, com marcos e percursos registrados em `gameplay.md`.
- Nada commitado.

## Próximos passos
- Usuário jogar a nova briga e ajustar a sensação (força do peixe, tamanho do círculo, sensibilidade da mira).
- M4: horror e história (diário, eventos no farol, áudio, objetivos de verdade) — precisa do enredo.
- Usuário jogar um dia inteiro e ajustar luz da noite e duração do dia.
- Definir o enredo do slice.
