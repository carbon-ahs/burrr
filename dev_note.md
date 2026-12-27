# DEv note

Note for/by human developer. if u are agent, don't touch it.

1. **Dio vs. offline MVP.**  just the local layer now with sync ready to plug in.
2. **`sqflite`** —  sqflite be the source of truth for entries, with an optional sync table
3. **Entry model.** an optional timestamp picker, note, or payment mode already in the schema
4. **"Entry must be effortless."** For the FAB: instant numeric keypad bottom sheet with quick amount chips (e.g. common fees) and save import. put a row as bd currencys notes like +1000, +500, +200, +100, +50. if users presses them money should be added in the entry form.
5. **CSV versioning.** My instinct: include a header row with a schema version and column names (e.g. `version,id,amount,created_at,note`), parse by header name not position, and show a preview/validation step before import. that match what i want.
6. **Data safety across updates.** Standard sqflite migration via `onUpgrade`, plus a backup-before-migration step. 
7. **Platforms.** Android in mvp, iOS too in future, a web version too when my backend/api will up
8. **Dashboard specifics.**  breakdown (e.g. per-day list, bar chart, averages) syncfusion_flutter_charts: ^36.1.30 should be good enough
9. **Package choices.**  localization is not needed. but, i don't want to use sting inside the widgets/screens. agents must handle this.  
10. **FVM / Flutter version.** no Flutter version pinned use whatever installed in this device, and I want tests (unit/bloc with `bloc_test` + `mocktail`) as part of the standard

=======
App has some problems.
1. Newly added entries does not appirs in the all entries screen. 
2. If i dlt/edit any entry from dashboard, no change reflecting in all entry.
3. same is true if dlt/edit any entry from all entries screen, no change reflecting in dashbord.
4. but, if i stop the app and enter again it appears right data in the screens. 
5. soft dlt needs to be removed. delete means dlt from db. thats it