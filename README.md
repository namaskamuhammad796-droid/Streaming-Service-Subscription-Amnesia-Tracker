# Streaming Service Subscription Amnesia Tracker

A blockchain-based system for tracking streaming service subscriptions, free trial periods, and actual viewing habits to combat subscription fatigue and forgotten services.

## Overview

This project implements smart contracts on the Stacks blockchain to help users manage their streaming service subscriptions. It addresses the common problem of forgotten subscriptions, failed trial cancellations, and the gap between content saved for later and actual viewing behavior.

## Features

### Free Trial Cancellation Failure Logger
- Tracks free trial periods across multiple streaming services
- Records cancellation deadlines and actual cancellation dates
- Documents the 17 services you meant to cancel after day 29
- Provides alerts before trial periods expire
- Maintains historical record of trial conversions

### Watchlist to Actual Viewing Ratio
- Monitors content added to watchlists across services
- Tracks actual viewing activity
- Calculates the ratio between saved content and what you actually watch
- Identifies patterns like rewatching The Office instead of new content
- Provides insights on subscription value vs. usage

## Architecture

The system consists of two main smart contracts:

1. **free-trial-cancellation-failure-logger.clar** - Manages trial period tracking and cancellation records
2. **watchlist-to-actual-viewing-ratio.clar** - Handles watchlist management and viewing analytics

## Contract Functions

### Free Trial Logger
- `register-service`: Add a new streaming service subscription
- `log-trial-start`: Record when a free trial begins
- `log-cancellation`: Document when a service is cancelled
- `check-trial-status`: View current trial status
- `get-missed-cancellations`: Retrieve services not cancelled in time

### Watchlist Ratio Tracker
- `add-to-watchlist`: Add content to your watchlist
- `log-viewing`: Record actual viewing activity
- `calculate-ratio`: Compute watchlist-to-viewing ratio
- `get-service-stats`: View statistics per streaming service
- `identify-rewatch-patterns`: Analyze content rewatching behavior

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for deployment
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone https://github.com/namaskamuhammad796-droid/Streaming-Service-Subscription-Amnesia-Tracker.git

# Navigate to project directory
cd Streaming-Service-Subscription-Amnesia-Tracker

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

## Usage

### Registering a New Service

```clarity
(contract-call? .free-trial-cancellation-failure-logger register-service "Netflix" u30)
```

### Adding to Watchlist

```clarity
(contract-call? .watchlist-to-actual-viewing-ratio add-to-watchlist "The Office" "Netflix")
```

### Logging Actual Viewing

```clarity
(contract-call? .watchlist-to-actual-viewing-ratio log-viewing "The Office" "Netflix")
```

## Testing

Run the test suite:

```bash
clarinet test
```

Check contract syntax:

```bash
clarinet check
```

## Data Privacy

All data is stored on-chain with user privacy in mind:
- Subscription data is tied to wallet addresses
- No personal information is required
- Users maintain full control of their data

## Use Cases

1. **Subscription Audit**: Track all active subscriptions in one place
2. **Trial Management**: Never forget to cancel a free trial again
3. **Value Analysis**: Determine if you're getting value from each service
4. **Viewing Insights**: Understand your actual viewing habits
5. **Budget Control**: Make informed decisions about which subscriptions to keep

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License - see LICENSE file for details

## Support

For issues, questions, or contributions, please open an issue on GitHub.

## Roadmap

- [ ] Multi-user family plan tracking
- [ ] Integration with streaming service APIs
- [ ] Cost analysis and reporting features
- [ ] Mobile app companion
- [ ] Social sharing of viewing stats
- [ ] Recommendation engine based on actual viewing patterns

---

Built with ❤️ using Clarity and Stacks blockchain
