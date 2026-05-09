# OmInsights Manual GST Invoice Template

Status: Draft for CA review
Last updated: 2026-05-06
Scope: Manual invoice fallback before full Razorpay/billing automation

This is a practical invoice template for OmInsights paid beta. It must be
reviewed by a CA before collecting money. Do not treat this as legal or tax
advice.

## When To Use

Use this template only if paid beta starts before automated invoices are fully
integrated.

Do not use it before:

- OmInsights contracting party is clear.
- GST registration/stancing is reviewed by CA.
- Current account/payment flow is ready.
- Refund/cancellation policy is live.
- Paid beta terms are accepted.

## Manual Invoice Header

```text
TAX INVOICE

Supplier:
OmInsights legal entity name approved by CA
Registered office / business address approved for public invoices
PAN: To be added after entity setup
GSTIN: To be added after GST registration
Email: billing@ominsights.in
Website: https://ominsights.in

Invoice No: OMI-FY26-0001
Invoice Date: DD-MMM-YYYY
Billing Period: DD-MMM-YYYY to DD-MMM-YYYY
Payment Due Date: DD-MMM-YYYY

Recipient:
Customer legal name
Customer billing address
Customer GSTIN if registered
Place of Supply: State name and code, CA-confirmed
```

## Line Item

| Description | Qty | Unit | SAC/Accounting Code | Taxable Value |
| --- | ---: | --- | --- | ---: |
| OmInsights founding beta SaaS access for source-linked matter readiness software | 1 | Month/Pilot | CA to confirm | INR amount |

Optional supporting description:

```text
Includes invited beta access to OmInsights matter readiness workflows, uploaded
document processing, source-linked readiness packets, and support as described
in the paid beta terms. OmInsights is software/productivity tooling and does not
provide legal advice.
```

## Tax Summary

For intra-state supply, if CA confirms CGST/SGST applies:

| Tax | Rate | Amount |
| --- | ---: | ---: |
| CGST | 9% | INR amount |
| SGST | 9% | INR amount |

For inter-state supply, if CA confirms IGST applies:

| Tax | Rate | Amount |
| --- | ---: | ---: |
| IGST | 18% | INR amount |

Totals:

```text
Taxable Value: INR amount
GST: INR amount
Total Invoice Value: INR amount
Amount in Words: ...
```

## Payment Details

```text
Payment Method: Razorpay / bank transfer
Razorpay Payment ID: provider id if applicable
Razorpay Order/Invoice ID: provider id if applicable
Bank Reference: reference if applicable
Payment Status: Paid / Due / Cancelled / Refunded
```

Do not include card numbers, UPI handles beyond what CA/support needs, OTPs, or
sensitive payment instrument details.

## Required Notes

```text
OmInsights is a software/productivity product. It does not provide legal advice,
does not create an advocate-client relationship, and is not a substitute for
qualified legal counsel. AI-assisted outputs must be independently reviewed by
the user before use.

Refunds and cancellations are governed by the OmInsights Refund and Cancellation
Policy and the applicable paid beta terms.

Reverse charge applicability: No / Yes, as confirmed by CA.

Authorized Signatory:
Name:
Designation:
Signature / Digital Signature:
```

## Credit Note / Refund Record

If issuing a refund or credit note, record:

| Field | Value |
| --- | --- |
| Original Invoice No |  |
| Original Invoice Date |  |
| Credit Note No |  |
| Credit Note Date |  |
| Refund Amount |  |
| GST Adjustment |  |
| Razorpay Refund ID |  |
| Reason | Cancellation/refund/support-approved |
| CA Reviewed | Yes/No |

## Register Fields

Maintain an invoice register with:

- Invoice number.
- Invoice date.
- Customer legal name.
- Customer GSTIN if available.
- Place of supply.
- Taxable value.
- GST split.
- Total amount.
- Payment provider ID.
- Settlement date.
- Refund/credit note ID if applicable.
- GSTR filing month/quarter.
- Notes.

## CA Review Checklist

- [ ] Confirm whether OmInsights is GST registered before paid beta.
- [ ] Confirm SAC/accounting code.
- [ ] Confirm GST rate.
- [ ] Confirm place-of-supply rules for Indian legal SaaS customers.
- [ ] Confirm CGST/SGST vs IGST logic.
- [ ] Confirm whether reverse charge language is needed.
- [ ] Confirm invoice number series.
- [ ] Confirm e-invoicing is not required at current turnover.
- [ ] Confirm GSTR-1/GSTR-3B filing cadence.
- [ ] Confirm treatment for free beta grants and discounts.
- [ ] Confirm treatment for foreign vendors and any future export customers.

## Official References

- CBIC GST invoice rules:
  <https://cbic-gst.gov.in/gst-invoice-rules.html>
- Razorpay invoices:
  <https://razorpay.com/docs/payments/invoices/?preferred-country=IN>
- Razorpay invoice APIs:
  <https://razorpay.com/docs/api/payments/invoices/?preferred-country=IN>
