# Correção sugerida

## Plano

1. Confirmar a lista com a Pessoa Exemplo C.
2. Criar um snapshot de cada volume.
3. Remover os volumes.
4. Apagar os snapshots após 30 dias, se ninguém precisar deles.

## Impacto de custo

- [x] Não cria recurso permanente. Reduz cerca de US$ 48 por mês (`custo: reducao`).

Durante 30 dias há o custo temporário dos snapshots, estimado em até US$ 30.

## Rollback

Recriar o volume a partir do snapshot, dentro dos 30 dias.
