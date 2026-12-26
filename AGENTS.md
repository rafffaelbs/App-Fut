# App do Fut — Regras do Projeto

Um único código Flutter gera três apps: **personal** (Supabase), **public** (SQLite/drift offline) e **web_readonly** (site somente leitura por token).

## Comunicação
- Responda sempre em **português**, de forma **simples e direta** (o dono do projeto não é muito técnico).

## Antes de qualquer tarefa
- Leia `docs/ARCHITECTURE.md` e `docs/TASKS.md`.
- Leia **apenas o arquivo da fase atual** indicado em `docs/TASKS.md` (ex.: `docs/C-TASK.md`, `docs/F3-TASK.md`).
- Em caso de dúvida, conflito entre documentação e código, ou achado fora do escopo, **pare e registre em `docs/DUVIDAS.md`** (arquivo, linha e o que viu) em vez de decidir sozinho.

## Regras de ouro (não violar)
1. **Isolamento do Supabase:** somente `lib/data/supabase/` e `lib/bootstrap_personal.dart` podem importar `supabase_flutter`. Telas, widgets, serviços e utils dependem apenas de interfaces (`lib/domain/`) e de `AppServices` / `AppFeatures`.
2. **Não alterar fórmulas** dos arquivos `lib/utils/*_calculator.dart`.
3. **Não alterar** nomes de tabelas/colunas do Supabase, policies RLS nem RPCs (salvo exceção explicitamente aprovada na tarefa — e sempre com backup antes, pois o grupo "Fut do INF" tem dados reais de produção).
4. **Não renomear nem alterar chaves de `SharedPreferences`** nem a lógica de proteção contra queda de internet (fila de envio `MatchOutbox`, cache e estado local da partida).
5. **Não adicionar pacotes** ao `pubspec.yaml` sem estar listado na tarefa.
6. **Preservar exatamente os textos** de exceções e mensagens de erro existentes (ex.: `"sem permissão"`).
7. **Uma tarefa = uma branch = commits pequenos.** Antes de finalizar, rodar `flutter analyze`, `flutter test` e o teste de isolamento do Supabase.

## Modo REVISÃO
- Quando o usuário pedir **REVISÃO**, **não edite nenhum arquivo** e **não execute** `git checkout`, `git switch` ou `git stash`: apenas leia, verifique e reporte os achados.
