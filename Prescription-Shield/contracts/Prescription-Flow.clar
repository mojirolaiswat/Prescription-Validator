;; Automated Prescription Verification Smart Contract
;; This contract manages prescription validation and fraud prevention in pharmacies

;; Error constants
(define-constant ERR-UNAUTHORIZED-ACCESS (err u1001))
(define-constant ERR-PRESCRIPTION-NOT-FOUND (err u1002))
(define-constant ERR-PRESCRIPTION-EXPIRED (err u1003))
(define-constant ERR-PRESCRIPTION-ALREADY-FILLED (err u1004))
(define-constant ERR-INVALID-DOCTOR (err u1005))
(define-constant ERR-INVALID-PHARMACY (err u1006))
(define-constant ERR-INSUFFICIENT-REFILLS (err u1007))
(define-constant ERR-INVALID-PATIENT (err u1008))
(define-constant ERR-PRESCRIPTION-ALREADY-EXISTS (err u1009))
(define-constant ERR-INVALID-DOSAGE (err u1010))
(define-constant ERR-INVALID-QUANTITY (err u1011))
(define-constant ERR-DOCTOR-NOT-REGISTERED (err u1012))
(define-constant ERR-PHARMACY-NOT-REGISTERED (err u1013))
(define-constant ERR-PATIENT-NOT-REGISTERED (err u1014))
(define-constant ERR-INVALID-MEDICATION (err u1015))
(define-constant ERR-PRESCRIPTION-SUSPENDED (err u1016))
(define-constant ERR-INVALID-INPUT (err u1017))

;; Contract owner and admin roles
(define-data-var contract-owner principal tx-sender)
(define-data-var admin-address principal tx-sender)

;; Data structures for prescription management
(define-map prescriptions
  { prescription-id: uint }
  {
    doctor-id: principal,
    patient-id: principal,
    medication: (string-ascii 100),
    dosage: (string-ascii 50),
    quantity: uint,
    refills-remaining: uint,
    issue-date: uint,
    expiry-date: uint,
    is-filled: bool,
    pharmacy-filled: (optional principal),
    fill-date: (optional uint),
    is-active: bool,
    special-instructions: (string-ascii 200)
  }
)

;; Doctor registration and verification
(define-map registered-doctors
  { doctor-id: principal }
  {
    name: (string-ascii 100),
    license-number: (string-ascii 50),
    specialization: (string-ascii 100),
    is-active: bool,
    registration-date: uint
  }
)

;; Pharmacy registration and verification
(define-map registered-pharmacies
  { pharmacy-id: principal }
  {
    name: (string-ascii 100),
    license-number: (string-ascii 50),
    address: (string-ascii 200),
    is-active: bool,
    registration-date: uint
  }
)

;; Patient registration
(define-map registered-patients
  { patient-id: principal }
  {
    name: (string-ascii 100),
    date-of-birth: uint,
    insurance-id: (string-ascii 50),
    allergies: (string-ascii 200),
    is-active: bool,
    registration-date: uint
  }
)

;; Approved medications list
(define-map approved-medications
  { medication-name: (string-ascii 100) }
  {
    generic-name: (string-ascii 100),
    drug-class: (string-ascii 50),
    requires-special-auth: bool,
    max-daily-dosage: uint,
    is-controlled: bool
  }
)

;; Prescription filling history for audit trail
(define-map prescription-history
  { prescription-id: uint, fill-sequence: uint }
  {
    pharmacy-id: principal,
    fill-date: uint,
    quantity-filled: uint,
    pharmacist-id: principal,
    notes: (string-ascii 200)
  }
)

;; Fraud detection flags
(define-map fraud-flags
  { flag-id: uint }
  {
    prescription-id: uint,
    flag-type: (string-ascii 50),
    description: (string-ascii 200),
    flagged-by: principal,
    flag-date: uint,
    is-resolved: bool
  }
)

;; Counter for unique IDs
(define-data-var next-prescription-id uint u1)
(define-data-var next-flag-id uint u1)
(define-data-var next-fill-sequence uint u1)

;; Input validation helper functions
(define-private (is-valid-string (input (string-ascii 100)))
  (> (len input) u0)
)

(define-private (is-valid-string-50 (input (string-ascii 50)))
  (> (len input) u0)
)

(define-private (is-valid-string-200 (input (string-ascii 200)))
  (> (len input) u0)
)

(define-private (is-valid-principal (input principal))
  (not (is-eq input 'SP000000000000000000002Q6VF78))
)

(define-private (is-valid-uint (input uint))
  (> input u0)
)

;; Authorization helper functions
(define-private (is-contract-owner)
  (is-eq tx-sender (var-get contract-owner))
)

(define-private (is-admin)
  (or (is-contract-owner) (is-eq tx-sender (var-get admin-address)))
)

(define-private (is-registered-doctor (doctor principal))
  (match (map-get? registered-doctors { doctor-id: doctor })
    doctor-data (get is-active doctor-data)
    false
  )
)

(define-private (is-registered-pharmacy (pharmacy principal))
  (match (map-get? registered-pharmacies { pharmacy-id: pharmacy })
    pharmacy-data (get is-active pharmacy-data)
    false
  )
)

(define-private (is-registered-patient (patient principal))
  (match (map-get? registered-patients { patient-id: patient })
    patient-data (get is-active patient-data)
    false
  )
)

(define-private (is-medication-approved (medication (string-ascii 100)))
  (is-some (map-get? approved-medications { medication-name: medication }))
)

;; Validation helper functions
(define-private (is-prescription-valid (prescription-id uint))
  (match (map-get? prescriptions { prescription-id: prescription-id })
    prescription-data
      (and
        (get is-active prescription-data)
        (< block-height (get expiry-date prescription-data))
        (> (get refills-remaining prescription-data) u0)
      )
    false
  )
)

(define-private (is-prescription-expired (prescription-id uint))
  (match (map-get? prescriptions { prescription-id: prescription-id })
    prescription-data (>= block-height (get expiry-date prescription-data))
    true
  )
)

;; Doctor registration functions
(define-public (register-doctor 
  (doctor-id principal)
  (name (string-ascii 100))
  (license-number (string-ascii 50))
  (specialization (string-ascii 100))
)
  (begin
    (asserts! (is-admin) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-principal doctor-id) ERR-INVALID-INPUT)
    (asserts! (is-valid-string name) ERR-INVALID-INPUT)
    (asserts! (is-valid-string-50 license-number) ERR-INVALID-INPUT)
    (asserts! (is-valid-string specialization) ERR-INVALID-INPUT)
    (asserts! (is-none (map-get? registered-doctors { doctor-id: doctor-id })) ERR-PRESCRIPTION-ALREADY-EXISTS)
    (ok (map-set registered-doctors
      { doctor-id: doctor-id }
      {
        name: name,
        license-number: license-number,
        specialization: specialization,
        is-active: true,
        registration-date: block-height
      }
    ))
  )
)

(define-public (deactivate-doctor (doctor-id principal))
  (begin
    (asserts! (is-admin) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-principal doctor-id) ERR-INVALID-INPUT)
    (match (map-get? registered-doctors { doctor-id: doctor-id })
      doctor-data
        (ok (map-set registered-doctors
          { doctor-id: doctor-id }
          (merge doctor-data { is-active: false })
        ))
      ERR-INVALID-DOCTOR
    )
  )
)

;; Pharmacy registration functions
(define-public (register-pharmacy
  (pharmacy-id principal)
  (name (string-ascii 100))
  (license-number (string-ascii 50))
  (address (string-ascii 200))
)
  (begin
    (asserts! (is-admin) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-principal pharmacy-id) ERR-INVALID-INPUT)
    (asserts! (is-valid-string name) ERR-INVALID-INPUT)
    (asserts! (is-valid-string-50 license-number) ERR-INVALID-INPUT)
    (asserts! (is-valid-string-200 address) ERR-INVALID-INPUT)
    (asserts! (is-none (map-get? registered-pharmacies { pharmacy-id: pharmacy-id })) ERR-PRESCRIPTION-ALREADY-EXISTS)
    (ok (map-set registered-pharmacies
      { pharmacy-id: pharmacy-id }
      {
        name: name,
        license-number: license-number,
        address: address,
        is-active: true,
        registration-date: block-height
      }
    ))
  )
)

(define-public (deactivate-pharmacy (pharmacy-id principal))
  (begin
    (asserts! (is-admin) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-principal pharmacy-id) ERR-INVALID-INPUT)
    (match (map-get? registered-pharmacies { pharmacy-id: pharmacy-id })
      pharmacy-data
        (ok (map-set registered-pharmacies
          { pharmacy-id: pharmacy-id }
          (merge pharmacy-data { is-active: false })
        ))
      ERR-INVALID-PHARMACY
    )
  )
)

;; Patient registration functions
(define-public (register-patient
  (patient-id principal)
  (name (string-ascii 100))
  (date-of-birth uint)
  (insurance-id (string-ascii 50))
  (allergies (string-ascii 200))
)
  (begin
    (asserts! (is-admin) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-principal patient-id) ERR-INVALID-INPUT)
    (asserts! (is-valid-string name) ERR-INVALID-INPUT)
    (asserts! (is-valid-uint date-of-birth) ERR-INVALID-INPUT)
    (asserts! (is-valid-string-50 insurance-id) ERR-INVALID-INPUT)
    (asserts! (is-valid-string-200 allergies) ERR-INVALID-INPUT)
    (asserts! (is-none (map-get? registered-patients { patient-id: patient-id })) ERR-PRESCRIPTION-ALREADY-EXISTS)
    (ok (map-set registered-patients
      { patient-id: patient-id }
      {
        name: name,
        date-of-birth: date-of-birth,
        insurance-id: insurance-id,
        allergies: allergies,
        is-active: true,
        registration-date: block-height
      }
    ))
  )
)

;; Medication approval functions
(define-public (add-approved-medication
  (medication-name (string-ascii 100))
  (generic-name (string-ascii 100))
  (drug-class (string-ascii 50))
  (requires-special-auth bool)
  (max-daily-dosage uint)
  (is-controlled bool)
)
  (begin
    (asserts! (is-admin) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-string medication-name) ERR-INVALID-INPUT)
    (asserts! (is-valid-string generic-name) ERR-INVALID-INPUT)
    (asserts! (is-valid-string-50 drug-class) ERR-INVALID-INPUT)
    (asserts! (is-valid-uint max-daily-dosage) ERR-INVALID-INPUT)
    (ok (map-set approved-medications
      { medication-name: medication-name }
      {
        generic-name: generic-name,
        drug-class: drug-class,
        requires-special-auth: requires-special-auth,
        max-daily-dosage: max-daily-dosage,
        is-controlled: is-controlled
      }
    ))
  )
)

;; Core prescription creation function
(define-public (create-prescription
  (patient-id principal)
  (medication (string-ascii 100))
  (dosage (string-ascii 50))
  (quantity uint)
  (refills uint)
  (expiry-days uint)
  (special-instructions (string-ascii 200))
)
  (let
    (
      (prescription-id (var-get next-prescription-id))
      (expiry-date (+ block-height expiry-days))
    )
    (begin
      (asserts! (is-registered-doctor tx-sender) ERR-DOCTOR-NOT-REGISTERED)
      (asserts! (is-valid-principal patient-id) ERR-INVALID-INPUT)
      (asserts! (is-registered-patient patient-id) ERR-PATIENT-NOT-REGISTERED)
      (asserts! (is-valid-string medication) ERR-INVALID-INPUT)
      (asserts! (is-medication-approved medication) ERR-INVALID-MEDICATION)
      (asserts! (is-valid-string-50 dosage) ERR-INVALID-INPUT)
      (asserts! (is-valid-uint quantity) ERR-INVALID-QUANTITY)
      (asserts! (>= refills u0) ERR-INVALID-INPUT)
      (asserts! (is-valid-uint expiry-days) ERR-PRESCRIPTION-EXPIRED)
      (asserts! (is-valid-string-200 special-instructions) ERR-INVALID-INPUT)
      
      (map-set prescriptions
        { prescription-id: prescription-id }
        {
          doctor-id: tx-sender,
          patient-id: patient-id,
          medication: medication,
          dosage: dosage,
          quantity: quantity,
          refills-remaining: refills,
          issue-date: block-height,
          expiry-date: expiry-date,
          is-filled: false,
          pharmacy-filled: none,
          fill-date: none,
          is-active: true,
          special-instructions: special-instructions
        }
      )
      
      (var-set next-prescription-id (+ prescription-id u1))
      (ok prescription-id)
    )
  )
)

;; Prescription verification function
(define-read-only (verify-prescription (prescription-id uint))
  (begin
    (asserts! (is-valid-uint prescription-id) ERR-INVALID-INPUT)
    (match (map-get? prescriptions { prescription-id: prescription-id })
      prescription-data
        (ok {
          is-valid: (is-prescription-valid prescription-id),
          is-expired: (is-prescription-expired prescription-id),
          refills-remaining: (get refills-remaining prescription-data),
          doctor-verified: (is-registered-doctor (get doctor-id prescription-data)),
          patient-verified: (is-registered-patient (get patient-id prescription-data)),
          medication-approved: (is-medication-approved (get medication prescription-data))
        })
      ERR-PRESCRIPTION-NOT-FOUND
    )
  )
)

;; Prescription filling function
(define-public (fill-prescription 
  (prescription-id uint)
  (pharmacist-id principal)
  (fill-quantity uint)
  (notes (string-ascii 200))
)
  (let
    (
      (fill-seq (var-get next-fill-sequence))
    )
    (begin
      (asserts! (is-valid-uint prescription-id) ERR-INVALID-INPUT)
      (asserts! (is-valid-principal pharmacist-id) ERR-INVALID-INPUT)
      (asserts! (is-valid-uint fill-quantity) ERR-INVALID-INPUT)
      (asserts! (is-valid-string-200 notes) ERR-INVALID-INPUT)
      (match (map-get? prescriptions { prescription-id: prescription-id })
        prescription-data
          (begin
            (asserts! (is-registered-pharmacy tx-sender) ERR-PHARMACY-NOT-REGISTERED)
            (asserts! (get is-active prescription-data) ERR-PRESCRIPTION-SUSPENDED)
            (asserts! (< block-height (get expiry-date prescription-data)) ERR-PRESCRIPTION-EXPIRED)
            (asserts! (> (get refills-remaining prescription-data) u0) ERR-INSUFFICIENT-REFILLS)
            (asserts! (<= fill-quantity (get quantity prescription-data)) ERR-INVALID-QUANTITY)
            
            ;; Update prescription record
            (map-set prescriptions
              { prescription-id: prescription-id }
              (merge prescription-data {
                is-filled: true,
                pharmacy-filled: (some tx-sender),
                fill-date: (some block-height),
                refills-remaining: (- (get refills-remaining prescription-data) u1)
              })
            )
            
            ;; Record fill history
            (map-set prescription-history
              { prescription-id: prescription-id, fill-sequence: fill-seq }
              {
                pharmacy-id: tx-sender,
                fill-date: block-height,
                quantity-filled: fill-quantity,
                pharmacist-id: pharmacist-id,
                notes: notes
              }
            )
            
            (var-set next-fill-sequence (+ fill-seq u1))
            (ok fill-seq)
          )
        ERR-PRESCRIPTION-NOT-FOUND
      )
    )
  )
)

;; Fraud detection and flagging
(define-public (flag-prescription
  (prescription-id uint)
  (flag-type (string-ascii 50))
  (description (string-ascii 200))
)
  (let
    (
      (flag-id (var-get next-flag-id))
    )
    (begin
      (asserts! (or (is-registered-pharmacy tx-sender) (is-admin)) ERR-UNAUTHORIZED-ACCESS)
      (asserts! (is-valid-uint prescription-id) ERR-INVALID-INPUT)
      (asserts! (is-valid-string-50 flag-type) ERR-INVALID-INPUT)
      (asserts! (is-valid-string-200 description) ERR-INVALID-INPUT)
      (asserts! (is-some (map-get? prescriptions { prescription-id: prescription-id })) ERR-PRESCRIPTION-NOT-FOUND)
      
      (map-set fraud-flags
        { flag-id: flag-id }
        {
          prescription-id: prescription-id,
          flag-type: flag-type,
          description: description,
          flagged-by: tx-sender,
          flag-date: block-height,
          is-resolved: false
        }
      )
      
      (var-set next-flag-id (+ flag-id u1))
      (ok flag-id)
    )
  )
)

;; Resolve fraud flag
(define-public (resolve-fraud-flag (flag-id uint))
  (begin
    (asserts! (is-admin) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-uint flag-id) ERR-INVALID-INPUT)
    (match (map-get? fraud-flags { flag-id: flag-id })
      flag-data
        (ok (map-set fraud-flags
          { flag-id: flag-id }
          (merge flag-data { is-resolved: true })
        ))
      ERR-PRESCRIPTION-NOT-FOUND
    )
  )
)

;; Cancel/suspend prescription
(define-public (suspend-prescription (prescription-id uint))
  (begin
    (asserts! (is-valid-uint prescription-id) ERR-INVALID-INPUT)
    (match (map-get? prescriptions { prescription-id: prescription-id })
      prescription-data
        (begin
          (asserts! (or (is-eq tx-sender (get doctor-id prescription-data)) (is-admin)) ERR-UNAUTHORIZED-ACCESS)
          (ok (map-set prescriptions
            { prescription-id: prescription-id }
            (merge prescription-data { is-active: false })
          ))
        )
      ERR-PRESCRIPTION-NOT-FOUND
    )
  )
)

;; Query functions for prescription details
(define-read-only (get-prescription-details (prescription-id uint))
  (begin
    (asserts! (is-valid-uint prescription-id) ERR-INVALID-INPUT)
    (ok (map-get? prescriptions { prescription-id: prescription-id }))
  )
)

(define-read-only (get-doctor-info (doctor-id principal))
  (begin
    (asserts! (is-valid-principal doctor-id) ERR-INVALID-INPUT)
    (ok (map-get? registered-doctors { doctor-id: doctor-id }))
  )
)

(define-read-only (get-pharmacy-info (pharmacy-id principal))
  (begin
    (asserts! (is-valid-principal pharmacy-id) ERR-INVALID-INPUT)
    (ok (map-get? registered-pharmacies { pharmacy-id: pharmacy-id }))
  )
)

(define-read-only (get-patient-info (patient-id principal))
  (begin
    (asserts! (is-valid-principal patient-id) ERR-INVALID-INPUT)
    (ok (map-get? registered-patients { patient-id: patient-id }))
  )
)

(define-read-only (get-prescription-history (prescription-id uint) (fill-sequence uint))
  (begin
    (asserts! (is-valid-uint prescription-id) ERR-INVALID-INPUT)
    (asserts! (is-valid-uint fill-sequence) ERR-INVALID-INPUT)
    (ok (map-get? prescription-history { prescription-id: prescription-id, fill-sequence: fill-sequence }))
  )
)

(define-read-only (get-fraud-flag (flag-id uint))
  (begin
    (asserts! (is-valid-uint flag-id) ERR-INVALID-INPUT)
    (ok (map-get? fraud-flags { flag-id: flag-id }))
  )
)

(define-read-only (get-medication-info (medication-name (string-ascii 100)))
  (begin
    (asserts! (is-valid-string medication-name) ERR-INVALID-INPUT)
    (ok (map-get? approved-medications { medication-name: medication-name }))
  )
)

;; Administrative functions
(define-public (update-admin (new-admin principal))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-principal new-admin) ERR-INVALID-INPUT)
    (ok (var-set admin-address new-admin))
  )
)

(define-read-only (get-contract-info)
  (ok {
    contract-owner: (var-get contract-owner),
    admin-address: (var-get admin-address),
    next-prescription-id: (var-get next-prescription-id),
    next-flag-id: (var-get next-flag-id),
    next-fill-sequence: (var-get next-fill-sequence)
  })
)