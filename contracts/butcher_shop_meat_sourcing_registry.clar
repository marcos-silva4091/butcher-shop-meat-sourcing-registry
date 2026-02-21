;; title: butcher_shop_meat_sourcing_registry
;; version: 1.0.0
;; summary: Smart contract for Butcher Shop Meat Sourcing Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INSUFFICIENT-STOCK u402)

(define-data-var contract-owner principal tx-sender)
(define-data-var total-suppliers uint u0)

(define-map suppliers
  {supplier-id: uint}
  {name: (string-ascii 100), location: (string-ascii 100), license-number: (string-ascii 50), registered-at: uint, is-active: bool}
)

(define-map meat-batches
  {batch-id: uint}
  {supplier-id: uint, meat-type: (string-ascii 50), quantity-kg: uint, received-at: uint, expiry-at: uint, quality-score: uint}
)

(define-map batch-counter {key: (string-ascii 10)} {count: uint})

(define-read-only (get-supplier (supplier-id uint))
  (map-get? suppliers {supplier-id: supplier-id})
)

(define-read-only (get-batch (batch-id uint))
  (map-get? meat-batches {batch-id: batch-id})
)

(define-read-only (get-total-suppliers)
  (ok (var-get total-suppliers))
)

(define-public (register-supplier
  (name (string-ascii 100))
  (location (string-ascii 100))
  (license-number (string-ascii 50))
)
  (let
    (
      (supplier-id (+ (var-get total-suppliers) u1))
    )
    (if (is-eq tx-sender (var-get contract-owner))
      (begin
        (map-set suppliers
          {supplier-id: supplier-id}
          {name: name, location: location, license-number: license-number, registered-at: burn-block-height, is-active: true}
        )
        (var-set total-suppliers supplier-id)
        (ok supplier-id)
      )
      (err ERR-UNAUTHORIZED)
    )
  )
)

(define-public (deactivate-supplier (supplier-id uint))
  (let
    (
      (supplier (map-get? suppliers {supplier-id: supplier-id}))
    )
    (if (is-eq tx-sender (var-get contract-owner))
      (match supplier
        supplier-data
        (begin
          (map-set suppliers
            {supplier-id: supplier-id}
            (merge supplier-data {is-active: false})
          )
          (ok true)
        )
        (err ERR-NOT-FOUND)
      )
      (err ERR-UNAUTHORIZED)
    )
  )
)

(define-public (receive-meat-batch
  (batch-id uint)
  (supplier-id uint)
  (meat-type (string-ascii 50))
  (quantity-kg uint)
  (expiry-days uint)
  (quality-score uint)
)
  (let
    (
      (supplier (map-get? suppliers {supplier-id: supplier-id}))
      (expiry-height (+ burn-block-height (* expiry-days u144)))
    )
    (if (is-eq tx-sender (var-get contract-owner))
      (match supplier
        supplier-data
        (if (get is-active supplier-data)
          (begin
            (map-set meat-batches
              {batch-id: batch-id}
              {supplier-id: supplier-id, meat-type: meat-type, quantity-kg: quantity-kg, received-at: burn-block-height, expiry-at: expiry-height, quality-score: quality-score}
            )
            (ok batch-id)
          )
          (err ERR-UNAUTHORIZED)
        )
        (err ERR-NOT-FOUND)
      )
      (err ERR-UNAUTHORIZED)
    )
  )
)

(define-public (consume-batch (batch-id uint) (quantity-consumed-kg uint))
  (let
    (
      (batch (map-get? meat-batches {batch-id: batch-id}))
    )
    (if (is-eq tx-sender (var-get contract-owner))
      (match batch
        batch-data
        (if (>= (get quantity-kg batch-data) quantity-consumed-kg)
          (begin
            (map-set meat-batches
              {batch-id: batch-id}
              (merge batch-data {quantity-kg: (- (get quantity-kg batch-data) quantity-consumed-kg)})
            )
            (ok true)
          )
          (err ERR-INSUFFICIENT-STOCK)
        )
        (err ERR-NOT-FOUND)
      )
      (err ERR-UNAUTHORIZED)
    )
  )
)
