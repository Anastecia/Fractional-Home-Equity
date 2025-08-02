# Fractional Home Equity Smart Contract

A Clarity smart contract that enables fractional ownership of real estate assets with integrated dividend distribution and governance functionality on the Stacks blockchain.

## Overview

This contract allows a single real estate property to be tokenized into fractional shares, enabling multiple investors to own portions of the property. It includes features for dividend distribution from rental income and a governance system for shareholder voting on property-related decisions.

## Features

- **Fractional Ownership**: Tokenize real estate into fungible shares
- **Dividend Distribution**: Automatic distribution of rental income to shareholders
- **Governance System**: Shareholder voting on property proposals
- **Secure Access Control**: Owner-only functions for property management
- **Input Validation**: Comprehensive validation to prevent invalid operations

## Contract Architecture

### Core Components

1. **Fungible Token**: `property-share-token` represents ownership shares
2. **Property Management**: Initialize and manage property details
3. **Share Trading**: Buy shares with STX tokens
4. **Dividend System**: Deposit and claim rental income distributions
5. **Governance**: Create proposals and vote on property decisions

## Functions

### Initialization

#### `initialize-property`
```clarity
(define-public (initialize-property (valuation uint) (shares uint)))
```
- **Purpose**: Initialize the property with total valuation and share count
- **Access**: Contract owner only
- **Parameters**:
  - `valuation`: Total property value in microSTX
  - `shares`: Total number of shares to issue
- **Validations**: 
  - Valuation and shares must be positive
  - Valuation must be >= shares for valid pricing
  - Can only be called once

### Core Operations

#### `buy-shares`
```clarity
(define-public (buy-shares (num-shares uint)))
```
- **Purpose**: Purchase property shares with STX
- **Access**: Public
- **Parameters**: `num-shares` - Number of shares to purchase
- **Requirements**: Sufficient STX balance and available shares

#### `deposit-dividends`
```clarity
(define-public (deposit-dividends (amount uint)))
```
- **Purpose**: Deposit rental income for distribution to shareholders
- **Access**: Contract owner only
- **Parameters**: `amount` - Amount in microSTX to deposit

#### `claim-dividends`
```clarity
(define-public (claim-dividends))
```
- **Purpose**: Claim proportional share of deposited dividends
- **Access**: Shareholders only
- **Calculation**: `(shareholder_shares / total_shares) * available_dividends`

### Governance Functions

#### `create-proposal`
```clarity
(define-public (create-proposal (description (string-utf8 256))))
```
- **Purpose**: Create a governance proposal for shareholder voting
- **Access**: Shareholders only
- **Parameters**: `description` - Proposal description (max 256 characters)
- **Returns**: Proposal ID

#### `vote`
```clarity
(define-public (vote (proposal-id uint) (in-favor bool)))
```
- **Purpose**: Cast a vote on a proposal
- **Access**: Shareholders only
- **Parameters**:
  - `proposal-id` - ID of the proposal
  - `in-favor` - true for "yes", false for "no"
- **Vote Weight**: Proportional to number of shares owned

#### `tally-and-execute-proposal`
```clarity
(define-public (tally-and-execute-proposal (proposal-id uint)))
```
- **Purpose**: Finalize voting and mark proposal as executed
- **Access**: Contract owner only
- **Requirements**: 50% quorum must be met
- **Result**: Proposal marked as passed or failed

### Read-Only Functions

#### `get-property-info`
Returns property initialization status, valuation, shares, and availability.

#### `get-dividend-info`
Returns dividend deposit/claim statistics and available amounts.

#### `get-proposal`
Returns details of a specific proposal by ID.

#### `get-my-balance`
Returns share balance for a specific principal.

#### `get-vote-status`
Returns whether a user has voted on a specific proposal.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 201 | `ERR_NOT_AUTHORIZED` | Caller not authorized for this action |
| 202 | `ERR_PROPERTY_NOT_INITIALIZED` | Property must be initialized first |
| 203 | `ERR_SHARES_SOLD_OUT` | No shares available for purchase |
| 204 | `ERR_INSUFFICIENT_PAYMENT` | Insufficient STX for share purchase |
| 205 | `ERR_INSUFFICIENT_BALANCE` | Insufficient share balance |
| 206 | `ERR_DIVIDENDS_NOT_AVAILABLE` | No dividends available to claim |
| 207 | `ERR_PROPOSAL_NOT_FOUND` | Proposal ID does not exist |
| 208 | `ERR_VOTING_CLOSED` | Voting closed (proposal executed) |
| 209 | `ERR_ALREADY_VOTED` | User already voted on this proposal |
| 210 | `ERR_QUORUM_NOT_MET` | Insufficient votes for execution |
| 211 | `ERR_PROPOSAL_ALREADY_EXECUTED` | Proposal already executed |
| 212 | `ERR_ZERO_SHARES` | Share count must be positive |
| 213 | `ERR_INVALID_VALUATION` | Invalid property valuation |
| 214 | `ERR_INVALID_AMOUNT` | Invalid amount specified |
| 215 | `ERR_EMPTY_DESCRIPTION` | Proposal description cannot be empty |
| 216 | `ERR_DIVISION_BY_ZERO` | Division by zero prevented |

## Usage Example

### 1. Initialize Property
```clarity
;; Initialize a $1,000,000 property with 1000 shares ($1000 per share)
(contract-call? .fractional-home-equity initialize-property u1000000000000 u1000)
```

### 2. Buy Shares
```clarity
;; Buy 10 shares (costs 10,000,000 microSTX = 10 STX)
(contract-call? .fractional-home-equity buy-shares u10)
```

### 3. Deposit Dividends
```clarity
;; Deposit $1000 in rental income
(contract-call? .fractional-home-equity deposit-dividends u1000000000)
```

### 4. Claim Dividends
```clarity
;; Shareholders claim their proportional share
(contract-call? .fractional-home-equity claim-dividends)
```

### 5. Create and Vote on Proposals
```clarity
;; Create a proposal
(contract-call? .fractional-home-equity create-proposal u"Renovate kitchen")

;; Vote on proposal ID 0
(contract-call? .fractional-home-equity vote u0 true)

;; Execute proposal (owner only)
(contract-call? .fractional-home-equity tally-and-execute-proposal u0)
```

## Security Features

- **Input Validation**: All user inputs are validated before processing
- **Access Control**: Critical functions restricted to contract owner
- **Overflow Protection**: Safe arithmetic operations
- **Reentrancy Prevention**: Proper state management
- **Vote Integrity**: Prevents double voting and vote weight manipulation

## Deployment Requirements

- **Clarinet**: Version 0.31.1 or compatible
- **Stacks Network**: Mainnet or Testnet
- **STX Tokens**: Required for share purchases and dividend deposits

## Testing

Run the contract validation:
```bash
clarinet check
```

The contract passes all static analysis checks without warnings or errors.

## License

This smart contract is provided as-is for educational and development purposes. Please ensure proper legal compliance and security auditing before production use.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test with `clarinet check`
5. Submit a pull request

## Disclaimer

This contract is for demonstration purposes. Real estate tokenization involves complex legal and regulatory considerations that must be addressed before production deployment. Consult with legal and financial professionals before using this contract for actual real estate transactions.