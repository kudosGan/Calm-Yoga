# Yoga website and class booking app (one teacher)

Flutter, one codebase for Android, iOS, web and desktop. Read `PROGRESS.txt` and `TODO_LATER.txt` first.

## Rules
- Keep booking, calendar and access logic (`lib/logic`, `lib/repository`) separate from screens. Keep code simple.
- Run `flutter analyze` and `flutter test` before each save.
- Keep `PROGRESS.txt`, `TODO_LATER.txt` and a notes file per step in `notes/`.
- Blocked or expired students cannot book or see join links. `firestore.rules` enforces this on the server; change it together with `lib/logic` and run `node tool/server_check.mjs`.
- `firebase_keys.json` is never committed.
- The join link is a plain text field. Do not hard-code Ekam (the name lives only in `lib/config.dart`).
- One menu (Home, Calendar, Poses, Teacher, My classes, Admin) on every page; at most two taps to any page.
- Calm look, simple wording, large buttons, readable text and good contrast.
- Keep the Home page short. Pose pictures live on the Poses page.
- Light and fast: small images, load only what a page needs, no heavy animations, no unnecessary server requests.

## Commits
- Never add `Co-Authored-By`, contributor or "Generated with" lines to commit messages or pull requests.

## Save trigger
When the user says "continue later", "let's do later", "do it later", "stop for today" or "save", do all of this without asking again:

1. Finish or safely pause the current step. Update `PROGRESS.txt`, `TODO_LATER.txt` and the current step's notes file.
2. Make sure `.gitignore` exists and excludes: `build/`, `.dart_tool/`, `.flutter-plugins*`, `data/`, `checkpoints/`, `venv/`, `.venv/`, `pycache/`, `*.pt`, `*.pth`, `.env`, and any file with keys, tokens or passwords. Never commit those.
3. Run `git status`, then `git add` the safe files only.
4. Commit with a clear message, e.g. "Step 05: admin page + notes".
5. Normal `git push`; never force-push.
6. Show the commit message and confirm the push worked. If it fails (login, network, wrong URL), explain why and how to fix it. Do not retry in a loop.
