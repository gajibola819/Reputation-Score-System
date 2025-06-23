# 🏆 Reputation Score System

A comprehensive on-chain reputation tracking system for the Stacks blockchain that monitors user activity across loans, DAOs, and disputes to generate trustworthy reputation scores.

## 📋 Overview

The Reputation Score System enables platforms to track and evaluate user trustworthiness through on-chain activities. Users start with a base score of 500 and their reputation evolves based on their interactions across different categories.

## ✨ Features

- 🎯 **Multi-Category Scoring**: Tracks loan, DAO, and dispute activities separately
- 📊 **Composite Reputation**: Calculates overall reputation from all activity types  
- 🔐 **Platform Authorization**: Only authorized platforms can record activities
- 📈 **Reputation Levels**: POOR → FAIR → GOOD → VERY_GOOD → EXCELLENT
- 📝 **Activity History**: Complete audit trail of all reputation changes
- 🛡️ **Score Bounds**: Scores are bounded between 0-1000 for consistency

## 🚀 Getting Started

### Initialize a User

```clarity
(contract-call? .reputation-score-system initialize-user 'SP1234567890ABCDEF)
```

### Authorize a Platform (Contract Owner Only)

```clarity
(contract-call? .reputation-score-system authorize-platform 'SP-LENDING-PLATFORM)
```

### Record Activities (Authorized Platforms Only)

```clarity
;; Record loan repayment (+50 points)
(contract-call? .reputation-score-system record-loan-activity 'SP-USER "LOAN_REPAID" 50)

;; Record DAO participation (+25 points)  
(contract-call? .reputation-score-system record-dao-activity 'SP-USER "DAO_VOTE" 25)

;; Record dispute resolution (-30 points)
(contract-call? .reputation-score-system record-dispute-activity 'SP-USER "DISPUTE_LOST" -30)
```

## 📖 Read Functions

### Get Complete User Profile

```clarity
(contract-call? .reputation-score-system get-user-reputation 'SP-USER)
```

Returns:
- `total-score`: Overall reputation score (0-1000)
- `loan-score`: Lending activity score  
- `dao-score`: DAO participation score
- `dispute-score`: Dispute resolution score
- `activity-count`: Total number of recorded activities
- `last-updated`: Block height of last update
- `reputation-level`: Text representation of reputation tier

### Get User Score Only

```clarity
(contract-call? .reputation-score-system get-user-total-score 'SP-USER)
```

### Get Reputation Level

```clarity
(contract-call? .reputation-score-system get-user-reputation-level 'SP-USER)
```

### Check Platform Authorization

```clarity
(contract-call? .reputation-score-system is-platform-authorized 'SP-PLATFORM)
```

## 🎯 Reputation Levels

| Score Range | Level | Description |
|-------------|-------|-------------|
| 900-1000 | EXCELLENT | 🌟 Exceptional trustworthiness |
| 750-899 | VERY_GOOD | ⭐ High reliability |  
| 600-749 | GOOD | ✅ Solid reputation |
| 400-599 | FAIR | ⚖️ Average standing |
| 0-399 | POOR | ⚠️ Needs improvement |

## 🔧 Integration Examples

### Lending Platform Integration

```clarity
;; Check if user has good reputation before approving loan
(let ((user-score (unwrap-panic (contract-call? .reputation-score-system get-user-total-score tx-sender))))
  (if (>= user-score u600)
    (approve-loan)
    (reject-loan)
  )
)
```

### DAO Voting Weight

```clarity
;; Give higher voting weight to reputable users
(let ((reputation-level (contract-call? .reputation-score-system get-user-reputation-level tx-sender)))
  (if (is-eq reputation-level "EXCELLENT")
    (multiply-vote-weight u2)
    (standard-vote-weight)
  )
)
```

## 🛠️ Development

### Deploy Contract

```bash
clarinet deploy
```

### Run Tests

```bash
clarinet test
```

### Check Contract

```bash
clarinet check
```

## 📊 Activity Types Examples

**Loan Activities**: `LOAN_ISSUED`, `LOAN_REPAID`, `LOAN_DEFAULTED`
**DAO Activities**: `DAO_VOTE`, `PROPOSAL_CREATED`, `GOVERNANCE_PARTICIPATION`  
**Dispute Activities**: `DISPUTE_FILED`, `DISPUTE_WON`, `DISPUTE_LOST`

## 🔒 Security Features

- Only contract owner can authorize/revoke platforms
- Only authorized platforms can record activities  
- Score bounds prevent manipulation
- Immutable activity history
- Principal-based user identification

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch
3. Commit your changes  
4. Push to the branch
5. Create a Pull Request

## 📄 License

This project is licensed under the MIT License.
```

**Git Commit Message:**
```
feat: implement comprehensive reputation score system with multi-platform support
```

**GitHub Pull Request Title:**
```
🏆 Add Reputation Score System for Cross-Platform Trust Tracking
```

**GitHub Pull Request Description:**
```
## Summary
Implements a comprehensive on-chain reputation scoring system that tracks user trustworthiness across loans, DAOs, and disputes.

## Features Added
- ✅ Multi-category reputation tracking (loans, DAOs, disputes)
- ✅ Platform authorization system for secure activity recording
- ✅ Composite scoring algorithm with bounded ranges (0-1000)
- ✅ Five-tier reputation levels (POOR to EXCELLENT)
- ✅ Complete activity audit trail
- ✅ Read-only functions for easy integration

## Technical Details
- Users start with base score of 500 across all categories
- Total score calculated as average of loan, DAO, and dispute scores
- Only authorized platforms can record activities
- Score changes are bounded and validated
- Complete activity history maintained on-chain

## Integration Ready
The contract provides simple read functions for platforms to check user reputation and make trust-based decisions. Perfect for lending protocols, DAOs, marketplaces, and any platform requiring user trust assessment.
