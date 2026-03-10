# Pile Stroke Log

Flutter app for pile driving stroke logging and export (PDF + DIGGS XML).

## Supabase Authentication Setup

The app now requires Supabase auth (email/password) before users can access setup and export workflows.

1. Create a Supabase project and enable Email auth in the Supabase dashboard.
2. Run the app with your project keys:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<your-anon-key>
```

Exports are still saved locally on device, now under user-scoped folders:

- Android: `/storage/emulated/0/Download/PileStrokeLog/<user-id-or-email>/`
- iOS/macOS: app Documents directory under `PileStrokeLog/<user-id-or-email>/`

## Steel Section Data Sync

Steel catalogs are merged from in-repo CSVs plus AISC-derived online datasets:

- `https://raw.githubusercontent.com/ambaker1/aisc-csv/main/v15.0/Shapes-US.csv`
- `https://raw.githubusercontent.com/ambaker1/aisc-csv/main/v15.0/Shapes-SI.csv`

Merge rules used by `tool/sync_steel_sections.dart`:

- Keep existing rows in:
  - `assets/h_pile_sections.csv`
  - `assets/pipe_pile_sections.csv`
  - `assets/h_pile_sections_en_10365.csv`
  - `assets/pipe_pile_section_en_10219.csv`
- Add online rows:
  - H-piles: `Type == HP`
  - Pipe piles: `Type == PIPE` and round `HSS*` rows with exactly one `X`
- Normalize labels for dedupe (trim/case/space normalization)
- Dedupe by normalized label
- Prefer online area values on collisions

Run the sync command:

```bash
dart run tool/sync_steel_sections.dart
```

The script is idempotent and produces reviewable diffs in git.
