
## Overview

This smart contract manages a decentralized tutoring marketplace where:
- Tutors register their expertise in specific subjects
- Students request tutoring sessions and stake tokens
- Sessions are tracked from booking through completion
- Tokens are distributed based on verified successful outcomes
- Both parties can rate each other, building reputation scores
- Platform maintains quality through minimum rating thresholds

## Core Features

### Tutor Management
- Register as a tutor with subject expertise and hourly rates
- Update profile information and availability status
- Set custom token rates per tutoring hour
- Track completed sessions and earnings
- Build reputation through student ratings

### Session Lifecycle
- Students book sessions by staking required tokens
- Sessions progress through states: pending → active → completed
- Tutors mark sessions as complete after delivery
- Students verify learning outcomes
- Automatic token release upon verification
- Dispute mechanism for conflicts

### Token Economics
- Students stake tokens when booking sessions
- Tokens held in escrow during active sessions
- Successful completion releases payment to tutor
- Bonus tokens awarded based on rating quality
- Platform fee collected on each transaction
- Emergency refund capability for disputes

### Reputation System
- Five-star rating system for both parties
- Average rating calculated across all sessions
- Rating history tracked on-chain
- Minimum rating threshold for continued participation
- Rating impacts future booking eligibility

## Technical Architecture

### Data Structures

**Tutors Map**: Stores comprehensive tutor profiles including expertise, rates, session counts, earnings, and reputation scores.

**Students Map**: Tracks student learning history, sessions completed, tokens spent, and rating as learners.

**Sessions Map**: Complete session lifecycle data including participants, subject, duration, token amounts, status, and timestamps.

**Ratings Map**: Bilateral rating records preserving the mutual feedback between tutors and students.

### State Management

Sessions transition through defined states ensuring proper workflow and token security. The contract enforces valid state transitions and authorization at each step.

### Access Control

Role-based permissions ensure only authorized parties can execute specific functions. Contract owner has administrative capabilities while maintaining decentralization for core operations.

## Usage Scenarios

### Becoming a Tutor
1. Register with subject expertise and hourly rate
2. Set availability status to active
3. Wait for student bookings
4. Conduct sessions and mark complete
5. Receive token payments and ratings

### Booking a Session
1. Find suitable tutor by subject
2. Book session with required token stake
3. Attend the tutoring session
4. Verify successful learning outcome
5. Rate tutor performance

### Platform Administration
- Collect accumulated platform fees
- Monitor system health and usage
- Resolve escalated disputes
- Update configuration parameters

## Security Considerations

- Token stakes held in contract escrow
- Authorization checks on all state changes
- Protected rating system preventing manipulation
- Emergency pause capability for critical issues
- Validated state transitions throughout lifecycle

## Economic Model

The token flow creates a sustainable ecosystem where quality education is rewarded:
- Students stake tokens upfront ensuring commitment
- Tutors earn competitive rates based on expertise
- High-quality tutoring earns bonus tokens
- Platform sustainability through small transaction fees
- Rating system ensures quality maintenance

## Development & Testing

Built with Clarinet for Clarity smart contract development on Stacks blockchain. All functionality is contained in a single contract for simplicity and auditability.

### Requirements
- Clarinet CLI
- Clarity language support

### Validation
```bash
clarinet check
clarinet test
```

## Future Enhancements

- Subject-specific token multipliers
- Group tutoring sessions
- Scheduled recurring sessions
- Achievement badges and certifications
- Tutor specialization tiers
- Referral rewards program

## License

Open source educational project.
