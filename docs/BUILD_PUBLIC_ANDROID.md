# Build Android do App Público (Pelada Raiz)

Guia passo a passo para gerar a chave de assinatura (`keystore`), configurar o arquivo `android/key.properties` e compilar o APK ou AAB do **Pelada Raiz** (`io.github.enzzodani.peladaraiz`).

---

## 1. Resumo dos flavors Android

O mesmo repositório gera dois apps Android independentes (que podem até ficar instalados lado a lado no mesmo celular):

| Flavor | Nome no celular | `applicationId` | Ponto de entrada | Modo |
|---|---|---|---|---|
| `personal` | `app_do_fut` | `com.example.app_do_fut` | `lib/main_personal.dart` | Online (Supabase) |
| `public` | **Pelada Raiz** | `io.github.enzzodani.peladaraiz` | `lib/main_public.dart` | 100% offline (SQLite) |

O flavor `public` não usa Firebase nem `google-services.json`, usa ícone neutro próprio e não declara permissão de `INTERNET` na versão de release.

---

## 2. Gerar a keystore (fazer apenas uma vez)

A keystore é a "assinatura digital" do app. **Guarde o arquivo `.jks` e as senhas em local seguro (backup fora do repositório)** — se perder essa chave depois de publicar o app, não será possível enviar atualizações com o mesmo `applicationId`.

> **Importante:** nunca faça commit da keystore (`.jks` / `.keystore`) nem do `android/key.properties`. Ambos já estão bloqueados no `.gitignore`.

No terminal (Linux/macOS):

```bash
keytool -genkey -v \
  -keystore ~/pelada-raiz-upload-keystore.jks \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000 \
  -alias pelada-raiz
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
keyAlias=pelada-raiz
storeFile=/home/SEU_USUARIO/pelada-raiz-upload-keystore.jks
```

> **Dica:** se você não criar `android/key.properties`, o build `--release` ainda funciona localmente usando a assinatura de `debug` como fallback — útil para testar no seu celular, mas **não serve para publicar na Google Play**.

---

## 4. Gerar o APK ou AAB do Pelada Raiz (`public`)

### APK (para instalar direto no celular ou distribuir fora da loja)

```bash
flutter build apk --release --flavor public -t lib/main_public.dart
```

Arquivo gerado:
- `build/app/outputs/flutter-apk/app-public-release.apk`

### AAB (App Bundle — formato exigido pela Google Play)

```bash
flutter build appbundle --release --flavor public -t lib/main_public.dart
```

Arquivo gerado:
- `build/app/outputs/bundle/publicRelease/app-public-release.aab`

---

## 5. Comandos úteis do flavor pessoal (`personal`)

O app pessoal continua funcionando normalmente, apenas passando `--flavor personal`:

```bash
# Debug no celular
flutter run --flavor personal -t lib/main_personal.dart

# APK de release do app pessoal
flutter build apk --release --flavor personal -t lib/main_personal.dart
```

---

## 6. Conferência rápida antes de distribuir

1. Verifique que `git status` não mostra `android/key.properties` nem nenhum arquivo `.jks`/`.keystore`.
2. Instale `app-public-release.apk` em um celular (ou emulador) em **modo avião** e teste:
   - Criar grupo inicial e jogador dono;
   - Criar pelada, jogar e finalizar partida;
   - Conferir ranking, estatísticas e histórico;
   - Exportar e importar backup `.db` nas Configurações.
