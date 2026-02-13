(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-swap-not-found (err u101))
(define-constant err-swap-already-exists (err u102))
(define-constant err-invalid-secret (err u103))
(define-constant err-swap-expired (err u104))
(define-constant err-swap-not-expired (err u105))
(define-constant err-swap-already-claimed (err u106))
(define-constant err-swap-already-refunded (err u107))
(define-constant err-invalid-amount (err u108))
(define-constant err-invalid-timelock (err u109))
(define-constant err-unauthorized (err u110))

(define-map swaps
  { swap-id: (buff 32) }
  {
    initiator: principal,
    participant: principal,
    amount: uint,
    hash-lock: (buff 32),
    timelock: uint,
    claimed: bool,
    refunded: bool,
    secret: (optional (buff 32))
  }
)

(define-data-var swap-counter uint u0)

(define-read-only (get-swap (swap-id (buff 32)))
  (map-get? swaps { swap-id: swap-id })
)

(define-read-only (get-swap-counter)
  (ok (var-get swap-counter))
)

(define-private (generate-swap-id (initiator principal) (participant principal) (nonce uint))
  (sha256 (concat (concat (unwrap-panic (to-consensus-buff? initiator)) (unwrap-panic (to-consensus-buff? participant))) (unwrap-panic (to-consensus-buff? nonce))))
)

(define-public (initiate-swap (participant principal) (amount uint) (hash-lock (buff 32)) (timelock uint))
  (let
    (
      (current-height block-height)
      (swap-id (generate-swap-id tx-sender participant (var-get swap-counter)))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (> timelock current-height) err-invalid-timelock)
    (asserts! (is-none (map-get? swaps { swap-id: swap-id })) err-swap-already-exists)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set swaps
      { swap-id: swap-id }
      {
        initiator: tx-sender,
        participant: participant,
        amount: amount,
        hash-lock: hash-lock,
        timelock: timelock,
        claimed: false,
        refunded: false,
        secret: none
      }
    )
    (var-set swap-counter (+ (var-get swap-counter) u1))
    (ok swap-id)
  )
)

(define-public (claim-swap (swap-id (buff 32)) (secret (buff 32)))
  (let
    (
      (swap (unwrap! (map-get? swaps { swap-id: swap-id }) err-swap-not-found))
      (secret-hash (sha256 secret))
    )
    (asserts! (is-eq tx-sender (get participant swap)) err-unauthorized)
    (asserts! (is-eq secret-hash (get hash-lock swap)) err-invalid-secret)
    (asserts! (not (get claimed swap)) err-swap-already-claimed)
    (asserts! (not (get refunded swap)) err-swap-already-refunded)
    (asserts! (<= block-height (get timelock swap)) err-swap-expired)
    (try! (as-contract (stx-transfer? (get amount swap) (as-contract tx-sender) (get participant swap))))
    (map-set swaps
      { swap-id: swap-id }
      (merge swap { claimed: true, secret: (some secret) })
    )
    (ok true)
  )
)

(define-public (refund-swap (swap-id (buff 32)))
  (let
    (
      (swap (unwrap! (map-get? swaps { swap-id: swap-id }) err-swap-not-found))
    )
    (asserts! (is-eq tx-sender (get initiator swap)) err-unauthorized)
    (asserts! (not (get claimed swap)) err-swap-already-claimed)
    (asserts! (not (get refunded swap)) err-swap-already-refunded)
    (asserts! (> block-height (get timelock swap)) err-swap-not-expired)
    (try! (as-contract (stx-transfer? (get amount swap) (as-contract tx-sender) (get initiator swap))))
    (map-set swaps
      { swap-id: swap-id }
      (merge swap { refunded: true })
    )
    (ok true)
  )
)

(define-public (participate-swap (initiator principal) (participant principal) (amount uint) (hash-lock (buff 32)) (timelock uint) (swap-id (buff 32)))
  (let
    (
      (current-height block-height)
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (> timelock current-height) err-invalid-timelock)
    (asserts! (is-none (map-get? swaps { swap-id: swap-id })) err-swap-already-exists)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set swaps
      { swap-id: swap-id }
      {
        initiator: initiator,
        participant: participant,
        amount: amount,
        hash-lock: hash-lock,
        timelock: timelock,
        claimed: false,
        refunded: false,
        secret: none
      }
    )
    (ok swap-id)
  )
)

(define-read-only (verify-secret (swap-id (buff 32)) (secret (buff 32)))
  (let
    (
      (swap (unwrap! (map-get? swaps { swap-id: swap-id }) err-swap-not-found))
      (secret-hash (sha256 secret))
    )
    (ok (is-eq secret-hash (get hash-lock swap)))
  )
)

(define-read-only (is-swap-claimable (swap-id (buff 32)))
  (let
    (
      (swap (unwrap! (map-get? swaps { swap-id: swap-id }) err-swap-not-found))
    )
    (ok (and
      (not (get claimed swap))
      (not (get refunded swap))
      (<= block-height (get timelock swap))
    ))
  )
)

(define-read-only (is-swap-refundable (swap-id (buff 32)))
  (let
    (
      (swap (unwrap! (map-get? swaps { swap-id: swap-id }) err-swap-not-found))
    )
    (ok (and
      (not (get claimed swap))
      (not (get refunded swap))
      (> block-height (get timelock swap))
    ))
  )
)

(define-read-only (get-swap-secret (swap-id (buff 32)))
  (let
    (
      (swap (unwrap! (map-get? swaps { swap-id: swap-id }) err-swap-not-found))
    )
    (ok (get secret swap))
  )
)

(define-read-only (get-swap-status (swap-id (buff 32)))
  (let
    (
      (swap (unwrap! (map-get? swaps { swap-id: swap-id }) err-swap-not-found))
    )
    (ok {
      claimed: (get claimed swap),
      refunded: (get refunded swap),
      expired: (> block-height (get timelock swap))
    })
  )
)
