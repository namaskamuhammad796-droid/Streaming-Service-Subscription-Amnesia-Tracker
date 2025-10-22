;; title: free-trial-cancellation-failure-logger
;; version: 1.0.0
;; summary: Tracks free trial periods and cancellation failures across streaming services
;; description: Documents streaming service free trials, cancellation deadlines, and missed cancellations
;; to help users manage their subscription fatigue and avoid unwanted charges.

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-SERVICE-NOT-FOUND (err u101))
(define-constant ERR-SERVICE-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-TRIAL-PERIOD (err u103))
(define-constant ERR-TRIAL-NOT-ACTIVE (err u104))
(define-constant ERR-ALREADY-CANCELLED (err u105))
(define-constant ERR-INVALID-PARAMETERS (err u106))

;; Maximum trial period in days (365 days)
(define-constant MAX-TRIAL-DAYS u365)

;; Data Variables
(define-data-var service-counter uint u0)
(define-data-var total-missed-cancellations uint u0)

;; Data Maps
;; Stores streaming service subscription details
(define-map services
  { service-id: uint }
  {
    owner: principal,
    service-name: (string-ascii 50),
    trial-period-days: uint,
    trial-start-block: uint,
    trial-end-block: uint,
    is-trial-active: bool,
    cancelled: bool,
    cancellation-block: (optional uint),
    missed-cancellation: bool,
    monthly-cost: uint,
    created-at: uint
  }
)

;; Maps user to their service IDs
(define-map user-services
  { user: principal, service-id: uint }
  { exists: bool }
)

;; Tracks user statistics
(define-map user-stats
  { user: principal }
  {
    total-services: uint,
    active-trials: uint,
    cancelled-services: uint,
    missed-cancellations: uint
  }
)

;; Service name registry to prevent duplicates per user
(define-map service-registry
  { user: principal, service-name: (string-ascii 50) }
  { service-id: uint }
)

;; Public Functions

;; Register a new streaming service with trial period
(define-public (register-service (service-name (string-ascii 50)) (trial-days uint) (monthly-cost uint))
  (let
    (
      (service-id (+ (var-get service-counter) u1))
      (current-block stacks-block-height)
      (trial-end (+ current-block (* trial-days u144))) ;; Assuming ~144 blocks per day
      (user tx-sender)
    )
    ;; Validate inputs
    (asserts! (> (len service-name) u0) ERR-INVALID-PARAMETERS)
    (asserts! (and (> trial-days u0) (<= trial-days MAX-TRIAL-DAYS)) ERR-INVALID-TRIAL-PERIOD)
    
    ;; Check if service already exists for this user
    (asserts! (is-none (map-get? service-registry { user: user, service-name: service-name }))
              ERR-SERVICE-ALREADY-EXISTS)
    
    ;; Create service entry
    (map-set services
      { service-id: service-id }
      {
        owner: user,
        service-name: service-name,
        trial-period-days: trial-days,
        trial-start-block: current-block,
        trial-end-block: trial-end,
        is-trial-active: true,
        cancelled: false,
        cancellation-block: none,
        missed-cancellation: false,
        monthly-cost: monthly-cost,
        created-at: current-block
      }
    )
    
    ;; Register service for user
    (map-set user-services
      { user: user, service-id: service-id }
      { exists: true }
    )
    
    ;; Add to registry
    (map-set service-registry
      { user: user, service-name: service-name }
      { service-id: service-id }
    )
    
    ;; Update user stats
    (match (map-get? user-stats { user: user })
      stats
      (map-set user-stats
        { user: user }
        {
          total-services: (+ (get total-services stats) u1),
          active-trials: (+ (get active-trials stats) u1),
          cancelled-services: (get cancelled-services stats),
          missed-cancellations: (get missed-cancellations stats)
        }
      )
      ;; Initialize stats if first service
      (map-set user-stats
        { user: user }
        {
          total-services: u1,
          active-trials: u1,
          cancelled-services: u0,
          missed-cancellations: u0
        }
      )
    )
    
    ;; Increment counter
    (var-set service-counter service-id)
    (ok service-id)
  )
)

;; Log cancellation of a service
(define-public (log-cancellation (service-id uint))
  (let
    (
      (service (unwrap! (map-get? services { service-id: service-id }) ERR-SERVICE-NOT-FOUND))
      (user tx-sender)
      (current-block stacks-block-height)
    )
    ;; Verify ownership
    (asserts! (is-eq (get owner service) user) ERR-NOT-AUTHORIZED)
    
    ;; Check if already cancelled
    (asserts! (not (get cancelled service)) ERR-ALREADY-CANCELLED)
    
    ;; Determine if cancellation was missed
    (let
      (
        (missed (> current-block (get trial-end-block service)))
      )
      
      ;; Update service
      (map-set services
        { service-id: service-id }
        (merge service {
          is-trial-active: false,
          cancelled: true,
          cancellation-block: (some current-block),
          missed-cancellation: missed
        })
      )
      
      ;; Update user stats
      (match (map-get? user-stats { user: user })
        stats
        (begin
          (map-set user-stats
            { user: user }
            {
              total-services: (get total-services stats),
              active-trials: (- (get active-trials stats) u1),
              cancelled-services: (+ (get cancelled-services stats) u1),
              missed-cancellations: (if missed 
                                       (+ (get missed-cancellations stats) u1)
                                       (get missed-cancellations stats))
            }
          )
          true
        )
        false
      )
      
      ;; Update global missed count
      (if missed
        (var-set total-missed-cancellations (+ (var-get total-missed-cancellations) u1))
        true
      )
      
      (ok missed)
    )
  )
)

;; Mark trial as converted to paid subscription
(define-public (convert-to-subscription (service-id uint))
  (let
    (
      (service (unwrap! (map-get? services { service-id: service-id }) ERR-SERVICE-NOT-FOUND))
      (user tx-sender)
    )
    ;; Verify ownership
    (asserts! (is-eq (get owner service) user) ERR-NOT-AUTHORIZED)
    
    ;; Update service
    (map-set services
      { service-id: service-id }
      (merge service { is-trial-active: false })
    )
    
    ;; Update user stats
    (match (map-get? user-stats { user: user })
      stats
      (ok (map-set user-stats
        { user: user }
        (merge stats { active-trials: (- (get active-trials stats) u1) })
      ))
      ERR-NOT-AUTHORIZED
    )
  )
)

;; Read-only Functions

;; Get service details
(define-read-only (get-service (service-id uint))
  (ok (map-get? services { service-id: service-id }))
)

;; Check trial status for a service
(define-read-only (check-trial-status (service-id uint))
  (match (map-get? services { service-id: service-id })
    service
    (let
      (
        (current-block stacks-block-height)
        (trial-end (get trial-end-block service))
        (blocks-remaining (if (> trial-end current-block) (- trial-end current-block) u0))
      )
      (ok {
        is-active: (get is-trial-active service),
        cancelled: (get cancelled service),
        trial-end-block: trial-end,
        blocks-remaining: blocks-remaining,
        trial-expired: (> current-block trial-end),
        missed-cancellation: (get missed-cancellation service)
      })
    )
    ERR-SERVICE-NOT-FOUND
  )
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats { user: user }))
)

;; Get missed cancellations for a user
(define-read-only (get-missed-cancellations (user principal))
  (match (map-get? user-stats { user: user })
    stats
    (ok (get missed-cancellations stats))
    (ok u0)
  )
)

;; Get total missed cancellations across all users
(define-read-only (get-total-missed-cancellations)
  (ok (var-get total-missed-cancellations))
)

;; Check if user owns a service
(define-read-only (user-owns-service (user principal) (service-id uint))
  (match (map-get? services { service-id: service-id })
    service
    (ok (is-eq (get owner service) user))
    (ok false)
  )
)

;; Get service by name for user
(define-read-only (get-service-by-name (user principal) (service-name (string-ascii 50)))
  (match (map-get? service-registry { user: user, service-name: service-name })
    registry
    (get-service (get service-id registry))
    (ok none)
  )
)

;; Get total services count
(define-read-only (get-total-services)
  (ok (var-get service-counter))
)

