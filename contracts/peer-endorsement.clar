(define-constant ERR_UNAUTHORIZED (err u400))
(define-constant ERR_WORK_NOT_FOUND (err u401))
(define-constant ERR_ALREADY_ENDORSED (err u402))
(define-constant ERR_INSUFFICIENT_STAKE (err u403))
(define-constant ERR_SELF_ENDORSEMENT (err u404))
(define-constant ERR_INVALID_RATING (err u405))

(define-data-var next-work-id uint u1)
(define-data-var min-endorsement-stake uint u100000)

(define-map registered-work
  { work-id: uint }
  {
    author: principal,
    title: (string-ascii 100),
    description: (string-ascii 400),
    proof-url: (string-ascii 200),
    category: (string-ascii 50),
    total-endorsements: uint,
    avg-rating: uint,
    created-at: uint
  }
)

(define-map endorsements
  { work-id: uint, endorser: principal }
  {
    rating: uint,
    comment: (string-ascii 300),
    stake-amount: uint,
    endorsed-at: uint,
    verified: bool
  }
)

(define-map author-work-index
  { author: principal, index: uint }
  { work-id: uint }
)

(define-map author-work-count
  { author: principal }
  { count: uint }
)

(define-map endorser-stats
  { endorser: principal }
  { total-endorsements: uint, total-staked: uint, reputation-score: uint }
)

(define-public (register-work
  (title (string-ascii 100))
  (description (string-ascii 400))
  (proof-url (string-ascii 200))
  (category (string-ascii 50)))
  (let ((work-id (var-get next-work-id))
        (author-count (default-to { count: u0 }
          (map-get? author-work-count { author: tx-sender }))))
    (map-set registered-work
      { work-id: work-id }
      {
        author: tx-sender,
        title: title,
        description: description,
        proof-url: proof-url,
        category: category,
        total-endorsements: u0,
        avg-rating: u0,
        created-at: stacks-block-height
      }
    )
    (map-set author-work-index
      { author: tx-sender, index: (get count author-count) }
      { work-id: work-id }
    )
    (map-set author-work-count
      { author: tx-sender }
      { count: (+ (get count author-count) u1) }
    )
    (var-set next-work-id (+ work-id u1))
    (ok work-id)
  )
)

(define-public (endorse-work
  (work-id uint)
  (rating uint)
  (comment (string-ascii 300))
  (stake-amount uint))
  (let ((work (unwrap! (map-get? registered-work { work-id: work-id }) ERR_WORK_NOT_FOUND))
        (existing-endorsement (map-get? endorsements { work-id: work-id, endorser: tx-sender }))
        (endorser-data (default-to { total-endorsements: u0, total-staked: u0, reputation-score: u50 }
          (map-get? endorser-stats { endorser: tx-sender }))))
    (asserts! (not (is-eq tx-sender (get author work))) ERR_SELF_ENDORSEMENT)
    (asserts! (and (>= rating u1) (<= rating u5)) ERR_INVALID_RATING)
    (asserts! (>= stake-amount (var-get min-endorsement-stake)) ERR_INSUFFICIENT_STAKE)
    (asserts! (is-none existing-endorsement) ERR_ALREADY_ENDORSED)
    (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))
    (let ((new-total (+ (get total-endorsements work) u1))
          (new-avg (/ (+ (* (get avg-rating work) (get total-endorsements work)) rating) new-total)))
      (map-set registered-work
        { work-id: work-id }
        (merge work { total-endorsements: new-total, avg-rating: new-avg })
      )
      (map-set endorsements
        { work-id: work-id, endorser: tx-sender }
        {
          rating: rating,
          comment: comment,
          stake-amount: stake-amount,
          endorsed-at: stacks-block-height,
          verified: false
        }
      )
      (map-set endorser-stats
        { endorser: tx-sender }
        {
          total-endorsements: (+ (get total-endorsements endorser-data) u1),
          total-staked: (+ (get total-staked endorser-data) stake-amount),
          reputation-score: (+ (get reputation-score endorser-data) u5)
        }
      )
      (ok true)
    )
  )
)

(define-read-only (get-work (work-id uint))
  (map-get? registered-work { work-id: work-id })
)

(define-read-only (get-endorsement (work-id uint) (endorser principal))
  (map-get? endorsements { work-id: work-id, endorser: endorser })
)

(define-read-only (get-author-work-by-index (author principal) (index uint))
  (let ((work-ref (map-get? author-work-index { author: author, index: index })))
    (match work-ref
      ref (map-get? registered-work { work-id: (get work-id ref) })
      none
    )
  )
)

(define-read-only (get-author-work-count (author principal))
  (default-to { count: u0 } (map-get? author-work-count { author: author }))
)

(define-read-only (get-endorser-stats (endorser principal))
  (map-get? endorser-stats { endorser: endorser })
)

(define-read-only (calculate-work-trust-score (work-id uint))
  (let ((work (map-get? registered-work { work-id: work-id })))
    (match work
      w (let ((endorsement-count (get total-endorsements w))
              (avg-rating (get avg-rating w)))
          (* endorsement-count avg-rating))
      u0
    )
  )
)
