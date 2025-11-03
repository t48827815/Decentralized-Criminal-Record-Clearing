(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_STATUS (err u103))
(define-constant ERR_INSUFFICIENT_APPROVALS (err u104))
(define-constant ERR_ALREADY_APPROVED (err u105))
(define-constant ERR_CANNOT_APPROVE_OWN (err u106))
(define-constant ERR_INQUIRY_UNAUTHORIZED (err u107))
(define-constant ERR_INQUIRY_ALREADY_EXISTS (err u108))

(define-constant ERR_INSUFFICIENT_PAYMENT (err u109))
(define-constant ERR_NO_FUNDS_TO_WITHDRAW (err u110))
(define-constant ERR_TRANSFER_FAILED (err u111))

(define-constant ERR_SUBSCRIPTION_EXISTS (err u112))
(define-constant ERR_SUBSCRIPTION_NOT_FOUND (err u113))
(define-constant ERR_NOTIFICATION_NOT_FOUND (err u114))

(define-constant ERR_APPEAL_UNAUTHORIZED (err u117))
(define-constant ERR_APPEAL_EXISTS (err u118))
(define-constant ERR_CANNOT_APPEAL_STATUS (err u119))

(define-constant ERR_AMENDMENT_DENIED (err u115))
(define-constant ERR_AMENDMENT_UNAUTHORIZED (err u116))

(define-data-var processing-fee uint u1000000)
(define-data-var review-fee uint u500000)
(define-data-var contract-balance uint u0)

(define-data-var next-record-id uint u1)

(define-map criminal-records
  { record-id: uint }
  {
    applicant: principal,
    case-number: (string-ascii 50),
    conviction-date: uint,
    offense-type: (string-ascii 100),
    status: (string-ascii 20),
    created-at: uint,
    expunged-at: (optional uint)
  }
)

(define-map court-officials
  { official: principal }
  {
    name: (string-ascii 100),
    court-jurisdiction: (string-ascii 100),
    authorized: bool,
    added-at: uint
  }
)

(define-map record-approvals
  { record-id: uint, official: principal }
  {
    approved: bool,
    approval-date: uint,
    notes: (optional (string-ascii 500))
  }
)

(define-map approval-counts
  { record-id: uint }
  { count: uint }
)

(define-read-only (get-record (record-id uint))
  (map-get? criminal-records { record-id: record-id })
)

(define-read-only (get-court-official (official principal))
  (map-get? court-officials { official: official })
)

(define-read-only (get-approval (record-id uint) (official principal))
  (map-get? record-approvals { record-id: record-id, official: official })
)

(define-read-only (get-approval-count (record-id uint))
  (default-to u0 (get count (map-get? approval-counts { record-id: record-id })))
)

(define-read-only (is-court-official (official principal))
  (match (map-get? court-officials { official: official })
    court-data (get authorized court-data)
    false
  )
)

(define-read-only (get-next-record-id)
  (var-get next-record-id)
)

(define-public (add-court-official (official principal) (name (string-ascii 100)) (jurisdiction (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-none (map-get? court-officials { official: official })) ERR_ALREADY_EXISTS)
    (ok (map-set court-officials
      { official: official }
      {
        name: name,
        court-jurisdiction: jurisdiction,
        authorized: true,
        added-at: stacks-block-height
      }
    ))
  )
)

(define-public (revoke-court-official (official principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-some (map-get? court-officials { official: official })) ERR_NOT_FOUND)
    (ok (map-set court-officials
      { official: official }
      (merge (unwrap-panic (map-get? court-officials { official: official }))
        { authorized: false }
      )
    ))
  )
)

(define-public (submit-expungement-request 
  (case-number (string-ascii 50))
  (conviction-date uint)
  (offense-type (string-ascii 100))
)
  (let
    (
      (record-id (var-get next-record-id))
    )
    (map-set criminal-records
      { record-id: record-id }
      {
        applicant: tx-sender,
        case-number: case-number,
        conviction-date: conviction-date,
        offense-type: offense-type,
        status: "pending",
        created-at: stacks-block-height,
        expunged-at: none
      }
    )
    (map-set approval-counts
      { record-id: record-id }
      { count: u0 }
    )
    (var-set next-record-id (+ record-id u1))
    (ok record-id)
  )
)

(define-public (approve-expungement (record-id uint) (notes (optional (string-ascii 500))))
  (let
    (
      (record (unwrap! (map-get? criminal-records { record-id: record-id }) ERR_NOT_FOUND))
      (current-count (get-approval-count record-id))
    )
    (asserts! (is-court-official tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status record) "pending") ERR_INVALID_STATUS)
    (asserts! (is-none (map-get? record-approvals { record-id: record-id, official: tx-sender })) ERR_ALREADY_APPROVED)
    (asserts! (not (is-eq tx-sender (get applicant record))) ERR_CANNOT_APPROVE_OWN)
    
    (map-set record-approvals
      { record-id: record-id, official: tx-sender }
      {
        approved: true,
        approval-date: stacks-block-height,
        notes: notes
      }
    )
    (map-set approval-counts
      { record-id: record-id }
      { count: (+ current-count u1) }
    )
    
    (if (>= (+ current-count u1) u2)
      (begin
        (map-set criminal-records
          { record-id: record-id }
          (merge record {
            status: "approved",
            expunged-at: (some stacks-block-height)
          })
        )
        (ok "approved")
      )
      (ok "partial-approval")
    )
  )
)

(define-public (reject-expungement (record-id uint) (notes (optional (string-ascii 500))))
  (let
    (
      (record (unwrap! (map-get? criminal-records { record-id: record-id }) ERR_NOT_FOUND))
    )
    (asserts! (is-court-official tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status record) "pending") ERR_INVALID_STATUS)
    (asserts! (is-none (map-get? record-approvals { record-id: record-id, official: tx-sender })) ERR_ALREADY_APPROVED)
    
    (map-set record-approvals
      { record-id: record-id, official: tx-sender }
      {
        approved: false,
        approval-date: stacks-block-height,
        notes: notes
      }
    )
    (map-set criminal-records
      { record-id: record-id }
      (merge record { status: "rejected" })
    )
    (ok true)
  )
)

(define-public (withdraw-request (record-id uint))
  (let
    (
      (record (unwrap! (map-get? criminal-records { record-id: record-id }) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get applicant record)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status record) "pending") ERR_INVALID_STATUS)
    
    (map-set criminal-records
      { record-id: record-id }
      (merge record { status: "withdrawn" })
    )
    (ok true)
  )
)

(define-read-only (verify-expungement (record-id uint))
  (match (map-get? criminal-records { record-id: record-id })
    record (ok {
      record-id: record-id,
      status: (get status record),
      expunged: (is-eq (get status record) "approved"),
      expunged-at: (get expunged-at record),
      approval-count: (get-approval-count record-id)
    })
    ERR_NOT_FOUND
  )
)

(define-read-only (get-applicant-records (applicant principal))
  (ok applicant)
)

(define-public (update-record-status (record-id uint) (new-status (string-ascii 20)))
  (let
    (
      (record (unwrap! (map-get? criminal-records { record-id: record-id }) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    
    (map-set criminal-records
      { record-id: record-id }
      (merge record { status: new-status })
    )
    (ok true)
  )
)


(define-map inquiry-authorization
  { inquirer: principal }
  {
    name: (string-ascii 100),
    organization: (string-ascii 100),
    authorized: bool,
    added-at: uint
  }
)

(define-map inquiry-logs
  { inquiry-id: uint }
  {
    inquirer: principal,
    subject: principal,
    record-id: uint,
    inquiry-date: uint,
    result: (string-ascii 20)
  }
)

(define-data-var next-inquiry-id uint u1)

(define-read-only (get-inquiry-authorization (inquirer principal))
  (map-get? inquiry-authorization { inquirer: inquirer })
)

(define-read-only (is-authorized-inquirer (inquirer principal))
  (match (map-get? inquiry-authorization { inquirer: inquirer })
    auth-data (get authorized auth-data)
    false
  )
)

(define-public (add-inquiry-authorization (inquirer principal) (name (string-ascii 100)) (organization (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-none (map-get? inquiry-authorization { inquirer: inquirer })) ERR_INQUIRY_ALREADY_EXISTS)
    (ok (map-set inquiry-authorization
      { inquirer: inquirer }
      {
        name: name,
        organization: organization,
        authorized: true,
        added-at: stacks-block-height
      }
    ))
  )
)

(define-public (revoke-inquiry-authorization (inquirer principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-some (map-get? inquiry-authorization { inquirer: inquirer })) ERR_NOT_FOUND)
    (ok (map-set inquiry-authorization
      { inquirer: inquirer }
      (merge (unwrap-panic (map-get? inquiry-authorization { inquirer: inquirer }))
        { authorized: false }
      )
    ))
  )
)

(define-public (inquire-record-status (subject principal) (record-id uint))
  (let
    (
      (record (unwrap! (map-get? criminal-records { record-id: record-id }) ERR_NOT_FOUND))
      (inquiry-id (var-get next-inquiry-id))
      (result (if (is-eq (get status record) "approved") "cleared" "active"))
    )
    (asserts! (is-authorized-inquirer tx-sender) ERR_INQUIRY_UNAUTHORIZED)
    (asserts! (is-eq (get applicant record) subject) ERR_UNAUTHORIZED)
    
    (map-set inquiry-logs
      { inquiry-id: inquiry-id }
      {
        inquirer: tx-sender,
        subject: subject,
        record-id: record-id,
        inquiry-date: stacks-block-height,
        result: result
      }
    )
    (var-set next-inquiry-id (+ inquiry-id u1))
    (ok { status: result, inquiry-id: inquiry-id })
  )
)


(define-map fee-payments
  { record-id: uint }
  {
    amount-paid: uint,
    payment-date: uint,
    refunded: bool
  }
)

(define-map official-earnings
  { official: principal }
  { balance: uint }
)

(define-read-only (get-processing-fee)
  (var-get processing-fee)
)

(define-read-only (get-review-fee)
  (var-get review-fee)
)

(define-read-only (get-fee-payment (record-id uint))
  (map-get? fee-payments { record-id: record-id })
)

(define-read-only (get-official-earnings (official principal))
  (default-to u0 (get balance (map-get? official-earnings { official: official })))
)

(define-read-only (get-contract-balance)
  (var-get contract-balance)
)

(define-public (set-processing-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set processing-fee new-fee)
    (ok true)
  )
)

(define-public (set-review-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set review-fee new-fee)
    (ok true)
  )
)

(define-public (pay-processing-fee (record-id uint))
  (let
    (
      (fee-amount (var-get processing-fee))
      (record (unwrap! (map-get? criminal-records { record-id: record-id }) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get applicant record)) ERR_UNAUTHORIZED)
    (asserts! (is-none (map-get? fee-payments { record-id: record-id })) ERR_ALREADY_EXISTS)
    (asserts! (>= (stx-get-balance tx-sender) fee-amount) ERR_INSUFFICIENT_PAYMENT)
    
    (try! (stx-transfer? fee-amount tx-sender (as-contract tx-sender)))
    (var-set contract-balance (+ (var-get contract-balance) fee-amount))
    (map-set fee-payments
      { record-id: record-id }
      {
        amount-paid: fee-amount,
        payment-date: stacks-block-height,
        refunded: false
      }
    )
    (ok true)
  )
)

(define-public (distribute-review-payment (record-id uint) (official principal))
  (let
    (
      (review-amount (var-get review-fee))
      (current-balance (var-get contract-balance))
      (current-earnings (get-official-earnings official))
    )
    (asserts! (is-court-official official) ERR_UNAUTHORIZED)
    (asserts! (>= current-balance review-amount) ERR_NO_FUNDS_TO_WITHDRAW)
    (asserts! (is-some (map-get? record-approvals { record-id: record-id, official: official })) ERR_NOT_FOUND)
    
    (var-set contract-balance (- current-balance review-amount))
    (map-set official-earnings
      { official: official }
      { balance: (+ current-earnings review-amount) }
    )
    (ok true)
  )
)

(define-public (withdraw-earnings)
  (let
    (
      (earnings (get-official-earnings tx-sender))
    )
    (asserts! (> earnings u0) ERR_NO_FUNDS_TO_WITHDRAW)
    (map-set official-earnings
      { official: tx-sender }
      { balance: u0 }
    )
    (as-contract (stx-transfer? earnings tx-sender tx-sender))
  )
)



(define-map record-subscriptions
  { subscriber: principal, record-id: uint }
  { subscribed-at: uint }
)

(define-map notification-queue
  { notification-id: uint }
  {
    recipient: principal,
    record-id: uint,
    old-status: (string-ascii 20),
    new-status: (string-ascii 20),
    timestamp: uint,
    read: bool
  }
)

(define-data-var next-notification-id uint u1)

(define-read-only (has-subscription (subscriber principal) (record-id uint))
  (is-some (map-get? record-subscriptions { subscriber: subscriber, record-id: record-id }))
)

(define-read-only (get-notification (notification-id uint))
  (map-get? notification-queue { notification-id: notification-id })
)

(define-public (subscribe-to-record (record-id uint))
  (let ((record (unwrap! (map-get? criminal-records { record-id: record-id }) ERR_NOT_FOUND)))
    (asserts! (is-none (map-get? record-subscriptions { subscriber: tx-sender, record-id: record-id })) ERR_SUBSCRIPTION_EXISTS)
    (asserts! (or (is-eq tx-sender (get applicant record))
                  (is-court-official tx-sender)
                  (is-authorized-inquirer tx-sender)) ERR_UNAUTHORIZED)
    (ok (map-set record-subscriptions
      { subscriber: tx-sender, record-id: record-id }
      { subscribed-at: stacks-block-height }))
  )
)

(define-public (unsubscribe-from-record (record-id uint))
  (begin
    (asserts! (is-some (map-get? record-subscriptions { subscriber: tx-sender, record-id: record-id })) ERR_SUBSCRIPTION_NOT_FOUND)
    (ok (map-delete record-subscriptions { subscriber: tx-sender, record-id: record-id }))
  )
)

(define-private (notify-subscribers (record-id uint) (old-status (string-ascii 20)) (new-status (string-ascii 20)))
  (let ((notification-id (var-get next-notification-id)))
    (var-set next-notification-id (+ notification-id u1))
    notification-id
  )
)

(define-public (get-my-notifications (limit uint))
  (let ((notifications (list)))
    (ok notifications)
  )
)

(define-public (mark-notification-read (notification-id uint))
  (let ((notification (unwrap! (map-get? notification-queue { notification-id: notification-id }) ERR_NOTIFICATION_NOT_FOUND)))
    (asserts! (is-eq tx-sender (get recipient notification)) ERR_UNAUTHORIZED)
    (ok (map-set notification-queue
      { notification-id: notification-id }
      (merge notification { read: true })
    ))
  )
)

(define-public (clear-old-notifications (days-old uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok true)
  )
)


(define-map record-amendments
  { amendment-id: uint }
  {
    record-id: uint,
    submitter: principal,
    amendment-type: (string-ascii 30),
    old-value: (string-ascii 100),
    new-value: (string-ascii 100),
    submitted-at: uint,
    approved: bool,
    reviewed-by: (optional principal)
  }
)

(define-data-var next-amendment-id uint u1)

(define-read-only (get-amendment (amendment-id uint))
  (map-get? record-amendments { amendment-id: amendment-id })
)

(define-read-only (get-next-amendment-id)
  (var-get next-amendment-id)
)

(define-public (submit-amendment 
  (record-id uint)
  (amendment-type (string-ascii 30))
  (old-value (string-ascii 100))
  (new-value (string-ascii 100))
)
  (let
    (
      (record (unwrap! (map-get? criminal-records { record-id: record-id }) ERR_NOT_FOUND))
      (amendment-id (var-get next-amendment-id))
    )
    (asserts! (is-eq tx-sender (get applicant record)) ERR_AMENDMENT_UNAUTHORIZED)
    (asserts! (is-eq (get status record) "pending") ERR_INVALID_STATUS)
    
    (map-set record-amendments
      { amendment-id: amendment-id }
      {
        record-id: record-id,
        submitter: tx-sender,
        amendment-type: amendment-type,
        old-value: old-value,
        new-value: new-value,
        submitted-at: stacks-block-height,
        approved: false,
        reviewed-by: none
      }
    )
    (var-set next-amendment-id (+ amendment-id u1))
    (ok amendment-id)
  )
)

(define-public (approve-amendment (amendment-id uint))
  (let
    (
      (amendment (unwrap! (map-get? record-amendments { amendment-id: amendment-id }) ERR_NOT_FOUND))
    )
    (asserts! (is-court-official tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (get approved amendment)) ERR_ALREADY_APPROVED)
    
    (map-set record-amendments
      { amendment-id: amendment-id }
      (merge amendment {
        approved: true,
        reviewed-by: (some tx-sender)
      })
    )
    (ok true)
  )
)

(define-map record-appeals
  { appeal-id: uint }
  {
    record-id: uint,
    appellant: principal,
    justification: (string-ascii 500),
    submitted-at: uint,
    status: (string-ascii 20),
    reviewed-by: (optional principal),
    reviewed-at: (optional uint),
    decision-notes: (optional (string-ascii 500))
  }
)

(define-map appeal-by-record
  { record-id: uint }
  { appeal-id: uint }
)

(define-data-var next-appeal-id uint u1)

(define-read-only (get-appeal (appeal-id uint))
  (map-get? record-appeals { appeal-id: appeal-id })
)

(define-read-only (get-appeal-by-record (record-id uint))
  (match (map-get? appeal-by-record { record-id: record-id })
    appeal-ref (map-get? record-appeals { appeal-id: (get appeal-id appeal-ref) })
    none
  )
)

(define-public (submit-appeal (record-id uint) (justification (string-ascii 500)))
  (let
    (
      (record (unwrap! (map-get? criminal-records { record-id: record-id }) ERR_NOT_FOUND))
      (appeal-id (var-get next-appeal-id))
    )
    (asserts! (is-eq tx-sender (get applicant record)) ERR_APPEAL_UNAUTHORIZED)
    (asserts! (is-eq (get status record) "rejected") ERR_CANNOT_APPEAL_STATUS)
    (asserts! (is-none (map-get? appeal-by-record { record-id: record-id })) ERR_APPEAL_EXISTS)
    
    (map-set record-appeals
      { appeal-id: appeal-id }
      {
        record-id: record-id,
        appellant: tx-sender,
        justification: justification,
        submitted-at: stacks-block-height,
        status: "pending",
        reviewed-by: none,
        reviewed-at: none,
        decision-notes: none
      }
    )
    (map-set appeal-by-record { record-id: record-id } { appeal-id: appeal-id })
    (var-set next-appeal-id (+ appeal-id u1))
    (ok appeal-id)
  )
)

(define-public (review-appeal (appeal-id uint) (accept bool) (notes (optional (string-ascii 500))))
  (let
    (
      (appeal (unwrap! (map-get? record-appeals { appeal-id: appeal-id }) ERR_NOT_FOUND))
      (record (unwrap! (map-get? criminal-records { record-id: (get record-id appeal) }) ERR_NOT_FOUND))
    )
    (asserts! (is-court-official tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status appeal) "pending") ERR_INVALID_STATUS)
    
    (map-set record-appeals
      { appeal-id: appeal-id }
      (merge appeal {
        status: (if accept "accepted" "denied"),
        reviewed-by: (some tx-sender),
        reviewed-at: (some stacks-block-height),
        decision-notes: notes
      })
    )
    (if accept
      (map-set criminal-records
        { record-id: (get record-id appeal) }
        (merge record { status: "pending" })
      )
      true
    )
    (ok accept)
  )
)