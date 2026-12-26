# F3-TASK.md — Fase 3: app público offline "Peladex" (🧪 pronta na branch `feat/fase3-app-publico`)

> **Status (26/12/2026 — Onda 3):** Todas as tarefas **T8 a T15** e ajustes **R6 a R11** foram consolidados na branch **`feat/fase3-app-publico`**, a `main` (`0e5f2fc`, com Ondas 1 e 2) foi mesclada (merge `8a27c21` + ajuste de teste `debda37`), **533/533 testes** passando, `flutter analyze` com 0 erros e apenas os 5 warnings conhecidos, build web ok e APKs split de release (`personal` e `public`, este assinado com a keystore definitiva `CN=Peladex`) gerados e inspecionados. Aguardando validação manual final do Enzo antes do merge na `main`.
> Relatório completo + tabela de APKs + checklist de homologação: `docs/RELATORIO_FASE3.md`. Guia de build Android e keystore: `docs/BUILD_PUBLIC_ANDROID.md`.

## Cabeçalho a colar no INÍCIO de todo prompt

```
Contexto: leia docs/ARCHITECTURE.md e docs/INVENTARIO_SUPABASE.md (e docs/INVENTARIO_OFFLINE.md
quando a tarefa tocar fila, cache ou match_screen) antes de começar.
Regras: não mude comportamento visível do app; não altere fórmulas dos calculators,
nomes de tabelas/colunas do Supabase, RLS ou RPCs; não altere chaves de SharedPreferences;
não adicione pacotes; preserve os textos de erro existentes. Se encontrar algo que o
documento não cobre, NÃO decida: registre em docs/DUVIDAS.md (arquivo, linha, o que viu)
e continue com o resto.
Ao terminar: rode `flutter analyze` e `flutter test`, faça commits pequenos e
me diga em 5 linhas o que mudou e o que ficou pendente.
```

## FASE 3 — App público offline "Peladex" (1 grupo)  ·  *consolidada em `feat/fase3-app-publico`*

| # | Tarefa | Status |
|---|---|---|
| T8 | Schema drift (10 tabelas) + `schemaVersion = 1` + migrações + testes em memória | 🧪 pronta |
| T9 | Repositórios locais simples (`Seasons`, `Sessions`, `Players` + `createGhostPlayer`, `Auth`, `Permission`, `ActionLogs`) | 🧪 pronta |
| T10 | Repositórios locais com transação (`Groups`, `SessionArrivals`, `Matches`) + `LocalMatchOutbox` (grava direto, `pending` sempre 0) | 🧪 pronta |
| T11 | Exportar/importar `.db` (`BackupService`, `LocalBackupService` com `VACUUM INTO`, `integrity_check`, `foreign_key_check`, retenção das 3 cópias pré-importação mais recentes, `BackupScreen`) | 🧪 pronta |
| T12 | `bootstrap_public.dart`, `main_public.dart`, auth local fixo (`'local-owner'`), onboarding primeiro uso, Troféus locais | 🧪 pronta |
| T13 | Tema escuro neutro (`NeutralTheme`), `Peladex`, `AppFeatures.public()`, rótulos RIT/FIN/FIS, cosméticos desligados | 🧪 pronta |
| T14 | `LocalCustomBadgesRepository`, `LocalMatchHistoryStore` derivado das tabelas SQLite, e `clearImportedCaches()` | 🧪 pronta |
| T15 | Build Android do Peladex (flavors `public`/`personal`, `personal` release = debug, `public` release = `key.properties` obrigatório, `io.github.enzzodani.peladex`, ícone neutro, sem Firebase/INTERNET) | 🧪 pronta |
