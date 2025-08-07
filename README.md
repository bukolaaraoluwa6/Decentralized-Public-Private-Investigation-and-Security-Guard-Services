# Decentralized Public Private Investigation and Security Guard Services

A comprehensive blockchain-based system for managing private investigation and security guard services, built on the Stacks blockchain using Clarity smart contracts.

## System Overview

This decentralized platform provides transparent, immutable, and efficient management of:

- Private investigator licensing and continuing education tracking
- Security guard certification and training requirements
- Armed security permit management
- Background check verification processes
- Professional conduct monitoring and complaint handling

## Smart Contracts

### 1. Private Investigator Licensing Contract (`private-investigator-licensing.clar`)
- Issues and manages private investigator licenses
- Tracks continuing education requirements and completion
- Handles license renewals and suspensions
- Maintains investigator qualification records

### 2. Security Guard Certification Contract (`security-guard-certification.clar`)
- Manages security guard training and certification
- Tracks certification expiration dates
- Handles certification renewals
- Maintains training completion records

### 3. Armed Security Permit Management Contract (`armed-security-permit.clar`)
- Issues permits for security guards authorized to carry weapons
- Manages permit renewals and restrictions
- Tracks weapon training requirements
- Handles permit suspensions and revocations

### 4. Background Check Verification Contract (`background-check-verification.clar`)
- Ensures thorough background checks for all personnel
- Maintains verification records and status
- Tracks background check expiration dates
- Manages re-verification requirements

### 5. Professional Conduct Monitoring Contract (`professional-conduct-monitoring.clar`)
- Investigates complaints against licensed professionals
- Enforces professional standards and ethics
- Manages disciplinary actions and sanctions
- Maintains complaint resolution records

## Key Features

- **Transparency**: All licensing and certification data is publicly verifiable on the blockchain
- **Immutability**: Records cannot be tampered with or falsified
- **Efficiency**: Automated processes reduce administrative overhead
- **Compliance**: Built-in compliance checking and reporting
- **Accountability**: Clear audit trails for all actions and decisions

## Data Structures

### License/Certification Status
- `active`: Currently valid and in good standing
- `expired`: Needs renewal
- `suspended`: Temporarily invalid due to violations
- `revoked`: Permanently invalid

### Professional Types
- `private-investigator`: Licensed private detective
- `security-guard`: Certified security personnel
- `armed-security`: Security guard authorized to carry weapons

## Security Features

- Role-based access control for administrative functions
- Multi-signature requirements for critical operations
- Automatic expiration handling
- Comprehensive audit logging

## Getting Started

1. Deploy the smart contracts to the Stacks blockchain
2. Initialize contract administrators
3. Begin issuing licenses and certifications
4. Monitor compliance and handle renewals

## Testing

The system includes comprehensive test coverage using Vitest to ensure all contract functions work correctly and securely.

## Compliance

This system is designed to help organizations comply with local and federal regulations regarding private investigation and security services while providing transparency and accountability through blockchain technology.
