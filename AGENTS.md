# AGENTS.md — autoridade normativa

`AGENTS.md` é a fonte normativa do repositório para agentes e pessoas, qualquer que seja a IA
(Codex, Claude ou outra). Leia-o antes de analisar ou alterar documentação, processos, scripts
ou acionamentos. Existe **uma só fonte para cada regra**: `CLAUDE.md`, a skill e o `README.md`
apontam para cá e não repetem regras.

## Autoridade documental

- `AGENTS.md` contém as regras compartilhadas.
- `README.md` explica o uso para colaboradores; `docs/` detalha política de evidências e auditoria.
- Checkpoints (`08-retomada.md`) registram estado transitório e **não provam** que o estado
  ainda é atual. Confirme antes de agir.
- Documentação histórica é registro da época, não norma.

## Estrutura

- `acionamentos/AAAA-MM-DD_<topico>_<jira>/`: um acionamento por pasta, sem subpastas de estado.
  O índice `acionamentos/INDEX.md` é gerado; não o edite.
- `base-conhecimento/`: conhecimento permanente, reutilizável e **sanitizado**, promovido por PR
  após o acionamento, conforme `docs/promocao-base-conhecimento.md`. O CI reprova ID de conta de
  12 dígitos e frontmatter inválido na base. Acionamentos, auditorias e scripts funcionam sem ela.
- `templates/`, `scripts/`: o processo. Altere-os só dentro do escopo autorizado.
- `auditorias/`: observação e recomendações (`docs/uso-auditoria.md`).
- `relatorios/`: saída gerada por `scripts/gerar-relatorios.ps1`; não é versionada.
- `docs/`, `.claude/skills/`, `.github/`, `.githooks/`.

## Acionamentos

Criação: `scripts/criar-acionamento.ps1 -Topico <topico> -Jira <CHAVE-123>`. O modelo novo
(`modelo: 2`) tem 11 arquivos:

```text
01-problema.md  02-contexto.md  03-evidencias.md  04-analise.md  05-correcao-sugerida.md
06-validacao.md  07-retrospectiva.md  08-retomada.md  09-relatorio-inicio-fim.html
10-relatorio-custos.html  11-relatorio-gerencial.html
anexos/evidencias/  anexos/aprovacao/  anexos/trabalho/
```

- Acionamentos importados de outro processo podem usar `modelo: 1` (01–07 obrigatórios; o restante é
  opcional). Só viram `modelo: 2` ao serem reabertos.
- O frontmatter do `01-problema.md` é a fonte de metadados (Jira, situação, IA, custo, aprovações,
  retenção). Não duplique esses dados em outros arquivos.
- O 08 é atualizado a cada etapa relevante. O `09-relatorio-inicio-fim.html` é **obrigatório em todo acionamento, com ou sem
  atuação** (inclusive investigação sem mudança): registra o que foi recebido (Jira ou problema), o que foi analisado e o que
  foi feito, seja pelo DevOps/Infra ou pelo time de DEV. Preencha ao abrir (título, resumo e problema), atualize a cada etapa
  relevante e complete ao encerrar (início × final, causa, correção, validação e conclusão). Remova a seção sem conteúdo
  confiável em vez de deixar "não identificado". O validador avisa quando o 09 continua em branco dois dias depois da abertura
  e reprova o encerramento com o 09 em branco (casos encerrados a partir de 2026-12-01; antes disso é só aviso); o checklist de
  sexta lista os casos alterados com o 09 em branco. O `10` e o `11` só precisam de conteúdo quando houver custo (`custo`
  diferente de `nao`).
- Nomes de arquivo dentro do acionamento são sempre em minúsculas.
- Numeração dos arquivos: `01` a `11` são **reservados** aos arquivos canônicos acima e aparecem uma vez cada.
  Documentos extras (análises, relatórios adicionais, históricos) usam `12` ou mais, em sequência e sem repetir
  o prefixo, por exemplo `12-diagnostico.md` e `13-plano-de-rollback.md`. O validador reprova o descumprimento.
- Relatórios HTML extras (espelhos de checkpoints e diários, relatórios consolidados) ficam em `relatorios/`, na raiz
  do acionamento, em um só nível, e o Markdown correspondente fica em `anexos/evidencias/`. A raiz do acionamento
  guarda só os arquivos canônicos e os extras numerados. A pasta `relatorios/` é criada sob demanda e não precisa de prefixo numérico.

### Identificação da IA

Toda IA que atuar se identifica: acrescenta-se em `ia:` no frontmatter do `01-problema.md` e
registra uma linha no **Registro de IA** do `08-retomada.md` (data, ferramenta, modelo, escopo,
arquivos). Isso vale também para uma IA diferente de Codex e Claude. A análise (`04-analise.md`)
pode ser feita ou revisada por pessoa ou IA; quem revisar registra em "Revisões".

### Jira

- A task é a unidade de trabalho (`-Jira`). A IA preenche `01` e `02` a partir da issue,
  **sanitizando** o texto antes de gravar.
- Escrever no Jira (comentário, link de PR) exige aprovação humana, registrada no `08`.
- Se um acionamento reunir várias ações, a decisão entre tasks vinculadas ou a mesma task é de
  IA e pessoa em conjunto; registre a decisão no `08` e use `jira_relacionados`.
- Nenhum token do Jira é gravado no repositório.

### Custos e aprovações

Os papéis e o limite de US$ 25 são o padrão do kit. Para mudá-los, ajuste `$papeis` e `$limiteCustoDevopsUsd` em
`scripts/validate-acionamentos.ps1`, os templates `05` e `11` e esta seção.

- `custo` no frontmatter: `nao`, `sim`, `a-definir`, `reducao` ou `nao-avaliado` (só casos antigos).
  `reducao` é para o acionamento que **diminui** um custo recorrente (remover, desligar ou redimensionar recurso) sem
  criar nem ampliar recurso cobrado: exige o `10` e o `11` com a economia, mas não aprovação de gasto.
- Se a solução criar, ampliar ou contratar recurso cobrado (AWS, Azure, Google), preencha o
  `10-relatorio-custos.html` e o `11-relatorio-gerencial.html`.
- A aprovação acontece **antes** de criar o recurso. Há dois caminhos, conforme o custo recorrente mensal estimado do
  acionamento inteiro (soma de todos os recursos, em US$):
  - **Até US$ 25 por mês: o DevOps responsável autoriza.** Registre `aprovacoes: [devops]`, o valor em
    `custo_mensal_usd` no frontmatter do `01-problema.md` e, no `08-retomada.md`, a linha
    `Autorização de custo (DevOps): <nome>, <data>, US$ <valor>/mês`. Não exige arquivo em `anexos/aprovacao/`. O
    validador reprova `custo_mensal_usd` acima de 25.
  - **Acima de US$ 25 por mês: Tech Leader ou CEO** (ou Gerente de Tecnologia). O operador humano guarda o comprovante em `anexos/aprovacao/` como
    `aprovacao-ceo`, `aprovacao-techleader` ou `aprovacao-gerente-ti` (`.png`, `.jpg`, `.jpeg` ou `.pdf`; e-mail vai
    exportado em PDF ou como print) e registra o papel em `aprovacoes`.
  - Se o custo crescer e passar de US$ 25 por mês, a autorização do DevOps deixa de valer: peça a aprovação formal.
- A IA nunca cria recurso que gere custo sem essa aprovação registrada.

### Monitoramento

Acompanhamento por 30 dias ou mais usa o bloco **Monitoramento** do `08-retomada.md` e
`monitoramento: sim`. O alerta leva só um ponteiro (chave Jira e nome da checagem), nunca dados
do ambiente. Um acionamento com monitoramento ativo não é encerrado sem decisão humana.

### Consulta antes de corrigir

Antes de propor qualquer correção, a IA ou a pessoa procura se o problema já foi tratado:

1. Busque na `base-conhecimento/` e nos casos em `acionamentos/` pela mensagem de erro, pelo serviço e pela tecnologia
   (por exemplo, `git grep -il "502" -- base-conhecimento acionamentos`). Leia só o que a busca apontar.
2. Registre em **Casos parecidos**, no `04-analise.md`, os termos buscados e o que foi encontrado, mesmo que seja "nada parecido".
3. Se houver solução anterior, ela é uma **hipótese**: confirme que a causa é a mesma e que a solução ainda vale antes de
   propô-la no `05`, com o link de origem. Dê preferência a notas `current` e revisadas.
4. Se a solução antiga mudou ou não funcionou, proponha atualizar a nota existente, em vez de criar outra.

O validador avisa quando a seção fica em branco em caso encerrado ou aberto há dois dias ou mais.

## Ciclo de vida e encerramento

O ciclo é controlado por pessoas. `situacao` vale `aberto`, `encerrado` ou `descartado`.
Estados internos (`IN_PROGRESS`, `BLOCKED`, `PARTIAL`, `AGUARDANDO_VALIDACAO`,
`HUMAN_ACTION_REQUIRED`) ficam no `08` e no `09` e não criam pastas.

`HUMAN_ACTION_REQUIRED` diz, no topo do `08`, se o caso depende de uma pessoa. `NONE` só vale quando o próximo passo
não depende de ninguém e a seção `## Decisões humanas pendentes` não tem item em aberto. Caso contrário, escreva em uma
linha o que se espera e de quem (decisão, aprovação, revisão de PR, ação manual). A seção lista só o que está em aberto:
decisão tomada sai da lista ou fica riscada (`~~item~~`) ou começando por `Decidido`. Em caso aberto, o validador avisa
quando o campo está `NONE` e a lista tem item em aberto.

Encerrar exige decisão humana registrada no `08` (`ENCERRAMENTO_APROVADO: SIM`), `FINAL_STATUS`
no `09` (`RESOLVED`, `PARTIAL_WITH_FOLLOWUPS`, `COMPLETED_WITH_DEFERRED_ITEMS`, `SUPERSEDED` ou
`NO_ACTION_REQUIRED`) e `data_encerramento`. Depois:

1. `scripts/encerrar-acionamento.ps1 -Caso <pasta>` (simulação) lista o que está fora da allowlist.
2. Com `-Confirmar`, move esses arquivos para a quarentena (`quarentena-acionamentos`, fora do
   repositório) e registra a contagem no `08`.
3. `scripts/limpar-quarentena.ps1` só exclui depois de 30 dias e com confirmação humana.

Para reabrir um caso (inclusive promover um `modelo: 1` ao `modelo: 2`), use
`scripts/reabrir-acionamento.ps1 -Caso <pasta> -Jira <CHAVE-123> -Motivo <texto>`; com `-WhatIf` ele só
mostra o plano. A reabertura é registrada no `08`.

Casos com `retencao: estendida` exigem decisão humana e motivo no `08` antes de qualquer limpeza.
Não mova nem exclua acionamentos automaticamente. `scripts/sincronizar-acionamentos.ps1`
regenera o `INDEX.md` e prepara o PR; nunca faz push em `main`.

## Cadência semanal de documentação

Os acionamentos são documentados continuamente na branch local do ciclo semanal e publicados em lote,
para evitar um PR por acionamento:

1. Na segunda-feira, crie uma branch baseada em `main` para a semana e abra um draft PR com um registro
   documental real já revisado. O PR precisa de conteúdo enviado ao GitHub para existir; não crie
   arquivo artificial só para abrir o PR. Se ainda não houver registro na segunda, crie a branch e abra
   o draft PR quando o primeiro registro real estiver pronto.
2. Durante a semana, registre e atualize os acionamentos nessa branch. Não faça push de cada atualização
   rotineira; mantenha os arquivos locais até a revisão semanal.
3. Na sexta-feira, revise o conjunto, sanitize as evidências, execute os validadores, atualize o
   `acionamentos/INDEX.md` e envie as alterações ao mesmo PR. Então marque-o pronto para revisão.
4. Se a semana terminar sem acionamentos nem alterações úteis, não abra PR vazio. Feche o ciclo sem
   publicação.
5. Uma necessidade operacional ou de segurança que não possa aguardar a sexta-feira pode ser publicada
   fora do ciclo, em PR próprio, com o escopo e a urgência registrados.

O draft PR de segunda-feira contém somente o registro inicial já revisado. As atualizações locais da
semana só ficam visíveis no GitHub depois do push de sexta-feira. Não envie evidências sem revisão humana.

**Checklist de sexta-feira.** `scripts/fechamento-semanal.ps1` localiza o worktree da branch semanal e gera o checklist
do passo 3: casos alterados, validadores, sanitização e sincronização em simulação, numeração dos arquivos e `ia:` sem
linha no Registro de IA do `08`. É somente leitura. Com `-Detectar`, informa se há trabalho em andamento no worktree
(arquivos não commitados e, com `-ComOrca`, sessões ativas do Orca; código 3). Nesse caso, quem roda o fechamento, pessoa ou bot,
pergunta antes de seguir e, sem resposta, não executa. Aplicar a sanitização, o `INDEX.md`, o commit, o push e marcar
o PR como pronto continuam sendo ações humanas.

**Onde commitar.** Registros e atualizações de acionamentos (`acionamentos/`) vão como commits na branch
semanal em vigor (`docs/atualizacao-semanal-AAAA-wNN`, sempre em minúsculas), um commit por caso e com caminhos explícitos.
Não crie uma branch nova por acionamento. Antes de commitar, confira `git branch --show-current`. Mudança de
script, template, CI ou do processo, e a promoção à `base-conhecimento`, não entram na branch semanal: cada
uma tem PR próprio a partir de `main`.

## Evidências e allowlist

Vão para o repositório apenas: `.md` e `.html` na raiz do acionamento; `.html` em `relatorios/` (um nível);
`.md`, `.png`, `.jpg`, `.jpeg` e `.pdf` em `anexos/evidencias/` (até 3 níveis); `.png`, `.jpg`, `.jpeg` e
`.pdf` em `anexos/aprovacao/`. Todo o resto (json, scripts, logs, dumps, clones, `node_modules`) fica em
`anexos/trabalho/`, que o Git ignora, e sai ao encerrar. Pastas cujo nome contenha `worktree`,
`clone`, `checkout` ou `node_modules` nunca entram. Detalhes em `docs/politica-evidencias.md`.

## Segurança

Não armazene passwords, access keys, valores de secret, PATs, tokens, cookies, private keys ou
registration tokens. Podem ser registrados nomes de secrets, URL do Jira, ARNs, IDs, roles,
policies, branches, PRs e runs, desde que não revelem valor sensível.

- Casos reais só entram em uma cópia **privada** deste repositório. Assuma que todos com acesso leem tudo.
- ID de chave de acesso AWS (`AKIA`/`ASIA`) é sempre mascarado como `AKIA…<4 últimos>`.
- Aprovações: guarde print ou PDF com aprovador, data e escopo, sem cabeçalhos completos de e-mail.
- Dados pessoais de clientes ou usuários não entram.
- Imagens e PDFs só entram depois de revisão humana.
- A `base-conhecimento/` mascara IDs de conta (`<account-id-N>`); a promoção de um caso a ela
  sanitiza o conteúdo. A promoção nunca é automática: a IA pode propor e redigir, mas a decisão e a
  revisão do PR são humanas.
- Se um segredo vazar: **revogue a credencial primeiro**; só então limpe o histórico.
- Comandos AWS, Kubernetes, Terraform ou de infraestrutura exigem escopo explícito. Não execute
  mutações de cloud ou deploy sem autorização e validação humana.

Detectores: `scripts/validate-repository-hygiene.ps1` (hook `pre-push` e CI) e, como segunda camada no CI,
o `gitleaks` (config em `.gitleaks.toml`, baseline em `.gitleaksignore`). O secret scanning pago do GitHub não está
habilitado. Se o `gitleaks` apontar algo: **trate como segredo real até provar o contrário** (revogue a credencial e
mascare o valor). Só depois de verificar que é falso positivo, acrescente o fingerprint ao `.gitleaksignore` com um
comentário explicando; nunca amplie as regras do `.gitleaks.toml` para esconder um achado.

Workflows: toda action de terceiros fica fixada por SHA de commit, com a versão em comentário
(`uses: owner/repo@<sha> # v1.2.3`); a higiene reprova `@v4` e similares. O Dependabot
(`.github/dependabot.yml`) propõe as atualizações por PR. O binário do `gitleaks` é fixado por versão e SHA-256 no próprio
workflow e é atualizado à mão.

## Fluxo de trabalho e aprovação humana

Comece em leitura: entenda o objetivo, consulte as fontes, registre evidências e identifique
limites antes de propor escrita. Explique o escopo do diff antes de alterar arquivos. Escritas,
mudanças técnicas e ações de ciclo de vida exigem autorização humana explícita, salvo quando já
autorizadas no escopo da tarefa atual.

Se o worktree estiver sujo, inspecione e preserve; não tente limpá-lo. Antes de editar, confira
branch, status e diff. Crie branch antes de alterar arquivos; a base é `main` (não existe
`develop`). Não altere branches remotas sem autorização.

## Git e staging

Inspeção permitida: `git status`, `git diff`, `git log`, `git show`, `git blame`, `git ls-files`,
`git worktree list`, `git rev-parse`.

Faça staging só dos caminhos revisados, por exemplo `git add caminho/arquivo1 caminho/arquivo2`.
**Não use** `git add .` nem `git add -A`. Revise o diff staged antes do commit. Commits atômicos,
no formato `type(scope): mensagem` com `feature`, `fix`, `refactor`, `docs`, `ci` ou `infra`.
Push, PR, merge e deploy dependem de autorização explícita. Mudanças só entram em `main` por PR
com o check `Validate repository governance` verde.

Revisão: `.github/CODEOWNERS` define os donos (quem estiver ali precisa ter acesso de escrita ao repositório).
A definição do ruleset de `main` está versionada em `.github/rulesets/main-governance.json` (revisão de 1 pessoa, dos donos,
com o último push aprovado por outra pessoa); aplicá-la é ação humana. Uma IA nunca aprova nem mergeia o próprio PR.

Não execute `git reset`, `git clean`, `git restore`, `git checkout` ou `git switch` para descartar
estado preexistente sem autorização explícita.

## Scripts

`criar-acionamento`, `validate-acionamentos`, `validate-repository-hygiene`,
`sanitizar-evidencias`, `encerrar-acionamento`, `reabrir-acionamento`, `limpar-quarentena`, `sincronizar-acionamentos`,
`gerar-relatorios`, `ultimo-dia-util`, `fechamento-semanal`, `instalar-hooks`, `doctor` e `tests/smoke`. Todos funcionam a partir de
qualquer pasta. Os que alteram arquivos têm modo de simulação ou `-WhatIf`. Rode
`scripts/tests/smoke.ps1` depois de mudar qualquer script.
