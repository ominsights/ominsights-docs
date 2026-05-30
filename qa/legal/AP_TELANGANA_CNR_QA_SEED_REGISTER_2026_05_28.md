# AP/Telangana CNR QA Seed Register

Date: 2026-05-28  
Status: Seed set only, not enough for full overnight coverage  
Owner: Legal QA / provider-import QA

## Purpose

This file preserves publicly found Andhra Pradesh and Telangana CNRs for later
Legal vertical QA passes. Use it to seed provider lookup, CNR parsing, court-type
normalization, status normalization, and no-crash regression tests.

This is not a complete CNR corpus. A proper overnight pass still needs a couple
hundred real, verified AP/Telangana CNRs spread across High Court, district
courts, civil courts, criminal courts, older/disposed matters, and
current/pending matters. Andhra Pradesh lower-court coverage is now usable for a
first broad parser pass. Telangana lower/district coverage is intentionally kept
smaller but source-verifiable; use the active/diverse matrix below for real QA
scenarios instead of chasing raw count.

## Current Count

| Bucket | Count |
|---|---:|
| Andhra Pradesh High Court | 7 |
| Telangana High Court | 8 |
| Andhra Pradesh district/lower court | 125 unique |
| Telangana district/lower court | 28 verified/source-backed |
| Total | 168 verified/source-backed |

## QA Usage Guidance

Recommended assertions for overnight QA:

- CNR format is accepted and normalized.
- Provider lookup resolves or fails with a typed provider failure, never a parser crash.
- Court/state/court-type are detected correctly.
- Case number, filing/registration year, parties, status, and next date fields are normalized when present.
- Missing or stale fields produce `unknown`/`cannot determine` style states, not fabricated values.
- Do not assert exact next-date/status unless the provider response is snapshotted for the run.

Do not use these as demo fixtures without refreshing them first. Some are sourced
from mirrors of public court details and may become stale.

## Expansion Target

Minimum next pass target: 300-400 verified CNRs with better district spread.

Desired distribution:

| Bucket | Target |
|---|---:|
| AP High Court | 40 |
| Telangana High Court | 40 |
| AP district/lower courts | 150 |
| Telangana district/lower courts | 150 |
| Older/disposed matters across both states | 40+ |
| Current/pending matters across both states | 40+ |

Prioritize Telangana lower-court expansion by verified utility, not only raw
count. The AP lower-court list below is mostly West Godavari-heavy; Telangana now
has a smaller active/diverse matrix across criminal, civil, family, domestic
violence, cheque-bounce/NI Act, motor accident claims, CBI/special criminal
miscellaneous, city civil, district court, junior civil court, family court, and
metropolitan magistrate surfaces. It still needs more verified entries from
Nalgonda, Mahabubnagar, Siddipet, Vikarabad, Medchal, and more non-Hyderabad
practice areas.

## Sources Checked

- eCourts Services help: https://services.ecourts.gov.in/App/apphelp.html
- NJDG district court page: https://njdg.ecourts.gov.in/njdg_v3/?dist_code=2&p=home%2Findex&state_code=32~4
- CNR format/background explainer: https://blogs.ecourtsindia.com/faq/
- CaseStatus public pages: https://casestatus.in/
- AP High Court CRP pending civil revision report containing lower-court CNRs:
  https://cdnbbsr.s3waas.gov.in/s3ec0369f268fb2ba1068615b3219c6e8f/uploads/2024/03/2024032564.pdf
- Public court-detail mirrors/PDFs listed in the source column below.

## Andhra Pradesh High Court Seeds

| CNR | Court | Case / context | Source |
|---|---|---|---|
| `APHC010161352026` | Andhra Pradesh High Court | CRLRC 340/2026 | https://casestatus.in/case/andhra-pradesh-high-court/APHC010161352026 |
| `APHC010137352026` | Andhra Pradesh High Court | CMA 164/2026 | https://casestatus.in/case/andhra-pradesh-high-court/APHC010137352026 |
| `APHC010088742026` | Andhra Pradesh High Court | WP 5119/2026 | https://casestatus.in/case/andhra-pradesh-high-court/APHC010088742026 |
| `APHC010063162025` | Andhra Pradesh High Court | WP 3511/2025 | https://casestatus.in/case/andhra-pradesh-high-court/APHC010063162025 |
| `APHC010107482026` | Andhra Pradesh High Court | CRLP 1652/2026 | https://casestatus.in/case/andhra-pradesh-high-court/APHC010107482026 |
| `APHC010163542026` | Andhra Pradesh High Court | CRLP 2463/2026 | https://casestatus.in/case/andhra-pradesh-high-court/APHC010163542026 |
| `APHC010071522023` | Andhra Pradesh High Court | WP 4725/2023 | https://casestatus.in/case/andhra-pradesh-high-court/APHC010071522023 |

## Telangana High Court Seeds

| CNR | Court | Case / context | Source |
|---|---|---|---|
| `HBHC010570552025` | Telangana High Court | WP 29406/2025 | https://casestatus.in/case/telangana-high-court/HBHC010570552025 |
| `HBHC010488462023` | Telangana High Court | WA 942/2023 | https://www.scribd.com/document/794666920/High-Court-for-the-State-of-Telangana |
| `HBHC010273432015` | Telangana High Court | WP 16660/2015 | https://www.scribd.com/document/1012971565/High-Court-for-the-State-of-Telangana |
| `HBHC010420522023` | Telangana High Court | CRP 2499/2023 | https://www.collegesidekick.com/study-docs/5999747 |
| `HBHC010515192025` | Telangana High Court | CRLP 11097/2025 | https://www.scribd.com/document/937487794/High-Court-for-the-State-of-Telangana |
| `HBHC010180192023` | Telangana High Court | WP 9728/2023 | https://www.greentribunal.gov.in/sites/default/files/news_updates/OA%20297%20of%202024%20Report%20filed%20by%20R5.pdf |
| `HBHC010557092024` | Telangana High Court | WP 28753/2024 | https://www.scribd.com/document/937208095/Case-Status-Wp-No-28753-of-2024-Transport-Technics |
| `HBHC010382002023` | Telangana High Court | WP 21059/2023 | https://www.scribd.com/document/898479043/High-Court-for-the-State-of-Telangana |

## Andhra Pradesh District / Lower Court Seeds

| CNR | Court / district context | Case / context | Source |
|---|---|---|---|
| `APWG130003682012` | Senior Civil Judge, Tadepalligudem, West Godavari | Lower-court CNR referenced from AP High Court CRP pending-civil-revision report | https://cdnbbsr.s3waas.gov.in/s3ec0369f268fb2ba1068615b3219c6e8f/uploads/2024/03/2024032564.pdf |
| `APWG020002232008` | Principal Junior Civil Judge, Eluru, West Godavari | Lower-court CNR referenced from AP High Court CRP pending-civil-revision report | https://cdnbbsr.s3waas.gov.in/s3ec0369f268fb2ba1068615b3219c6e8f/uploads/2024/03/2024032564.pdf |
| `APWG140000242003` | Principal Junior Civil Judge, Tadepalligudem, West Godavari | Lower-court CNR referenced from AP High Court CRP pending-civil-revision report | https://cdnbbsr.s3waas.gov.in/s3ec0369f268fb2ba1068615b3219c6e8f/uploads/2024/03/2024032564.pdf |
| `APWG040000192007` | III Addl. District Judge, West Godavari at Bhimavaram | Lower-court CNR referenced from AP High Court CRP pending-civil-revision report | https://cdnbbsr.s3waas.gov.in/s3ec0369f268fb2ba1068615b3219c6e8f/uploads/2024/03/2024032564.pdf |
| `APWG000004632013` | Tenancy Appellate Tribunal, West Godavari | Lower-court CNR referenced from AP High Court CRP pending-civil-revision report | https://cdnbbsr.s3waas.gov.in/s3ec0369f268fb2ba1068615b3219c6e8f/uploads/2024/03/2024032564.pdf |
| `APSR070007462023` | Rajam / Srikakulam lower court context | OS 47/2023; user-reported eCourts lookup in public legal forum | https://www.lawyersclubindia.com/forum/recovery-of-possession-title-of-immovable-property-236831.asp?offset=2 |

### Bulk Andhra Pradesh Lower-Court Seeds From AP High Court CRP Report

Source for every CNR in this block:
https://cdnbbsr.s3waas.gov.in/s3ec0369f268fb2ba1068615b3219c6e8f/uploads/2024/03/2024032564.pdf

Notes:

- Extracted from a public AP High Court pending-civil-revision report that lists
  lower-court CNRs.
- Mostly West Godavari lower-court CNRs, plus `AP37FC` family-court style
  prefixes visible in the same report.
- Some CNRs also appear in the detailed table above.
- Use these for parser/provider breadth and no-crash QA. Refresh from eCourts or
  provider output before asserting exact current status, next date, or parties.

```text
AP37FC0002282013
AP37FC0002442013
AP37FC0002452017
AP37FC0002542011
AP37FC0003812015
APWG000000142003
APWG000000192002
APWG000000302004
APWG000000422017
APWG000000592007
APWG000000982015
APWG000001102013
APWG000001702014
APWG000002122010
APWG000002282009
APWG000002432009
APWG000003062008
APWG000004302010
APWG000004572010
APWG000004632013
APWG000004672013
APWG000004702009
APWG000008712014
APWG000008992014
APWG000010052012
APWG000010102016
APWG000012422016
APWG000014262012
APWG000014502014
APWG000014562012
APWG000017432018
APWG000019682015
APWG000022792017
APWG000025702018
APWG000025712018
APWG010000842015
APWG010000852015
APWG010001832008
APWG010002042007
APWG010006672017
APWG020002232008
APWG020008652016
APWG020013812015
APWG040000192007
APWG040002862017
APWG050000502010
APWG050000712008
APWG050000992016
APWG050001022014
APWG050001052009
APWG050001052011
APWG050001942014
APWG050002562013
APWG060003892013
APWG090000802016
APWG090011012016
APWG0A0000112007
APWG0A0000122012
APWG0A0000142015
APWG0A0000322012
APWG0A0003122014
APWG0B0000172004
APWG0B0000262004
APWG0B0000472008
APWG0B0000692015
APWG0B0000972009
APWG0B0003002014
APWG0C0001392013
APWG0C0004942017
APWG0D0000302008
APWG0D0001552016
APWG0D0001832011
APWG0D0002472012
APWG0D0004192018
APWG0E0001342010
APWG0E0002082015
APWG0F0000212015
APWG0F0001062011
APWG110000212011
APWG110000272016
APWG110000472009
APWG110000722011
APWG130000032008
APWG130000082002
APWG130000402010
APWG130000522007
APWG130003682012
APWG130005612014
APWG140000242003
APWG140000392014
APWG140001562012
APWG140005232011
APWG140005332018
APWG140005432011
APWG140006702012
APWG140007852012
APWG140008062016
APWG140009702012
APWG150000092015
APWG150000102015
APWG150000392016
APWG150000412015
APWG150000722014
APWG150000782015
APWG150001962016
APWG150001972016
APWG150001982016
APWG160000042007
APWG160000112009
APWG160000342010
APWG160000422011
APWG160000442011
APWG160000672012
APWG170000592009
APWG170001062010
APWG170002542012
APWG170003272013
APWG170008962016
APWG170009672016
APWG180000162009
APWG180000242013
APWG180002742017
APWG190001382016
APWG1A0000632014
```

## Telangana District / Lower Court Seeds

| CNR | Court / district context | Case / context | Source |
|---|---|---|---|
| `TSKM020016592024` | Judicial First Class Magistrate, Kamareddy | MC 40/2024 maintenance petition referenced in Supreme Court matter summary | https://www.casemine.com/judgement/in/67392da65891a561b0d912ba |

### Verified Active / Diverse Telangana Lower-Court QA Matrix

Use this matrix for the first meaningful Telangana lower-court QA pass. These are
source-verifiable cases with visible court, status, case type/category, and
district/practice-area variety. "Active" means the source reports `Pending`; the
next-date field may be stale and must be refreshed during the QA run.

| CNR | Status from source | Court / district | Case type / practice area | QA scenario | Source |
|---|---|---|---|---|---|
| `TSRA460113362022` | Pending | Prl. Jr. Civil Courts, Kukatpally / Ranga Reddy | Criminal Complaint Case; cyber crime / IPC 354-D, 506 | Active criminal case, summons-to-witnesses history, police as petitioner | https://ecourtsindia.com/cnr/TSRA460113362022 |
| `TSHC070012162023` | Pending | Jr. Civil Courts, Secunderabad - CCC | Original Suit; CPC 26 | Active civil suit, IA/process records, multiple respondents | https://ecourtsindia.com/cnr/TSHC070012162023 |
| `TSPD040013702025` | Pending | Jr. Civil Courts, Godavarikhani | Criminal Complaint Case; BNS 329, 296(B), 351, 3 | Newer BNS criminal case and 2025 filing | https://ecourtsindia.com/cnr/TSPD040013702025 |
| `TSAD000002232026` | Pending | Adilabad District Court, Adilabad | District court criminal; BNS 108 | 2026 district sessions-style criminal case and engaging-advocate stage | https://ecourtsindia.com/cnr/TSAD000002232026 |
| `TSFC090001482025` | Pending | Family Court, Karimnagar | Domestic Violence Case; PWDVA 12 | Family/DV workflow and protected-party style matter | https://ecourtsindia.com/cnr/TSFC090001482025 |
| `TSHC010012532025` | Pending | City Civil Court, Hyderabad | Original Suit; CPC 26, O. VII R. 1 | City civil original suit with process/enquiry stages | https://ecourtsindia.com/cnr/TSHC010012532025 |
| `TSSR050000762022` | Pending | Suryapet District Court, Suryapet | Criminal Complaint Case; IPC 420, 506 | Cheating/criminal complaint with long hearing history | https://ecourtsindia.com/cnr/TSSR050000762022 |
| `TSFC240004312023` | Pending | Family Court, Medak / Sangareddy | Misc. Judicial Case; Hindu Marriage Act 13(ia)(ib) | Matrimonial/family matter with masked parties | https://ecourtsindia.com/cnr/TSFC240004312023 |
| `TSHC040074502024` | Pending | City Civil Court, Hyderabad | Original Suit; CPC 26 | Multi-respondent civil suit and IA/process parsing | https://ecourtsindia.com/cnr/TSHC040074502024 |
| `TSMA030021742022` | Pending | Mahabubabad District Court, Mahabubabad | Criminal Complaint Case; IPC 498-A, 323, 504, 506 r/w 34 | Matrimonial-criminal / 498A workflow | https://ecourtsindia.com/cnr/TSMA030021742022 |
| `TSML000012972022` | Pending | Mancherial District Court / Mulugu context | District criminal; IPC 120-B, 449, 302, 394 r/w 34 | Serious criminal / sessions-style matter | https://ecourtsindia.com/cnr/TSML000012972022 |
| `TSKH0A0008532024` | Pending | Khammam District Court / Sathupally context | Original Suit; CPC O. 7 R. 1, 2 | Lower-court civil suit from Khammam/Sathupally | https://ecourtsindia.com/cnr/TSKH0A0008532024 |
| `TSMM110043592025` | Pending | Metropolitan Magistrate Court, Secunderabad | Criminal Complaint Case; Negotiable Instruments Act 138 | Cheque-bounce/NI Act case with company parties | https://ecourtsindia.com/cnr/TSMM110043592025 |
| `TSHM070124762025` | Pending | City Small Causes Court, Hyderabad | Criminal Complaint Case; Negotiable Instruments Act 138 | Fresh 2025 NI Act complaint in small-causes/metropolitan context | https://ecourtsindia.com/cnr/TSHM070124762025 |
| `TSHM0A0442122022` | Pending | City Small Causes Court, Hyderabad | Criminal Complaint Case; Negotiable Instruments Act 138 | Older active NI Act case with BW/NBW and commissioner-report stages | https://ecourtsindia.com/cnr/TSHM0A0442122022 |
| `TSME000015062025` | Pending | Medak District Court, Sangareddy | Maintenance Case label; Motor Vehicles Act 166 category | MACT-style claim, multiple claimants, insurer respondent, process parsing | https://ecourtsindia.com/cnr/TSME000015062025 |
| `TSHM0C0000582021` | Pending | City Small Causes Court, Hyderabad | Criminal Miscellaneous Application (DC); CrPC 239 | CBI/special court criminal miscellaneous workflow | https://ecourtsindia.com/cnr/TSHM0C0000582021 |

### Verified Real But Not Primary Active Seeds

Keep these for parser breadth, disposed-case behavior, true-copy/order parsing,
and stale/unknown-status handling. Do not use them as active-case assertions.

| CNR | Source-observed status / caveat | Court / district context | QA use | Source |
|---|---|---|---|---|
| `TSKM020016592024` | Supreme Court settlement says related proceedings disposed/quashed | Judicial First Class Magistrate, Kamareddy | Disposed/settlement cross-reference behavior | https://www.casemine.com/judgement/in/67392da65891a561b0d912ba |
| `TSJG030004212020` | Source shows `Unknown` but recent trial stages through 2025 | Jagtial District Court, Jagtial | Unknown-status handling with criminal complaint history | https://ecourtsindia.com/cnr/TSJG030004212020 |
| `TSKA030084192022` | Source shows `Unknown`; long civil evidence history | Kamareddy District Court, Kamareddy | Civil evidence-stage parsing; do not assert active | https://ecourtsindia.com/cnr/TSKA030084192022 |
| `TSKA0D0008212024` | Disposed | Jr. Civil Courts, Huzurabad | Disposed lower criminal/session-trial style case | https://ecourtsindia.com/cnr/TSKA0D0008212024 |
| `TSMN020000032011` | Disposed | Jr. Civil Courts, Mancherial | Older disposed civil suit / legacy-year parser | https://ecourtsindia.com/cnr/TSMN020000032011 |
| `TSHC040033532021` | Disposed | Jr. Civil Courts, Hyderabad - CCC | Disposed original suit with judgment/order links | https://ecourtsindia.com/cnr/TSHC040033532021 |
| `TSNI030030142023` | True-copy snippet only | Nizamabad lower-court context | Order-PDF / true-copy CNR extraction | https://ecourtsindia.com/truecopy/TSNI030030142023-orderno-1.pdf |
| `TSRA030041622021` | True-copy snippet only | Ranga Reddy lower-court context | Order-PDF / true-copy CNR extraction | https://ecourtsindia.com/truecopy/TSRA030041622021-orderno-1.pdf |
| `TSRA010003352022` | True-copy order snippet | Ranga Reddy at L.B. Nagar | Order text parsing and IA order behavior | https://ecourtsindia.com/cnr/TSRA010003352022/truecopy/order-1.pdf |
| `TSRA010009682020` | True-copy snippet only | Ranga Reddy lower-court context | Districts mirror true-copy URL variant | https://districts.ecourtsindia.com/cnr/TSRA010009682020/truecopy/order-1.pdf |
| `TSRA010006532024` | True-copy snippet only | Ranga Reddy lower-court context | Order-PDF / true-copy CNR extraction | https://ecourtsindia.com/cnr/TSRA010006532024/truecopy/order-1.pdf |

### Removed From Trusted Telangana QA Set

The previous bulk Telangana search-page block was removed from the trusted count.
Those CNRs did not consistently resolve by exact-CNR web search, so they should
not be used for QA until each one has a visible case page, source snippet, or
provider response snapshot.

## Prefixes Observed

| Prefix | Observed meaning |
|---|---|
| `APHC01` | Andhra Pradesh High Court |
| `HBHC01` | Telangana High Court / Hyderabad High Court case-status system |
| `AP37FC` | Andhra Pradesh lower-court/family-court style prefix observed in AP High Court CRP report |
| `APWG` | Andhra Pradesh, West Godavari lower-court examples |
| `APSR` | Andhra Pradesh, Srikakulam/Rajam lower-court example |
| `TSHC04` | Telangana, Jr. Civil Courts, Hyderabad - CCC examples |
| `TSHC07` | Telangana, Jr. Civil Courts, Secunderabad - CCC example |
| `TSHC01` | Telangana, City Civil Court, Hyderabad example |
| `TSJG03` | Telangana, Jagtial district/lower-court example |
| `TSKA03` | Telangana, Kamareddy district/lower-court examples |
| `TSKA0D` | Telangana, Huzurabad lower-court example surfaced in indexed search |
| `TSKH0A` | Telangana, Khammam/Sathupally lower-court example |
| `TSKM` | Telangana, Kamareddy lower-court example |
| `TSAD00` | Telangana, Adilabad District Court example |
| `TSFC09` | Telangana, Family Court, Karimnagar example |
| `TSFC24` | Telangana, Family Court, Medak/Sangareddy example |
| `TSHM07` | Telangana, City Small Causes Court, Hyderabad NI Act example |
| `TSHM0A` | Telangana, City Small Causes / special magistrate Hyderabad NI Act examples |
| `TSHM0C` | Telangana, City Small Causes / CBI special criminal miscellaneous example |
| `TSMA03` | Telangana, Mahabubabad District Court example |
| `TSME00` | Telangana, Medak/Sangareddy motor accident claim example |
| `TSML00` | Telangana, Mancherial/Mulugu district criminal example |
| `TSMM11` | Telangana, Metropolitan Magistrate Court, Secunderabad NI Act example |
| `TSMN02` | Telangana, Mancherial lower-court example |
| `TSNI03` | Telangana, Nizamabad lower-court true-copy example |
| `TSPD04` | Telangana, Godavarikhani/Peddapalli lower-court example |
| `TSRA01` | Telangana, Ranga Reddy at L.B. Nagar / lower-court true-copy examples |
| `TSRA03` | Telangana, Ranga Reddy lower-court true-copy example |
| `TSRA46` | Telangana, Prl. Jr. Civil Courts, Kukatpally example |
| `TSSR05` | Telangana, Suryapet District Court example |

## Next Research Instructions

For the next expansion pass:

1. Prefer official eCourts/NJDG/court PDFs where accessible.
2. Use public mirrors only when they expose a CNR and enough case context to classify the court.
3. Capture source URL, court level, district, case type/year, status if visible, and whether source is official/mirror/forum.
4. Normalize CNRs to 16 alphanumeric characters without hyphens/spaces in the seed table.
5. Add 300-400 entries with better AP/Telangana district spread before treating
   this as a stronger overnight QA matrix.

Suggested search shapes:

```text
"CNR No." +"APHC010" +"Andhra Pradesh High Court"
+"CNR No." +"HBHC010" +"High Court for the State of Telangana"
+"CNR No." +"APWG" +"Senior Civil Judge"
+"CNR No." +"APSR" +"Junior Civil Judge"
+"CNR No." +"TSKM" +"Judicial First Class Magistrate"
+"LC CNR no." +"High Court Andhra Pradesh at Amaravati"
```
