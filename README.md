# UrbanDAO

A community planning governance smart contract for neighborhood development decisions and infrastructure project prioritization via participatory voting and fund allocation on the Stacks blockchain.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage](#usage)
- [Contract Functions](#contract-functions)
- [Deployment](#deployment)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

UrbanDAO is a decentralized autonomous organization (DAO) contract built in Clarity for the Stacks blockchain. It enables communities to collectively govern neighborhood development by proposing, voting on, and funding infrastructure projects. Members contribute to a shared treasury and participate in democratic decision-making processes to prioritize community initiatives.

### How It Works

1. Community members join the DAO by contributing a minimum amount of STX
2. Members propose infrastructure projects with detailed descriptions and funding requests
3. Proposals enter a voting period where members cast weighted votes
4. Projects meeting quorum and approval thresholds receive funding from the treasury
5. Funded projects are executed and marked as completed

## Features

### Membership System
- Open membership with minimum contribution requirement
- Voting power increases with additional contributions
- Member tracking including join date, contributions, and proposals created

### Project Lifecycle Management
- Six-stage project workflow: Proposed, Voting, Approved, Rejected, Funded, Completed
- Categorized project proposals with detailed descriptions
- Project prioritization system for ranking initiatives

### Democratic Voting
- Configurable voting period (default: ~10 days / 1440 blocks)
- Quorum requirement (30% of members must participate)
- Approval threshold (51% support required)
- Weighted voting based on member contributions

### Treasury Management
- Collective fund pooling from member contributions
- Transparent balance tracking
- Controlled fund disbursement for approved projects

### Governance Controls
- Owner-controlled administrative functions
- Configurable minimum contribution amounts
- Project funding authorization

## Technical Specifications

| Specification | Value |
|--------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Voting Period | 1440 blocks (~10 days) |
| Quorum | 30% of members |
| Approval Threshold | 51% |
| Default Min Contribution | 1,000,000 microSTX (1 STX) |

### Project Status Codes

| Code | Status | Description |
|------|--------|-------------|
| 0 | Proposed | Initial state after creation |
| 1 | Voting | Active voting period |
| 2 | Approved | Passed quorum and approval threshold |
| 3 | Rejected | Failed to meet voting requirements |
| 4 | Funded | Treasury funds disbursed |
| 5 | Completed | Project execution finished |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-ALREADY-MEMBER | Address is already a DAO member |
| u102 | ERR-NOT-MEMBER | Address is not a DAO member |
| u103 | ERR-PROJECT-NOT-FOUND | Project ID does not exist |
| u104 | ERR-ALREADY-VOTED | Member has already voted on this project |
| u105 | ERR-VOTING-CLOSED | Voting period has ended |
| u106 | ERR-VOTING-ACTIVE | Voting is still in progress |
| u107 | ERR-INSUFFICIENT-FUNDS | Not enough funds available |
| u108 | ERR-PROJECT-NOT-APPROVED | Project not in approved status |
| u109 | ERR-ALREADY-FUNDED | Project has already received funding |
| u110 | ERR-INVALID-AMOUNT | Amount must be greater than zero |
| u111 | ERR-PROJECT-EXISTS | Project already exists |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:

```bash
git clone https://github.com/your-org/UrbanDAO.git
cd UrbanDAO
```

2. Install dependencies:

```bash
cd UrbanDAO_contract
npm install
```

3. Verify the installation:

```bash
clarinet check
```

### Running Tests

Execute the test suite using Vitest:

```bash
npm test
```

Or run tests with Clarinet directly:

```bash
clarinet test
```

## Usage

### Joining the DAO

To become a member, call `join-dao` with sufficient STX balance:

```clarity
(contract-call? .UrbanDAO join-dao)
```

This transfers the minimum contribution (1 STX by default) to the treasury and registers you as a member with voting power.

### Contributing Additional Funds

Increase your voting power by contributing more STX:

```clarity
(contract-call? .UrbanDAO contribute u5000000) ;; 5 STX
```

### Creating a Project Proposal

Members can propose infrastructure projects:

```clarity
(contract-call? .UrbanDAO create-project
    "Community Garden"
    "Establish a community garden in the vacant lot on Main Street with raised beds, irrigation system, and tool storage shed."
    "green-space"
    u50000000) ;; 50 STX requested
```

### Starting the Voting Period

The project creator or contract owner initiates voting:

```clarity
(contract-call? .UrbanDAO start-voting u1) ;; project-id
```

### Casting a Vote

Members vote for or against proposals:

```clarity
;; Vote in favor
(contract-call? .UrbanDAO vote u1 true)

;; Vote against
(contract-call? .UrbanDAO vote u1 false)
```

### Finalizing Voting

After the voting period ends, anyone can finalize the results:

```clarity
(contract-call? .UrbanDAO finalize-voting u1)
```

### Funding Approved Projects

The contract owner disburses funds to approved projects:

```clarity
(contract-call? .UrbanDAO fund-project u1)
```

### Completing Projects

Mark funded projects as completed:

```clarity
(contract-call? .UrbanDAO complete-project u1)
```

## Contract Functions

### Public Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `join-dao` | None | Join the DAO with minimum contribution |
| `contribute` | `amount: uint` | Add funds to treasury and increase voting power |
| `create-project` | `title: string-ascii(100)`, `description: string-ascii(500)`, `category: string-ascii(50)`, `requested-amount: uint` | Submit a new project proposal |
| `start-voting` | `project-id: uint` | Begin the voting period for a project |
| `vote` | `project-id: uint`, `support: bool` | Cast a vote on an active proposal |
| `finalize-voting` | `project-id: uint` | Close voting and determine outcome |
| `fund-project` | `project-id: uint` | Transfer treasury funds to approved project |
| `complete-project` | `project-id: uint` | Mark a funded project as completed |
| `set-priority` | `project-id: uint`, `priority: uint` | Set project ranking priority (owner only) |
| `set-min-contribution` | `new-min: uint` | Update minimum contribution amount (owner only) |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-project` | `project-id: uint` | Project details or none |
| `get-member` | `account: principal` | Member details or none |
| `get-vote` | `project-id: uint`, `voter: principal` | Vote record or none |
| `get-project-priority` | `project-id: uint` | Priority value (default 0) |
| `get-treasury-balance` | None | Current treasury balance |
| `get-member-count` | None | Total number of members |
| `get-project-count` | None | Total number of projects |
| `get-min-contribution` | None | Minimum contribution amount |
| `check-membership` | `account: principal` | Boolean membership status |
| `check-voting-active` | `project-id: uint` | Boolean voting status |
| `get-status-name` | `status: uint` | Status string representation |
| `get-voting-stats` | `project-id: uint` | Voting statistics object |

## Deployment

### Local Development (Devnet)

1. Start the Clarinet console:

```bash
cd UrbanDAO_contract
clarinet console
```

2. The contract is automatically deployed to the devnet environment.

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Generate deployment plan:

```bash
clarinet deployments generate --testnet
```

3. Deploy to testnet:

```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Ensure sufficient STX for deployment fees

3. Generate and apply deployment:

```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

### Post-Deployment Verification

After deployment, verify the contract:

```bash
# Check contract deployment
stx call_read_only_function <contract-address> UrbanDAO get-treasury-balance

# Verify initial state
stx call_read_only_function <contract-address> UrbanDAO get-member-count
```

## Security Notes

### Access Control

- **Contract Owner**: The deploying address has elevated privileges for administrative functions including funding projects, setting priorities, and adjusting governance parameters.
- **Members**: Only registered members can create proposals and vote.
- **Project Creators**: Can start voting and complete their own projects.

### Voting Security

- Each member can only vote once per project
- Votes are weighted by voting power (contribution-based)
- Voting period is enforced by block height
- Quorum and approval thresholds prevent minority capture

### Treasury Security

- Funds are held in the contract address
- Only approved projects can receive funding
- Funding requires owner authorization
- Treasury balance is tracked independently from actual contract balance

### Best Practices

1. **Audit Before Mainnet**: Have the contract audited by security professionals before mainnet deployment
2. **Gradual Rollout**: Start with lower contribution amounts and adjust based on community needs
3. **Monitor Activity**: Regularly check voting patterns and treasury balance
4. **Backup Plans**: Have contingency procedures for emergency situations

### Known Limitations

- Voting power can become concentrated among large contributors
- No mechanism to remove members or revoke voting rights
- Project descriptions are limited to 500 ASCII characters
- No built-in proposal amendment process
- No delegation or proxy voting support

### Recommended Improvements for Production

- Implement multi-signature requirements for large fund disbursements
- Add emergency pause functionality
- Consider time-locks for governance parameter changes
- Implement member reputation system beyond contribution-based voting power

## Project Structure

```
UrbanDAO/
├── README.md
├── UrbanDAO_contract/
│   ├── Clarinet.toml
│   ├── contracts/
│   │   └── UrbanDAO.clar
│   ├── settings/
│   │   ├── Devnet.toml
│   │   ├── Testnet.toml
│   │   └── Mainnet.toml
│   ├── tests/
│   ├── package.json
│   ├── tsconfig.json
│   └── vitest.config.js
└── .gitignore
```

## License

This project is open source. See the LICENSE file for details.

---

For questions or support, please open an issue in the repository.
