;; Professional Conduct Monitoring Contract
;; Investigates complaints and enforces professional standards

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u500))
(define-constant ERR-COMPLAINT-NOT-FOUND (err u501))
(define-constant ERR-INVALID-INPUT (err u502))
(define-constant ERR-ALREADY-RESOLVED (err u503))
(define-constant ERR-INVALID-SEVERITY (err u504))
(define-constant ERR-INVALID-STATUS (err u505))

;; Data Variables
(define-data-var contract-admin principal CONTRACT-OWNER)
(define-data-var complaint-fee uint u100000)  ;; 0.1 STX filing fee
(define-data-var investigation-timeout uint u5256) ;; ~1 week for investigation

;; Data Maps
(define-map complaints
  { complaint-id: uint }
  {
    complainant: principal,
    subject: principal,
    filed-date: uint,
    status: (string-ascii 20),
    severity: uint, ;; 1-5 scale (5 = most severe)
    category: (string-ascii 50),
    description: (string-ascii 1000),
    assigned-investigator: (optional principal),
    resolution-date: (optional uint),
    resolution: (optional (string-ascii 500)),
    disciplinary-action: (optional (string-ascii 200))
  }
)

(define-map complaint-counter
  { counter: (string-ascii 15) }
  { value: uint }
)

(define-map investigation-notes
  { complaint-id: uint, note-id: uint }
  {
    investigator: principal,
    note-date: uint,
    note-content: (string-ascii 500),
    evidence-attached: bool
  }
)

(define-map authorized-investigators
  { investigator: principal }
  {
    authorized: bool,
    authorization-date: uint,
    specializations: (list 5 (string-ascii 30)),
    active-cases: uint
  }
)

(define-map disciplinary-history
  { subject: principal, action-id: uint }
  {
    action-date: uint,
    action-type: (string-ascii 50),
    description: (string-ascii 300),
    complaint-id: uint,
    investigator: principal
  }
)

;; Initialize complaint counter
(map-set complaint-counter { counter: "complaints" } { value: u0 })

;; Read-only functions
(define-read-only (get-complaint (complaint-id uint))
  (map-get? complaints { complaint-id: complaint-id })
)

(define-read-only (get-investigation-note (complaint-id uint) (note-id uint))
  (map-get? investigation-notes { complaint-id: complaint-id, note-id: note-id })
)

(define-read-only (is-authorized-investigator (investigator principal))
  (match (map-get? authorized-investigators { investigator: investigator })
    investigator-data
    (get authorized investigator-data)
    false
  )
)

(define-read-only (get-disciplinary-history (subject principal) (action-id uint))
  (map-get? disciplinary-history { subject: subject, action-id: action-id })
)

(define-read-only (get-complaint-fee)
  (var-get complaint-fee)
)

;; Private functions
(define-private (get-next-complaint-id)
  (let ((current-counter (default-to u0 (get value (map-get? complaint-counter { counter: "complaints" })))))
    (let ((next-number (+ current-counter u1)))
      (map-set complaint-counter { counter: "complaints" } { value: next-number })
      next-number
    )
  )
)

;; Public functions
(define-public (authorize-investigator (investigator principal) (specializations (list 5 (string-ascii 30))))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)

    (map-set authorized-investigators
      { investigator: investigator }
      {
        authorized: true,
        authorization-date: block-height,
        specializations: specializations,
        active-cases: u0
      }
    )
    (ok true)
  )
)

(define-public (revoke-investigator-authorization (investigator principal))
  (let ((investigator-data (unwrap! (map-get? authorized-investigators { investigator: investigator }) ERR-NOT-AUTHORIZED)))
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)

    (map-set authorized-investigators
      { investigator: investigator }
      (merge investigator-data { authorized: false })
    )
    (ok true)
  )
)

(define-public (file-complaint (subject principal) (severity uint) (category (string-ascii 50)) (description (string-ascii 1000)))
  (begin
    (asserts! (and (>= severity u1) (<= severity u5)) ERR-INVALID-SEVERITY)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)

    (let ((complaint-id (get-next-complaint-id)))
      (map-set complaints
        { complaint-id: complaint-id }
        {
          complainant: tx-sender,
          subject: subject,
          filed-date: block-height,
          status: "filed",
          severity: severity,
          category: category,
          description: description,
          assigned-investigator: none,
          resolution-date: none,
          resolution: none,
          disciplinary-action: none
        }
      )
      (ok complaint-id)
    )
  )
)

(define-public (assign-investigator (complaint-id uint) (investigator principal))
  (let ((complaint-data (unwrap! (map-get? complaints { complaint-id: complaint-id }) ERR-COMPLAINT-NOT-FOUND))
        (investigator-data (unwrap! (map-get? authorized-investigators { investigator: investigator }) ERR-NOT-AUTHORIZED)))
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (asserts! (get authorized investigator-data) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status complaint-data) "filed") ERR-INVALID-STATUS)

    ;; Update complaint with assigned investigator
    (map-set complaints
      { complaint-id: complaint-id }
      (merge complaint-data {
        status: "investigating",
        assigned-investigator: (some investigator)
      })
    )

    ;; Update investigator's active case count
    (map-set authorized-investigators
      { investigator: investigator }
      (merge investigator-data {
        active-cases: (+ (get active-cases investigator-data) u1)
      })
    )
    (ok true)
  )
)

(define-public (add-investigation-note (complaint-id uint) (note-id uint) (note-content (string-ascii 500)) (evidence-attached bool))
  (let ((complaint-data (unwrap! (map-get? complaints { complaint-id: complaint-id }) ERR-COMPLAINT-NOT-FOUND)))
    (asserts! (is-authorized-investigator tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (some tx-sender) (get assigned-investigator complaint-data)) ERR-NOT-AUTHORIZED)
    (asserts! (> (len note-content) u0) ERR-INVALID-INPUT)

    (map-set investigation-notes
      { complaint-id: complaint-id, note-id: note-id }
      {
        investigator: tx-sender,
        note-date: block-height,
        note-content: note-content,
        evidence-attached: evidence-attached
      }
    )
    (ok true)
  )
)

(define-public (resolve-complaint (complaint-id uint) (resolution (string-ascii 500)) (disciplinary-action (optional (string-ascii 200))))
  (let ((complaint-data (unwrap! (map-get? complaints { complaint-id: complaint-id }) ERR-COMPLAINT-NOT-FOUND)))
    (asserts! (is-authorized-investigator tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (some tx-sender) (get assigned-investigator complaint-data)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status complaint-data) "investigating") ERR-INVALID-STATUS)
    (asserts! (> (len resolution) u0) ERR-INVALID-INPUT)

    ;; Update complaint with resolution
    (map-set complaints
      { complaint-id: complaint-id }
      (merge complaint-data {
        status: "resolved",
        resolution-date: (some block-height),
        resolution: (some resolution),
        disciplinary-action: disciplinary-action
      })
    )

    ;; Update investigator's active case count
    (let ((investigator-data (unwrap! (map-get? authorized-investigators { investigator: tx-sender }) ERR-NOT-AUTHORIZED)))
      (map-set authorized-investigators
        { investigator: tx-sender }
        (merge investigator-data {
          active-cases: (- (get active-cases investigator-data) u1)
        })
      )
    )

    ;; If disciplinary action was taken, record it
    (match disciplinary-action
      action
      (map-set disciplinary-history
        { subject: (get subject complaint-data), action-id: complaint-id }
        {
          action-date: block-height,
          action-type: "complaint-resolution",
          description: action,
          complaint-id: complaint-id,
          investigator: tx-sender
        }
      )
      true
    )

    (ok true)
  )
)

(define-public (dismiss-complaint (complaint-id uint) (reason (string-ascii 500)))
  (let ((complaint-data (unwrap! (map-get? complaints { complaint-id: complaint-id }) ERR-COMPLAINT-NOT-FOUND)))
    (asserts! (is-authorized-investigator tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (some tx-sender) (get assigned-investigator complaint-data)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status complaint-data) "investigating") ERR-INVALID-STATUS)
    (asserts! (> (len reason) u0) ERR-INVALID-INPUT)

    ;; Update complaint as dismissed
    (map-set complaints
      { complaint-id: complaint-id }
      (merge complaint-data {
        status: "dismissed",
        resolution-date: (some block-height),
        resolution: (some reason),
        disciplinary-action: none
      })
    )

    ;; Update investigator's active case count
    (let ((investigator-data (unwrap! (map-get? authorized-investigators { investigator: tx-sender }) ERR-NOT-AUTHORIZED)))
      (map-set authorized-investigators
        { investigator: tx-sender }
        (merge investigator-data {
          active-cases: (- (get active-cases investigator-data) u1)
        })
      )
    )
    (ok true)
  )
)

(define-public (issue-disciplinary-action (subject principal) (action-id uint) (action-type (string-ascii 50)) (description (string-ascii 300)))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (asserts! (> (len action-type) u0) ERR-INVALID-INPUT)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)

    (map-set disciplinary-history
      { subject: subject, action-id: action-id }
      {
        action-date: block-height,
        action-type: action-type,
        description: description,
        complaint-id: u0, ;; Direct disciplinary action, not from complaint
        investigator: tx-sender
      }
    )
    (ok true)
  )
)

(define-public (set-complaint-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (var-set complaint-fee new-fee)
    (ok true)
  )
)

(define-public (set-investigation-timeout (blocks uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (asserts! (> blocks u0) ERR-INVALID-INPUT)
    (var-set investigation-timeout blocks)
    (ok true)
  )
)

(define-public (transfer-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (var-set contract-admin new-admin)
    (ok true)
  )
)
