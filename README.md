# Music Royalty Distribution Platform

## Overview

A comprehensive blockchain-based platform for fair and transparent music royalty distribution built on the Stacks blockchain using Clarity smart contracts. This system enables artists, producers, songwriters, and collaborators to register their work, track streaming revenue, and automatically distribute royalties according to predetermined splits.

## Features

### 🎵 Core Music Management
- **Artist Registration**: Comprehensive artist profiles with verification system
- **Track Management**: Digital track registration with metadata and ownership details
- **Album Collections**: Group tracks into albums with collective royalty management
- **Collaboration Framework**: Multi-artist tracks with customizable revenue splits

### 💰 Royalty Distribution
- **Automated Splits**: Smart contract-based revenue distribution
- **Streaming Revenue**: Integration-ready for streaming platform revenue
- **Performance Royalties**: Tracking and distribution of performance-based earnings
- **Mechanical Royalties**: Physical and digital reproduction rights management
- **Sync Licensing**: Synchronization licensing revenue distribution

### 📊 Revenue Analytics
- **Real-time Tracking**: Live revenue and streaming statistics
- **Historical Data**: Comprehensive earning history per track/artist
- **Payment Scheduling**: Automated recurring payment distributions
- **Tax Reporting**: Transaction history for tax compliance
- **Revenue Forecasting**: Predictive analytics for future earnings

### 🔒 Rights Management
- **Ownership Verification**: Blockchain-based ownership proofs
- **Transfer Rights**: Secure ownership transfer mechanisms
- **Licensing Management**: Automated licensing agreement execution
- **Dispute Resolution**: On-chain dispute handling and resolution
- **Version Control**: Track different versions and remixes

### 🌐 Platform Integration
- **Streaming Services**: Ready for Spotify, Apple Music, YouTube integration
- **Publishing Houses**: Compatible with traditional publishing workflows
- **Record Labels**: Multi-tier label and distribution support
- **Independent Artists**: Direct-to-fan revenue distribution
- **Collective Societies**: Integration with performing rights organizations

## Technical Architecture

### Smart Contract Design
```clarity
# Core Data Structures
- artists: Artist profiles with verification and revenue data
- tracks: Complete track metadata with ownership information
- albums: Album collections with track groupings
- royalty-splits: Collaborative revenue distribution rules
- revenue-streams: Multiple income source tracking
- payment-history: Complete transaction audit trail
```

### Key Functionalities
- Dynamic royalty calculation based on contribution percentages
- Multi-tier revenue distribution (artist, producer, songwriter, label)
- Automated payment scheduling with gas optimization
- Dispute resolution with escrow mechanisms
- Rights transfer with multi-signature approval
- Performance analytics with on-chain data aggregation

## Use Cases

### Independent Artists
- Register tracks and maintain full ownership control
- Set up direct fan payment systems
- Track streaming performance across platforms
- Manage licensing opportunities independently

### Record Labels
- Distribute revenue across multiple artists efficiently
- Automate contract execution and payments
- Track label roster performance analytics
- Manage complex multi-artist collaborations

### Streaming Platforms
- Integrate transparent royalty payment systems
- Reduce payment processing overhead
- Provide real-time artist revenue visibility
- Streamline licensing and rights management

### Music Publishers
- Automate mechanical royalty distributions
- Manage synchronization licensing revenues
- Track performance royalties across territories
- Facilitate songwriter and publisher splits

## Getting Started

### Prerequisites
- Node.js 18+ installed
- Clarinet CLI tool
- Git for version control
- Stacks wallet for testing

### Installation
```bash
# Clone the repository
git clone https://github.com/lifestylee345/music-royalty-distribution.git

# Navigate to project directory
cd music-royalty-distribution

# Install dependencies
npm install

# Run tests
npm test
```

### Smart Contract Deployment
```bash
# Check contract syntax
clarinet check

# Run local tests
clarinet test

# Deploy to testnet
clarinet deploy --testnet
```

## Smart Contract Functions

### Artist Management
```clarity
(register-artist name bio genre country verified)
(update-artist-profile artist-id name bio)
(verify-artist artist-id) ; Admin only
(get-artist artist-id)
```

### Track Registration
```clarity
(register-track title duration genre release-date metadata-uri)
(add-collaborator track-id collaborator-address split-percentage role)
(update-track-metadata track-id metadata-uri)
(get-track track-id)
```

### Revenue Distribution
```clarity
(distribute-revenue track-id total-amount revenue-source)
(claim-royalties artist-id)
(get-pending-royalties artist-id)
(get-revenue-history track-id)
```

### Rights Management
```clarity
(transfer-ownership track-id new-owner)
(license-track track-id licensee license-type duration)
(resolve-dispute track-id resolution)
(get-ownership-history track-id)
```

## Revenue Distribution Algorithm

### Split Calculation
The platform uses a sophisticated algorithm to distribute revenue based on:
- Primary artist share (typically 40-60%)
- Producer/songwriter shares (10-25% each)
- Label/publisher shares (10-30%)
- Platform fees (2-5%)
- Collaborative artist shares (variable based on contribution)

### Payment Processing
- Automated distribution triggers on revenue threshold ($10 minimum)
- Gas optimization through batched payments
- Escrow protection for disputed payments
- Multi-signature requirements for large transfers

## Integration Examples

### Streaming Service Integration
```typescript
// Example integration with streaming platforms
const distributeStreamingRevenue = async (trackId: number, streams: number, ratePerStream: number) => {
  const totalRevenue = streams * ratePerStream;
  await musicRoyaltyContract.distributeRevenue(trackId, totalRevenue, "streaming");
};
```

### Label Management
```typescript
// Example label roster management
const manageArtistRoster = async (labelId: string, artists: string[]) => {
  for (const artist of artists) {
    await musicRoyaltyContract.addToLabel(labelId, artist, standardSplit);
  }
};
```

## Security Features

### Access Control
- Multi-tier permission system (artists, labels, admins)
- Role-based function access restrictions
- Owner-only sensitive operations
- Time-locked ownership transfers

### Financial Security
- Revenue escrow for disputed payments
- Multi-signature approval for large transfers
- Automated audit trails for all transactions
- Gas optimization to minimize transaction costs

### Data Integrity
- IPFS integration for metadata storage
- On-chain ownership proofs
- Immutable revenue distribution history
- Version-controlled track metadata

## Testing Suite

The platform includes comprehensive tests covering:
- Artist registration and profile management
- Track creation and metadata handling
- Revenue distribution calculations
- Collaborative split allocations
- Rights transfer mechanisms
- Dispute resolution processes
- Integration scenarios with external platforms

## Future Roadmap

### Phase 1: Core Platform (Current)
- Basic artist and track registration
- Simple revenue distribution
- Manual dispute resolution

### Phase 2: Advanced Features
- Automated streaming service integration
- AI-powered revenue forecasting
- Advanced analytics dashboard
- Mobile application support

### Phase 3: Ecosystem Expansion
- NFT integration for exclusive releases
- Fan funding and crowdsourcing features
- Cross-chain compatibility
- Traditional music industry partnerships

## Contributing

We welcome contributions from the music and blockchain communities. Please see our contributing guidelines for development setup and submission processes.

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For technical support, feature requests, or partnership opportunities, please contact our development team or open an issue on GitHub.

---

**Building the future of fair music revenue distribution on the blockchain** 🎵⛓️