# OmInsights GitHub Organization Security Runbook

Status: Bootstrap hardening executed; exact organization migration later
Last updated: 2026-05-29
Scope: Browser/home setup for OmInsights source control ownership

This runbook records the GitHub ownership and public website setup executed for
OmInsights beta. Current browser/API state shows that
`https://github.com/ominsights` exists as a GitHub user account, not a GitHub
organization. The practical MVP decision is to harden this bootstrap account now,
avoid paid GitHub spend, and migrate to a real exact-brand organization later in
a planned low-change window.

## Lean-Scalable Recommendation

Use GitHub Free now. Do not buy GitHub Team or GitHub Enterprise for beta unless
a specific needed control is blocked.

Bootstrap with:

- Private repos.
- Founder-controlled bootstrap owner.
- MFA required.
- Branch protection when the plan/features allow it.
- Secret scanning and Dependabot alerts.
- One clean organization name that matches the brand.

GitHub Free does not expire and is better than burning a time-limited startup
perk before OmInsights has a team, pilots, or real compliance buyer pressure.
GitHub for Startups can be revisited later, but it is not a day-zero blocker.

## Current Observed State

Checked on 2026-05-06:

- Active GitHub CLI account: `ominsights`.
- `https://github.com/ominsights` resolves as a GitHub user account, not an
  organization.
- Core local repos already point to `github.com/ominsights/...`.
- GitHub public profile is branded:
  - Name: `OmInsights`.
  - Bio: `Source-linked matter readiness for Indian litigation teams.`
  - URL: `https://ominsights.in`.
  - Company: `OmInsights`.
  - Location: `India`.
- GitHub account email is now branded:
  - `founder@ominsights.in` is verified and set as the primary/notification
    email.
  - The original Gmail remains as backup/recovery until Zoho MFA, send/receive,
    and recovery codes are proven stable.
  - GitHub private email protection is enabled.
- Repo visibility:
  - `om-insights-ui`: private.
  - `om-insights-business-service`: private.
  - `om-insights-context-engine`: private.
  - `om-insights-mcp-servers`: private.
  - `om-insights-file-processing`: private.
  - `om-insights-infra`: private.
  - `om-insights-channel-gateway`: private.
  - `ominsights.github.io`: public website repo.
- Default branch mismatch:
  - `om-insights-file-processing` uses `master`.
  - The others use `main`.
- Public trust website repository:
  - Repo: `https://github.com/ominsights/ominsights.github.io`.
  - Visibility: public, required for free GitHub Pages under the current plan.
  - Description: `OmInsights public trust site`.
  - Homepage: `https://ominsights.in`.
  - Issues, Projects, and Wiki are disabled to keep the public website repo from
    becoming a support surface.
  - GitHub Pages source: `main` branch, root path.
  - Custom domain: `ominsights.in`.
  - Pages domain verification: `verified`.
  - HTTPS certificate: approved for `ominsights.in` and `www.ominsights.in`.
  - HTTPS enforcement: enabled by API on 2026-05-06.
- DNS hardening completed for GitHub Pages:
  - Removed Porkbun's default apex parking record.
  - Removed Porkbun's default wildcard parking record.
  - Added GitHub Pages apex `A` records.
  - Added GitHub Pages apex `AAAA` records.
  - Added `www` CNAME to `ominsights.github.io`.
  - Added GitHub Pages verification TXT record and verified it in GitHub.
  - Kept Zoho MX/SPF/DKIM/DMARC mail records intact.
- Browser/API verification:
  - `https://ominsights.in/` serves the trust site.
  - `www.ominsights.in` redirects to the apex domain.
  - GitHub Pages API reports `html_url` as `https://ominsights.in/`.
- Dependabot vulnerability alerts were enabled on all seven core repos on
  2026-05-06.
- Open Dependabot alerts after enabling, before local remediation:
  - `om-insights-ui`: 51 open alerts: 33 high, 14 medium, 4 low.
  - `om-insights-context-engine`: 25 open alerts: 1 critical, 9 high, 12 medium,
    3 low.
  - `om-insights-file-processing`: 5 open alerts: 3 high, 2 medium.
  - `om-insights-business-service`, `om-insights-mcp-servers`,
    `om-insights-infra`, `om-insights-channel-gateway`, and
    `ominsights.github.io`: zero open alerts at the time checked.
- Dependabot automated security updates are enabled on all seven core repos.
- Dependabot vulnerability alerts and automated security updates are also
  enabled on the public `ominsights.github.io` website repo.
- GitHub security-and-analysis API does not expose reliable private-repo secret
  scanning detail under the current free personal-account setup, so do not
  assume private secret scanning is available for free.
- Branch protection for private repos under the current free personal-account
  setup is blocked by GitHub plan limits. GitHub API returned: "Upgrade to
  GitHub Pro or make this repository public to enable this feature." Do not make
  private code public just to get branch protection.

P0 beta risk closed: `om-insights-business-service` is now private. Dependency
remediation has been merged for OmInsights UI, Context Engine, and File
Processing. GitHub's Dependabot API now reports zero open alerts for the OmInsights UI. Context Engine and File Processing remote manifests contain patched
versions, but GitHub may continue to show stale alerts briefly while dependency
graph processing catches up. Post-merge recheck on 2026-05-06 returned UI 0
open alerts, but still returned the old CE 25 / FP 5 counts.

## 2026-05-29 Team Readiness Update

The next guardrail layer is repo-local, because the current setup is still a
private-repo bootstrap account on GitHub Free.

Implemented or planned in active PRs:

- Repo-local `.github/pull_request_template.md` in every private repo.
- Repo-local `.github/CODEOWNERS` in every private repo with the current
  bootstrap default `* @ominsights`.
- Practical CI workflows for Business Service, Context Engine, MCP Server, UI,
  and Infra.
- File Processing keeps its existing CI workflow, with package-install and owner
  placeholder cleanup.
- CodeArtifact package installs in CI use the read-only OIDC role
  `arn:aws:iam::119623945317:role/ominsights-codeartifact-read-prod`, not
  long-lived GitHub secrets.

Branch protection remains intentionally documented instead of enforced. The
GitHub API currently returns the private-repo plan-limit error:
`Upgrade to GitHub Pro or make this repository public to enable this feature.`
Do not make private code public to get branch protection.

Private `.github` default community files are not relied on. GitHub requires the
special `.github` repository to be public for default community-health files to
apply across repositories. Because OmInsights source repos are private during
beta, every repo carries its own PR template.

Upgrade trigger for paid GitHub branch protection or real-org enforcement:

- Second developer joins.
- External contractor gets write access.
- Production CI/CD deployment becomes merge-gated.
- Customer or compliance expectation requires enforced private-branch controls.

Future branch rules when enforcement is available:

- Require PR before merge.
- Require at least 1 approval.
- Require relevant CI status checks to pass.
- Require conversation resolution.
- Block force pushes.
- Block direct deletion of protected branches.
- Keep admin bypass rare and founder-audited.

Security triage cadence:

- High and critical Dependabot PRs are reviewed within 7 days.
- Medium and low Dependabot PRs are batched monthly.
- No stale security PR should remain silent; merge it, close it, or comment with
  the deferral reason and next review trigger.

## Dependency Security Remediation Executed

Executed on 2026-05-06:

- Context Engine:
  - PR #9 merged: refreshed stale `uv.lock` against the existing
    `pyproject.toml` pins.
  - PR #10 merged: upgraded vulnerable transitive packages including `h11`,
    `urllib3`, `starlette`, `python-multipart`, `pytest`, `requests`,
    `langchain-*`, `langgraph-*`, and `orjson`.
  - PR #11 merged: added explicit `cryptography==48.0.0` so all Python marker
    paths resolve away from the vulnerable 46.0.0 lock entry.
  - `uv lock --check` passes.
  - `uv run pytest context_engine/tests` passes on the clean main-based
    dependency-security worktree: 36 tests.
  - Existing unrelated untracked test files were left in place and not reverted.
- File Processing:
  - PR #10 merged into the default `master` branch.
  - Updated runtime requirements for patched `fastapi`, `starlette`, `lxml`,
    `llama-index-core`, `llama-index-embeddings-bedrock`, and `pytest`.
  - Constrained `boto3` and `botocore` to the compatible `1.40.61` family
    required by the upgraded Bedrock embeddings dependency path.
  - `python3 -m pip install --dry-run -r requirements.txt` resolves.
  - `python3 -m pip install --dry-run -r build/requirements.runtime.txt`
    resolves.
  - `python3 -m compileall app.py file_processor` passes.
  - Existing unrelated deleted/modified docs were left in place and not reverted.
- UI:
  - PR #14 merged into `main`.
  - Upgraded Angular runtime/build dependencies from 18.x to 21.2.x without
    product-code or template churn.
  - `npm audit --json` reports zero vulnerabilities.
  - `npm audit --omit=dev --json` reports zero vulnerabilities.
  - `npm run build -- --configuration=production` passes.
  - Residual build warnings remain: unused Angular imports in a few components,
    Sass `@import` deprecation warnings, initial bundle budget exceeded by
    2.81 kB, and `business-workspace.component.scss` exceeded style budget by
    74 bytes.
  - GitHub Dependabot API reports zero open OmInsights UI alerts after PR #14.

## Founder Decision Needed Before Migration

The name `ominsights` is already occupied by the current GitHub user account.
To get a real organization at the exact brand URL, OmInsights must either rename
that user account first or choose a different organization name.

Options:

1. Recommended long-term brand path:
   - Rename the current GitHub user account from `ominsights` to something like
     `ominsights-founder` or `yaswanth-ominsights`.
   - Create a real organization named `ominsights`.
   - Transfer all existing repositories into the organization as-is.
   - Update local remotes only if GitHub redirects are insufficient.
   - Do this in a planned low-change window because username changes and repo
     transfers are sensitive.
2. Fast, low-risk MVP path:
   - Keep the current `ominsights` GitHub user account temporarily.
   - Harden account security.
   - Make all product repos private.
   - Use the account as the bootstrap owner until beta trust/product work is
     stabilized.
   - Create a real org later.
3. Alternate-org path:
   - Create organization `ominsights-in` or `ominsights-ai`.
   - Transfer repos there.
   - Faster than renaming the current user, but weaker brand URL.

Founder call from a top-1% startup operator:

Use the fast, low-risk MVP path for beta readiness unless a team member or
startup-program application requires a real org immediately. The bootstrap
account is now branded, core repos are private, the public Pages repo hosts the
trust site, and paid GitHub is still unnecessary. Schedule the exact-brand org
migration once the current beta readiness queue is not being actively changed.

Do not pay for GitHub Pro/Team just for branch protection while OmInsights is a
solo-founder, no-funding MVP. Use human discipline and protected local workflow
for now. First paid GitHub upgrade trigger: a second developer, external
contractor, CI/CD production deployment, or real customer compliance expectation
that requires enforced private-branch protection.

## Owner Email

Owner email state:

1. `founder@ominsights.in` has been added, verified, and set as primary and
   notification email.
2. The original Gmail address remains as backup/recovery during the transition.
3. Create a private `github-admin@ominsights.in` alias only if OmInsights later
   wants a dedicated admin contact routed into the founder mailbox.

Do not create a long-term company org under a throwaway email unless it can be
cleanly transferred to branded email.

Why this matters: startup programs, cloud vendors, support/escalation, and
future collaborators trust a branded company email more than a bootstrap Gmail.
Changing the GitHub account email does not require changing the username or
local Git remotes.

## Browser Setup Steps If Keeping Current Bootstrap Account

1. [x] Log in to the `ominsights` GitHub account.
2. [ ] Confirm account MFA is enabled.
3. [ ] Confirm account recovery email and phone are founder-controlled.
4. [ ] Confirm no contractor or external person controls the email, password,
   authenticator, or recovery codes.
5. [x] Add and verify `founder@ominsights.in` under GitHub account email
   settings.
6. [x] Set `founder@ominsights.in` as primary and notification email.
7. [x] Keep Gmail as backup recovery during the transition; do not remove it until
   Zoho MFA/recovery is stable.
8. [x] Change `om-insights-business-service` to private before real beta unless
   intentionally open sourced.
9. [ ] Enable secret scanning / push protection where GitHub exposes them for the
   account/repo.
10. [x] Enable Dependabot alerts and security updates for production repos.
11. [ ] Configure branch protection on `main` or `master` when the plan/features
    allow it.
12. [x] Do not enter a card or paid plan unless founder explicitly approves.

Current hard stop: GitHub account MFA/recovery-code work is founder-only because
authenticator QR codes, secrets, recovery codes, and passkeys must not be exposed
through Codex/browser handoffs.

## Public Trust Website State

- [x] Create public `ominsights.github.io` repo.
- [x] Push the trust-site bundle.
- [x] Set repository description and homepage.
- [x] Disable Issues, Projects, and Wiki on the public website repo.
- [x] Enable Dependabot alerts and automated security updates on the public
  website repo.
- [x] Configure custom domain `ominsights.in`.
- [x] Add `CNAME` file in the Pages repo.
- [x] Add GitHub Pages apex `A` records.
- [x] Add GitHub Pages apex `AAAA` records.
- [x] Add `www` CNAME.
- [x] Remove default Porkbun parking records.
- [x] Remove default Porkbun wildcard record.
- [x] Add GitHub Pages verified-domain TXT record.
- [x] Verify `ominsights.in` in GitHub Pages settings.
- [x] Confirm HTTPS certificate approval.
- [x] Enable HTTPS enforcement.
- [x] Recheck the apex HTTP redirect after GitHub/Fastly cache propagation:
  `http://ominsights.in/` now returns `301` to `https://ominsights.in/`.

Why this matters: GitHub explicitly recommends domain verification to prevent
takeover attacks and warns against wildcard DNS records. The wildcard parking
record was removed for that reason.

## Browser Setup Steps If Creating The Real Organization Later

1. Log in to GitHub with founder-controlled account.
2. Confirm account MFA is enabled.
3. If exact org name is required, rename the current user away from `ominsights`
   first.
4. Create organization using confirmed org name.
5. Set billing plan to Free unless GitHub Team is required for private repo
   controls.
6. Set organization display name: `OmInsights`.
7. Set organization email:
   `founder@ominsights.in` or `github-admin@ominsights.in`.
8. Transfer repositories as-is.
9. Add organization avatar/logo later; do not block setup on branding.
10. Configure organization security.

## Organization Security Settings

- [ ] Require two-factor authentication for organization members.
- [ ] Keep at least two trusted owners once there is a real second operator.
- [ ] Do not invite contractors as owners.
- [ ] Disable public member visibility unless there is a reason to expose it.
- [ ] Enable secret scanning where available.
- [ ] Enable push protection where available.
- [ ] Enable Dependabot alerts.
- [ ] Enable Dependabot security updates for production repos.
- [ ] Restrict GitHub Actions permissions to least privilege.
- [ ] Require approval for outside collaborator workflows.
- [ ] Do not store production secrets in repo variables or plain files.
- [ ] Use environment secrets with protected environments where needed.

## Repository Defaults

For each production repo:

- [ ] Default branch: `main`, except `om-insights-file-processing` which still
  uses `master`.
- [ ] Branch protection on the default branch when GitHub plan/features allow it.
- [ ] Require pull request before merge when enforcement is available.
- [ ] Require status checks before merge once CI is stable and enforcement is
  available.
- [ ] Require conversation resolution when enforcement is available.
- [ ] Prevent force pushes when enforcement is available.
- [ ] Prevent branch deletion when enforcement is available.
- [ ] Require signed commits later if it does not slow beta work.
- [x] Add repo-local CODEOWNERS with bootstrap owner `@ominsights`.
- [x] Add repo-local pull request templates; do not rely on private `.github`
  default community files.
- [ ] Keep repo visibility private unless intentionally open sourced.

## Initial Repo Mapping

Existing local repos:

- `om-insights-ui`
- `om-insights-business-service`
- `om-insights-context-engine`
- `om-insights-mcp-servers`
- `om-insights-file-processing`
- `om-insights-infra`

Do not move or rename Git remotes until the founder approves the organization
name and target remote plan.

Current remotes on 2026-05-06:

```text
om-insights-ui       -> git@github.com:ominsights/om-insights-ui.git
om-insights-business-service      -> https://github.com/ominsights/om-insights-business-service.git
om-insights-context-engine        -> git@github.com:ominsights/om-insights-context-engine.git
om-insights-mcp-servers           -> https://github.com/ominsights/om-insights-mcp-servers.git
om-insights-file-processing       -> git@github.com:ominsights/om-insights-file-processing.git
om-insights-infra                 -> https://github.com/ominsights/om-insights-infra.git
```

## As-Is Migration Checklist

Use this if/when repos are transferred from the current `ominsights` user to a
real GitHub organization.

- [ ] Freeze pushes briefly across all OmInsights repos.
- [ ] Confirm each repo has a clean local remote and latest pushed branch.
- [ ] Export or screenshot current repo settings before transfer.
- [ ] Transfer one low-risk repo first, then verify clone, fetch, push, Actions,
  branch protection, secrets, and issue visibility.
- [ ] Transfer remaining repos.
- [ ] Verify local remotes still work or update them explicitly.
- [ ] Verify default branches and protected branches.
- [ ] Verify all repos stay private unless intentionally public.
- [ ] Verify GitHub Actions secrets/environments did not silently break.
- [ ] Verify GitHub Pages publishing repo still works.
- [ ] Update startup-credit, AWS, MongoDB, and website references to the final
  GitHub organization URL.
- [ ] Resume pushes only after all repo URLs and protection settings are clean.

Do not combine the org migration with major production code changes.

## Startup Program Timing

Apply for GitHub for Startups or enterprise credits only after:

- Branded domain exists.
- Company email works.
- GitHub org security is credible.
- Repos are clean and private.
- Pilot story is clear.
- OmInsights has the required partner/accelerator/VC/community eligibility or
  the application clearly accepts bootstrapped founders.

For early beta, GitHub Free is enough if security settings are sane. Do not
start a 12-month GitHub Enterprise-style benefit before there is a real need for
Enterprise controls.

## Founder Mistakes To Avoid

- Creating the org under a contractor's GitHub account.
- Leaving MFA optional.
- Putting AWS/OpenAI/Mongo/Razorpay keys in repo secrets without environment
  discipline.
- Using public repos for pre-beta product code.
- Buying Enterprise before there is a compliance buyer.
- Applying for startup credits before brand/email/website are credible.
- Keeping backend/service repos public by accident.
- Renaming the `ominsights` GitHub user during active coding without a migration
  window.

## Official Sources Checked

- GitHub moving work to an organization:
  <https://docs.github.com/en/account-and-profile/how-tos/account-management/moving-your-work-to-an-organization>
- GitHub transferring a repository:
  <https://docs.github.com/en/repositories/creating-and-managing-repositories/transferring-a-repository>
- GitHub changing username:
  <https://docs.github.com/en/account-and-profile/how-tos/setting-up-and-managing-your-personal-account-on-github/managing-user-account-settings/changing-your-github-username>
- GitHub Free/Team/Enterprise plans:
  <https://github.com/pricing>
- GitHub for Startups:
  <https://github.com/enterprise/startups>
- GitHub Pages custom domain setup:
  <https://docs.github.com/en/pages/configuring-a-custom-domain-for-your-github-pages-site/managing-a-custom-domain-for-your-github-pages-site>
- GitHub Pages domain verification:
  <https://docs.github.com/en/pages/configuring-a-custom-domain-for-your-github-pages-site/verifying-your-custom-domain-for-github-pages>
- GitHub Pages HTTPS:
  <https://docs.github.com/en/pages/getting-started-with-github-pages/securing-your-github-pages-site-with-https>
- GitHub default community-health files:
  <https://docs.github.com/en/communities/setting-up-your-project-for-healthy-contributions/creating-a-default-community-health-file>
