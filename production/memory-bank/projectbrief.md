# Project Brief — Pesca e compania

Última revisão: 2026-11-26

## Visão
- Jogo de **pesca em primeira pessoa**, **horror**, com **visual PSX** (baixa resolução, vértices tremendo, texturas sem filtro, névoa densa).
- O jogador começa numa **ilha pequena** com uma **cabana** e um **farol**.
- Progressão por **história guiada**: os dias e os peixes fisgados fazem a narrativa avançar (o mistério do farol e do mar ao redor).
- A pesca é o centro: **lançar (carregando força) + esperar a mordida + minigame de tensão da linha**.

## Pilares
1. **Pescar é bom de jogar** mesmo sem a história.
2. **Medo que vem devagar**: dias calmos, noites e o farol cada vez mais estranhos.
3. **Estética PSX consistente** em tudo (modelos, texturas, UI, áudio).

## Escopo — primeiro marco: vertical slice
Um trecho curto e completo do jogo:
- Ilha com cabana, farol e píer; mar ao redor; névoa.
- Movimento em 1ª pessoa e interação com objetos.
- Pesca completa no píer, com 3 a 5 espécies (pelo menos uma "errada").
- Ciclo dia/noite; dormir na cabana avança o dia.
- 2 ou 3 dias de história com 1 ou 2 eventos de horror ligados ao farol.
- Diário com as espécies e as notas da história.

Fora do slice: barco, outras ilhas, economia, save avançado, opções completas.

## Marcos
| # | Marco | Entrega |
|---|-------|---------|
| M0 | Base técnica | `main.tscn`, controlador FPS, Input Map, pipeline PSX (baixa resolução + shader de vértice/afim + dither) |
| M1 | Ilha greybox | Terreno, cabana, farol, píer, água e névoa, com blocos simples, para testar escala e caminhos |
| M2 | Pesca | Vara, lançamento com força, boia, mordida, minigame de tensão, captura; espécies como `Resource` |
| M3 | Dias | Hora do dia, iluminação dia/noite, dormir para avançar, objetivo do dia |
| M4 | Horror e história | Diário, eventos roteirizados no farol, áudio ambiente, a espécie "errada" |
| M5 | Acabamento do slice | Arte PSX final da ilha, HUD mínimo, menu de pausa, save simples por dia |

Cada marco deve terminar jogável e validado em headless (`tech.md`).

## Em aberto
- Enredo: o que há no farol, quem é o jogador, como termina o slice.
- Se a câmera mostra o corpo/mãos do jogador ou só a vara.
