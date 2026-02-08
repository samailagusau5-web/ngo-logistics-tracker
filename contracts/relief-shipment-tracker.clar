;; title: relief-shipment-tracker
;; version: 1.0.0
;; summary: On-chain logistics tracking system for NGO relief operations
;; description: Tracks relief shipments from origin to destination with real-time status updates,
;; verification checkpoints, and stakeholder accountability for humanitarian aid distribution

;; ============================================
;; CONSTANTS AND ERROR CODES
;; ============================================

(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_SHIPMENT_NOT_FOUND (err u101))
(define-constant ERR_INVALID_STATUS (err u102))
(define-constant ERR_ALREADY_EXISTS (err u103))
(define-constant ERR_INVALID_PARAMS (err u104))
(define-constant ERR_NOT_VERIFIED (err u105))
(define-constant ERR_SHIPMENT_CLOSED (err u106))
(define-constant ERR_ORGANIZATION_NOT_FOUND (err u107))
(define-constant ERR_INSUFFICIENT_PRIVILEGES (err u108))
(define-constant ERR_INVALID_QUANTITY (err u109))
(define-constant ERR_CHECKPOINT_NOT_FOUND (err u110))

;; Shipment status codes
(define-constant STATUS_PENDING u0)
(define-constant STATUS_IN_TRANSIT u1)
(define-constant STATUS_AT_CHECKPOINT u2)
(define-constant STATUS_DELIVERED u3)
(define-constant STATUS_CANCELLED u4)
(define-constant STATUS_LOST u5)

;; Organization roles
(define-constant ROLE_NONE u0)
(define-constant ROLE_SHIPPER u1)
(define-constant ROLE_VERIFIER u2)
(define-constant ROLE_RECIPIENT u3)
(define-constant ROLE_ADMIN u4)

;; ============================================
;; DATA VARIABLES
;; ============================================

(define-data-var shipment-counter uint u0)
(define-data-var organization-counter uint u0)
(define-data-var checkpoint-counter uint u0)
(define-data-var total-shipments-value uint u0)
(define-data-var active-shipments uint u0)

;; ============================================
;; DATA MAPS
;; ============================================

;; Core shipment data structure
(define-map shipments
  uint
  {
    shipment-id: uint,
    organization-id: uint,
    item-type: (string-ascii 100),
    quantity: uint,
    weight-kg: uint,
    origin: (string-ascii 200),
    destination: (string-ascii 200),
    current-location: (string-ascii 200),
    status: uint,
    created-at: uint,
    updated-at: uint,
    creator: principal,
    recipient-address: (string-ascii 200),
    estimated-value: uint,
    priority-level: uint,
    is-verified: bool,
    verification-count: uint
  }
)

;; Registered organizations (NGOs, logistics providers, etc.)
(define-map organizations
  uint
  {
    org-id: uint,
    name: (string-ascii 100),
    registration-number: (string-ascii 50),
    org-type: (string-ascii 50),
    contact-info: (string-ascii 200),
    registered-by: principal,
    is-active: bool,
    total-shipments: uint,
    successful-deliveries: uint,
    created-at: uint
  }
)

;; Track checkpoint verifications along shipment route
(define-map checkpoints
  uint
  {
    checkpoint-id: uint,
    shipment-id: uint,
    location: (string-ascii 200),
    verified-by: principal,
    timestamp: uint,
    notes: (string-ascii 500),
    condition-status: (string-ascii 100),
    temperature-celsius: (optional int),
    photo-hash: (optional (string-ascii 64))
  }
)

;; Map users to their organization roles
(define-map user-roles
  principal
  {
    organization-id: uint,
    role: uint,
    assigned-at: uint,
    is-active: bool
  }
)

;; Shipment history for audit trail
(define-map shipment-updates
  { shipment-id: uint, update-index: uint }
  {
    previous-status: uint,
    new-status: uint,
    previous-location: (string-ascii 200),
    new-location: (string-ascii 200),
    updated-by: principal,
    timestamp: uint,
    notes: (string-ascii 300)
  }
)

;; Track update counts per shipment
(define-map shipment-update-counts
  uint
  uint
)

;; Map shipments to checkpoints
(define-map shipment-checkpoint-list
  { shipment-id: uint, checkpoint-index: uint }
  uint
)

;; Track checkpoint counts per shipment
(define-map shipment-checkpoint-counts
  uint
  uint
)

;; ============================================
;; PRIVATE HELPER FUNCTIONS
;; ============================================

(define-private (is-valid-status (status uint))
  (or
    (is-eq status STATUS_PENDING)
    (is-eq status STATUS_IN_TRANSIT)
    (is-eq status STATUS_AT_CHECKPOINT)
    (is-eq status STATUS_DELIVERED)
    (is-eq status STATUS_CANCELLED)
    (is-eq status STATUS_LOST)
  )
)

(define-private (increment-shipment-counter)
  (let ((current (var-get shipment-counter)))
    (var-set shipment-counter (+ current u1))
    current
  )
)

(define-private (increment-organization-counter)
  (let ((current (var-get organization-counter)))
    (var-set organization-counter (+ current u1))
    current
  )
)

(define-private (increment-checkpoint-counter)
  (let ((current (var-get checkpoint-counter)))
    (var-set checkpoint-counter (+ current u1))
    current
  )
)

;; ============================================
;; PUBLIC FUNCTIONS - ORGANIZATION MANAGEMENT
;; ============================================

(define-public (register-organization
  (name (string-ascii 100))
  (registration-number (string-ascii 50))
  (org-type (string-ascii 50))
  (contact-info (string-ascii 200)))
  (let
    (
      (new-org-id (increment-organization-counter))
    )
    (asserts! (> (len name) u0) ERR_INVALID_PARAMS)
    (asserts! (> (len registration-number) u0) ERR_INVALID_PARAMS)
    
    (map-set organizations
      new-org-id
      {
        org-id: new-org-id,
        name: name,
        registration-number: registration-number,
        org-type: org-type,
        contact-info: contact-info,
        registered-by: tx-sender,
        is-active: true,
        total-shipments: u0,
        successful-deliveries: u0,
        created-at: stacks-block-height
      }
    )
    
    (map-set user-roles
      tx-sender
      {
        organization-id: new-org-id,
        role: ROLE_ADMIN,
        assigned-at: stacks-block-height,
        is-active: true
      }
    )
    
    (ok new-org-id)
  )
)

(define-public (assign-role
  (user principal)
  (organization-id uint)
  (role uint))
  (let
    (
      (caller-role-data (unwrap! (map-get? user-roles tx-sender) ERR_UNAUTHORIZED))
      (org-data (unwrap! (map-get? organizations organization-id) ERR_ORGANIZATION_NOT_FOUND))
    )
    (asserts! (is-eq (get role caller-role-data) ROLE_ADMIN) ERR_INSUFFICIENT_PRIVILEGES)
    (asserts! (is-eq (get organization-id caller-role-data) organization-id) ERR_UNAUTHORIZED)
    (asserts! (get is-active org-data) ERR_INVALID_PARAMS)
    (asserts! (<= role ROLE_ADMIN) ERR_INVALID_PARAMS)
    
    (map-set user-roles
      user
      {
        organization-id: organization-id,
        role: role,
        assigned-at: stacks-block-height,
        is-active: true
      }
    )
    (ok true)
  )
)

;; ============================================
;; PUBLIC FUNCTIONS - SHIPMENT MANAGEMENT
;; ============================================

(define-public (create-shipment
  (organization-id uint)
  (item-type (string-ascii 100))
  (quantity uint)
  (weight-kg uint)
  (origin (string-ascii 200))
  (destination (string-ascii 200))
  (recipient-address (string-ascii 200))
  (estimated-value uint)
  (priority-level uint))
  (let
    (
      (new-shipment-id (increment-shipment-counter))
      (user-role-data (unwrap! (map-get? user-roles tx-sender) ERR_UNAUTHORIZED))
      (org-data (unwrap! (map-get? organizations organization-id) ERR_ORGANIZATION_NOT_FOUND))
    )
    (asserts! (is-eq (get organization-id user-role-data) organization-id) ERR_UNAUTHORIZED)
    (asserts! (get is-active user-role-data) ERR_UNAUTHORIZED)
    (asserts! (get is-active org-data) ERR_INVALID_PARAMS)
    (asserts! (> quantity u0) ERR_INVALID_QUANTITY)
    (asserts! (> (len item-type) u0) ERR_INVALID_PARAMS)
    (asserts! (> (len origin) u0) ERR_INVALID_PARAMS)
    (asserts! (> (len destination) u0) ERR_INVALID_PARAMS)
    
    (map-set shipments
      new-shipment-id
      {
        shipment-id: new-shipment-id,
        organization-id: organization-id,
        item-type: item-type,
        quantity: quantity,
        weight-kg: weight-kg,
        origin: origin,
        destination: destination,
        current-location: origin,
        status: STATUS_PENDING,
        created-at: stacks-block-height,
        updated-at: stacks-block-height,
        creator: tx-sender,
        recipient-address: recipient-address,
        estimated-value: estimated-value,
        priority-level: priority-level,
        is-verified: false,
        verification-count: u0
      }
    )
    
    (map-set shipment-update-counts new-shipment-id u0)
    (map-set shipment-checkpoint-counts new-shipment-id u0)
    
    (map-set organizations
      organization-id
      (merge org-data { total-shipments: (+ (get total-shipments org-data) u1) })
    )
    
    (var-set total-shipments-value (+ (var-get total-shipments-value) estimated-value))
    (var-set active-shipments (+ (var-get active-shipments) u1))
    
    (ok new-shipment-id)
  )
)

(define-public (update-shipment-status
  (shipment-id uint)
  (new-status uint)
  (new-location (string-ascii 200))
  (notes (string-ascii 300)))
  (let
    (
      (shipment-data (unwrap! (map-get? shipments shipment-id) ERR_SHIPMENT_NOT_FOUND))
      (user-role-data (unwrap! (map-get? user-roles tx-sender) ERR_UNAUTHORIZED))
      (current-update-count (default-to u0 (map-get? shipment-update-counts shipment-id)))
    )
    (asserts! (is-valid-status new-status) ERR_INVALID_STATUS)
    (asserts! (is-eq (get organization-id shipment-data) (get organization-id user-role-data)) ERR_UNAUTHORIZED)
    (asserts! (get is-active user-role-data) ERR_UNAUTHORIZED)
    (asserts! (not (is-eq (get status shipment-data) STATUS_DELIVERED)) ERR_SHIPMENT_CLOSED)
    (asserts! (not (is-eq (get status shipment-data) STATUS_CANCELLED)) ERR_SHIPMENT_CLOSED)
    (asserts! (> (len new-location) u0) ERR_INVALID_PARAMS)
    
    ;; Record the update in history
    (map-set shipment-updates
      { shipment-id: shipment-id, update-index: current-update-count }
      {
        previous-status: (get status shipment-data),
        new-status: new-status,
        previous-location: (get current-location shipment-data),
        new-location: new-location,
        updated-by: tx-sender,
        timestamp: stacks-block-height,
        notes: notes
      }
    )
    
    (map-set shipment-update-counts shipment-id (+ current-update-count u1))
    
    ;; Update the shipment
    (map-set shipments
      shipment-id
      (merge shipment-data
        {
          status: new-status,
          current-location: new-location,
          updated-at: stacks-block-height
        }
      )
    )
    
    ;; Update statistics if delivered
    (if (is-eq new-status STATUS_DELIVERED)
      (begin
        (let ((org-data (unwrap! (map-get? organizations (get organization-id shipment-data)) ERR_ORGANIZATION_NOT_FOUND)))
          (map-set organizations
            (get organization-id shipment-data)
            (merge org-data { successful-deliveries: (+ (get successful-deliveries org-data) u1) })
          )
        )
        (var-set active-shipments (- (var-get active-shipments) u1))
      )
      true
    )
    
    (ok true)
  )
)

(define-public (add-checkpoint
  (shipment-id uint)
  (location (string-ascii 200))
  (notes (string-ascii 500))
  (condition-status (string-ascii 100))
  (temperature-celsius (optional int))
  (photo-hash (optional (string-ascii 64))))
  (let
    (
      (shipment-data (unwrap! (map-get? shipments shipment-id) ERR_SHIPMENT_NOT_FOUND))
      (user-role-data (unwrap! (map-get? user-roles tx-sender) ERR_UNAUTHORIZED))
      (new-checkpoint-id (increment-checkpoint-counter))
      (current-checkpoint-count (default-to u0 (map-get? shipment-checkpoint-counts shipment-id)))
    )
    (asserts! (get is-active user-role-data) ERR_UNAUTHORIZED)
    (asserts! (>= (get role user-role-data) ROLE_VERIFIER) ERR_INSUFFICIENT_PRIVILEGES)
    (asserts! (not (is-eq (get status shipment-data) STATUS_DELIVERED)) ERR_SHIPMENT_CLOSED)
    (asserts! (> (len location) u0) ERR_INVALID_PARAMS)
    
    (map-set checkpoints
      new-checkpoint-id
      {
        checkpoint-id: new-checkpoint-id,
        shipment-id: shipment-id,
        location: location,
        verified-by: tx-sender,
        timestamp: stacks-block-height,
        notes: notes,
        condition-status: condition-status,
        temperature-celsius: temperature-celsius,
        photo-hash: photo-hash
      }
    )
    
    (map-set shipment-checkpoint-list
      { shipment-id: shipment-id, checkpoint-index: current-checkpoint-count }
      new-checkpoint-id
    )
    
    (map-set shipment-checkpoint-counts shipment-id (+ current-checkpoint-count u1))
    
    (map-set shipments
      shipment-id
      (merge shipment-data
        {
          verification-count: (+ (get verification-count shipment-data) u1),
          is-verified: true,
          current-location: location,
          status: STATUS_AT_CHECKPOINT,
          updated-at: stacks-block-height
        }
      )
    )
    
    (ok new-checkpoint-id)
  )
)

(define-public (cancel-shipment
  (shipment-id uint)
  (reason (string-ascii 300)))
  (let
    (
      (shipment-data (unwrap! (map-get? shipments shipment-id) ERR_SHIPMENT_NOT_FOUND))
      (user-role-data (unwrap! (map-get? user-roles tx-sender) ERR_UNAUTHORIZED))
    )
    (asserts! (is-eq (get organization-id shipment-data) (get organization-id user-role-data)) ERR_UNAUTHORIZED)
    (asserts! (>= (get role user-role-data) ROLE_ADMIN) ERR_INSUFFICIENT_PRIVILEGES)
    (asserts! (not (is-eq (get status shipment-data) STATUS_DELIVERED)) ERR_SHIPMENT_CLOSED)
    
    (map-set shipments
      shipment-id
      (merge shipment-data
        {
          status: STATUS_CANCELLED,
          updated-at: stacks-block-height
        }
      )
    )
    
    (var-set active-shipments (- (var-get active-shipments) u1))
    (ok true)
  )
)

;; ============================================
;; READ-ONLY FUNCTIONS
;; ============================================

(define-read-only (get-shipment-details (shipment-id uint))
  (ok (unwrap! (map-get? shipments shipment-id) ERR_SHIPMENT_NOT_FOUND))
)

(define-read-only (get-organization-details (org-id uint))
  (ok (unwrap! (map-get? organizations org-id) ERR_ORGANIZATION_NOT_FOUND))
)

(define-read-only (get-checkpoint-details (checkpoint-id uint))
  (ok (unwrap! (map-get? checkpoints checkpoint-id) ERR_CHECKPOINT_NOT_FOUND))
)

(define-read-only (get-user-role (user principal))
  (ok (map-get? user-roles user))
)

(define-read-only (get-shipment-update-history (shipment-id uint) (update-index uint))
  (ok (map-get? shipment-updates { shipment-id: shipment-id, update-index: update-index }))
)

(define-read-only (get-shipment-checkpoint (shipment-id uint) (checkpoint-index uint))
  (let
    (
      (checkpoint-id (unwrap! (map-get? shipment-checkpoint-list { shipment-id: shipment-id, checkpoint-index: checkpoint-index }) ERR_CHECKPOINT_NOT_FOUND))
    )
    (ok (unwrap! (map-get? checkpoints checkpoint-id) ERR_CHECKPOINT_NOT_FOUND))
  )
)

(define-read-only (get-total-shipments)
  (ok (var-get shipment-counter))
)

(define-read-only (get-total-organizations)
  (ok (var-get organization-counter))
)

(define-read-only (get-total-checkpoints)
  (ok (var-get checkpoint-counter))
)

(define-read-only (get-active-shipments-count)
  (ok (var-get active-shipments))
)

(define-read-only (get-total-shipments-value)
  (ok (var-get total-shipments-value))
)

(define-read-only (get-shipment-update-count (shipment-id uint))
  (ok (default-to u0 (map-get? shipment-update-counts shipment-id)))
)

(define-read-only (get-shipment-checkpoint-count (shipment-id uint))
  (ok (default-to u0 (map-get? shipment-checkpoint-counts shipment-id)))
)

(define-read-only (is-shipment-verified (shipment-id uint))
  (match (map-get? shipments shipment-id)
    shipment (ok (get is-verified shipment))
    ERR_SHIPMENT_NOT_FOUND
  )
)

(define-read-only (get-contract-owner)
  (ok CONTRACT_OWNER)
)
