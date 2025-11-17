(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_USER_NOT_FOUND (err u101))
(define-constant ERR_INVALID_SCORE (err u102))
(define-constant ERR_INVALID_ACTIVITY (err u103))
(define-constant ERR_ALREADY_EXISTS (err u104))

(define-constant ERR_SELF_VOUCH (err u105))
(define-constant ERR_INSUFFICIENT_REPUTATION (err u106))
(define-constant ERR_VOUCH_EXISTS (err u107))
(define-constant ERR_INVALID_STRENGTH (err u108))

(define-constant ERR_DELEGATION_EXISTS (err u109))
(define-constant ERR_INVALID_DELEGATION_AMOUNT (err u110))
(define-constant ERR_DELEGATION_NOT_FOUND (err u111))
(define-constant ERR_DELEGATION_LIMIT_EXCEEDED (err u112))
(define-constant MAX_DELEGATION_AMOUNT u100)
(define-constant MAX_DELEGATIONS_PER_USER u5)

(define-constant DECAY_THRESHOLD_BLOCKS u4320)
(define-constant SEVERE_DECAY_THRESHOLD_BLOCKS u8640)
(define-constant DECAY_RATE_MINOR u5)
(define-constant DECAY_RATE_MAJOR u15)
(define-constant DECAY_RATE_SEVERE u30)
(define-constant MIN_DECAY_SCORE u200)

(define-constant RANK_CATEGORY_TOTAL "TOTAL")
(define-constant RANK_CATEGORY_LOAN "LOAN")
(define-constant RANK_CATEGORY_DAO "DAO")
(define-constant RANK_CATEGORY_DISPUTE "DISPUTE")

(define-map user-profiles
  { user: principal }
  {
    total-score: uint,
    loan-score: uint,
    dao-score: uint,
    dispute-score: uint,
    activity-count: uint,
    last-updated: uint,
    reputation-level: (string-ascii 20)
  }
)

(define-map authorized-platforms
  { platform: principal }
  { authorized: bool }
)

(define-map activity-records
  { user: principal, activity-id: uint }
  {
    activity-type: (string-ascii 20),
    score-impact: int,
    timestamp: uint,
    platform: principal
  }
)

(define-data-var next-activity-id uint u1)

(define-private (calculate-reputation-level (score uint))
  (if (>= score u900)
    "EXCELLENT"
    (if (>= score u750)
      "VERY_GOOD"
      (if (>= score u600)
        "GOOD"
        (if (>= score u400)
          "FAIR"
          "POOR"
        )
      )
    )
  )
)

(define-private (get-base-score)
  u500
)

(define-private (apply-score-bounds (score int))
  (if (< score 0)
    u0
    (if (> score 1000)
      u1000
      (to-uint score)
    )
  )
)

(define-public (initialize-user (user principal))
  (let ((existing-user (map-get? user-profiles { user: user })))
    (if (is-some existing-user)
      ERR_ALREADY_EXISTS
      (begin
        (map-set user-profiles
          { user: user }
          {
            total-score: (get-base-score),
            loan-score: u500,
            dao-score: u500,
            dispute-score: u500,
            activity-count: u0,
            last-updated: stacks-block-height,
            reputation-level: "FAIR"
          }
        )
        (ok true)
      )
    )
  )
)

(define-public (authorize-platform (platform principal))
  (if (is-eq tx-sender CONTRACT_OWNER)
    (begin
      (map-set authorized-platforms { platform: platform } { authorized: true })
      (ok true)
    )
    ERR_UNAUTHORIZED
  )
)

(define-public (revoke-platform (platform principal))
  (if (is-eq tx-sender CONTRACT_OWNER)
    (begin
      (map-set authorized-platforms { platform: platform } { authorized: false })
      (ok true)
    )
    ERR_UNAUTHORIZED
  )
)

(define-private (is-authorized-platform (platform principal))
  (default-to false (get authorized (map-get? authorized-platforms { platform: platform })))
)

(define-public (record-loan-activity (user principal) (activity-type (string-ascii 20)) (score-change int))
  (let ((platform-authorized (is-authorized-platform tx-sender)))
    (if (not platform-authorized)
      ERR_UNAUTHORIZED
      (let ((user-profile (map-get? user-profiles { user: user })))
        (if (is-none user-profile)
          ERR_USER_NOT_FOUND
          (let (
            (current-profile (unwrap-panic user-profile))
            (current-loan-score (get loan-score current-profile))
            (new-loan-score (apply-score-bounds (+ (to-int current-loan-score) score-change)))
            (activity-id (var-get next-activity-id))
          )
            (map-set activity-records
              { user: user, activity-id: activity-id }
              {
                activity-type: activity-type,
                score-impact: score-change,
                timestamp: stacks-block-height,
                platform: tx-sender
              }
            )
            (var-set next-activity-id (+ activity-id u1))
            (update-user-scores user new-loan-score (get dao-score current-profile) (get dispute-score current-profile))
          )
        )
      )
    )
  )
)

(define-public (record-dao-activity (user principal) (activity-type (string-ascii 20)) (score-change int))
  (let ((platform-authorized (is-authorized-platform tx-sender)))
    (if (not platform-authorized)
      ERR_UNAUTHORIZED
      (let ((user-profile (map-get? user-profiles { user: user })))
        (if (is-none user-profile)
          ERR_USER_NOT_FOUND
          (let (
            (current-profile (unwrap-panic user-profile))
            (current-dao-score (get dao-score current-profile))
            (new-dao-score (apply-score-bounds (+ (to-int current-dao-score) score-change)))
            (activity-id (var-get next-activity-id))
          )
            (map-set activity-records
              { user: user, activity-id: activity-id }
              {
                activity-type: activity-type,
                score-impact: score-change,
                timestamp: stacks-block-height,
                platform: tx-sender
              }
            )
            (var-set next-activity-id (+ activity-id u1))
            (update-user-scores user (get loan-score current-profile) new-dao-score (get dispute-score current-profile))
          )
        )
      )
    )
  )
)

(define-public (record-dispute-activity (user principal) (activity-type (string-ascii 20)) (score-change int))
  (let ((platform-authorized (is-authorized-platform tx-sender)))
    (if (not platform-authorized)
      ERR_UNAUTHORIZED
      (let ((user-profile (map-get? user-profiles { user: user })))
        (if (is-none user-profile)
          ERR_USER_NOT_FOUND
          (let (
            (current-profile (unwrap-panic user-profile))
            (current-dispute-score (get dispute-score current-profile))
            (new-dispute-score (apply-score-bounds (+ (to-int current-dispute-score) score-change)))
            (activity-id (var-get next-activity-id))
          )
            (map-set activity-records
              { user: user, activity-id: activity-id }
              {
                activity-type: activity-type,
                score-impact: score-change,
                timestamp: stacks-block-height,
                platform: tx-sender
              }
            )
            (var-set next-activity-id (+ activity-id u1))
            (update-user-scores user (get loan-score current-profile) (get dao-score current-profile) new-dispute-score)
          )
        )
      )
    )
  )
)

(define-private (update-user-scores (user principal) (loan-score uint) (dao-score uint) (dispute-score uint))
  (let (
    (current-profile (unwrap-panic (map-get? user-profiles { user: user })))
    (total-score (/ (+ loan-score dao-score dispute-score) u3))
    (new-activity-count (+ (get activity-count current-profile) u1))
  )
    (map-set user-profiles
      { user: user }
      {
        total-score: total-score,
        loan-score: loan-score,
        dao-score: dao-score,
        dispute-score: dispute-score,
        activity-count: new-activity-count,
        last-updated: stacks-block-height,
        reputation-level: (calculate-reputation-level total-score)
      }
    )
    (ok true)
  )
)

(define-read-only (get-user-reputation (user principal))
  (map-get? user-profiles { user: user })
)

(define-read-only (get-user-total-score (user principal))
  (match (map-get? user-profiles { user: user })
    profile (some (get total-score profile))
    none
  )
)

(define-read-only (get-user-reputation-level (user principal))
  (match (map-get? user-profiles { user: user })
    profile (some (get reputation-level profile))
    none
  )
)

(define-read-only (get-activity-record (user principal) (activity-id uint))
  (map-get? activity-records { user: user, activity-id: activity-id })
)

(define-read-only (is-platform-authorized (platform principal))
  (is-authorized-platform platform)
)

(define-read-only (get-contract-info)
  {
    total-users: u0,
    next-activity-id: (var-get next-activity-id),
    contract-owner: CONTRACT_OWNER
  }
)

(define-map milestone-achievements
  { user: principal, milestone: uint }
  { achieved-at: uint, previous-score: uint }
)

(define-constant MILESTONE_LEVELS (list u600 u750 u900))

(define-private (check-milestone-achievement (user principal) (old-score uint) (new-score uint))
  (begin
    (check-and-record-milestone user old-score new-score u600)
    (check-and-record-milestone user old-score new-score u750)
    (check-and-record-milestone user old-score new-score u900)
    (ok true)
  )
)

(define-private (check-milestone-crossed (milestone uint) (old-score uint) (new-score uint))
  (and (< old-score milestone) (>= new-score milestone))
)

(define-private (check-and-record-milestone (user principal) (old-score uint) (new-score uint) (milestone uint))
  (if (check-milestone-crossed milestone old-score new-score)
    (record-milestone-achievement user milestone old-score)
    false
  )
)

(define-private (record-milestone-achievement (user principal) (milestone uint) (old-score uint))
  (map-set milestone-achievements
    { user: user, milestone: milestone }
    {
      achieved-at: stacks-block-height,
      previous-score: old-score
    }
  )
)

(define-private (update-user-scores-with-milestones (user principal) (loan-score uint) (dao-score uint) (dispute-score uint))
  (let (
    (current-profile (unwrap-panic (map-get? user-profiles { user: user })))
    (old-total-score (get total-score current-profile))
    (new-total-score (/ (+ loan-score dao-score dispute-score) u3))
    (new-activity-count (+ (get activity-count current-profile) u1))
  )
    (map-set user-profiles
      { user: user }
      {
        total-score: new-total-score,
        loan-score: loan-score,
        dao-score: dao-score,
        dispute-score: dispute-score,
        activity-count: new-activity-count,
        last-updated: stacks-block-height,
        reputation-level: (calculate-reputation-level new-total-score)
      }
    )
    (check-milestone-achievement user old-total-score new-total-score)
  )
)

(define-read-only (get-milestone-achievement (user principal) (milestone uint))
  (map-get? milestone-achievements { user: user, milestone: milestone })
)

(define-read-only (has-achieved-milestone (user principal) (milestone uint))
  (is-some (map-get? milestone-achievements { user: user, milestone: milestone }))
)

(define-read-only (get-user-milestones (user principal))
  (let (
    (milestone-600 (get-milestone-achievement user u600))
    (milestone-750 (get-milestone-achievement user u750))
    (milestone-900 (get-milestone-achievement user u900))
  )
    {
      good-reputation: milestone-600,
      very-good-reputation: milestone-750,
      excellent-reputation: milestone-900
    }
  )
)

(define-map user-vouches
  { voucher: principal, target: principal }
  {
    vouch-type: (string-ascii 10),
    strength: uint,
    timestamp: uint,
    reason: (string-ascii 50)
  }
)

(define-map vouch-summary
  { user: principal }
  {
    positive-vouches: uint,
    negative-vouches: uint,
    vouch-score-modifier: int,
    last-vouch-received: uint
  }
)

(define-private (calculate-vouch-influence (voucher-score uint))
  (if (>= voucher-score u750)
    u3
    (if (>= voucher-score u600)
      u2
      u1
    )
  )
)

(define-public (vouch-for-user (target principal) (vouch-type (string-ascii 10)) (strength uint) (reason (string-ascii 50)))
  (let (
    (voucher-profile (map-get? user-profiles { user: tx-sender }))
    (target-profile (map-get? user-profiles { user: target }))
    (existing-vouch (map-get? user-vouches { voucher: tx-sender, target: target }))
  )
    (if (is-eq tx-sender target)
      ERR_SELF_VOUCH
      (if (is-none voucher-profile)
        ERR_USER_NOT_FOUND
        (if (is-none target-profile)
          ERR_USER_NOT_FOUND
          (if (is-some existing-vouch)
            ERR_VOUCH_EXISTS
            (if (or (< strength u1) (> strength u3))
              ERR_INVALID_STRENGTH
              (let (
                (voucher-score (get total-score (unwrap-panic voucher-profile)))
                (influence (calculate-vouch-influence voucher-score))
              )
                (if (< voucher-score u400)
                  ERR_INSUFFICIENT_REPUTATION
                  (begin
                    (map-set user-vouches
                      { voucher: tx-sender, target: target }
                      {
                        vouch-type: vouch-type,
                        strength: strength,
                        timestamp: stacks-block-height,
                        reason: reason
                      }
                    )
                    (update-vouch-summary target vouch-type strength influence)
                  )
                )
              )
            )
          )
        )
      )
    )
  )
)

(define-private (update-vouch-summary (target principal) (vouch-type (string-ascii 10)) (strength uint) (influence uint))
  (let (
    (current-summary (default-to { positive-vouches: u0, negative-vouches: u0, vouch-score-modifier: 0, last-vouch-received: u0 } 
                     (map-get? vouch-summary { user: target })))
    (weighted-impact (* strength influence))
    (is-positive (is-eq vouch-type "POSITIVE"))
  )
    (map-set vouch-summary
      { user: target }
      {
        positive-vouches: (if is-positive (+ (get positive-vouches current-summary) u1) (get positive-vouches current-summary)),
        negative-vouches: (if is-positive (get negative-vouches current-summary) (+ (get negative-vouches current-summary) u1)),
        vouch-score-modifier: (if is-positive 
                                (+ (get vouch-score-modifier current-summary) (to-int weighted-impact))
                                (- (get vouch-score-modifier current-summary) (to-int weighted-impact))),
        last-vouch-received: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-read-only (get-user-vouches (user principal))
  (map-get? vouch-summary { user: user })
)

(define-read-only (get-vouch-details (voucher principal) (target principal))
  (map-get? user-vouches { voucher: voucher, target: target })
)

(define-read-only (get-enhanced-reputation (user principal))
  (match (map-get? user-profiles { user: user })
    profile (let (
      (base-score (get total-score profile))
      (vouch-data (default-to { positive-vouches: u0, negative-vouches: u0, vouch-score-modifier: 0, last-vouch-received: u0 } 
                  (map-get? vouch-summary { user: user })))
      (vouch-modifier (get vouch-score-modifier vouch-data))
      (enhanced-score (apply-score-bounds (+ (to-int base-score) vouch-modifier)))
    )
      (some {
        base-reputation: profile,
        vouch-summary: vouch-data,
        enhanced-score: enhanced-score,
        enhanced-level: (calculate-reputation-level enhanced-score)
      })
    )
    none
  )
)

(define-map reputation-delegations
  { delegator: principal, beneficiary: principal }
  { amount: uint, created-at: uint, expires-at: uint }
)

(define-map delegation-summary
  { user: principal }
  { total-delegated: uint, total-received: uint, active-delegations: uint }
)

(define-public (delegate-reputation (beneficiary principal) (amount uint) (duration-blocks uint))
  (let (
    (delegator-profile (map-get? user-profiles { user: tx-sender }))
    (beneficiary-profile (map-get? user-profiles { user: beneficiary }))
    (existing-delegation (map-get? reputation-delegations { delegator: tx-sender, beneficiary: beneficiary }))
    (delegator-summary (default-to { total-delegated: u0, total-received: u0, active-delegations: u0 } 
                       (map-get? delegation-summary { user: tx-sender })))
  )
    (if (is-eq tx-sender beneficiary)
      ERR_SELF_VOUCH
      (if (is-none delegator-profile)
        ERR_USER_NOT_FOUND
        (if (is-none beneficiary-profile)
          ERR_USER_NOT_FOUND
          (if (is-some existing-delegation)
            ERR_DELEGATION_EXISTS
            (if (or (< amount u10) (> amount MAX_DELEGATION_AMOUNT))
              ERR_INVALID_DELEGATION_AMOUNT
              (if (>= (get active-delegations delegator-summary) MAX_DELEGATIONS_PER_USER)
                ERR_DELEGATION_LIMIT_EXCEEDED
                (let ((delegator-score (get total-score (unwrap-panic delegator-profile))))
                  (if (< delegator-score u700)
                    ERR_INSUFFICIENT_REPUTATION
                    (begin
                      (map-set reputation-delegations
                        { delegator: tx-sender, beneficiary: beneficiary }
                        { amount: amount, created-at: stacks-block-height, expires-at: (+ stacks-block-height duration-blocks) }
                      )
                      (update-delegation-summaries tx-sender beneficiary amount true)
                    )
                  )
                )
              )
            )
          )
        )
      )
    )
  )
)

(define-public (revoke-delegation (beneficiary principal))
  (let ((delegation (map-get? reputation-delegations { delegator: tx-sender, beneficiary: beneficiary })))
    (if (is-none delegation)
      ERR_DELEGATION_NOT_FOUND
      (let ((delegation-amount (get amount (unwrap-panic delegation))))
        (map-delete reputation-delegations { delegator: tx-sender, beneficiary: beneficiary })
        (update-delegation-summaries tx-sender beneficiary delegation-amount false)
      )
    )
  )
)

(define-private (update-delegation-summaries (delegator principal) (beneficiary principal) (amount uint) (is-creation bool))
  (let (
    (delegator-summary (default-to { total-delegated: u0, total-received: u0, active-delegations: u0 } 
                       (map-get? delegation-summary { user: delegator })))
    (beneficiary-summary (default-to { total-delegated: u0, total-received: u0, active-delegations: u0 } 
                         (map-get? delegation-summary { user: beneficiary })))
  )
    (map-set delegation-summary { user: delegator }
      { total-delegated: (if is-creation (+ (get total-delegated delegator-summary) amount) (- (get total-delegated delegator-summary) amount)),
        total-received: (get total-received delegator-summary),
        active-delegations: (if is-creation (+ (get active-delegations delegator-summary) u1) (- (get active-delegations delegator-summary) u1)) })
    (map-set delegation-summary { user: beneficiary }
      { total-delegated: (get total-delegated beneficiary-summary),
        total-received: (if is-creation (+ (get total-received beneficiary-summary) amount) (- (get total-received beneficiary-summary) amount)),
        active-delegations: (get active-delegations beneficiary-summary) })
    (ok true)
  )
)

(define-read-only (get-delegation-details (delegator principal) (beneficiary principal))
  (map-get? reputation-delegations { delegator: delegator, beneficiary: beneficiary })
)

(define-read-only (get-user-delegation-summary (user principal))
  (map-get? delegation-summary { user: user })
)

(define-read-only (get-effective-reputation (user principal))
  (match (map-get? user-profiles { user: user })
    profile (let (
      (base-score (get total-score profile))
      (delegation-data (default-to { total-delegated: u0, total-received: u0, active-delegations: u0 } 
                       (map-get? delegation-summary { user: user })))
      (received-delegation (get total-received delegation-data))
      (effective-score (apply-score-bounds (+ (to-int base-score) (to-int received-delegation))))
    )
      (some { base-score: base-score, delegated-bonus: received-delegation, effective-score: effective-score })
    )
    none
  )
)

(define-map activity-freshness
  { user: principal }
  { last-activity-block: uint, decay-factor: uint }
)

(define-private (calculate-blocks-since-activity (last-block uint))
  (if (> stacks-block-height last-block)
    (- stacks-block-height last-block)
    u0
  )
)

(define-private (calculate-decay-factor (blocks-inactive uint))
  (if (< blocks-inactive DECAY_THRESHOLD_BLOCKS)
    u0
    (if (< blocks-inactive SEVERE_DECAY_THRESHOLD_BLOCKS)
      DECAY_RATE_MINOR
      (if (< blocks-inactive (* SEVERE_DECAY_THRESHOLD_BLOCKS u2))
        DECAY_RATE_MAJOR
        DECAY_RATE_SEVERE
      )
    )
  )
)

(define-private (apply-decay-to-score (base-score uint) (decay-percentage uint))
  (let ((decay-amount (/ (* base-score decay-percentage) u100)))
    (if (> base-score decay-amount)
      (let ((decayed-score (- base-score decay-amount)))
        (if (< decayed-score MIN_DECAY_SCORE)
          MIN_DECAY_SCORE
          decayed-score
        )
      )
      MIN_DECAY_SCORE
    )
  )
)

(define-read-only (get-decay-adjusted-reputation (user principal))
  (match (map-get? user-profiles { user: user })
    profile (let (
      (last-updated (get last-updated profile))
      (blocks-since (calculate-blocks-since-activity last-updated))
      (decay-factor (calculate-decay-factor blocks-since))
      (base-total-score (get total-score profile))
      (adjusted-score (apply-decay-to-score base-total-score decay-factor))
    )
      (some {
        base-reputation: profile,
        blocks-since-activity: blocks-since,
        decay-percentage: decay-factor,
        adjusted-total-score: adjusted-score,
        adjusted-reputation-level: (calculate-reputation-level adjusted-score)
      })
    )
    none
  )
)

(define-read-only (get-activity-freshness-status (user principal))
  (match (map-get? user-profiles { user: user })
    profile (let (
      (last-updated (get last-updated profile))
      (blocks-since (calculate-blocks-since-activity last-updated))
    )
      (some {
        last-activity-block: last-updated,
        blocks-since-activity: blocks-since,
        is-fresh: (< blocks-since DECAY_THRESHOLD_BLOCKS),
        decay-severity: (if (< blocks-since DECAY_THRESHOLD_BLOCKS) "NONE"
                         (if (< blocks-since SEVERE_DECAY_THRESHOLD_BLOCKS) "MINOR"
                          (if (< blocks-since (* SEVERE_DECAY_THRESHOLD_BLOCKS u2)) "MAJOR" "SEVERE")))
      })
    )
    none
  )
)


(define-map leaderboard-entries
  { rank-category: (string-ascii 20), user: principal }
  { score: uint, recorded-at: uint }
)

(define-map category-stats
  { category: (string-ascii 20) }
  { total-users: uint, highest-score: uint, average-score: uint }
)

(define-public (register-for-leaderboard)
  (match (map-get? user-profiles { user: tx-sender })
    profile (begin
      (map-set leaderboard-entries
        { rank-category: RANK_CATEGORY_TOTAL, user: tx-sender }
        { score: (get total-score profile), recorded-at: stacks-block-height })
      (map-set leaderboard-entries
        { rank-category: RANK_CATEGORY_LOAN, user: tx-sender }
        { score: (get loan-score profile), recorded-at: stacks-block-height })
      (map-set leaderboard-entries
        { rank-category: RANK_CATEGORY_DAO, user: tx-sender }
        { score: (get dao-score profile), recorded-at: stacks-block-height })
      (map-set leaderboard-entries
        { rank-category: RANK_CATEGORY_DISPUTE, user: tx-sender }
        { score: (get dispute-score profile), recorded-at: stacks-block-height })
      (ok true)
    )
    ERR_USER_NOT_FOUND
  )
)

(define-read-only (get-leaderboard-position (user principal) (category (string-ascii 20)))
  (map-get? leaderboard-entries { rank-category: category, user: user })
)

(define-read-only (get-user-ranking (user principal))
  (let (
    (total-entry (get-leaderboard-position user RANK_CATEGORY_TOTAL))
    (loan-entry (get-leaderboard-position user RANK_CATEGORY_LOAN))
    (dao-entry (get-leaderboard-position user RANK_CATEGORY_DAO))
    (dispute-entry (get-leaderboard-position user RANK_CATEGORY_DISPUTE))
  )
    (some {
      total-rank: total-entry,
      loan-rank: loan-entry,
      dao-rank: dao-entry,
      dispute-rank: dispute-entry
    })
  )
)

(define-read-only (is-top-performer (user principal) (threshold uint))
  (match (get-leaderboard-position user RANK_CATEGORY_TOTAL)
    entry (ok (>= (get score entry) threshold))
    (ok false)
  )
)

(define-public (update-category-stats (category (string-ascii 20)) (total uint) (highest uint) (average uint))
  (if (is-eq tx-sender CONTRACT_OWNER)
    (begin
      (map-set category-stats
        { category: category }
        { total-users: total, highest-score: highest, average-score: average })
      (ok true)
    )
    ERR_UNAUTHORIZED
  )
)

(define-read-only (get-category-statistics (category (string-ascii 20)))
  (map-get? category-stats { category: category })
)