# Gameplay

Última revisão: 2026-11-26

> Cada seção diz se está implementada ou planejada.

## Exploração
- **Implementado (M0):** 1ª pessoa com andar, correr e olhar com o mouse (`src/player/player.gd`; velocidades e sensibilidade são `@export`). Sem pulo.
- **Implementado (M1):** interagir (E) com o que está na mira (até 2,5 m); o HUD mostra "[E] …" e mensagens curtas.
  - Porta da cabana abre para dentro e fecha (para fechar, mire na porta aberta).
  - Cama: dorme a partir das 18:00 (antes: "Ainda não estou com sono."). Diário: "As páginas estão em branco." (M4).
  - Porta do farol: trancada por dentro (gancho da história).
- **Ilha (greybox, M1):** cabana a oeste do spawn, farol a nordeste com facho girando, píer ao sul com o ponto de pesca na ponta. Bordas são penhascos; cair na água leva de volta ao spawn.
- **Mapa conceitual da ilha:** [carta ilustrada](../mapa-da-ilha.png) com o vilarejo ligando o píer, o farol e a entrada do bunker à beira-mar. As distâncias indicam o comprimento dos percursos, com o sentido da subida ou descida indicado pelas setas.

## Pesca (implementado — M2)
Lógica em `src/fishing/` (ver `architecture.md`); valores de tuning são `@export` na vara, nas espécies (`.tres`) e constantes no `reel_minigame.gd`.
1. **Mão:** no menu de pausa, **Destro** (padrão, vara à direita) ou **Canhoto** (vara espelhada à esquerda). Muda o lado da tela e o lado do tranco quando a boia está na frente.
2. **Equipar:** Q mostra/guarda a vara (só quando a linha não está na água).
2. **Lançar:** segurar o botão esquerdo carrega a força (barra no HUD); soltar lança a boia na direção da mira. A força define a distância. Se cair em terra (ou no píer), a boia volta.
3. **Espera:** a boia balança e dá tremidas falsas; apertar recolhe a linha sem penalidade. Com a linha na água o jogador não anda (pode olhar).
4. **Mordida:** o peixe e o peso dele são sorteados aqui; a boia afunda e aparece "Fisgue!". Há uma janela curta para apertar; perdeu, "Escapou.".
5. **Briga (mira + círculo + clique):** a câmera trava e o mouse passa a mover uma mira (cruz) numa área quadrada no centro da tela. Aparece um círculo. O peixe empurra a mira para longe do círculo (com vai e vem e arrancos, mais forte nas espécies fortes). Com a mira dentro, um anel laranja enche em volta do círculo até **3 s + 0,3 s por kg do peixe**; fora, o anel fica apagado e **esvazia na mesma velocidade** (não zera). Com o anel cheio e a mira dentro aparece "CLIQUE"; o **clique esquerdo** conta um puxão, e o círculo muda de lugar (anel recomeça do zero).
   - Tensão da linha: sobe com a mira fora do círculo, desce dentro; clicar fora do círculo ou antes do anel encher dá um tranco. Tensão cheia arrebenta a linha.
   - Pescou ao completar os puxões da espécie (3 a 6, pelo `stamina`). Círculos menores nas espécies fortes.
   - HUD na briga: barra de tensão (vermelho = perigo) e segmentos de puxões no topo; o ponto de mira central some.
   - **A vara curva** (plugin DeformableMesh): um pouco na mordida, e na briga de ~25° (tensão zero) a ~75° (tensão cheia), com tranco extra nos arrancos e um tremor no ritmo do peixe; volta reta suavemente depois. A curva é sempre **para o lado da boia**. Valores no grupo "Curvatura da vara" da `FishingRod`.
   - **A vara aponta para o círculo** de cada etapa (gira para a direita/esquerda e sobe/desce suavemente).
   - **Dificuldade** (menu de pausa, vale a partir da próxima fisgada): **Padrão** = regras acima; **Difícil** = em cada etapa o círculo encolhe até 45% em 6 s (volta ao tamanho cheio no círculo seguinte) e, fora dele, o anel esvazia 2× mais rápido.
   - **Tranco** a cada puxão certo: a vara é puxada para trás/cima, chega um pouco mais perto e curva muito (~+60°), voltando em ~0,5 s (rápido na ida, suave na volta). Curva total limitada a 130°. No tranco a vara **gira 45° para um lado** (e vai ~8 cm para esse lado e ~10 cm para trás): para o **lado oposto ao da boia**; com a boia **na frente** (até 8° do centro da visão), para o **lado da mão** (direita no destro, esquerda no canhoto).
   - **A boia se aproxima** a cada puxão certo, deslizando até ~90% do caminho no fim. Valores no grupo "Briga" da `FishingRod`.
6. **Captura:** mensagem com nome, peso e descrição; o sinal `fish_caught` existe, mas ainda nada guarda as capturas (diário no M4).

Espécies: Tainha (comum, fácil), Robalo, Garoupa (forte, demorada), **Peixe pálido** (rara, "errada", `is_anomaly`). Ainda não dependem de hora, lugar ou dia.

## Dias (implementado — M3)
Lógica em `src/game/day_cycle.gd`; valores são `@export` no nó `DayCycle` do `main.tscn`.
- **Relógio:** começa às 06:00; 1 hora do jogo = 30 s reais (06:00 → 02:00 ≈ 10 min). Para no menu de pausa. HUD no canto superior esquerdo: "Dia N  HH:MM" e o objetivo.
- **Luz:** amanhece 05:00–07:00 e escurece 18:00–20:00. À noite a névoa fica mais densa e escura (azulada), a luz vira um luar fraco e o céu escurece; no crepúsculo a névoa fica avermelhada. O farol brilha mais e o facho fica bem mais visível à noite.
- **Dormir:** a cama só deixa dormir a partir das 18:00. A tela escurece, fica preta um instante e o jogador acorda às 06:00 do dia seguinte ao lado da cama, com a vara guardada.
- **Desmaio:** acordado até 02:00, o jogador desmaia ("Você desmaiou de cansaço.") e acorda do mesmo jeito.
- **Objetivo do dia** (provisório até o enredo do M4): Dia 1 "Pesque 2 peixes"; Dia 2 "Pesque 3 peixes"; Dia 3 "Pesque algo depois que escurecer" (capturas antes das 19:00 não contam). Cumprido → mensagem "Objetivo cumprido. Durma quando anoitecer." Dormir sem cumprir mantém o mesmo objetivo e o progresso. Depois do último: "Sem objetivo por enquanto."
- Mensagens que chegam juntas (ex.: captura + objetivo cumprido) aparecem uma por linha.

## História (planejado — M4)
- Eventos de horror roteirizados por dia, ligados ao farol e às espécies "erradas"; objetivos de verdade no lugar dos provisórios.

## Controles
Todas as ações existem no Input Map (`project.godot`). Só Diário (Tab) ainda não faz nada.

| Ação | Teclado/mouse |
|------|---------------|
| Mover | WASD |
| Olhar | Mouse |
| Correr | Shift |
| Interagir | E |
| Lançar / puxar linha | Botão esquerdo (segurar) |
| Guardar/equipar vara | Q |
| Diário | Tab |
| Pausa (menu: dificuldade da pesca, mão da vara, Continuar) | Esc |
