# Branch, commit e PR

- A base é `main`; não existe `develop`. Se isso mudar, atualize o `AGENTS.md` primeiro.
- Crie uma branch antes de alterar arquivos: `docs/<assunto>` para documentação do processo e promoção à
  base, `fix/<assunto>` para scripts, `feature/<assunto>` para capacidades novas, `ci/<assunto>` para workflow.
- Acionamentos (`acionamentos/`) não ganham branch própria: vão como commits na branch semanal em vigor
  (`docs/atualizacao-semanal-AAAA-wNN`, sempre em minúsculas), um commit por caso, conforme a "Cadência semanal" do `AGENTS.md`.
- Commits atômicos e descritivos, no formato `type(scope): mensagem`, com os tipos
  `feature`, `fix`, `refactor`, `docs`, `ci` e `infra`.
  Exemplo: `docs(acionamentos): registra analise do ops-101`.
- Faça staging só dos caminhos revisados (`git add caminho/arquivo`). Nunca `git add .` ou `git add -A`.
- Sem push direto em `main`. O PR precisa do check `Validate repository governance` verde e de revisão.
- Push, PR e merge só com autorização explícita no escopo da tarefa.
- Branch remota só é criada, alterada ou apagada com autorização.
