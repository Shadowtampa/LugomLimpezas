# Fluxo de trabalho do Lugom Limpezas

Produto em [project.md](project.md), vocabulário em [CONTEXT.md](CONTEXT.md), uso local e servidor no [README.md](README.md).

- Repositório: `Shadowtampa/LugomLimpezas`. Quadro: GitHub Project "Lugom Limpezas" (`scripts/kanban-mover.sh` tem o número).
- `alpha` é a base de todo PR e o que roda no homelab, em `http://limpezas.lugom` (só resolve dentro do tailnet). `main` está parada, reservada para uma produção futura.
- Publicar é só pelo workflow **Deploy alpha**, disparado pelo merge em `alpha`. Não publique por SSH manual.

## Pedidos ao dono

- Tudo que o dono precisa fazer leva emojis decorativos (ex.: 🙋‍♂️✨).
- São dele, nunca do agente: criar tokens, cadastrar secrets, configurar hospedagem e Zenvia, ligar automações do Project e comandos com `sudo`.
- Secret: peça um por vez no chat e entregue o comando pronto para o terminal dele, que manda o valor direto ao destino (`gh secret set NOME --repo Shadowtampa/LugomLimpezas` pede o valor sem eco). Nunca peça o valor no chat nem grave em arquivo, commit, issue ou log. Confira com `gh secret list`.

## 1. Épicos e títulos das issues

- Épico = milestone `Épico N: Nome`, com descrição que diz de que depende e quais cards disputam os mesmos arquivos.
- Issue de épico tem o título prefixado `N.M Título`: `N` é o épico, `M` a ordem de entrada nele.
- O dono abre a issue com o texto que quiser. A coordenadora põe a milestone e só acrescenta o prefixo, sem reescrever o título.

Numeração:

1. Antes de numerar, liste os títulos já usados na milestone, abertas e fechadas.
2. Use o maior `M` + 1. Número não se reaproveita nem se reordena.
3. Numere uma issue por vez, a partir de uma sessão só.
4. Prefixo de épico novo exige criar a milestone no mesmo passo.
5. Issue solta, sem épico, fica sem prefixo.

```
gh api repos/Shadowtampa/LugomLimpezas/milestones -f title="Épico N: Nome" -f description="Depende de ... Cards em paralelo: ..."
gh issue list --repo Shadowtampa/LugomLimpezas --state all --milestone "Épico N: Nome" --json number,title
gh issue edit NN --repo Shadowtampa/LugomLimpezas --milestone "Épico N: Nome" --title "N.M Título original"
```

## 2. Quadro Kanban

Toda tarefa é uma issue e toda issue é um card. Campo `Status`, nesta ordem:

| Coluna | Significa | Quem move | Issue |
|---|---|---|---|
| Backlog | Entrou no quadro, indefinida | Automação ao adicionar | Aberta |
| Pronto | Grill feito, escopo fechado, sem branch | Coordenadora | Aberta |
| Fazendo | Sessão trabalhando | Action no push de `issue-NN` | Aberta |
| PR ABERTO | PR contra `alpha` aberto, esperando merge | Action ao abrir o PR | Aberta |
| Homologação | No ar, pronta para teste | Action, depois do deploy conferido | Aberta |
| Finalizado | Aprovada pelo dono | Automação ao fechar a issue | Fechada |

- Dono aprovou: a coordenadora fecha a issue.
- Reprovou: volta para Fazendo, ajusta, novo PR, volta para Homologação.
- Nenhuma automação regride card.
- Para descartar uma issue, tire o card do quadro antes de fechar.
- Depois de mover um card, reconfira o status: as automações nativas também mexem nele.
- PR e commit nunca usam `Closes`, `Fixes` ou `Resolves #N`. Escreva `Issue: #N`.

```
scripts/kanban-mover.sh NN Pronto "Backlog"
```

## 3. Papéis e fluxo de cada issue

Dois níveis: uma sessão coordenadora e uma sessão por issue, cada uma com worktree e branch `issue-NN` próprios.

1. A coordenadora mantém o quadro, numera as issues e puxa do Backlog na ordem dos épicos.
2. Um card só começa quando todas as dependências ("Blocked by" ou a descrição do épico) estão mergeadas em `alpha`.
3. Antes do briefing, a coordenadora confere no remoto (`git fetch`, `git log`, `git ls-tree`) onde está o código de que a issue depende. Nunca de memória.
4. A sessão lê a issue e os comentários, faz o grill (perguntas até fechar escopo e definição de pronto), registra o resultado na issue e para.
5. Pergunta "posso começar a implementar?". Resposta ao grill não é autorização.
6. PR, merge e publicação só com ordem explícita do dono.
7. Relato de sessão não é prova: confira o resultado antes de dizer que terminou.

A branch nasce pelo script, porque o GitHub só liga a branch à issue na criação. O script faz checkout, então rode-o num worktree novo:

```
git fetch origin && git worktree add --detach .worktrees/issue-NN origin/alpha && cd .worktrees/issue-NN && scripts/new-issue-branch.sh NN
```

Os scripts usam `gh` e `jq`. Depois de criar o worktree, rode `npm ci` nele.

Briefing de cada sessão:

```
Trabalhe a issue <URL>. Leia a issue e todos os comentários.
Antes de perguntar: git fetch, leia o código em origin/alpha e os docs do projeto (AGENTS.md, project.md, CONTEXT.md).
Faça o grill. Pronto = escopo e definição de pronto fechados e registrados na issue.
Pare e pergunte "posso começar a implementar?". Não codifique, não abra PR e não faça merge sem ordem.
```

## 4. Lotes

Um lote é um conjunto de issues sem dependência pendente entre si, trabalhado ao mesmo tempo. O paralelo funciona porque o que as issues dividem é combinado por escrito, antes do código.

### Montar

1. Escolha cards com dependências já mergeadas.
2. Liste os arquivos prováveis de cada um e marque os cruzamentos (contrato de dados, layout, estado compartilhado, migrations).
3. Para cada cruzamento, decida a interface comum (assinatura e regras), quem cria o arquivo e a ordem de merge sugerida.
4. Card que só existe sobre o resultado de outro fica para o lote seguinte, ou nasce da branch dele (`scripts/new-issue-branch.sh NN issue-MM`).

Migrations (`server/migrations/NNN_*.sql`) são sequenciais: duas issues do mesmo lote não podem criar o mesmo número. Combine os números no lote.

### Rodar

1. Uma sessão por issue, todas com o briefing da seção 3.
2. Os grills podem correr juntos. A coordenadora cruza as respostas antes de autorizar.
3. O resultado do grill de cada issue do lote leva a seção de coordenação:

```
## Resultado do grill: escopo e definição de pronto

Base conferida: `origin/alpha` em <commit> (v<versão>).

### Escopo
### Decisões
### Premissas técnicas
### Coordenação (lote N)
- Ponto comum: `<assinatura>` em `<arquivo>`, com <regras>. Acertado com #AA e #BB.
- Quem fizer o primeiro merge cria o arquivo; os demais reaproveitam.
- Arquivos disputados: ... Quem fizer merge por último atualiza a branch.
- Muda o contrato de dados: sim/não.
### Definição de pronto
```

### Fechar

1. Um merge por vez. Cada PR define a versão (`npm version <v> --no-git-tag-version`) e acrescenta a seção `## <v> — AAAA-MM-DD` no `CHANGELOG.md`. O CI recusa PR sem versão nova ou sem essa seção.
2. Espere o "Deploy alpha" terminar antes do próximo merge.
3. As branches restantes atualizam a partir de `alpha` (nova versão também) e rodam os checks de novo: é aqui que aparecem os conflitos entre trabalhos corretos isoladamente.
4. O dono testa em Homologação; aprovadas, a coordenadora fecha.

Versão: 0.x até o dono declarar o 1.0.0. Cada card sobe o número do meio; correção sobe o último.

## Automação

- `pr-ci.yml`: no PR contra `alpha`, roda typecheck, testes, build, `version.json`, shellcheck e versão nova + CHANGELOG. Não mescle com CI vermelho: a proteção de branch pode não ser imposta.
- `kanban-fazendo.yml` e `kanban-pr-aberto.yml`: movem o card pelo nome da branch `issue-NN`.
- `deploy-alpha.yml`: no push em `alpha`, o runner self-hosted do hl (labels `self-hosted, homelab`, instalado em `~/dev/homelab/lugom/limpezas-runner`) roda `deploy/deploy.sh` no clone `~/dev/homelab/lugom/limpezas` e confere `/version.json` (versão e commit). Depois, no runner do GitHub, move os cards para Homologação e avisa no WhatsApp (Zenvia).
- O repositório é público: o runner do hl só pode aparecer em workflows de `push` em `alpha`, nunca em `pull_request`, e PR de fork exige aprovação do dono.
- O aviso nunca derruba o pipeline. Teste sem enviar: `deploy/avisar-whatsapp.sh --dry-run "texto"`. Envio de teste só com autorização do dono.
- Workflows valem a partir do arquivo presente na branch: branches antigas não ganham o comportamento novo.
- O CI roda no PR; o push em `alpha` não testa. Evite commit direto em `alpha`.

Secrets: `PROJECT_TOKEN`, `ZENVIA_API_TOKEN`, `ZENVIA_FROM`, `ZENVIA_TO`. Variável: `ALPHA_URL`.
