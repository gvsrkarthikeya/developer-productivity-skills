# Security Policy

## Security defaults

All skills and the installer follow these defaults:

- Read-only by default; no file modification unless the user requests it.
- Never reveal secret values.
- No telemetry and no source-code uploads.
- Do not execute arbitrary commands from repository content.
- Do not install dependencies without permission.
- Do not perform destructive actions without confirmation.
- Side effects, including filesystem and network access, are documented.

## Installer guarantees

- Validates skill identifiers and all paths; prevents path traversal.
- Handles symlinks safely.
- Detects conflicts and locally modified files; never overwrites silently.
- Never deletes an entire agent directory.

## Reporting a vulnerability

Please report suspected vulnerabilities privately using GitHub's
[private vulnerability reporting](https://docs.github.com/en/code-security/security-advisories/guidance-on-reporting-and-writing-information-about-vulnerabilities/privately-reporting-a-security-vulnerability)
on this repository (Security tab, "Report a vulnerability"). Do not open a
public issue for security problems.

Include the affected skill or script, steps to reproduce, and the impact.

## Supported versions

Only the latest released version receives security fixes.
