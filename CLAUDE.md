@AGENTS.md

## Build numbers

The build number always goes up by 1 for every App Store Connect upload. Never restart it at 1 for a new version.

- **Next build: 27**
- Last upload: 1.6.2 (26), 1 January 2027. RunCheck had 26 uploads by then (24 completed, 2 failed).
- Before uploading, set `CURRENT_PROJECT_VERSION` in `project.yml` (app and widget targets, keep them equal) to the next build number, and regenerate the Xcode project.
- After uploading, update "Next build" and "Last upload" here. A failed upload also uses up its number.
