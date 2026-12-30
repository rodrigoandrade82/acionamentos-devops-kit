# Relatório mensal de acionamentos

Todo mês, no **último dia útil**, o repositório gera um relatório dos acionamentos do mês para a gerência. Ele sai como uma
**Issue do GitHub atribuída** a quem estiver configurado, e o GitHub avisa essa pessoa por e-mail. O HTML completo fica
como artefato do workflow por 90 dias.

## O que o relatório traz

Um resumo do mês e três tabelas:

| Seção | Critério |
|---|---|
| **Encerrados no mês** | `situacao: encerrado` ou `descartado` com `data_encerramento` no mês |
| **Abertos no mês** | `data_abertura` no mês e sem encerramento no mês (a coluna **Situação** mostra se já constam como encerrados) |
| **Em andamento (abertos em meses anteriores)** | `situacao: aberto` com `data_abertura` em mês anterior |

Ao final, uma quarta seção, **Promoção à base-conhecimento pendente**, lista os acionamentos do **modelo 2** já `encerrado`
em que o `07-retrospectiva.md` não tem a decisão (Sim ou Não) sobre a `base-conhecimento`, ou marca Sim e o `08-retomada.md`
não registra `Promovido à base`. Ela considera todos os encerrados, não só os do mês, para a pendência não sumir quando o mês
virar, e ignora os importados (modelo 1), que não têm essa decisão. O resumo do mês traz a contagem. A decisão e o PR de promoção
continuam humanos (`docs/promocao-base-conhecimento.md`); o relatório só deixa a pendência visível.

Colunas de cada tabela: acionamento (link para a pasta), **situação**, **Jira** (link quando há `jira_url`), **solicitante** (`acionado_por`),
**responsável**, categoria, ambiente e **resumo** (primeiro parágrafo de `## Resumo` do `01-problema.md`). O resumo do mês
mostra os totais de abertos e encerrados, as categorias, os acionamentos com custo e quantos estão sem task do Jira.

O relatório é **derivado** do frontmatter e do resumo de cada acionamento; não substitui os documentos do caso.

## Como chega por e-mail

1. O workflow `.github/workflows/relatorio-mensal.yml` cria (ou atualiza) a Issue `Relatório mensal de acionamentos AAAA-MM`, com a label
   `relatorio-mensal`, atribuída a quem estiver em `RELATORIO_RESPONSAVEIS`.
2. O GitHub envia a notificação por e-mail para **quem está atribuído**, no endereço de notificação da conta dele.
   Para receber no e-mail corporativo, confira em GitHub > Settings > Notifications: o endereço padrão de notificação ou o
   roteamento por organização deve apontar para o e-mail desejado.
3. **Trocar o destinatário:** em Settings > Secrets and variables > Actions > **Variables**, crie ou edite `RELATORIO_RESPONSAVEIS`
   com os logins do GitHub separados por vírgula (por exemplo `pessoa-a,pessoa-b`). Sem a variável, o
   **agendamento não roda**; na execução manual, a Issue é atribuída ao dono do repositório. Quem não deve ser atribuído pode assinar (Subscribe) a label `relatorio-mensal`.

Se um dia for preciso enviar para um endereço que não é de uma conta do GitHub, dá para acrescentar um passo SMTP ao workflow
(exige servidor SMTP, usuário e senha guardados como secrets do repositório, com apoio de quem administra o e-mail).

## Quando roda

- **Agendado:** às 18h (horário de Brasília) nos dias 25 a 31 de cada mês; o passo "Definir mês" só segue se hoje for o
  último dia útil (segunda a sexta). **Feriados não são tratados**: se o último dia útil real for antes por causa de um feriado,
  gere manualmente.
- **Manual:** Actions > *Relatório mensal* > *Run workflow*, com o mês no formato `AAAA-MM` (em branco = mês atual). Rodar de novo
  para o mesmo mês **atualiza** a Issue existente, sem duplicar.

## Gerar à mão (sem o workflow)

```powershell
.\scripts\gerar-relatorios.ps1 -Mes 2026-11 -RepoUrl https://github.com/sua-org/acionamentos
```

Gera em `relatorios/` (não versionada) o `relatorio-2026-11.html`, o `relatorio-2026-11.md` (o corpo da Issue) e o
`relatorio-consolidado.html`. Abra o HTML ou cole o Markdown onde precisar e envie por e-mail. Para saber se uma data é o último
dia útil: `.\scripts\ultimo-dia-util.ps1 -Data 2026-11-30`.

## O que melhora a qualidade do relatório

- Preencha **`acionado_por`**, **`jira`** e **`jira_url`** no `01-problema.md` (o `criar-acionamento.ps1` aceita `-AcionadoPor`, `-Jira`
  e `-JiraUrl`, ou a variável `DEVOPS_JIRA_BASE_URL`) e escreva um bom parágrafo em **`## Resumo`**.
- Registre **`data_encerramento`** ao encerrar; sem ela o acionamento nunca aparece em "Encerrados no mês".
- Casos importados no `modelo: 1` podem não ter solicitante, Jira nem data de encerramento. Eles aparecem no mês de abertura (com "—"
  nessas colunas) e passam a ter os dados quando forem reabertos com `scripts/reabrir-acionamento.ps1`.
