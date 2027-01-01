# Templates

Modelos usados por `scripts/criar-acionamento.ps1` para montar cada caso. Não preencha os arquivos desta pasta: crie um
caso e edite a cópia em `acionamentos/`.

| Arquivo | O que registra |
|---|---|
| `01-problema.md` | O problema e os metadados do caso |
| `02-contexto.md` | Task, ambiente e histórico |
| `03-evidencias.md` | O que foi observado |
| `04-analise.md` | Hipóteses e causa |
| `05-correcao-sugerida.md` | Correção proposta |
| `06-validacao.md` | Como o resultado foi confirmado |
| `07-retrospectiva.md` | Aprendizados e promoção à base de conhecimento |
| `08-retomada.md` | Estado atual, decisões e próximo passo |
| `09-relatorio-inicio-fim.html` | Relatório do caso, do início ao fim |
| `10-relatorio-custos.html` | Custos ou economia |
| `11-relatorio-gerencial.html` | Resumo e aprovação para a gestão |
| `relatorio-auditoria.html` | Auditorias; preenchido à mão ([como usar](../docs/uso-auditoria.md)) |
| `nota-base.md` | Nota da [base de conhecimento](../base-conhecimento/README.md); copiada à mão |

## Marcadores

- `{{NOME}}`: trocado ao criar o caso. Nos modelos de `01` a `11`, não o remova nem renomeie.
- `[[PREENCHER]]`: campo que uma pessoa ou IA completa durante o caso.

## Personalização

Textos, cores e seções podem ser adaptados à sua empresa. Mantenha os nomes dos arquivos, os campos do início do
`01-problema.md` e os títulos das seções do `08-retomada.md`, porque os scripts dependem deles. Depois, rode
`./scripts/tests/smoke.ps1`. As regras de cada arquivo estão no [AGENTS.md](../AGENTS.md).
