# Pátio SP06

App Flutter para o líder de pátio do Fretadão no SP06 (Mercado Livre · Araçariguama).
Registra chegada e saída das linhas, mostra o pátio ao vivo e gera o
relatório de final de turno pronto para o WhatsApp.

Funciona **offline**, em um celular só: tudo fica salvo no aparelho e é
apagado ao encerrar a jornada.

## Rodar no celular

Pré-requisito no Windows: ativar o **Modo de desenvolvedor**
(`start ms-settings:developers`).

**Com cabo USB** (depuração USB ligada no celular):

```bash
flutter devices
flutter run
```

**Gerando o APK** para instalar sem cabo:

```bash
flutter build apk --release --split-per-abi
```

Para a maioria dos celulares atuais (ex.: moto e22) use
`build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` (~19 MB).
Celulares bem antigos usam o `app-armeabi-v7a-release.apk`.

## Testes

```bash
flutter analyze
flutter test
```

## Atualizar a escala (linhas, vagas, horários)

Tudo que vem do guia do pátio está em
[`assets/data/guia_sp06.json`](assets/data/guia_sp06.json):

- `turnos`: horário de chegada → saída de T1 a T5 (tela "Qual turno?").
- `janelas`: cada janela de pátio aberto, com
  - `chegada.limite`: depois desse horário a chegada conta como **atraso**;
  - `saidas`: turnos que saem e horário das portas;
  - `vagas`: linha por vaga, na ordem do guia (`aprendiz: true` para Gatti aprendiz).
- `transportadoras`: nome e cor da bolinha.

Depois de editar, rode `flutter test`: os testes conferem se as vagas
continuam 1, 2, 3… sem buracos e sem linha repetida.

Regras de atraso e o modelo do relatório: [`docs/modelo_relatorio.md`](docs/modelo_relatorio.md).

## Estrutura

```
lib/
  app/        tema (cores/fontes) e rotas
  core/       horários e regras de jornada/turno (funções puras, testadas)
  data/       leitura do guia (JSON)
  features/
    jornada/     01 entrada do líder
    inicio/      02 menu
    turno/       03–04 qual turno / chegada ou saída
    chegada/     05–08 chegadas e motivo do atraso
    saida/       09 conferência da saída
    patio/       10–13 vagas, pátio ao vivo, aviso, finalizar
    disposicao/  14 quem para onde
    ocorrencias/ 15 ocorrências
    relatorio/   16 relatório do WhatsApp
  widgets/    componentes reutilizados
```

## Pendências conhecidas

- O guia não lista as linhas que chegam com o **T4 às 08:20**; essa chegada
  ainda não pode ser registrada.
- As fontes (Space Grotesk, Work Sans, IBM Plex Mono) são baixadas na primeira
  vez que o app abre com internet e ficam guardadas no celular.
