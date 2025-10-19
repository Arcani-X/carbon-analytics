# Carbon Analytics

A comprehensive smart contract for on-chain analytics and reporting of carbon offset portfolios on the Stacks blockchain. This contract enables transparent tracking, management, and analysis of carbon credits with detailed portfolio metrics and aggregated analytics.

## Overview

Carbon Analytics provides a decentralized solution for tracking carbon offset portfolios with features including individual offset recording, retirement management, portfolio analytics, and aggregated reporting by offset type and vintage year. All data is stored immutably on-chain, ensuring transparency and verifiability.

## Features

- **Portfolio Management**: Create and manage individual carbon offset portfolios with comprehensive statistics
- **Offset Recording**: Record detailed carbon offset information including type, project, vintage year, and verification standard
- **Retirement Tracking**: Mark offsets as retired (used) to track consumption and prevent double-counting
- **Portfolio Analytics**: Calculate portfolio-specific metrics such as carbon intensity and retirement rates
- **Type-Based Analytics**: Aggregate carbon offset data by offset type (renewable energy, reforestation, etc.)
- **Vintage Analytics**: Track carbon offsets by vintage year for temporal analysis
- **Global Statistics**: Access platform-wide metrics on total offsets and carbon amounts
- **Active Status Management**: Toggle portfolio active/inactive status for operational control

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest
- **Contract Name**: carbon-analytics
- **Version**: 1.0.0

### Data Structures

#### Portfolio Record
```clarity
{
    total-offsets: uint,      // Number of offsets in portfolio
    total-carbon: uint,       // Total carbon offset in tonnes CO2e (scaled by 1000)
    last-updated: uint,       // Block height of last update
    is-active: bool          // Portfolio active status
}
```

#### Carbon Offset Record
```clarity
{
    owner: principal,                              // Offset owner
    carbon-amount: uint,                           // Tonnes CO2e (scaled by 1000)
    offset-type: (string-ascii 50),               // Type (e.g., "renewable-energy")
    project-name: (string-ascii 100),             // Project identifier
    vintage-year: uint,                           // Year of carbon reduction
    verification-standard: (string-ascii 50),     // Standard (e.g., "VCS", "Gold Standard")
    timestamp: uint,                              // Block height when recorded
    retired: bool                                 // Retirement status
}
```

#### Analytics Record
```clarity
{
    total-carbon: uint,      // Aggregated carbon amount
    count: uint             // Number of offsets
}
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime packaged as a CLI tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/cli)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd carbon-analytics
```

2. Navigate to the contract directory:
```bash
cd carbon-analytics_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Creating a Portfolio

Before recording offsets, users must create a portfolio:

```clarity
(contract-call? .carbon-analytics create-portfolio)
```

### Recording a Carbon Offset

Record a new carbon offset with full details:

```clarity
(contract-call? .carbon-analytics record-offset
    u5000          ;; 5.000 tonnes CO2e (scaled by 1000)
    "renewable-energy"
    "Solar Farm Project Alpha"
    u2023
    "VCS")
```

### Retiring an Offset

Mark an offset as retired to prevent reuse:

```clarity
(contract-call? .carbon-analytics retire-offset u1)
```

### Querying Portfolio Data

Get complete portfolio information:

```clarity
(contract-call? .carbon-analytics get-portfolio 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Viewing Offset Details

Retrieve detailed information about a specific offset:

```clarity
(contract-call? .carbon-analytics get-offset u1)
```

### Checking Portfolio Intensity

Calculate average carbon per offset:

```clarity
(contract-call? .carbon-analytics get-portfolio-intensity 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Analytics Queries

Get aggregated data by offset type:

```clarity
(contract-call? .carbon-analytics get-type-analytics "renewable-energy")
```

Get aggregated data by vintage year:

```clarity
(contract-call? .carbon-analytics get-vintage-analytics u2023)
```

View global platform statistics:

```clarity
(contract-call? .carbon-analytics get-global-stats)
```

## Contract Functions Documentation

### Public Functions

#### create-portfolio
Creates a new portfolio for the caller.

- **Parameters**: None
- **Returns**: `(response bool uint)`
- **Errors**:
  - `err-already-exists (u102)`: Portfolio already exists for user

#### record-offset
Records a new carbon offset in the caller's portfolio.

- **Parameters**:
  - `carbon-amount (uint)`: Carbon amount in tonnes CO2e, scaled by 1000
  - `offset-type (string-ascii 50)`: Type of offset
  - `project-name (string-ascii 100)`: Name of the offset project
  - `vintage-year (uint)`: Year of carbon reduction (2000-2100)
  - `verification-standard (string-ascii 50)`: Verification standard used
- **Returns**: `(response uint uint)` - Returns the new offset ID
- **Errors**:
  - `err-not-found (u101)`: Portfolio not found
  - `err-invalid-amount (u103)`: Carbon amount is zero
  - `err-invalid-offset (u105)`: Invalid vintage year

#### retire-offset
Marks a carbon offset as retired.

- **Parameters**:
  - `offset-id (uint)`: ID of the offset to retire
- **Returns**: `(response bool uint)`
- **Errors**:
  - `err-not-found (u101)`: Offset not found
  - `err-unauthorized (u104)`: Caller is not the offset owner
  - `err-invalid-offset (u105)`: Offset already retired

#### toggle-portfolio-status
Updates the active status of the caller's portfolio.

- **Parameters**:
  - `active (bool)`: New active status
- **Returns**: `(response bool uint)`
- **Errors**:
  - `err-not-found (u101)`: Portfolio not found

### Read-Only Functions

#### get-portfolio
Retrieves portfolio information for a user.

- **Parameters**:
  - `user (principal)`: User's principal address
- **Returns**: `(response (optional portfolio) uint)`

#### get-offset
Retrieves detailed information about a specific offset.

- **Parameters**:
  - `offset-id (uint)`: ID of the offset
- **Returns**: `(response (optional offset-record) uint)`

#### get-user-offsets
Retrieves all offset IDs for a user.

- **Parameters**:
  - `user (principal)`: User's principal address
- **Returns**: `(response (optional (list 200 uint)) uint)`

#### get-type-analytics
Retrieves aggregated analytics for a specific offset type.

- **Parameters**:
  - `offset-type (string-ascii 50)`: Type of offset
- **Returns**: `(response (optional analytics-record) uint)`

#### get-vintage-analytics
Retrieves aggregated analytics for a specific vintage year.

- **Parameters**:
  - `vintage-year (uint)`: Vintage year
- **Returns**: `(response (optional analytics-record) uint)`

#### get-global-stats
Retrieves global platform statistics.

- **Parameters**: None
- **Returns**: `(response {total-offsets: uint, total-carbon: uint, next-offset-id: uint} uint)`

#### get-portfolio-intensity
Calculates average carbon amount per offset for a portfolio.

- **Parameters**:
  - `user (principal)`: User's principal address
- **Returns**: `(response uint uint)` - Average carbon per offset
- **Errors**:
  - `err-not-found (u101)`: Portfolio not found

#### get-retirement-rate
Calculates the retirement rate for a portfolio (percentage of retired offsets).

- **Parameters**:
  - `user (principal)`: User's principal address
- **Returns**: `(response uint uint)` - Retirement rate (scaled by 100)

#### is-portfolio-active
Checks if a portfolio exists and is active.

- **Parameters**:
  - `user (principal)`: User's principal address
- **Returns**: `(response bool uint)`

### Error Codes

- `u100` - `err-owner-only`: Operation restricted to contract owner
- `u101` - `err-not-found`: Requested resource not found
- `u102` - `err-already-exists`: Resource already exists
- `u103` - `err-invalid-amount`: Invalid carbon amount (must be > 0)
- `u104` - `err-unauthorized`: Unauthorized operation
- `u105` - `err-invalid-offset`: Invalid offset data or state

## Deployment Guide

### Local Development (Devnet)

1. Start the local development environment:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deploy --devnet
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet console --testnet
```

### Mainnet Deployment

1. Review and configure mainnet settings in `settings/Mainnet.toml`

2. Ensure thorough testing on devnet and testnet

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract deployment on [Stacks Explorer](https://explorer.stacks.co/)

## Security Notes

### Best Practices

1. **Portfolio Creation**: Users must create a portfolio before recording offsets. Always check for portfolio existence.

2. **Authorization**: Offset retirement is restricted to the offset owner. The contract enforces ownership checks.

3. **Data Validation**: The contract validates:
   - Carbon amounts must be greater than zero
   - Vintage years must be between 2000 and 2100
   - Offsets can only be retired once

4. **Limit Awareness**: User offset lists are limited to 200 entries. Monitor portfolio size to avoid exceeding this limit.

5. **Immutability**: Once recorded, offset data cannot be modified (except retirement status). Ensure data accuracy before recording.

6. **Block Height Usage**: Timestamps use block height rather than clock time for consistency across the network.

### Audit Recommendations

- Conduct thorough testing of all public functions
- Verify arithmetic operations for potential overflow scenarios
- Test edge cases with maximum list sizes
- Validate all input parameters with boundary testing
- Review access controls for all state-changing functions

### Known Limitations

1. **Maximum Offsets Per User**: Limited to 200 offsets per portfolio due to list size constraints
2. **String Length Limits**: Offset types (50 chars), project names (100 chars), verification standards (50 chars)
3. **No Offset Transfer**: Offsets cannot be transferred between users once recorded
4. **No Offset Modification**: Recorded offset details are immutable
5. **Scaling Factor**: Carbon amounts use a fixed scaling factor of 1000 for decimal precision

## Data Scaling

Carbon amounts are stored as integers scaled by 1000 to represent decimal values:
- 1 tonne CO2e = 1000 units
- 0.5 tonnes CO2e = 500 units
- 10.250 tonnes CO2e = 10250 units

This approach maintains precision while working within Clarity's integer-only arithmetic system.

## License

Please refer to the LICENSE file in the repository for licensing information.

## Contributing

Contributions are welcome. Please ensure all contributions include:
- Comprehensive tests
- Updated documentation
- Clear commit messages
- Code that passes `clarinet check`

## Support

For issues, questions, or contributions, please open an issue in the project repository.
