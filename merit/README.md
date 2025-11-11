# Meritchain

**Decentralized Professional Opportunity Ledger**

Meritchain is a blockchain-based smart contract system built on Stacks that revolutionizes professional opportunity management through transparent, immutable, and decentralized protocols.

## Overview

Meritchain provides a trustless infrastructure for organizations to register professional opportunities and for candidates to submit their proposals on-chain. By leveraging blockchain technology, we ensure transparency, immutability, and fairness in the professional engagement lifecycle.

## Key Features

### For Opportunity Issuers
- **Register Opportunities**: Create professional engagements with detailed scope and compensation terms
- **Revise Postings**: Update opportunity details while maintaining audit trail via revision blocks
- **Evaluate Candidates**: Review and update candidate evaluation states transparently
- **Archive Opportunities**: Close engagements when filled or no longer available

### For Candidates
- **Submit Proposals**: Apply to opportunities with on-chain proposal documentation
- **Transparent Status**: Track evaluation state changes immutably recorded on the blockchain
- **Duplicate Prevention**: Built-in safeguards against multiple submissions to the same opportunity

## Smart Contract Architecture

### Data Structures

**Opportunity Ledger**
```clarity
{ opportunity-id: uint } →
{ issuer, designation, scope, compensation, is-open, inception-block, revision-block }
```

**Candidate Submissions**
```clarity
{ opportunity-id: uint, candidate: principal } →
{ proposal, evaluation-state, submission-block }
```

### Core Functions

#### Public Functions
- `register-opportunity` - Create a new professional opportunity
- `revise-opportunity` - Update existing opportunity details
- `submit-candidacy` - Submit a proposal for an opportunity
- `archive-opportunity` - Close an opportunity to new submissions
- `update-evaluation-state` - Change candidate evaluation status

#### Read-Only Functions
- `retrieve-opportunity` - Get opportunity details
- `retrieve-submission` - Get candidate submission details
- `retrieve-opportunity-count` - Get total opportunities registered
- `retrieve-submission-tally` - Get submission count for an opportunity

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u1 | ERR-INVALID-COMPENSATION | Compensation value must be greater than zero |
| u2 | ERR-OPPORTUNITY-NOT-FOUND | Requested opportunity does not exist |
| u3 | ERR-OPPORTUNITY-CLOSED | Opportunity is no longer accepting submissions |
| u4 | ERR-UNAUTHORIZED-ACTION | Caller lacks permission for this action |
| u5 | ERR-DUPLICATE-SUBMISSION | Candidate has already submitted to this opportunity |
| u6 | ERR-INVALID-OPPORTUNITY-ID | Invalid or out-of-range opportunity identifier |
| u7 | ERR-INVALID-EVALUATION-STATE | Evaluation state must be: accepted, declined, or under-review |
| u8 | ERR-INVALID-INPUT-DATA | Input data failed validation checks |

## Security Features

- **Input Validation**: All string inputs are validated for length and content
- **Authorization Checks**: Only opportunity issuers can modify their postings
- **State Management**: Prevents operations on closed opportunities
- **Duplicate Prevention**: Blocks multiple submissions from the same candidate
- **Principal Verification**: Ensures candidates cannot update their own evaluation states

## Deployment

Deploy to Stacks blockchain using Clarinet:

```bash
clarinet contract deploy meritchain
```