# OmInsights Trust Site Publishing Runbook

Status: Executed on GitHub Pages; AWS migration later
Last updated: 2026-05-06
Owner: Founder with Codex support

## Founder Call

Use a zero-cost static trust site now.

Recommended MVP path:

1. Keep the deployable site bundle in the external GitHub Pages website repo,
   not in this docs tree.
2. Publish with GitHub Pages under the bootstrap `ominsights` GitHub account.
3. Use apex `ominsights.in` as the primary domain and `www.ominsights.in` as a
   redirecting alias.
4. Move to AWS S3 + CloudFront later when the AWS account, budgets, ACM
   certificates, and production app routing are ready.

This keeps beta credible without buying hosting, while preserving the future
AWS-first path.

## Why GitHub Pages First

- Zero recurring hosting spend for a simple public trust site.
- Works well for static pages with policies, contact, pricing/beta, and
  support links.
- Lets OmInsights publish quickly before AWS setup is ready.
- Easy to replace later with CloudFront/S3 because the site is static HTML/CSS.

Founder constraint: do not publish real lawyer data, secrets, private support
logs, home address, GSTIN, incorporation claims, or security certification
claims in this repository/site.

## Why Not Porkbun Hosting

Do not buy Porkbun web hosting for this beta trust site.

Porkbun remains useful as the domain registrar and DNS editor. Hosting should
stay portable so OmInsights can move to GitHub Pages, Cloudflare Pages, or AWS
without rewriting the site.

## Why Not AWS First Today

AWS S3 + CloudFront is the right eventual production posture, but it creates
extra setup work before the AWS account, root MFA, budgets, ACM certificate,
and DNS path are settled.

AWS documentation notes that S3 can host static websites, but AWS also
recommends Amplify Hosting for secure static hosting on a CloudFront-backed CDN,
and Route 53 documentation notes that S3 website endpoints do not support
SSL/TLS directly, so HTTPS requires CloudFront.

## Site Bundle

Prepared files live in the external GitHub Pages website repo. This docs folder
keeps the publishing/runbook state only.

## Public Copy Guardrails

Before publishing:

- [ ] Keep headline as source-linked matter readiness for Indian litigation
  teams.
- [ ] Do not describe OmInsights as a law firm.
- [ ] Do not claim OmInsights provides legal advice.
- [ ] Do not claim model-training, privacy, retention, or provider behavior
  beyond what the product and provider terms actually support.
- [ ] Do not publish founder home address.
- [ ] Do not claim incorporation, GSTIN, DPIIT recognition, AWS Activate,
  MongoDB credits, ISO/SOC2, or enterprise certification until verified.
- [ ] Make the support/privacy/security/billing/grievance emails visible.
- [ ] Keep pricing public posture conservative: invitation-based beta, written
  paid pilot scope later.

## GitHub Pages Execution State

Executed on 2026-05-06:

- Public repo: `https://github.com/ominsights/ominsights.github.io`.
- Repository description: `OmInsights public trust site`.
- Repository homepage: `https://ominsights.in`.
- Source: `main` branch, root path.
- Custom domain: `ominsights.in`.
- GitHub Pages domain verification: complete.
- HTTPS certificate: approved.
- HTTPS enforcement: enabled.
- Live site: `https://ominsights.in/`.
- `www.ominsights.in` redirects to the apex domain.
- `http://ominsights.in/` returns `301` to `https://ominsights.in/`.

DNS records added in Porkbun:

```text
A     @    185.199.108.153
A     @    185.199.109.153
A     @    185.199.110.153
A     @    185.199.111.153
AAAA  @    2606:50c0:8000::153
AAAA  @    2606:50c0:8001::153
AAAA  @    2606:50c0:8002::153
AAAA  @    2606:50c0:8003::153
CNAME www  ominsights.github.io
TXT   _github-pages-challenge-ominsights  [GitHub generated verification value]
```

DNS records removed in Porkbun:

- Default apex `ALIAS` parking record to Porkbun.
- Default wildcard `CNAME` parking record to Porkbun.

GitHub cautions that the custom domain should be added in repository settings
before DNS is pointed to GitHub, because DNS-only configuration can create
subdomain takeover risk. GitHub also strongly warns against wildcard DNS
records for Pages custom domains.

## Future GitHub Organization Migration Note

If the bootstrap user is later renamed and repos move into a true GitHub
organization, recheck this site:

- Pages publishing source.
- Custom domain ownership/verification.
- `CNAME` file.
- DNS records.
- HTTPS enforcement.
- Live `https://ominsights.in/` and `https://www.ominsights.in/` behavior.

Do not combine organization migration with production code changes.

## GitHub Pages Apex DNS Reference

GitHub's current official A records for apex Pages routing are:

```text
185.199.108.153
185.199.109.153
185.199.110.153
185.199.111.153
```

Current beta posture:

- Use apex `ominsights.in` as the public trust site.
- Keep `www.ominsights.in` as a redirecting alias.
- Avoid wildcard records.
- Remove Porkbun parking records before adding real website records.

## Cloudflare Pages Alternative

Cloudflare Pages is also viable and free for this use case. Official limits
currently show 500 builds/month, 100 custom domains per project on Free, and
20,000 files on the Free plan.

Use Cloudflare Pages if:

- You want free CDN hosting with easy deploy previews.
- You are comfortable creating a Cloudflare account.
- You are comfortable with Cloudflare's custom-domain flow.

DNS caution:

- Cloudflare custom apex domains require the domain to be a Cloudflare zone.
- For a subdomain such as `www.ominsights.in`, Cloudflare allows a custom CNAME
  pointing to the Pages subdomain after the custom domain is associated inside
  the Cloudflare Pages dashboard.
- Do not manually point DNS to a Pages subdomain before associating the custom
  domain in Cloudflare Pages.

## AWS S3 + CloudFront Later

Use AWS hosting when these are complete:

- [ ] AWS account or organization exists under founder/company control.
- [ ] Root MFA and recovery are complete.
- [ ] Billing alarm and budget are active.
- [ ] `ap-south-1` is the default operational region where relevant.
- [ ] ACM certificate and CloudFront DNS validation path are understood.
- [ ] S3 bucket policy and CloudFront origin access control are configured.
- [ ] CloudFront behavior does not conflict with future app/API routing.
- [ ] Web-app CloudFront/S3 fallback returns `/index.html` for SPA deep links
      such as `/legal`, auth routes, and `/my/**`; do not create per-route S3
      objects for Angular routes.

Recommended AWS split later:

- Static trust site: S3 + CloudFront.
- Web app: CloudFront pointing to frontend build/origin.
- APIs: API Gateway/ALB under a separate subdomain such as `api.ominsights.in`.
- Documents: S3 buckets, not the public trust-site bucket.

## Browser-Ready DNS Checklist

Before changing DNS:

- [x] Screenshot or inspect current Porkbun DNS records.
- [x] Confirm Zoho MX/SPF/DKIM/DMARC records remain untouched.
- [x] Remove only Porkbun parking/default web records that conflict with the
  chosen website host.
- [x] Do not delete Zoho verification TXT unless Zoho explicitly says it is no
  longer needed.
- [x] Do not add wildcard records.
- [x] Run `dig` after changes.

Expected GitHub Pages checks:

```bash
dig +short CNAME www.ominsights.in
dig +short A ominsights.in
dig +short MX ominsights.in
dig +short TXT ominsights.in
```

## Publishing QA

- [x] Home page loads from the public domain.
- [x] Public trust pages return HTTP 200 over HTTPS:
  - `/`
  - `/pricing.html`
  - `/privacy.html`
  - `/consent.html`
  - `/terms.html`
  - `/refund.html`
  - `/contact.html`
  - `/robots.txt`
  - `/sitemap.xml`
- [x] Navigation links work in the local/static bundle.
- [ ] `mailto:` links use `hello@`, `support@`, `privacy@`, `security@`,
  `billing@`, and `grievance@` correctly.
- [ ] No personal address, phone number, secret, OTP, API key, or private
  customer data is present.
- [ ] No unverified claim of incorporation, GST, DPIIT, credits, security
  certification, or legal advice.
- [ ] Pricing page does not promise unlimited AI or unlimited documents.
- [ ] Privacy page includes no-training-by-default, deletion/export path, logs,
  retention, provider caveat, and India-first target.
- [ ] Terms page includes no-legal-advice and AI verification language.
- [ ] Refund page exists before Razorpay live review.

## Official Sources Checked

- GitHub Pages custom domain docs:
  <https://docs.github.com/en/pages/configuring-a-custom-domain-for-your-github-pages-site/managing-a-custom-domain-for-your-github-pages-site>
- GitHub Pages domain verification:
  <https://docs.github.com/en/pages/configuring-a-custom-domain-for-your-github-pages-site/verifying-your-custom-domain-for-github-pages>
- GitHub Pages HTTPS:
  <https://docs.github.com/en/pages/getting-started-with-github-pages/securing-your-github-pages-site-with-https>
- Cloudflare Pages custom domains:
  <https://developers.cloudflare.com/pages/configuration/custom-domains/>
- Cloudflare Pages limits:
  <https://developers.cloudflare.com/pages/platform/limits/>
- AWS S3 static website hosting:
  <https://docs.aws.amazon.com/AmazonS3/latest/userguide/WebsiteHosting.html>
- AWS Route 53 routing to S3 website endpoints:
  <https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/RoutingToS3Bucket.html>
