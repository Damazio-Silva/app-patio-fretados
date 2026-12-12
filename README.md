# 🚌 Pátio SP06: Controle de Ônibus Fretados

App mobile em **Flutter** que digitaliza a rotina do líder de pátio de ônibus fretados: registra chegadas e saídas das linhas, mostra o pátio ao vivo e gera o relatório de final de turno pronto para enviar no WhatsApp.

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=flat&logo=dart&logoColor=white)
![Riverpod](https://img.shields.io/badge/Riverpod-00B4AB?style=flat)
![Android](https://img.shields.io/badge/Android-3DDC84?style=flat&logo=android&logoColor=white)
![Status](https://img.shields.io/badge/status-em%20desenvolvimento-yellow?style=flat)

## 💡 Como surgiu a ideia

A ideia nasceu de um trabalho freelancer que fiz numa empresa que cuida da operação de ônibus fretados. No pátio, todo o controle era feito **manualmente**: anotávamos no papel o horário de chegada de cada linha, os atrasos e as ocorrências. O guia de bolso só trazia os horários de saída, e no fim de cada turno era preciso montar o relatório à mão para enviar no WhatsApp.

Vivendo esse problema no dia a dia, pensei: *e se tudo isso estivesse num app?* Foi assim que comecei este projeto, para digitalizar a rotina do pátio, diminuir erros e poupar tempo de quem está na operação.

## ✅ A solução

Um app pensado para ser usado **em pé, andando pelo pátio**, com o mínimo de digitação:

- 🕐 **Escolha do turno** (T1 a T5) e da janela de chegada ou saída
- 🚏 **Registro de chegadas**: todas as linhas contam como no horário; o líder só marca a que **atrasou** ou **não veio**, com o motivo
- 🅿️ **Pátio ao vivo**: em qual vaga cada linha parou
- 🚦 **Conferência da saída**: quais linhas previstas já estão no pátio e o aviso das que ainda faltam
- ⚠️ **Ocorrências** do turno
- 📲 **Relatório automático** em texto, pronto para colar no WhatsApp
- 📴 **Funciona offline**: os dados ficam salvos no aparelho durante a jornada

## 🛠️ Tecnologias

| Tecnologia | Uso no projeto |
|---|---|
| Flutter / Dart | Interface multiplataforma |
| Riverpod | Gerenciamento de estado |
| go_router | Navegação entre telas |
| shared_preferences | Persistência local (offline) |
| intl | Datas e horários em pt-BR |
| url_launcher | Envio do relatório para o WhatsApp |
| flutter_test | Testes das regras de negócio |

## 🏗️ Arquitetura

O projeto é organizado **por funcionalidade (feature-first)**, separando regras de negócio da interface:

```
lib/
├── app/          # tema (cores e fontes) e rotas
├── core/         # regras de horário, jornada e turno (funções puras e testadas)
├── data/         # leitura do guia do pátio (JSON)
├── features/
│   ├── jornada/      # entrada do líder
│   ├── inicio/       # menu principal
│   ├── turno/        # escolha do turno
│   ├── chegada/      # chegadas e motivo do atraso
│   ├── saida/        # conferência da saída
│   ├── patio/        # vagas e pátio ao vivo
│   ├── disposicao/   # quem vai para onde
│   ├── ocorrencias/  # ocorrências do turno
│   ├── contatos/     # contatos úteis
│   └── relatorio/    # relatório para o WhatsApp
└── widgets/      # componentes reutilizáveis
```

Os horários, linhas e vagas ficam em um arquivo JSON (`assets/data/`), então a escala pode ser atualizada **sem mexer no código**.

## ▶️ Como executar

Pré-requisitos: [Flutter SDK](https://docs.flutter.dev/get-started/install) instalado. No Windows, ative o **Modo de desenvolvedor**.

```bash
git clone https://github.com/Damazio-Silva/app-patio-fretados.git
cd app-patio-fretados
flutter pub get
flutter run
```

Para gerar o APK e instalar sem cabo:

```bash
flutter build apk --release --split-per-abi
```

O arquivo fica em `build/app/outputs/flutter-apk/`. Para a maioria dos celulares atuais, use o `app-arm64-v8a-release.apk`.

## 🧪 Testes

```bash
flutter analyze
flutter test
```

Os testes conferem as regras de turno e jornada e a consistência do guia (vagas em sequência, sem linhas repetidas).

## 👤 Autor

**Damazio da Silva Maia**
[![LinkedIn](https://img.shields.io/badge/LinkedIn-0A66C2?style=flat&logo=linkedin&logoColor=white)](https://www.linkedin.com/in/damazio-da-silva-maia) [![GitHub](https://img.shields.io/badge/GitHub-181717?style=flat&logo=github&logoColor=white)](https://github.com/Damazio-Silva)
