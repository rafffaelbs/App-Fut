---
name: executar-tarefa
description: >-
  Use esta skill quando o usuário pedir para executar uma tarefa do App do Fut
  (ex.: C1, C5, T8, T9, correções ou novas funcionalidades listadas em docs/TASKS.md
  ou nos arquivos de fase como docs/C-TASK.md e docs/F3-TASK.md).
---

# Executar Tarefa do App do Fut

Siga este passo a passo para executar qualquer tarefa com segurança, sem quebrar o app personal, o site web ou a proteção offline.

## 1. Preparação e leitura
1. Leia `docs/ARCHITECTURE.md` e `docs/TASKS.md`.
2. Abra **somente o arquivo da fase atual** (conforme tabela em `docs/TASKS.md`) e localize o prompt da tarefa.
3. Confira a branch atual com `git branch --show-current` e `git status -sb`.
   - Cada tarefa deve rodar na branch indicada pelo arquivo da fase (uma tarefa = uma branch = commits pequenos).
   - Se houver arquivos modificados inesperados na branch atual, avise o usuário antes de trocar de branch.

## 2. Regras durante a implementação
- **Isolamento do Supabase:** nunca importe `supabase_flutter` fora de `lib/data/supabase/` e `lib/bootstrap_personal.dart`. Use `lib/domain/` e `AppServices` / `AppFeatures`.
- **Calculators intocados:** não altere fórmulas em `lib/utils/*_calculator.dart`.
- **Banco e offline protegidos:** não altere tabelas/colunas/RLS/RPCs do Supabase, chaves de `SharedPreferences` nem a fila/cache offline (`MatchOutbox`), salvo instrução explícita na tarefa.
- **Pacotes:** não adicione dependências no `pubspec.yaml` sem estar na tarefa.
- **Mensagens de erro:** preserve os textos existentes (ex.: `"sem permissão"`).
- **Web vs App:** lembre que `match_screen` não existe na web somente leitura.
- **Fora do escopo ou dúvida:** não improvise. Registre em `docs/DUVIDAS.md` com arquivo, linha e descrição curta.

## 3. Validação obrigatória antes de encerrar
Execute os três comandos abaixo na raiz do projeto:

1. **Isolamento do Supabase** (a saída precisa ser **vazia**):
   ```bash
   grep -rl "supabase_flutter" lib | grep -v "^lib/data/supabase/" | grep -v "^lib/bootstrap_personal.dart"
   ```
2. **Análise estática** (precisa ter 0 erros):
   ```bash
   flutter analyze
   ```
3. **Suíte de testes** (todos devem passar):
   ```bash
   flutter test
   ```

## 4. Entrega para o usuário
- Explique em **português simples** o que foi feito e quais arquivos mudaram.
- Informe o resultado das três verificações acima.
- Se a tarefa exigir teste manual no celular, modo avião, SQL ou site web, liste um checklist curto e fácil de seguir.
