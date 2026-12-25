# Data and access policy (extract), version 3.1, effective 1 January 2025

## A. Accounts and access

- **A1** Every account belongs to one named person or one named service. Shared accounts are not allowed.
- **A2** Every account must appear in the access register with an owner, a purpose and an approved level of access.
- **A3** Access is limited to what the role needs. Only database administrators may hold administrative privileges, or the right to pass access to others.
- **A4** Access is removed on the day a person leaves. When a person changes role, the old access is removed within five working days.
- **A5** Third-party and temporary accounts carry an expiry date and are removed when it passes.
- **A6** Accounts are restricted to the hosts they need.
- **A7** The register is recertified by business owners every six months.

## B. Authentication and settings

- **B1** Passwords have at least 14 characters and must not be blank or derived from the account name. The server enforces the rule.
- **B2** Accounts lock after five failed attempts.
- **B3** Deprecated authentication methods are not used.
- **B4** Remote connections are encrypted.
- **B5** The server runs with the approved settings. Any difference needs a change ticket.
- **B6** Credentials are kept in the vault, never in tables, code or scripts.

## C. Data

- **C1** Payroll, bank, tax and identity data are Restricted. Copies need an approved ticket, an owner and a deletion date.
- **C2** Code that runs with its owner's rights is reviewed before release, and its owner must be an active account.
- **C3** Logs and job records may not be altered or deleted inside the retention period of 24 months.

## D. Finance

- **D1** No one approves their own request, journal, payment or payroll run.
- **D2** Vendor payments follow the delegation of authority. Orders may not be split to stay under a limit.
- **D3** Every vendor payment has a purchase order and goes to the account in the vendor master.
- **D4** Vendor and employee bank details are changed only on written evidence, with the reason recorded.
- **D5** Nothing is posted to a closed period without the CFO's written approval.
- **D6** Voucher numbers are sequential. Cancelled vouchers stay on file as cancelled.
- **D7** Payments are released on working days between 07:00 and 19:00.

## E. Changes, logging and recovery

- **E1** Every new or changed database object has a ticket approved by someone other than the requester before it goes live.
- **E2** Application access is logged without gaps, and access to Restricted data can be traced to a person.
- **E3** Binary logs are kept for at least 14 days.
- **E4** All production schemas are backed up every night. The recovery point objective is 24 hours and the recovery time objective is 4 hours.
- **E5** A full restore is tested every quarter and the result is recorded.
