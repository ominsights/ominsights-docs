# OmInsights Razorpay Test Mode And Live Readiness Runbook

Status: Test account created; test keys founder-held; live/KYC blocked
Last updated: 2026-05-06
Scope: India-first beta payment setup for OmInsights

This runbook prepares Razorpay without rushing OmInsights into live payment
collection before company, GST, current account, invoice, and policy posture are
clean.

## Execution Notes From 2026-05-06

- Razorpay account signup was started with `billing@ominsights.in`.
- Company registration country was corrected to India during signup.
- Test API keys were generated from the Razorpay test-key modal before full
  onboarding/KYC completion.
- The key values are founder-held only and must not be pasted into chat, repo
  docs, screenshots, or tickets.
- Contact/basic-details onboarding is blocked until the founder has access to an
  Indian mobile number that can receive OTPs.
- Do not continue to Business Details, KYC Details, live activation, bank
  settlement, or real payments until the entity/GST/current-account/lawyer/CA
  gates below are satisfied.

## Executive Recommendation

Use Razorpay for India-first paid beta, but split the work into two tracks:

- Test mode now: safe to prepare after domain/email/website are ready.
- Live payments later: only after Indian entity, current account, GST posture,
  website policies, invoice wording, and webhook/payment gates are ready.

Founder judgment: do not collect real OmInsights beta revenue into a personal
account if the intended contracting party is an Indian company. The paperwork
saved now becomes accounting, GST, refund, and investor diligence cleanup later.

## Current Stage Decision

OmInsights is pre-beta moving toward controlled beta.

Recommended posture:

- Demo beta: no Razorpay live payment needed.
- Real data beta: Razorpay not required unless money is collected.
- Paid beta: Razorpay live activation, GST invoice path, webhook truth, and
  support/refund path are required.

## Browser/Home Actions Codex Can Prepare

- Draft public website pages required for payment-gateway review:
  - Landing page
  - Pricing or beta access page
  - Terms of service
  - Privacy notice
  - Refund and cancellation policy
  - Contact/support/grievance page
- Prepare test-mode payment flow checklist.
- Prepare webhook handling requirements.
- Prepare GST invoice field list for CA review.
- Prepare manual invoice fallback template.
- Prepare founder dependency list for live activation.

## Founder Dependencies Before Razorpay Sign-Up

- Domain `ominsights.in` purchased and under founder control.
- Branded email active, ideally `billing@ominsights.in` routed to founder.
- Basic website live on `ominsights.in`.
- Public contact page approved without exposing personal home details unless the
  founder intentionally chooses that.
- Pricing/beta wording approved by founder.
- Legal entity strategy confirmed by CA/CS.

## External Dependencies Before Razorpay Live

- CA/CS confirms incorporation status, current account path, GST registration
  path, and tax treatment.
- Bank opens current account in the company name if paid beta is under the
  company.
- CA confirms SAC/accounting code and place-of-supply handling.
- Lawyer reviews Terms, Privacy, Refund/Cancellation, DPDP consent, beta terms,
  no-legal-advice language, and liability caps.
- Razorpay verifies KYC and activates the account for live payments.

## Razorpay Account Strategy

Recommended account owner email after Zoho Mail is active:

- `billing@ominsights.in` routed to founder, or
- `founder@ominsights.in`; `billing@ominsights.in` is already routed to the
  founder mailbox.

Avoid long-term Razorpay ownership under personal Gmail once company email is
active. Personal Gmail is acceptable only as a temporary bootstrap login if the
founder knowingly accepts the later migration/support burden.

Recommended business category:

- SaaS/software/productivity/legal-tech software.

Avoid positioning OmInsights as a law firm or legal-services provider. The
product is source-linked matter readiness software for Indian litigation teams,
not a provider of legal advice.

## Test Mode Checklist

- [x] Create or sign into Razorpay Dashboard.
- [ ] Enable MFA on the Razorpay account.
- [x] Generate test API keys only in Test mode.
- [ ] Store test keys only in local/staging secret stores, never in docs.
- [ ] Build payment order creation server-side.
- [ ] Pass Razorpay `order_id` into Checkout.
- [ ] Verify Checkout success signature on the server.
- [ ] Configure test-mode webhook endpoint.
- [ ] Validate webhook signatures using the raw request body.
- [ ] Store and dedupe `x-razorpay-event-id`.
- [ ] Treat duplicate webhooks as expected behavior.
- [ ] Do not activate a paid plan from the client callback alone.
- [ ] Activate paid entitlement only after provider truth is confirmed by
      webhook or server-side API verification.
- [ ] Test success, failed payment, late authorization, refund/cancellation, and
      repeated webhook delivery.

## Live Readiness Checklist

- [ ] Founder/company Indian mobile number available for OTP, support, and KYC
      continuity.
- [ ] Indian entity legal name finalized.
- [ ] Company PAN active.
- [ ] Current account opened in correct business name.
- [ ] GSTIN obtained or CA-approved written stance recorded.
- [ ] Public website is live and complete.
- [ ] Pricing/beta terms page is live and specific enough for review.
- [ ] Contact page has business contact details approved by founder/lawyer.
- [ ] Terms, Privacy, Refund/Cancellation, and Support/Grievance pages are live.
- [ ] Test-mode flow passes end to end.
- [ ] Webhook endpoint is HTTPS, public, reliable, and monitored.
- [ ] Live keys are stored in AWS Secrets Manager or SSM, not code or docs.
- [ ] Plan activation is webhook/API-truth based.
- [ ] Refund and cancellation workflow is documented for support.
- [ ] GST invoice/receipt path is usable before collecting money.

## Later KYC Packet For Indian Private Limited Path

For the intended Indian private limited company path, prepare this packet before
returning to Razorpay live onboarding. Confirm final requirements inside the
Razorpay dashboard because requirements may vary by business type, category,
banking partner, and the 2026 Master KYC flow.

Company/entity:

- Exact legal name of the Indian entity.
- Brand/doing-business-as name: `OmInsights`.
- Business PAN.
- Date of incorporation.
- Certificate of Incorporation.
- MOA and AOA.
- Board Resolution or Power of Attorney authorizing the signatory for Razorpay.
- Latest list of directors and senior management where requested.
- Registered office address proof in the entity name.
- Communication address proof if different from registered office.
- Company website: `https://ominsights.in/`.
- Business description: source-linked matter readiness software for Indian
  litigation teams; not a law firm and not legal advice.
- Business category/sub-category: SaaS/software/productivity/legal-tech
  software, not legal-services provider.

Authorized signatory:

- Name, email, role, and mobile number.
- Personal PAN.
- Aadhaar/address proof or other accepted identity/address proof as requested.
- Original physical PAN card available for Video KYC if CKYC does not
  auto-fetch.
- DigiLocker access if Razorpay requires it.

UBO/shareholder:

- UBO declaration for shareholders above Razorpay's applicable threshold.
- PAN, Aadhaar document front/back, and ownership percentage for each required
  UBO.

Bank/settlement:

- Company current account in the legal entity name.
- Cancelled cheque or bank proof if requested.
- Settlement bank details controlled by the company, not a personal account,
  before paid beta.

Tax/invoice:

- GSTIN if registered, or a written CA-approved stance if not yet registered.
- SAC/accounting code and GST treatment reviewed by CA.
- Invoice/receipt path and refund/credit-note workflow.

Website/policy readiness:

- Landing page, pricing/beta access, contact/support/grievance, terms, privacy,
  consent notice, and refund/cancellation pages live.
- Do not publish unverified claims about incorporation, GSTIN, DPIIT, security
  certifications, or legal outcomes.

Operational warning:

- Razorpay's FAQ says registered businesses may use CKYC by entering Business
  PAN and uploading the PAN document; CKYC uses PAN plus date of incorporation.
  If CKYC is unavailable or OTP verification fails, manual document upload,
  Video KYC, DigiLocker verification, and review may be required.
- For Video KYC, the authorized signatory must attend and show the original
  physical PAN card. Do not rely on screenshots, printed copies, or e-PAN.

## Website Page Requirements For Paid Beta

At minimum, OmInsights should publish:

- What OmInsights does: source-linked matter readiness for Indian litigation.
- Who it is for: lawyers, chambers, and document-heavy legal teams.
- What beta means: invited beta, limited capacity, no guarantee of legal
  outcomes.
- Pricing or beta access wording: no unlimited AI promises.
- Refund/cancellation policy: clear process and timelines.
- Terms of service: no legal advice, no attorney-client relationship,
  user verification required.
- Privacy/consent notice: DPDP-aware purposes, deletion/export, retention, and
  grievance route.
- Contact/support/grievance page: email, response posture, and business address
  posture approved by founder/lawyer.

## GST Invoice Field Checklist For CA Review

CBIC invoice rules list tax invoice particulars including supplier name/address
and GSTIN, unique invoice number for the financial year, issue date, recipient
details where applicable, accounting code of services, service description,
taxable value, GST rate and tax amount, place of supply for inter-state supply,
reverse-charge flag, and signature/digital signature.

OmInsights invoice template should include:

- OmInsights legal entity name once incorporated.
- Supplier registered office/business address approved for public use.
- Supplier PAN and GSTIN once available.
- Invoice number series unique for the financial year.
- Invoice date.
- Customer legal name.
- Customer billing address.
- Customer GSTIN if B2B customer is registered.
- Place of supply.
- Service description: OmInsights beta SaaS access / source-linked matter
  readiness software.
- SAC/accounting code confirmed by CA.
- Billing period.
- Taxable amount.
- Discount or beta grant if any.
- GST split: CGST/SGST for intra-state or IGST for inter-state, per CA review.
- Total amount.
- Payment reference/Razorpay payment id.
- Refund/credit note reference if applicable.
- Authorized signature/digital signature.

## Payment Gate Rules For Business Service

- Payment status shown in UI must be derived from Business Service state.
- Business Service state must be derived from Razorpay webhook/API truth.
- Frontend callback success is only a user experience signal, not an entitlement
  source of truth.
- Webhooks must be idempotent.
- Webhook signature verification must use the raw request body.
- Payment plans, grants, and beta overrides must be auditable.
- Founding/beta grants should be explicit records, not hidden manual edits.
- Usage limits should be enforced even during paid beta.

## Minimal MVP Plan Structure For Pricing Page

Recommended public wording until pricing is final:

```text
Founding beta access is by invitation.

OmInsights is currently onboarding a small number of Indian litigation teams to
validate source-linked matter readiness with real workflows. Paid pilot pricing
is shared after fit confirmation and depends on matter volume, document volume,
and support needs.
```

Avoid:

- Unlimited AI.
- Unlimited document processing.
- "Guaranteed legal outcomes."
- "AI lawyer" language.
- Enterprise procurement language before you have enterprise controls.

## Manual Fallback Before Full Automation

If paid beta must start before the full automated billing flow is polished:

- Use Razorpay invoices or payment links only after CA/lawyer approval.
- Keep a manual payment register.
- Issue GST-compliant invoices if GST registered.
- Record beta grant, plan, start date, end date, renewal date, and usage limits.
- Do not activate paid access without payment/provider proof.
- Do not bypass Business Service payment-gate records with undocumented manual
  database edits.

## Practical Founder Warnings

- Razorpay test mode is not the same as live readiness.
- Live activation may require KYC clarification and business document review.
- A thin website can delay payment approval, even when code is ready.
- Public contact details need thought; do not accidentally publish personal home
  data just to satisfy a checklist.
- Refund wording must match what support can actually do.
- Payment failures and late authorization are normal payment-system realities;
  code must not assume the browser callback is final truth.
- Do not let payment setup force OmInsights into generic SaaS positioning.
  The wedge remains source-linked matter readiness for Indian litigation.

## Official References

- Razorpay account setup:
  <https://razorpay.com/docs/payments/set-up/>
- Razorpay KYC documents:
  <https://razorpay.com/docs/payments/business-types-kyc-documents/?preferred-country=IN>
- Razorpay Master KYC FAQ:
  <https://razorpay.com/docs/payments/faqs/?preferred-country=IN>
- RazorpayX current-account company document reference:
  <https://razorpay.com/docs/x/idfc-first/pvt-ltd-co/?preferred-country=IN>
- Razorpay invoices:
  <https://razorpay.com/docs/payments/invoices/?preferred-country=IN>
- Razorpay invoice APIs:
  <https://razorpay.com/docs/api/payments/invoices/?preferred-country=IN>
- Razorpay Checkout integration:
  <https://razorpay.com/docs/payments/payment-gateway/web-integration/standard/integration-steps/?preferred-country=IN>
- Razorpay webhooks:
  <https://razorpay.com/docs/webhooks/?preferred-country=IN>
- Razorpay webhook validation:
  <https://razorpay.com/docs/webhooks/validate-test/?preferred-country=IN>
- Razorpay webhook best practices:
  <https://razorpay.com/docs/webhooks/best-practices/?preferred-country=IN>
- CBIC GST invoice rules:
  <https://cbic-gst.gov.in/gst-invoice-rules.html>
