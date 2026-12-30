# Modelo 01-11

| Arquivo | Conteúdo |
|---|---|
| `01-problema.md` | Frontmatter (Jira, situação, IA, custo, aprovações, retenção), quem acionou, o que o Jira informa, impacto, objetivo, escopo, critérios de sucesso, riscos, verificação de `anexos/evidencias/`. |
| `02-contexto.md` | O que foi aberto no Jira, aplicação, ambiente, arquitetura, dependências, contexto operacional. |
| `03-evidencias.md` | Porta de entrada das evidências: comandos, saídas e links sanitizados e referência ao que está em `anexos/evidencias/`. |
| `04-analise.md` | Hipóteses, achados, causa raiz, riscos, comparação com padrões e Revisões. Feita ou revisada por pessoa ou IA. |
| `05-correcao-sugerida.md` | Plano, mudanças, estratégia, rollback, fora de escopo e **Impacto de custo**. |
| `06-validacao.md` | Testes, runtime, evidências finais, critérios de aceite. |
| `07-retrospectiva.md` | Aprendizados, decisões, débitos técnicos, follow-ups e a pergunta sobre a `base-conhecimento`. |
| `08-retomada.md` | Checkpoint contínuo, Registro de IA, Jira, Monitoramento e Encerramento. |
| `09-relatorio-inicio-fim.html` | Relatório visual consolidado desde o início; carrega `STATUS_INTERNO`, `FINAL_STATUS`, `ENCERRAMENTO_APROVADO` e `HUMAN_ACTION_REQUIRED`. |
| `10-relatorio-custos.html` | Custo, economia, ampliação ou contratação de recursos. |
| `11-relatorio-gerencial.html` | Relatório para a gestão e registro das aprovações. |

Anexos: `anexos/evidencias/` (`.md`, `.png`, `.jpg`, `.jpeg`, `.pdf`), `anexos/aprovacao/`
(`.png`, `.jpg`, `.jpeg`, `.pdf`) e `anexos/trabalho/` (local, ignorado pelo Git).

Modelo 1 (reduzido, para casos importados): `01` a `07` obrigatórios; `08` a `11` opcionais.
