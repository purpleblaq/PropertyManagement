# PropertyManagement

A multi-signature wallet smart contract for managing rental property funds on the Stacks blockchain. This contract implements a two-party approval system requiring both property owner and property manager signatures for all fund withdrawals, ensuring secure and transparent property fund management.

## Overview

PropertyManagement is designed to manage rental income and property-related expenses through a secure multi-signature approval process. The contract prevents unilateral withdrawals by requiring consensus between the property owner and manager before any funds can be transferred.

## Features

- **Multi-Signature Security**: All withdrawals require approval from both property owner and manager
- **Flexible Deposits**: Anyone can deposit STX tokens into the contract
- **Transaction Tracking**: Each withdrawal request is tracked with a unique transaction ID
- **Approval Workflow**: Three-step process for withdrawals (create, approve, execute)
- **Role Management**: Owner can update the property manager
- **Balance Queries**: Real-time contract balance and transaction status checking
- **Audit Trail**: All transactions include creation block height for transparency
- **Automatic Approval**: Transaction creator automatically approves upon creation
- **Execution Protection**: Prevents double-execution and unauthorized withdrawals

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 2
- **Epoch**: 2.5
- **Contract Type**: Multi-signature wallet
- **Token Standard**: STX (native Stacks tokens)

## Project Structure

```
PropertyManagement/
├── PropertyManagement_contract/
│   ├── contracts/
│   │   └── PropertyManagement.clar
│   ├── settings/
│   │   ├── Devnet.toml
│   │   ├── Testnet.toml
│   │   └── Mainnet.toml
│   └── Clarinet.toml
└── README.md
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) - For deployment and interaction
- Node.js (optional, for additional tooling)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd PropertyManagement
```

2. Install Clarinet (if not already installed):
```bash
# macOS
brew install clarinet

# Linux/WSL
wget -nv https://github.com/hirosystems/clarinet/releases/download/v1.8.0/clarinet-linux-x64.tar.gz -O clarinet-linux-x64.tar.gz
tar -xf clarinet-linux-x64.tar.gz
chmod +x ./clarinet
sudo mv ./clarinet /usr/local/bin
```

3. Verify installation:
```bash
clarinet --version
```

4. Navigate to the contract directory:
```bash
cd PropertyManagement_contract
```

## Usage Examples

### 1. Initialize the Contract

After deployment, initialize the contract with the owner and manager addresses:

```clarity
(contract-call? .PropertyManagement initialize
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; owner address
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG  ;; manager address
)
```

### 2. Deposit Funds

Anyone can deposit STX into the contract:

```clarity
(contract-call? .PropertyManagement deposit u1000000)  ;; Deposit 1 STX (1,000,000 micro-STX)
```

### 3. Create a Withdrawal Request

Owner or manager can create a withdrawal request:

```clarity
(contract-call? .PropertyManagement create-withdrawal
  'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC  ;; recipient address
  u500000  ;; amount in micro-STX (0.5 STX)
)
;; Returns: (ok u0)  ;; transaction ID
```

### 4. Approve a Withdrawal

The other party must approve the withdrawal:

```clarity
(contract-call? .PropertyManagement approve-withdrawal u0)  ;; tx-id from step 3
```

### 5. Execute the Withdrawal

After both approvals, anyone can execute the transaction:

```clarity
(contract-call? .PropertyManagement execute-withdrawal u0)  ;; tx-id
```

### 6. Query Contract State

Check contract balance:

```clarity
(contract-call? .PropertyManagement get-balance)
```

Get transaction details:

```clarity
(contract-call? .PropertyManagement get-transaction u0)
```

Check if transaction is fully approved:

```clarity
(contract-call? .PropertyManagement is-transaction-approved u0)
```

## Contract Functions Documentation

### Public Functions

#### `initialize`
```clarity
(define-public (initialize (owner principal) (manager principal)))
```
- **Description**: Initialize the contract with owner and manager addresses
- **Access**: Contract owner only (deployer)
- **Parameters**:
  - `owner`: Principal address of the property owner
  - `manager`: Principal address of the property manager
- **Returns**: `(ok true)` on success
- **Errors**: `err-owner-only (u100)` if not called by contract deployer

#### `set-manager`
```clarity
(define-public (set-manager (new-manager principal)))
```
- **Description**: Update the property manager address
- **Access**: Property owner only
- **Parameters**:
  - `new-manager`: Principal address of the new manager
- **Returns**: `(ok true)` on success
- **Errors**: `err-owner-only (u100)` if not called by owner

#### `deposit`
```clarity
(define-public (deposit (amount uint)))
```
- **Description**: Deposit STX tokens into the contract
- **Access**: Public (anyone can deposit)
- **Parameters**:
  - `amount`: Amount in micro-STX to deposit
- **Returns**: `(ok true)` on success
- **Errors**: `err-invalid-amount (u102)` if amount is zero

#### `create-withdrawal`
```clarity
(define-public (create-withdrawal (recipient principal) (amount uint)))
```
- **Description**: Create a new withdrawal request (automatically approves for creator)
- **Access**: Owner or manager only
- **Parameters**:
  - `recipient`: Principal address to receive funds
  - `amount`: Amount in micro-STX to withdraw
- **Returns**: `(ok tx-id)` with the transaction ID
- **Errors**:
  - `err-not-authorized (u101)` if caller is not owner or manager
  - `err-invalid-amount (u102)` if amount is zero
  - `err-insufficient-balance (u103)` if contract balance is insufficient

#### `approve-withdrawal`
```clarity
(define-public (approve-withdrawal (tx-id uint)))
```
- **Description**: Approve a pending withdrawal transaction
- **Access**: Owner or manager only
- **Parameters**:
  - `tx-id`: Transaction ID to approve
- **Returns**: `(ok true)` on success
- **Errors**:
  - `err-transaction-not-found (u104)` if transaction doesn't exist
  - `err-already-approved (u105)` if caller already approved
  - `err-already-executed (u106)` if transaction already executed
  - `err-not-authorized (u101)` if caller is not owner or manager

#### `execute-withdrawal`
```clarity
(define-public (execute-withdrawal (tx-id uint)))
```
- **Description**: Execute a fully-approved withdrawal transaction
- **Access**: Public (anyone can execute after both approvals)
- **Parameters**:
  - `tx-id`: Transaction ID to execute
- **Returns**: `(ok true)` on success
- **Errors**:
  - `err-transaction-not-found (u104)` if transaction doesn't exist
  - `err-already-executed (u106)` if transaction already executed
  - `err-not-enough-approvals (u107)` if missing owner or manager approval
  - `err-insufficient-balance (u103)` if contract balance is insufficient

### Read-Only Functions

#### `get-balance`
```clarity
(define-read-only (get-balance))
```
- **Description**: Get the current STX balance of the contract
- **Returns**: `(ok balance)` in micro-STX

#### `get-owner`
```clarity
(define-read-only (get-owner))
```
- **Description**: Get the property owner address
- **Returns**: `(ok principal)` owner address

#### `get-manager`
```clarity
(define-read-only (get-manager))
```
- **Description**: Get the property manager address
- **Returns**: `(ok principal)` manager address

#### `get-transaction`
```clarity
(define-read-only (get-transaction (tx-id uint)))
```
- **Description**: Get detailed information about a transaction
- **Parameters**:
  - `tx-id`: Transaction ID to query
- **Returns**: `(ok (some {...}))` with transaction data or `(ok none)` if not found

#### `get-transaction-nonce`
```clarity
(define-read-only (get-transaction-nonce))
```
- **Description**: Get the current transaction nonce (next transaction ID)
- **Returns**: `(ok nonce)` as uint

#### `is-transaction-approved`
```clarity
(define-read-only (is-transaction-approved (tx-id uint)))
```
- **Description**: Check if a transaction has both required approvals
- **Parameters**:
  - `tx-id`: Transaction ID to check
- **Returns**: `(ok true)` if both approved, `(ok false)` otherwise

#### `is-authorized`
```clarity
(define-read-only (is-authorized (caller principal)))
```
- **Description**: Check if an address is authorized (owner or manager)
- **Parameters**:
  - `caller`: Principal address to check
- **Returns**: `(ok true)` if authorized, `(ok false)` otherwise

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Action can only be performed by the owner |
| u101 | `err-not-authorized` | Caller is not authorized (not owner or manager) |
| u102 | `err-invalid-amount` | Amount must be greater than zero |
| u103 | `err-insufficient-balance` | Contract has insufficient balance |
| u104 | `err-transaction-not-found` | Transaction ID does not exist |
| u105 | `err-already-approved` | Transaction already approved by this party |
| u106 | `err-already-executed` | Transaction has already been executed |
| u107 | `err-not-enough-approvals` | Transaction needs more approvals |
| u108 | `err-invalid-manager` | Invalid manager address (defined but not used) |

## Deployment Guide

### Local Development (Devnet)

1. Start the Clarinet console:
```bash
cd PropertyManagement_contract
clarinet console
```

2. Deploy and interact with the contract:
```clarity
;; Contract is automatically deployed in console

;; Initialize
(contract-call? .PropertyManagement initialize tx-sender tx-sender)

;; Deposit funds
(contract-call? .PropertyManagement deposit u1000000)

;; Check balance
(contract-call? .PropertyManagement get-balance)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Or deploy using Stacks CLI:
```bash
stacks deploy PropertyManagement.clar \
  --network testnet \
  --private-key <your-private-key>
```

### Mainnet Deployment

1. Review and test thoroughly on testnet first

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy using Clarinet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Initialize the contract with production owner and manager addresses

5. Verify deployment on Stacks Explorer

## Security Notes

### Best Practices

1. **Key Management**: Store private keys securely. Never commit keys to version control.

2. **Initialize Immediately**: Call `initialize` immediately after deployment to set proper owner and manager.

3. **Test Thoroughly**: Test all workflows on testnet before mainnet deployment.

4. **Verify Transactions**: Always verify transaction details before approval.

5. **Monitor Balance**: Regularly check contract balance and transaction history.

6. **Manager Trust**: The owner must trust the manager, as both have equal approval power.

### Security Features

- **Multi-Signature Requirement**: No single party can withdraw funds alone
- **Automatic Creator Approval**: Streamlines workflow while maintaining security
- **Execution Protection**: Prevents double-spending and replay attacks
- **Role-Based Access Control**: Clear separation between owner and manager roles
- **Balance Verification**: Checks sufficient balance before execution
- **Immutable Transactions**: Executed transactions cannot be modified

### Potential Considerations

1. **No Transaction Cancellation**: Once created, transactions cannot be cancelled. Only option is to not approve them.

2. **Manager Replacement**: Owner can unilaterally change the manager, which affects pending transactions.

3. **No Timelock**: Transactions don't expire. Consider implementing timelock for production use.

4. **No Emergency Pause**: Contract has no pause mechanism. Consider adding for production.

5. **Single Property**: Contract manages one property. Deploy multiple instances for multiple properties.

6. **Public Execution**: Anyone can execute a fully-approved transaction, which is by design but should be noted.

## Testing

Run the test suite using Clarinet:

```bash
cd PropertyManagement_contract
clarinet test
```

Create test files in `tests/` directory following this pattern:

```typescript
import { Clarinet, Tx, Chain, Account, types } from 'https://deno.land/x/clarinet@v1.0.0/index.ts';

Clarinet.test({
    name: "Test deposit functionality",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        // Your test code here
    },
});
```

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new features
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

This project is provided as-is for educational and commercial use. Please review and audit the code before using in production.

## Support

For issues, questions, or contributions:
- Open an issue in the repository
- Review existing documentation
- Test thoroughly on testnet before mainnet use

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging Bitcoin's security for smart contract execution.
