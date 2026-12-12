# Modelo do relatório de final de turno (WhatsApp)

Modelo usado hoje pelos líderes de pátio. O app gera exatamente este formato
(os `_` são itálico no WhatsApp).

```
_RELATÓRIO DE FINAL DE TURNO - PÁTIO_

_Data:_ 16/11/2026
_Local:_ SP06
_Turno:_ Noite
_Líder de Pátio:_ Jaciane

_1. Caminhões desrespeitando indicações para sair?_
Não. Todos respeitaram as indicações de saída.

_2. Ônibus entrando ou saindo em alta velocidade?_
Não. Nenhuma ocorrência de alta velocidade.

_3. Quanto tempo antes da abertura os passageiros estão saindo?_
Passageiros saindo em média de 40 minutos a 1 hora antes da abertura das portas.

_4. QUASE acidentes de quais transportadores? (prefixo / motorista)_
Sem quase acidentes. Nenhuma ocorrência.

_5. QUASE acidentes de passageiros? Motoristas reclamando de passageiros?_
Sem quase acidentes de passageiros e sem reclamações de motoristas.

_6. Atrasos na chegada dos veículos? (transportador / linha / prefixo)_
Sem atrasos na chegada dos veículos. Nenhuma ocorrência.
```

## De onde vem cada item

| Item | Fonte no app |
|---|---|
| Data | Data de **início** da jornada (noturno de 16/11 sai como 16/11 mesmo gerado em 17/11) |
| Turno | `Dia` ou `Noite` |
| 1 | Ocorrências "Caminhão desrespeitou a saída" |
| 2 | Ocorrências "Ônibus em alta velocidade" |
| 3 | Seletor na tela do relatório: 30 min / 40 min – 1 h / + de 1 h |
| 4 | Ocorrências "Quase acidente transportador" (transportador, prefixo, motorista) |
| 5 | Ocorrências "Quase acidente passageiro" e "Motorista reclamou" |
| 6 | Chegadas atrasadas (transportador, linha, prefixo, minutos, motivo) |
| Observações | Ocorrências "Outro" — linha extra no fim, só se houver |

Obs.: no modelo original o item 6 dizia "Sem atrasos na **saída**"; o app usa "na **chegada**", que é o que a pergunta pede.

## Linhas de cada turno

Cada turno usa as próprias linhas, na chegada e na saída (lista passada pelo líder):
T1 = 38 linhas (7692…), T2 = 35 (7687…), T3 = 31 (7688…), T4 = 15 (4798…), T5 = 11 (4825…).

## Horário-limite de chegada (cálculo do atraso)

Todas as linhas contam como chegadas no horário. O líder só marca a que chegou
depois do limite (com o motivo) ou a que não veio.

| Turno | Chegada no guia | Limite (atrasado depois de) |
|---|---|---|
| T4 | 08:20 | 08:45 |
| T2 | 13:22 – 13:45 | 13:45 |
| T5 | 17:36 – 18:00 | 18:00 |
| T3 | 21:10 – 21:38 | 21:38 |
| T1 | 05:37 – 05:53 | 05:53 |

## Vagas

Qualquer vaga da faixa da transportadora naquela saída está certa (ex.: Exclusiva 1–3).
Vaga de outra empresa ou sem dono: o app avisa e deixa em laranja.
Gatti (aprendiz) conta separado do Gatti.
