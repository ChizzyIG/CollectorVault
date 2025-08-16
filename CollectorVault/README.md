# CollectorVault 🎯

A decentralized digital collectibles marketplace built on the Stacks blockchain, enabling collectors to discover, trade, and showcase rare digital items while earning rewards for their collecting achievements.

## 🌟 Features

### Core Functionality
- **Collection Management**: Curators can launch new collectible collections
- **Collector Profiles**: Users can register with unique usernames and track their collecting journey
- **Digital Collectibles**: Mint and trade unique digital items with rarity levels
- **Activity Tracking**: Log collector activities and maintain leaderboards
- **Achievement System**: Unlock rewards and badges for collecting milestones

### Key Capabilities
- **Decentralized Trading**: P2P collectible transactions on Stacks
- **Reputation System**: Build collector reputation through verified activities
- **Rarity Mechanics**: Items categorized by rarity levels (Common, Rare, Epic, Legendary)
- **STX Integration**: Native STX payments for purchases and rewards
- **Achievement Rewards**: Earn STX bonuses for unlocking achievements       

## 🚀 Getting Started

### Prerequisites
- Stacks wallet (Hiro, Xverse, etc.)
- STX tokens for transactions
- Clarity development environment

### Deployment

1. **Deploy the Contract**
   ```bash
   clarinet deploy --mainnet
   ```

2. **Initialize Collections**
   ```clarity
   (contract-call? .collector-vault launch-collection "Rare Art Pieces")
   ```

3. **Register as Collector**
   ```clarity
   (contract-call? .collector-vault register-collector "collector123")
   ```

### Usage Examples

#### Creating a New Collection
```clarity
;; Only marketplace owner can launch collections
(contract-call? .collector-vault launch-collection "Digital Trading Cards")
```

#### Minting Collectible Items
```clarity
;; Curator mints items for their collection
(contract-call? .collector-vault mint-item 
    u1 
    "Golden Dragon Card" 
    "Legendary" 
    u1000000 
    u100)
```

#### Purchasing Items
```clarity
;; Collectors can purchase available items
(contract-call? .collector-vault purchase-item u1)
```

## 💰 Economic Model

- **Marketplace Fee**: 2.5% on all transactions
- **STX Rewards**: Achievement-based bonus payments
- **Rarity Pricing**: Items priced based on rarity and demand
- **Supply Mechanics**: Limited edition items with max supply caps

## 🤝 Contributing

We welcome contributions! 