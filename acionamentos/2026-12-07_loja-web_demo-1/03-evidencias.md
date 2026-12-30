# Evidências

## Primeira análise

| Fonte | Achado |
|---|---|
| Métrica do load balancer | 0,4% de respostas 502, espalhadas ao longo do dia |
| Log da API | Nenhuma requisição correspondente aos 502 |
| Uso de recursos | CPU abaixo de 40% e memória estável |

## Configuração encontrada

```text
API:            keepAliveTimeout = 5000 ms
Load balancer:  idle timeout     = 60 s
```

## Dados sensíveis

- [x] Não aplicável
