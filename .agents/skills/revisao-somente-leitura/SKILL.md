---
name: revisao-somente-leitura
description: >-
  Use esta skill quando o usuário pedir REVISÃO de código, revisão de uma tarefa,
  auditoria de branch ou verificação de mudanças sem editar nenhum arquivo.
---

# Revisão Somente Leitura (App do Fut)

Esta skill garante uma revisão segura e padronizada, sem alterar nada no repositório.

## Restrições absolutas
- **NÃO edite, crie nem apague** nenhum arquivo do projeto.
- **NÃO execute** `git checkout`, `git switch`, `git stash`, `git reset`, `git commit` ou qualquer comando que altere arquivos ou o estado do git.
- Use apenas leitura de arquivos e comandos de inspeção (`git status`, `git diff`, `git log`, `grep`, `flutter analyze`, `flutter test`).

## Passo a passo da revisão
1. Leia `docs/ARCHITECTURE.md` e o prompt da tarefa no arquivo da fase correspondente (ex.: `docs/C-TASK.md`).
2. Inspecione o que mudou com `git status -sb` e `git diff` (ou `git log -n 5` / `git show` se já estiver commitado).
3. Verifique cada item das regras de ouro:
   - **Isolamento do Supabase:** rode `grep -rl "supabase_flutter" lib | grep -v "^lib/data/supabase/" | grep -v "^lib/bootstrap_personal.dart"` (tem que retornar vazio).
   - **Calculators:** nenhuma fórmula alterada em `lib/utils/*_calculator.dart`.
   - **Supabase:** nenhuma mudança indevida em tabelas, colunas, RLS ou RPCs (atenção especial a subconsultas em policies de `players` que causam erro `42P17`).
   - **Offline e SharedPreferences:** nenhuma chave renomeada e nenhuma quebra na fila `MatchOutbox` ou cache.
   - **Pacotes:** nenhuma dependência inesperada no `pubspec.yaml`.
   - **Textos de erro:** mensagens existentes preservadas.
   - **Separar flavors:** `web_readonly` não pode depender de `match_screen` ou ações de escrita.
4. Se apropriado, rode `flutter analyze` e `flutter test` para confirmar que nada quebrou.

## Formato do relatório
Responda em **português simples**, organizando em três blocos:
1. **Problemas críticos (impedem aprovar):** bugs, violações de regras de ouro ou risco de perda de dados.
2. **Pontos de atenção / dúvidas:** melhorias opcionais ou itens para registrar em `docs/DUVIDAS.md`.
3. **Veredito:** se está pronto para seguir ou o que precisa ajustar antes.
