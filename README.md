
## Overview

PartX is a blockchain-based decentralized marketplace for automotive spare parts that provides verification, authentication, and trust mechanisms for buying and selling automotive components. The platform ensures part authenticity, maintains seller reputation, and facilitates secure transactions between buyers and sellers.

## Features

### Core Functionality
- **Part Registration**: Sellers can register automotive parts with detailed specifications
- **Part Verification**: Multi-stage verification system for part authenticity
- **Seller Reputation**: Track and manage seller ratings and transaction history
- **Escrow System**: Built-in payment escrow for secure transactions
- **Quality Ratings**: Buyers can rate parts and sellers after purchase
- **Search & Discovery**: Filter parts by category, condition, and verification status
- **Dispute Resolution**: Admin-mediated dispute handling mechanism

### Data Tracked
- Part details (name, category, manufacturer, condition, price)
- Seller information and reputation scores
- Verification status and verification timestamps
- Transaction history and escrow states
- Quality ratings and reviews
- Inventory management

## Smart Contract Functions

### Part Management
- `register-part`: Register a new spare part for sale
- `update-part-price`: Update the price of a listed part
- `remove-part`: Remove a part from the marketplace
- `verify-part`: Mark a part as verified (admin only)

### Transaction Operations
- `purchase-part`: Initiate purchase with escrow
- `confirm-delivery`: Confirm receipt and release payment
- `dispute-transaction`: Raise a dispute for a transaction
- `resolve-dispute`: Admin resolves disputes

### Ratings & Reputation
- `rate-part`: Rate a purchased part
- `get-seller-reputation`: View seller reputation score

### Query Functions
- `get-part-details`: Retrieve complete part information
- `get-transaction-status`: Check transaction details
- `is-part-verified`: Check verification status

## Data Types

### Part Conditions
- `new`: Brand new parts
- `used-excellent`: Minimal wear
- `used-good`: Normal wear
- `used-fair`: Significant wear
- `refurbished`: Professionally restored

### Part Categories
- Engine components
- Transmission parts
- Brake systems
- Suspension components
- Electrical systems
- Body parts

## Project Structure

```
partx/
├── contracts/
│   └── partx-market.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Installation

1. Navigate to project directory:
```bash
cd partx
```

2. Check contract syntax:
```bash
clarinet check
```

3. Run tests:
```bash
clarinet test
```

### Deployment

Deploy to devnet for testing:
```bash
clarinet integrate
```

## Usage Examples

### Register a Part
```clarity
(contract-call? .partx-market register-part
  u"Brake Pad Set"
  u"brake-system"
  u"Brembo"
  u"used-excellent"
  u1000000)
```

### Purchase a Part
```clarity
(contract-call? .partx-market purchase-part u1)
```

### Rate a Part
```clarity
(contract-call? .partx-market rate-part u1 u5 u"Excellent quality")
```

## Security Considerations

- Only verified sellers can list parts
- Escrow system protects buyer funds
- Admin controls for verification and disputes
- Reputation system deters bad actors
- Immutable transaction history

## Future Enhancements

- Multi-signature verification
- Decentralized dispute resolution via DAO
- NFT certificates for verified parts
- Integration with external verification services
- Cross-chain compatibility

## License

MIT License

## Support

For issues and questions, please open an issue in the repository.
