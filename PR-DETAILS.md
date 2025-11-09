## Overview

This PR introduces the farm sustainability tracker, a comprehensive smart contract system for sustainable agriculture that connects farmers with consumers and manages carbon credits on the Stacks blockchain.

## Changes

### Smart Contract: farm-sustainability-tracker

A complete sustainable farming management system featuring:

**Farm Registration & Verification**
- Farm registration with detailed profiles (name, location, size, certifications)
- Verification workflow for farm authenticity and sustainability claims
- Support for multiple verification authorities
- Status tracking (pending, verified, rejected)

**Practice Monitoring & IoT Integration**
- Record sustainable farming practices with categorization
- Support for 7 practice types: regenerative, organic, no-till, cover crop, rotational grazing, composting, water conservation
- IoT data integration through cryptographic hashes
- Practice verification by authorized validators
- Immutable practice records with timestamps

**Carbon Credit Management**
- Automated carbon credit calculation based on practices
- Credit assignment to farm accounts
- Transferable carbon credits between accounts
- Transparent credit tracking and auditing
- Configurable carbon credit calculation rates

**Community-Supported Agriculture (CSA)**
- Direct farmer-consumer subscription models
- Flexible subscription parameters (amount, frequency, duration)
- Subscription lifecycle management
- Active subscriber tracking per farm
- One subscription per consumer per farm

**Educational Resources**
- Community-contributed educational content
- Upvote system for quality curation
- Resource categorization and discoverability
- Transparent contributor attribution

## Technical Implementation

### Data Structures
- **farms**: Farm profiles with sustainability credentials and metrics
- **farm-practices**: Practice records with verification status and IoT data
- **subscriptions**: CSA subscription management with timing and payment tracking
- **carbon-credits**: Credit balances per farm and holder
- **educational-resources**: Community knowledge base with engagement metrics
- **farm-verifiers**: Authorized verification authorities
- **subscriber-farms**: Consumer-farm relationship tracking

### Key Functions

**Public Functions:**
- `register-farm`: Create new farm profiles with sustainability information
- `verify-farm`: Approve or reject farm verification requests
- `record-practice`: Log sustainable farming practices with IoT data
- `verify-practice`: Validate practices and award carbon credits
- `create-subscription`: Establish CSA subscriptions
- `cancel-subscription`: End active subscriptions
- `transfer-carbon-credits`: Trade credits between accounts
- `add-educational-resource`: Contribute learning materials
- `upvote-resource`: Engage with educational content
- `add-verifier`: Authorize new verification authorities
- `update-carbon-rate`: Adjust credit calculation parameters

**Read-Only Functions:**
- `get-farm`, `get-practice`, `get-subscription`: Retrieve records
- `get-carbon-credits`: Check credit balances
- `get-resource`: Access educational content
- `get-farm-count`, `get-practice-count`, etc.: System statistics
- `is-subscriber`: Check subscription status
- `check-verifier-status`: Verify authority permissions

### Security Features
- Farm ownership verification for practice recording
- Authorized verifier system for farm and practice approval
- Subscription ownership validation
- Carbon credit balance checks before transfers
- Single subscription per consumer per farm enforcement
- Admin-only functions for system configuration

## Use Cases

This implementation supports:
- Community-Supported Agriculture programs
- Carbon credit generation and trading
- Farm-to-table traceability
- Sustainable practice verification
- Direct farmer-consumer relationships
- Agricultural education and knowledge sharing
- Impact investing in sustainable farming

## Carbon Credit Methodology

- Credits calculated based on practice type and measured impact
- Configurable calculation rate for flexibility
- Verification required before credit issuance
- Transparent tracking and transferability
- Immutable audit trail

## Future Enhancements

Potential improvements for future iterations:
- Batch practice recording for efficiency
- Time-weighted carbon calculations
- Automated subscription payments
- Geographic filtering and search
- Certification integration APIs
- Mobile-friendly interfaces
- Advanced analytics and reporting
- Multi-language support
