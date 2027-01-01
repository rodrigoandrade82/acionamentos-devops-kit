# Manual de uso

Este manual mostra como usar o kit no dia a dia de DevOps e SRE: do chamado que chega até o aprendizado que evita o
próximo. As regras completas estão no [`AGENTS.md`](../AGENTS.md).

**Conteúdo:** [Quando usar](#1-quando-usar) · [Preparação](#2-preparação) · [Um incidente, passo a passo](#3-um-incidente-passo-a-passo) ·
[Outros tipos de trabalho](#4-outros-tipos-de-trabalho) · [Trabalho com IA](#5-trabalho-com-ia) · [Rotina da equipe](#6-rotina-da-equipe) ·
[Como medir o resultado](#7-como-medir-o-resultado) · [Problemas comuns](#8-problemas-comuns)

## 1. Quando usar

O kit complementa as ferramentas que a equipe já tem. O alerta continua no monitoramento e a tarefa continua no Jira;
aqui ficam a investigação, as decisões e as provas.

| Situação | Abrir acionamento? |
|---|---|
| Incidente em produção | Sim. Durante a crise, anote só horários e ações; complete depois |
| Investigação que passa de uma hora ou muda de mãos | Sim |
| Mudança com risco, custo ou aprovação | Sim |
| Redução de custo | Sim, com `-Custo reducao` |
| Pedido simples e repetido, já coberto por um runbook | Não. A tarefa no Jira basta |
| Revisão ampla, sem problema definido | Não. Use uma [auditoria](uso-auditoria.md) |

## 2. Preparação

Faça uma vez por equipe:

1. Crie um repositório **privado** e envie para ele uma cópia do kit. Casos reais nunca vão para um repositório público.
2. Ajuste `.github/CODEOWNERS`, os papéis de aprovação e o limite de custo.
3. Defina `DEVOPS_JIRA_BASE_URL` para que o link da tarefa seja montado sozinho.

Cada pessoa, na própria máquina:

```powershell
./scripts/doctor.ps1            # confere os pré-requisitos
./scripts/instalar-hooks.ps1    # verifica segredos e estrutura antes de cada push
```

Os casos `DEMO-*` servem de referência. Quando não precisar mais deles, apague as pastas, remova os links no `README.md`
e na `base-conhecimento/`, e gere o índice de novo.

Vai usar na sua empresa? Entre em contato para combinar o licenciamento: veja [Licença e contato](../README.md#licença-e-contato).

## 3. Um incidente, passo a passo

Exemplo: a API de pagamentos passou a responder com erro.

### Abrir

```powershell
./scripts/criar-acionamento.ps1 -Topico "api-pagamentos" -Jira "OPS-101" -Categoria incidente -Ambiente prd `
    -AcionadoPor "Nome de quem pediu" -Responsavel "Seu nome" -Ia claude -Custo nao
```

O comando cria `acionamentos/AAAA-MM-DD_api-pagamentos_ops-101/` com os 11 arquivos.

### Registrar durante a crise

Use só o `08-retomada.md`: horário, o que foi feito e o próximo passo. Primeiro restaure o serviço; a documentação
completa vem depois.

### Investigar

| Arquivo | Pergunta que ele responde |
|---|---|
| `01-problema.md` | O que aconteceu e qual foi o impacto? |
| `02-contexto.md` | Que sistemas estão envolvidos? |
| `03-evidencias.md` | O que os dados mostram? |
| `04-analise.md` | Qual é a causa e o que foi descartado? |

Logs e dumps completos ficam em `anexos/trabalho/`, que o Git ignora. No `03`, coloque só o trecho que prova o ponto.
Separe fato de hipótese: a causa só é confirmada quando há evidência.

### Corrigir e validar

Descreva a mudança, o risco e o rollback no `05-correcao-sugerida.md` **antes** de executar. Depois, registre no
`06-validacao.md` a mesma medida antes e depois, por exemplo a taxa de erro.

Se a solução criar gasto, pare e obtenha a aprovação primeiro. As regras estão em "Custos e aprovações", no `AGENTS.md`.

### Encerrar

1. Escreva a causa, os aprendizados e as pendências, com dono e prazo, no `07-retrospectiva.md`. Marque se o caso vai para a base de conhecimento.
2. Complete o `09-relatorio-inicio-fim.html` e defina o `FINAL_STATUS`, por exemplo `RESOLVED`.
3. No `08-retomada.md`, registre quem aprovou e mude para `ENCERRAMENTO_APROVADO: SIM`.
4. No topo do `01-problema.md`, preencha `situacao: encerrado` e `data_encerramento`.
5. Confira e limpe os anexos de trabalho:

```powershell
$caso = "AAAA-MM-DD_api-pagamentos_ops-101"
./scripts/validate-acionamentos.ps1 -CasePath "acionamentos/$caso"
./scripts/sanitizar-evidencias.ps1 -Path "acionamentos/$caso"     # simulação; -Aplicar grava
./scripts/encerrar-acionamento.ps1 -Caso $caso                      # simulação; -Confirmar move os anexos
./scripts/sincronizar-acionamentos.ps1 -Aplicar                     # atualiza o índice
```

Os anexos de trabalho vão para uma quarentena fora do repositório; nada é apagado nessa etapa.

## 4. Outros tipos de trabalho

| Trabalho | Categoria | Onde concentrar o esforço |
|---|---|---|
| Investigação sem mudança | `investigacao` | Hipóteses descartadas no `04`. "Não era isso" também é resultado |
| Mudança planejada | `mudanca` ou `migracao` | Rollback no `05` e critérios de aceite no `06`, antes da janela |
| Redução de custo | `finops` | Valor antes e depois no `10`, resumo para a gestão no `11` |
| Falha de pipeline | `pipeline` | Link da execução e erro exato no `03` |

**Passagem de turno:** quem sai atualiza "Estado atual", "Próximo passo exato" e `HUMAN_ACTION_REQUIRED` no `08`. Quem entra
começa por ele e confirma se o estado ainda é aquele antes de agir.

## 5. Trabalho com IA

Abra a ferramenta na pasta do repositório: o `CLAUDE.md` e o `AGENTS.md` trazem as regras. Exemplos de pedidos:

- "Leia o `08-retomada.md` do OPS-101 e diga onde o caso parou e o que falta confirmar."
- "Com base no `03`, liste hipóteses para a causa e a evidência que confirmaria ou descartaria cada uma."
- "Antes de sugerir a correção, procure casos parecidos na base e nos acionamentos e preencha o `04`."
- "Revise o `05`: o rollback cobre todas as mudanças propostas?"
- "Prepare o encerramento do OPS-101 e aponte o que falta. Não encerre."

A IA acelera a leitura e a escrita; a responsabilidade continua com a pessoa:

- Remova segredos e dados pessoais **antes** de enviar logs à ferramenta e siga a política da sua empresa.
- Confira causa, comandos e números. A IA pode errar com segurança.
- Mudança em ambiente, gasto e encerramento dependem de aprovação humana.

## 6. Rotina da equipe

| Frequência | O que fazer |
|---|---|
| A cada etapa | Atualizar o `08-retomada.md` |
| Segunda-feira | Criar a branch `docs/atualizacao-semanal-AAAA-wNN` |
| Sexta-feira | Rodar `./scripts/fechamento-semanal.ps1`, resolver as pendências e abrir ou atualizar o PR |
| Fim do mês | Gerar o [relatório mensal](relatorio-mensal.md) e revisar os casos parados |
| Quando um problema se repete | Promover o aprendizado à [base de conhecimento](promocao-base-conhecimento.md) |

## 7. Como medir o resultado

Anote os números de hoje antes de começar e compare após dois ou três meses:

- tempo entre abertura e encerramento;
- problemas que voltaram a acontecer;
- casos resolvidos com ajuda da base de conhecimento;
- pendências da retrospectiva concluídas no prazo;
- economia registrada nos casos com `custo: reducao`.

O relatório mensal ajuda com abertos, encerrados e casos com custo. Os demais números precisam de conferência manual.
Use-os para melhorar o processo, não para comparar pessoas.

## 8. Problemas comuns

| Sintoma | O que fazer |
|---|---|
| O script pede uma versão mais nova do PowerShell | Use `pwsh` (versão 7 ou mais nova), não o `powershell.exe` |
| "O acionamento precisa estar com situacao: encerrado" | Conclua a etapa [Encerrar](#encerrar) antes de limpar os anexos |
| "09 em branco" | Preencha o relatório `09`, mesmo em investigação sem mudança |
| O push foi bloqueado por possível segredo | Se o valor for real, **revogue a credencial primeiro**; depois mascare |
| "nenhum worktree com a branch docs/atualizacao-semanal-..." | Crie a branch da semana ou informe `-Worktree` |
| Preencher 11 arquivos parece demais | Em casos simples, uma linha por seção basta. O `10` e o `11` só pedem conteúdo quando há custo |
