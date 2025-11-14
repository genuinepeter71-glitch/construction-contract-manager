
A blockchain-based smart contract solution built on Clarity that manages construction projects by tracking materials, monitoring project stages, and securing payments to eliminate fraud in the construction industry.

## Overview

This system provides a transparent and immutable framework for managing construction projects through blockchain technology. It enables secure tracking of materials from delivery to usage, enforces stage-based payment releases, and maintains complete accountability throughout the construction lifecycle.

## Core Functionality

### Contract Management
- **Project Creation**: Establish construction contracts with defined budgets, timelines, and stage requirements
- **Multi-Party Authorization**: Assigns distinct roles to contractors, clients, and verifiers with specific permissions
- **Budget Control**: Maintains real-time budget tracking with automated remaining fund calculations
- **Stage Progression**: Enforces sequential completion and verification of construction phases

### Material Tracking
- **Delivery Registration**: Records incoming materials with quantity, pricing, and supplier information
- **Quality Verification**: Enables authorized verifiers to assess and rate material quality on a 10-point scale
- **Inventory Management**: Maintains accurate counts of total, used, and available materials per contract
- **Cost Tracking**: Automatically calculates and records material costs against stage budgets
- **Usage Monitoring**: Prevents over-consumption by validating available inventory before material usage

### Stage Management
- **Stage Definition**: Creates construction phases with allocated budgets and detailed descriptions
- **Completion Workflow**: Requires contractor completion followed by client verification
- **Verifier Assignment**: Records which authorized party verified each completed stage
- **Budget Allocation**: Tracks spending per stage against allocated funds
- **Progress Calculation**: Provides percentage-based completion metrics based on budget utilization

### Payment System
- **Payment Creation**: Generates payment records tied to specific stages and recipients
- **Release Control**: Requires stage verification before payment disbursement
- **Dispute Mechanism**: Allows participants to flag problematic payments before release
- **Budget Validation**: Prevents payments exceeding remaining contract funds
- **Transaction History**: Maintains complete audit trail of all payment activities

## Anti-Fraud Mechanisms

### Verification Requirements
- Stage completion must be marked by contractor before verification
- Only authorized verifiers can approve stage completion
- Payments cannot be released without verified stages
- Material quality must be verified before usage in critical applications

### Authorization Controls
- Role-based access ensures only appropriate parties can execute specific actions
- Client retains ultimate approval authority over payments
- Participant management restricted to contract owners and clients
- Contractors cannot self-verify their own work

### Transparency Features
- All transactions recorded on-chain with timestamps
- Complete material provenance from delivery through usage
- Budget tracking prevents overspending and fund misappropriation
- Immutable records prevent retroactive falsification

## Technical Architecture

### Data Structures

**Construction Contracts**: Stores project metadata, budget information, and completion status

**Construction Stages**: Manages individual project phases with allocation and verification data

**Materials**: Tracks all material deliveries with supplier, cost, and quality information

**Payments**: Records payment requests, releases, and dispute status

**Contract Participants**: Defines roles and permissions for all project stakeholders

**Material Inventory**: Maintains real-time counts of materials by type per contract

### Functions

#### Read-Only Operations
- `get-contract-details`: Retrieves complete contract information
- `get-stage-details`: Fetches specific stage data
- `get-material-details`: Returns material delivery information
- `get-payment-details`: Provides payment record data
- `get-participant-role`: Shows participant permissions
- `get-material-inventory`: Displays current inventory levels
- `calculate-stage-completion-percentage`: Computes stage progress
- `calculate-total-budget-spent`: Shows aggregate spending

#### Public Operations
- `create-construction-contract`: Initiates new construction projects
- `add-construction-stage`: Defines project phases
- `register-material`: Records material deliveries
- `verify-material`: Validates material quality
- `use-material`: Depletes inventory for construction activities
- `complete-stage`: Marks stage as finished
- `verify-stage`: Approves completed stages
- `create-payment`: Generates payment records
- `release-payment`: Disburses approved payments
- `dispute-payment`: Flags problematic payments
- `add-participant`: Onboards new project stakeholders
- `complete-project`: Finalizes entire construction contract

## Usage Scenarios

### Project Initialization
1. Client creates construction contract with contractor principal and budget
2. System automatically assigns roles and permissions
3. Contractor adds construction stages with budget allocations
4. Project begins with stage 0

### Material Procurement
1. Contractor registers material delivery with quantity and unit price
2. System updates inventory and calculates total cost
3. Authorized verifier inspects and rates material quality
4. Stage budget automatically adjusted for material costs

### Stage Execution
1. Contractor uses materials from inventory
2. Upon completion, contractor marks stage as complete
3. Client or authorized verifier inspects work
4. Verification updates contract progress and enables payment release

### Payment Processing
1. Client creates payment record for completed stage
2. System validates stage verification and budget availability
3. Client releases payment after final approval
4. Contract budget automatically decrements

### Project Completion
1. All stages must reach completion and verification
2. Client or contractor initiates project completion
3. System validates all stages completed before finalizing
4. Contract marked inactive and completed

## Security Considerations

- **Principal Validation**: All operations validate sender authorization
- **State Checks**: Functions verify contract and stage status before execution
- **Budget Guards**: Payment releases checked against available funds
- **Completion Requirements**: Stages must be completed before verification
- **Duplicate Prevention**: Stages and participants cannot be added twice
- **Material Availability**: Usage validated against current inventory

## Error Handling

The contract implements comprehensive error codes for all failure scenarios:
- `err-not-found`: Requested entity does not exist
- `err-unauthorized`: Caller lacks required permissions
- `err-already-exists`: Duplicate entry attempted
- `err-invalid-status`: Operation invalid for current state
- `err-insufficient-funds`: Payment exceeds available budget
- `err-stage-not-complete`: Stage prerequisites not met
- `err-invalid-amount`: Numeric value out of valid range
- `err-payment-locked`: Payment already released
- `err-already-verified`: Entity already verified
- `err-material-shortage`: Insufficient inventory
- `err-invalid-stage`: Stage ID exceeds contract definition

## Development

Built using Clarinet for Clarity smart contract development with focus on:
- Clean, readable code structure
- Logical correctness without unnecessary complexity
- Comprehensive validation of all inputs
- Proper error handling for edge cases
- Efficient data storage patterns

## License

This contract is provided as-is for construction industry blockchain applications.
