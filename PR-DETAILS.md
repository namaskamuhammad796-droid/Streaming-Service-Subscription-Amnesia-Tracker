## Overview

This PR introduces two smart contracts to the Streaming Service Subscription Amnesia Tracker system, enabling users to track their streaming subscriptions and viewing habits on the blockchain.

## Changes

### Smart Contracts Added

#### 1. free-trial-cancellation-failure-logger.clar (302 lines)

A comprehensive smart contract that manages streaming service trial periods and tracks cancellation failures.

**Key Features:**
- Register streaming services with trial period tracking
- Monitor trial start and end dates using block heights
- Log cancellation events and detect missed cancellations
- Calculate statistics on services that converted to paid subscriptions
- Track user-specific and global cancellation metrics

**Public Functions:**
- `register-service` - Add new streaming service with trial period details
- `log-cancellation` - Record service cancellation and detect if deadline was missed
- `convert-to-subscription` - Mark trial as converted to paid subscription

**Read-Only Functions:**
- `get-service` - Retrieve service details by ID
- `check-trial-status` - Get current status of trial including time remaining
- `get-user-stats` - View user's subscription statistics
- `get-missed-cancellations` - Count of missed cancellations per user
- `get-total-missed-cancellations` - Global count of all missed cancellations
- `user-owns-service` - Verify service ownership
- `get-service-by-name` - Look up service by name
- `get-total-services` - Total services registered

**Data Structures:**
- Services map storing subscription details
- User statistics tracking trials and cancellations
- Service registry preventing duplicate entries
- Global counters for analytics

#### 2. watchlist-to-actual-viewing-ratio.clar (442 lines)

An advanced smart contract that analyzes the gap between content saved for later and actual viewing behavior.

**Key Features:**
- Track content added to watchlists across services
- Log actual viewing events with rewatch detection
- Calculate watchlist-to-viewing ratios
- Identify rewatch patterns (like rewatching The Office)
- Service-specific viewing analytics

**Public Functions:**
- `add-to-watchlist` - Add content to personal watchlist
- `log-viewing` - Record viewing activity with rewatch tracking
- `remove-from-watchlist` - Remove items from watchlist

**Read-Only Functions:**
- `get-watchlist-item` - Retrieve watchlist item details
- `get-viewing-event` - Get viewing event information
- `calculate-ratio` - Compute watchlist-to-viewing ratio
- `get-user-stats` - View user viewing statistics
- `get-service-stats` - Service-specific statistics
- `identify-rewatch-patterns` - Analyze content rewatch behavior
- `get-global-stats` - Platform-wide statistics
- `is-in-watchlist` - Check if content is in user's watchlist

**Data Structures:**
- Watchlist items map with watch counts
- Viewing events log
- User viewing statistics
- Per-service statistics tracking
- Content rewatch tracker
- Watchlist registry for uniqueness

## Technical Implementation

### Block Height Usage
Both contracts use `stacks-block-height` for time-based tracking, with calculations assuming approximately 144 blocks per day on the Stacks blockchain.

### Data Privacy
- All user data is tied to wallet addresses (principals)
- No personal information required
- Users maintain full ownership of their data

### Security Features
- Authorization checks on all state-changing operations
- Input validation on all public functions
- Prevention of duplicate entries
- Safe arithmetic operations

## Testing

Contracts pass `clarinet check` with only informational warnings about unchecked data (expected for user inputs).

## Benefits

### For Users
- Never forget to cancel a free trial again
- Understand actual subscription usage vs. cost
- Identify which services provide real value
- Recognize content consumption patterns

### For Analytics
- Aggregate statistics on subscription behavior
- Rewatch pattern analysis across platforms
- Conversion rates from trial to paid
- Watchlist engagement metrics

## Use Cases

1. **Subscription Management** - Track all active trials in one place
2. **Budget Optimization** - Identify subscriptions with low actual usage
3. **Viewing Insights** - Understand personal viewing habits
4. **Service Comparison** - Compare engagement across platforms
5. **Trial Tracking** - Get alerts before trials convert to paid

## Contract Interactions

These contracts are designed to work independently without cross-contract calls or trait implementations, making them simple, secure, and easy to audit.

## Line Count
- free-trial-cancellation-failure-logger.clar: **302 lines**
- watchlist-to-actual-viewing-ratio.clar: **442 lines**
- **Total: 744 lines of production Clarity code**

## Next Steps

After merge, recommended enhancements:
- Add notification system for expiring trials
- Implement batch operations for multiple services
- Create cost analysis functions
- Add family/group subscription tracking
- Build integration APIs for streaming platforms

---

This implementation provides a solid foundation for helping users manage subscription fatigue and make informed decisions about their streaming service investments.
