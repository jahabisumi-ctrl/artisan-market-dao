;; Artisan Market DAO - Decentralized Marketplace for Handmade Goods
;; A transparent platform connecting artisans with global buyers

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-not-artisan (err u106))
(define-constant err-product-inactive (err u107))
(define-constant err-insufficient-stock (err u108))
(define-constant err-proposal-not-found (err u109))
(define-constant err-already-voted (err u110))
(define-constant err-proposal-expired (err u111))
(define-constant err-proposal-active (err u112))
(define-constant err-proposal-not-passed (err u113))
(define-constant err-invalid-parameter (err u114))

;; Revenue split percentages (in basis points, 10000 = 100%)
(define-constant artisan-share u8500)  ;; 85%
(define-constant dao-treasury-share u1000)  ;; 10%
(define-constant platform-fee u500)  ;; 5%

;; Governance constants
(define-constant proposal-duration u1440)  ;; ~10 days in blocks
(define-constant voting-threshold u5000)  ;; 50% of votes needed

;; Data Variables
(define-data-var next-artisan-id uint u1)
(define-data-var next-product-id uint u1)
(define-data-var next-order-id uint u1)
(define-data-var next-proposal-id uint u1)
(define-data-var dao-treasury uint u0)
(define-data-var platform-treasury uint u0)
(define-data-var total-governance-tokens uint u0)

;; Data Maps

;; Artisan registry
(define-map artisans
  uint
  {
    wallet: principal,
    name: (string-ascii 50),
    bio: (string-utf8 500),
    verified: bool,
    active: bool,
    total-sales: uint,
    joined-at: uint
  }
)

;; Artisan lookup by wallet
(define-map artisan-by-wallet
  principal
  uint
)

;; Product catalog
(define-map products
  uint
  {
    artisan-id: uint,
    name: (string-utf8 100),
    description: (string-utf8 500),
    price: uint,
    stock: uint,
    sold: uint,
    active: bool,
    created-at: uint
  }
)

;; Order records
(define-map orders
  uint
  {
    product-id: uint,
    buyer: principal,
    artisan-id: uint,
    quantity: uint,
    total-price: uint,
    artisan-payment: uint,
    dao-fee: uint,
    platform-fee: uint,
    timestamp: uint
  }
)

;; Governance proposals
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-utf8 100),
    description: (string-utf8 500),
    proposal-type: (string-ascii 20),
    amount: uint,
    recipient: (optional principal),
    votes-for: uint,
    votes-against: uint,
    start-block: uint,
    end-block: uint,
    executed: bool,
    passed: bool
  }
)

;; Vote tracking
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, weight: uint }
)

;; Governance token balances
(define-map governance-tokens
  principal
  uint
)

;; Read-only functions

(define-read-only (get-artisan (artisan-id uint))
  (map-get? artisans artisan-id)
)

(define-read-only (get-artisan-by-wallet (wallet principal))
  (match (map-get? artisan-by-wallet wallet)
    id (map-get? artisans id)
    none
  )
)

(define-read-only (get-product (product-id uint))
  (map-get? products product-id)
)

(define-read-only (get-order (order-id uint))
  (map-get? orders order-id)
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-governance-tokens (wallet principal))
  (default-to u0 (map-get? governance-tokens wallet))
)

(define-read-only (get-dao-treasury)
  (var-get dao-treasury)
)

(define-read-only (get-platform-treasury)
  (var-get platform-treasury)
)

(define-read-only (get-total-governance-tokens)
  (var-get total-governance-tokens)
)

(define-read-only (calculate-revenue-split (total-amount uint))
  (let
    (
      (artisan-amount (/ (* total-amount artisan-share) u10000))
      (dao-amount (/ (* total-amount dao-treasury-share) u10000))
      (platform-amount (/ (* total-amount platform-fee) u10000))
    )
    {
      artisan: artisan-amount,
      dao: dao-amount,
      platform: platform-amount
    }
  )
)

(define-read-only (is-proposal-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
      (and
        (>= stacks-block-height (get start-block proposal))
        (<= stacks-block-height (get end-block proposal))
        (not (get executed proposal))
      )
    false
  )
)

;; Public functions

;; Artisan registration
(define-public (register-artisan (name (string-ascii 50)) (bio (string-utf8 500)))
  (let
    (
      (artisan-id (var-get next-artisan-id))
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? artisan-by-wallet caller)) err-already-exists)
    
    (map-set artisans
      artisan-id
      {
        wallet: caller,
        name: name,
        bio: bio,
        verified: true,
        active: true,
        total-sales: u0,
        joined-at: stacks-block-height
      }
    )
    
    (map-set artisan-by-wallet caller artisan-id)
    
    ;; Award governance tokens for joining (100 tokens)
    (map-set governance-tokens caller u100)
    (var-set total-governance-tokens (+ (var-get total-governance-tokens) u100))
    
    (var-set next-artisan-id (+ artisan-id u1))
    (ok artisan-id)
  )
)

;; Create product listing
(define-public (create-product
    (name (string-utf8 100))
    (description (string-utf8 500))
    (price uint)
    (stock uint)
  )
  (let
    (
      (product-id (var-get next-product-id))
      (caller tx-sender)
      (artisan-id-opt (map-get? artisan-by-wallet caller))
    )
    (asserts! (is-some artisan-id-opt) err-not-artisan)
    (asserts! (> price u0) err-invalid-amount)
    (asserts! (> stock u0) err-invalid-parameter)
    
    (let
      ((artisan-id (unwrap-panic artisan-id-opt)))
      
      (map-set products
        product-id
        {
          artisan-id: artisan-id,
          name: name,
          description: description,
          price: price,
          stock: stock,
          sold: u0,
          active: true,
          created-at: stacks-block-height
        }
      )
      
      (var-set next-product-id (+ product-id u1))
      (ok product-id)
    )
  )
)

;; Purchase product
(define-public (purchase-product (product-id uint) (quantity uint))
  (let
    (
      (product (unwrap! (map-get? products product-id) err-not-found))
      (buyer tx-sender)
      (artisan-info (unwrap! (map-get? artisans (get artisan-id product)) err-not-found))
      (total-price (* (get price product) quantity))
      (order-id (var-get next-order-id))
    )
    ;; Validations
    (asserts! (get active product) err-product-inactive)
    (asserts! (>= (get stock product) quantity) err-insufficient-stock)
    (asserts! (> quantity u0) err-invalid-amount)
    
    ;; Calculate revenue split
    (let
      (
        (split (calculate-revenue-split total-price))
        (artisan-payment (get artisan split))
        (dao-payment (get dao split))
        (platform-payment (get platform split))
      )
      
      ;; Transfer payment to artisan
      (try! (stx-transfer? artisan-payment buyer (get wallet artisan-info)))
      
      ;; Update treasuries
      (var-set dao-treasury (+ (var-get dao-treasury) dao-payment))
      (var-set platform-treasury (+ (var-get platform-treasury) platform-payment))
      
      ;; Update product stock
      (map-set products
        product-id
        (merge product {
          stock: (- (get stock product) quantity),
          sold: (+ (get sold product) quantity)
        })
      )
      
      ;; Update artisan stats
      (map-set artisans
        (get artisan-id product)
        (merge artisan-info {
          total-sales: (+ (get total-sales artisan-info) quantity)
        })
      )
      
      ;; Record order
      (map-set orders
        order-id
        {
          product-id: product-id,
          buyer: buyer,
          artisan-id: (get artisan-id product),
          quantity: quantity,
          total-price: total-price,
          artisan-payment: artisan-payment,
          dao-fee: dao-payment,
          platform-fee: platform-payment,
          timestamp: stacks-block-height
        }
      )
      
      ;; Award governance tokens to buyer (1 token per purchase)
      (let
        ((current-tokens (get-governance-tokens buyer)))
        (map-set governance-tokens buyer (+ current-tokens u1))
        (var-set total-governance-tokens (+ (var-get total-governance-tokens) u1))
      )
      
      (var-set next-order-id (+ order-id u1))
      (ok order-id)
    )
  )
)

;; Update product stock
(define-public (update-product-stock (product-id uint) (new-stock uint))
  (let
    (
      (product (unwrap! (map-get? products product-id) err-not-found))
      (caller tx-sender)
      (artisan-id-opt (map-get? artisan-by-wallet caller))
    )
    (asserts! (is-some artisan-id-opt) err-not-artisan)
    (asserts! (is-eq (get artisan-id product) (unwrap-panic artisan-id-opt)) err-unauthorized)
    
    (map-set products
      product-id
      (merge product { stock: new-stock })
    )
    (ok true)
  )
)

;; Update product price
(define-public (update-product-price (product-id uint) (new-price uint))
  (let
    (
      (product (unwrap! (map-get? products product-id) err-not-found))
      (caller tx-sender)
      (artisan-id-opt (map-get? artisan-by-wallet caller))
    )
    (asserts! (is-some artisan-id-opt) err-not-artisan)
    (asserts! (is-eq (get artisan-id product) (unwrap-panic artisan-id-opt)) err-unauthorized)
    (asserts! (> new-price u0) err-invalid-amount)
    
    (map-set products
      product-id
      (merge product { price: new-price })
    )
    (ok true)
  )
)

;; Toggle product active status
(define-public (toggle-product-status (product-id uint))
  (let
    (
      (product (unwrap! (map-get? products product-id) err-not-found))
      (caller tx-sender)
      (artisan-id-opt (map-get? artisan-by-wallet caller))
    )
    (asserts! (is-some artisan-id-opt) err-not-artisan)
    (asserts! (is-eq (get artisan-id product) (unwrap-panic artisan-id-opt)) err-unauthorized)
    
    (map-set products
      product-id
      (merge product { active: (not (get active product)) })
    )
    (ok true)
  )
)

;; Create governance proposal
(define-public (create-proposal
    (title (string-utf8 100))
    (description (string-utf8 500))
    (proposal-type (string-ascii 20))
    (amount uint)
    (recipient (optional principal))
  )
  (let
    (
      (proposal-id (var-get next-proposal-id))
      (caller tx-sender)
      (caller-tokens (get-governance-tokens caller))
    )
    ;; Require at least 10 governance tokens to create proposal
    (asserts! (>= caller-tokens u10) err-unauthorized)
    
    (map-set proposals
      proposal-id
      {
        proposer: caller,
        title: title,
        description: description,
        proposal-type: proposal-type,
        amount: amount,
        recipient: recipient,
        votes-for: u0,
        votes-against: u0,
        start-block: stacks-block-height,
        end-block: (+ stacks-block-height proposal-duration),
        executed: false,
        passed: false
      }
    )
    
    (var-set next-proposal-id (+ proposal-id u1))
    (ok proposal-id)
  )
)

;; Vote on proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (caller tx-sender)
      (voter-tokens (get-governance-tokens caller))
    )
    ;; Validations
    (asserts! (> voter-tokens u0) err-unauthorized)
    (asserts! (is-proposal-active proposal-id) err-proposal-expired)
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: caller })) err-already-voted)
    
    ;; Record vote
    (map-set votes
      { proposal-id: proposal-id, voter: caller }
      { vote: vote-for, weight: voter-tokens }
    )
    
    ;; Update proposal vote counts
    (let
      (
        (new-for (if vote-for
                    (+ (get votes-for proposal) voter-tokens)
                    (get votes-for proposal)))
        (new-against (if vote-for
                        (get votes-against proposal)
                        (+ (get votes-against proposal) voter-tokens)))
      )
      (map-set proposals
        proposal-id
        (merge proposal { votes-for: new-for, votes-against: new-against })
      )
    )
    
    (ok true)
  )
)

;; Execute passed proposal
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
      (total-tokens (var-get total-governance-tokens))
    )
    ;; Validations
    (asserts! (not (is-proposal-active proposal-id)) err-proposal-active)
    (asserts! (not (get executed proposal)) err-already-exists)
    
    ;; Check if proposal passed (votes-for > 50% of total votes)
    (let
      (
        (passed (and
          (> total-votes u0)
          (>= (* (get votes-for proposal) u10000) (* total-votes voting-threshold))
        ))
      )
      
      (if passed
        (begin
          ;; Execute based on proposal type
          (if (is-eq (get proposal-type proposal) "treasury-spend")
            (begin
              (asserts! (<= (get amount proposal) (var-get dao-treasury)) err-insufficient-funds)
              (asserts! (is-some (get recipient proposal)) err-invalid-parameter)
              
              (try! (as-contract (stx-transfer?
                (get amount proposal)
                tx-sender
                (unwrap-panic (get recipient proposal))
              )))
              
              (var-set dao-treasury (- (var-get dao-treasury) (get amount proposal)))
            )
            true
          )
          
          (map-set proposals
            proposal-id
            (merge proposal { executed: true, passed: true })
          )
          (ok true)
        )
        (begin
          (map-set proposals
            proposal-id
            (merge proposal { executed: true, passed: false })
          )
          (ok false)
        )
      )
    )
  )
)

;; Withdraw platform fees (owner only)
(define-public (withdraw-platform-fees (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= amount (var-get platform-treasury)) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    (var-set platform-treasury (- (var-get platform-treasury) amount))
    (ok true)
  )
)

;; title: artisan-market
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

