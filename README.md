# StakeholderDAO

Investor governance infrastructure tokenizing shareholder rights with on-chain vote aggregation primitives for the Stacks blockchain.

## Overview

StakeholderDAO provides a decentralized governance framework that enables stakeholders to participate in organizational decision-making through token-weighted voting. The smart contract implements a complete proposal lifecycle management system with configurable quorum requirements and transparent vote aggregation.

## Features

- **Governance Token System**: Fungible token implementation representing voting power and stakeholder rights
- **Proposal Management**: Create, vote on, execute, and cancel governance proposals
- **Token-Weighted Voting**: Each stakeholder's voting power is proportional to their token balance
- **Quorum-Based Decisions**: Configurable quorum percentage ensures adequate participation
- **Vote Transparency**: On-chain record of all votes with individual voter weights
- **Time-Bounded Proposals**: Proposals have defined start and end blocks for voting periods
- **Execution Controls**: Proposals can only be executed after voting period ends and if passed
- **Stakeholder Registry**: Automatic tracking of all token holders

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v3
- **Token Standard**: Fungible Token (SIP-010 compatible)
- **Contract Version**: 1.0.0
- **Default Quorum**: 50% of total token supply
- **Proposal Limits**:
  - Title: 100 characters (ASCII)
  - Description: 500 characters (ASCII)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (for development scripts)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd StakeholderDAO
```

2. Navigate to the contract directory:
```bash
cd StakeholderDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests (if available):
```bash
clarinet test
```

5. Check contract syntax:
```bash
clarinet check
```

## Usage Examples

### Minting Governance Tokens

The contract owner can mint tokens to stakeholders:

```clarity
(contract-call? .StakeholderDAO mint u1000 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Creating a Proposal

Any token holder can create a proposal:

```clarity
(contract-call? .StakeholderDAO create-proposal
    "Increase Marketing Budget"
    "Proposal to allocate 100,000 STX for Q1 marketing initiatives"
    u144) ;; duration in blocks (~24 hours)
```

### Voting on a Proposal

Token holders vote with their full token balance:

```clarity
;; Vote in favor
(contract-call? .StakeholderDAO vote u1 true)

;; Vote against
(contract-call? .StakeholderDAO vote u1 false)
```

### Executing a Proposal

After the voting period ends, anyone can execute a passed proposal:

```clarity
(contract-call? .StakeholderDAO execute-proposal u1)
```

### Checking Proposal Status

Query the current status of any proposal:

```clarity
(contract-call? .StakeholderDAO get-proposal-status u1)
```

Returns:
```clarity
{
    passed: bool,
    quorum-reached: bool,
    votes-for: uint,
    votes-against: uint,
    executed: bool,
    cancelled: bool,
    active: bool
}
```

## Contract Functions Documentation

### Public Functions

#### `mint`
Mints new governance tokens (owner only).

**Parameters:**
- `amount` (uint): Number of tokens to mint
- `recipient` (principal): Address to receive tokens

**Returns:** `(response bool uint)`

**Errors:**
- `u100`: Not contract owner
- `u107`: Invalid parameters (amount must be > 0)

---

#### `transfer`
Transfers governance tokens between addresses.

**Parameters:**
- `amount` (uint): Number of tokens to transfer
- `sender` (principal): Source address
- `recipient` (principal): Destination address
- `memo` (optional buff 34): Optional transfer memo

**Returns:** `(response bool uint)`

**Errors:**
- `u100`: Sender is not tx-sender
- `u107`: Invalid parameters (amount must be > 0)

---

#### `create-proposal`
Creates a new governance proposal.

**Parameters:**
- `title` (string-ascii 100): Proposal title
- `description` (string-ascii 500): Detailed description
- `duration` (uint): Voting period in blocks

**Returns:** `(response uint uint)` - Returns proposal ID

**Errors:**
- `u101`: Not a stakeholder (must hold tokens)
- `u107`: Invalid parameters (duration must be > 0)

---

#### `vote`
Casts a vote on an active proposal.

**Parameters:**
- `proposal-id` (uint): ID of the proposal
- `vote-for` (bool): true for yes, false for no

**Returns:** `(response bool uint)`

**Errors:**
- `u102`: Proposal not found
- `u103`: Proposal expired
- `u104`: Proposal not active
- `u105`: Already voted
- `u106`: Insufficient tokens
- `u108`: Proposal already executed

---

#### `execute-proposal`
Executes a proposal that has passed (after voting period).

**Parameters:**
- `proposal-id` (uint): ID of the proposal to execute

**Returns:** `(response bool uint)`

**Errors:**
- `u102`: Proposal not found
- `u104`: Proposal still active (voting not ended)
- `u108`: Already executed
- `u109`: Quorum not reached or no majority

---

#### `cancel-proposal`
Cancels a proposal (proposer or owner only).

**Parameters:**
- `proposal-id` (uint): ID of the proposal to cancel

**Returns:** `(response bool uint)`

**Errors:**
- `u100`: Not authorized (must be proposer or owner)
- `u102`: Proposal not found
- `u104`: Proposal already cancelled
- `u108`: Proposal already executed

---

#### `set-quorum-percentage`
Updates the quorum requirement (owner only).

**Parameters:**
- `new-percentage` (uint): New quorum percentage (1-100)

**Returns:** `(response bool uint)`

**Errors:**
- `u100`: Not contract owner
- `u107`: Invalid parameters (must be 1-100)

---

### Read-Only Functions

#### `get-balance`
Returns the governance token balance for an account.

**Parameters:**
- `account` (principal): Address to query

**Returns:** `(response uint uint)`

---

#### `get-total-supply`
Returns the total supply of governance tokens.

**Returns:** `(response uint uint)`

---

#### `get-proposal`
Retrieves full proposal details.

**Parameters:**
- `proposal-id` (uint): Proposal ID

**Returns:** `(response (optional proposal-data) uint)`

---

#### `get-vote`
Retrieves a specific vote record.

**Parameters:**
- `proposal-id` (uint): Proposal ID
- `voter` (principal): Voter address

**Returns:** `(response (optional {vote: bool, weight: uint}) uint)`

---

#### `get-proposal-status`
Returns comprehensive status information for a proposal.

**Parameters:**
- `proposal-id` (uint): Proposal ID

**Returns:** `(response status-object uint)` (see Usage Examples)

---

#### `get-quorum-percentage`
Returns the current quorum requirement.

**Returns:** `(response uint uint)`

---

#### `is-stakeholder`
Checks if an address holds governance tokens.

**Parameters:**
- `account` (principal): Address to check

**Returns:** `(response bool uint)`

---

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contract StakeholderDAO
```

3. Mint initial tokens to test accounts:
```clarity
(contract-call? .StakeholderDAO mint u10000 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment on [Stacks Explorer Testnet](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Ensure thorough testing on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify on [Stacks Explorer](https://explorer.stacks.co/)

**Important:** Mainnet deployments are permanent and irreversible. Ensure comprehensive testing beforehand.

## Security Notes

### Access Controls

- **Contract Owner Privileges**: The deploying address has exclusive rights to:
  - Mint new governance tokens
  - Cancel any proposal
  - Modify quorum percentage

- **Stakeholder Rights**: Any token holder can:
  - Create proposals
  - Vote on proposals (one vote per proposal)
  - Execute passed proposals

### Security Considerations

1. **Token Distribution**: Initial token minting is controlled by contract owner. Ensure fair and transparent distribution.

2. **Voting Power Centralization**: Large token holders have proportionally larger voting power. Consider implementing delegation mechanisms in future versions.

3. **Proposal Execution**: Currently, proposal execution only marks proposals as executed. Integration with additional contract logic should be implemented carefully.

4. **Vote Immutability**: Votes cannot be changed once cast. Stakeholders should carefully review proposals before voting.

5. **Quorum Attacks**: With low token distribution, small groups could meet quorum. Ensure adequate token distribution before critical proposals.

6. **Block Time Consideration**: Stacks block times average ~10 minutes. Calculate proposal durations accordingly (144 blocks ≈ 24 hours).

### Best Practices

- Always test proposals on devnet/testnet first
- Document proposal intentions clearly in descriptions
- Set appropriate voting durations for proposal complexity
- Monitor quorum requirements relative to active token holder participation
- Implement multi-signature controls for contract owner operations in production environments
- Consider implementing time-locks for critical parameter changes

### Audit Status

This contract has not undergone a professional security audit. It is recommended to:
- Conduct thorough internal testing
- Perform a professional security audit before mainnet deployment
- Start with limited token supply and permissions
- Gradually increase system capabilities as confidence grows

## Error Codes Reference

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action requires contract owner privileges |
| u101 | err-not-stakeholder | Caller must hold governance tokens |
| u102 | err-proposal-not-found | Proposal ID does not exist |
| u103 | err-proposal-expired | Voting period has ended |
| u104 | err-proposal-not-active | Proposal is not in active voting state |
| u105 | err-already-voted | Voter has already cast vote on this proposal |
| u106 | err-insufficient-tokens | Voter does not hold any tokens |
| u107 | err-invalid-parameters | Function parameters are invalid |
| u108 | err-proposal-already-executed | Proposal has already been executed |
| u109 | err-quorum-not-reached | Insufficient votes to meet quorum or no majority |

## Contributing

Contributions are welcome. Please:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## License

[Specify your license here]

## Support

For questions, issues, or contributions, please [open an issue](link-to-issues) on the project repository.

## Roadmap

Potential future enhancements:
- Vote delegation mechanisms
- Weighted proposal thresholds
- Multi-action proposal execution
- Integration with external contracts
- Governance token vesting schedules
- Snapshot-based voting to prevent vote buying
- Emergency pause functionality
- Proposal categorization and filtering
