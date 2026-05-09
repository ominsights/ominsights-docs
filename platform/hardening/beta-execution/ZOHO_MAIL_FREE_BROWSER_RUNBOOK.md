# OmInsights Zoho Mail Free Browser Runbook

Status: Zoho India DC migration scheduling reply sent; waiting for Zoho confirmation
Last updated: 2026-05-07
Scope: Free custom-domain email setup for `ominsights.in`

This runbook turns the free-MVP email decision into a browser execution path.
It is not legal, tax, or security advice, and it is not an authoritative
architecture playbook.

## Chosen Strategy

- Provider: Zoho Mail.
- Plan: Zoho Mail Free.
- Cost posture: zero recurring email spend for MVP.
- First custom domain: `ominsights.in`.
- First mailbox: `founder@ominsights.in`.
- Organization display name: `OmInsights`.
- Region/data-center preference: India if Zoho offers a clear choice.
- Microsoft 365 posture: delayed until paid beta or real operational need.

Founder rationale: Indian lawyer beta users need a credible branded email
address. They do not care whether it is Microsoft, Google, or Zoho as long as
support, privacy, grievance, billing, and beta communication are reliable.

## Free Plan Guardrail

Use the free plan only:

- Do not enter card details.
- Do not start Mail Lite, Mail Premium, Workplace, or paid trials unless the
  founder explicitly approves.
- Do not buy extra storage, archiving, eDiscovery, or migration add-ons.
- Do not create more users than the free plan allows.
- Accept web-only access for MVP unless it blocks real work.

Official Zoho signals checked on 2026-05-06:

- Free plan supports one custom domain.
- Free plan supports up to 5 users.
- Free plan provides 5 GB storage per user.
- Free plan is web-only.

## India Data-Center Finding

Browser audit on 2026-05-06 found:

- Zoho Mail/Admin organization display name is `OmInsights`.
- User/profile country was corrected from United States to India.
- Custom profile field `user_country` was corrected from `US` to `IN`.
- Zoho Mail Admin still showed account timezone as `America/New_York`.
- Zoho Accounts still showed the account in the United States data center.
- Opening Zoho Accounts profile settings triggered MFA re-verification, so
  Codex stopped before any OTP/password-sensitive operation.

Founder judgment: this is acceptable for safe demo email continuity, but it is
not clean enough to treat Zoho as the long-term India-first identity spine for
real-data or paid beta. Before real-data or paid beta, choose one:

1. Request Zoho data-center migration to India.
2. Recreate the Zoho org/account in the India data center and reconfigure DNS.
3. Move to another India-appropriate business email provider if migration is
   slow or impractical.

Also set the user/account timezone to India/Asia-Kolkata during the same
founder-authenticated cleanup. This is not as structurally important as the data
center, but visible New York timezone on an India-first business account is the
kind of avoidable signal that creates doubt later.

Zoho's official docs say data-center migration can be requested by the
organization owner through `migrations@zohoaccounts.com`, and Zoho's data-center
page lists Mumbai as India primary data center.

### Draft Zoho Migration Email

Send from `founder@ominsights.in` in Zoho Mail. Do not use Gmail for this
OmInsights operational request, and do not attach secrets, OTPs, recovery codes,
API keys, or KYC documents.

Browser note from 2026-05-07: the migration request is not exposed as a simple
self-serve Zoho Admin toggle in the checked documentation, and official Zoho
guidance says the organization owner should email the migration team. Codex
sent the request below from `founder@ominsights.in` to
`migrations@zohoaccounts.com`; Zoho Mail showed it in Sent at 10:46 PM.

Follow-up browser note from 2026-05-07: Zoho replied with the official
`dcm.zoho.com/dcm-request-form` link. Codex submitted the form from the signed
in `founder@ominsights.in` admin session with:

- Organization: `OmInsights`
- Contact email: `founder@ominsights.in`
- Current data center: United States `US`
- Requested data center: India `IN`
- Selected app: `ZohoMail`
- Other apps noted: Zoho Accounts, Zoho Mail Admin Console, Zoho Mail Free for
  `ominsights.in`
- Unsupported detected app: `ZohoVoice`; OmInsights does not intentionally use
  ZohoVoice and the request states it can be excluded or disabled if needed.

Zoho immediately replied that migration can take up to 48 hours, is usually
performed between Mondays and Thursdays, requires a preferred date and time from
the admin, and requires the account/apps not to be used during migration because
changes made during the migration window will not migrate. Zoho also says the
old previous-DC account will be deactivated after migration and may be closed
and deleted 14 days later.

Follow-up reply sent from `founder@ominsights.in` on 2026-05-07: OmInsights
requested Monday, May 11, 2026 at 10:00 PM IST (India Standard Time,
UTC+05:30), confirmed India `IN` as the destination data center, acknowledged
the up-to-48-hour migration window and app-usage freeze, confirmed ZohoVoice is
not intentionally used, and asked Zoho to confirm any pre-migration DNS,
mailbox, alias, export, or admin steps.

Zoho Mail-specific limitations surfaced during the request:

- Mail received during migration should migrate during the final stage.
- DNS may need to be repointed after migration; expect downtime based on
  DNS/provider TTL.
- Data from Zoho Mail Streams tasks, notes, bookmarks, and posts will not move.
- IMAP/POP accounts must be reconfigured.
- Huge attachments over 200 MB may need a special request.
- Groups, aliases, and subscription details should be available in the
  destination data center after migration.

```text
To: migrations@zohoaccounts.com
Subject: Request to migrate OmInsights Zoho organization to India data center

Hello Zoho Accounts Migration Team,

We operate the Zoho Mail organization "OmInsights" for the domain ominsights.in.
Our business is India-first, and our beta customers are Indian professional
service users. The Zoho Accounts page currently indicates that the account is in
the United States data center, while our intended company posture is India.

Please guide us on migrating the full Zoho organization and associated Zoho Mail
data for ominsights.in to the India data center, preferably Mumbai where
available.

Please confirm:

1. Whether Zoho Mail Free organizations are eligible for data-center migration.
2. What data, aliases, DNS settings, mailbox contents, MFA/security settings,
   and integrations will or will not migrate.
3. Expected downtime and whether Zoho Mail supports residual mail migration.
4. Whether pricing/currency/tax treatment changes after migration.
5. Any actions we should take before migration, including exports or DNS
   preparation.

Regards,
OmInsights Founder
founder@ominsights.in
```

## Browser Steps

1. Confirm `ominsights.in` is visible in Porkbun domain management.
2. Open Zoho Mail custom-domain email:
   <https://www.zoho.com/mail/custom-domain-email.html>
3. Choose the free custom-domain email plan if Zoho exposes it directly.
4. If Zoho redirects to pricing, choose `Mail Free Forever` or equivalent free
   option.
5. Sign up with a founder-controlled account.
6. Set organization name to `OmInsights`.
7. Add domain `ominsights.in`.
8. Create first admin/mailbox:
   `founder@ominsights.in`.
9. Stop for founder handling at OTP, CAPTCHA, password, authenticator, recovery
   code, or any security-secret screen.
10. Copy Zoho's domain-verification TXT/CNAME value.
11. Add Zoho's verification record in Porkbun DNS only after confirming the
    exact host/name/value.
12. Return to Zoho Mail and verify domain ownership.
13. Add Zoho's MX records in Porkbun DNS using the exact targets and priorities
    shown by Zoho.
14. Add Zoho's SPF record in Porkbun DNS using the exact value shown by Zoho.
15. Generate DKIM in Zoho and add the generated DKIM TXT record in Porkbun.
16. Add DMARC monitoring record at `_dmarc`.
17. Create aliases only after founder approves the exact alias list.
18. Send and receive test emails.

## DNS Values To Expect

Exact values must come from Zoho Mail Admin Console. Do not guess.

| Type | Host/name | Expected value |
| --- | --- | --- |
| TXT | `@` | `zoho-verification=zb42277192.zmverify.zoho.com` |
| MX | `@` | `mx.zoho.com` priority `10`, `mx2.zoho.com` priority `20`, `mx3.zoho.com` priority `50` |
| TXT | `@` | `v=spf1 include:zohomail.com ~all` |
| TXT | `zmail._domainkey` | Zoho-generated DKIM public key |
| TXT | `_dmarc` | `v=DMARC1; p=none; rua=mailto:founder@ominsights.in; adkim=s; aspf=s` |

## Created Public Aliases

These aliases were created in Zoho and route to `founder@ominsights.in`:

- `hello@ominsights.in`
- `support@ominsights.in`
- `privacy@ominsights.in`
- `grievance@ominsights.in`
- `security@ominsights.in`
- `billing@ominsights.in`

`noreply@ominsights.in` is deliberately not created yet. Use `noreply@` only
for transactional sending after SPF, DKIM, DMARC, product-email ownership, and
unsubscribe expectations are configured. Do not use it for human support.

## Verification

- [x] Login works for `founder@ominsights.in`.
- [x] Zoho admin MFA founder-confirmed.
- [x] Domain verification succeeds in Zoho.
- [x] Send test from `founder@ominsights.in` to Gmail.
- [x] Send test from Gmail to `founder@ominsights.in`.
- [x] Send inbound tests to approved aliases.
- [x] Zoho DNS Mapping verified MX, SPF, and DKIM records.
- [x] External MX lookup resolves to Zoho.
- [x] External SPF lookup returns a single SPF TXT record.
- [x] DKIM is enabled and valid in Zoho.
- [x] External DMARC lookup confirms monitoring mode.
- [x] Zoho data-center migration request sent from `founder@ominsights.in` to
      `migrations@zohoaccounts.com` on 2026-05-07.
- [x] Zoho migration scheduling reply sent from `founder@ominsights.in`,
      requesting Monday, May 11, 2026 at 10:00 PM IST.
- [ ] Zoho data-center migration to India is completed or org is recreated in
      India data center before real-data or paid beta.
- [ ] Zoho account/user timezone is changed to India/Asia-Kolkata during
      founder-authenticated account cleanup.

## Official References

- Zoho custom-domain email:
  <https://www.zoho.com/mail/custom-domain-email.html>
- Zoho plan/subscription notes:
  <https://www.zoho.com/mail/help/adminconsole/subscription.html>
- Zoho Mail pricing:
  <https://www.zoho.com/mail/zohomail-pricing.html>
- Zoho data-center migration:
  <https://help.zoho.com/portal/en/kb/accounts/manage-your-zoho-account/articles/dc-migration>
- Zoho data-center locations:
  <https://www.zoho.com/know-your-datacenter.html>
- Zoho domain verification:
  <https://www.zoho.com/mail/help/adminconsole/domain-verification.html>
- Zoho email delivery/MX setup:
  <https://www.zoho.com/mail/help/adminconsole/configure-email-delivery.html>
- Zoho SPF setup:
  <https://www.zoho.com/mail/help/adminconsole/spf-configuration.html>
- Zoho DKIM setup:
  <https://www.zoho.com/mail/help/adminconsole/dkim-configuration.html>
