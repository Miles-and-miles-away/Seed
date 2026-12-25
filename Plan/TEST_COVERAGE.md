# Test Coverage

**Status:** Current for the open list. The "Currently Covered" list is
incomplete: it does not name the calculator, quiz, fact game, home and
walkthrough suites.

## Summary

- **Test files and results:** run `flutter test` for the current count.
- **CI:** `.github/workflows/ci.yml` runs `flutter analyze` + `flutter test` on push
  to `development`/`main` and PRs to `development`/`main`, plus Cloud
  Functions lint/build/test and Firestore rules tests against the emulator.
- **Integration tests:** none.

---

## Currently Covered

### App wiring

- [x] `app/router.dart` (redirects)
- [x] `app/main_shell.dart` (celebrations)

### Core utilities

- [x] `core/utils/app_logger.dart`
- [x] `core/utils/auth_error_mapper.dart`
- [x] `core/utils/external_link.dart`
- [x] `core/utils/firestore_converters.dart`
- [x] `core/utils/helpers.dart`
- [x] `core/utils/validators.dart`

### Shared

- [x] `shared/providers/day_change_provider.dart`
- [x] `shared/providers/notification_providers.dart`
- [x] `shared/services/analytics_service.dart`
- [x] `shared/services/fcm_service.dart`
- [x] `shared/services/notification_service.dart`
- [x] `shared/services/streak_service.dart`
- [x] `shared/widgets/empty_state.dart`
- [x] `shared/widgets/error_display.dart`
- [x] `shared/widgets/level_progress_bar.dart`
- [x] `shared/widgets/skeleton_line.dart`
- [x] `shared/widgets/stat_card.dart`

### Actions

- [x] `features/actions/data/datasources/action_library_remote_datasource.dart`
- [x] `features/actions/data/datasources/action_log_remote_datasource.dart`
- [x] `features/actions/data/models/action_log_model.dart`
- [x] `features/actions/data/models/action_model.dart`
- [x] `features/actions/data/repositories/action_log_repository.dart`
- [x] `features/actions/domain/constants/action_icons.dart`
- [x] `features/actions/domain/enums/action_category.dart`
- [x] `features/actions/domain/enums/action_sort_option.dart`
- [x] `features/actions/presentation/providers/actions_providers.dart`
      (state notifiers, filter, sort logic)
- [x] `features/actions/presentation/screens/action_log_screen.dart`
- [x] `features/actions/presentation/utils/handle_action_tap.dart`
- [x] `features/actions/presentation/widgets/action_card.dart`
- [x] `features/actions/presentation/widgets/action_log_confirmation_dialog.dart`
- [x] `features/actions/presentation/widgets/action_science_bottom_sheet.dart`
- [x] `features/actions/presentation/widgets/action_category_tabs.dart`
- [x] `features/actions/presentation/widgets/action_log_item.dart`
- [x] `features/actions/presentation/widgets/action_sort_dropdown.dart`
- [x] `features/actions/presentation/widgets/learn_only_info_dialog.dart`
- [x] `features/actions/presentation/widgets/points_animation_overlay.dart`
- [x] `features/actions/presentation/widgets/sdg_filter_chips.dart`

### Auth

- [x] `features/auth/data/datasources/auth_remote_datasource.dart`
- [x] `features/auth/data/datasources/user_remote_datasource.dart`
- [x] `features/auth/data/models/app_user_model.dart`
- [x] `features/auth/data/repositories/auth_repository.dart`
- [x] `features/auth/presentation/providers/auth_providers.dart`
- [x] `features/auth/presentation/screens/email_verification_screen.dart`
- [x] `features/auth/presentation/screens/login_screen.dart`
- [x] `features/auth/presentation/screens/register_screen.dart`
- [x] `features/auth/presentation/widgets/auth_text_field.dart`
- [x] `features/auth/presentation/widgets/social_sign_in_button.dart`

### Challenge

- [x] `features/challenge/data/challenge_templates_data.dart` (loader)
- [x] `features/challenge/domain/models/active_multi_day_challenge.dart`
- [x] `features/challenge/domain/models/challenge_templates.dart`
- [x] `features/challenge/domain/services/challenge_selection_service.dart`
- [x] `features/challenge/presentation/providers/challenge_providers.dart`
      (derived state + dialog/streak providers)
- [x] `features/challenge/presentation/screens/challenges_screen.dart`
- [x] `features/challenge/presentation/widgets/daily_challenge_card.dart`
- [x] `features/challenge/presentation/widgets/multi_day_challenge_card.dart`

### Eco-Dex

- [x] `features/eco_dex/data/eco_dex_entries_data.dart`
- [x] `features/eco_dex/data/models/eco_dex_category_model.dart`
- [x] `features/eco_dex/data/models/eco_dex_condition_model.dart`
- [x] `features/eco_dex/data/models/eco_dex_entry_model.dart`
- [x] `features/eco_dex/domain/services/condition_evaluator.dart`
- [x] `features/eco_dex/presentation/providers/eco_dex_providers.dart`
      (discovered list, count, de-dup)
- [x] `features/eco_dex/presentation/widgets/eco_dex_entry_card.dart`
- [x] `features/eco_dex/presentation/widgets/eco_dex_entry_image.dart`
- [x] `features/eco_dex/presentation/widgets/eco_dex_entry_sheet.dart`
- [x] `features/eco_dex/presentation/widgets/eco_dex_locked_sheet.dart`
- [x] `features/eco_dex/presentation/widgets/eco_dex_progress_header.dart`

### Eco-Fact

- [x] `features/eco_fact/data/eco_facts_data.dart`
- [x] `features/eco_fact/data/models/eco_fact_model.dart`
- [x] `features/eco_fact/presentation/providers/eco_fact_providers.dart`
      (and the gating logic, in `eco_fact_gating_test.dart`)
- [x] `features/eco_fact/presentation/screens/eco_fact_screen.dart`
- [x] `features/eco_fact/presentation/screens/eco_fact_detail_screen.dart`
- [x] `features/eco_fact/presentation/widgets/eco_fact_card.dart`
- [x] `features/eco_fact/presentation/widgets/mail_icon_button.dart`
- [x] `features/eco_fact/presentation/widgets/mail_list_tile.dart`

### Home

- [x] `features/home/presentation/screens/home_screen.dart`

### Mascot

- [x] `features/mascot/data/mascot_species_loader.dart`
- [x] `features/mascot/data/models/egg_model.dart`
- [x] `features/mascot/data/models/evolution_stage_model.dart`
- [x] `features/mascot/data/models/mascot_model.dart`
- [x] `features/mascot/data/models/mascot_species_model.dart`
- [x] `features/mascot/data/repositories/mascot_repository.dart`
- [x] `features/mascot/data/services/egg_hatching_service.dart`
- [x] `features/mascot/presentation/providers/mascot_providers.dart`
- [x] `features/mascot/presentation/screens/mascot_screen.dart`
- [x] `features/mascot/presentation/screens/mascot_selection_screen.dart`
- [x] `features/mascot/presentation/widgets/egg_progress_widget.dart`
- [x] `features/mascot/presentation/widgets/mascot_display.dart`

### Profile

- [x] `features/profile/presentation/providers/profile_providers.dart`
- [x] `features/profile/presentation/screens/profile_screen.dart`

### Progress

- [x] `features/progress/data/models/daily_summary_model.dart`
- [x] `features/progress/data/repositories/progress_repository.dart`
- [x] `features/progress/domain/entities/calendar_day_data.dart`
- [x] `features/progress/presentation/providers/progress_providers.dart`
      (SelectedMonth notifier, goal target selectors)
- [x] `features/progress/presentation/screens/progress_screen.dart`
- [x] `features/progress/presentation/widgets/calendar_day_cell.dart`
- [x] `features/progress/presentation/widgets/daily_target_picker.dart`
- [x] `features/progress/presentation/widgets/day_detail_bottom_sheet.dart`
- [x] `features/progress/presentation/widgets/progress_calendar.dart`
- [x] `features/progress/presentation/widgets/rainbow_sun_painter.dart`
- [x] `features/progress/presentation/widgets/rainbow_sun_widget.dart`

### SDG

- [x] `features/sdg/data/sdg_data.dart`
- [x] `features/sdg/data/sdg_goals_loader.dart`
- [x] `features/sdg/data/sdg_resources.dart`
- [x] `features/sdg/data/sdg_resources_data.dart` (loader)
- [x] `features/sdg/data/sdg_targets.dart`
- [x] `features/sdg/data/sdg_targets_loader.dart`
- [x] `features/sdg/domain/models/sdg_stats.dart`
- [x] `features/sdg/presentation/providers/sdg_stats_provider.dart`
      (and `sdg_related_actions`)
- [x] `features/sdg/presentation/screens/sdg_detail_screen.dart`
- [x] `features/sdg/presentation/widgets/sdg_carousel.dart`
- [x] `features/sdg/presentation/widgets/sdg_actions_grid.dart`
- [x] `features/sdg/presentation/widgets/sdg_progress_chart_viewer.dart`
- [x] `features/sdg/presentation/widgets/sdg_impact_card.dart`
- [x] `features/sdg/presentation/widgets/sdg_resources_list.dart`
- [x] `features/sdg/presentation/widgets/sdg_targets_section.dart`

### Settings

- [x] `features/settings/data/legal_content.dart`
- [x] `features/settings/data/models/action_reminder_model.dart`
- [x] `features/settings/data/models/user_settings_model.dart`
- [x] `features/settings/data/repositories/settings_repository.dart`
- [x] `features/settings/presentation/providers/settings_providers.dart`
- [x] `features/settings/presentation/screens/about_screen.dart`
- [x] `features/settings/presentation/screens/account_settings_screen.dart`
- [x] `features/settings/presentation/screens/language_settings_screen.dart`
- [x] `features/settings/presentation/screens/reminders_screen.dart`
- [x] `features/settings/presentation/screens/settings_screen.dart`
- [x] `features/settings/presentation/widgets/action_reminder_sheet.dart`
- [x] `features/settings/presentation/widgets/settings_section.dart`
- [x] `features/settings/presentation/widgets/settings_tile.dart`
- [x] `features/settings/presentation/widgets/streak_milestone_dialog.dart`

---

## Future Coverage Checklist

Ordered by priority. The biggest gap is integration tests: the
repository has none.

### Tier 1 -- Integration tests

- [ ] Log-an-action flow end-to-end.
- [ ] Sign-up -> email verification -> mascot selection.
- [ ] Calendar month view reflects logged actions.

### Tier 2 -- App wiring

- [ ] `app/main_shell.dart` -- bottom-nav routing.
- [ ] `app/app.dart` -- theme/locale wiring.

### Tier 3 -- Screens and sections with no test reference

- [x] `features/actions/presentation/screens/action_history_screen.dart`
- [x] `features/eco_dex/presentation/screens/eco_dex_screen.dart`
- [x] `features/eco_dex/presentation/widgets/eco_dex_category_section.dart`
- [ ] `features/mascot/presentation/widgets/mascot_collection_section.dart`
- [x] `features/settings/presentation/screens/legal_document_screen.dart`
- [x] `features/settings/presentation/screens/privacy_policy_screen.dart`
- [x] `features/settings/presentation/screens/terms_of_service_screen.dart`

### Tier 4 -- Covered only through other tests

Low value. Each file runs in the test of another file and has no test
of its own.

- [ ] `egg_discovery_celebration.dart`, `egg_hatching_celebration.dart`,
      `evolution_celebration.dart`
- [ ] `zero_co2_action_ids.dart`
- [ ] `eco_dex_entry_state.dart`
- [ ] `package_info_provider.dart`

---

## Patterns to Follow

- **Firestore tests:** `fake_cloud_firestore` — see
  `test/features/mascot/data/repositories/mascot_repository_test.dart` or
  `test/features/actions/data/repositories/action_log_repository_test.dart`
  for the transaction-heavy case.
- **Mocked collaborators:** `mocktail` — see
  `test/features/settings/data/repositories/settings_repository_test.dart`
  or `test/features/auth/data/repositories/auth_repository_test.dart`.
- **Riverpod provider tests:** build a `ProviderContainer` with overrides.
  See `test/features/actions/presentation/providers/actions_providers_test.dart`
  for the filter-and-sort pattern.
- **Asset-loader tests:** call `TestWidgetsFlutterBinding.ensureInitialized()`
  and assert on the real bundled JSON (see
  `test/features/sdg/data/sdg_goals_loader_test.dart`).
- **Mocktail gotchas:**
  - Never call a helper that uses `when()` inside another `when(...).thenReturn(...)`
    — that triggers "Cannot call when within a stub response". Build the mock
    subject first.
  - `fake_cloud_firestore` does not honour `update(field, <empty map>)` cleanly
    — assert on a distinguishable side-effect instead.
- **Style:** 88-char line limit, no emojis, only *why* comments.

## Verification

```bash
flutter test test/path/to/new_test.dart   # single file
flutter test                              # full suite
flutter analyze
```
