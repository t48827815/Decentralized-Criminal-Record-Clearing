# 🏛️ Decentralized Criminal Record Clearing

A secure blockchain-based system for managing criminal record expungement requests with court approval mechanisms.

## 📋 Overview

This smart contract enables individuals to submit expungement requests for their criminal records while ensuring proper court oversight and approval processes. The system maintains transparency while protecting sensitive information through decentralized verification.

## ✨ Features

- 📝 **Submit Expungement Requests**: Citizens can request record clearing
- 👨‍⚖️ **Court Official Management**: Authorized officials can approve/reject requests  
- ✅ **Multi-Approval System**: Requires 2+ court approvals for expungement
- 🔍 **Verification System**: Public verification of expunged records
- 🛡️ **Access Control**: Role-based permissions for different user types
- 📊 **Status Tracking**: Real-time status updates for all requests

## 🚀 Getting Started

### Prerequisites

- Clarinet CLI installed
- Stacks wallet for testing

### Installation

```bash
clarinet new criminal-record-clearing
cd criminal-record-clearing
```

Copy the contract code to `contracts/criminal-record-clearing.clar`

### Testing

```bash
clarinet console
```

## 📖 Usage

### For Contract Owner

#### Add Court Official
```clarity
(contract-call? .criminal-record-clearing add-court-official 'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE "Judge Smith" "Superior Court")
```

#### Revoke Court Official
```clarity
(contract-call? .criminal-record-clearing revoke-court-official 'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE)
```

### For Citizens

#### Submit Expungement Request
```clarity
(contract-call? .criminal-record-clearing submit-expungement-request "CASE-2020-001" u2020 "Misdemeanor Theft")
```

#### Withdraw Request
```clarity
(contract-call? .criminal-record-clearing withdraw-request u1)
```

### For Court Officials

#### Approve Expungement
```clarity
(contract-call? .criminal-record-clearing approve-expungement u1 (some "Meets all criteria for expungement"))
```

#### Reject Expungement
```clarity
(contract-call? .criminal-record-clearing reject-expungement u1 (some "Insufficient time elapsed since conviction"))
```

### For Public Verification

#### Verify Expungement Status
```clarity
(contract-call? .criminal-record-clearing verify-expungement u1)
```

#### Get Record Details
```clarity
(contract-call? .criminal-record-clearing get-record u1)
```

## 🔧 Contract Functions

### Public Functions

| Function | Description | Access Level |
|----------|-------------|--------------|
| `add-court-official` | Add authorized court official | Owner Only |
| `revoke-court-official` | Remove court official authorization | Owner Only |
| `submit-expungement-request` | Submit new expungement request | Public |
| `approve-expungement` | Approve expungement request | Court Officials |
| `reject-expungement` | Reject expungement request | Court Officials |
| `withdraw-request` | Withdraw pending request | Applicant Only |
| `update-record-status` | Update record status | Owner Only |

### Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-record` | Get record details by ID |
| `get-court-official` | Get court official information |
| `verify-expungement` | Verify expungement status |
| `get-approval-count` | Get number of approvals |
| `is-court-official` | Check if address is authorized official |

## 📊 Data Structures

### Criminal Record
- `applicant`: Principal who submitted request
- `case-number`: Original case identifier
- `conviction-date`: Date of conviction
- `offense-type`: Type of offense
- `status`: Current status (pending/approved/rejected/withdrawn)
- `created-at`: Block height when created
- `expunged-at`: Block height when expunged (if applicable)

### Court Official
- `name`: Official's name
- `court-jurisdiction`: Court jurisdiction
- `authorized`: Authorization status
- `added-at`: Block height when added

## 🔒 Security Features

- ✅ Role-based access control
- ✅ Multi-signature approval requirement
- ✅ Immutable audit trail
- ✅ Prevention of self-approval
- ✅ Status validation checks

## 🎯 Status Types

- `pending`: Awaiting court review
- `approved`: Expungement granted (2+ approvals)
- `rejected`: Expungement denied
- `withdrawn`: Request withdrawn by applicant

## 🤝 Contributing

1. Fork the repository
2. Create feature branch
3. Add tests for new functionality
4. Submit pull request

## 📄 License

MIT License - see LICENSE file for details

## ⚠️ Disclaimer

This is a demonstration smart contract. Consult legal professionals before implementing in production environments involving actual criminal records.
```

**Git Commit Message:**
```
feat: implement decentralized criminal record clearing system with court approval workflow
```

**GitHub Pull Request Title:**
```
🏛️ Add Criminal Record Clearing Smart Contract with Multi-Approval System
```

**GitHub Pull Request Description:**
```
## Summary
Implements a comprehensive decentralized criminal record clearing system that enables secure management of expungement requests with proper court oversight.

## What's Added
- ✅ Complete Clarity smart contract for criminal record expungement
- ✅ Multi-approval system requiring 2+ court officials for expungement
- ✅ Role-based access control (Owner, Court Officials, Citizens)
- ✅ Comprehensive request lifecycle management (submit, approve, reject, withdraw)
- ✅ Public verification system for expunged records
- ✅ Immutable audit trail for all actions
- ✅ Security measures preventing self-approval and unauthorized access

## Key Features
- 📝 Citizens can submit expungement requests with case details
- 👨‍⚖️ Court officials can approve/reject requests with notes
- 🔍 Public verification of expungement status
- 🛡️ Secure authorization system for court officials
- 📊 Real-time status tracking and approval counting

## Contract Functions
- **Management**: Add/revoke court officials, update statuses
- **Requests**: Submit, withdraw, approve, reject expungement requests  
- **Verification**: Public verification and record lookup functions
- **Security**: Role validation, status checks, approval requirements

Ready
