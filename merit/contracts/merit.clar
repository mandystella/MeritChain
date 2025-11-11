;; Meritchain - Decentralized Professional Opportunity Ledger
;; A blockchain-based system for managing professional engagements and candidate submissions

;; Define the opportunity posting data structure
(define-map opportunity-ledger
  { opportunity-id: uint }
  { issuer: principal,
    designation: (string-ascii 100),
    scope: (string-ascii 1000),
    compensation: uint,
    is-open: bool,
    inception-block: uint,
    revision-block: uint })

;; Define the candidate submission data structure
(define-map candidate-submissions
  { opportunity-id: uint, candidate: principal }
  { proposal: (string-ascii 1000),
    evaluation-state: (string-ascii 20),
    submission-block: uint })

;; Keep track of the total number of opportunities
(define-data-var opportunity-index uint u0)

;; Keep track of submission count per opportunity
(define-map submission-tallies { opportunity-id: uint } { tally: uint })

;; Constants
(define-constant ERR-INVALID-COMPENSATION u1)
(define-constant ERR-OPPORTUNITY-NOT-FOUND u2)
(define-constant ERR-OPPORTUNITY-CLOSED u3)
(define-constant ERR-UNAUTHORIZED-ACTION u4)
(define-constant ERR-DUPLICATE-SUBMISSION u5)
(define-constant ERR-INVALID-OPPORTUNITY-ID u6)
(define-constant ERR-INVALID-EVALUATION-STATE u7)
(define-constant ERR-INVALID-INPUT-DATA u8)

;; Helper function to validate input strings
(define-private (validate-text-input (input (string-ascii 1000)))
  (and (> (len input) u0) (<= (len input) u1000)))

;; Helper function to validate opportunity ID
(define-private (validate-opportunity-id (opportunity-id uint))
  (and (> opportunity-id u0) (<= opportunity-id (var-get opportunity-index))))

;; Function to register a new opportunity
(define-public (register-opportunity (designation (string-ascii 100)) (scope (string-ascii 1000)) (compensation uint))
  (begin
    ;; Input validation
    (asserts! (validate-text-input designation) (err ERR-INVALID-INPUT-DATA))
    (asserts! (validate-text-input scope) (err ERR-INVALID-INPUT-DATA))
    (asserts! (> compensation u0) (err ERR-INVALID-COMPENSATION))
    
    (let 
      ((next-opportunity-id (+ (var-get opportunity-index) u1)))
      (map-set opportunity-ledger
        { opportunity-id: next-opportunity-id }
        { issuer: tx-sender,
          designation: designation,
          scope: scope,
          compensation: compensation,
          is-open: true,
          inception-block: block-height,
          revision-block: block-height })
      (map-set submission-tallies { opportunity-id: next-opportunity-id } { tally: u0 })
      (var-set opportunity-index next-opportunity-id)
      (ok next-opportunity-id))))

;; Function to revise an existing opportunity posting
(define-public (revise-opportunity (opportunity-id uint) (designation (string-ascii 100)) (scope (string-ascii 1000)) (compensation uint))
  (begin
    ;; Input validation
    (asserts! (validate-opportunity-id opportunity-id) (err ERR-INVALID-OPPORTUNITY-ID))
    (asserts! (validate-text-input designation) (err ERR-INVALID-INPUT-DATA))
    (asserts! (validate-text-input scope) (err ERR-INVALID-INPUT-DATA))
    
    (let ((opportunity (map-get? opportunity-ledger { opportunity-id: opportunity-id })))
      (asserts! (is-some opportunity) (err ERR-OPPORTUNITY-NOT-FOUND))
      (let ((opportunity-record (unwrap-panic opportunity)))
        (asserts! (is-eq (get issuer opportunity-record) tx-sender) (err ERR-UNAUTHORIZED-ACTION))
        (asserts! (get is-open opportunity-record) (err ERR-OPPORTUNITY-CLOSED))
        (asserts! (> compensation u0) (err ERR-INVALID-COMPENSATION))
        (map-set opportunity-ledger
          { opportunity-id: opportunity-id }
          (merge opportunity-record { 
            designation: designation,
            scope: scope,
            compensation: compensation,
            revision-block: block-height
          }))
        (ok true)))))

;; Function to submit candidacy for an opportunity
(define-public (submit-candidacy (opportunity-id uint) (proposal (string-ascii 1000)))
  (begin
    ;; Input validation
    (asserts! (validate-opportunity-id opportunity-id) (err ERR-INVALID-OPPORTUNITY-ID))
    (asserts! (validate-text-input proposal) (err ERR-INVALID-INPUT-DATA))
    
    (let ((opportunity (map-get? opportunity-ledger { opportunity-id: opportunity-id })))
      (asserts! (is-some opportunity) (err ERR-OPPORTUNITY-NOT-FOUND))
      (asserts! (get is-open (unwrap-panic opportunity)) (err ERR-OPPORTUNITY-CLOSED))
      (asserts! (is-none (map-get? candidate-submissions { opportunity-id: opportunity-id, candidate: tx-sender })) (err ERR-DUPLICATE-SUBMISSION))
      (map-set candidate-submissions
        { opportunity-id: opportunity-id, candidate: tx-sender }
        { proposal: proposal,
          evaluation-state: "under-review",
          submission-block: block-height })
      (match (map-get? submission-tallies { opportunity-id: opportunity-id })
        tally-record (map-set submission-tallies
                      { opportunity-id: opportunity-id }
                      { tally: (+ (get tally tally-record) u1) })
        (map-set submission-tallies { opportunity-id: opportunity-id } { tally: u1 }))
      (ok true))))

;; Function to archive an opportunity posting
(define-public (archive-opportunity (opportunity-id uint))
  (begin
    ;; Input validation
    (asserts! (validate-opportunity-id opportunity-id) (err ERR-INVALID-OPPORTUNITY-ID))
    
    (let ((opportunity (map-get? opportunity-ledger { opportunity-id: opportunity-id })))
      (asserts! (is-some opportunity) (err ERR-OPPORTUNITY-NOT-FOUND))
      (asserts! (is-eq (get issuer (unwrap-panic opportunity)) tx-sender) (err ERR-UNAUTHORIZED-ACTION))
      (map-set opportunity-ledger
        { opportunity-id: opportunity-id }
        (merge (unwrap-panic opportunity) { is-open: false }))
      (ok true))))

;; Function to update candidate evaluation state
(define-public (update-evaluation-state (opportunity-id uint) (candidate principal) (new-state (string-ascii 20)))
  (begin
    ;; Input validation
    (asserts! (validate-opportunity-id opportunity-id) (err ERR-INVALID-OPPORTUNITY-ID))
    (asserts! (not (is-eq candidate tx-sender)) (err ERR-INVALID-INPUT-DATA))
    (asserts! (validate-text-input new-state) (err ERR-INVALID-INPUT-DATA))
    
    (let ((opportunity (map-get? opportunity-ledger { opportunity-id: opportunity-id }))
          (submission (map-get? candidate-submissions { opportunity-id: opportunity-id, candidate: candidate })))
      (asserts! (is-some opportunity) (err ERR-OPPORTUNITY-NOT-FOUND))
      (asserts! (is-eq (get issuer (unwrap-panic opportunity)) tx-sender) (err ERR-UNAUTHORIZED-ACTION))
      (asserts! (is-some submission) (err ERR-OPPORTUNITY-NOT-FOUND))
      (asserts! (or 
                  (is-eq new-state "accepted") 
                  (is-eq new-state "declined") 
                  (is-eq new-state "under-review")) 
                (err ERR-INVALID-EVALUATION-STATE))
      (map-set candidate-submissions
        { opportunity-id: opportunity-id, candidate: candidate }
        (merge (unwrap-panic submission) { evaluation-state: new-state }))
      (ok true))))

;; Read-only function to retrieve opportunity details
(define-read-only (retrieve-opportunity (opportunity-id uint))
  (map-get? opportunity-ledger { opportunity-id: opportunity-id }))

;; Read-only function to retrieve submission details
(define-read-only (retrieve-submission (opportunity-id uint) (candidate principal))
  (map-get? candidate-submissions { opportunity-id: opportunity-id, candidate: candidate }))

;; Read-only function to retrieve the total number of opportunities
(define-read-only (retrieve-opportunity-count)
  (var-get opportunity-index))

;; Read-only function to retrieve the number of submissions for an opportunity
(define-read-only (retrieve-submission-tally (opportunity-id uint))
  (match (map-get? submission-tallies { opportunity-id: opportunity-id })
    tally-record (ok (get tally tally-record))
    (err ERR-OPPORTUNITY-NOT-FOUND)))