# ProteinAlt

A Clarity smart contract for trading derivatives tied to the alternative protein sector, including insect-based foods, plant-based proteins, and cultured meat products on the Stacks blockchain.

## Overview

ProteinAlt enables users to take long or short positions on various alternative protein market indices through a decentralized derivatives platform. The contract manages collateral, position tracking, and profit/loss calculations for exposure to this emerging food technology sector.

## Features

- **Multiple Derivative Types**: Trade four distinct alternative protein indices
  - Insect Protein Index
  - Plant Protein Index
  - Cultured Meat Index
  - Alt-Protein Mixed Index (composite)

- **Long and Short Positions**: Take bullish or bearish positions on alternative protein markets

- **Collateral Management**: Deposit and withdraw collateral with real-time balance tracking

- **Position Tracking**: Comprehensive position management with entry prices, amounts, and timestamps

- **Profit/Loss Calculations**: Automatic PnL calculations based on current market prices

- **Oracle Price Feeds**: On-chain price updates for each derivative type

- **Emergency Controls**: Contract pause functionality for security and maintenance

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Contract Standard**: Clarity Smart Contract

### Data Structures

**Positions**
- Position ID (unique identifier)
- Owner principal
- Derivative type (1-4)
- Position type (long/short)
- Entry price (micro-units)
- Amount
- Collateral
- Block height timestamp
- Open/closed status

**User Balances**
- Principal-indexed collateral balances

**Derivative Information**
- Name
- Description
- Active status

### Constants

**Error Codes**
- `u100` - Owner-only action
- `u101` - Not found
- `u102` - Insufficient balance
- `u103` - Already exists
- `u104` - Invalid price
- `u105` - Invalid amount
- `u106` - Position closed
- `u107` - Unauthorized
- `u108` - Settlement pending

**Derivative Types**
- `u1` - Insect Protein Index
- `u2` - Plant Protein Index
- `u3` - Cultured Meat Index
- `u4` - Alt-Protein Mixed Index

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0 or higher
- [Node.js](https://nodejs.org/) v18 or higher (for testing)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ProteinAlt
```

2. Install dependencies:
```bash
cd ProteinAlt_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Run tests with coverage:
```bash
npm run test:report
```

5. Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### Initialize the Contract

```clarity
(contract-call? .ProteinAlt initialize)
```

### Deposit Collateral

```clarity
;; Deposit 1000 micro-STX as collateral
(contract-call? .ProteinAlt deposit-collateral u1000000)
```

### Open a Long Position

```clarity
;; Open long position on Insect Protein Index
;; derivative-type: u1 (insect protein)
;; position-type: "long"
;; amount: 100 units
;; collateral: 500000 micro-units
(contract-call? .ProteinAlt open-position u1 "long" u100 u500000)
```

### Open a Short Position

```clarity
;; Open short position on Plant Protein Index
(contract-call? .ProteinAlt open-position u2 "short" u50 u300000)
```

### Close a Position

```clarity
;; Close position with ID 1
(contract-call? .ProteinAlt close-position u1)
```

### Check Position PnL

```clarity
;; Get current profit/loss for position 1
(contract-call? .ProteinAlt get-position-pnl u1)
```

### Withdraw Collateral

```clarity
;; Withdraw 500000 micro-units
(contract-call? .ProteinAlt withdraw-collateral u500000)
```

### Query Functions

```clarity
;; Get user balance
(contract-call? .ProteinAlt get-user-balance 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get position details
(contract-call? .ProteinAlt get-position u1)

;; Get user's position IDs
(contract-call? .ProteinAlt get-user-positions 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get current price for derivative type
(contract-call? .ProteinAlt get-current-price u1)

;; Get derivative information
(contract-call? .ProteinAlt get-derivative-info u1)

;; Get contract statistics
(contract-call? .ProteinAlt get-contract-stats)
```

## Contract Functions Documentation

### Public Functions

#### `initialize`
Initializes the four derivative types with metadata. Can only be called by contract owner.

**Returns**: `(ok true)` on success

#### `deposit-collateral (amount uint)`
Deposits collateral into the user's balance.

**Parameters**:
- `amount` - Amount of collateral to deposit (in micro-units)

**Returns**: `(ok amount)` on success

**Errors**:
- `err-invalid-amount` - Amount must be greater than 0
- `err-settlement-pending` - Contract is paused

#### `withdraw-collateral (amount uint)`
Withdraws collateral from the user's balance.

**Parameters**:
- `amount` - Amount of collateral to withdraw (in micro-units)

**Returns**: `(ok amount)` on success

**Errors**:
- `err-insufficient-balance` - User balance too low
- `err-invalid-amount` - Amount must be greater than 0

#### `open-position (derivative-type uint) (position-type string-ascii) (amount uint) (collateral uint)`
Opens a new derivative position.

**Parameters**:
- `derivative-type` - Type of derivative (u1-u4)
- `position-type` - "long" or "short"
- `amount` - Number of units
- `collateral` - Collateral amount (in micro-units)

**Returns**: `(ok position-id)` on success

**Errors**:
- `err-settlement-pending` - Contract is paused
- `err-invalid-amount` - Invalid amount or collateral
- `err-insufficient-balance` - Insufficient user balance
- `err-not-found` - Invalid derivative type

#### `close-position (position-id uint)`
Closes an existing position and settles PnL.

**Parameters**:
- `position-id` - ID of the position to close

**Returns**: `(ok {pnl: uint, final-balance: uint})` on success

**Errors**:
- `err-not-found` - Position doesn't exist
- `err-unauthorized` - Not the position owner
- `err-position-closed` - Position already closed

#### `update-price (derivative-type uint) (new-price uint)`
Updates the oracle price for a derivative type. Owner-only function.

**Parameters**:
- `derivative-type` - Type of derivative (u1-u4)
- `new-price` - New price in micro-units

**Returns**: `(ok new-price)` on success

**Errors**:
- `err-owner-only` - Only contract owner can call
- `err-invalid-price` - Price must be greater than 0

#### `toggle-pause`
Toggles the contract pause state. Owner-only function.

**Returns**: `(ok paused-state)` on success

**Errors**:
- `err-owner-only` - Only contract owner can call

### Read-Only Functions

#### `get-current-price (derivative-type uint)`
Returns the current price for a derivative type.

**Parameters**:
- `derivative-type` - Type of derivative (u1-u4)

**Returns**: `uint` - Current price in micro-units

#### `get-position (position-id uint)`
Returns detailed information about a position.

**Parameters**:
- `position-id` - ID of the position

**Returns**: `(optional position-data)` or none

#### `get-user-balance (user principal)`
Returns the collateral balance for a user.

**Parameters**:
- `user` - Principal address

**Returns**: `uint` - Balance in micro-units

#### `get-user-positions (user principal)`
Returns a list of position IDs owned by a user.

**Parameters**:
- `user` - Principal address

**Returns**: `(list 100 uint)` - List of position IDs

#### `get-derivative-info (derivative-type uint)`
Returns metadata about a derivative type.

**Parameters**:
- `derivative-type` - Type of derivative (u1-u4)

**Returns**: `(optional derivative-info)` or none

#### `get-contract-stats`
Returns overall contract statistics.

**Returns**:
```clarity
{
  total-positions: uint,
  open-positions: uint,
  is-paused: bool
}
```

#### `get-position-pnl (position-id uint)`
Calculates the current profit/loss for an open position.

**Parameters**:
- `position-id` - ID of the position

**Returns**: `(ok uint)` - PnL amount or error

**Errors**:
- `err-not-found` - Position doesn't exist

## Deployment Guide

### Testnet Deployment

1. Configure Clarinet for testnet:
```bash
clarinet integrate
```

2. Deploy to testnet:
```bash
clarinet deployments apply -p testnet
```

3. Initialize the contract:
```bash
clarinet run --allow-wallets .scripts/initialize.ts
```

### Mainnet Deployment

1. Review and audit the contract code thoroughly

2. Configure mainnet deployment settings in `Clarinet.toml`

3. Deploy to mainnet:
```bash
clarinet deployments apply -p mainnet
```

4. Verify contract deployment on Stacks Explorer

5. Initialize derivative types by calling `initialize`

6. Set up oracle price feed automation

### Post-Deployment

1. Call `initialize` to set up derivative types
2. Configure automated price oracle updates
3. Set initial prices using `update-price` for each derivative type
4. Monitor contract activity and positions
5. Implement price feed reliability mechanisms

## Security Notes

### Important Considerations

1. **Oracle Dependency**: Contract relies on owner-controlled price oracles. In production, consider:
   - Decentralized oracle networks (e.g., Redstone, Pyth)
   - Multi-signature price updates
   - Time-weighted average prices (TWAP)
   - Price update frequency limits

2. **Collateral Management**:
   - Users must maintain sufficient collateral for positions
   - No automated liquidation mechanism currently implemented
   - Consider adding margin requirements and liquidation logic

3. **Position Limits**:
   - Maximum 100 positions per user (list size limit)
   - Consider implementing global position limits
   - Monitor total open interest

4. **Price Precision**:
   - All prices stored in micro-units (1,000,000 = $1.00)
   - Ensure consistent precision in all calculations
   - Be aware of potential rounding errors

5. **Access Control**:
   - Only contract owner can update prices
   - Only contract owner can pause/unpause
   - Only position owner can close their positions

6. **Pause Mechanism**:
   - Owner can pause new deposits and position openings
   - Existing positions can still be closed when paused
   - Use in emergency situations only

### Audit Recommendations

Before mainnet deployment:
- Conduct formal security audit
- Test all functions with edge cases
- Verify PnL calculation accuracy
- Test with various position sizes and price movements
- Validate collateral management under extreme scenarios
- Review for reentrancy and overflow vulnerabilities
- Implement comprehensive integration tests

### Best Practices

1. **For Users**:
   - Understand derivative risks before trading
   - Monitor position PnL regularly
   - Maintain adequate collateral buffers
   - Be aware of oracle price update frequency

2. **For Operators**:
   - Implement automated oracle price updates
   - Monitor contract pause state
   - Track total open positions and exposure
   - Maintain emergency response procedures
   - Set up alerting for unusual activity

3. **For Developers**:
   - Follow Clarity best practices
   - Test thoroughly before deployment
   - Document all changes
   - Use version control
   - Implement gradual rollout strategies

## License

ISC

## Contributing

Contributions are welcome. Please ensure all tests pass before submitting pull requests.

## Support

For issues and questions, please open an issue in the repository.
