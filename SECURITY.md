# Security Policy

## Authorized use

BugHunter Raptors is offensive-security *knowledge* tooling. It is intended **only** for assets you
own or have **written authorization** to assess:

- bug-bounty programs' in-scope assets,
- penetration-test engagements with a signed engagement letter / SOW,
- CTF challenges and intentionally vulnerable practice targets,
- your own infrastructure.

Every edition installs an engagement-frame context and the `triage-validation` 7-Question Gate, which
assert authorization and enforce scope (deny-wins: an unknown host is out of scope) before anything is
tested or submitted.

The bundle deliberately **excludes**: weaponizing vulnerabilities against unauthorized targets,
post-exploitation / persistence / lateral-movement tooling, malware development, detection/EDR evasion
tradecraft, and mass-targeting infrastructure.

Using these skills or techniques against systems you are not authorized to test may be illegal and is
not supported by this project.

## Reporting a vulnerability in this project

If you find a security issue in the installers, the converter, or the bundled HackerOne MCP server
(for example a command-injection or path-traversal bug in the tooling itself), please report it
privately rather than opening a public issue:

- Open a [private security advisory](https://github.com/prateek121/bughunter-raptors/security/advisories/new)
  on the repository (preferred), or
- Contact the maintainer [@prateek121](https://github.com/prateek121) on GitHub.

Please include steps to reproduce and the affected file(s). We aim to acknowledge reports within a few
days. Thank you for disclosing responsibly.

## Supported versions

This project is released as versioned snapshots (see [`CHANGELOG.md`](CHANGELOG.md) and
[`VERSION`](VERSION)). Fixes land on the latest version.
