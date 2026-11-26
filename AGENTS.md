# Godot 4.7 Game Project

## Stack & Arquitetura
- **Engine:** Godot 4.7.2 (GDScript tipado estaticamente sempre que possível).
- **Estrutura de Pastas:** Tudo em `src/`, organizado por funcionalidade (`src/player/`, `src/enemies/`, `src/combat/`, `src/world/`, `src/ui/`, `src/game/`). Valores de design em `src/data/*_tuning.gd` + `.tres`. Testes/validadores em `tests/`.
- **Controle de Versão:** Git. Nunca faça commits sem autorização explícita.


## Fluxo de Trabalho
- **Simplicidade:** Resolva o problema da forma mais direta possível, sem criar abstrações desnecessárias.
- **Memory Bank:**
  - Início de sessão: leia `production/session-state/active.md`. Leia os arquivos de `production/memory-bank/` (`projectbrief`, `gameplay`, `architecture`, `tech`, `decisions`, `progress`) só quando a tarefa tocar o tema.
  - **Sempre que algo mudar ou for adicionado** (sistema, cena, script, tuning, controle, decisão, bug, build, estrutura de pastas), atualize no mesmo passo o(s) arquivo(s) do memory bank afetado(s) — não deixe para o fim da sessão:
	- comportamento/controles → `gameplay.md`; scripts, cenas, padrões, árvore do `main.tscn` → `architecture.md`; ferramentas, comandos, testes, build → `tech.md`; escolha com um "porquê" → `decisions.md` (com data); o que passou a funcionar, quebrou ou virou dívida → `progress.md`; mudança de visão/escopo → `projectbrief.md`.
	- Atualize a linha "Última revisão" do arquivo alterado.
  - Fim de sessão (ou quando eu disser "atualize a memória"): reescreva `active.md` (máx. ~30 linhas) e confira se os outros arquivos refletem tudo o que mudou.
  - Ao terminar uma tarefa, diga em uma linha quais arquivos do memory bank foram atualizados.
  - Não duplique informação: o memory bank aponta para arquivos, não copia código nem valores de tuning.

## Executável local do Godot
- Use Godot 4.7.2 para executar e validar este projeto.
- Editor: `C:\Users\Lucas\Desktop\Godot 4.7.2\Godot_v4.7.2-stable_win64.exe`.
- Console/headless: `C:\Users\Lucas\Desktop\Godot 4.7.2\Godot_v4.7.2-stable_win64_console.exe`.
