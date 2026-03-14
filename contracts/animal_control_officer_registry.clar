;; title: animal_control_officer_registry
;; version: 1.0.0
;; summary: Smart contract for Animal Control Officer Registry

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-INVALID-LICENSE u400)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-EXPIRED u410)

(define-map officers
  { officer-id: uint }
  {
    name: (string-ascii 100),
    license-number: (string-ascii 50),
    jurisdiction: (string-ascii 100),
    status: (string-ascii 20),
    registered-at: uint,
    license-expires-at: uint,
    contact: (string-ascii 100)
  }
)

(define-map officer-lookup
  { license-number: (string-ascii 50) }
  { officer-id: uint }
)

(define-data-var next-officer-id uint u1)
(define-data-var total-officers uint u0)

(define-public (register-officer
  (name (string-ascii 100))
  (license-number (string-ascii 50))
  (jurisdiction (string-ascii 100))
  (license-expires-at uint)
  (contact (string-ascii 100))
)
  (let ((officer-id (var-get next-officer-id)))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) (err ERR-UNAUTHORIZED))
    (asserts! (is-none (map-get? officer-lookup { license-number: license-number })) (err ERR-ALREADY-EXISTS))
    (map-set officers
      { officer-id: officer-id }
      {
        name: name,
        license-number: license-number,
        jurisdiction: jurisdiction,
        status: "active",
        registered-at: burn-block-height,
        license-expires-at: license-expires-at,
        contact: contact
      }
    )
    (map-set officer-lookup
      { license-number: license-number }
      { officer-id: officer-id }
    )
    (var-set next-officer-id (+ officer-id u1))
    (var-set total-officers (+ (var-get total-officers) u1))
    (ok officer-id)
  )
)

(define-public (update-officer-status
  (officer-id uint)
  (new-status (string-ascii 20))
)
  (let ((officer (map-get? officers { officer-id: officer-id })))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) (err ERR-UNAUTHORIZED))
    (asserts! (is-some officer) (err ERR-NOT-FOUND))
    (map-set officers
      { officer-id: officer-id }
      (merge (unwrap-panic officer) { status: new-status })
    )
    (ok true)
  )
)

(define-public (renew-license
  (officer-id uint)
  (new-expiry uint)
)
  (let ((officer (map-get? officers { officer-id: officer-id })))
    (asserts! (is-some officer) (err ERR-NOT-FOUND))
    (asserts! (> new-expiry burn-block-height) (err ERR-INVALID-LICENSE))
    (map-set officers
      { officer-id: officer-id }
      (merge (unwrap-panic officer) { license-expires-at: new-expiry })
    )
    (ok true)
  )
)

(define-read-only (get-officer (officer-id uint))
  (map-get? officers { officer-id: officer-id })
)

(define-read-only (lookup-officer-by-license (license-number (string-ascii 50)))
  (let ((lookup (map-get? officer-lookup { license-number: license-number })))
    (match lookup
      lookup-result (map-get? officers { officer-id: (get officer-id lookup-result) })
      none
    )
  )
)

(define-read-only (is-license-valid (officer-id uint))
  (let ((officer (map-get? officers { officer-id: officer-id })))
    (match officer
      officer-data (and
        (is-eq (get status officer-data) "active")
        (> (get license-expires-at officer-data) burn-block-height)
      )
      false
    )
  )
)

(define-read-only (get-registry-stats)
  {
    total-officers: (var-get total-officers),
    next-id: (var-get next-officer-id)
  }
)
