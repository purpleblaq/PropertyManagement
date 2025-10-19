;; PropertyManagement - Multi-signature Wallet for Rental Property Funds
;; A smart contract requiring both owner and manager approval for fund withdrawals

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-transaction-not-found (err u104))
(define-constant err-already-approved (err u105))
(define-constant err-already-executed (err u106))
(define-constant err-not-enough-approvals (err u107))
(define-constant err-invalid-manager (err u108))

;; Data Variables
(define-data-var property-owner principal contract-owner)
(define-data-var property-manager principal contract-owner)
(define-data-var transaction-nonce uint u0)

;; Data Maps
;; Stores pending withdrawal transactions
(define-map transactions
  { tx-id: uint }
  {
    recipient: principal,
    amount: uint,
    executed: bool,
    owner-approved: bool,
    manager-approved: bool,
    created-at: uint
  }
)

;; Public Functions

;; Initialize the contract with owner and manager
(define-public (initialize (owner principal) (manager principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set property-owner owner)
    (var-set property-manager manager)
    (ok true)
  )
)

;; Update property manager (only owner can do this)
(define-public (set-manager (new-manager principal))
  (begin
    (asserts! (is-eq tx-sender (var-get property-owner)) err-owner-only)
    (var-set property-manager new-manager)
    (ok true)
  )
)

;; Deposit funds into the contract
(define-public (deposit (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (ok true)
  )
)

;; Create a withdrawal request
(define-public (create-withdrawal (recipient principal) (amount uint))
  (let
    (
      (current-nonce (var-get transaction-nonce))
      (sender tx-sender)
    )
    (asserts! (or
                (is-eq sender (var-get property-owner))
                (is-eq sender (var-get property-manager))
              ) err-not-authorized)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= (stx-get-balance (as-contract tx-sender)) amount) err-insufficient-balance)

    ;; Create transaction with initial approval from creator
    (map-set transactions
      { tx-id: current-nonce }
      {
        recipient: recipient,
        amount: amount,
        executed: false,
        owner-approved: (is-eq sender (var-get property-owner)),
        manager-approved: (is-eq sender (var-get property-manager)),
        created-at: block-height
      }
    )

    (var-set transaction-nonce (+ current-nonce u1))
    (ok current-nonce)
  )
)

;; Approve a withdrawal transaction
(define-public (approve-withdrawal (tx-id uint))
  (let
    (
      (tx (unwrap! (map-get? transactions { tx-id: tx-id }) err-transaction-not-found))
      (sender tx-sender)
    )
    (asserts! (not (get executed tx)) err-already-executed)
    (asserts! (or
                (is-eq sender (var-get property-owner))
                (is-eq sender (var-get property-manager))
              ) err-not-authorized)

    ;; Check if owner is approving
    (if (is-eq sender (var-get property-owner))
      (begin
        (asserts! (not (get owner-approved tx)) err-already-approved)
        (map-set transactions
          { tx-id: tx-id }
          (merge tx { owner-approved: true })
        )
        (ok true)
      )
      ;; Manager is approving
      (begin
        (asserts! (not (get manager-approved tx)) err-already-approved)
        (map-set transactions
          { tx-id: tx-id }
          (merge tx { manager-approved: true })
        )
        (ok true)
      )
    )
  )
)

;; Execute a withdrawal transaction (requires both approvals)
(define-public (execute-withdrawal (tx-id uint))
  (let
    (
      (tx (unwrap! (map-get? transactions { tx-id: tx-id }) err-transaction-not-found))
    )
    (asserts! (not (get executed tx)) err-already-executed)
    (asserts! (get owner-approved tx) err-not-enough-approvals)
    (asserts! (get manager-approved tx) err-not-enough-approvals)
    (asserts! (>= (stx-get-balance (as-contract tx-sender)) (get amount tx)) err-insufficient-balance)

    ;; Execute the transfer
    (try! (as-contract (stx-transfer? (get amount tx) tx-sender (get recipient tx))))

    ;; Mark transaction as executed
    (map-set transactions
      { tx-id: tx-id }
      (merge tx { executed: true })
    )

    (ok true)
  )
)

;; Read-Only Functions

;; Get contract balance
(define-read-only (get-balance)
  (ok (stx-get-balance (as-contract tx-sender)))
)

;; Get property owner
(define-read-only (get-owner)
  (ok (var-get property-owner))
)

;; Get property manager
(define-read-only (get-manager)
  (ok (var-get property-manager))
)

;; Get transaction details
(define-read-only (get-transaction (tx-id uint))
  (ok (map-get? transactions { tx-id: tx-id }))
)

;; Get current transaction nonce
(define-read-only (get-transaction-nonce)
  (ok (var-get transaction-nonce))
)

;; Check if a transaction is fully approved
(define-read-only (is-transaction-approved (tx-id uint))
  (match (map-get? transactions { tx-id: tx-id })
    tx (ok (and (get owner-approved tx) (get manager-approved tx)))
    (ok false)
  )
)

;; Check if caller is authorized (owner or manager)
(define-read-only (is-authorized (caller principal))
  (ok (or
        (is-eq caller (var-get property-owner))
        (is-eq caller (var-get property-manager))
      ))
)
