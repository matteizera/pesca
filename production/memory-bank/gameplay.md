# Gameplay

Última revisão: 2026-12-01

> Cada seção diz se está implementada ou planejada.

## Exploração
- **Implementado (M0):** 1ª pessoa com andar, correr e olhar com o mouse (`src/player/player.gd`; velocidades e sensibilidade são `@export`). Sem pulo.
- **Implementado (M1):** interagir (E) com o que está na mira (até 2,5 m); o HUD mostra "[E] …" e mensagens curtas.
  - Porta da cabana abre para dentro e fecha (para fechar, mire na porta aberta).
  - Cama: dorme a partir das 18:00 (antes: "Ainda não estou com sono."). Diário: "As páginas estão em branco." (M4).
  - Porta do farol: trancada por dentro (gancho da história).
- **Ilha:** o jogador começa no vilarejo a leste, perto da cabana e do poço. As trilhas da [carta ilustrada](../mapa-da-ilha.png) sobem da enseada do píer à vila e da vila ao farol a oeste. Uma terceira trilha desce até o bunker ao norte, cujo corredor sai no mar. Há uma casa abandonada acessível na vila. Cair na água leva de volta à vila.
- **Neblina:** limita a visão no mundo a 25 m de dia e volta a 15 m à noite (interpola no crepúsculo, valores em `DayCycle`). À noite, surgem de 1 a 10 espíritos em pontos livres à frente do jogador, sempre além dos 15 m (dentro da neblina), visíveis pelos pares de olhos que brilham através dela voltados para ele. Cada aparição some quando o jogador chega a 15 m ou menos ou quando perde os olhos de vista, e volta em um novo ponto à frente após 4 s se houver espaço visível. Os olhos somem ao amanhecer.

## Pesca (implementado — M2)
Lógica em `src/fishing/` (ver `architecture.md`); valores de tuning são `@export` na vara, nas espécies (`.tres`) e constantes no `reel_minigame.gd`.
1. **Mão:** no menu de pausa, **Destro** (padrão, vara à direita) ou **Canhoto** (vara espelhada à esquerda). Muda o lado da tela e o lado do tranco quando a boia está na frente.
2. **Equipar:** Q mostra/guarda a vara (só quando a linha não está na água).
2. **Lançar:** segurar o botão esquerdo carrega a força (barra no HUD); soltar lança a boia na direção da mira. A força define a distância. Se cair em terra (ou no píer), a boia volta.
3. **Espera:** a boia balança e dá tremidas falsas; apertar recolhe a linha sem penalidade. Com a linha na água o jogador não anda (pode olhar).
4. **Mordida:** o peixe e o peso dele são sorteados aqui; a boia afunda e aparece "Fisgue!". Há uma janela curta para apertar; perdeu, "Escapou.".
5. **Briga (mira + círculo + clique):** a câmera trava e o mouse passa a mover uma mira (cruz) numa área quadrada no centro da tela. Aparece um círculo. O peixe empurra a mira para longe do círculo (com vai e vem e arrancos, mais forte nas espécies fortes). Com a mira dentro, um anel laranja enche em volta do círculo até **3 s fixos (igual para todo peixe)**; fora, o anel fica apagado e **esvazia na mesma velocidade** (não zera). Com o anel cheio e a mira dentro aparece "CLIQUE"; o **clique esquerdo** conta um puxão, e o círculo muda de lugar (anel recomeça do zero). O **tubarão** da história tem só **1 etapa** (`reel_stages` em `FishSpecies`).
   - Tensão da linha: sobe com a mira fora do círculo, desce dentro; clicar fora do círculo ou antes do anel encher dá um tranco. Tensão cheia arrebenta a linha.
   - Pescou ao completar os puxões da espécie (3 a 6, pelo `stamina`). Círculos menores nas espécies fortes.
   - HUD na briga: barra de tensão (vermelho = perigo) e segmentos de puxões no topo; o ponto de mira central some.
   - **A vara curva** (plugin DeformableMesh): um pouco na mordida, e na briga de ~25° (tensão zero) a ~75° (tensão cheia), com tranco extra nos arrancos e um tremor no ritmo do peixe; volta reta suavemente depois. A curva é sempre **para o lado da boia**. Valores no grupo "Curvatura da vara" da `FishingRod`.
   - **A vara aponta para o círculo** de cada etapa (gira para a direita/esquerda e sobe/desce suavemente).
   - **Dificuldade** (menu de pausa, vale a partir da próxima fisgada): **Padrão** = regras acima; **Difícil** = em cada etapa o círculo encolhe até 45% em 6 s (volta ao tamanho cheio no círculo seguinte) e, fora dele, o anel esvazia 2× mais rápido.
   - **Tranco** a cada puxão certo: a vara é puxada para trás/cima, chega um pouco mais perto e curva muito (~+60°), voltando em ~0,5 s (rápido na ida, suave na volta). Curva total limitada a 130°. No tranco a vara **gira 45° para um lado** (e vai ~8 cm para esse lado e ~10 cm para trás): para o **lado oposto ao da boia**; com a boia **na frente** (até 8° do centro da visão), para o **lado da mão** (direita no destro, esquerda no canhoto).
   - **A boia se aproxima** a cada puxão certo, deslizando até ~90% do caminho no fim. Valores no grupo "Briga" da `FishingRod`.
6. **Captura:** mensagem com nome, peso e descrição; o sinal `fish_caught` existe, mas ainda nada guarda as capturas (diário no M4).

A boia também some na neblina em lançamentos longos. O aviso "Fisgue!" continua indicando a mordida.

Espécies: Tainha (comum, fácil), Robalo, Garoupa (forte, demorada). Não dependem de hora, lugar ou dia. O Peixe pálido foi removido (não está na história); `is_anomaly` fica para o tubarão.

## Dias (implementado — M3, refeito no M4)
Lógica em `src/game/day_cycle.gd`; etapas em `src/game/days/day_N.tres`; roteiro em `production/historia.md`.
- **Etapas:** cada dia é uma lista de etapas cumpridas em ordem (pescar N peixes, um evento da história acontecer, ou dormir). O HUD mostra "Dia N  HH:MM" e a etapa atual; ao cumprir, a próxima aparece como mensagem.
- **Relógio guiado pela história:** o tempo fica parado; cada etapa tem uma hora, e ao cumprir uma etapa o relógio anda rápido até a hora da seguinte (a luz muda junto). Pescar fora da etapa de pesca é livre e não conta.
- **Luz:** amanhece 05:00–07:00 e escurece 18:00–20:00. À noite a névoa fica mais densa e escura (azulada), a luz vira um luar fraco e o céu escurece; no crepúsculo a névoa fica avermelhada. O farol brilha mais e o facho fica bem mais visível à noite.
- **Dormir:** a cama só funciona na etapa de dormir ("Ainda não estou com sono." fora dela). A tela escurece e o jogador acorda ao lado da cama no dia seguinte, na hora da 1ª etapa, com a vara guardada.
- **Apagar:** etapas marcadas com `ends_day` (ataques do polvo) levam direto ao dia seguinte, como dormir.
- Sem desmaio por hora (o relógio não chega sozinho às 02:00).
- Depois da última etapa do Dia 7 o objetivo mostra "Fim.".
- Para testar, **F9** cumpre a etapa atual (só em build de debug); o mundo se ajusta à etapa nova.
- **Menu de pausa (Esc):** Continuar, **Opções de jogo** (volume geral, dificuldade da pesca, lado da vara), **Debug** (só em build de debug: ir para o Dia 1–7, ganhar Lanterna/Arma/Chave/Peixe, concluir objetivo), **Salvar** (dia, etapa e opções) e Sair. O jogo salvo carrega sozinho ao abrir o jogo, no começo da etapa salva. Itens dados pelo debug valem até a próxima etapa.

## História (implementado — M4, com modelos provisórios)
Roteiro: [`historia.md`](../historia.md). Lógica: `src/story/story_director.gd`.
- **Dia 1:** falas de chegada; pescar 2; perto da vila, passos atrás do jogador ("Tem alguém aí?"); dormir.
- **Dia 2:** a próxima fisgada é o **tubarão** (briga forte); ele fala e fica na água na ponta do píer; pescar 1 peixe; **[E] no tubarão** entrega o peixe; dormir.
- **Dia 3:** pegar a **lanterna** no caixote da cabana (**F** liga/desliga); pescar 2; às 21:00 o **farol apaga**, aparecem **espíritos vingativos** (modelo `espirito_maligno`) no caminho (a 10 m vão até o jogador e, a ~2 m, somem em fade out com um som de `assets/audio/spirits/`, em ordem fixa: 1º risada, 2º grito, 3º risada maligna, 4º e 5º repetem); **[E] na porta do farol**: tela preta, passos, o farol volta, susto do polvo e o jogador acorda no Dia 4.
- **Dia 4:** a próxima fisgada é o tubarão de novo (fala da arma); perto da casa abandonada (porta fechada até aqui) a porta **abre sozinha** rangendo; **[E] na mesa**: arma com uma bala e a carta; dormir.
- Nas aparições no píer e ao receber o peixe, o tubarão abre a boca, sustenta a abertura e fecha.
- **Dia 5:** **[E] no alçapão** do bunker (trancado); pegar a **chave** na passarela do mar → susto do polvo; o tubarão é consumido no lugar do jogador; a lanterna se perde; acorda no Dia 6.
- **Dia 6:** **[E] no alçapão** desce para o **labirinto** (escuro); a lanterna está logo no começo; no fim, o **antigo caseiro** com o polvo na cabeça: perto dele a **mira liga**, ele anda devagar até o jogador e o **clique esquerdo atira** (uma bala). Acertar o polvo → acorda no Dia 7. Errar (ou deixar ele chegar perto) → **final ruim** (texto na tela).
- **Dia 7:** perto do píer o **barco** chega (buzina), o caseiro embarca; **[E] no barco** entrega a carta → **final bom** (texto na tela).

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
| Pausa (menu: Continuar, Opções de jogo, Debug, Salvar, Sair; Esc numa subpágina volta) | Esc |
| Lanterna (depois de pegar) | F |
| Cumprir etapa atual (debug) | F9 |

## Áudio ambiente
- Vento (`wind.wav`) toca em loop: volume cheio até ~8 m da costa e some até ~70 m (ver `beach_wind.gd`).
- `static.wav` toca em loop o tempo todo como fundo (-12 dB, `ambient_loop.gd`).
- Opções de jogo têm um segundo slider, "Volume do ambiente", que controla vento e static pelo barramento `Ambiente` (salvo no `save.cfg`).
- Dia 3, farol apagado: `terror/whisperingleaves.wav` toca em loop de fundo e, a cada 8–20 s, um som sorteado de `assets/audio/terror/` (sussurros). Tudo some em 1 s ao entrar no farol.
- `wood-thrush.mp3` (pássaros) toca de dia, mais forte quanto mais longe da praia (15 m mudo → 70 m cheio, `forest_birds.gd`); some à noite.
- Dia 6: `bunker_ambience.wav` toca com fade dentro do bunker e no labirinto embaixo dele (`bunker_ambience.gd`).
