;; title: watchlist-to-actual-viewing-ratio
;; version: 1.0.0
;; summary: Tracks watchlist additions and actual viewing activity to measure content engagement
;; description: Measures the gap between saved content and actual viewing behavior, including
;; rewatch patterns, to provide insights on subscription value and usage habits.

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-ITEM-NOT-FOUND (err u201))
(define-constant ERR-ITEM-ALREADY-EXISTS (err u202))
(define-constant ERR-INVALID-PARAMETERS (err u203))
(define-constant ERR-SERVICE-NOT-FOUND (err u204))
(define-constant ERR-NOT-IN-WATCHLIST (err u205))

;; Maximum string lengths
(define-constant MAX-TITLE-LENGTH u100)
(define-constant MAX-SERVICE-NAME-LENGTH u50)

;; Data Variables
(define-data-var watchlist-counter uint u0)
(define-data-var viewing-counter uint u0)
(define-data-var total-watchlist-items uint u0)
(define-data-var total-viewings uint u0)

;; Data Maps
;; Stores watchlist items
(define-map watchlist-items
  { item-id: uint }
  {
    owner: principal,
    content-title: (string-ascii 100),
    service-name: (string-ascii 50),
    added-at: uint,
    watched: bool,
    watch-count: uint,
    last-watched: (optional uint),
    is-rewatch: bool
  }
)

;; Tracks viewing events
(define-map viewing-events
  { viewing-id: uint }
  {
    user: principal,
    content-title: (string-ascii 100),
    service-name: (string-ascii 50),
    watched-at: uint,
    was-in-watchlist: bool,
    is-rewatch: bool
  }
)

;; User watchlist registry to prevent duplicates
(define-map user-watchlist-registry
  { user: principal, content-title: (string-ascii 100), service-name: (string-ascii 50) }
  { item-id: uint }
)

;; Maps user to their watchlist item IDs
(define-map user-watchlist-items
  { user: principal, item-id: uint }
  { exists: bool }
)

;; Tracks user viewing statistics
(define-map user-viewing-stats
  { user: principal }
  {
    total-watchlist-items: uint,
    items-watched: uint,
    total-viewings: uint,
    rewatch-count: uint
  }
)

;; Service-specific statistics per user
(define-map user-service-stats
  { user: principal, service-name: (string-ascii 50) }
  {
    watchlist-items: uint,
    items-watched: uint,
    total-viewings: uint,
    rewatch-count: uint
  }
)

;; Tracks specific content rewatch patterns
(define-map content-rewatch-tracker
  { user: principal, content-title: (string-ascii 100) }
  {
    total-watches: uint,
    service-name: (string-ascii 50),
    first-watched: uint,
    last-watched: uint
  }
)

;; Public Functions

;; Add content to watchlist
(define-public (add-to-watchlist (content-title (string-ascii 100)) (service-name (string-ascii 50)))
  (let
    (
      (item-id (+ (var-get watchlist-counter) u1))
      (user tx-sender)
      (current-block stacks-block-height)
    )
    ;; Validate inputs
    (asserts! (> (len content-title) u0) ERR-INVALID-PARAMETERS)
    (asserts! (> (len service-name) u0) ERR-INVALID-PARAMETERS)
    
    ;; Check if item already exists in user's watchlist
    (asserts! (is-none (map-get? user-watchlist-registry 
                { user: user, content-title: content-title, service-name: service-name }))
              ERR-ITEM-ALREADY-EXISTS)
    
    ;; Create watchlist item
    (map-set watchlist-items
      { item-id: item-id }
      {
        owner: user,
        content-title: content-title,
        service-name: service-name,
        added-at: current-block,
        watched: false,
        watch-count: u0,
        last-watched: none,
        is-rewatch: false
      }
    )
    
    ;; Register in user's watchlist
    (map-set user-watchlist-registry
      { user: user, content-title: content-title, service-name: service-name }
      { item-id: item-id }
    )
    
    ;; Add to user's item list
    (map-set user-watchlist-items
      { user: user, item-id: item-id }
      { exists: true }
    )
    
    ;; Update user viewing stats
    (match (map-get? user-viewing-stats { user: user })
      stats
      (map-set user-viewing-stats
        { user: user }
        (merge stats { total-watchlist-items: (+ (get total-watchlist-items stats) u1) })
      )
      ;; Initialize if first item
      (map-set user-viewing-stats
        { user: user }
        {
          total-watchlist-items: u1,
          items-watched: u0,
          total-viewings: u0,
          rewatch-count: u0
        }
      )
    )
    
    ;; Update service stats
    (match (map-get? user-service-stats { user: user, service-name: service-name })
      stats
      (map-set user-service-stats
        { user: user, service-name: service-name }
        (merge stats { watchlist-items: (+ (get watchlist-items stats) u1) })
      )
      ;; Initialize service stats
      (map-set user-service-stats
        { user: user, service-name: service-name }
        {
          watchlist-items: u1,
          items-watched: u0,
          total-viewings: u0,
          rewatch-count: u0
        }
      )
    )
    
    ;; Update counters
    (var-set watchlist-counter item-id)
    (var-set total-watchlist-items (+ (var-get total-watchlist-items) u1))
    
    (ok item-id)
  )
)

;; Log viewing activity
(define-public (log-viewing (content-title (string-ascii 100)) (service-name (string-ascii 50)))
  (let
    (
      (viewing-id (+ (var-get viewing-counter) u1))
      (user tx-sender)
      (current-block stacks-block-height)
      (watchlist-entry (map-get? user-watchlist-registry 
                        { user: user, content-title: content-title, service-name: service-name }))
      (in-watchlist (is-some watchlist-entry))
    )
    ;; Validate inputs
    (asserts! (> (len content-title) u0) ERR-INVALID-PARAMETERS)
    (asserts! (> (len service-name) u0) ERR-INVALID-PARAMETERS)
    
    ;; Check if this is a rewatch
    (let
      (
        (rewatch-data (map-get? content-rewatch-tracker { user: user, content-title: content-title }))
        (is-rewatch (is-some rewatch-data))
      )
      
      ;; Update or create rewatch tracker
      (match rewatch-data
        data
        (map-set content-rewatch-tracker
          { user: user, content-title: content-title }
          {
            total-watches: (+ (get total-watches data) u1),
            service-name: service-name,
            first-watched: (get first-watched data),
            last-watched: current-block
          }
        )
        (map-set content-rewatch-tracker
          { user: user, content-title: content-title }
          {
            total-watches: u1,
            service-name: service-name,
            first-watched: current-block,
            last-watched: current-block
          }
        )
      )
      
      ;; If in watchlist, update the watchlist item
      (if in-watchlist
        (let
          (
            (item-id (get item-id (unwrap-panic watchlist-entry)))
            (item (unwrap-panic (map-get? watchlist-items { item-id: item-id })))
          )
          (map-set watchlist-items
            { item-id: item-id }
            (merge item {
              watched: true,
              watch-count: (+ (get watch-count item) u1),
              last-watched: (some current-block),
              is-rewatch: is-rewatch
            })
          )
          
          ;; Update user stats if first time watching this item
          (if (not (get watched item))
            (match (map-get? user-viewing-stats { user: user })
              stats
              (map-set user-viewing-stats
                { user: user }
                (merge stats { items-watched: (+ (get items-watched stats) u1) })
              )
              true
            )
            true
          )
        )
        true
      )
      
      ;; Create viewing event
      (map-set viewing-events
        { viewing-id: viewing-id }
        {
          user: user,
          content-title: content-title,
          service-name: service-name,
          watched-at: current-block,
          was-in-watchlist: in-watchlist,
          is-rewatch: is-rewatch
        }
      )
      
      ;; Update user viewing stats
      (match (map-get? user-viewing-stats { user: user })
        stats
        (map-set user-viewing-stats
          { user: user }
          {
            total-watchlist-items: (get total-watchlist-items stats),
            items-watched: (get items-watched stats),
            total-viewings: (+ (get total-viewings stats) u1),
            rewatch-count: (if is-rewatch 
                             (+ (get rewatch-count stats) u1)
                             (get rewatch-count stats))
          }
        )
        ;; Initialize stats if needed
        (map-set user-viewing-stats
          { user: user }
          {
            total-watchlist-items: u0,
            items-watched: u0,
            total-viewings: u1,
            rewatch-count: (if is-rewatch u1 u0)
          }
        )
      )
      
      ;; Update service stats
      (match (map-get? user-service-stats { user: user, service-name: service-name })
        stats
        (map-set user-service-stats
          { user: user, service-name: service-name }
          {
            watchlist-items: (get watchlist-items stats),
            items-watched: (if (and in-watchlist (not (get watched (unwrap-panic (map-get? watchlist-items 
                                  { item-id: (get item-id (unwrap-panic watchlist-entry)) })))))
                             (+ (get items-watched stats) u1)
                             (get items-watched stats)),
            total-viewings: (+ (get total-viewings stats) u1),
            rewatch-count: (if is-rewatch
                             (+ (get rewatch-count stats) u1)
                             (get rewatch-count stats))
          }
        )
        ;; Initialize service stats
        (map-set user-service-stats
          { user: user, service-name: service-name }
          {
            watchlist-items: u0,
            items-watched: u0,
            total-viewings: u1,
            rewatch-count: (if is-rewatch u1 u0)
          }
        )
      )
      
      ;; Update global counters
      (var-set viewing-counter viewing-id)
      (var-set total-viewings (+ (var-get total-viewings) u1))
      
      (ok viewing-id)
    )
  )
)

;; Remove item from watchlist
(define-public (remove-from-watchlist (content-title (string-ascii 100)) (service-name (string-ascii 50)))
  (let
    (
      (user tx-sender)
      (registry (map-get? user-watchlist-registry { user: user, content-title: content-title, service-name: service-name }))
    )
    ;; Check if item exists
    (asserts! (is-some registry) ERR-NOT-IN-WATCHLIST)
    
    (let
      (
        (item-id (get item-id (unwrap-panic registry)))
        (item (unwrap! (map-get? watchlist-items { item-id: item-id }) ERR-ITEM-NOT-FOUND))
      )
      ;; Verify ownership
      (asserts! (is-eq (get owner item) user) ERR-NOT-AUTHORIZED)
      
      ;; Delete from maps
      (map-delete watchlist-items { item-id: item-id })
      (map-delete user-watchlist-registry { user: user, content-title: content-title, service-name: service-name })
      (map-delete user-watchlist-items { user: user, item-id: item-id })
      
      (ok true)
    )
  )
)

;; Read-only Functions

;; Get watchlist item
(define-read-only (get-watchlist-item (item-id uint))
  (ok (map-get? watchlist-items { item-id: item-id }))
)

;; Get viewing event
(define-read-only (get-viewing-event (viewing-id uint))
  (ok (map-get? viewing-events { viewing-id: viewing-id }))
)

;; Calculate watchlist to viewing ratio for user
(define-read-only (calculate-ratio (user principal))
  (match (map-get? user-viewing-stats { user: user })
    stats
    (let
      (
        (watchlist (get total-watchlist-items stats))
        (watched (get items-watched stats))
      )
      (ok {
        watchlist-items: watchlist,
        items-watched: watched,
        unwatched: (- watchlist watched),
        watch-ratio: (if (> watchlist u0) 
                       (* (/ watched watchlist) u100)
                       u0)
      })
    )
    (ok {
      watchlist-items: u0,
      items-watched: u0,
      unwatched: u0,
      watch-ratio: u0
    })
  )
)

;; Get user viewing statistics
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-viewing-stats { user: user }))
)

;; Get service-specific stats for user
(define-read-only (get-service-stats (user principal) (service-name (string-ascii 50)))
  (ok (map-get? user-service-stats { user: user, service-name: service-name }))
)

;; Identify rewatch patterns for content
(define-read-only (identify-rewatch-patterns (user principal) (content-title (string-ascii 100)))
  (ok (map-get? content-rewatch-tracker { user: user, content-title: content-title }))
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-watchlist-items: (var-get total-watchlist-items),
    total-viewings: (var-get total-viewings),
    watchlist-counter: (var-get watchlist-counter),
    viewing-counter: (var-get viewing-counter)
  })
)

;; Check if content is in user's watchlist
(define-read-only (is-in-watchlist (user principal) (content-title (string-ascii 100)) (service-name (string-ascii 50)))
  (ok (is-some (map-get? user-watchlist-registry { user: user, content-title: content-title, service-name: service-name })))
)

