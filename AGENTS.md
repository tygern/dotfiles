# Agent notes

- Keep setup scripts simple and safe to rerun. Don't add flags or dependencies without a clear benefit.
- Prefer a checklist entry to fragile automation. Keep manual steps in `manual-steps.txt` or `headless-steps.txt`, not here.
- Present options and wait for approval before non-trivial changes. Commit and push each logical change together with a concise message.

## Verifying macOS preferences

- Don't guess preference keys or types. For uncertain settings, compare the plist before and after changing the setting in the UI on a clean account. Update only the relevant entries.
- Not every keyboard shortcut is a symbolic hotkey. Check KeyboardSettings’ `DefaultShortcutsTable.xml` for system actions. For Services, check the providing app’s `NSServices` declarations and the user's `pbs` → `NSServicesStatus` overrides.
