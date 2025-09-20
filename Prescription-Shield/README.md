# Automated Prescription Verification Smart Contract

## Overview

This smart contract provides a comprehensive solution for managing prescription validation and fraud prevention in pharmacies. Built on the Stacks blockchain using Clarity, it enables secure, transparent, and tamper-proof prescription management with built-in fraud detection mechanisms.

## Features

### Core Functionality
- **Prescription Creation**: Doctors can create digital prescriptions with detailed medication information
- **Prescription Verification**: Real-time validation of prescription authenticity and status
- **Prescription Filling**: Secure pharmacy-based prescription fulfillment tracking
- **Fraud Detection**: Built-in flagging system for suspicious prescription activities
- **Audit Trail**: Complete history of prescription fills and modifications

### Entity Management
- **Doctor Registration**: Verified healthcare provider registration with license validation
- **Pharmacy Registration**: Licensed pharmacy enrollment and management
- **Patient Registration**: Secure patient profile management with medical history
- **Medication Approval**: Controlled list of approved medications with dosage limits

### Security Features
- **Role-Based Access Control**: Different permission levels for admins, doctors, and pharmacies
- **Prescription Expiration**: Automatic expiration handling based on issue date
- **Refill Management**: Controlled refill tracking to prevent abuse
- **Suspension Capability**: Emergency prescription deactivation

## Contract Structure

### Data Maps
- `prescriptions`: Core prescription data storage
- `registered-doctors`: Verified healthcare provider registry
- `registered-pharmacies`: Licensed pharmacy registry  
- `registered-patients`: Patient profile database
- `approved-medications`: Controlled medication list
- `prescription-history`: Complete fill history audit trail
- `fraud-flags`: Suspicious activity tracking

### Error Codes
- `u1001`: Unauthorized access
- `u1002`: Prescription not found
- `u1003`: Prescription expired
- `u1004`: Prescription already filled
- `u1005`: Invalid doctor
- `u1006`: Invalid pharmacy
- `u1007`: Insufficient refills
- `u1008`: Invalid patient
- `u1009`: Prescription already exists
- `u1010`: Invalid dosage
- `u1011`: Invalid quantity
- `u1012`: Doctor not registered
- `u1013`: Pharmacy not registered
- `u1014`: Patient not registered
- `u1015`: Invalid medication
- `u1016`: Prescription suspended

## Public Functions

### Registration Functions

#### `register-doctor`
```clarity
(register-doctor doctor-id name license-number specialization)
```
Registers a new healthcare provider in the system.

**Parameters:**
- `doctor-id`: Principal address of the doctor
- `name`: Doctor's full name (max 100 characters)
- `license-number`: Medical license number (max 50 characters)
- `specialization`: Medical specialization (max 100 characters)

**Access:** Admin only

#### `register-pharmacy`
```clarity
(register-pharmacy pharmacy-id name license-number address)
```
Registers a new pharmacy in the system.

**Parameters:**
- `pharmacy-id`: Principal address of the pharmacy
- `name`: Pharmacy name (max 100 characters)
- `license-number`: Pharmacy license number (max 50 characters)
- `address`: Physical address (max 200 characters)

**Access:** Admin only

#### `register-patient`
```clarity
(register-patient patient-id name date-of-birth insurance-id allergies)
```
Registers a new patient in the system.

**Parameters:**
- `patient-id`: Principal address of the patient
- `name`: Patient's full name (max 100 characters)
- `date-of-birth`: Birth date as block height
- `insurance-id`: Insurance identifier (max 50 characters)
- `allergies`: Known allergies (max 200 characters)

**Access:** Admin only

### Prescription Management

#### `create-prescription`
```clarity
(create-prescription patient-id medication dosage quantity refills expiry-days special-instructions)
```
Creates a new prescription.

**Parameters:**
- `patient-id`: Principal address of the patient
- `medication`: Medication name (max 100 characters)
- `dosage`: Dosage instructions (max 50 characters)
- `quantity`: Number of units to dispense
- `refills`: Number of allowed refills
- `expiry-days`: Days until prescription expires
- `special-instructions`: Additional instructions (max 200 characters)

**Access:** Registered doctors only

**Returns:** Unique prescription ID

#### `fill-prescription`
```clarity
(fill-prescription prescription-id pharmacist-id fill-quantity notes)
```
Records a prescription fill at a pharmacy.

**Parameters:**
- `prescription-id`: Unique prescription identifier
- `pharmacist-id`: Principal address of the dispensing pharmacist
- `fill-quantity`: Actual quantity dispensed
- `notes`: Fill notes (max 200 characters)

**Access:** Registered pharmacies only

**Returns:** Fill sequence number

### Fraud Detection

#### `flag-prescription`
```clarity
(flag-prescription prescription-id flag-type description)
```
Flags a prescription for suspicious activity.

**Parameters:**
- `prescription-id`: Prescription to flag
- `flag-type`: Type of suspicious activity (max 50 characters)
- `description`: Detailed description of concern (max 200 characters)

**Access:** Registered pharmacies and admins

**Returns:** Flag ID

### Administrative Functions

#### `suspend-prescription`
```clarity
(suspend-prescription prescription-id)
```
Suspends an active prescription.

**Access:** Prescribing doctor or admin

#### `resolve-fraud-flag`
```clarity
(resolve-fraud-flag flag-id)
```
Marks a fraud flag as resolved.

**Access:** Admin only

## Read-Only Functions

### Verification Functions

#### `verify-prescription`
```clarity
(verify-prescription prescription-id)
```
Comprehensive prescription validation check.

**Returns:**
- `is-valid`: Overall prescription validity
- `is-expired`: Expiration status
- `refills-remaining`: Number of refills left
- `doctor-verified`: Doctor registration status
- `patient-verified`: Patient registration status
- `medication-approved`: Medication approval status

### Query Functions

- `get-prescription-details`: Retrieve complete prescription information
- `get-doctor-info`: Get registered doctor details
- `get-pharmacy-info`: Get registered pharmacy details
- `get-patient-info`: Get registered patient details
- `get-prescription-history`: Get fill history for a prescription
- `get-fraud-flag`: Get fraud flag details
- `get-medication-info`: Get approved medication information
- `get-contract-info`: Get contract configuration and counters

## Usage Examples

### Creating a Prescription
```clarity
;; Doctor creates prescription for patient
(contract-call? .prescription-contract create-prescription
  'SP1PATIENT123
  "Amoxicillin"
  "500mg twice daily"
  u20
  u2
  u30
  "Take with food")
```

### Filling a Prescription
```clarity
;; Pharmacy fills prescription
(contract-call? .prescription-contract fill-prescription
  u1
  'SP1PHARMACIST456
  u20
  "Patient counseled on usage")
```

### Verifying a Prescription
```clarity
;; Check prescription validity
(contract-call? .prescription-contract verify-prescription u1)
```

## Security Considerations

### Access Control
- All registration functions require admin privileges
- Prescription creation limited to registered doctors
- Prescription filling limited to registered pharmacies
- Fraud flagging available to pharmacies and admins

### Data Integrity
- Immutable prescription records once created
- Complete audit trail for all prescription fills
- Automatic expiration enforcement
- Refill count validation

### Fraud Prevention
- Real-time prescription verification
- Suspicious activity flagging system
- Multi-party validation requirements
- Emergency suspension capabilities

## Deployment Requirements

### Prerequisites
- Stacks blockchain node access
- Clarity smart contract deployment tools
- Administrative wallet for initial setup

### Initial Setup
1. Deploy contract with admin credentials
2. Register initial doctors, pharmacies, and patients
3. Populate approved medications list
4. Configure access permissions

### Ongoing Maintenance
- Regular monitoring of fraud flags
- Periodic review of registered entities
- Medication list updates
- System performance monitoring

## Integration Guidelines

### Frontend Integration
- Use read-only functions for prescription verification
- Implement proper error handling for all contract calls
- Cache frequently accessed data for performance
- Implement real-time status updates

### API Considerations
- Batch registration calls for efficiency
- Implement retry logic for blockchain interactions
- Use event monitoring for state changes
- Maintain local caching for quick lookups

## Compliance Notes

This smart contract framework supports compliance with healthcare regulations by providing:
- Complete prescription audit trails
- Secure patient data handling
- Fraud detection and reporting
- Access control and authorization
- Immutable record keeping