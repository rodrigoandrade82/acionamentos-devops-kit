# acionamentos-devops-kit

**Gestão de acionamentos de DevOps, SRE e Infraestrutura, com rastreabilidade do problema à solução.**

O kit padroniza o registro, a investigação e o encerramento de cada acionamento em um repositório Git. Evidências,
decisões, custos e aprovações ficam documentados e auditáveis, com validação automática e diretrizes para o uso
responsável de IA.

> Este kit é focado no **Jira**. A [versão comercial](docs/versoes.md) pode ser usada com **Jira ou Azure DevOps**.

**[Manual de uso](docs/manual.md)** · [Início rápido](#início-rápido) · [Exemplos](#exemplos) · [Licença e contato](#licença-e-contato)

> Os casos deste repositório (`DEMO-*`) são **fictícios**. Ele é um modelo: para registrar casos reais, use uma
> cópia **privada**.

## Benefícios

- **Histórico completo.** Problema, evidências, análise, correção e validação reunidos em um só lugar e versionados.
- **Continuidade.** O `08-retomada.md` registra a situação do caso e o próximo passo, o que facilita a troca de turno.
- **Controle de custos.** A validação reprova casos com gasto novo sem autorização registrada.
- **Segurança.** Verificação de segredos antes do push e no CI, com `gitleaks` como segunda camada.
- **Governança de IA.** O `AGENTS.md` define os limites de atuação de Claude, Codex e outras ferramentas; as decisões são humanas.

## Início rápido

Pré-requisitos: Git e PowerShell 7 ou superior (`pwsh`), no Windows, Linux ou macOS.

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

| Relatório do incidente | Relatório de custos |
|---|---|
| ![Relatório do incidente fictício: status resolvido e resumo executivo](docs/imagens/relatorio-incidente.png) | ![Relatório de custos fictício: economia de US$ 48 por mês](docs/imagens/relatorio-custos.png) |

Relatórios gerados a partir dos casos fictícios abaixo.

| Caso | O que mostra |
|---|---|
| [Erro 502 na loja](acionamentos/2026-12-07_loja-web_demo-1/01-problema.md) | Incidente encerrado, com aprendizado promovido à [base de conhecimento](base-conhecimento/09-Troubleshooting/01-erro-502-keep-alive.md) |
| [Volumes sem uso](acionamentos/2026-12-14_volumes-sem-uso_demo-2/01-problema.md) | Redução de custo em andamento, à espera de uma decisão humana |

## Ciclo de vida de um acionamento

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
| `templates/` | [Modelos dos arquivos](templates/README.md) |
| `scripts/` | Automação e validação |
| `docs/` | [Manual de uso](docs/manual.md), evidências, promoção à base, auditoria e relatório mensal |
| `auditorias/`, `relatorios/` | Revisões e relatórios gerados |

## Scripts

Comandos e modo de simulação de cada um: [scripts/README.md](scripts/README.md).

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
| `fechamento-semanal` | Checklist da semana |
| `doctor`, `instalar-hooks`, `tests/smoke` | Ambiente e testes |

## Personalização

- **Donos:** troque o usuário em `.github/CODEOWNERS`.
- **Custos:** os papéis e o limite de US$ 25 por mês ficam em `scripts/validate-acionamentos.ps1`.
- **Relatório mensal:** só é agendado se a variável `RELATORIO_RESPONSAVEIS` existir no GitHub Actions.
- **Regras:** o `AGENTS.md` é a fonte única, para pessoas e IAs.

## Licença e contato

Fique à vontade para explorar, estudar, testar e adaptar o kit em projetos não comerciais. Os termos completos estão na
licença [PolyForm Noncommercial 1.0.0](LICENSE).

**Quer usar na sua empresa ou personalizar para a sua equipe?** Vamos conversar: escreva para
[rodrigo.andrade@rfsacloudops.com.br](mailto:rodrigo.andrade@rfsacloudops.com.br). Ajudamos com o licenciamento, a
implantação, as adaptações e o treinamento.

Veja o que muda entre a [versão de estudo e a comercial](docs/versoes.md).

## Contribuir

Sugestões e problemas são bem-vindos nas issues. Como o kit também tem licença comercial, combine antes de enviar um PR.
Nunca inclua dados reais de empresas, clientes ou ambientes.

## Mantenedor

Mantido por **RFSA CloudOps LTDA** (CNPJ 65.280.415/0001-01).
