;; PartX - Decentralized Spare Parts Market
;; A blockchain-based marketplace for verified automotive spare parts

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PART-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-PRICE (err u103))
(define-constant ERR-PART-NOT-AVAILABLE (err u104))
(define-constant ERR-INSUFFICIENT-FUNDS (err u105))
(define-constant ERR-TRANSACTION-NOT-FOUND (err u106))
(define-constant ERR-INVALID-STATUS (err u107))
(define-constant ERR-NOT-BUYER (err u108))
(define-constant ERR-NOT-SELLER (err u109))
(define-constant ERR-ALREADY-RATED (err u110))
(define-constant ERR-INVALID-RATING (err u111))
(define-constant ERR-ALREADY-VERIFIED (err u112))
(define-constant ERR-DISPUTE-NOT-FOUND (err u113))
(define-constant ERR-INVALID-CONDITION (err u114))
(define-constant ERR-PART-SOLD (err u115))

;; Data Variables
(define-data-var part-id-nonce uint u0)
(define-data-var transaction-id-nonce uint u0)
(define-data-var dispute-id-nonce uint u0)

;; Data Maps

;; Part Information
(define-map parts
  { part-id: uint }
  {
    seller: principal,
    name: (string-ascii 100),
    category: (string-ascii 50),
    manufacturer: (string-ascii 100),
    condition: (string-ascii 20),
    price: uint,
    is-available: bool,
    is-verified: bool,
    verified-at: (optional uint),
    registered-at: uint,
    total-ratings: uint,
    rating-sum: uint,
    rating-count: uint
  }
)

;; Seller Information
(define-map sellers
  { seller: principal }
  {
    total-sales: uint,
    total-listings: uint,
    reputation-score: uint,
    is-verified: bool,
    joined-at: uint
  }
)

;; Transaction Information
(define-map transactions
  { transaction-id: uint }
  {
    part-id: uint,
    buyer: principal,
    seller: principal,
    amount: uint,
    status: (string-ascii 20),
    created-at: uint,
    completed-at: (optional uint),
    is-disputed: bool
  }
)

;; Escrow Holdings
(define-map escrow
  { transaction-id: uint }
  {
    amount: uint,
    is-locked: bool
  }
)

;; Ratings
(define-map part-ratings
  { part-id: uint, buyer: principal }
  {
    rating: uint,
    comment: (string-ascii 200),
    rated-at: uint
  }
)

;; Disputes
(define-map disputes
  { dispute-id: uint }
  {
    transaction-id: uint,
    raised-by: principal,
    reason: (string-ascii 200),
    status: (string-ascii 20),
    resolution: (optional (string-ascii 200)),
    created-at: uint,
    resolved-at: (optional uint)
  }
)

;; Verification Records
(define-map verification-history
  { part-id: uint }
  {
    verified-by: principal,
    verification-notes: (string-ascii 200),
    verified-at: uint
  }
)

;; Private Functions

(define-private (is-valid-condition (condition (string-ascii 20)))
  (or
    (is-eq condition "new")
    (is-eq condition "used-excellent")
    (is-eq condition "used-good")
    (is-eq condition "used-fair")
    (is-eq condition "refurbished")
  )
)

(define-private (calculate-reputation (seller principal))
  (let
    (
      (seller-data (default-to 
        { total-sales: u0, total-listings: u0, reputation-score: u0, is-verified: false, joined-at: u0 }
        (map-get? sellers { seller: seller })
      ))
    )
    (get reputation-score seller-data)
  )
)

(define-private (update-seller-stats (seller principal) (increment-sales bool))
  (let
    (
      (current-data (default-to 
        { total-sales: u0, total-listings: u0, reputation-score: u0, is-verified: false, joined-at: u0 }
        (map-get? sellers { seller: seller })
      ))
      (new-sales (if increment-sales (+ (get total-sales current-data) u1) (get total-sales current-data)))
      (new-reputation (if increment-sales (+ (get reputation-score current-data) u10) (get reputation-score current-data)))
    )
    (map-set sellers
      { seller: seller }
      (merge current-data {
        total-sales: new-sales,
        reputation-score: new-reputation
      })
    )
  )
)

;; Public Functions

;; Register a new spare part
(define-public (register-part 
  (name (string-ascii 100))
  (category (string-ascii 50))
  (manufacturer (string-ascii 100))
  (condition (string-ascii 20))
  (price uint)
)
  (let
    (
      (new-part-id (+ (var-get part-id-nonce) u1))
      (seller tx-sender)
    )
    (asserts! (> price u0) ERR-INVALID-PRICE)
    (asserts! (is-valid-condition condition) ERR-INVALID-CONDITION)
    
    ;; Initialize seller if new
    (if (is-none (map-get? sellers { seller: seller }))
      (map-set sellers
        { seller: seller }
        {
          total-sales: u0,
          total-listings: u1,
          reputation-score: u0,
          is-verified: false,
          joined-at: stacks-block-height
        }
      )
      (let
        (
          (seller-data (unwrap-panic (map-get? sellers { seller: seller })))
        )
        (map-set sellers
          { seller: seller }
          (merge seller-data { total-listings: (+ (get total-listings seller-data) u1) })
        )
      )
    )
    
    ;; Create part listing
    (map-set parts
      { part-id: new-part-id }
      {
        seller: seller,
        name: name,
        category: category,
        manufacturer: manufacturer,
        condition: condition,
        price: price,
        is-available: true,
        is-verified: false,
        verified-at: none,
        registered-at: stacks-block-height,
        total-ratings: u0,
        rating-sum: u0,
        rating-count: u0
      }
    )
    
    (var-set part-id-nonce new-part-id)
    (ok new-part-id)
  )
)

;; Update part price
(define-public (update-part-price (part-id uint) (new-price uint))
  (let
    (
      (part (unwrap! (map-get? parts { part-id: part-id }) ERR-PART-NOT-FOUND))
    )
    (asserts! (is-eq (get seller part) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> new-price u0) ERR-INVALID-PRICE)
    (asserts! (get is-available part) ERR-PART-NOT-AVAILABLE)
    
    (map-set parts
      { part-id: part-id }
      (merge part { price: new-price })
    )
    (ok true)
  )
)

;; Remove part from marketplace
(define-public (remove-part (part-id uint))
  (let
    (
      (part (unwrap! (map-get? parts { part-id: part-id }) ERR-PART-NOT-FOUND))
    )
    (asserts! (is-eq (get seller part) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (get is-available part) ERR-PART-NOT-AVAILABLE)
    
    (map-set parts
      { part-id: part-id }
      (merge part { is-available: false })
    )
    (ok true)
  )
)

;; Verify a part (admin only)
(define-public (verify-part (part-id uint) (notes (string-ascii 200)))
  (let
    (
      (part (unwrap! (map-get? parts { part-id: part-id }) ERR-PART-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (not (get is-verified part)) ERR-ALREADY-VERIFIED)
    
    (map-set parts
      { part-id: part-id }
      (merge part {
        is-verified: true,
        verified-at: (some stacks-block-height)
      })
    )
    
    (map-set verification-history
      { part-id: part-id }
      {
        verified-by: tx-sender,
        verification-notes: notes,
        verified-at: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Purchase a part with escrow
(define-public (purchase-part (part-id uint))
  (let
    (
      (part (unwrap! (map-get? parts { part-id: part-id }) ERR-PART-NOT-FOUND))
      (buyer tx-sender)
      (seller (get seller part))
      (price (get price part))
      (new-transaction-id (+ (var-get transaction-id-nonce) u1))
    )
    (asserts! (get is-available part) ERR-PART-NOT-AVAILABLE)
    (asserts! (not (is-eq buyer seller)) ERR-NOT-AUTHORIZED)
    
    ;; Transfer funds to escrow (simulated)
    (try! (stx-transfer? price buyer (as-contract tx-sender)))
    
    ;; Create transaction record
    (map-set transactions
      { transaction-id: new-transaction-id }
      {
        part-id: part-id,
        buyer: buyer,
        seller: seller,
        amount: price,
        status: "in-escrow",
        created-at: stacks-block-height,
        completed-at: none,
        is-disputed: false
      }
    )
    
    ;; Lock funds in escrow
    (map-set escrow
      { transaction-id: new-transaction-id }
      {
        amount: price,
        is-locked: true
      }
    )
    
    ;; Mark part as sold
    (map-set parts
      { part-id: part-id }
      (merge part { is-available: false })
    )
    
    (var-set transaction-id-nonce new-transaction-id)
    (ok new-transaction-id)
  )
)

;; Confirm delivery and release payment
(define-public (confirm-delivery (transaction-id uint))
  (let
    (
      (transaction (unwrap! (map-get? transactions { transaction-id: transaction-id }) ERR-TRANSACTION-NOT-FOUND))
      (escrow-data (unwrap! (map-get? escrow { transaction-id: transaction-id }) ERR-TRANSACTION-NOT-FOUND))
      (buyer (get buyer transaction))
      (seller (get seller transaction))
      (amount (get amount transaction))
    )
    (asserts! (is-eq tx-sender buyer) ERR-NOT-BUYER)
    (asserts! (is-eq (get status transaction) "in-escrow") ERR-INVALID-STATUS)
    (asserts! (get is-locked escrow-data) ERR-INVALID-STATUS)
    
    ;; Release payment to seller
    (try! (as-contract (stx-transfer? amount tx-sender seller)))
    
    ;; Update transaction status
    (map-set transactions
      { transaction-id: transaction-id }
      (merge transaction {
        status: "completed",
        completed-at: (some stacks-block-height)
      })
    )
    
    ;; Unlock escrow
    (map-set escrow
      { transaction-id: transaction-id }
      (merge escrow-data { is-locked: false })
    )
    
    ;; Update seller stats
    (update-seller-stats seller true)
    
    (ok true)
  )
)

;; Rate a purchased part
(define-public (rate-part (part-id uint) (rating uint) (comment (string-ascii 200)))
  (let
    (
      (part (unwrap! (map-get? parts { part-id: part-id }) ERR-PART-NOT-FOUND))
      (buyer tx-sender)
    )
    (asserts! (and (>= rating u1) (<= rating u5)) ERR-INVALID-RATING)
    (asserts! (is-none (map-get? part-ratings { part-id: part-id, buyer: buyer })) ERR-ALREADY-RATED)
    
    ;; Add rating
    (map-set part-ratings
      { part-id: part-id, buyer: buyer }
      {
        rating: rating,
        comment: comment,
        rated-at: stacks-block-height
      }
    )
    
    ;; Update part rating stats
    (map-set parts
      { part-id: part-id }
      (merge part {
        rating-sum: (+ (get rating-sum part) rating),
        rating-count: (+ (get rating-count part) u1),
        total-ratings: (+ (get total-ratings part) u1)
      })
    )
    
    (ok true)
  )
)

;; Raise a dispute
(define-public (dispute-transaction (transaction-id uint) (reason (string-ascii 200)))
  (let
    (
      (transaction (unwrap! (map-get? transactions { transaction-id: transaction-id }) ERR-TRANSACTION-NOT-FOUND))
      (buyer (get buyer transaction))
      (new-dispute-id (+ (var-get dispute-id-nonce) u1))
    )
    (asserts! (is-eq tx-sender buyer) ERR-NOT-BUYER)
    (asserts! (is-eq (get status transaction) "in-escrow") ERR-INVALID-STATUS)
    (asserts! (not (get is-disputed transaction)) ERR-ALREADY-EXISTS)
    
    ;; Create dispute
    (map-set disputes
      { dispute-id: new-dispute-id }
      {
        transaction-id: transaction-id,
        raised-by: buyer,
        reason: reason,
        status: "open",
        resolution: none,
        created-at: stacks-block-height,
        resolved-at: none
      }
    )
    
    ;; Mark transaction as disputed
    (map-set transactions
      { transaction-id: transaction-id }
      (merge transaction { is-disputed: true })
    )
    
    (var-set dispute-id-nonce new-dispute-id)
    (ok new-dispute-id)
  )
)

;; Resolve dispute (admin only)
(define-public (resolve-dispute 
  (dispute-id uint)
  (resolution (string-ascii 200))
  (refund-buyer bool)
)
  (let
    (
      (dispute (unwrap! (map-get? disputes { dispute-id: dispute-id }) ERR-DISPUTE-NOT-FOUND))
      (transaction-id (get transaction-id dispute))
      (transaction (unwrap! (map-get? transactions { transaction-id: transaction-id }) ERR-TRANSACTION-NOT-FOUND))
      (escrow-data (unwrap! (map-get? escrow { transaction-id: transaction-id }) ERR-TRANSACTION-NOT-FOUND))
      (buyer (get buyer transaction))
      (seller (get seller transaction))
      (amount (get amount transaction))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status dispute) "open") ERR-INVALID-STATUS)
    
    ;; Resolve dispute
    (map-set disputes
      { dispute-id: dispute-id }
      (merge dispute {
        status: "resolved",
        resolution: (some resolution),
        resolved-at: (some stacks-block-height)
      })
    )
    
    ;; Handle refund or payment
    (if refund-buyer
      (begin
        (try! (as-contract (stx-transfer? amount tx-sender buyer)))
        (map-set transactions
          { transaction-id: transaction-id }
          (merge transaction {
            status: "refunded",
            completed-at: (some stacks-block-height)
          })
        )
      )
      (begin
        (try! (as-contract (stx-transfer? amount tx-sender seller)))
        (map-set transactions
          { transaction-id: transaction-id }
          (merge transaction {
            status: "completed",
            completed-at: (some stacks-block-height)
          })
        )
        (update-seller-stats seller true)
      )
    )
    
    ;; Unlock escrow
    (map-set escrow
      { transaction-id: transaction-id }
      (merge escrow-data { is-locked: false })
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get part details
(define-read-only (get-part-details (part-id uint))
  (map-get? parts { part-id: part-id })
)

;; Get seller information
(define-read-only (get-seller-info (seller principal))
  (map-get? sellers { seller: seller })
)

;; Get seller reputation
(define-read-only (get-seller-reputation (seller principal))
  (ok (calculate-reputation seller))
)

;; Get transaction details
(define-read-only (get-transaction-status (transaction-id uint))
  (map-get? transactions { transaction-id: transaction-id })
)

;; Get escrow status
(define-read-only (get-escrow-status (transaction-id uint))
  (map-get? escrow { transaction-id: transaction-id })
)

;; Check if part is verified
(define-read-only (is-part-verified (part-id uint))
  (match (map-get? parts { part-id: part-id })
    part (ok (get is-verified part))
    ERR-PART-NOT-FOUND
  )
)

;; Get part rating
(define-read-only (get-part-rating (part-id uint))
  (match (map-get? parts { part-id: part-id })
    part 
      (if (> (get rating-count part) u0)
        (ok (/ (get rating-sum part) (get rating-count part)))
        (ok u0)
      )
    ERR-PART-NOT-FOUND
  )
)

;; Get user's rating for a part
(define-read-only (get-user-rating (part-id uint) (buyer principal))
  (map-get? part-ratings { part-id: part-id, buyer: buyer })
)

;; Get dispute details
(define-read-only (get-dispute-details (dispute-id uint))
  (map-get? disputes { dispute-id: dispute-id })
)

;; Get verification history
(define-read-only (get-verification-history (part-id uint))
  (map-get? verification-history { part-id: part-id })
)

;; Get current part ID nonce
(define-read-only (get-part-id-nonce)
  (ok (var-get part-id-nonce))
)

;; Get current transaction ID nonce
(define-read-only (get-transaction-id-nonce)
  (ok (var-get transaction-id-nonce))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok CONTRACT-OWNER)
)

;; title: partx-market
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

