# Fluxo de trabalho do Lugom Limpezas

Produto em [project.md](project.md), vocabulário em [CONTEXT.md](CONTEXT.md), uso local e servidor no [README.md](README.md).

- Repositório: `Shadowtampa/LugomLimpezas`. Quadro: Plane, projeto `LIMP` em https://plane.lugom.dev/lugom/ (só na tailnet). Configuração em `.comboio.yml`.
- **Card** = item do Plane (`LIMP-12`). O card vive só no Plane; o GitHub fica com código, PR e CI (a aba Issues está desligada). Issues antigas do GitHub (#1 a #47) são histórico.
- `alpha` é a base de todo PR e o que roda no homelab, em `http://limpezas.lugom` (só resolve dentro do tailnet). `main` está parada, reservada para uma produção futura.
- Modo deste projeto: laboratório (a coluna Aprovado não é usada).
- Publicar é só pelo workflow **Deploy alpha**, disparado pelo merge em `alpha`. Não publique por SSH manual.

## Pedidos ao dono

- Tudo que o dono precisa fazer leva emojis decorativos (ex.: 🙋‍♂️✨).
- São dele, nunca do agente: criar tokens, cadastrar secrets, configurar hospedagem, runner e Zenvia, ligar automações do quadro e comandos com `sudo`.
- Secret: peça um por vez no chat e entregue o comando pronto para o terminal dele, que manda o valor direto ao destino (`gh secret set NOME --repo Shadowtampa/LugomLimpezas` pede o valor sem eco). Nunca peça o valor no chat nem grave em arquivo, commit, card ou log. Confira com `gh secret list`.

## 1. Épicos e títulos dos cards

- Épico = **módulo** no Plane ou **milestone** no GitHub, chamado `Épico N: Nome`, com descrição que diz de que depende e quais cards disputam os mesmos arquivos.
- Card de épico tem o título prefixado `N.M Título`: `N` é o épico, `M` a ordem de entrada nele.
- O dono abre o card com o texto que quiser. A coordenadora põe o card no épico e só acrescenta o prefixo, sem reescrever o título.

Numeração:

1. Antes de numerar, liste os títulos já usados no épico, abertos e fechados.
2. Use o maior `M` + 1. Número não se reaproveita nem se reordena.
3. Numere um card por vez, a partir de uma sessão só.
4. Prefixo de épico novo exige criar o módulo (ou milestone) no mesmo passo.
5. Card solto, sem épico, fica sem prefixo.

Módulos e cards pela interface do Plane ou pela API (`https://plane.lugom.dev/api/v1/workspaces/lugom/projects/<id do LIMP>/modules/` e `.../modules/<id>/module-issues/`, header `X-API-Key`).

## 2. Quadro Kanban

Toda tarefa é um card. Os estados, nesta ordem, são iguais em todo projeto:

| Coluna | Significa | Quem move |
|---|---|---|
| Backlog | Entrou no quadro, indefinida | Padrão ao criar |
| Pronto | Grill feito, escopo fechado, sem branch | Coordenadora |
| Fazendo | Sessão trabalhando | Action no push da branch do card |
| PR ABERTO | PR contra `alpha` aberto, esperando merge | Action ao abrir o PR (liga o PR ao card) |
| Homologação | No ar, pronta para teste | Action, depois do deploy conferido |
| Aprovado | Modo cliente: testada e aprovada, esperando publicação. Laboratório: não usa | Coordenadora |
| Finalizado | Laboratório: aprovada. Cliente: em produção | Coordenadora (laboratório) ou deploy de produção |
| Descartado | Não vai ser feita (só no Plane) | Coordenadora |

- Dono aprovou: a coordenadora move para Finalizado.
- Reprovou: volta para Fazendo, ajusta, novo PR, volta para Homologação.
- Nenhuma automação regride card.
- Descartar: mova para Descartado.
- PR e commit citam o card: `Plane: LIMP-12`. Nunca `Closes`, `Fixes` ou `Resolves #N`.

```
scripts/kanban-mover.sh LIMP-12 Pronto "Backlog"
scripts/kanban-mover.sh --status LIMP-12
scripts/kanban-mover.sh --comentar LIMP-12 "texto"
```

## 3. Papéis e fluxo de cada card

Dois níveis: uma sessão coordenadora e uma sessão por card, cada uma com worktree e branch próprios. Branch do card: `limp-12` (identificador em minúsculas).

1. A coordenadora mantém o quadro, numera os cards e puxa do Backlog na ordem dos épicos.
2. Um card só começa quando todas as dependências ("Blocked by" ou a descrição do épico) estão mergeadas em `alpha`.
3. Antes do briefing, a coordenadora confere no remoto (`git fetch`, `git log`, `git ls-tree`) onde está o código de que o card depende. Nunca de memória.
4. A sessão lê o card e os comentários, faz o grill (perguntas até fechar escopo e definição de pronto), registra o resultado no card (comentário) e para.
5. Pergunta "posso começar a implementar?". Resposta ao grill não é autorização.
6. PR, merge e publicação só com ordem explícita do dono.
7. Relato de sessão não é prova: confira o resultado antes de dizer que terminou.

A branch nasce pelo script: ele confere o card, cria a branch a partir de `alpha`, publica e faz checkout. Rode-o num worktree novo:

```
git fetch origin && git worktree add --detach .worktrees/limp-12 origin/alpha && cd .worktrees/limp-12 && scripts/new-issue-branch.sh LIMP-12
```

Os scripts usam `gh`, `jq` e `curl`, e `PLANE_API_KEY` no ambiente (fora da tailnet o Plane não responde). Depois de criar o worktree, rode `npm ci` nele.

Briefing de cada sessão:

```
Trabalhe o card <URL>. Leia o card e todos os comentários.
Antes de perguntar: git fetch, leia o código em origin/alpha e os docs do projeto (AGENTS.md, project.md, CONTEXT.md).
Faça o grill. Pronto = escopo e definição de pronto fechados e registrados no card.
Pare e pergunte "posso começar a implementar?". Não codifique, não abra PR e não faça merge sem ordem.
```

## 4. Lotes

Um lote é um conjunto de cards sem dependência pendente entre si, trabalhado ao mesmo tempo. O paralelo funciona porque o que os cards dividem é combinado por escrito, antes do código.

### Montar

1. Escolha cards com dependências já mergeadas.
2. Liste os arquivos prováveis de cada um e marque os cruzamentos (contrato de dados, layout, estado compartilhado, migrations).
3. Para cada cruzamento, decida a interface comum (assinatura e regras), quem cria o arquivo e a ordem de merge sugerida.
4. Card que só existe sobre o resultado de outro fica para o lote seguinte, ou nasce da branch dele (`scripts/new-issue-branch.sh LIMP-12 limp-11`).

Migrations (`server/migrations/NNN_*.sql`) são sequenciais: dois cards do mesmo lote não podem criar o mesmo número. Combine os números no lote.

### Rodar

1. Uma sessão por card, todas com o briefing da seção 3.
2. Os grills podem correr juntos. A coordenadora cruza as respostas antes de autorizar.
3. O resultado do grill de cada card do lote leva a seção de coordenação:

```
## Resultado do grill: escopo e definição de pronto

Base conferida: `origin/alpha` em <commit> (v<versão>).

### Escopo
### Decisões
### Premissas técnicas
### Coordenação (lote N)
- Ponto comum: `<assinatura>` em `<arquivo>`, com <regras>. Acertado com LIMP-AA e LIMP-BB.
- Quem fizer o primeiro merge cria o arquivo; os demais reaproveitam.
- Arquivos disputados: ... Quem fizer merge por último atualiza a branch.
- Muda o contrato de dados: sim/não.
### Definição de pronto
```

### Fechar

1. Um merge por vez. Cada PR define a versão (`npm version <v> --no-git-tag-version`) e acrescenta a seção `## <v> — AAAA-MM-DD` no `CHANGELOG.md`. O CI recusa PR sem versão nova ou sem essa seção.
2. Espere o "Deploy alpha" terminar antes do próximo merge.
3. As branches restantes atualizam a partir de `alpha` (nova versão também) e rodam os checks de novo: é aqui que aparecem os conflitos entre trabalhos corretos isoladamente.
4. O dono testa em Homologação; aprovadas, a coordenadora move para Finalizado.

Versão: 0.x até o dono declarar o 1.0.0. Cada card sobe o número do meio; correção sobe o último.

## Automação

- `pr-ci.yml`: no PR contra `alpha`, roda typecheck, testes, build, `version.json`, shellcheck e versão nova + CHANGELOG. Não mescle com CI vermelho: a proteção de branch pode não ser imposta.
- `kanban-fazendo.yml` e `kanban-pr-aberto.yml`: movem o card pelo nome da branch; ao abrir o PR, ligam o PR ao card e comentam.
- Jobs de quadro rodam no runner da variável `KANBAN_RUNNER` (padrão: runner do GitHub). Plane só na rede de casa/tailnet: `KANBAN_RUNNER` = `["self-hosted","homelab"]`.
- `deploy-alpha.yml`: no push em `alpha`, o runner self-hosted do hl (labels `self-hosted, homelab`, instalado em `~/dev/homelab/lugom/limpezas-runner`) roda `deploy/deploy.sh` no clone `~/dev/homelab/lugom/limpezas` e confere `/version.json` (versão e commit). Depois, também no hl (`KANBAN_RUNNER`), move os cards para Homologação, comenta a versão e avisa no WhatsApp (Zenvia).
- O repositório é público: PR de fork nunca chega ao runner self-hosted. `kanban-pr-aberto.yml` só roda para branch do próprio repositório e usa os scripts de `alpha`, nunca os do PR; a trava de `pr-producao.yml` só roda depois de confirmar que o PR vem da `alpha` do próprio repositório. Não ponha código do PR no runner self-hosted. PR de fork exige aprovação do dono.
- O aviso nunca derruba o pipeline. Teste sem enviar: `deploy/avisar-whatsapp.sh --dry-run "texto"`. Envio de teste só com autorização do dono.
- Workflows valem a partir do arquivo presente na branch: branches antigas não ganham o comportamento novo.
- O CI roda no PR; o push em `alpha` não testa. Evite commit direto em `alpha`.

Secrets: `PLANE_API_KEY` (usuário bot `comboio` do Plane), `ZENVIA_API_TOKEN`, `ZENVIA_FROM`, `ZENVIA_TO`. Variáveis: `KANBAN_RUNNER` = `["self-hosted","homelab"]`, `ALPHA_URL`.
