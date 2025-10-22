;; organizational-system-abandonment-log
;; Documents 12 failed attempts at bookmark taxonomy
;; A chronicle of organizational ambition and systematic failure

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-max-attempts (err u205))

;; Maximum organizational attempts per user
(define-constant max-attempts-per-user u50)

;; Data Variables
(define-data-var system-nonce uint u0)
(define-data-var total-systems-created uint u0)
(define-data-var total-systems-abandoned uint u0)
(define-data-var most-common-failure (string-utf8 100) u"lack-of-time")

;; Data Maps
;; Store organizational system attempts
(define-map organizational-systems
  { system-id: uint }
  {
    name: (string-utf8 256),
    description: (string-utf8 512),
    creator: principal,
    methodology: (string-utf8 100),
    created-at: uint,
    abandoned-at: (optional uint),
    is-abandoned: bool,
    abandonment-reason: (optional (string-utf8 256)),
    complexity-score: uint,
    duration-days: uint
  }
)

;; Map user to their system IDs
(define-map user-systems
  { user: principal }
  { system-ids: (list 50 uint), count: uint }
)

;; Track user statistics
(define-map user-organizational-stats
  { user: principal }
  {
    total-attempts: uint,
    abandoned-attempts: uint,
    active-systems: uint,
    average-system-duration: uint,
    longest-lasting-system: uint,
    shortest-lived-system: uint
  }
)

;; Methodology counters
(define-map methodology-stats
  { methodology: (string-utf8 100) }
  { count: uint, abandonment-rate: uint }
)

;; Common abandonment reasons tracker
(define-map abandonment-reasons
  { reason: (string-utf8 256) }
  { count: uint }
)

;; Read-only functions

;; Get organizational system by ID
(define-read-only (get-system (system-id uint))
  (map-get? organizational-systems { system-id: system-id })
)

;; Get user's systems list
(define-read-only (get-user-systems (user principal))
  (map-get? user-systems { user: user })
)

;; Get user organizational statistics
(define-read-only (get-user-org-stats (user principal))
  (map-get? user-organizational-stats { user: user })
)

;; Get methodology statistics
(define-read-only (get-methodology-stats (methodology (string-utf8 100)))
  (map-get? methodology-stats { methodology: methodology })
)

;; Get abandonment reason count
(define-read-only (get-abandonment-reason-count (reason (string-utf8 256)))
  (map-get? abandonment-reasons { reason: reason })
)

;; Get global system statistics
(define-read-only (get-global-system-stats)
  (ok {
    total-created: (var-get total-systems-created),
    total-abandoned: (var-get total-systems-abandoned),
    most-common-failure: (var-get most-common-failure),
    total-systems: (var-get system-nonce)
  })
)

;; Calculate system abandonment rate for user
(define-read-only (get-user-abandonment-rate (user principal))
  (match (map-get? user-organizational-stats { user: user })
    stats
    (let
      (
        (total (get total-attempts stats))
        (abandoned (get abandoned-attempts stats))
      )
      (if (> total u0)
        (ok (/ (* abandoned u100) total))
        (ok u0)
      )
    )
    (ok u0)
  )
)

;; Check if user has reached max attempts
(define-read-only (has-reached-max-attempts (user principal))
  (match (map-get? user-systems { user: user })
    data (ok (>= (get count data) max-attempts-per-user))
    (ok false)
  )
)

;; Get current system nonce
(define-read-only (get-system-nonce)
  (ok (var-get system-nonce))
)

;; Calculate system duration in days
(define-read-only (calculate-system-duration (system-id uint))
  (match (map-get? organizational-systems { system-id: system-id })
    system-data
    (if (get is-abandoned system-data)
      (match (get abandoned-at system-data)
        abandoned-time
        (let
          (
            (duration (- abandoned-time (get created-at system-data)))
            (days (/ duration u144)) ;; Assuming ~144 blocks per day
          )
          (ok days)
        )
        (ok u0)
      )
      (let
        (
          (current-duration (- stacks-block-height (get created-at system-data)))
          (days (/ current-duration u144))
        )
        (ok days)
      )
    )
    err-not-found
  )
)

;; Public functions

;; Create new organizational system
(define-public (create-system 
  (name (string-utf8 256))
  (description (string-utf8 512))
  (methodology (string-utf8 100))
  (complexity-score uint))
  (let
    (
      (new-id (+ (var-get system-nonce) u1))
      (caller tx-sender)
    )
    ;; Validate inputs
    (asserts! (> (len name) u0) err-invalid-input)
    (asserts! (> (len methodology) u0) err-invalid-input)
    (asserts! (<= complexity-score u10) err-invalid-input)
    
    ;; Check max attempts
    (asserts! (not (unwrap-panic (has-reached-max-attempts caller))) err-max-attempts)
    
    ;; Create system entry
    (map-set organizational-systems
      { system-id: new-id }
      {
        name: name,
        description: description,
        creator: caller,
        methodology: methodology,
        created-at: stacks-block-height,
        abandoned-at: none,
        is-abandoned: false,
        abandonment-reason: none,
        complexity-score: complexity-score,
        duration-days: u0
      }
    )
    
    ;; Update user's system list
    (match (map-get? user-systems { user: caller })
      existing-data
      (map-set user-systems
        { user: caller }
        {
          system-ids: (unwrap-panic (as-max-len? (append (get system-ids existing-data) new-id) u50)),
          count: (+ (get count existing-data) u1)
        }
      )
      (map-set user-systems
        { user: caller }
        { system-ids: (list new-id), count: u1 }
      )
    )
    
    ;; Update user stats
    (match (map-get? user-organizational-stats { user: caller })
      existing-stats
      (map-set user-organizational-stats
        { user: caller }
        {
          total-attempts: (+ (get total-attempts existing-stats) u1),
          abandoned-attempts: (get abandoned-attempts existing-stats),
          active-systems: (+ (get active-systems existing-stats) u1),
          average-system-duration: (get average-system-duration existing-stats),
          longest-lasting-system: (get longest-lasting-system existing-stats),
          shortest-lived-system: (get shortest-lived-system existing-stats)
        }
      )
      (map-set user-organizational-stats
        { user: caller }
        {
          total-attempts: u1,
          abandoned-attempts: u0,
          active-systems: u1,
          average-system-duration: u0,
          longest-lasting-system: u0,
          shortest-lived-system: u0
        }
      )
    )
    
    ;; Update methodology stats
    (match (map-get? methodology-stats { methodology: methodology })
      existing-method
      (map-set methodology-stats
        { methodology: methodology }
        { count: (+ (get count existing-method) u1), abandonment-rate: (get abandonment-rate existing-method) }
      )
      (map-set methodology-stats
        { methodology: methodology }
        { count: u1, abandonment-rate: u0 }
      )
    )
    
    ;; Increment counters
    (var-set system-nonce new-id)
    (var-set total-systems-created (+ (var-get total-systems-created) u1))
    
    (ok new-id)
  )
)

;; Abandon an organizational system
(define-public (abandon-system (system-id uint) (reason (string-utf8 256)))
  (let
    (
      (caller tx-sender)
      (system (unwrap! (map-get? organizational-systems { system-id: system-id }) err-not-found))
      (duration (unwrap-panic (calculate-system-duration system-id)))
    )
    ;; Verify ownership
    (asserts! (is-eq caller (get creator system)) err-unauthorized)
    ;; Check if already abandoned
    (asserts! (not (get is-abandoned system)) err-invalid-input)
    ;; Validate reason
    (asserts! (> (len reason) u0) err-invalid-input)
    
    ;; Update system
    (map-set organizational-systems
      { system-id: system-id }
      (merge system {
        abandoned-at: (some stacks-block-height),
        is-abandoned: true,
        abandonment-reason: (some reason),
        duration-days: duration
      })
    )
    
    ;; Update user stats
    (let
      (
        (stats (unwrap! (map-get? user-organizational-stats { user: caller }) err-not-found))
        (new-abandoned (+ (get abandoned-attempts stats) u1))
        (new-active (- (get active-systems stats) u1))
        (total-attempts (get total-attempts stats))
        (new-shortest (if (or (is-eq (get shortest-lived-system stats) u0)
                             (< duration (get shortest-lived-system stats)))
                         duration
                         (get shortest-lived-system stats)))
        (new-longest (if (> duration (get longest-lasting-system stats))
                        duration
                        (get longest-lasting-system stats)))
      )
      (map-set user-organizational-stats
        { user: caller }
        {
          total-attempts: total-attempts,
          abandoned-attempts: new-abandoned,
          active-systems: new-active,
          average-system-duration: (/ (+ (* (get average-system-duration stats) (- new-abandoned u1)) duration) new-abandoned),
          longest-lasting-system: new-longest,
          shortest-lived-system: new-shortest
        }
      )
      
      ;; Update abandonment reason counter
      (match (map-get? abandonment-reasons { reason: reason })
        existing-reason
        (map-set abandonment-reasons
          { reason: reason }
          { count: (+ (get count existing-reason) u1) }
        )
        (map-set abandonment-reasons
          { reason: reason }
          { count: u1 }
        )
      )
      
      ;; Update global stats
      (var-set total-systems-abandoned (+ (var-get total-systems-abandoned) u1))
      
      (ok duration)
    )
  )
)

;; Reactivate an abandoned system
(define-public (reactivate-system (system-id uint))
  (let
    (
      (caller tx-sender)
      (system (unwrap! (map-get? organizational-systems { system-id: system-id }) err-not-found))
    )
    ;; Verify ownership
    (asserts! (is-eq caller (get creator system)) err-unauthorized)
    ;; Check if abandoned
    (asserts! (get is-abandoned system) err-invalid-input)
    
    ;; Update system
    (map-set organizational-systems
      { system-id: system-id }
      (merge system {
        abandoned-at: none,
        is-abandoned: false,
        abandonment-reason: none
      })
    )
    
    ;; Update user stats
    (let
      (
        (stats (unwrap! (map-get? user-organizational-stats { user: caller }) err-not-found))
      )
      (map-set user-organizational-stats
        { user: caller }
        (merge stats {
          abandoned-attempts: (- (get abandoned-attempts stats) u1),
          active-systems: (+ (get active-systems stats) u1)
        })
      )
      
      ;; Update global stats
      (var-set total-systems-abandoned (- (var-get total-systems-abandoned) u1))
      
      (ok true)
    )
  )
)

;; Delete a system (owner only)
(define-public (delete-system (system-id uint))
  (let
    (
      (caller tx-sender)
      (system (unwrap! (map-get? organizational-systems { system-id: system-id }) err-not-found))
    )
    ;; Verify ownership
    (asserts! (is-eq caller (get creator system)) err-unauthorized)
    
    ;; Delete system
    (map-delete organizational-systems { system-id: system-id })
    (ok true)
  )
)

;; title: organizational-system-abandonment-log
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

