# Changelog

## [Não publicado]

- README próprio em `scripts/` e `templates/`.
- `fechamento-semanal` não consulta mais o Orca por padrão; use `-ComOrca` para incluir as sessões. `-SemOrca` continua aceito.
- Relatórios mostram o custo com acento ("redução", "não", "a definir"). O valor no frontmatter não mudou.
- Casos com `custo: reducao` nascem com aprovação "não necessária" no relatório 11, como já dizia a regra.

## [0.1.0] - 2026-12-30

- Modelo de acionamento com 11 arquivos, templates e scripts de criação, validação, encerramento e reabertura.
- Verificação de segredos e de arquivos proibidos no `pre-push` e no CI.
- Regras de custo e aprovação, relatório mensal e checklist semanal.
- Skill para agentes de IA e dois casos fictícios de demonstração.
- Manual de uso para o dia a dia de DevOps e SRE.
