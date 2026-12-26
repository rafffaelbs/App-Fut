# Build Android do App Público (Peladex)

Guia passo a passo para gerar a chave de assinatura (`keystore`), configurar o arquivo `android/key.properties` e compilar os APKs do **Peladex** (`io.github.enzzodani.peladex`).

---

## 1. Resumo dos flavors Android

O mesmo repositório de código gera dois apps Android independentes (que podem ficar instalados lado a lado no mesmo celular):

| Flavor | Nome no celular | `applicationId` | Assinatura de release | Ponto de entrada | Modo |
|---|---|---|---|---|---|
| `personal` | `app_do_fut` | `com.example.app_do_fut` | Chave de `debug` (para instalar por cima do app já existente do Enzo) | `lib/main_personal.dart` | Online (Supabase) |
| `public` | **Peladex** | `io.github.enzzodani.peladex` | Keystore de `android/key.properties` (obrigatória no release) | `lib/main_public.dart` | 100% offline (SQLite) |

O flavor `public` não usa Firebase nem `google-services.json`, usa ícone neutro próprio e não declara permissão de `INTERNET` na versão de release.

O flavor `personal` também compila sem o plugin `google-services` (nenhum código em `lib/` ou `pubspec.yaml` usa Firebase).

---

## 2. Gerar a keystore do Peladex (fazer apenas uma vez)

A keystore é a "assinatura digital" do app. **Guarde o arquivo `.jks` e as senhas em local seguro (backup fora do repositório)** — se perder essa chave depois de distribuir o app, não será possível enviar atualizações com o mesmo `applicationId`.

> **Importante:** nunca faça commit da keystore (`.jks` / `.keystore`) nem do `android/key.properties`. Ambos já estão bloqueados no `.gitignore`.

No terminal (Linux/macOS):

```bash
keytool -genkey -v \
  -keystore ~/peladex-upload-keystore.jks \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000 \
  -alias peladex
```

O `keytool` vai pedir:
- Uma senha para a keystore (`storePassword`);
- Uma senha para a chave (`keyPassword` — pode ser a mesma);
- Nome, organização, cidade, estado e código do país (`BR`).

---

## 3. Criar o arquivo `android/key.properties`

Crie o arquivo `android/key.properties` (na pasta `android/`, **fora do git**) com o conteúdo abaixo, trocando pelos dados reais que você escolheu no passo 2:

```properties
storePassword=SUA_SENHA_DA_KEYSTORE
keyPassword=SUA_SENHA_DA_CHAVE
keyAlias=peladex
storeFile=/home/SEU_USUARIO/peladex-upload-keystore.jks
```

> **Comportamento sem `android/key.properties`:** o build **release** do flavor `public` **falha de propósito** com uma mensagem clara em português pedindo a configuração de `android/key.properties` (não cai em silêncio na chave de debug). O flavor `personal` em release continua usando a assinatura de debug.

---

## 4. Gerar os APKs de release (split por ABI)

Distribuição atual prevista: **APK** (GitHub e Aptoide, decidida à parte). Não há publicação na Play Store por enquanto.

### Flavor `personal` (App do Fut)

```bash
flutter build apk --release --split-per-abi --flavor personal -t lib/main_personal.dart
```

### Flavor `public` (Peladex)

```bash
flutter build apk --release --split-per-abi --flavor public -t lib/main_public.dart
```

Arquivos gerados (exemplos):
- `build/app/outputs/flutter-apk/app-personal-arm64-v8a-release.apk`
- `build/app/outputs/flutter-apk/app-public-arm64-v8a-release.apk`

---

## 5. Comandos úteis de desenvolvimento

```bash
# App pessoal em debug no celular
flutter run --flavor personal -t lib/main_personal.dart

# Build debug do app pessoal (sem precisar de key.properties)
flutter build apk --debug --flavor personal -t lib/main_personal.dart

# Build debug do Peladex (sem precisar de key.properties)
flutter build apk --debug --flavor public -t lib/main_public.dart
```

---

## 6. Conferência rápida antes de distribuir

1. Verifique que `git status` não mostra `android/key.properties` nem nenhum arquivo `.jks`/`.keystore`.
2. Instale `app-public-arm64-v8a-release.apk` em um celular (ou emulador) em **modo avião** e teste:
   - Criar grupo inicial e jogador dono;
   - Criar pelada, jogar e finalizar partida;
   - Conferir ranking, estatísticas e histórico;
   - Exportar e importar backup `.db` nas Configurações.
