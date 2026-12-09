# Security policy

## Supported versions

Security fixes are made for the latest release of Phalit. Please update to the latest version before reporting a
problem.

## Reporting a vulnerability

Please report security problems privately through GitHub's private vulnerability reporting. Do not open a public
issue.

1. Go to the [Security tab of the Phalit repository](https://github.com/chayantank/phalit/security).
2. Select **Report a vulnerability**.
3. Describe the problem, the affected version and platform, and the steps to reproduce it.

Only the maintainers can see the report. You can expect an acknowledgement within seven days. Once a fix is
released, it will be credited to you in the release notes unless you prefer otherwise.

## Scope

Phalit runs entirely on your device and makes no network connections. Relevant reports include, for example:

- problems that could expose or corrupt the chart database;
- files that could run code or crash the app when imported, such as `.jhd`, CSV or `.kundli.json` files;
- weaknesses in the published installers or release workflow.
