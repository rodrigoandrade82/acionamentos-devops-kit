# Como usar auditorias

Uma auditoria **observa**: coleta evidências, registra achados e recomenda ações. Ela não corrige
nada sozinha. Uma recomendação só vira acionamento depois de decisão humana explícita.

## Quando abrir uma auditoria

- Revisão de repositório, processo, documentação, segurança, governança ou qualidade.
- Reconciliação ampla de ambiente ou de padrão, que não é a resposta a um incidente.
- Verificação periódica (por exemplo, de custos ou de permissões).

Se há um problema concreto a resolver, abra um **acionamento**. Se a auditoria encontrar algo que
exija trabalho técnico, abra um acionamento com a task Jira correspondente e cite a auditoria.

## Estrutura

```text
auditorias/AAAA-MM-DD_<topico>/
├── README.md       escopo, método, período e responsável
├── achados.md      achados, evidência, severidade e recomendação
├── checkpoint.md   estado, última ação, próximo passo (retomada da auditoria)
└── relatorio-auditoria.html   opcional, a partir de templates/relatorio-auditoria.html
```

Pasta plana, como em `acionamentos/`. O estado da auditoria fica em `checkpoint.md`.
Valem as mesmas regras de segurança e de allowlist dos acionamentos (`docs/politica-evidencias.md`).

## Passo a passo

1. Defina escopo e método no `README.md`, em modo somente leitura.
2. Registre cada achado em `achados.md`: o que foi visto, onde, evidência sanitizada, risco e
   recomendação. Separe fato de hipótese.
3. Atualize o `checkpoint.md` a cada etapa.
4. Gere o relatório visual se for útil, a partir de `templates/relatorio-auditoria.html`.
5. Recomendações aprovadas viram acionamentos (task Jira própria); registre a referência cruzada.
6. Encerrar a auditoria exige aprovação humana; os registros históricos são preservados, sem
   atualizar fatos antigos.

## Relação com a `base-conhecimento`

Achados reutilizáveis (padrões, riscos recorrentes) podem ser promovidos a entradas da
`base-conhecimento/`, por PR e sanitizados.
