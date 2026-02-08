A blockchain-based logistics tracking system designed specifically for NGO relief operations, enabling transparent, real-time monitoring of humanitarian aid shipments from origin to destination.

## Overview

The Relief Shipment Tracker provides an immutable, on-chain solution for tracking relief items throughout their journey. Organizations can register, create shipments, add verification checkpoints, and maintain full accountability for humanitarian aid distribution.

## Core Functionality

### Organization Management
- **Register Organizations**: NGOs, logistics providers, and relief agencies can register on-chain
- **Role Assignment**: Admins can assign roles (Shipper, Verifier, Recipient, Admin) to team members
- **Organization Tracking**: Monitor total shipments and successful delivery rates

### Shipment Lifecycle
1. **Creation**: Organizations create shipment records with detailed information
2. **Status Updates**: Real-time tracking as items move through the supply chain
3. **Checkpoint Verification**: Independent verifiers add validation points along the route
4. **Delivery Confirmation**: Final status updates when items reach recipients
5. **Audit Trail**: Complete history of all status changes and verifications

### Key Features
- **Real-time Location Tracking**: Current location updates at every checkpoint
- **Multi-stakeholder Verification**: Independent verification from logistics partners
- **Environmental Monitoring**: Optional temperature tracking for sensitive items
- **Photo Documentation**: Hash-based photo evidence at checkpoints
- **Priority Levels**: Categorize shipments by urgency
- **Value Tracking**: Monitor total estimated value of relief items in transit

## Shipment Status Codes
- `0` - Pending: Shipment created, awaiting dispatch
- `1` - In Transit: Actively moving toward destination
- `2` - At Checkpoint: Stopped for verification
- `3` - Delivered: Successfully reached recipient
- `4` - Cancelled: Shipment terminated
- `5` - Lost: Shipment tracking lost

## Organization Roles
- **Role 0**: None (no privileges)
- **Role 1**: Shipper (can create and update shipments)
- **Role 2**: Verifier (can add checkpoints)
- **Role 3**: Recipient (can view shipments)
- **Role 4**: Admin (full privileges, can assign roles)

## Smart Contract Functions

### Public Functions

#### Organization Functions
- `register-organization`: Register a new NGO or logistics provider
- `assign-role`: Grant permissions to users within an organization

#### Shipment Functions
- `create-shipment`: Create a new relief item shipment record
- `update-shipment-status`: Update location and status of a shipment
- `add-checkpoint`: Add a verification checkpoint with optional photo and temperature data
- `cancel-shipment`: Cancel a shipment with a reason

### Read-Only Functions
- `get-shipment-details`: Retrieve complete shipment information
- `get-organization-details`: View organization profile and statistics
- `get-checkpoint-details`: Access checkpoint verification data
- `get-user-role`: Check user permissions
- `get-shipment-update-history`: View complete audit trail
- `get-shipment-checkpoint`: Retrieve specific checkpoint data
- `get-total-shipments`: Global shipment counter
- `get-total-organizations`: Registered organization count
- `get-active-shipments-count`: Currently in-transit shipments
- `get-total-shipments-value`: Aggregate estimated value of all shipments
- `is-shipment-verified`: Check if shipment has checkpoint verifications

## Data Structure

### Shipment Record
```clarity
{
  shipment-id: uint,
  organization-id: uint,
  item-type: string (100 chars),
  quantity: uint,
  weight-kg: uint,
  origin: string (200 chars),
  destination: string (200 chars),
  current-location: string (200 chars),
  status: uint,
  created-at: uint,
  updated-at: uint,
  creator: principal,
  recipient-address: string (200 chars),
  estimated-value: uint,
  priority-level: uint,
  is-verified: bool,
  verification-count: uint
}
```

### Checkpoint Record
```clarity
{
  checkpoint-id: uint,
  shipment-id: uint,
  location: string (200 chars),
  verified-by: principal,
  timestamp: uint,
  notes: string (500 chars),
  condition-status: string (100 chars),
  temperature-celsius: optional int,
  photo-hash: optional string (64 chars)
}
```

## Usage Examples

### Register an Organization
```clarity
(contract-call? .relief-shipment-tracker register-organization
  "Global Relief Foundation"
  "GRF-2024-001"
  "International NGO"
  "contact@globalrelief.org")
```

### Create a Shipment
```clarity
(contract-call? .relief-shipment-tracker create-shipment
  u0                              ;; organization-id
  "Medical Supplies"              ;; item-type
  u500                            ;; quantity
  u2000                           ;; weight-kg
  "New York Warehouse"            ;; origin
  "Refugee Camp Alpha"            ;; destination
  "Camp Coordinator Office"       ;; recipient-address
  u50000                          ;; estimated-value
  u1)                             ;; priority-level
```

### Add Verification Checkpoint
```clarity
(contract-call? .relief-shipment-tracker add-checkpoint
  u0                              ;; shipment-id
  "Port of Dubai"                 ;; location
  "Inspected all boxes - good condition"  ;; notes
  "Excellent"                     ;; condition-status
  (some 22)                       ;; temperature-celsius
  (some "a3f5b8c9d2e1..."))       ;; photo-hash
```

## Security Features
- **Access Control**: Role-based permissions ensure only authorized users can perform actions
- **Organization Isolation**: Users can only interact with shipments from their own organization
- **Immutable History**: All updates are permanently recorded on-chain
- **Verification Requirements**: Minimum role requirements for sensitive operations
- **Closed Shipment Protection**: Delivered or cancelled shipments cannot be modified

## Development

### Prerequisites
- Clarinet CLI installed
- Clarity language understanding

### Testing
```bash
clarinet check
clarinet test
```

### Project Structure
```
ngo-logistics-tracker/
├── contracts/
│   └── relief-shipment-tracker.clar
├── tests/
│   └── relief-shipment-tracker.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Use Cases

1. **Emergency Relief**: Track food, water, and medical supplies to disaster zones
2. **Refugee Assistance**: Monitor aid distribution to refugee camps
3. **Medical Supply Chains**: Ensure temperature-sensitive medicines maintain cold chain
4. **Infrastructure Materials**: Track building supplies for reconstruction projects
5. **Educational Resources**: Monitor delivery of books and equipment to schools
6. **Donor Transparency**: Provide donors with real-time visibility of their contributions

## Benefits

- **Transparency**: All stakeholders can verify shipment progress
- **Accountability**: Clear responsibility trail for every shipment
- **Efficiency**: Reduce delays through real-time visibility
- **Trust**: Build confidence with donors and beneficiaries
- **Compliance**: Meet reporting requirements with immutable records
- **Fraud Prevention**: Blockchain verification prevents falsification

## Future Enhancements

- Multi-organization shipment collaboration
- Smart contract integration with payment releases upon delivery
- GPS coordinate tracking
- IoT sensor integration for real-time environmental monitoring
- Mobile app integration for field verification
- Analytics dashboard for performance metrics

## License

Open source - available for humanitarian organizations worldwide.

## Contact

For deployment assistance or customization inquiries, reach out to your blockchain development team.

---

Built with Clarity on Stacks blockchain for transparent humanitarian logistics.
