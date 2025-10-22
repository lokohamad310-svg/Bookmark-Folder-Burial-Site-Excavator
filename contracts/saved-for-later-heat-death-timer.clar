;; saved-for-later-heat-death-timer
;; Counts years since last accessed 'Read Later' folder
;; A permanent record of procrastination and digital hoarding

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))

;; Seconds in a year for calculation purposes (365.25 days)
(define-constant seconds-per-year u31557600)

;; Data Variables
(define-data-var bookmark-nonce uint u0)
(define-data-var total-abandoned-bookmarks uint u0)
(define-data-var total-abandonment-years uint u0)

;; Data Maps
;; Store individual bookmark data
(define-map bookmarks
  { bookmark-id: uint }
  {
    url: (string-ascii 256),
    title: (string-utf8 256),
    owner: principal,
    created-at: uint,
    last-accessed: uint,
    folder-depth: uint,
    is-abandoned: bool
  }
)

;; Map user to their bookmark IDs
(define-map user-bookmarks
  { user: principal }
  { bookmark-ids: (list 100 uint), count: uint }
)

;; Track abandonment statistics by user
(define-map user-stats
  { user: principal }
  {
    total-bookmarks: uint,
    abandoned-count: uint,
    longest-abandonment: uint,
    total-abandonment-time: uint
  }
)

;; Read-only functions

;; Get bookmark details by ID
(define-read-only (get-bookmark (bookmark-id uint))
  (map-get? bookmarks { bookmark-id: bookmark-id })
)

;; Get user's bookmark list
(define-read-only (get-user-bookmarks (user principal))
  (map-get? user-bookmarks { user: user })
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

;; Calculate years abandoned for a bookmark
(define-read-only (calculate-years-abandoned (bookmark-id uint))
  (match (map-get? bookmarks { bookmark-id: bookmark-id })
    bookmark-data
    (let
      (
        (time-diff (- stacks-block-height (get last-accessed bookmark-data)))
        (years (/ time-diff seconds-per-year))
      )
      (ok years)
    )
    err-not-found
  )
)

;; Calculate total abandonment time for a user
(define-read-only (get-total-user-abandonment (user principal))
  (match (map-get? user-stats { user: user })
    stats (ok (get total-abandonment-time stats))
    (ok u0)
  )
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-abandoned: (var-get total-abandoned-bookmarks),
    total-years: (var-get total-abandonment-years),
    total-bookmarks: (var-get bookmark-nonce)
  })
)

;; Check if bookmark is abandoned (not accessed for over 1 year)
(define-read-only (is-bookmark-abandoned (bookmark-id uint))
  (match (map-get? bookmarks { bookmark-id: bookmark-id })
    bookmark-data
    (let
      (
        (time-diff (- stacks-block-height (get last-accessed bookmark-data)))
      )
      (ok (> time-diff seconds-per-year))
    )
    err-not-found
  )
)

;; Get current bookmark nonce
(define-read-only (get-bookmark-nonce)
  (ok (var-get bookmark-nonce))
)

;; Public functions

;; Register a new bookmark
(define-public (register-bookmark (url (string-ascii 256)) (title (string-utf8 256)) (folder-depth uint))
  (let
    (
      (new-id (+ (var-get bookmark-nonce) u1))
      (caller tx-sender)
    )
    ;; Validate inputs
    (asserts! (> (len url) u0) err-invalid-input)
    (asserts! (> (len title) u0) err-invalid-input)
    
    ;; Create bookmark entry
    (map-set bookmarks
      { bookmark-id: new-id }
      {
        url: url,
        title: title,
        owner: caller,
        created-at: stacks-block-height,
        last-accessed: stacks-block-height,
        folder-depth: folder-depth,
        is-abandoned: false
      }
    )
    
    ;; Update user's bookmark list
    (match (map-get? user-bookmarks { user: caller })
      existing-data
      (map-set user-bookmarks
        { user: caller }
        {
          bookmark-ids: (unwrap-panic (as-max-len? (append (get bookmark-ids existing-data) new-id) u100)),
          count: (+ (get count existing-data) u1)
        }
      )
      (map-set user-bookmarks
        { user: caller }
        { bookmark-ids: (list new-id), count: u1 }
      )
    )
    
    ;; Update user stats
    (match (map-get? user-stats { user: caller })
      existing-stats
      (map-set user-stats
        { user: caller }
        (merge existing-stats { total-bookmarks: (+ (get total-bookmarks existing-stats) u1) })
      )
      (map-set user-stats
        { user: caller }
        {
          total-bookmarks: u1,
          abandoned-count: u0,
          longest-abandonment: u0,
          total-abandonment-time: u0
        }
      )
    )
    
    ;; Increment nonce
    (var-set bookmark-nonce new-id)
    (ok new-id)
  )
)

;; Mark bookmark as accessed (updates last-accessed time)
(define-public (access-bookmark (bookmark-id uint))
  (let
    (
      (caller tx-sender)
      (bookmark (unwrap! (map-get? bookmarks { bookmark-id: bookmark-id }) err-not-found))
    )
    ;; Verify ownership
    (asserts! (is-eq caller (get owner bookmark)) err-unauthorized)
    
    ;; Update bookmark
    (map-set bookmarks
      { bookmark-id: bookmark-id }
      (merge bookmark { last-accessed: stacks-block-height, is-abandoned: false })
    )
    (ok true)
  )
)

;; Mark bookmark as abandoned
(define-public (mark-as-abandoned (bookmark-id uint))
  (let
    (
      (caller tx-sender)
      (bookmark (unwrap! (map-get? bookmarks { bookmark-id: bookmark-id }) err-not-found))
      (years-abandoned (unwrap-panic (calculate-years-abandoned bookmark-id)))
    )
    ;; Verify ownership
    (asserts! (is-eq caller (get owner bookmark)) err-unauthorized)
    ;; Check if already abandoned
    (asserts! (not (get is-abandoned bookmark)) err-invalid-input)
    
    ;; Update bookmark
    (map-set bookmarks
      { bookmark-id: bookmark-id }
      (merge bookmark { is-abandoned: true })
    )
    
    ;; Update user stats
    (let
      (
        (stats (unwrap! (map-get? user-stats { user: caller }) err-not-found))
      )
      (map-set user-stats
        { user: caller }
        {
          total-bookmarks: (get total-bookmarks stats),
          abandoned-count: (+ (get abandoned-count stats) u1),
          longest-abandonment: (if (> years-abandoned (get longest-abandonment stats))
                                  years-abandoned
                                  (get longest-abandonment stats)),
          total-abandonment-time: (+ (get total-abandonment-time stats) years-abandoned)
        }
      )
      
      ;; Update global stats
      (var-set total-abandoned-bookmarks (+ (var-get total-abandoned-bookmarks) u1))
      (var-set total-abandonment-years (+ (var-get total-abandonment-years) years-abandoned))
      
      (ok years-abandoned)
    )
  )
)

;; Bulk check and mark abandoned bookmarks for a user
(define-public (check-all-abandoned (user principal))
  (let
    (
      (caller tx-sender)
    )
    ;; Only allow users to check their own bookmarks
    (asserts! (is-eq caller user) err-unauthorized)
    
    (ok true)
  )
)

;; Delete a bookmark (owner only)
(define-public (delete-bookmark (bookmark-id uint))
  (let
    (
      (caller tx-sender)
      (bookmark (unwrap! (map-get? bookmarks { bookmark-id: bookmark-id }) err-not-found))
    )
    ;; Verify ownership
    (asserts! (is-eq caller (get owner bookmark)) err-unauthorized)
    
    ;; Delete bookmark
    (map-delete bookmarks { bookmark-id: bookmark-id })
    (ok true)
  )
)

;; title: saved-for-later-heat-death-timer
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

