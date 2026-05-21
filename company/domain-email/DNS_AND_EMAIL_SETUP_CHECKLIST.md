# OmInsights DNS And Email Setup Checklist

Status: Executed for Zoho Mail; mailbox tests complete; India data-center cleanup pending
Last updated: 2026-05-07
Scope: Browser/home setup after `ominsights.in` purchase

This is an execution note for the beta readiness tracker. It is not legal,
tax, or security advice, and it is not an authoritative architecture playbook.
If anything here becomes durable OmInsights operating law, propose it
separately for the appropriate `.ai-playbooks/` file.

## Decision Summary

For India-first beta, the domain and email goal is credibility and reliable
delivery, not enterprise polish.

- Domain: `ominsights.in`
- Registrar: Porkbun for MVP cost control and clean DNS management
- Public trust target: branded email before beta invites, support replies,
  data notices, invoices, or Razorpay live activation
- Default DNS owner: founder-controlled registrar account with MFA
- Company name fields: keep personal/founder until the Pvt Ltd entity and
  registered office are ready, then update deliberately
- Email provider decision: Zoho Mail Free is the active MVP choice because it
  gives real branded mailboxes without recurring spend. Microsoft 365 remains a
  later upgrade path after paid beta or operational need justifies it.

## Item 2: Registrar, DNS, Recovery, And Renewal

Complete immediately after domain purchase.

- [ ] Confirm cart and purchase receipt show only `ominsights.in`.
- [ ] Save registrar invoice/receipt for CA records.
- [ ] Turn on app-based MFA for the Porkbun account.
- [ ] Save one-time recovery codes outside the repo and outside screenshots.
- [ ] Confirm primary account email is founder-controlled.
- [ ] Add a backup/recovery email only if it is founder-controlled.
- [ ] Confirm domain auto-renewal is enabled.
- [ ] Confirm renewal payment method is founder-controlled.
- [ ] Confirm domain lock/transfer lock is enabled if Porkbun exposes it.
- [ ] Do not add hosting, email hosting, domain packs, or extra TLD upsells.
- [ ] Keep registrant contact details verifiable for `.IN`.
- [ ] Schedule a quarterly check: registrar login works, MFA works, card works,
  auto-renewal still on, contact details still valid.

Why this matters: losing domain access breaks website, email, password resets,
AWS/Mongo startup program credibility, support, and invoices.

Official reference:

- Porkbun app-based two-factor setup:
  <https://kb.porkbun.com/article/19-how-to-enable-two-factor-authentication>
- Porkbun 2FA product page:
  <https://porkbun.com/products/two_factor_authentication>

## Item 3: Company Email Workspace Decision

Do not start paid beta from Gmail. Use branded domain email before inviting real
lawyer beta users with live matter data.

MVP decision:

- Provider: Zoho Mail.
- Plan: Zoho Mail Free.
- Cost: no recurring email spend at beta-prep stage.
- Limits to remember: one custom domain, up to 5 users, 5 GB/user, web-only
  access. Upgrade only when those limits hurt real operations.
- First mailbox: `founder@ominsights.in`.
- Public aliases routed to the first mailbox:
  - `hello@ominsights.in`
  - `support@ominsights.in`
  - `privacy@ominsights.in`
  - `security@ominsights.in`
  - `billing@ominsights.in`
  - `grievance@ominsights.in`

Important cleanup before real-data or paid beta: Zoho Mail works for safe demo
continuity, but the Zoho Accounts data-center posture was found to be United
States and the visible Zoho timezone was still `America/New_York`. Request
migration to the India data center through Zoho's migration team or recreate
the organization in India if migration is not practical.

Recommended default:

- Use one real mailbox for `founder@ominsights.in`.
- Route public aliases/groups into that mailbox at first.
- Keep `admin@ominsights.in` as a future admin-only identity after the tenant is
  stable; do not use it as the human support identity.
- Use `noreply@ominsights.in` only for transactional sending after SPF, DKIM,
  DMARC, and unsubscribe expectations are configured.
- Avoid paid inboxes pre-beta.

## Zoho Mail Free Option

Good when founder priority is zero recurring cost with credible custom-domain
email for India-first beta.

Official signals checked on 2026-05-06:

- Zoho Mail Free supports one custom domain.
- Zoho Mail Free supports up to 5 users.
- Each user gets 5 GB mailbox storage.
- The free plan is web-only; IMAP/POP/mobile-client style workflows may require
  a paid upgrade.

Official references:

- <https://www.zoho.com/mail/custom-domain-email.html>
- <https://www.zoho.com/mail/help/adminconsole/subscription.html>
- <https://www.zoho.com/mail/zohomail-pricing.html>

Founder judgment:

- Choose Zoho Mail Free now.
- Do not pay for Microsoft 365 just to look professional during MVP.
- Upgrade later if deliverability, admin, storage, mobile/client access, or team
  workflow limitations become real beta friction.

## Google Workspace Option

Good when the founder wants Gmail-native operations, Drive/Docs habits, and
the least training overhead.

Official India page signals checked on 2026-05-06:

- Google Workspace supports custom business email on all plans.
- Business Starter includes 30 GB pooled storage per user.
- Starter, Standard, and Plus are capped at 300 users.
- Google lists a 14-day trial.
- Pricing shown varied by official page/localization:
  - India marketing page showed an introductory Starter price of
    `INR 160.65/user/month` with one-year commitment or
    `INR 193.38/user/month` monthly, plus conditions.
  - The generic pricing page showed Starter at `USD 7/user/month`.
  - Final price must be verified at checkout before purchase.

Official references:

- <https://workspace.google.com/intl/en_in/>
- <https://workspace.google.com/pricing.html?hl=en-IN>
- SPF setup: <https://support.google.com/a/answer/33786>

Founder judgment:

- Choose Google Workspace if Gmail speed and habit matter more than the lowest
  rupee cost.
- For OmInsights beta, Google is credible with Indian lawyers and SMBs.
- Do not buy Business Standard/Plus unless storage, Vault, or compliance needs
  are already real.

## Microsoft 365 Option

Good when lowest recurring cost, Exchange admin controls, and 1 TB/user storage
matter more than Gmail-native operations.

Official India page signals checked on 2026-05-06:

- Microsoft 365 Business Basic supports custom business email.
- Business Basic includes identity/access management up to 300 users.
- Business Basic includes 1 TB cloud storage per user.
- India pricing shown:
  - Business Basic with Teams: `INR 145/user/month`, annual commitment,
    GST extra.
  - Monthly Business Basic was shown at `INR 174/user/month`.
  - Microsoft's pricing page exposes a `Plans without Teams` filter, but the
    static official page checked here did not expose a stable no-Teams INR
    price in the captured text. Verify the exact no-Teams price at checkout
    before purchase.

Official references:

- <https://www.microsoft.com/en-in/microsoft-365/business/microsoft-365-business-basic>
- <https://www.microsoft.com/en-in/microsoft-365/business/microsoft-365-plans-and-pricing>
- <https://learn.microsoft.com/en-us/microsoft-365/admin/setup/signup-business-basic>
- Mail flow/authentication guidance:
  <https://learn.microsoft.com/en-us/exchange/mail-flow-best-practices/mail-flow-best-practices>

Founder judgment:

- Delay Microsoft 365 for now.
- Revisit Business Basic after paid beta, GST/billing cleanup, or team
  operations make the recurring cost worth it.
- If Microsoft is chosen later, prefer Business Basic without Teams if checkout
  offers it.
- Do not buy Copilot bundles or Business Premium for beta.

## Item 4: DNS Records After Provider Choice

Exact Zoho values are generated after organization/domain setup. Prepare these
before sending any external beta email.

- [x] Add `ominsights.in` in Zoho Mail Admin Console.
- [x] Add Zoho's domain-verification TXT record at Porkbun.
- [x] Add MX records shown by Zoho Mail.
- [x] Add SPF TXT record at apex with the Zoho include value shown by Zoho.
- [x] Generate DKIM in Zoho Mail and add the generated TXT record in Porkbun.
- [x] DMARC TXT record at `_dmarc.ominsights.in`.
- [x] Mailbox aliases/groups routed to founder/admin after founder approval.
- [ ] Recovery email routing tested.
- [ ] Test send to Gmail, Outlook, and a non-Google business inbox.
- [ ] Test receive to `support@`, `privacy@`, `billing@`, and `security@`.

Expected Zoho email DNS records:

| Type | Host/name | Value | TTL | Notes |
| --- | --- | --- | --- | --- |
| TXT | `@` | `zoho-verification=zb42277192.zmverify.zoho.com` | 600 | Added in Porkbun and verified by Zoho. |
| MX | `@` | `mx.zoho.com`, priority `10` | 600 | Added in Porkbun and verified by Zoho. |
| MX | `@` | `mx2.zoho.com`, priority `20` | 600 | Added in Porkbun and verified by Zoho. |
| MX | `@` | `mx3.zoho.com`, priority `50` | 600 | Added in Porkbun and verified by Zoho. |
| TXT | `@` | `v=spf1 include:zohomail.com ~all` | 600 | Added in Porkbun and verified by Zoho. |
| TXT | `zmail._domainkey` | Zoho-generated DKIM key | 600 | Added in Porkbun and verified by Zoho. Do not paste the key into public docs unnecessarily. |
| TXT | `_dmarc` | Initial DMARC value below | 600 | Added in Porkbun. Zoho does not require this row for setup verification. |

Initial DMARC posture:

```text
v=DMARC1; p=none; rua=mailto:founder@ominsights.in; adkim=s; aspf=s
```

Move later to stricter policy only after normal mail and transactional senders
are proven:

```text
v=DMARC1; p=quarantine; rua=mailto:security@ominsights.in
```

Do not jump to `p=reject` until all legitimate senders are authenticated and
tested.

Official DNS references:

- Zoho Mail domain verification:
  <https://www.zoho.com/mail/help/adminconsole/domain-verification.html>
- Zoho Mail MX records:
  <https://www.zoho.com/mail/help/adminconsole/configure-email-delivery.html>
- Zoho Mail SPF:
  <https://www.zoho.com/mail/help/adminconsole/spf-configuration.html>
- Zoho Mail DKIM:
  <https://www.zoho.com/mail/help/adminconsole/dkim-configuration.html>

## Item 5: Website DNS Records

Executed on 2026-05-06 for the zero-cost GitHub Pages MVP trust site.

- [x] Create public website repo `ominsights/ominsights.github.io`.
- [x] Configure GitHub Pages source as `main` branch, root path.
- [x] Configure repository custom domain as `ominsights.in`.
- [x] Add `CNAME` file with `ominsights.in`.
- [x] Remove Porkbun's default apex parking record.
- [x] Remove Porkbun's default wildcard parking record.
- [x] Add GitHub Pages apex `A` records:
  - `185.199.108.153`
  - `185.199.109.153`
  - `185.199.110.153`
  - `185.199.111.153`
- [x] Add GitHub Pages apex `AAAA` records:
  - `2606:50c0:8000::153`
  - `2606:50c0:8001::153`
  - `2606:50c0:8002::153`
  - `2606:50c0:8003::153`
- [x] Add `www` CNAME pointing to `ominsights.github.io`.
- [x] Add GitHub Pages verified-domain TXT record.
- [x] Verify `ominsights.in` in GitHub Pages account settings.
- [x] Confirm `https://ominsights.in/` serves the trust site.
- [x] Confirm `www.ominsights.in` redirects to `https://ominsights.in/`.
- [x] Enable GitHub Pages HTTPS enforcement after certificate approval.
- [x] Recheck apex `http://ominsights.in/` redirect after GitHub edge-cache
  propagation; it returns `301` to `https://ominsights.in/`.

Do not recreate wildcard DNS records. GitHub warns that wildcard records can
create domain-takeover risk even when the domain is verified.

Official GitHub Pages references:

- Custom domain DNS records:
  <https://docs.github.com/en/pages/configuring-a-custom-domain-for-your-github-pages-site/managing-a-custom-domain-for-your-github-pages-site>
- Domain verification and takeover protection:
  <https://docs.github.com/en/pages/configuring-a-custom-domain-for-your-github-pages-site/verifying-your-custom-domain-for-github-pages>
- HTTPS enforcement:
  <https://docs.github.com/en/pages/getting-started-with-github-pages/securing-your-github-pages-site-with-https>

## Beta-Safe Email Aliases

Use these from day one:

- `hello@ominsights.in`: general inbound.
- `support@ominsights.in`: beta support and issue reports.
- `privacy@ominsights.in`: DPDP/data requests.
- `grievance@ominsights.in`: India grievance contact.
- `security@ominsights.in`: vulnerability/security reports. DMARC aggregate
  reports currently route to `founder@ominsights.in`; move them to
  `security@ominsights.in` once mail monitoring volume is understood.
- `billing@ominsights.in`: invoices, Razorpay, payment disputes.
- `noreply@ominsights.in`: not created yet. Use only for transactional sender
  infrastructure after product email sending and unsubscribe expectations are
  designed; do not use it for human support.

## Account Ownership Rules

- Founder controls registrar, workspace super-admin, AWS root, MongoDB Atlas
  owner, GitHub org owner, Razorpay owner, and recovery paths.
- Contractors can get delegated access later, never root ownership.
- Avoid using a personal Gmail as the long-term owner after the domain email is
  active.
- Keep two trusted recovery routes: phone/authenticator plus backup email.
- Store recovery codes in the founder password manager, not in repo docs.

## Locked Founder Decision

Provider decision is now locked for execution:

- Zoho Mail Free.
- First mailbox: `founder@ominsights.in`.
- Use free custom-domain email for MVP.
- Stop before any paid upgrade, add-on, card entry, or migration.

Completed setup: Zoho organization, custom domain, first mailbox, MX, SPF, DKIM,
DMARC monitoring, and public support/privacy/security/billing/grievance aliases.

Remaining setup blockers: founder-only Zoho MFA/recovery setup, send/receive
mail tests, and any future private operational aliases such as `aws-root@` or
`cloud-admin@`.
