(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_INVALID_AMOUNT (err u102))
(define-constant ERR_INSUFFICIENT_FUNDS (err u103))
(define-constant ERR_ALREADY_EXISTS (err u104))
(define-constant ERR_INVALID_STATUS (err u105))
(define-constant ERR_MILESTONE_NOT_READY (err u106))

(define-constant ERR_POOL_NOT_FOUND (err u108))
(define-constant ERR_INSUFFICIENT_STAKE (err u109))
(define-constant ERR_POOL_INACTIVE (err u110))

(define-data-var next-pool-id uint u1)
(define-data-var reward-rate uint u5)

(define-constant ERR_INVALID_SCORE (err u107))

(define-data-var next-scholarship-id uint u1)
(define-data-var next-application-id uint u1)
(define-data-var next-milestone-id uint u1)

(define-map scholarships
  { scholarship-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    total-amount: uint,
    remaining-amount: uint,
    creator: principal,
    active: bool,
    application-deadline: uint,
    created-at: uint
  }
)

(define-map applications
  { application-id: uint }
  {
    scholarship-id: uint,
    applicant: principal,
    proposal: (string-ascii 1000),
    requested-amount: uint,
    status: (string-ascii 20),
    submitted-at: uint,
    approved-at: (optional uint)
  }
)

(define-map milestones
  { milestone-id: uint }
  {
    application-id: uint,
    title: (string-ascii 100),
    description: (string-ascii 500),
    amount: uint,
    due-date: uint,
    status: (string-ascii 20),
    submitted-proof: (optional (string-ascii 500)),
    verified-at: (optional uint),
    created-at: uint
  }
)

(define-map scholarship-funds
  { scholarship-id: uint }
  { balance: uint }
)

(define-public (create-scholarship 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (amount uint)
  (application-deadline uint))
  (let ((scholarship-id (var-get next-scholarship-id)))
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (> application-deadline stacks-block-height) ERR_INVALID_STATUS)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set scholarships
      { scholarship-id: scholarship-id }
      {
        title: title,
        description: description,
        total-amount: amount,
        remaining-amount: amount,
        creator: tx-sender,
        active: true,
        application-deadline: application-deadline,
        created-at: stacks-block-height
      }
    )
    (map-set scholarship-funds
      { scholarship-id: scholarship-id }
      { balance: amount }
    )
    (var-set next-scholarship-id (+ scholarship-id u1))
    (ok scholarship-id)
  )
)

(define-public (submit-application
  (scholarship-id uint)
  (proposal (string-ascii 1000))
  (requested-amount uint))
  (let ((application-id (var-get next-application-id))
        (scholarship (unwrap! (map-get? scholarships { scholarship-id: scholarship-id }) ERR_NOT_FOUND)))
    (asserts! (get active scholarship) ERR_INVALID_STATUS)
    (asserts! (<= stacks-block-height (get application-deadline scholarship)) ERR_INVALID_STATUS)
    (asserts! (> requested-amount u0) ERR_INVALID_AMOUNT)
    (asserts! (<= requested-amount (get remaining-amount scholarship)) ERR_INSUFFICIENT_FUNDS)
    (map-set applications
      { application-id: application-id }
      {
        scholarship-id: scholarship-id,
        applicant: tx-sender,
        proposal: proposal,
        requested-amount: requested-amount,
        status: "pending",
        submitted-at: stacks-block-height,
        approved-at: none
      }
    )
    (var-set next-application-id (+ application-id u1))
    (ok application-id)
  )
)

(define-public (approve-application (application-id uint))
  (let ((application (unwrap! (map-get? applications { application-id: application-id }) ERR_NOT_FOUND))
        (scholarship (unwrap! (map-get? scholarships { scholarship-id: (get scholarship-id application) }) ERR_NOT_FOUND)))
    (asserts! (is-eq tx-sender (get creator scholarship)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status application) "pending") ERR_INVALID_STATUS)
    (asserts! (>= (get remaining-amount scholarship) (get requested-amount application)) ERR_INSUFFICIENT_FUNDS)
    (map-set applications
      { application-id: application-id }
      (merge application {
        status: "approved",
        approved-at: (some stacks-block-height)
      })
    )
    (map-set scholarships
      { scholarship-id: (get scholarship-id application) }
      (merge scholarship {
        remaining-amount: (- (get remaining-amount scholarship) (get requested-amount application))
      })
    )
    (ok true)
  )
)

(define-public (reject-application (application-id uint))
  (let ((application (unwrap! (map-get? applications { application-id: application-id }) ERR_NOT_FOUND))
        (scholarship (unwrap! (map-get? scholarships { scholarship-id: (get scholarship-id application) }) ERR_NOT_FOUND)))
    (asserts! (is-eq tx-sender (get creator scholarship)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status application) "pending") ERR_INVALID_STATUS)
    (map-set applications
      { application-id: application-id }
      (merge application { status: "rejected" })
    )
    (ok true)
  )
)

(define-public (create-milestone
  (application-id uint)
  (title (string-ascii 100))
  (description (string-ascii 500))
  (amount uint)
  (due-date uint))
  (let ((milestone-id (var-get next-milestone-id))
        (application (unwrap! (map-get? applications { application-id: application-id }) ERR_NOT_FOUND))
        (scholarship (unwrap! (map-get? scholarships { scholarship-id: (get scholarship-id application) }) ERR_NOT_FOUND)))
    (asserts! (is-eq tx-sender (get creator scholarship)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status application) "approved") ERR_INVALID_STATUS)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (> due-date stacks-block-height) ERR_INVALID_STATUS)
    (map-set milestones
      { milestone-id: milestone-id }
      {
        application-id: application-id,
        title: title,
        description: description,
        amount: amount,
        due-date: due-date,
        status: "active",
        submitted-proof: none,
        verified-at: none,
        created-at: stacks-block-height
      }
    )
    (var-set next-milestone-id (+ milestone-id u1))
    (ok milestone-id)
  )
)

(define-public (submit-milestone-proof
  (milestone-id uint)
  (proof (string-ascii 500)))
  (let ((milestone (unwrap! (map-get? milestones { milestone-id: milestone-id }) ERR_NOT_FOUND))
        (application (unwrap! (map-get? applications { application-id: (get application-id milestone) }) ERR_NOT_FOUND)))
    (asserts! (is-eq tx-sender (get applicant application)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status milestone) "active") ERR_INVALID_STATUS)
    (map-set milestones
      { milestone-id: milestone-id }
      (merge milestone {
        status: "submitted",
        submitted-proof: (some proof)
      })
    )
    (ok true)
  )
)

(define-public (verify-milestone (milestone-id uint))
  (let ((milestone (unwrap! (map-get? milestones { milestone-id: milestone-id }) ERR_NOT_FOUND))
        (application (unwrap! (map-get? applications { application-id: (get application-id milestone) }) ERR_NOT_FOUND))
        (scholarship (unwrap! (map-get? scholarships { scholarship-id: (get scholarship-id application) }) ERR_NOT_FOUND)))
    (asserts! (is-eq tx-sender (get creator scholarship)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status milestone) "submitted") ERR_INVALID_STATUS)
    (try! (as-contract (stx-transfer? (get amount milestone) tx-sender (get applicant application))))
    (map-set milestones
      { milestone-id: milestone-id }
      (merge milestone {
        status: "verified",
        verified-at: (some stacks-block-height)
      })
    )
    (ok true)
  )
)

(define-public (reject-milestone (milestone-id uint))
  (let ((milestone (unwrap! (map-get? milestones { milestone-id: milestone-id }) ERR_NOT_FOUND))
        (application (unwrap! (map-get? applications { application-id: (get application-id milestone) }) ERR_NOT_FOUND))
        (scholarship (unwrap! (map-get? scholarships { scholarship-id: (get scholarship-id application) }) ERR_NOT_FOUND)))
    (asserts! (is-eq tx-sender (get creator scholarship)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status milestone) "submitted") ERR_INVALID_STATUS)
    (map-set milestones
      { milestone-id: milestone-id }
      (merge milestone { status: "rejected" })
    )
    (ok true)
  )
)

(define-read-only (get-scholarship (scholarship-id uint))
  (map-get? scholarships { scholarship-id: scholarship-id })
)

(define-read-only (get-application (application-id uint))
  (map-get? applications { application-id: application-id })
)

(define-read-only (get-milestone (milestone-id uint))
  (map-get? milestones { milestone-id: milestone-id })
)

(define-read-only (get-scholarship-balance (scholarship-id uint))
  (map-get? scholarship-funds { scholarship-id: scholarship-id })
)

(define-read-only (get-next-scholarship-id)
  (var-get next-scholarship-id)
)

(define-read-only (get-next-application-id)
  (var-get next-application-id)
)

(define-read-only (get-next-milestone-id)
  (var-get next-milestone-id)
)

(define-map user-reputation
  { user: principal }
  {
    total-score: uint,
    milestone-completions: uint,
    milestone-failures: uint,
    scholarships-created: uint,
    scholarships-funded: uint,
    last-updated: uint
  }
)

(define-public (update-reputation-on-milestone-completion (user principal))
  (let ((current-rep (default-to 
                       {
                         total-score: u50,
                         milestone-completions: u0,
                         milestone-failures: u0,
                         scholarships-created: u0,
                         scholarships-funded: u0,
                         last-updated: u0
                       }
                       (map-get? user-reputation { user: user })))
        (new-score (+ (get total-score current-rep) u10))
        (new-completions (+ (get milestone-completions current-rep) u1)))
    (map-set user-reputation
      { user: user }
      (merge current-rep {
        total-score: new-score,
        milestone-completions: new-completions,
        last-updated: stacks-block-height
      })
    )
    (ok new-score)
  )
)

(define-public (update-reputation-on-milestone-failure (user principal))
  (let ((current-rep (default-to 
                       {
                         total-score: u50,
                         milestone-completions: u0,
                         milestone-failures: u0,
                         scholarships-created: u0,
                         scholarships-funded: u0,
                         last-updated: u0
                       }
                       (map-get? user-reputation { user: user })))
        (current-score (get total-score current-rep))
        (new-score (if (>= current-score u5) (- current-score u5) u0))
        (new-failures (+ (get milestone-failures current-rep) u1)))
    (map-set user-reputation
      { user: user }
      (merge current-rep {
        total-score: new-score,
        milestone-failures: new-failures,
        last-updated: stacks-block-height
      })
    )
    (ok new-score)
  )
)

(define-public (update-reputation-on-scholarship-creation (user principal))
  (let ((current-rep (default-to 
                       {
                         total-score: u50,
                         milestone-completions: u0,
                         milestone-failures: u0,
                         scholarships-created: u0,
                         scholarships-funded: u0,
                         last-updated: u0
                       }
                       (map-get? user-reputation { user: user })))
        (new-score (+ (get total-score current-rep) u5))
        (new-created (+ (get scholarships-created current-rep) u1)))
    (map-set user-reputation
      { user: user }
      (merge current-rep {
        total-score: new-score,
        scholarships-created: new-created,
        last-updated: stacks-block-height
      })
    )
    (ok new-score)
  )
)

(define-read-only (get-user-reputation (user principal))
  (map-get? user-reputation { user: user })
)

(define-read-only (calculate-reputation-score (user principal))
  (let ((rep (map-get? user-reputation { user: user })))
    (match rep
      user-rep (get total-score user-rep)
      u50
    )
  )
)

(define-read-only (get-milestone-success-rate (user principal))
  (let ((rep (map-get? user-reputation { user: user })))
    (match rep
      user-rep (let ((completions (get milestone-completions user-rep))
                     (failures (get milestone-failures user-rep))
                     (total-milestones (+ completions failures)))
                 (if (> total-milestones u0)
                   (/ (* completions u100) total-milestones)
                   u100))
      u100
    )
  )
)

(define-map staking-pools
  { pool-id: uint }
  {
    name: (string-ascii 50),
    total-staked: uint,
    total-rewards: uint,
    active: bool,
    min-stake: uint,
    created-at: uint,
    last-reward-block: uint
  }
)

(define-map user-stakes
  { pool-id: uint, user: principal }
  {
    amount: uint,
    staked-at: uint,
    last-claim: uint,
    total-claimed: uint
  }
)

(define-public (create-staking-pool
  (name (string-ascii 50))
  (min-stake uint)
  (initial-stake uint))
  (let ((pool-id (var-get next-pool-id)))
    (asserts! (> initial-stake u0) ERR_INVALID_AMOUNT)
    (asserts! (>= initial-stake min-stake) ERR_INSUFFICIENT_STAKE)
    (try! (stx-transfer? initial-stake tx-sender (as-contract tx-sender)))
    (map-set staking-pools
      { pool-id: pool-id }
      {
        name: name,
        total-staked: initial-stake,
        total-rewards: u0,
        active: true,
        min-stake: min-stake,
        created-at: stacks-block-height,
        last-reward-block: stacks-block-height
      }
    )
    (map-set user-stakes
      { pool-id: pool-id, user: tx-sender }
      {
        amount: initial-stake,
        staked-at: stacks-block-height,
        last-claim: stacks-block-height,
        total-claimed: u0
      }
    )
    (var-set next-pool-id (+ pool-id u1))
    (ok pool-id)
  )
)

(define-public (stake-to-pool (pool-id uint) (amount uint))
  (let ((pool (unwrap! (map-get? staking-pools { pool-id: pool-id }) ERR_POOL_NOT_FOUND))
        (current-stake (map-get? user-stakes { pool-id: pool-id, user: tx-sender })))
    (asserts! (get active pool) ERR_POOL_INACTIVE)
    (asserts! (>= amount (get min-stake pool)) ERR_INSUFFICIENT_STAKE)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set staking-pools
      { pool-id: pool-id }
      (merge pool { total-staked: (+ (get total-staked pool) amount) })
    )
    (match current-stake
      existing-stake (map-set user-stakes
        { pool-id: pool-id, user: tx-sender }
        (merge existing-stake { amount: (+ (get amount existing-stake) amount) })
      )
      (map-set user-stakes
        { pool-id: pool-id, user: tx-sender }
        {
          amount: amount,
          staked-at: stacks-block-height,
          last-claim: stacks-block-height,
          total-claimed: u0
        }
      )
    )
    (ok amount)
  )
)

(define-read-only (get-staking-pool (pool-id uint))
  (map-get? staking-pools { pool-id: pool-id })
)

(define-read-only (get-user-stake (pool-id uint) (user principal))
  (map-get? user-stakes { pool-id: pool-id, user: user })
)
