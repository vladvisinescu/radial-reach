# Optional RV API integration

The Y entry/exit shortcuts use RVInteriorAPI v1 capability checks, copied room and
vehicle identities and fresh eligibility. Dispatch repeats eligibility through
RV-owned request methods; server validation is unchanged. X retains the loaded
room switch and native light action. Missing providers/capabilities omit these
shortcuts. Native vehicle actions are still imported normally, including the
upstream RV radial; no callback/texture matching is used for shortcut discovery.
Native SP/MP, Deck Y/X, mouse/controller focus and 1280×800 acceptance remain
pending for this migration.
