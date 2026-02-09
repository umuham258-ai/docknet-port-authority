;; title: Port Authority Ledger
;; version: 1.0.0
;; summary: A decentralized cargo inspection tracking system for port authorities
;; description: Tracks cargo shipments, inspections, approvals, and maintains audit trails

;; ===========================================
;; CONSTANTS
;; ===========================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-CARGO-NOT-FOUND (err u101))
(define-constant ERR-INSPECTOR-NOT-FOUND (err u102))
(define-constant ERR-INVALID-STATUS (err u103))
(define-constant ERR-ALREADY-INSPECTED (err u104))
(define-constant ERR-NOT-INSPECTED (err u105))
(define-constant ERR-ALREADY-APPROVED (err u106))
(define-constant ERR-INSPECTION-NOT-FOUND (err u107))
(define-constant ERR-INVALID-CARGO-DATA (err u108))
(define-constant ERR-CARGO-ALREADY-EXISTS (err u109))

;; Cargo status constants
(define-constant STATUS-REGISTERED u0)
(define-constant STATUS-PENDING-INSPECTION u1)
(define-constant STATUS-UNDER-INSPECTION u2)
(define-constant STATUS-INSPECTION-COMPLETE u3)
(define-constant STATUS-APPROVED u4)
(define-constant STATUS-REJECTED u5)
(define-constant STATUS-RELEASED u6)

;; Inspector authorization levels
(define-constant AUTH-BASIC u1)
(define-constant AUTH-ADVANCED u2)
(define-constant AUTH-SUPERVISOR u3)

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; ===========================================
;; DATA VARIABLES
;; ===========================================

;; Counter for unique IDs
(define-data-var next-cargo-id uint u1)
(define-data-var next-inspection-id uint u1)
(define-data-var next-inspector-id uint u1)

;; Total statistics
(define-data-var total-cargo-registered uint u0)
(define-data-var total-inspections-completed uint u0)
(define-data-var total-cargo-approved uint u0)

;; ===========================================
;; DATA MAPS
;; ===========================================

;; Cargo shipment information
(define-map cargo-shipments
    { cargo-id: uint }
    {
        owner: principal,
        origin-port: (string-ascii 50),
        destination-port: (string-ascii 50),
        cargo-type: (string-ascii 30),
        description: (string-ascii 200),
        weight: uint,
        container-id: (string-ascii 20),
        status: uint,
        registered-at: uint,
        updated-at: uint,
        inspector-assigned: (optional uint),
        approval-date: (optional uint)
    }
)

;; Inspector profiles
(define-map inspectors
    { inspector-id: uint }
    {
        principal-address: principal,
        name: (string-ascii 50),
        authorization-level: uint,
        specialization: (string-ascii 100),
        total-inspections: uint,
        active-status: bool,
        registered-at: uint
    }
)

;; Inspection records
(define-map inspections
    { inspection-id: uint }
    {
        cargo-id: uint,
        inspector-id: uint,
        inspection-type: (string-ascii 30),
        inspection-date: uint,
        compliance-status: bool,
        findings: (string-ascii 500),
        recommendations: (string-ascii 300),
        risk-level: uint,
        completed: bool
    }
)

;; Authorization mapping for inspectors
(define-map authorized-inspectors
    { principal: principal }
    { inspector-id: uint, authorized-by: principal }
)

;; Cargo owner permissions
(define-map cargo-owners
    { principal: principal }
    { registered-at: uint, total-cargo: uint }
)

;; Port authority administrators
(define-map port-admins
    { principal: principal }
    { authorized-by: principal, permissions: uint }
)

;; ===========================================
;; PRIVATE FUNCTIONS
;; ===========================================

;; Check if caller is contract owner
(define-private (is-contract-owner)
    (is-eq tx-sender CONTRACT-OWNER)
)

;; Check if caller is authorized inspector
(define-private (is-authorized-inspector (inspector-principal principal))
    (is-some (map-get? authorized-inspectors { principal: inspector-principal }))
)

;; Check if caller is port admin
(define-private (is-port-admin)
    (is-some (map-get? port-admins { principal: tx-sender }))
)

;; Get current block height as timestamp
(define-private (get-current-time)
    stacks-block-height
)

;; Validate cargo data
(define-private (validate-cargo-data (origin (string-ascii 50)) (destination (string-ascii 50)) (weight uint))
    (and
        (> (len origin) u0)
        (> (len destination) u0)
        (> weight u0)
    )
)

;; ===========================================
;; PUBLIC FUNCTIONS
;; ===========================================

;; Register a new cargo shipment
(define-public (register-cargo
    (origin-port (string-ascii 50))
    (destination-port (string-ascii 50))
    (cargo-type (string-ascii 30))
    (description (string-ascii 200))
    (weight uint)
    (container-id (string-ascii 20))
)
    (let
        (
            (cargo-id (var-get next-cargo-id))
            (current-time (get-current-time))
        )
        (asserts! (validate-cargo-data origin-port destination-port weight) ERR-INVALID-CARGO-DATA)
        (asserts! (is-none (map-get? cargo-shipments { cargo-id: cargo-id })) ERR-CARGO-ALREADY-EXISTS)
        
        ;; Create cargo record
        (map-set cargo-shipments
            { cargo-id: cargo-id }
            {
                owner: tx-sender,
                origin-port: origin-port,
                destination-port: destination-port,
                cargo-type: cargo-type,
                description: description,
                weight: weight,
                container-id: container-id,
                status: STATUS-REGISTERED,
                registered-at: current-time,
                updated-at: current-time,
                inspector-assigned: none,
                approval-date: none
            }
        )
        
        ;; Update cargo owner record
        (map-set cargo-owners
            { principal: tx-sender }
            {
                registered-at: current-time,
                total-cargo: (+ (get total-cargo (default-to { registered-at: current-time, total-cargo: u0 } 
                    (map-get? cargo-owners { principal: tx-sender }))) u1)
            }
        )
        
        ;; Update counters
        (var-set next-cargo-id (+ cargo-id u1))
        (var-set total-cargo-registered (+ (var-get total-cargo-registered) u1))
        
        (ok cargo-id)
    )
)

;; Add a new authorized inspector
(define-public (add-inspector
    (inspector-principal principal)
    (name (string-ascii 50))
    (authorization-level uint)
    (specialization (string-ascii 100))
)
    (let
        (
            (inspector-id (var-get next-inspector-id))
            (current-time (get-current-time))
        )
        (asserts! (or (is-contract-owner) (is-port-admin)) ERR-NOT-AUTHORIZED)
        (asserts! (<= authorization-level AUTH-SUPERVISOR) ERR-INVALID-STATUS)
        
        ;; Create inspector record
        (map-set inspectors
            { inspector-id: inspector-id }
            {
                principal-address: inspector-principal,
                name: name,
                authorization-level: authorization-level,
                specialization: specialization,
                total-inspections: u0,
                active-status: true,
                registered-at: current-time
            }
        )
        
        ;; Authorize inspector
        (map-set authorized-inspectors
            { principal: inspector-principal }
            { inspector-id: inspector-id, authorized-by: tx-sender }
        )
        
        ;; Update counter
        (var-set next-inspector-id (+ inspector-id u1))
        
        (ok inspector-id)
    )
)

;; Conduct an inspection
(define-public (conduct-inspection
    (cargo-id uint)
    (inspection-type (string-ascii 30))
    (findings (string-ascii 500))
    (recommendations (string-ascii 300))
    (compliance-status bool)
    (risk-level uint)
)
    (let
        (
            (inspection-id (var-get next-inspection-id))
            (current-time (get-current-time))
            (cargo-info (unwrap! (map-get? cargo-shipments { cargo-id: cargo-id }) ERR-CARGO-NOT-FOUND))
            (inspector-auth (unwrap! (map-get? authorized-inspectors { principal: tx-sender }) ERR-NOT-AUTHORIZED))
            (inspector-info (unwrap! (map-get? inspectors { inspector-id: (get inspector-id inspector-auth) }) ERR-INSPECTOR-NOT-FOUND))
        )
        (asserts! (is-authorized-inspector tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (get active-status inspector-info) ERR-NOT-AUTHORIZED)
        
        ;; Create inspection record
        (map-set inspections
            { inspection-id: inspection-id }
            {
                cargo-id: cargo-id,
                inspector-id: (get inspector-id inspector-auth),
                inspection-type: inspection-type,
                inspection-date: current-time,
                compliance-status: compliance-status,
                findings: findings,
                recommendations: recommendations,
                risk-level: risk-level,
                completed: true
            }
        )
        
        ;; Update cargo status
        (map-set cargo-shipments
            { cargo-id: cargo-id }
            (merge cargo-info {
                status: STATUS-INSPECTION-COMPLETE,
                updated-at: current-time,
                inspector-assigned: (some (get inspector-id inspector-auth))
            })
        )
        
        ;; Update inspector statistics
        (map-set inspectors
            { inspector-id: (get inspector-id inspector-auth) }
            (merge inspector-info {
                total-inspections: (+ (get total-inspections inspector-info) u1)
            })
        )
        
        ;; Update counters
        (var-set next-inspection-id (+ inspection-id u1))
        (var-set total-inspections-completed (+ (var-get total-inspections-completed) u1))
        
        (ok inspection-id)
    )
)

;; Approve cargo for release
(define-public (approve-cargo (cargo-id uint))
    (let
        (
            (current-time (get-current-time))
            (cargo-info (unwrap! (map-get? cargo-shipments { cargo-id: cargo-id }) ERR-CARGO-NOT-FOUND))
        )
        (asserts! (or (is-contract-owner) (is-port-admin) (is-authorized-inspector tx-sender)) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status cargo-info) STATUS-INSPECTION-COMPLETE) ERR-NOT-INSPECTED)
        
        ;; Update cargo status to approved
        (map-set cargo-shipments
            { cargo-id: cargo-id }
            (merge cargo-info {
                status: STATUS-APPROVED,
                updated-at: current-time,
                approval-date: (some current-time)
            })
        )
        
        ;; Update statistics
        (var-set total-cargo-approved (+ (var-get total-cargo-approved) u1))
        
        (ok true)
    )
)

;; Reject cargo with reason
(define-public (reject-cargo (cargo-id uint) (reason (string-ascii 200)))
    (let
        (
            (current-time (get-current-time))
            (cargo-info (unwrap! (map-get? cargo-shipments { cargo-id: cargo-id }) ERR-CARGO-NOT-FOUND))
        )
        (asserts! (or (is-contract-owner) (is-port-admin) (is-authorized-inspector tx-sender)) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status cargo-info) STATUS-INSPECTION-COMPLETE) ERR-NOT-INSPECTED)
        
        ;; Update cargo status to rejected
        (map-set cargo-shipments
            { cargo-id: cargo-id }
            (merge cargo-info {
                status: STATUS-REJECTED,
                updated-at: current-time
            })
        )
        
        (ok true)
    )
)

;; Add port administrator
(define-public (add-port-admin (admin-principal principal) (permissions uint))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (map-set port-admins
            { principal: admin-principal }
            { authorized-by: tx-sender, permissions: permissions }
        )
        (ok true)
    )
)

;; ===========================================
;; READ-ONLY FUNCTIONS
;; ===========================================

;; Get cargo shipment information
(define-read-only (get-cargo-info (cargo-id uint))
    (map-get? cargo-shipments { cargo-id: cargo-id })
)

;; Get inspector information
(define-read-only (get-inspector-info (inspector-id uint))
    (map-get? inspectors { inspector-id: inspector-id })
)

;; Get inspection record
(define-read-only (get-inspection-info (inspection-id uint))
    (map-get? inspections { inspection-id: inspection-id })
)

;; Check if cargo is approved
(define-read-only (is-cargo-approved (cargo-id uint))
    (match (map-get? cargo-shipments { cargo-id: cargo-id })
        cargo-data (is-eq (get status cargo-data) STATUS-APPROVED)
        false
    )
)

;; Get cargo status
(define-read-only (get-cargo-status (cargo-id uint))
    (match (map-get? cargo-shipments { cargo-id: cargo-id })
        cargo-data (ok (get status cargo-data))
        ERR-CARGO-NOT-FOUND
    )
)

;; Get contract statistics
(define-read-only (get-contract-stats)
    {
        total-cargo-registered: (var-get total-cargo-registered),
        total-inspections-completed: (var-get total-inspections-completed),
        total-cargo-approved: (var-get total-cargo-approved),
        next-cargo-id: (var-get next-cargo-id),
        next-inspection-id: (var-get next-inspection-id),
        next-inspector-id: (var-get next-inspector-id)
    }
)

;; Check if principal is authorized inspector
(define-read-only (is-inspector-authorized (inspector-principal principal))
    (is-some (map-get? authorized-inspectors { principal: inspector-principal }))
)

;; Get inspector ID by principal
(define-read-only (get-inspector-id-by-principal (inspector-principal principal))
    (match (map-get? authorized-inspectors { principal: inspector-principal })
        auth-data (ok (get inspector-id auth-data))
        ERR-INSPECTOR-NOT-FOUND
    )
)

;; Get cargo owner information
(define-read-only (get-cargo-owner-info (owner-principal principal))
    (map-get? cargo-owners { principal: owner-principal })
)
