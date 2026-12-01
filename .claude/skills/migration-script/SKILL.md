---
name: migration-script
description: Generate the production SQL file for a merged apaleo EF migration. Never applies it.
disable-model-invocation: true
argument-hint: "<issue | PR | branch> [--from <MigrationId>]"
---

# Migration script

1. Resolve the PR (`gh pr view`). Not merged → stop.
2. The parked `$ROOT/apaleo` must be clean and on master: `git fetch origin && git merge --ff-only origin/master`.
   If that isn't possible, stop and say why. Never switch its branch.
3. Find the PR's new migrations (`gh pr diff <pr> --name-only`, files under `src/Apaleo.Data/Migrations/`
   without `.Designer`). `<from>` is the migration just before the first new one, unless `--from` is given.
4. From `$ROOT/apaleo`:

   ```bash
   dotnet ef migrations script <from> --project src/Apaleo.Data/ --startup-project src/Apaleo.Data/ --output ./Migration.sql
   ```

5. Make `SET statement_timeout = 0;` the first line (no byte-order mark).
6. Report the file path, from → through migration ids, and the PR. Don't commit it, don't run it.
