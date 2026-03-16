;; PatentX - Blockchain-Based AI Patent Registry
;; A decentralized system for timestamping and managing intellectual property patents

;; Error constants
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-PATENT-NOT-FOUND (err u101))
(define-constant ERR-INVALID-PATENT-ID (err u102))
(define-constant ERR-PATENT-ALREADY-EXISTS (err u103))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u104))
(define-constant ERR-INVALID-INPUT (err u105))
(define-constant ERR-TRANSFER-FAILED (err u106))
(define-constant ERR-INVALID-STATUS (err u107))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant REGISTRATION-FEE u1000000) ;; 1 STX in microSTX
(define-constant TRANSFER-FEE u500000) ;; 0.5 STX in microSTX
(define-constant MAX-STRING-LENGTH u256)
(define-constant MAX-PATENTS-PER-USER u1000)

;; Patent status constants
(define-constant STATUS-PENDING "pending")
(define-constant STATUS-APPROVED "approved")
(define-constant STATUS-REJECTED "rejected")
(define-constant STATUS-EXPIRED "expired")

;; Data variables
(define-data-var next-patent-id uint u1)
(define-data-var total-patents uint u0)
(define-data-var registration-fee uint REGISTRATION-FEE)
(define-data-var transfer-fee uint TRANSFER-FEE)
(define-data-var contract-paused bool false)

;; Data structures
(define-map patents
  uint ;; patent-id
  {
    owner: principal,
    title: (string-ascii 256),
    description: (string-ascii 1024),
    ipfs-hash: (string-ascii 64),
    category: (string-ascii 64),
    registration-height: uint,
    registration-timestamp: uint,
    status: (string-ascii 16),
    transfer-count: uint,
    last-updated: uint
  }
)

(define-map patent-ownership
  { owner: principal }
  { patent-ids: (list 1000 uint), count: uint }
)

(define-map patent-transfers
  uint ;; patent-id
  {
    from: principal,
    to: principal,
    transfer-height: uint,
    transfer-fee-paid: uint
  }
)

(define-map category-counts
  (string-ascii 64) ;; category
  uint ;; count
)

(define-map user-stats
  principal
  {
    patents-registered: uint,
    patents-transferred: uint,
    total-fees-paid: uint,
    last-activity: uint
  }
)

;; Private functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-patent-owner (patent-id uint) (user principal))
  (match (map-get? patents patent-id)
    patent (is-eq (get owner patent) user)
    false
  )
)

(define-private (validate-string-length (str (string-ascii 256)))
  (<= (len str) MAX-STRING-LENGTH)
)

(define-private (validate-ipfs-hash (hash (string-ascii 64)))
  (and
    (>= (len hash) u46) ;; Minimum IPFS hash length
    (<= (len hash) u64)  ;; Maximum allowed length
  )
)

(define-private (increment-category-count (category (string-ascii 64)))
  (let ((current-count (default-to u0 (map-get? category-counts category))))
    (map-set category-counts category (+ current-count u1))
  )
)

(define-private (update-user-stats (user principal) (fee uint))
  (let ((current-stats (default-to
    { patents-registered: u0, patents-transferred: u0, total-fees-paid: u0, last-activity: u0 }
    (map-get? user-stats user)
  )))
    (map-set user-stats user {
      patents-registered: (+ (get patents-registered current-stats) u1),
      patents-transferred: (get patents-transferred current-stats),
      total-fees-paid: (+ (get total-fees-paid current-stats) fee),
      last-activity: stacks-block-height
    })
  )
)

(define-private (add-patent-to-owner (owner principal) (patent-id uint))
  (let (
    (current-ownership (default-to { patent-ids: (list), count: u0 } 
                       (map-get? patent-ownership { owner: owner })))
    (current-ids (get patent-ids current-ownership))
    (current-count (get count current-ownership))
  )
    (if (< current-count MAX-PATENTS-PER-USER)
      (map-set patent-ownership 
        { owner: owner }
        { 
          patent-ids: (unwrap-panic (as-max-len? (append current-ids patent-id) u1000)),
          count: (+ current-count u1) 
        }
      )
      false
    )
  )
)

(define-private (remove-patent-from-owner (owner principal) (patent-id uint))
  (match (map-get? patent-ownership { owner: owner })
    ownership
      (let (
        (current-ids (get patent-ids ownership))
        (filtered-ids (filter is-not-target-id current-ids))
      )
        (map-set patent-ownership
          { owner: owner }
          {
            patent-ids: filtered-ids,
            count: (- (get count ownership) u1)
          }
        )
      )
    false
  )
)

(define-private (is-not-target-id (id uint))
  (not (is-eq id (var-get next-patent-id)))
)

;; Read-only functions
(define-read-only (get-patent (patent-id uint))
  (map-get? patents patent-id)
)

(define-read-only (get-patent-owner (patent-id uint))
  (match (map-get? patents patent-id)
    patent (some (get owner patent))
    none
  )
)

(define-read-only (get-patents-by-owner (owner principal))
  (map-get? patent-ownership { owner: owner })
)

(define-read-only (get-total-patents)
  (var-get total-patents)
)

(define-read-only (get-next-patent-id)
  (var-get next-patent-id)
)

(define-read-only (get-registration-fee)
  (var-get registration-fee)
)

(define-read-only (get-transfer-fee)
  (var-get transfer-fee)
)

(define-read-only (get-contract-info)
  {
    total-patents: (var-get total-patents),
    next-patent-id: (var-get next-patent-id),
    registration-fee: (var-get registration-fee),
    transfer-fee: (var-get transfer-fee),
    contract-paused: (var-get contract-paused),
    contract-owner: CONTRACT-OWNER
  }
)

(define-read-only (get-category-count (category (string-ascii 64)))
  (default-to u0 (map-get? category-counts category))
)

(define-read-only (get-user-stats (user principal))
  (map-get? user-stats user)
)

(define-read-only (get-patent-transfer-info (patent-id uint))
  (map-get? patent-transfers patent-id)
)

(define-read-only (is-contract-paused)
  (var-get contract-paused)
)

;; Public functions
(define-public (register-patent 
  (title (string-ascii 256))
  (description (string-ascii 1024))
  (ipfs-hash (string-ascii 64))
  (category (string-ascii 64))
)
  (let (
    (patent-id (var-get next-patent-id))
    (fee (var-get registration-fee))
  )
    ;; Validate inputs
    (asserts! (not (var-get contract-paused)) (err u999))
    (asserts! (> (len title) u0) ERR-INVALID-INPUT)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)
    (asserts! (validate-string-length title) ERR-INVALID-INPUT)
    (asserts! (validate-ipfs-hash ipfs-hash) ERR-INVALID-INPUT)
    (asserts! (> (len category) u0) ERR-INVALID-INPUT)
    
    ;; Process payment
    (try! (stx-transfer? fee tx-sender CONTRACT-OWNER))
    
    ;; Create patent record
    (map-set patents patent-id {
      owner: tx-sender,
      title: title,
      description: description,
      ipfs-hash: ipfs-hash,
      category: category,
      registration-height: stacks-block-height,
      registration-timestamp: stacks-block-height,
      status: STATUS-PENDING,
      transfer-count: u0,
      last-updated: stacks-block-height
    })
    
    ;; Update ownership tracking
    (add-patent-to-owner tx-sender patent-id)
    
    ;; Update counters and stats
    (var-set next-patent-id (+ patent-id u1))
    (var-set total-patents (+ (var-get total-patents) u1))
    (increment-category-count category)
    (update-user-stats tx-sender fee)
    
    (ok patent-id)
  )
)

(define-public (transfer-patent (patent-id uint) (new-owner principal))
  (let (
    (fee (var-get transfer-fee))
    (current-patent (unwrap! (map-get? patents patent-id) ERR-PATENT-NOT-FOUND))
  )
    ;; Validate transfer
    (asserts! (not (var-get contract-paused)) (err u999))
    (asserts! (is-patent-owner patent-id tx-sender) ERR-UNAUTHORIZED)
    (asserts! (not (is-eq tx-sender new-owner)) ERR-INVALID-INPUT)
    
    ;; Process payment
    (try! (stx-transfer? fee tx-sender CONTRACT-OWNER))
    
    ;; Update patent ownership
    (map-set patents patent-id (merge current-patent {
      owner: new-owner,
      transfer-count: (+ (get transfer-count current-patent) u1),
      last-updated: stacks-block-height
    }))
    
    ;; Update ownership tracking
    (remove-patent-from-owner tx-sender patent-id)
    (add-patent-to-owner new-owner patent-id)
    
    ;; Record transfer
    (map-set patent-transfers patent-id {
      from: tx-sender,
      to: new-owner,
      transfer-height: stacks-block-height,
      transfer-fee-paid: fee
    })
    
    ;; Update user stats
    (match (map-get? user-stats tx-sender)
      stats (map-set user-stats tx-sender (merge stats {
        patents-transferred: (+ (get patents-transferred stats) u1),
        total-fees-paid: (+ (get total-fees-paid stats) fee),
        last-activity: stacks-block-height
      }))
      false
    )
    
    (ok true)
  )
)

(define-public (update-patent-status (patent-id uint) (new-status (string-ascii 16)))
  (let (
    (current-patent (unwrap! (map-get? patents patent-id) ERR-PATENT-NOT-FOUND))
  )
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
    (asserts! (or 
      (is-eq new-status STATUS-PENDING)
      (is-eq new-status STATUS-APPROVED)
      (is-eq new-status STATUS-REJECTED)
      (is-eq new-status STATUS-EXPIRED)
    ) ERR-INVALID-STATUS)
    
    (map-set patents patent-id (merge current-patent {
      status: new-status,
      last-updated: stacks-block-height
    }))
    
    (ok true)
  )
)

;; Administrative functions
(define-public (set-registration-fee (new-fee uint))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
    (var-set registration-fee new-fee)
    (ok true)
  )
)

(define-public (set-transfer-fee (new-fee uint))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
    (var-set transfer-fee new-fee)
    (ok true)
  )
)

(define-public (toggle-contract-pause)
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))
  )
)

(define-public (withdraw-fees (amount uint) (recipient principal))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
    (try! (stx-transfer? amount (as-contract tx-sender) recipient))
    (ok true)
  )
)
