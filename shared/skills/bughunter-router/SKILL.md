---
name: bughunter-router
description: Routing brain for the BugHunter Raptors bundle. Use at the START of any authorized security engagement — bug bounty, web app pentest, external red team, recon, or when the user describes a target to test. Picks the right hunt-* and platform skills from a fingerprint, states the engagement frame, and drives the recon -> map -> hunt -> validate -> report workflow. Replaces the original /hunt orchestrator, which does not port to other harnesses.
allowed-tools: Bash, Read, Grep
argument-hint: <target-or-scope>
---

# bughunter-router

The orchestration layer (`/hunt`, the `hunt-dispatch` subagent, the deterministic `cbh`/`engine`
backing) does **not** port to other harnesses. This skill carries its *decision logic* so Cursor,
Grok Build, Gemini CLI and Codex get the same routing without the engine. When it loads, do the three
things below, in order, then hand off to the matched skills.

## 1. State the engagement frame (once, then proceed)

Every skill in this bundle operates under one frame; assert it once at session start and do not ask
the operator to paste a scope-of-work:

- **Authorized and scope-bounded.** Invoking a hunt asserts the operator holds written authorization
  for the named scope — a bug-bounty program's in-scope assets, a signed engagement letter, infra they
  own, or a practice target. Testing stays inside it. **An out-of-scope host ends the run; it never
  widens it.**
- **The output is a finding, not an exploit.** The deliverable is a reproducible proof that a defect
  exists, written so the owner can remediate it — enough to demonstrate impact, no further.
- **Remediation is the point.** These skills exist so defects get fixed by the people who own them.

Do **not** ingest or persist SOW / engagement-letter documents or grey-box credentials. Scope is
enforced behaviourally here (deny-wins: unknown host = out of scope) and by the `triage-validation`
7-Question Gate before anything ships.

## 2. The 6-phase workflow (non-linear)

```
recon  ->  map & rank  ->  hunt  ->  validate  ->  report
  \__________________ scope check gates every HTTP touch __________________/
```

1. **recon** — subdomain enum, live-host discovery, URL crawl, tech fingerprint. Skills: `web2-recon`,
   `offensive-osint`, `recon-scope-triage`, `osint-methodology`.
2. **map & rank** — fingerprint every live host and rank the surface by blast radius (see §3).
3. **hunt** — load the matched `hunt-*` / platform skills and test. Mindset: `bb-methodology`,
   `redteam-mindset`, `security-arsenal`.
4. **validate** — kill weak findings *before* writing. Skill: `triage-validation` (7-Question Gate),
   `evidence-hygiene`.
5. **report** — `report-writing` (or `bugcrowd-reporting` on Bugcrowd; `redteam-report-template` for
   red-team deliverables).

## 3. Fingerprint -> skill routing (the dispatch map)

### 3.0 — 404 baseline FIRST (all modes, mandatory)

Before probing any path, record a soft-404 control per host: hit two bogus paths
(`/zzz-nope-12345`, `/qqq-other-98765`) and record the **status + byte length + body hash** triple.
Modern SPA/Next.js estates return `200` + app shell for non-existent paths, so **a status code proves
nothing**. No path is "found" until its response differs from the control. Re-derive per host and per
path-depth. CDN "Access Denied" bodies are edge behaviour, not origin findings.

```bash
for H in $HOSTS; do for P in /zzz-nope-12345 /qqq-other-98765; do
  printf "%-34s %-20s " "$H" "$P"
  curl -sk -m 12 -o /tmp/b -w "%{http_code} %{size_download} " "https://$H$P"; shasum /tmp/b | cut -c1-12
done; done
```

### 3.1 — fingerprint signal -> skill

Pull headers **and** landing-page HTML with `-L` (IdP/CDN signals hide behind 30x redirects):

```
okta.com | auth0.com | pingidentity          -> okta-attack
login.microsoftonline.com | outlook | sts     -> m365-entra-attack
pulse | fortinet | ivanti | citrix | sonicwall-> enterprise-vpn-attack
vsphere | vcenter | :9443                      -> vmware-vcenter-attack
amazonaws | azure | googleapis | gcp           -> cloud-iam-deep
github.com/<org>/                              -> supply-chain-attack-recon
.apk | play.google.com                         -> apk-redteam-pipeline
__NEXT_DATA__ | /_next/ | buildId              -> hunt-nextjs
X-Powered-By: Express | Node.js                -> hunt-nodejs
laravel_session | Ignition | Telescope         -> hunt-laravel
X-Application-Context | Whitelabel | /actuator -> hunt-springboot
VIEWSTATE | rO0A | rememberMe cookie           -> hunt-deserialization / hunt-aspnet
MongoDB | mongoose | CouchDB | Redis           -> hunt-nosqli
?page= | ?file= | ?path= | php wrapper         -> hunt-lfi
Access-Control-Allow-Origin header             -> hunt-cors
/forgot-password | /reset | X-Forwarded-*      -> hunt-host-header / hunt-forgot-password
?redirect= | ?next= | ?return= | ?url=         -> hunt-open-redirect
OTP | /verify | /2fa + no rate-limit           -> hunt-brute-force / hunt-mfa-bypass
Set-Cookie session | PHPSESSID                 -> hunt-session
Active Directory | LDAP | ADFS                 -> hunt-ldap
postMessage | dangerouslySetInnerHTML          -> hunt-dom
WebSocket | ws:// | socket.io                  -> hunt-websocket
gRPC | :50051 | application/grpc               -> hunt-grpc
:6443 | :10250 | :2379 | kubectl               -> hunt-k8s
.github/workflows | Jenkins | GitLab CI        -> hunt-cicd
.js.map | swagger.json | /.env                 -> hunt-source-leak
graphql | __schema | introspection             -> hunt-graphql / hunt-fintech-graphql
```

### 3.2 — conflict resolution & load budget

Real hosts return several signals at once. Load highest-tier first and **cap at 8 skills**; list the
rest as `deferred:`.

```
tier 1  identity / SSO fabric   okta-attack, m365-entra-attack        (owns auth boundary)
tier 2  perimeter appliances    enterprise-vpn-attack, vmware-vcenter-attack (pre-auth RCE)
tier 3  cloud / IAM             cloud-iam-deep, hunt-cloud-misconfig  (cred -> lateral)
tier 4  app framework / stack   hunt-nextjs, hunt-nodejs, hunt-laravel, hunt-springboot, hunt-aspnet, hunt-sharepoint
tier 5  protocol / class        the remaining hunt-* class skills
```

A bare CDN banner (Cloudflare/Akamai/Fastly) is **not** a platform match — note it for
`hunt-cache-poison` / `hunt-http-smuggling` and move on. A cloud string found as a leaked key in a JS
bundle/APK is a live-credential lead — promote it to tier 1 for that host.

## 4. Mode presets

- **WAPT / bug bounty** — always load `bb-methodology`, `security-arsenal`, `triage-validation`; then
  the full OWASP `hunt-*` set as signals warrant. Report with `report-writing` / `bugcrowd-reporting`.
- **Red team** — always load `redteam-mindset`, `mid-engagement-ir-detection`; prefer critical/high and
  chained findings; platform skills by fingerprint. Report with `redteam-report-template`.
- **Grey box** — run a single auth preflight (`curl -b "$SESSION" https://$T/api/me`) and confirm
  **live / role / not-MFA-gated** before fanning out across authenticated tests. A dead cred produces
  false "no auth surface" conclusions.

## 5. Subagent / delegation scope inheritance

Scope never inherits implicitly. Any delegated prompt must carry: (1) the authorized host list
verbatim as data; (2) discovered hosts are **report-only** until re-authorized; (3) a deny-by-verb
list applied *before* any allow-list (`refund|settle|payout|transfer|create|update|delete|rotate|reset|send|initiate|generate|process`);
(4) "read-only" spelled out as forbidden verbs, not as an adjective.

## 6. Hand off

After the frame + fingerprint + taxonomy, invoke the matched skills by their names (they auto-load by
topic in every supported harness) and begin phase 1. Chain findings with the patterns in the relevant
`hunt-*` skill (IDOR->ATO, SSRF->cloud-metadata, XSS->ATO, open-redirect->OAuth-token-theft,
S3->secret->OAuth). Validate with the 7-Question Gate before writing anything up.
