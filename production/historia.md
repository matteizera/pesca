# História — Pesca e compania

Última revisão: 2026-11-30

> Roteiro do vertical slice (M4). Texto do usuário organizado por dia, com o que cada dia pede de sistemas. Itens marcados **(sugestão)** são propostas para preencher lacunas e podem ser descartados.

## Premissa
O jogador foi contratado para cuidar do farol de uma ilha isolada, no lugar do antigo caseiro, que **sumiu sem deixar rastros**.
- A ilha tem um **poço de água** e **peixe à vontade** para comer (só ambientação, sem fome/sede).
- **Uma vez por semana** passa um barco com suprimentos e uma **carta da família**.
- Na ilha há uma **vila abandonada**, o **farol** e um **bunker** (ver `mapa-da-ilha.png`).
- **A ameaça:** um **espírito maligno** que habita a ilha, na forma de um **polvo**, e **consome** quem trabalhou ali. O antigo caseiro está possuído por ele.
- **O tubarão:** era um **funcionário da ilha**. Assumiu a forma de tubarão para **não ser consumido** pelo espírito. Quer ser libertado e ajuda o jogador.

## Regras de ritmo
- **O tempo só avança cumprindo os objetivos do roteiro** (confirmado): o relógio não corre sozinho; cada objetivo cumprido leva o dia para a próxima etapa (ex.: tarde → noite → dormir). Pescar continua livre em todos os dias, mas não faz o dia andar.
- Não há espécie "errada" na história: o **Peixe pálido sai do jogo**. O único peixe anormal é o tubarão.

## Linha do tempo

### Dia 1 — Chegada e passos
- **(sugestão)** Abre com o barco deixando o jogador no píer: entrega a primeira carta da família e explica a rotina (farol à noite, barco toda semana). Serve de tutorial (andar, interagir, pescar).
- Rotina normal: pescar, conhecer a ilha.
- **Evento:** ao passar pela vila abandonada, o jogador **ouve passos**, mas não vê ninguém.

### Dia 2 — O tubarão
- O jogador vai pescar e fisga um **tubarão possuído** (captura roteirizada).
- O tubarão **fala**:
  - o jogador teve sorte, porque ele é "o mais tranquilo que poderia ter aparecido"; é para tomar cuidado;
  - ele já foi **funcionário da ilha** e virou tubarão para fugir do **espírito maligno**;
  - quer **ser libertado**;
  - no **bunker** há **segredos muito bem escondidos**.
- Ele pede **um peixe como pagamento** pelas informações. Objetivo: pescar 1 peixe e entregar a ele.
- Depois disso, nada mais acontece no dia.

### Dia 3 — O farol apaga
- O jogador pega uma **lanterna** (sugestão: na cabana, antes de anoitecer).
- À noite **o farol apaga**. Objetivo: religar o farol.
- No caminho: **vultos** na névoa e **gritos**.
- Dentro do farol: **algo andando** (som), sem nada à vista.
- O jogador liga o farol; ao se virar para sair, o **polvo** pula na cara dele. Tela preta: ele cai e **acorda em casa** no dia seguinte.

### Dia 4 — A arma
- O jogador vai pescar e **o tubarão volta**: diz que numa das casas da vila há **uma arma escondida** e que vai ajudar, mesmo sendo arriscado para ele.
- Na vila, **uma porta se abre sozinha**. Dentro: **a arma com uma bala** e a carta *"Me encontre no bunker e seja livre..."*, escrita pelo **espírito, como isca**.

### Dia 5 — O bunker por cima
- O jogador explora o bunker com a lanterna e encontra uma **porta para baixo, trancada**.
- Explorando, acha a **chave**, e o **polvo ataca de surpresa** (sem chance de usar a arma). O jogador **perde a lanterna**.
- **O tubarão salva o jogador sendo consumido no lugar dele.** O jogador **acorda em casa**.

### Dia 6 — O fundo do bunker
- Com a chave, o jogador desce e **reencontra a lanterna** no caminho.
- **Labirinto de túneis** escuros.
- No fim, o **antigo caseiro possuído**, com o polvo na cabeça. Só aqui a arma pode ser usada: **um tiro**.
  - **Acertou o polvo:** o espírito maligno morre, o caseiro é salvo e **o tubarão é libertado** junto com os outros que tinham sido consumidos. Segue para o Dia 7.
  - **Errou:** o jogador também é possuído. **Final ruim:** o barco chega à ilha trazendo **outra pessoa** contratada para o farol.

### Dia 7 — O barco (final bom)
- **O barco volta.** O **caseiro vai embora** nele. O jogador manda uma carta para a família dizendo que **está tudo bem com o trabalho**. Fim.

## O que cada dia pede de sistemas
| Necessidade | Onde | Observação |
|-------------|------|------------|
| Tempo guiado por objetivos | Todos | **Feito:** `DayCycle` por etapas |
| Objetivos/eventos por dia | Dias 1–7 | **Feito:** etapas em `src/game/days/day_N.tres`; eventos no `StoryDirector` |
| Gatilhos por área | Dias 1, 3, 4, 6, 7 | **Feito** (distância no `StoryDirector`) |
| Áudio ambiente e pontual | Todos | **Pontual feito** (sons provisórios); falta ambiente |
| Diálogo na tela | Dias 1, 2, 4, 7 | **Feito** (falas em sequência no HUD) |
| Captura roteirizada | Dias 2, 4 | **Feito** |
| Carregar/entregar peixe | Dia 2 | **Feito** (pescar cumpre a etapa; [E] no tubarão entrega) |
| Farol liga/desliga | Dia 3 | **Feito** (sem interior: tela preta) |
| Vultos | Dia 3 | **Feito** (somem perto, com grito) |
| Ataque do polvo + acordar em casa | Dias 3, 5 | **Feito** |
| Vila abandonada e casas | Dias 1, 4 | **Feito** |
| Itens: lanterna, arma, chave | Dias 3–6 | **Feito** |
| Bunker (andar de cima + labirinto) | Dias 5, 6 | **Feito** (labirinto gerado por código) |
| Tiro único | Dia 6 | **Feito** (mira livre, um clique, o caseiro se aproxima) |
| Finais | Dias 6, 7 | **Feito** (final como texto na tela) |
| Diário | Todos | Cartas, notas do dia e espécies (Tab) |
| Tirar o Peixe pálido | — | **Feito** |

