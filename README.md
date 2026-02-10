
## Overview

Film Funding DAO revolutionizes indie film financing by allowing creators to pitch projects directly to a global community of supporters. Investors receive NFTs representing their stake in productions, with voting rights proportional to their investment. All funding decisions, milestone approvals, and profit distributions happen on-chain, ensuring complete transparency throughout the production lifecycle.

## Core Features

### Project Proposals
- Filmmakers submit detailed production proposals with funding goals and milestones
- Each proposal includes budget breakdown, timeline, and creative vision
- Community reviews and votes on which projects to greenlight
- Proposals require minimum backing threshold to proceed

### NFT Investment Shares
- Investors purchase NFTs representing equity stakes in approved films
- Each NFT contains metadata about investment amount and project details
- Share ownership enables voting on production decisions
- Secondary market trading supported for liquidity

### Milestone-Based Funding
- Approved budgets released incrementally as production hits milestones
- Filmmakers submit proof of milestone completion for community review
- Token holders vote to approve fund releases at each stage
- Protects investors while giving creators working capital

### Governance & Voting
- All major decisions made through weighted voting
- Vote weight proportional to NFT investment shares held
- Proposal types: project approval, milestone releases, budget amendments
- Quorum requirements ensure meaningful participation

### Revenue Distribution
- On-chain tracking of film revenue from distribution deals
- Automatic proportional distribution to NFT shareholders
- Transparent accounting of all income streams
- Smart contract enforced payment splits

## Technical Architecture

Built entirely on Clarity smart contracts with no external dependencies or cross-contract calls. Uses native Stacks NFTs for investment shares, fungible tokens for funding pools, and maps for state management.

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testnet/mainnet deployment
- Node.js for running tests

### Installation

```bash
clarinet check
clarinet test
```

### Deployment

```bash
clarinet integrate
```

## Contract Structure

- **film-funding-dao.clar** - Main contract handling proposals, investments, milestones, and distributions

## Use Cases

1. **Independent Filmmakers** - Access capital without traditional studio gatekeepers
2. **Film Enthusiasts** - Directly support and profit from productions they believe in
3. **Investors** - Diversify portfolio with transparent entertainment sector exposure
4. **Distributors** - Discover community-validated content with built-in audience

## Security Considerations

- All fund transfers require governance approval
- Filmmakers cannot withdraw beyond approved milestones
- NFT ownership immutably recorded on blockchain
- No admin keys or centralized control points

## License

MIT License - Open source for the community

## Contributing

Community contributions welcome. Submit issues and pull requests for improvements.
