(define-constant ERR_UNAUTHORIZED (err u300))
(define-constant ERR_CREDENTIAL_NOT_FOUND (err u301))
(define-constant ERR_ALREADY_VERIFIED (err u302))
(define-constant ERR_INVALID_CREDENTIAL (err u303))
(define-constant ERR_VERIFICATION_EXPIRED (err u304))

(define-data-var next-credential-id uint u1)
(define-data-var verification-validity-period uint u52560)

(define-map credentials
  { credential-id: uint }
  {
    student: principal,
    credential-type: (string-ascii 50),
    title: (string-ascii 100),
    issuer: (string-ascii 100),
    description: (string-ascii 300),
    verification-proof: (string-ascii 200),
    verified: bool,
    issued-at: uint,
    verified-at: (optional uint),
    expires-at: (optional uint)
  }
)

(define-map student-credentials
  { student: principal, index: uint }
  { credential-id: uint }
)

(define-map student-credential-count
  { student: principal }
  { count: uint }
)

(define-map verifier-registry
  { verifier: principal }
  { authorized: bool, verifications-performed: uint }
)

(define-public (register-credential
  (credential-type (string-ascii 50))
  (title (string-ascii 100))
  (issuer (string-ascii 100))
  (description (string-ascii 300))
  (verification-proof (string-ascii 200))
  (expires-at (optional uint)))
  (let ((credential-id (var-get next-credential-id))
        (student-count (default-to { count: u0 } 
          (map-get? student-credential-count { student: tx-sender }))))
    (map-set credentials
      { credential-id: credential-id }
      {
        student: tx-sender,
        credential-type: credential-type,
        title: title,
        issuer: issuer,
        description: description,
        verification-proof: verification-proof,
        verified: false,
        issued-at: stacks-block-height,
        verified-at: none,
        expires-at: expires-at
      }
    )
    (map-set student-credentials
      { student: tx-sender, index: (get count student-count) }
      { credential-id: credential-id }
    )
    (map-set student-credential-count
      { student: tx-sender }
      { count: (+ (get count student-count) u1) }
    )
    (var-set next-credential-id (+ credential-id u1))
    (ok credential-id)
  )
)

(define-public (verify-credential (credential-id uint))
  (let ((credential (unwrap! (map-get? credentials { credential-id: credential-id }) 
          ERR_CREDENTIAL_NOT_FOUND))
        (verifier-data (default-to { authorized: false, verifications-performed: u0 }
          (map-get? verifier-registry { verifier: tx-sender }))))
    (asserts! (not (get verified credential)) ERR_ALREADY_VERIFIED)
    (map-set credentials
      { credential-id: credential-id }
      (merge credential {
        verified: true,
        verified-at: (some stacks-block-height)
      })
    )
    (map-set verifier-registry
      { verifier: tx-sender }
      {
        authorized: true,
        verifications-performed: (+ (get verifications-performed verifier-data) u1)
      }
    )
    (ok true)
  )
)

(define-read-only (get-credential (credential-id uint))
  (map-get? credentials { credential-id: credential-id })
)

(define-read-only (get-student-credential-by-index (student principal) (index uint))
  (let ((credential-ref (map-get? student-credentials 
          { student: student, index: index })))
    (match credential-ref
      ref (map-get? credentials { credential-id: (get credential-id ref) })
      none
    )
  )
)

(define-read-only (get-student-credential-count (student principal))
  (default-to { count: u0 } (map-get? student-credential-count { student: student }))
)

(define-read-only (get-verifier-stats (verifier principal))
  (map-get? verifier-registry { verifier: verifier })
)

(define-read-only (is-credential-valid (credential-id uint))
  (let ((credential (map-get? credentials { credential-id: credential-id })))
    (match credential
      cred (and (get verified cred)
                (match (get expires-at cred)
                  expiry (<= stacks-block-height expiry)
                  true))
      false
    )
  )
)
