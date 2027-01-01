# Scripts

Automação e validação dos acionamentos. Exigem PowerShell 7 ou superior e Git, e funcionam a partir de qualquer pasta.
As regras estão no [AGENTS.md](../AGENTS.md) e o uso no dia a dia, no [manual](../docs/manual.md).

## Primeiro uso

```powershell
./scripts/doctor.ps1           # confere o ambiente
./scripts/instalar-hooks.ps1   # ativa a verificação antes de cada push
```

## Scripts que alteram arquivos

| Script | O que faz | Como simular |
|---|---|---|
| `criar-acionamento.ps1` | Cria a pasta do caso com os 11 arquivos | `-WhatIf` |
| `reabrir-acionamento.ps1` | Reabre um caso encerrado ou descartado | `-WhatIf` |
| `sanitizar-evidencias.ps1` | Mascara valores sensíveis | Padrão; grava com `-Aplicar` |
| `sincronizar-acionamentos.ps1` | Atualiza o `INDEX.md` | Padrão; grava com `-Aplicar` |
| `encerrar-acionamento.ps1` | Move anexos de trabalho para a quarentena | Padrão; move com `-Confirmar` |
| `limpar-quarentena.ps1` | Exclui de vez as quarentenas vencidas | Padrão; exclui com `-Confirmar` |
| `gerar-relatorios.ps1` | Gera o relatório mensal e o consolidado em `relatorios/` | Não tem; não altera os casos |
| `instalar-hooks.ps1` | Configura os hooks do Git neste clone | `-Verificar` só confere |

## Scripts só de leitura

| Script | O que faz |
|---|---|
| `validate-acionamentos.ps1` | Confere estrutura, metadados, custo e encerramento |
| `validate-repository-hygiene.ps1` | Procura segredos, arquivos proibidos e, com `-ValidateLinks`, links quebrados |
| `fechamento-semanal.ps1` | Gera o checklist da semana |
| `ultimo-dia-util.ps1` | Diz se a data é o último dia útil do mês |
| `doctor.ps1` | Confere os pré-requisitos |

## Exemplos

```powershell
./scripts/criar-acionamento.ps1 -Topico api-lenta -Jira OPS-101 -Categoria incidente -Ambiente prd -WhatIf
./scripts/validate-acionamentos.ps1
./scripts/gerar-relatorios.ps1 -Mes 2026-12
```

Para ver todos os parâmetros: `Get-Help ./scripts/criar-acionamento.ps1 -Full`.

## Ao mudar um script

As funções compartilhadas ficam em `lib/comum.ps1`. Depois de qualquer mudança, rode `./scripts/tests/smoke.ps1`, que
testa o fluxo completo em uma pasta temporária.
