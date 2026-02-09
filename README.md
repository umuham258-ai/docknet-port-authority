A blockchain-based cargo inspection tracking system built on the Stacks blockchain using Clarity smart contracts.

## Overview

The Port Authority Ledger is a decentralized system designed to track cargo inspections, manage inspection approvals, and maintain a transparent record of all port activities. This system provides accountability, traceability, and efficiency improvements for port operations.

## Features

### Core Functionality
- **Cargo Registration**: Register new cargo shipments with detailed metadata
- **Inspector Management**: Add and manage authorized inspectors
- **Inspection Tracking**: Record inspection results and status updates
- **Approval Workflow**: Multi-step approval process for cargo clearance
- **Audit Trail**: Immutable record of all inspection activities
- **Status Monitoring**: Real-time tracking of cargo and inspection status

### Key Benefits
- **Transparency**: All inspection data is recorded on-chain
- **Accountability**: Clear audit trail for all activities
- **Efficiency**: Streamlined inspection and approval processes
- **Security**: Cryptographic security for all records
- **Accessibility**: Public verification of inspection status

## Smart Contract Architecture

### Port Authority Ledger Contract (`port-authority-ledger.clar`)

The main contract handles:
- Cargo shipment registration and tracking
- Inspector authorization and management
- Inspection recording and validation
- Approval workflow management
- Status updates and notifications
- Data retrieval and reporting

### Key Data Structures

**Cargo Shipment**
- Unique shipment ID
- Origin and destination ports
- Cargo type and description
- Weight and container information
- Current status and location
- Timestamps for key events

**Inspection Record**
- Inspection ID and type
- Associated shipment ID
- Inspector information
- Inspection results and notes
- Compliance status
- Date and time of inspection

**Inspector Profile**
- Inspector ID and credentials
- Authorization level
- Specialization areas
- Performance metrics
- Active status

## Usage

### For Port Authorities
1. Register cargo shipments upon arrival
2. Assign inspectors to shipments
3. Monitor inspection progress
4. Approve or reject cargo based on inspection results
5. Generate compliance reports

### For Inspectors
1. View assigned shipments
2. Record inspection findings
3. Update inspection status
4. Submit final inspection reports
5. Track inspection history

### For Cargo Owners
1. Check shipment status
2. View inspection results
3. Track approval progress
4. Access compliance documentation
5. Monitor cargo location

## Technical Requirements

- **Stacks Blockchain**: Built for the Stacks ecosystem
- **Clarity**: Smart contract language
- **Clarinet**: Development and testing framework

## Installation & Development

```bash
# Clone the project
git clone <repository-url>
cd docknet-port-authority

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to devnet
clarinet deploy --devnet
```

## Project Structure

```
docknet-port-authority/
├── contracts/
│   └── port-authority-ledger.clar
├── tests/
│   └── port-authority-ledger_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## Contract Functions

### Read-Only Functions
- `get-cargo-info`: Retrieve cargo shipment details
- `get-inspection-status`: Check inspection status
- `get-inspector-info`: Get inspector profile
- `is-cargo-approved`: Check if cargo is approved
- `get-pending-inspections`: List pending inspections

### Public Functions
- `register-cargo`: Register new cargo shipment
- `add-inspector`: Add authorized inspector
- `conduct-inspection`: Record inspection results
- `approve-cargo`: Approve cargo for release
- `reject-cargo`: Reject cargo with reason
- `update-cargo-status`: Update shipment status

## Security Considerations

- Only authorized users can register cargo
- Inspector authorization is required for inspections
- All state changes are validated
- Immutable audit trail maintained
- Access controls for sensitive operations

## License

MIT License - See LICENSE file for details

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests
5. Submit a pull request

## Support

For questions or support, please open an issue in the repository or contact the development team.

---

*Built with ❤️ for the maritime and logistics industry*