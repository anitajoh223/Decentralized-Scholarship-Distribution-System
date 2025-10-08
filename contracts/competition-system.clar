(define-constant ERR_COMPETITION_NOT_FOUND (err u200))
(define-constant ERR_COMPETITION_CLOSED (err u201))
(define-constant ERR_ALREADY_PARTICIPATED (err u202))
(define-constant ERR_INSUFFICIENT_REPUTATION (err u203))
(define-constant ERR_COMPETITION_ACTIVE (err u204))

(define-data-var next-competition-id uint u1)

(define-map competitions
  { competition-id: uint }
  {
    title: (string-ascii 100),
    total-prize: uint,
    max-winners: uint,
    min-reputation: uint,
    entry-deadline: uint,
    active: bool,
    created-at: uint,
    finalized: bool
  }
)

(define-map competition-entries
  { competition-id: uint, participant: principal }
  {
    proposal: (string-ascii 800),
    reputation-score: uint,
    quality-score: uint,
    final-score: uint,
    submitted-at: uint
  }
)

(define-map competition-rankings
  { competition-id: uint, rank: uint }
  { participant: principal, score: uint }
)

(define-public (create-competition
  (title (string-ascii 100))
  (prize-amount uint)
  (max-winners uint)
  (min-reputation uint)
  (entry-deadline uint))
  (let ((competition-id (var-get next-competition-id)))
    (asserts! (> prize-amount u0) (err u102))
    (asserts! (> max-winners u0) (err u102))
    (asserts! (> entry-deadline stacks-block-height) (err u105))
    (try! (stx-transfer? prize-amount tx-sender (as-contract tx-sender)))
    (map-set competitions
      { competition-id: competition-id }
      {
        title: title,
        total-prize: prize-amount,
        max-winners: max-winners,
        min-reputation: min-reputation,
        entry-deadline: entry-deadline,
        active: true,
        created-at: stacks-block-height,
        finalized: false
      }
    )
    (var-set next-competition-id (+ competition-id u1))
    (ok competition-id)
  )
)

(define-public (join-competition
  (competition-id uint)
  (proposal (string-ascii 800)))
  (let ((competition (unwrap! (map-get? competitions { competition-id: competition-id }) ERR_COMPETITION_NOT_FOUND))
        (user-rep-data (contract-call? .scholarship-system get-user-reputation tx-sender))
        (user-rep (match user-rep-data rep-data (get total-score rep-data) u50))
        (existing-entry (map-get? competition-entries { competition-id: competition-id, participant: tx-sender })))
    (asserts! (get active competition) ERR_COMPETITION_CLOSED)
    (asserts! (<= stacks-block-height (get entry-deadline competition)) ERR_COMPETITION_CLOSED)
    (asserts! (>= user-rep (get min-reputation competition)) ERR_INSUFFICIENT_REPUTATION)
    (asserts! (is-none existing-entry) ERR_ALREADY_PARTICIPATED)
    (let ((quality-score (calculate-proposal-quality proposal))
          (final-score (+ user-rep quality-score)))
      (map-set competition-entries
        { competition-id: competition-id, participant: tx-sender }
        {
          proposal: proposal,
          reputation-score: user-rep,
          quality-score: quality-score,
          final-score: final-score,
          submitted-at: stacks-block-height
        }
      )
      (ok final-score)
    )
  )
)

(define-private (calculate-proposal-quality (proposal (string-ascii 800)))
  (let ((proposal-length (len proposal)))
    (if (>= proposal-length u400)
      u30
      (if (>= proposal-length u200)
        u20
        u10
      )
    )
  )
)

(define-read-only (get-competition (competition-id uint))
  (map-get? competitions { competition-id: competition-id })
)

(define-read-only (get-competition-entry (competition-id uint) (participant principal))
  (map-get? competition-entries { competition-id: competition-id, participant: participant })
)

(define-read-only (get-competition-ranking (competition-id uint) (rank uint))
  (map-get? competition-rankings { competition-id: competition-id, rank: rank })
)
