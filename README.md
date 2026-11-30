<div align="center">

# 🔥 Batalha dos Elementos

**ARENA ELEMENTAL**

*Quatro forças. Dois jogadores. Uma vitória.*

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat-square&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=flat-square&logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-DD2C00?style=flat-square&logo=firebase&logoColor=white)
![Android](https://img.shields.io/badge/Android-34A853?style=flat-square&logo=android&logoColor=white)
![Multiplayer](https://img.shields.io/badge/Multiplayer-Online-7355C7?style=flat-square)
![Versão](https://img.shields.io/badge/Versão-1.1.0-64748B?style=flat-square)

[Sobre](#sobre) • [Como jogar](#como-jogar) • [Arquitetura](#arquitetura) • [Configuração](#configuração) • [Execução](#execução)

</div>

---

## Sobre

Batalha dos Elementos é um jogo mobile competitivo para dois jogadores, inspirado na dinâmica de pedra, papel e tesoura. A mecânica combina quatro elementos — água, fogo, ar e terra — em duelos online por rodadas, nos quais cada escolha pode resultar em vitória, derrota ou empate.

As partidas são organizadas em salas privadas por código de acesso, com sincronização de estado em tempo real pelo Cloud Firestore. A interface utiliza um tema escuro, identidade visual própria para cada elemento e indicadores de pontuação e progresso.

### Funcionalidades

- Criação e ingresso em salas multiplayer por código de quatro caracteres.
- Autenticação anônima, sem formulário de cadastro.
- Duelo entre dois jogadores em dispositivos independentes.
- Revelação das escolhas na interface após a confirmação de ambos os jogadores.
- Placar sincronizado, resolução de rodadas e resultado da partida.
- Revanche e encerramento de sala sincronizados.
- Monitoramento de falhas e exceções com Firebase Crashlytics.

## Como jogar

Um jogador cria a sala e compartilha o código com o adversário. A batalha começa após a entrada do segundo participante. Em cada rodada, ambos escolhem um elemento; o resultado é revelado após as duas confirmações. Cada vitória concede um ponto e empates não alteram o placar.

**O primeiro jogador a alcançar três pontos vence a partida.**

| Elemento | Vence | Perde para | Empata com |
|:---|:---|:---|:---|
| 💧 Água | 🔥 Fogo | 🪨 Terra | 💧 Água / 🌪️ Ar |
| 🔥 Fogo | 🌪️ Ar | 💧 Água | 🔥 Fogo / 🪨 Terra |
| 🌪️ Ar | 🪨 Terra | 🔥 Fogo | 🌪️ Ar / 💧 Água |
| 🪨 Terra | 💧 Água | 🌪️ Ar | 🪨 Terra / 🔥 Fogo |

```mermaid
flowchart LR
    A["💧 Água"] -->|vence| B["🔥 Fogo"]
    B -->|vence| C["🌪️ Ar"]
    C -->|vence| D["🪨 Terra"]
    D -->|vence| A
```

## Tecnologias

| Tecnologia | Responsabilidade |
|:---|:---|
| Flutter / Dart | Interface, navegação e lógica do jogo |
| Firebase Authentication | Identificação anônima dos participantes |
| Cloud Firestore | Persistência e sincronização do estado das partidas |
| Firebase Crashlytics | Registro de falhas, exceções e informações de diagnóstico |
| Flutter Test | Testes automatizados de interface e lógica de sincronização |

## Arquitetura

O aplicativo utiliza uma arquitetura cliente–serviço, sem necessidade de um servidor próprio. Cada instalação é identificada por um UID anônimo do Firebase Authentication. O estado compartilhado da partida é armazenado na coleção `matches` do Firestore.

```mermaid
flowchart TD
    A[Jogador 1 · Flutter] <-->|Estado da partida| F[(Cloud Firestore)]
    B[Jogador 2 · Flutter] <-->|Estado da partida| F
    A -->|Sessão anônima| U[Firebase Authentication]
    B -->|Sessão anônima| U
    A -->|Erros e logs| C[Firebase Crashlytics]
    B -->|Erros e logs| C
```

Os clientes observam as alterações do documento `matches/{codigo}` por meio de listeners de snapshots. As operações de criação e ingresso na sala, confirmação de escolhas e avanço de rodadas utilizam transações para reduzir conflitos de atualização, duplicação de pontuação e avanço simultâneo.

### Estrutura do projeto

```text
lib/
├── main.dart                     # Inicialização e autenticação
├── game/
│   └── element_battle_engine.dart # Regras e resolução de rodadas
├── models/
│   └── match_state.dart          # Estado da partida
├── screens/
│   ├── home_screen.dart          # Criação e ingresso em salas
│   ├── lobby_screen.dart         # Sala de espera
│   ├── battle_screen.dart        # Interface de batalha
│   ├── result_screen.dart        # Resultado e revanche
│   └── room_controls.dart        # Controles de sala
├── services/
│   ├── match_sync_service.dart   # Sincronização multiplayer
│   └── crashlytics_service.dart   # Monitoramento de erros
└── ui/
    └── arena.dart                # Tema e componentes visuais

test/                             # Testes automatizados
android/                          # Configuração nativa Android
firestore.rules                   # Regras de acesso ao Firestore
firebase.json                     # Configuração de implantação das regras
pubspec.yaml                      # Dependências e metadados
```

## Configuração

### Pré-requisitos

- Flutter SDK 3.44.0 ou superior, compatível com Dart 3.13.0 (`>=3.13.0 <4.0.0`).
- Android SDK e ambiente Flutter configurados (`flutter doctor`).
- Projeto Firebase com Authentication, Cloud Firestore e Crashlytics.
- Dois dispositivos Android, ou instâncias independentes, com acesso à internet para o teste multiplayer.

O projeto utiliza Android Gradle Plugin 9.1.1, Gradle 9.3.1 e compatibilidade de código Java 17. O ambiente de build deve atender aos requisitos dessas versões.

### Firebase

A configuração do Firebase é específica de cada ambiente e não acompanha o repositório público.

1. Criar um projeto no [Firebase Console](https://console.firebase.google.com/), no plano gratuito Spark. Google Analytics é opcional.
2. Registrar um aplicativo Android com o package name `com.example.base_mobile_segunda`.
3. Baixar o arquivo `google-services.json` e armazená-lo em `android/app/google-services.json`.
4. Em **Authentication → Métodos de login**, habilitar o provedor anônimo.
5. Criar o banco padrão do **Cloud Firestore**, edição Standard, em modo produção.
6. Na aba **Regras**, publicar o conteúdo de [`firestore.rules`](firestore.rules).
7. Acessar **Crashlytics** e selecionar o aplicativo Android.

A inicialização usa a configuração nativa do Android. Não é necessário gerar `firebase_options.dart` nem executar `flutterfire configure` para esse fluxo. A coleção `matches` é criada automaticamente na primeira sala.

## Execução

Os comandos a seguir devem ser executados na raiz do repositório:

```bash
flutter doctor
flutter pub get
flutter run
```

### Geração do APK

```bash
# APK de desenvolvimento (inclui o teste manual de Crashlytics)
flutter build apk --debug

# APK otimizado
flutter build apk --release
```

| Build | Arquivo |
|:---|:---|
| Debug | `build/app/outputs/flutter-apk/app-debug.apk` |
| Release | `build/app/outputs/flutter-apk/app-release.apk` |

O release está configurado com a assinatura de debug para testes locais, não para publicação em lojas. Para partidas online, as duas instalações devem apontar para o mesmo projeto Firebase; não precisam estar na mesma rede Wi-Fi.

### Testes

```bash
flutter analyze
flutter test
```

A validação de integração inclui criação e ingresso em sala, partida completa, empate, avanço simultâneo de rodada, revanche, saída e recusa de um terceiro jogador. Os testes automatizados não substituem a verificação com dois clientes conectados ao Firebase.

## Observabilidade

O Firebase Crashlytics registra falhas e exceções do aplicativo, incluindo stack traces e informações de versão e dispositivo. Em builds debug, a tela inicial disponibiliza o botão **Testar Crashlytics · dev**, que registra um `StateError` não fatal sem interromper a execução do jogo.

Após o registro, a reabertura do aplicativo com conexão à internet permite a transmissão do relatório pendente. A ocorrência pode ser consultada no painel Crashlytics do Firebase Console.

| Categoria | Descrição |
|:---|:---|
| Crash fatal | Falha registrada como fatal pelo SDK |
| Erro não fatal | Exceção registrada sem exigir o encerramento do aplicativo |
| Log de contexto | Informação associada ao diagnóstico, sem gerar uma ocorrência por si só |

## Escopo e segurança

A implementação está focada no Android. As regras do Firestore exigem autenticação e restringem as atualizações aos participantes, com exceção do ingresso em uma sala disponível. A leitura por código é permitida a usuários autenticados, portanto os códigos não constituem um mecanismo de confidencialidade. As escolhas são ocultadas na interface, mas permanecem acessíveis no documento compartilhado; a lógica não inclui um sistema antitrapaça de produção. Também não há recuperação automática de sala após encerramento abrupto do aplicativo.

Os arquivos locais de configuração, credenciais, caches e artefatos de build são excluídos do versionamento por meio do `.gitignore`.

---

<div align="center">

**Arena Elemental** · Flutter & Firebase

💧 &nbsp; 🔥 &nbsp; 🌪️ &nbsp; 🪨

</div>
