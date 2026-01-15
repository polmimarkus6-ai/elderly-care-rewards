A blockchain-based system that rewards volunteers for time spent helping verified elderly individuals in their community. This smart contract manages volunteer registration, elderly care recipient verification, volunteer hour tracking, and token-based rewards distribution.

## Overview

This project creates a transparent and trustworthy system where volunteers can earn tokens for providing care and assistance to elderly community members. The system tracks volunteer hours, validates elderly recipients, and distributes rewards based on time contributed.

## Core Features

- **Volunteer Registration**: Community members can register as volunteers with their profile information
- **Elderly Verification**: Elderly individuals are verified and added to the system by administrators
- **Hour Tracking**: Accurate logging of volunteer hours spent with specific elderly recipients
- **Token Rewards**: Automatic calculation and distribution of reward tokens based on hours contributed
- **Activity Validation**: Sessions must be validated by administrators to prevent fraud
- **Statistics Tracking**: Comprehensive tracking of total hours, rewards, and volunteer contributions
- **Withdrawal System**: Volunteers can withdraw accumulated reward tokens

## How It Works

1. Administrators initialize the contract with token supply and reward rates
2. Volunteers register with their information and preferences
3. Elderly recipients are verified and added to the system
4. Volunteers log care sessions with specific elderly recipients
5. Administrators validate completed sessions
6. Reward tokens are automatically calculated and credited
7. Volunteers can withdraw their earned tokens at any time

## Technical Details

- Built with Clarity smart contract language
- Designed for Stacks blockchain deployment
- Simple, clean architecture without cross-contract dependencies
- Comprehensive error handling and validation
- Efficient data structures for scalability

## Contract Functions

### Administrative Functions
- `initialize-contract`: Set up initial parameters and token supply
- `register-elderly`: Verify and add elderly recipients to the system
- `update-reward-rate`: Modify token distribution per hour
- `validate-session`: Approve completed volunteer sessions

### Volunteer Functions
- `register-volunteer`: Join the volunteer program
- `log-care-session`: Record time spent with elderly recipients
- `withdraw-rewards`: Claim earned tokens

### Read-Only Functions
- `get-volunteer-info`: Retrieve volunteer profile and statistics
- `get-elderly-info`: Get elderly recipient details
- `get-session-details`: View specific session information
- `get-contract-stats`: Access overall program statistics

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone or navigate to project
cd elderly-care-rewards

# Check contract syntax
clarinet check

# Run tests
npm test
```

## Project Structure

```
elderly-care-rewards/
├── contracts/
│   └── elderly-care-rewards.clar
├── tests/
├── settings/
├── docs/
├── Clarinet.toml
├── package.json
└── README.md
```

## Security Considerations

- Only contract owner can verify elderly recipients
- Session validation required before reward distribution
- Prevents duplicate session logging
- Validates all inputs and checks for overflow
- Protects against unauthorized withdrawals

## Future Enhancements

- Multi-tiered reward system based on care complexity
- Reputation scoring for consistent volunteers
- Family member verification and feedback
- Integration with local elderly care organizations
- Mobile app interface for easier session logging

## License

MIT License

## Contributing

Contributions welcome. Please ensure all contracts pass `clarinet check` before submitting.
