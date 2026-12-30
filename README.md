# acionamentos-devops-kit

Kit para registrar, investigar e encerrar acionamentos de DevOps, SRE e Infra direto no Git: uma pasta por caso,
modelo fixo de 11 arquivos, validação automática e regras claras para quem trabalha com IA.

> Os casos deste repositório (`DEMO-*`) são **fictícios**. Ele é um modelo: para registrar casos reais, use uma
> cópia **privada**.

## Por que usar

- **Nada se perde.** Problema, evidências, análise, correção e validação ficam no mesmo lugar, com histórico.
- **Dá para retomar.** O `08-retomada.md` diz onde o caso parou e qual é o próximo passo.
- **Custo só com aprovação.** O validador reprova o caso com gasto novo sem autorização registrada.
- **Menos risco de vazar segredo.** Há verificação local (hook `pre-push`) e no CI, com `gitleaks` como segunda camada.
- **IA com limites.** O `AGENTS.md` define o que Claude, Codex ou outra ferramenta pode fazer; decisões são humanas.

## Início rápido

Você precisa de Git e PowerShell 7 ou mais novo (`pwsh`), no Windows, Linux ou macOS.

```powershell
git clone <url-da-sua-copia-privada>
cd <pasta-do-repositorio>
./scripts/doctor.ps1            # confere os pré-requisitos, sem alterar nada
./scripts/instalar-hooks.ps1    # liga a verificação antes do push

./scripts/criar-acionamento.ps1 -Topico "loja-web" -Jira "OPS-101" -Categoria incidente -Ambiente prd `
    -AcionadoPor "Nome de quem pediu" -Responsavel "Seu nome" -Ia claude -Custo nao
./scripts/validate-acionamentos.ps1
```

A chave segue o formato do Jira (`ABC-123`), mas nenhum script acessa o Jira. Para montar o link sozinho, defina
`DEVOPS_JIRA_BASE_URL`, por exemplo `https://sua-org.atlassian.net`.

## Exemplos

| Caso | O que mostra |
|---|---|
| [Erro 502 na loja](acionamentos/2026-12-07_loja-web_demo-1/01-problema.md) | Incidente encerrado, com aprendizado promovido à [base de conhecimento](base-conhecimento/09-Troubleshooting/01-erro-502-keep-alive.md) |
| [Volumes sem uso](acionamentos/2026-12-14_volumes-sem-uso_demo-2/01-problema.md) | Redução de custo em andamento, à espera de uma decisão humana |

## Como um caso anda

1. **Abrir:** `criar-acionamento.ps1` gera os 11 arquivos.
2. **Entender:** `01-problema`, `02-contexto` e `03-evidencias`.
3. **Analisar e propor:** `04-analise` e `05-correcao-sugerida`. Se houver custo, `10` e `11`.
4. **Validar:** `06-validacao`.
5. **Aprender:** `07-retrospectiva` e, se valer para outros casos, a `base-conhecimento/`.
6. **Encerrar:** decisão de uma pessoa, registrada no `08-retomada`. O `09` conta o caso do início ao fim.

## Estrutura

| Pasta | Conteúdo |
|---|---|
| `acionamentos/` | Um caso por pasta e o `INDEX.md`, gerado por script |
| `base-conhecimento/` | O que serve para outros casos, já sanitizado |
| `templates/` | Modelos dos arquivos |
| `scripts/` | Automação e validação |
| `docs/` | Evidências, promoção à base, auditoria e relatório mensal |
| `auditorias/`, `relatorios/` | Revisões e relatórios gerados |

## Scripts

| Script | Para que serve |
|---|---|
| `criar-acionamento` | Abre um caso |
| `validate-acionamentos` | Confere estrutura, metadados, custo e encerramento |
| `validate-repository-hygiene` | Procura segredos, arquivos proibidos e links quebrados |
| `sanitizar-evidencias` | Mascara valores sensíveis (simulação por padrão) |
| `encerrar-acionamento`, `limpar-quarentena` | Tiram os anexos de trabalho do caso encerrado |
| `reabrir-acionamento` | Reabre um caso |
| `sincronizar-acionamentos` | Atualiza o `INDEX.md` |
| `gerar-relatorios`, `ultimo-dia-util` | Relatório mensal |
| `fechamento-semanal` | Checklist da semana; use `-SemOrca` se você não usa o Orca |
| `doctor`, `instalar-hooks`, `tests/smoke` | Ambiente e testes |

## Adapte à sua equipe

- **Donos:** troque o usuário em `.github/CODEOWNERS`.
- **Custos:** os papéis e o limite de US$ 25 por mês ficam em `scripts/validate-acionamentos.ps1`.
- **Relatório mensal:** só é agendado se a variável `RELATORIO_RESPONSAVEIS` existir no GitHub Actions.
- **Regras:** o `AGENTS.md` é a fonte única, para pessoas e IAs.

## Licença e uso comercial

O código é aberto para leitura, estudo, testes e uso não comercial, sob a
[PolyForm Noncommercial 1.0.0](LICENSE). Ela não permite vender o kit nem usá-lo na operação de uma empresa.

**Quer usar na sua empresa?** A RFSA CloudOps oferece licença comercial, implantação, personalização, treinamento e
suporte. Escreva para [rodrigo.andrade@rfsacloudops.com.br](mailto:rodrigo.andrade@rfsacloudops.com.br).

## Contribuir

Sugestões e problemas são bem-vindos nas issues. Como o kit também tem licença comercial, combine antes de enviar um PR.
Nunca inclua dados reais de empresas, clientes ou ambientes.

## Mantenedor

Mantido por **RFSA CloudOps LTDA** (CNPJ 65.280.415/0001-01).
