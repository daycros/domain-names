# Domain Names Smart Contract

A comprehensive IP registry smart contract for domain name ownership management and trademark conflict resolution on the Stacks blockchain.

## Description

The Domain Names smart contract provides a decentralized system for managing domain name registrations, ownership transfers, and trademark dispute resolution. Built on the Stacks blockchain using Clarity smart contract language, it offers transparent and secure domain name management with built-in trademark protection mechanisms.

## Features

- **Domain Registration**: Register domain names with configurable expiration periods
- **Domain Renewal**: Extend domain registration periods
- **Ownership Transfer**: Transfer domain ownership between principals
- **Trademark Registration**: Register and protect trademark rights
- **Dispute Resolution**: File and resolve trademark disputes
- **Domain Availability Checking**: Query domain availability status
- **Ownership Verification**: Check domain ownership status
- **Automatic Expiration**: Domains automatically expire after registration period

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v2
- **Epoch**: 2.5
- **Maximum Domain Length**: 63 characters
- **Minimum Registration Cost**: 1 STX (1,000,000 microSTX)
- **Block Duration**: ~10 minutes (52,560 blocks per year)
- **Maximum Trademark Domains**: 10 domains per trademark

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) CLI tool
- Node.js (v16 or later)
- npm or yarn package manager

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd domain-names
```

2. Navigate to the contract directory:
```bash
cd domain-names_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

## Usage Examples

### Register a Domain

```clarity
;; Register a domain for 2 years
(contract-call? .domain-names register-domain "example-domain" u2)
```

### Check Domain Availability

```clarity
;; Check if a domain is available
(contract-call? .domain-names is-domain-available "example-domain")
```

### Transfer Domain Ownership

```clarity
;; Transfer domain to another principal
(contract-call? .domain-names transfer-domain "example-domain" 'SP1234567890ABCDEF)
```

### Register a Trademark

```clarity
;; Register a trademark
(contract-call? .domain-names register-trademark "my-trademark")
```

### File a Trademark Dispute

```clarity
;; File a dispute against a domain
(contract-call? .domain-names file-dispute "disputed-domain" "my-trademark")
```

## Contract Functions Documentation

### Public Functions

#### `register-domain`
```clarity
(register-domain (domain (string-ascii 63)) (years uint))
```
Registers a new domain name for the specified number of years.

**Parameters:**
- `domain`: Domain name (1-63 ASCII characters)
- `years`: Registration period in years

**Returns:** `(response bool uint)`

**Errors:**
- `u103`: Domain already exists
- `u104`: Invalid domain name

#### `renew-domain`
```clarity
(renew-domain (domain (string-ascii 63)) (years uint))
```
Renews an existing domain registration.

**Parameters:**
- `domain`: Domain name to renew
- `years`: Additional years to extend

**Returns:** `(response bool uint)`

**Errors:**
- `u101`: Not authorized (not domain owner)
- `u102`: Domain not found

#### `transfer-domain`
```clarity
(transfer-domain (domain (string-ascii 63)) (new-owner principal))
```
Transfers domain ownership to another principal.

**Parameters:**
- `domain`: Domain name to transfer
- `new-owner`: New owner's principal

**Returns:** `(response bool uint)`

**Errors:**
- `u101`: Not authorized
- `u102`: Domain not found or expired

#### `register-trademark`
```clarity
(register-trademark (trademark (string-ascii 63)))
```
Registers a trademark for dispute resolution purposes.

**Parameters:**
- `trademark`: Trademark name (1-63 ASCII characters)

**Returns:** `(response bool uint)`

**Errors:**
- `u103`: Trademark already exists
- `u104`: Invalid trademark name

#### `file-dispute`
```clarity
(file-dispute (domain (string-ascii 63)) (trademark (string-ascii 63)))
```
Files a trademark dispute against a domain.

**Parameters:**
- `domain`: Domain name being disputed
- `trademark`: Trademark being infringed

**Returns:** `(response uint uint)` - Returns dispute ID

**Errors:**
- `u101`: Not authorized (not trademark owner)
- `u102`: Domain or trademark not found

#### `resolve-dispute`
```clarity
(resolve-dispute (dispute-id uint) (resolution (string-ascii 20)))
```
Resolves a trademark dispute (contract owner only).

**Parameters:**
- `dispute-id`: ID of the dispute to resolve
- `resolution`: Resolution ("resolved-for-complainant" or "resolved-for-defendant")

**Returns:** `(response bool uint)`

**Errors:**
- `u100`: Owner only
- `u106`: Dispute not found
- `u107`: Dispute already resolved

### Read-Only Functions

#### `get-domain-info`
```clarity
(get-domain-info (domain (string-ascii 63)))
```
Returns complete domain registration information.

#### `get-trademark-info`
```clarity
(get-trademark-info (trademark (string-ascii 63)))
```
Returns trademark registration details.

#### `get-dispute-info`
```clarity
(get-dispute-info (dispute-id uint))
```
Returns dispute information by ID.

#### `is-domain-available`
```clarity
(is-domain-available (domain (string-ascii 63)))
```
Checks if a domain is available for registration.

#### `get-domain-owner`
```clarity
(get-domain-owner (domain (string-ascii 63)))
```
Returns the current owner of a domain if it exists and hasn't expired.

#### `caller-owns-domain`
```clarity
(caller-owns-domain (domain (string-ascii 63)))
```
Checks if the transaction sender owns the specified domain.

## Data Structures

### Domain Registry
```clarity
{
  owner: principal,
  registered-at: uint,
  expires-at: uint,
  trademark-status: (string-ascii 20) ;; "none", "pending", "approved", "disputed"
}
```

### Trademark Registry
```clarity
{
  owner: principal,
  registered-at: uint,
  domains: (list 10 (string-ascii 63))
}
```

### Dispute Registry
```clarity
{
  complainant: principal,
  defendant: principal,
  domain: (string-ascii 63),
  trademark: (string-ascii 63),
  status: (string-ascii 20), ;; "pending", "resolved-for-complainant", "resolved-for-defendant"
  created-at: uint,
  resolved-at: (optional uint)
}
```

## Deployment Guide

### Local Development (Devnet)

1. Start the local development environment:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contracts
```

3. Test contract functions:
```clarity
(contract-call? .domain-names register-domain "test-domain" u1)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Security Notes

### Access Controls
- Only contract owner can resolve disputes
- Only domain owners can transfer or renew domains
- Only trademark owners can file disputes

### Domain Expiration
- Expired domains become available for re-registration
- Domain operations fail on expired domains
- Check domain expiration before performing operations

### Trademark Protection
- Trademark disputes mark domains as "disputed"
- Disputed domains cannot be transferred until resolved
- Contract owner acts as arbitrator for dispute resolution

### Input Validation
- Domain names limited to 63 ASCII characters
- Domain names cannot be empty
- Registration periods must be positive

### Cost Considerations
- Minimum registration cost: 1 STX per year
- No automatic payment collection (manual implementation required)
- Consider gas costs for complex operations

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | `err-owner-only` | Operation restricted to contract owner |
| 101 | `err-not-authorized` | Caller not authorized for this operation |
| 102 | `err-domain-not-found` | Domain does not exist or has expired |
| 103 | `err-domain-already-exists` | Domain or trademark already registered |
| 104 | `err-invalid-domain-name` | Invalid domain name format or length |
| 105 | `err-trademark-conflict` | Trademark conflict detected |
| 106 | `err-dispute-not-found` | Dispute ID does not exist |
| 107 | `err-dispute-already-resolved` | Dispute has already been resolved |
| 108 | `err-insufficient-payment` | Payment amount insufficient |

## Testing

Run the test suite:
```bash
# Run all tests
npm test

# Run tests with coverage report
npm run test:report

# Watch for changes and re-run tests
npm run test:watch
```

## License

This project is licensed under the ISC License.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Run the test suite
6. Submit a pull request

## Support

For questions, issues, or contributions, please refer to the project's issue tracker or contact the development team.