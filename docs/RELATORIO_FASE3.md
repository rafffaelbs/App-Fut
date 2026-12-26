# Relatório da Fase 3 — App Público Offline ("Peladex")

- **Data:** 26/12/2026 (Onda 3 — integração com `main` e APKs finais de release)
- **Branch consolidada (fora da `main`):** `feat/fase3-app-publico` *(inclui merge de `main` `0e5f2fc` em `8a27c21` + fix de teste `debda37`; ainda não mesclada na `main`)*
- **Status geral:** 🧪 **Integrada com a `main`, validada automaticamente e com APKs split de release gerados e inspecionados (T8 a T15 + R6 a R11 + Onda 3).** Aguardando validação manual final no celular antes do merge na `main`.
- **Banco de homologação para teste:** `build/homologacao_pelada_raiz.db` (fora do git, pronto para copiar e importar no app).

---

## 1. Resumo Executivo

A Fase 3 criou o app público **Peladex** *(anteriormente Pelada Raiz)* usando a mesma base de código do **App do Fut**, mas rodando **100% offline em SQLite local (drift)**, sem login, sem Supabase, sem Firebase e sem permissão de internet.

- **Isolamento preservado:** o app pessoal (`lib/main_personal.dart`, `com.example.app_do_fut`) e o site somente leitura (`lib/main_web.dart`) permanecem idênticos e não importam `lib/data/local/`. O app público (`lib/main_public.dart`, `io.github.enzzodani.peladex`) não importa `lib/data/supabase/`.
- **Regras de ouro respeitadas:** nenhuma fórmula de calculator, chave de `SharedPreferences`, tabela/coluna/RLS do Supabase ou camada de proteção offline do app pessoal foi alterada.
- **Pacotes adicionados (apenas os 5 previstos na T8):** `drift`, `sqlite3_flutter_libs`, `path` em `dependencies`; `drift_dev`, `build_runner` em `dev_dependencies`.
- **Volume da entrega:** 83 arquivos alterados/criados (`+21.530` linhas, `-51` linhas — incluindo código gerado pelo `drift_dev` e 17 novos arquivos de teste).

---

## 2. Tabela de Tarefas Executadas (Onda 0 a T15)

| Etapa | Tarefa | Status | O que foi entregue |
|---|---|---|---|
| **Onda 0** | Auditoria de schema (código + `information_schema` somente leitura no Supabase) | ✅ Concluída | Mapeamento coluna a coluna das 9 tabelas espelho + `custom_badges`, confirmando UUIDs, defaults, PKs, FKs (`ON DELETE CASCADE`), `UNIQUE` e `CHECK` no banco de produção sem nenhuma escrita. |
| **T8** | Esquema SQLite com drift (`AppDatabase` v1) | 🧪 Aguardando teste manual | Adicionados os 5 pacotes do drift; criados `lib/data/local/tables.dart`, `app_database.dart`, `app_database.g.dart` com as 10 tabelas (`groups`, `group_members`, `players`, `seasons`, `sessions`, `session_arrivals`, `matches`, `match_lineups`, `match_events`, `custom_badges`), `schemaVersion = 1`, `PRAGMA foreign_keys = ON`, `onUpgrade` esqueletado e `AppDatabase.forTesting`. Sem `rating_history` nem `group_action_logs`. Nota técnica em `docs/DUVIDAS.md` (#57). |
| **T9** | Repositórios locais simples + serviços locais | 🧪 Aguardando teste manual | `LocalSeasonsRepository`, `LocalSessionsRepository` (com `getRuntimeState`/`updateRuntimeState`), `LocalPlayersRepository` (todos os 11 métodos, incluindo `createGhostPlayer` em transação), `LocalAuthService` (`'local-owner'`), `LocalPermissionService` (`isAdmin: true`) e `LocalActionLogsRepository` (no-op) + testes em memória. |
| **T10** | Repositórios transacionais + `LocalMatchOutbox` | 🧪 Aguardando teste manual | `LocalGroupsRepository` (`createGroup` em transação única criando grupo + dono + admin + temporada inicial), `LocalSessionArrivalsRepository` (`replaceArrivals` em transação), `LocalMatchesRepository` (`savePendingMatch` idempotente, `updatePartialMatch`, `deleteMatch` em transação + testes de rollback com falha forçada) e `LocalMatchOutbox` (grava direto no SQLite, sem `pending_matches_v1`). |
| **T13** | Tema neutro, flags e rótulos do Peladex | 🧪 Aguardando teste manual | `AppFeatures.public()` + flag `useLocalizedCardLabels`; tema escuro neutro `NeutralTheme` em `lib/theme/neutral_theme.dart` (sem alterar `app_theme.dart`); `lib/utils/attribute_labels.dart` (`RIT, FIN, PAS, DRI, DEF, FIS` no público, mantendo `PAC, SHO, PAS, DRI, DEF, PHY` no personal/web sem tocar em `overall_calculator.dart`); cosméticos forçados desligados em `cosmetic_resolver.dart` e `fifa_card.dart` quando `hasCosmetics == false`. |
| **T14** | Insígnias locais, histórico derivado e limpeza de cache | 🧪 Aguardando teste manual | `LocalCustomBadgesRepository` (tabela `custom_badges` ordenada por `sort_order`), `LocalMatchHistoryStore` (monta súmula no formato exato de `match_screen` a partir do SQLite, `appendToSession` no-op) e `clearImportedCaches()` (apaga apenas `players_*`, `ratings_snapshot_at_*` e `cache:*`). |
| **T12** | Inicialização do app público (`bootstrap_public` e `main_public`) | 🧪 Aguardando teste manual | `lib/bootstrap_public.dart`, `lib/main_public.dart`, `LocalMembershipRepository` e `LocalPlayerAccountRepository` mínimos; onboarding no primeiro uso (nome do grupo + nome do dono) e abertura direta nos usos seguintes; ajuste pontual em `match_screen.dart` (`"cards estilo FIFA"` → `"cards com estatísticas"` só no público); `settings_screen.dart` e `manage_badges_screen.dart` mantendo Troféus/Insígnias 100% locais (ocultando só Efeitos e Áudios). |
| **T11** | Exportar e importar banco `.db` | 🧪 Aguardando teste manual | Interface `lib/domain/services/backup_service.dart` + `AppServices.backup` opcional (`null` no personal/web); `LocalBackupService` com `VACUUM INTO`, validação somente leitura (`integrity_check`, `user_version <= schemaVersion`, 10 tabelas), backup automático datado pré-importação, limpeza de `-wal`/`-shm`, `clearImportedCaches()` e rollback automático em caso de falha; tela `lib/screens/backup_screen.dart` integrada em `settings_screen.dart` quando `hasDbExportImport == true`. |
| **T15** | Build Android do Peladex | 🧪 Aguardando teste manual | Flavors `personal` (`com.example.app_do_fut`, mantém `INTERNET`, release assinado com chave de debug) e `public` (`io.github.enzzodani.peladex`, nome `Peladex`, ícone neutro próprio em `android/app/src/public/res/`, sem `INTERNET`, release exigindo `android/key.properties` com erro claro em português se faltar); plugin Firebase/GMS removido do Gradle; guia completo em `docs/BUILD_PUBLIC_ANDROID.md`. |

---

## 3. Decisões de Produto e Arquitetura Consolidadas

- **Nome e identificador:** **Peladex** *(anteriormente Pelada Raiz)* · `applicationId = io.github.enzzodani.peladex` *(confirmado pelo Enzo em 26/12/2026; instala ao lado do app pessoal sem conflito)*.
- **Repositório único de código:** permanece único por enquanto **no código** (3 entrypoints: `main_personal.dart`, `main_web.dart`, `main_public.dart`); cada app é gerado separadamente por flavor/entrypoint. Separação em repositórios distintos fica para depois, se desejado.
- **Visual e recursos no público:** tema escuro neutro (`NeutralTheme`), cosméticos desligados (inclusive para `.db` importado), Troféus/Insígnias gerenciados localmente no SQLite, rótulos da carta em português (`RIT, FIN, PAS, DRI, DEF, FIS`), sem login, sem convites, sem Firebase e sem permissão de internet.
- **Backlog futuro (decisão do Enzo em 26/12/2026):** futuramente migrar cosméticos (`hasCosmetics`) e áudios personalizados (`hasGoalSounds`, revisando/filtrando a lista de áudios para o app público) para o Peladex — quanto mais features compartilhadas entre os dois apps, melhor. Por enquanto `AppFeatures.public()` permanece com `hasCosmetics: false` e `hasGoalSounds: false`.
- **Tamanho e distribuição do APK:** com `--split-per-abi`, o APK `arm64-v8a` do Peladex caiu para `32,4 MB` (`32.409.999 bytes`, contra `77,6 MB` no universal). Não haverá publicação na Play Store por enquanto (distribuição por GitHub e Aptoide, decidida à parte).
- **Fora da Fase 3 (próximos passos separados):** remoção do site antigo em React (`T7b`, branch separada `chore/remove-old-site`) e pendências antigas (`C5`, `F2-t1` a `F2-t5`).

---

## 4. Validações Automatizadas (Branch `feat/fase3-app-publico` após merge de `main` `0e5f2fc`)

| Verificação | Resultado |
|---|---|
| `flutter analyze` (sem flags de tolerância) | ✅ **0 erros**, apenas os **5 warnings já conhecidos** (`254 issues found` incluindo infos; exit 1 esperado pelos warnings/infos) |
| `flutter test` | ✅ **533/533 testes passando** (`TEST_EXIT=0`) |
| Isolamento Supabase (`grep` regra 2) | ✅ **Saída vazia** (limpo) |
| Build web (`flutter build web --release -t lib/main_web.dart`) | ✅ **Compilou sem erros** (`✓ Built build/web`, `52,8s`) |
| APKs Release split `personal` (`--flavor personal -t lib/main_personal.dart`) | ✅ **OK** (`PERSONAL_EXIT=0`, `com.example.app_do_fut`, label `app_do_fut`, `INTERNET` **presente**, assinado com `CN=Android Debug`) |
| APKs Release split `public` (`--flavor public -t lib/main_public.dart`) | ✅ **OK** (`PUBLIC_EXIT=0`, `io.github.enzzodani.peladex`, label `Peladex`, `INTERNET` **ausente**, assinado com keystore definitiva `CN=Peladex`) |

### 4.1 Tabela de APKs de Release (`--split-per-abi`, 26/12/2026)

| Flavor | ABI | Caminho | Bytes | Tamanho (decimal / MiB) | `applicationId` | `INTERNET` | Assinatura (DN / SHA-256) |
|---|---|---|---|---|---|---|---|
| `personal` | `armeabi-v7a` | `build/app/outputs/flutter-apk/app-armeabi-v7a-personal-release.apk` | `30390625` | `30,4 MB` / `28,98 MiB` | `com.example.app_do_fut` | **Presente** | `CN=Android Debug` (`1d4cce0a...b2e6cc1`) |
| `personal` | `arm64-v8a` | `build/app/outputs/flutter-apk/app-arm64-v8a-personal-release.apk` | `32604695` | `32,6 MB` / `31,09 MiB` | `com.example.app_do_fut` | **Presente** | `CN=Android Debug` (`1d4cce0a...b2e6cc1`) |
| `personal` | `x86_64` | `build/app/outputs/flutter-apk/app-x86_64-personal-release.apk` | `34171112` | `34,2 MB` / `32,59 MiB` | `com.example.app_do_fut` | **Presente** | `CN=Android Debug` (`1d4cce0a...b2e6cc1`) |
| `public` | `armeabi-v7a` | `build/app/outputs/flutter-apk/app-armeabi-v7a-public-release.apk` | `30163161` | `30,2 MB` / `28,77 MiB` | `io.github.enzzodani.peladex` | **Ausente** | `CN=Peladex` (`febb16b1...9971ff`) |
| `public` | `arm64-v8a` | `build/app/outputs/flutter-apk/app-arm64-v8a-public-release.apk` | `32409999` | `32,4 MB` / `30,91 MiB` | `io.github.enzzodani.peladex` | **Ausente** | `CN=Peladex` (`febb16b1...9971ff`) |
| `public` | `x86_64` | `build/app/outputs/flutter-apk/app-x86_64-public-release.apk` | `33910888` | `33,9 MB` / `32,34 MiB` | `io.github.enzzodani.peladex` | **Ausente** | `CN=Peladex` (`febb16b1...9971ff`) |

- Permissões `personal`: `android.permission.INTERNET`, `android.permission.USE_BIOMETRIC`, `android.permission.USE_FINGERPRINT`, `com.example.app_do_fut.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`.
- Permissões `public`: `android.permission.USE_BIOMETRIC`, `android.permission.USE_FINGERPRINT`, `io.github.enzzodani.peladex.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` *(sem `INTERNET`)*.
- Assinatura `public` (keystore definitiva): `CN=Peladex, OU=Peladex, O=Enzo Daniel, L=Brasil, ST=BR, C=BR` · SHA-256: `febb16b1a7652fbdbabaf93ea7e4437dcede2bf7430c31936223cecf889971ff`.

---

## 5. Checklist de Testes Manuais (Obrigatório Antes do Merge na `main`)

> **Arquivo de homologação pronto:** `build/homologacao_pelada_raiz.db` (1 grupo, 2 temporadas, 12 jogadores, 3 insígnias personalizadas, 4 peladas, 9 partidas completas, 1 jogador com cosméticos preenchidos para testar o bloqueio).

### Bloco 1 — Instalação e isolamento do app pessoal
- [x] Gerar o APK na branch `feat/fase3-app-publico`:
  - Com split (recomendado para celular): `flutter build apk --release --split-per-abi --flavor public -t lib/main_public.dart` (instalar `build/app/outputs/flutter-apk/app-arm64-v8a-public-release.apk`)
  - Ou universal: `flutter build apk --release --flavor public -t lib/main_public.dart`
- [x] Confirmar que o **Peladex** instala **ao lado** do app pessoal (ícone neutro próprio, sem substituir o App do Fut).
- [x] Conferir nas permissões do Android que o Peladex **não pede permissão de Internet**.
- [ ] Ligar o **Modo Avião** para todo o restante dos testes.

### Bloco 2 — Primeiro uso (onboarding)
- [x] Abrir o **Peladex**: não deve pedir login nem mostrar tela do Supabase.
- [x] Preencher nome do grupo e nome do dono e confirmar a criação.
- [x] Fechar o app completamente e abrir de novo: deve abrir direto no grupo criado, sem repetir o onboarding.

### Bloco 3 — Importar o `.db` de homologação
- [x] Copiar `build/homologacao_pelada_raiz.db` para o celular.
- [x] Ir em **Configurações (engrenagem)** → confirmar que **não aparecem** "Gerenciar Membros", "Solicitações de Entrada" nem "Admin & Debug Cache".
- [x] Abrir **Backup do Banco (.db)** → conferir o aviso de fazer apenas entre partidas.
- [x] Tocar em **Importar banco (.db)**, confirmar no diálogo e selecionar `homologacao_pelada_raiz.db`.
- [x] Confirmar que o app recarrega automaticamente mostrando o grupo **"Pelada Raiz — Homologação"**.

### Bloco 4 — Dashboard, Estatísticas, Ranking e Cartas
- [x] **Aba Início (Dashboard):** conferir cards de resumo (partidas, peladas, jogadores, gols), artilheiro, garçom, maior goleada (`5 x 1`), última pelada e "Atualizações".
- [x] **Temporadas:** alternar entre *Temporada 2026*, *Temporada 2025* e *Histórico geral* e conferir que os filtros atualizam as estatísticas (nota da carta permanece pela história inteira).
- [x] **Ranking e Histórico:** abrir uma pelada (ex.: *Pelada #1* e *Pelada #3*) e conferir placares, escalações, gols, assistências, gol contra e cartões.
- [x] **Carta do jogador (abrir o Enzo):**
  - Rótulos devem aparecer como **RIT, FIN, PAS, DRI, DEF, FIS** (não PAC/SHO/PHY).
  - **Cosméticos desligados:** mesmo com `name_effect = gold`, `golden_ball = true` e `3 estrelas` no `.db`, a carta não deve exibir efeito dourado, Bola de Ouro nem estrelas.
  - Insígnia personalizada (*Artilheiro da Galera*) aparece normalmente.
- [x] **Comparação de jogadores:** comparar 2 jogadores (ex.: Enzo × Lucas) sem erro.

### Bloco 5 — Gestão local e partida real offline
- [x] **Troféus e Insígnias (Configurações):** conferir que aparecem só **Troféus/Insígnias** (sem abas "Efeitos" e "Áudios") e criar 1 insígnia nova.
- [x] **Elenco:** adicionar 1 jogador novo e renomear um jogador existente.
- [x] **Peladas → Nova pelada → Partida:**
  - Conferir nas opções visuais o texto **"cards com estatísticas"** (e não "cards estilo FIFA").
  - Adicionar presentes, iniciar cronômetro, marcar gols/assistência e **Finalizar partida**.
  - Confirmar que salva na hora (sem selo de pendência de internet) e aparece no Histórico, Ranking e Estatísticas.
  - Fechar o app, reabrir e confirmar que a partida nova continua salva.

### Bloco 6 — Exportar `.db` e proteção contra arquivo inválido
- [x] Em **Configurações → Backup → Exportar banco (.db)**, exportar e salvar o arquivo gerado (com a partida nova dentro).
- [x] Tentar importar um arquivo inválido (ex.: uma foto ou `.txt`) → o app deve **recusar com mensagem clara** e manter todos os dados intactos.
- [x] (Opcional) Importar de volta o `.db` recém-exportado e confirmar que a partida nova permanece lá.

### Bloco 7 — Regressão rápida do app pessoal (se compilar o flavor `personal`)
- [ ] Confirmar que `flutter build apk --debug --flavor personal -t lib/main_personal.dart` (ou `--release`) compila e abre o app pessoal normalmente com Supabase.
