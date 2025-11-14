
A blockchain-based marketplace empowering local craftspeople to sell their handmade creations worldwide with complete transparency in revenue distribution.

## Overview

The Artisan Market DAO creates a decentralized platform where artisans can list their products, receive payments in cryptocurrency, and participate in a community-driven governance model. The system ensures fair revenue sharing between creators, the platform, and DAO members while maintaining full transparency on the blockchain.

## Core Features

### Product Listings
- Artisans register and create product listings with descriptions, prices, and inventory
- Each listing includes artisan wallet address for direct payment routing
- Product status tracking (active, paused, sold out)

### Sales & Payments
- Direct peer-to-peer transactions between buyers and artisans
- Automated revenue split: 85% to artisan, 10% to DAO treasury, 5% platform fee
- Immutable transaction records for complete transparency

### DAO Governance
- Token-based voting system for platform decisions
- Proposal creation and voting mechanisms
- Community-driven fee structure adjustments
- Artisan verification and dispute resolution

### Treasury Management
- Accumulated platform fees stored in DAO treasury
- Proposal-based fund disbursement
- Transparent accounting of all treasury activities

## Technical Architecture

The smart contract manages:
- Artisan profiles and verification status
- Product catalog with pricing and inventory
- Purchase transactions with automated revenue splitting
- DAO governance proposals and voting
- Treasury fund management

## Revenue Model

**Transaction Split:**
- 85% → Artisan (direct payment)
- 10% → DAO Treasury (community funds)
- 5% → Platform maintenance fee

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing

### Installation

```bash
clarinet check
clarinet test
```

### Running Tests

```bash
clarinet test
```

## Smart Contract Functions

### Artisan Operations
- Register as verified artisan
- Create product listings
- Update inventory and pricing
- Pause/resume listings

### Buyer Operations
- Browse available products
- Purchase items with STX
- View transaction history

### DAO Operations
- Submit governance proposals
- Vote on active proposals
- Execute approved proposals
- View treasury balance

## Security Considerations

- All payments are atomic and irreversible
- Revenue splits are hardcoded in the contract
- Only verified artisans can create listings
- Proposal execution requires voting threshold

## Future Enhancements

- Multi-currency support
- Rating and review system
- Escrow for dispute resolution
- Tiered artisan membership levels

## License

MIT License

## Contact

For questions and support, reach out to the DAO community through governance proposals.
