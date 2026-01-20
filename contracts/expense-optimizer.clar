(define-constant err-invalid-amount (err u100))
(define-constant err-unauthorized (err u101))
(define-constant err-vendor-not-found (err u102))

(define-data-var practice-counter uint u0)

(define-map practices
  { practice-id: uint }
  {
    consultant: principal,
    practice-name: (string-ascii 50),
    baseline-spending: uint,
    current-spending: uint,
    savings-target: uint,
    implementation-status: (string-ascii 20)
  }
)

(define-map vendor-analysis
  { practice-id: uint, vendor-id: uint }
  {
    vendor-name: (string-ascii 40),
    annual-spend: uint,
    cost-category: (string-ascii 30),
    negotiation-status: (string-ascii 15)
  }
)

(define-map contract-reviews
  { practice-id: uint, contract-id: uint }
  {
    vendor-name: (string-ascii 40),
    review-date: uint,
    cost-savings-identified: uint,
    recommendation: (string-ascii 80)
  }
)

(define-map savings-implementation
  { practice-id: uint, initiative-id: uint }
  {
    initiative-name: (string-ascii 50),
    projected-savings: uint,
    actual-savings: uint,
    status: (string-ascii 20)
  }
)

(define-public (register-practice
  (practice-name (string-ascii 50))
  (baseline-spend uint)
  (savings-target uint))
  (let ((practice-id (var-get practice-counter)))
    (asserts! (> baseline-spend u0) err-invalid-amount)
    (asserts! (> savings-target u0) err-invalid-amount)
    (map-set practices
      { practice-id: practice-id }
      {
        consultant: tx-sender,
        practice-name: practice-name,
        baseline-spending: baseline-spend,
        current-spending: baseline-spend,
        savings-target: savings-target,
        implementation-status: "initiated"
      }
    )
    (var-set practice-counter (+ practice-id u1))
    (ok practice-id)
  )
)

(define-public (analyze-vendor
  (practice-id uint)
  (vendor-id uint)
  (vendor-name (string-ascii 40))
  (annual-spend uint)
  (category (string-ascii 30)))
  (let ((practice (map-get? practices { practice-id: practice-id })))
    (asserts! (is-some practice) err-vendor-not-found)
    (asserts! (is-eq tx-sender (get consultant (unwrap-panic practice))) err-unauthorized)
    (asserts! (> annual-spend u0) err-invalid-amount)
    (map-set vendor-analysis
      { practice-id: practice-id, vendor-id: vendor-id }
      {
        vendor-name: vendor-name,
        annual-spend: annual-spend,
        cost-category: category,
        negotiation-status: "pending"
      }
    )
    (ok true)
  )
)

(define-public (review-contract
  (practice-id uint)
  (contract-id uint)
  (vendor-name (string-ascii 40))
  (savings-identified uint)
  (recommendation (string-ascii 80)))
  (let ((practice (map-get? practices { practice-id: practice-id })))
    (asserts! (is-some practice) err-vendor-not-found)
    (asserts! (is-eq tx-sender (get consultant (unwrap-panic practice))) err-unauthorized)
    (map-set contract-reviews
      { practice-id: practice-id, contract-id: contract-id }
      {
        vendor-name: vendor-name,
        review-date: burn-block-height,
        cost-savings-identified: savings-identified,
        recommendation: recommendation
      }
    )
    (ok true)
  )
)

(define-public (implement-savings
  (practice-id uint)
  (initiative-id uint)
  (initiative-name (string-ascii 50))
  (projected-savings uint))
  (let ((practice (map-get? practices { practice-id: practice-id })))
    (asserts! (is-some practice) err-vendor-not-found)
    (asserts! (is-eq tx-sender (get consultant (unwrap-panic practice))) err-unauthorized)
    (asserts! (> projected-savings u0) err-invalid-amount)
    (map-set savings-implementation
      { practice-id: practice-id, initiative-id: initiative-id }
      {
        initiative-name: initiative-name,
        projected-savings: projected-savings,
        actual-savings: u0,
        status: "planned"
      }
    )
    (ok true)
  )
)

(define-public (record-actual-savings
  (practice-id uint)
  (initiative-id uint)
  (actual-amount uint))
  (let ((practice (map-get? practices { practice-id: practice-id }))
        (initiative (map-get? savings-implementation { practice-id: practice-id, initiative-id: initiative-id })))
    (asserts! (is-some practice) err-vendor-not-found)
    (asserts! (is-some initiative) err-vendor-not-found)
    (asserts! (is-eq tx-sender (get consultant (unwrap-panic practice))) err-unauthorized)
    (map-set savings-implementation
      { practice-id: practice-id, initiative-id: initiative-id }
      (merge (unwrap-panic initiative) { actual-savings: actual-amount, status: "completed" })
    )
    (map-set practices
      { practice-id: practice-id }
      (merge (unwrap-panic practice) { current-spending: (- (get current-spending (unwrap-panic practice)) actual-amount) })
    )
    (ok true)
  )
)

(define-read-only (get-practice (practice-id uint))
  (map-get? practices { practice-id: practice-id })
)

(define-read-only (get-vendor (practice-id uint) (vendor-id uint))
  (map-get? vendor-analysis { practice-id: practice-id, vendor-id: vendor-id })
)

(define-read-only (get-contract-review (practice-id uint) (contract-id uint))
  (map-get? contract-reviews { practice-id: practice-id, contract-id: contract-id })
)

(define-read-only (get-savings-initiative (practice-id uint) (initiative-id uint))
  (map-get? savings-implementation { practice-id: practice-id, initiative-id: initiative-id })
)
